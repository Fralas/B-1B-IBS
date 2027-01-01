-- Radar dell'OSO: mappa del suolo (RB, MAP, DBS, HI-RES), bersagli mobili (GMTI), radiofari (GND BCN, AIR BCN) e ricerca in aria per l'incontro (RNDVS). Nessuna dipendenza da DCS.
-- I nomi dei modi sono quelli del pannello RADAR (foto USAF 2014). Le fonti pubbliche danno i nomi e lo scopo, non le portate ne' il disegno: numeri e comportamento sono una scelta nostra, sul modello del radar dell'F-16C descritto nel manuale di DCS
-- (EXP, DBS1/DBS2, FZ, GMT). Tutto e' spiegato in RIFERIMENTI.md, "Radar OSO: immagine calcolata".
--
-- L'immagine nasce raggio per raggio. Lungo ogni raggio si leggono quota e acqua dal terreno di DCS; dall'orizzonte piu' alto incontrato nasce l'ombra, dalla pendenza verso il radar e dal tipo di suolo la potenza che torna.
-- I raggi si sommano nella larghezza vera del fascio (o in quella affinata col Doppler), si aggiungono rumore e macchie (speckle), e la potenza in decibel diventa uno di 48 toni. La pagina scrive i toni come lettere di un carattere fatto di quadretti (scr_radar.dds): una stringa per tratto di riga.
local R = {}
local PI, RAD, NM = math.pi, math.pi / 180, 1852
local sin, cos, tan, asin, atan2, sqrt, abs, max, min, floor, ceil, log, exp, random = math.sin, math.cos, math.tan, math.asin, math.atan2, math.sqrt, math.abs, math.max, math.min, math.floor, math.ceil, math.log, math.exp, math.random
local byte = string.byte
R.SCALE = { [-2] = .625, [-1] = 1.25, [0] = 2.5, 5, 10, 20, 40, 80, 160 }      -- le tre sotto 5 solo in HI-RES, per vedere la forma degli aerei: aggiunta nostra
R.SETT = 60 * RAD                               -- mezzo settore
R.VERTICE, R.RAGGIO, R.LQ, R.YQ = -1.95, 4.1, 5.2, 0      -- pollici: vertice del settore, raggio a fondo scala, lato e centro della mappa quadrata. Lo schermo e' 7,6 x 6,6: il settore di 120 gradi e' largo 2 x 4,1 x sen 60 = 7,1 e ci sta tutto
R.RB = { n = 240, nc = 420, seg = 140, k = "S" }      -- immagine del settore: righe, colonne, colonne per stringa
R.QD = { n = 320, nc = 320, seg = 160, k = "Q" }      -- immagine quadrata. Pochi tratti lunghi: ogni tratto e' un elemento, e gli elementi hanno un tetto (disegno.lua, GRUPPO)
R.TONI = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuv"      -- 48 toni, da spento a pieno (strumenti/radar_toni.py)
R.GIRO, R.GIRO_SUOLO = 3, 4                     -- secondi per una spazzata del settore: contatti in aria, immagine del suolo
R.TEMPI = { ["MAP"] = 7, ["DBS"] = 8 }; R.HR = { { 4, 1.2 }, { 2, 2.4 }, { 1, 7 } }; R.FINITURA = 2.4      -- HI-RES: passate { lato del punto, secondi }, poi somma di piu' viste
R.TETTO = .004                                  -- secondi di calcolo al massimo per ogni passo: oltre, la spazzata rallenta invece di far scattare il gioco
R.ARIA = { ["RNDVS"] = true, ["AIR BCN"] = true }; R.QUADRI = { ["MAP"] = true, ["HI-RES"] = true, ["DBS"] = true }
R.ANT = { L = -60 * RAD, FWD = 0, R = 60 * RAD }
R.CODICI = 4                                    -- impulsi di risposta di un radiofaro, oltre al primo
local TERRA = 8.5e6                             -- raggio terrestre con rifrazione, metri
local TONO = {}; for i = 1, #R.TONI do TONO[i] = R.TONI:sub(i, i) end; local NT, VUOTO = #TONO, TONO[1]
function R.raggio(k) return R.RAGGIO * k end
function R.cisterna(t) t = tostring(t or ""):upper(); return t:match "^KC" ~= nil or t:match "^IL%-?78" ~= nil or t:match "TANK" ~= nil or t:match "^A330" ~= nil end
function R.tratto(riga, s)                      -- il tratto s della riga (1 = in alto) tocca il settore? Quelli fuori non si disegnano
	local g = R.RB; local y = g.n - riga + .5; local x0 = -g.nc / 2 + (s - 1) * g.seg; local m = max(0, x0, -(x0 + g.seg)); return m <= y * 1.7321 + 1 and m * m + y * y <= (g.n + 1) ^ 2
end
function R.codice(n) local s = 0; for i = 1, #n do s = (s * 7 + n:byte(i)) % 997 end; return s % 15 + 1 end      -- codice a quattro impulsi del radiofaro, 1-15: ricavato dal nome (nostro)
function R.taglia(x1, y1, x2, y2, m)            -- tratto di linea dentro il quadrato di mezzo lato m, o nil
	local a, b, dx, dy = 0, 1, x2 - x1, y2 - y1; for _, q in ipairs { { -dx, x1 + m }, { dx, m - x1 }, { -dy, y1 + m }, { dy, m - y1 } } do if abs(q[1]) < 1e-12 then if q[2] < 0 then return end else local t = q[2] / q[1]; if q[1] < 0 then a = max(a, t) else b = min(b, t) end end end
	if a < b then return x1 + a * dx, y1 + a * dy, x1 + b * dx, y1 + b * dy end
end
-- eco dei velivoli: metri quadri indicativi per classe (stime)
local GROSSI, MEDI = { "^KC", "^IL", "^C%-", "^E%-", "^B%-", "^TU", "^A%-50", "^AN%-", "^KJ", "^H%-6", "^YAK%-40", "^A330" }, { "^MIG%-25", "^MIG%-31", "^SU%-", "^F%-15", "^F%-14", "^TORNADO" }
function R.eco(t) t = tostring(t or ""):upper(); for _, m in ipairs(GROSSI) do if t:match(m) then return 80 end end; for _, m in ipairs(MEDI) do if t:match(m) then return 10 end end; return 4 end

-- lunghezza e apertura alare in metri, per la grandezza sull'immagine degli aerei a terra (misure pubbliche arrotondate; per gli elicotteri la sola fusoliera)
local MISURE = { { "^B%-52", 49, 56 }, { "^B%-1", 44, 42 }, { "^TU%-95", 46, 50 }, { "^TU%-142", 53, 50 }, { "^TU%-160", 54, 56 }, { "^TU%-22", 42, 34 }, { "^C%-17", 53, 52 }, { "^C%-5", 75, 68 }, { "^C%-130", 30, 40 }, { "^KC", 41, 40 }, { "^IL", 47, 50 }, { "^A%-50", 47, 50 }, { "^E%-3", 47, 44 }, { "^E%-2", 18, 25 }, { "^S%-3", 16, 21 }, { "^AN%-26", 24, 29 }, { "^AN%-30", 24, 29 }, { "^YAK%-40", 20, 25 }, { "^H%-6", 35, 33 }, { "^KJ", 47, 50 }, { "^A330", 59, 60 },
	{ "^SU%-25", 15, 14 }, { "^SU%-", 22, 15 }, { "^MIG%-25", 22, 14 }, { "^MIG%-31", 22, 13 }, { "^F%-15", 19, 13 }, { "^F%-14", 19, 17 }, { "^F%-4", 19, 12 }, { "^TORNADO", 17, 13 }, { "^A%-10", 16, 17 }, { "^MQ", 9, 16 }, { "^RQ", 8, 15 }, { "^MI%-26", 34, 8 }, { "^MI%-", 18, 5 }, { "^KA%-", 13, 5 }, { "^UH", 15, 4 }, { "^AH", 15, 5 }, { "^SH", 15, 4 }, { "^CH%-53", 27, 6 }, { "^CH", 16, 6 }, { "^OH", 10, 3 }, { "^SA342", 10, 3 } }
local letto; R.SAGOME = { passo = .4 }; if AVIO_CARTELLA then letto, R.SAGOME = pcall(dofile, AVIO_CARTELLA .. "radar_sagome.lua"); if not letto then R.SAGOME = { passo = .4 } end end
function R.sagoma(t) t = tostring(t or ""):upper(); for _, g in ipairs(R.SAGOME) do if t:match(g[1]) then return g end end end
function R.misure(t) t = tostring(t or ""):upper(); for _, m in ipairs(MISURE) do if t:match(m[1]) then return m[2], m[3] end end; return 15, 10 end

-- macchie: medie di n viste di una distribuzione esponenziale, pronte in tabella
local MACCHIE = {}; local function macchie(n) local t = MACCHIE[n]; if not t then t = {}; for i = 1, 2048 do local s = 0; for _ = 1, n do s = s - log(1 - random() * .99999) end; t[i] = s / n end; MACCHIE[n] = t end; return t end
local function caso(a, b) local s = sin(a * 127.1 + b * 311.7) * 43758.5453; return s - floor(s) end      -- numero fisso per ogni punto del terreno

-- percorso virata-dritto-virata di raggio r fra due posizioni con prua (Dubins). s0, s1 = verso delle due virate (1 = destra). Rende lunghezza, angolo della prima virata, tratto dritto e sua prua; nil se le virate si toccano
local GIRO_ = 2 * PI
function R.dubins(x0, z0, h0, x1, z1, h1, r, s0, s1)
	local dx, dz = x1 - s1 * r * sin(h1) - x0 + s0 * r * sin(h0), z1 + s1 * r * cos(h1) - z0 - s0 * r * cos(h0); local D = sqrt(dx * dx + dz * dz); local h, d = atan2(dz, dx), D
	if s0 ~= s1 then if D < 2 * r then return end; h = h + s0 * asin(2 * r / D); d = sqrt(D * D - 4 * r * r) end
	local a, b = (s0 * (h - h0)) % GIRO_, (s1 * (h1 - h)) % GIRO_; if a > GIRO_ - .03 then a = 0 end; if b > GIRO_ - .03 then b = 0 end; return r * (a + b) + d, a, d, h
end

function R.nuovo(N, S, amb)
	local r = { on = true, modo = "RB", sc = 3, ant = "FWD", exp = 4, tilt = .5, atten = 0, fade = .5, cur = nil, id = nil, stato = "", eta = 0, msg = "", t_msg = 0, viste = 0 }
	local lim, gira = N.lim, N.gira
	local function dice(t) r.msg, r.t_msg = t, 4 end; r.dice = dice
	local quota = function(x, z) return amb.quota(x, z) end
	local colpi, orol = {}, 0                      -- cio' che l'antenna ha colpito nell'ultima spazzata; orologio
	function r.portata() return R.SCALE[r.sc] * NM end
	function r.centro() return N.verso(S.hdg + R.ANT[r.ant]) end
	local function minima() return r.modo == "HI-RES" and -2 or 1 end
	function r.scala(d) r.sc = lim(r.sc + d, minima(), #R.SCALE) end
	function r.gira_scala() r.sc = r.sc < #R.SCALE and r.sc + 1 or minima() end
	function r.antenna(k) r.ant = k end
	local function nel_settore(p, q) local d = N.dist(S, p); return d < (q or r.portata()) and abs(gira(N.brg(S, p) - r.centro())) <= R.SETT, d end
	r.nel_settore = nel_settore
	-- lato dell'immagine quadrata: MAP meta' della scala; DBS e HI-RES secondo EXP. Il DBS copre il doppio dell'HI-RES
	function r.lato_mappa() local p = r.portata(); if r.modo == "MAP" then return p / 2 elseif r.modo == "DBS" then return min(p / r.exp * 2, 40 * NM) end; return p / r.exp end
	-- cursore: punto fermo sul terreno
	function r.cursore() if not r.cur then local p = N.sposta(S, r.centro(), r.portata() / 2); r.cur = { x = p.x, z = p.z } end; local c = r.cur; return { x = c.x, z = c.z, alt = amb.quota(c.x, c.z) or 0 } end
	function r.muovi(dx, dy, dt)
		if r.mt then r.mt = nil end                    -- muovere il cursore lascia il mezzo inseguito
		local c = r.cursore(); local quad = R.QUADRI[r.modo]; local q = quad and r.lato_mappa() or r.portata(); local v = q * .35 * dt; local a = quad and r.nf and r.nf.a or quad and N.brg(S, c) or r.centro(); local p = { x = c.x + (dy * cos(a) - dx * sin(a)) * v, z = c.z + (dy * sin(a) + dx * cos(a)) * v }
		-- il cursore mosso a mano resta nella zona che l'antenna vede: fuori sparirebbe dallo schermo. Con l'immagine HI-RES ferma conta solo il bordo dell'immagine
		if r.modo ~= "HI-RES" then local d, b = N.dist(S, p), gira(N.brg(S, p) - r.centro()); local d1, b1 = lim(d, r.portata() * .02, (quad and 160 * NM or r.portata()) * .98), lim(b, -R.SETT * .97, R.SETT * .97); if d1 ~= d or b1 ~= b then local q_ = N.sposta(S, r.centro() + b1, d1); p.x, p.z = q_.x, q_.z end end
		local f = r.nf; if quad and f and f.quad then local ux, uz = cos(f.a), sin(f.a); local a_, l_ = (p.x - f.x) * ux + (p.z - f.z) * uz, (p.z - f.z) * ux - (p.x - f.x) * uz; a_, l_ = lim(a_, -f.l * .46, f.l * .46), lim(l_, -f.l * .46, f.l * .46); p.x, p.z = f.x + a_ * ux - l_ * uz, f.z + a_ * uz + l_ * ux end      -- si ferma al bordo dell'immagine: MAP e DBS alla passata seguente si centrano li', HI-RES quando si ripreme il tasto
		r.cur = p
	end
	-- HI-RES: fotografa la zona sotto il cursore. L'immagine resta ferma finche' non si ripreme HI-RES o si cambia scala o EXP
	function r.fotografa()
		local c = r.cursore(); r.hr = { n = (r.hr and r.hr.n or 0) + 1, x = c.x, z = c.z, l = r.portata() / r.exp }
		if not nel_settore(c, 160 * NM) then r.hr.ko = true; dice "X HAIR OUT OF SECTOR" end
	end
	function r.metti(m)
		if m == "HI-RES" then r.modo = m; r.fotografa(); return end; r.sc = max(r.sc, 1)
		if m == r.modo then return end; r.modo = m; r.pulisci = true; r.mt, r.bc = nil, nil
		if not R.ARIA[m] then r.id, r.stato = nil, "" else r.scelta = nil; if r.sc < 4 then r.sc = 5 end end; if m == "WX" then dice "WX NO DATA" end
	end

	-- ---------------------------------------------------------------- antenna
	-- Diagramma verticale: sopra l'asse cade in fretta (fascio stretto), sotto e' a cosecante quadra, cosi' vicino e lontano hanno la stessa luce. TILT sposta tutto di 15 gradi in su o in giu'; con STAB spento l'antenna segue beccheggio e rollio
	function r.inclina(az) local t = (r.tilt - .5) * 30 * RAD; if abs(t) < .5 * RAD then t = 0 end; if r.libera then local q = gira(az - S.hdg); t = t + S.becc * cos(q) - (S.roll or 0) * sin(q) end; return t end
	local function guadagno(el, t, asse)           -- el = angolo del punto, t = tilt, asse = bordo alto del fascio col tilt a zero
		local g = 1; local s = el - asse - t; if s > 0 then g = exp(-2.77 * 2 * (s / (3.5 * RAD)) ^ 2) end
		local e = -el; if e > 0 and t ~= 0 then local q = e + t; if q > .002 then local k = sin(e) / sin(min(q, 1.5)); g = g * min(k * k * k * k, 1.6) end end
		if e > 60 * RAD then g = g * max(0, 1 - (e - 60 * RAD) / (12 * RAD)) end; return g      -- buco sotto l'aereo
	end
	local function smorza() return 10 ^ (-3 * r.atten) end      -- ATTEN: fino a 30 dB

	-- ---------------------------------------------------------------- suolo
	-- Vere: quote, acqua, piste, abitati e boschi (dalle carte di DCS). Edifici, taxiway, strade e ferrovie veri con radar_mappa.lua. Inventato, ma fermo sul terreno: il tono dei campi
	local function riflette(x, z, p, res, f)
		for _, q in ipairs(f.piste) do local dx, dz = x - q[1], z - q[2]; local a = dx * q[3] + dz * q[4]; if a > -30 and a < q[5] + 30 and abs(dz * q[3] - dx * q[4]) < q[6] then return .003 end end
		local G = f.gr; local o; if G then local i, j = floor((x - G.x0) / G.m), floor((z - G.z0) / G.m); if i >= 0 and j >= 0 and i < G.n and j < G.n then o = i * G.n + j; local e = G.r[o]; if e then return .07, G.h[o], e end; local t = G.t[o]; if t then if t == 1 then return .005 elseif t == 3 then return .22 end; return .018 + .0006 * min(G.m, 60) end end end      -- asfalto scuro, binari chiari
		-- bordi ondulati: campi e paesi non devono sembrare quadretti
		local xo, zo = x, z; if res < 260 then local a, b = sin(x * .0111 + z * .0047) + .6 * sin(z * .0290 - x * .0130), sin(z * .0103 - x * .0052) + .6 * sin(x * .0310 + z * .0110); xo, zo = x + 38 * a, z + 38 * b end
		local u, v = 0, 0; if amb.suolo_radar then u, v = amb.suolo_radar(xo, zo) end; local g = .08 + .024 * v
		if v < 2 and u == 0 and res < 260 and abs(p) < .07 then local i = floor((xo * .93 + zo * .37) / 420); local j = floor((zo * .93 - xo * .37) / 700 + .37 * (i % 3)); g = g * (.72 + .56 * caso(i, j)) end
		if res <= 65 then
			if G then if u > 0 then g = .06 end; return g      -- edifici veri: niente case inventate
			elseif u > 0 then local i, j = floor((x * .8 + z * .6) / 38), floor((z * .8 - x * .6) / 38); local c = caso(i, j); if i % 5 == 0 or j % 4 == 0 then return .045 end; return c < .28 * u and .5 + 5 * c or .10 end      -- isolati e strade
			if caso(floor(x / 45), floor(z / 45)) < .0012 then g = 2.5 end      -- cascine isolate
		elseif u > 0 then g = g + (u < 2 and .07 or .28 * u) * (.8 + .4 * caso(floor(x / res), floor(z / res))) end
		return g
	end
	local function raggio(f, az, macc)             -- potenza di ritorno per ogni cella di distanza del raggio: tabella v[j], da j0 a j1
		local th = az - f.a; local r0, r1 = 0, f.l
		if f.quad then local du, dv = sin(th), cos(th); r1 = 1e9; local m = f.l / 2
			for _, q in ipairs { { f.ou, du }, { f.ov, dv } } do if abs(q[2]) < 1e-6 then if abs(q[1]) > m then return end else local a, b = (-m - q[1]) / q[2], (m - q[1]) / q[2]; if a > b then a, b = b, a end; r0, r1 = max(r0, a), min(r1, b) end end; if r1 <= r0 then return end end
		local dr = f.dr; local j0, j1 = floor(r0 / dr) + 1, ceil(r1 / dr); local ca, sa = cos(az), sin(az); local ox, oz, hq = f.ox, f.oz, f.hq; local v, cima = { j0 = j0, j1 = j1 }, -9
		local muro, buio = 0, -9; local d0 = (j0 - 1) * dr; if d0 > 2000 then local m = d0 > 30000 and 24 or 14; for k = 1, m do local d = d0 * k / (m + 1); local h = quota(ox + d * ca, oz + d * sa); if h then local e = (h - d * d / TERRA / 2 - hq) / d; if e > cima then cima = e end end end end
		local t, asse, sm = r.inclina(az), f.asse, smorza(); local hp = quota(ox + max(d0 - dr / 2, 1) * ca, oz + max(d0 - dr / 2, 1) * sa) or 0; local im = floor(random() * 2048); local ns = 2048
		local ber; if f.ber and f.ber[f.k_] then ber = {}; for _, q in ipairs(f.ber[f.k_]) do ber[q[1]] = ber[q[1]] or {}; table.insert(ber[q[1]], q) end end
		for j = j0, j1 do local d = (j - .5) * dr; local prima, dentro = cima, nil; local x, z = ox + d * ca, oz + d * sa; local h, mare = quota(x, z); local w = 0
			if h then local el = (h - d * d / TERRA / 2 - hq) / d; local p = (h - hp) / dr; if p < -2 then p = -2 elseif p > 2 then p = 2 end; local rf, alto, ed; if f.gr and not mare then rf, alto, ed = riflette(x, z, p, dr, f) end
				local tetto = alto and el + alto / d or el; dentro = alto and f.gr.m <= 10 and alto > 4      -- al chiuso, dentro un capannone
				if tetto < buio - .0002 and tetto >= cima - .0004 then w = .0042 * sm      -- ombra di un aereo o di un mezzo
				elseif tetto >= cima - .0004 then local visto = alto and min(1, (tetto - cima) * d / alto) or 1; if tetto > cima then cima = tetto end; local psi = max(-el, .004)
					if ed then local fronte = not alto or alto > muro + 1.5; muro = alto or 0; w = .02 + ed * (fronte and .9 * max(visto, .3) or .085)      -- edificio: la parete verso il radar brilla, il tetto rimanda meno, dietro resta l'ombra
					elseif mare then w = .0022 + .05 * max(0, psi - .7) else muro = 0; local gl = (psi + p) / sqrt((1 + p * p) * (1 + psi * psi)); gl = max(gl, .10 * psi, .003); w = (rf or riflette(x, z, p, dr, f)) * gl * (.16 / max(psi, .03)) ^ .75 end      -- i versanti voltati dall'altra parte rimandano poco, ma non zero
					w = w * guadagno(math.atan(el), t, asse) * sm
				elseif not mare then w = .0042 * sm end      -- in ombra: un filo di luce, cosi' una valle nascosta non si confonde con l'acqua (scelta nostra)
				hp = h end
			if not h then muro = 0 end; if macc then im = im % ns + 1; w = w * macc[im] end
			local b = ber and ber[j]; if b and not dentro then local es = h and (h - d * d / TERRA / 2 - hq) / d or -9; for _, q in ipairs(b) do if not h or es + q[3] / d >= prima - .0002 then w = w + q[2] * sm * (q[4] and macc and .7 + .3 * macc[im * 3 % ns + 1] or 1); if q[4] then buio = max(buio, es + q[3] / d) end end end end      -- mezzo o aereo: solo se un rilievo o un edificio davanti non lo copre
			v[j] = w + 4e-4 * (d / 111120) ^ 2 * (macc and macc[(im * 7) % ns + 1] or 1) end      -- rumore del ricevitore, cresce con la distanza
		return v
	end

	-- ---------------------------------------------------------------- immagine
	local rast = {}; for _, g in ipairs { R.RB, R.QD } do rast[g.k] = { g = g, px = {}, sporca = {}, base = {} } end
	r.luci = { VID = 0 }                           -- opacita' dell'immagine: chi scrive i parametri la moltiplica per DIS BRT
	local function pulisci(im) local g = im.g; for i = 1, g.n * g.nc do im.px[i] = VUOTO end; im.base = {}; im.beam = {}; local ns = g.nc / g.seg; for y = 1, g.n do for s = 1, ns do if g ~= R.RB or R.tratto(y, s) then im.sporca[(y - 1) * ns + s] = true end end end end
	local function spedisci(im, scrivi) local g = im.g; local ns = g.nc / g.seg; for i in pairs(im.sporca) do local y = floor((i - 1) / ns); local a = y * g.nc + (i - 1) % ns * g.seg; im.sporca[i] = nil; local b = a + g.seg; while b > a and im.px[b] == VUOTO do b = b - 1 end; scrivi(g.k, i, b > a and table.concat(im.px, "", a + 1, b) or " ") end end      -- la coda vuota non si scrive
	local function livello(p)                      -- potenza -> 0..1: finestra di 22 dB
		if p < 1e-6 then return 0 end; local v = (4.3429 * log(p) + 26.2) / 22; if v <= 0 then return 0 elseif v > 1 then v = 1 end; if r.contrasto then v = lim((v - .45) * 1.7 + .45, 0, 1) end; return v
	end
	local function lettera(v) return TONO[floor(v * (NT - 1) + .5) + 1] end
	-- dipinge il raggio di direzione az largo da: ogni punto dell'immagine sta in un raggio solo. val[j] = tono per cella di distanza
	local function dipingi(im, f, az, da, val, base)
		local g = im.g; local px, sp, n, nc, seg = im.px, im.sporca, g.n, g.nc, g.seg; local ns = nc / seg; local th = az - f.a; local lo, hi = th - da / 2, th + da / 2; local ct, st = cos(th), sin(th); local kd = f.mp / f.dr
		local ou, ov = f.pu, f.pv                      -- posizione dell'aereo in punti dell'immagine (dal bordo sinistro e dal basso)
		local r0, r1 = val.r0 / f.mp, val.r1 / f.mp; local B = im.base
		local function metti(y, c, j) local v = val[j]; if v then local i = (y - 1) * nc + c; if base then B[i] = base[j] end; if px[i] ~= v then px[i] = v; sp[(y - 1) * ns + floor((c - 1) / seg) + 1] = true end end end
		if abs(ct) >= .7071 then local tl, thi = tan(lo), tan(hi); local a, b = ov + r0 * ct, ov + r1 * ct; if a > b then a, b = b, a end
			for yb = max(1, floor(a)), min(n, ceil(b) + 1) do local w = yb - .5 - ov; if w * ct > 0 then local c0, c1 = ou + w * tl, ou + w * thi; if c0 > c1 then c0, c1 = c1, c0 end; local j = floor(w / ct * kd) + 1; for c = max(1, ceil(c0 + .5)), min(nc, ceil(c1 + .5) - 1) do metti(n + 1 - yb, c, j) end end end
		else local tl, thi = cos(lo) / sin(lo), cos(hi) / sin(hi); local a, b = ou + r0 * st, ou + r1 * st; if a > b then a, b = b, a end
			for c = max(1, floor(a)), min(nc, ceil(b) + 1) do local w = c - .5 - ou; if w * st > 0 then local y0, y1 = ov + w * tl, ov + w * thi; if y0 > y1 then y0, y1 = y1, y0 end; local j = floor(w / st * kd) + 1; for yb = max(1, ceil(y0 + .5)), min(n, ceil(y1 + .5) - 1) do metti(n + 1 - yb, c, j) end end end end
	end
	-- larghezza del fascio in azimut. Antenna vera: circa 2,4 gradi (stima); RB affinata 2:1, MAP 8:1 (scelta nostra, perche' la mappa si legga). DBS e HI-RES: col Doppler, che funziona di lato e si perde verso la rotta (come nel manuale dell'F-16C)
	local function larghezza(az) local m = r.modo; if m == "MAP" then return .3 * RAD end; if not R.QUADRI[m] then return 1.2 * RAD end; local s = max(abs(sin(gira(az - S.trk))), .002)
		if m == "HI-RES" and r.hr then local v = r.hr.l / R.QD.n / max(N.dist(S, r.hr), 1000) / min(1, s / .26); return min(v * 1.1, .005 * RAD / s, .2 * RAD) end      -- fino a 15 gradi dal muso peggiora
		return min((m == "DBS" and .10 or .005) * RAD / s, m == "DBS" and 2.4 * RAD or .2 * RAD) end
	function r.squadra(p) return abs(gira(N.brg(S, p) - S.trk)) end
	local aria, a_ult = {}, nil                    -- velivoli dall'elenco di DCS, con velocita' ricavata dalle posizioni; senza elenco valgono le tracce del datalink
	function r.a_terra() local l = {}; for id, q in pairs(aria) do if q.terra then l[id] = q end end; return l end      -- aerei ed elicotteri posati
	local function mobili() local l = {}; for id, m in pairs(amb.mobili and amb.mobili() or {}) do l[id] = m end; for id, q in pairs(aria) do if q.terra then l[id] = q end end; return l end      -- tutto cio' che sta al suolo
	-- sagoma vista dall'alto, cella per cella secondo la direzione del muso: aerei dai modelli di DCS (radar_sagome.lua), senza modello una croce con le misure vere; mezzi un rettangolo 7 x 3 m (stima).
	-- Eco (scelta nostra): superficie piana media, spigoli e gradini rivolti al radar forti. L'altezza serve per l'ombra a terra
	local function sagoma(f, q)
		local dx, dz = q.x - f.ox, q.z - f.oz; local d = sqrt(dx * dx + dz * dz); if d > 3e5 or d < 100 then return end; local L, A = q.lungo or 7, q.largo or 3; local m = f.dr; local g = q.terra and R.sagoma(q.nome)
		local ch, sh = cos(q.hdg or 0), sin(q.hdg or 0); local fus, ala = max(L * .055, m * .55), max(L * .09, m * .55); local p, S_, n1, n2, ax, az_ = R.SAGOME.passo; if g then n1, n2, ax, az_, S_ = g[2], g[3], g[4], g[5], g[6] end
		local function alto(a, b)                  -- metri sopra il suolo del punto a avanti, b a destra; 0 = vuoto
			if g then local i, j = floor((a - ax) / p), floor((b - az_) / p); if i < 0 or j < 0 or i >= n1 or j >= n2 then return 0 end; local c = byte(S_, i * n2 + j + 1); return (c > 57 and c - 55 or c - 48) / 2 end
			if not q.terra then return abs(a) <= max(3.5, m * .5) and abs(b) <= max(1.5, m * .5) and 2.5 or 0 end; b = abs(b)
			if abs(a) <= L / 2 and b <= fus or b <= A / 2 and abs(a + b * .35 - L * .06) <= ala or b <= A * .19 and abs(a + L * .44) <= ala * .8 then return q.alto * .7 end; return 0
		end
		local raggio_ = g and max(sqrt(ax * ax + az_ * az_), sqrt((ax + n1 * p) ^ 2 + (az_ + n2 * p) ^ 2)) or sqrt(L * L + A * A) / 2; raggio_ = raggio_ + m; local kc = gira(atan2(dz, dx) - f.az0) * f.dir / f.da + f.n / 2 + .5; local dk = raggio_ / (d * f.da); local ns = min(max(ceil(m / .5), 1), 4)
		for k = max(1, floor(kc - dk)), min(f.n, ceil(kc + dk)) do local az = f.az0 + (k - f.n / 2 - .5) * f.da * f.dir; local ca, sa = cos(az), sin(az)
			for j = floor((d - raggio_) / m) + 1, floor((d + raggio_) / m) + 1 do local r_ = (j - .5) * m; local x0, z0 = r_ * ca - dx, r_ * sa - dz; local pieni, forti, su = 0, 0, 0
				for u = 1, ns do for w = 1, ns do local r1, l1 = ((u - .5) / ns - .5) * m, ((w - .5) / ns - .5) * m; local x, z = x0 + r1 * ca - l1 * sa, z0 + r1 * sa + l1 * ca; local h = alto(x * ch + z * sh, z * ch - x * sh)
					if h > 0 then pieni = pieni + 1; su = max(su, h); x, z = x - .9 * ca, z - .9 * sa; if h - alto(x * ch + z * sh, z * ch - x * sh) >= 1 then forti = forti + 1 end end end end
				local c = pieni / (ns * ns); if c > .12 then local t = f.ber[k]; if not t then t = {}; f.ber[k] = t end; t[#t + 1] = { j, m > 3 and (.35 + .65 * c) or (.05 + .03 * su) * c + .8 * min(1, 1.5 * forti / (ns * ns)), su, true } end end
		end; return true
	end
	local function bersagli_(f)                    -- mezzi, navi e aerei posati dentro l'immagine: riflettori forti nella cella dove stanno
		f.ber, f.coda = {}, {}; if r.modo == "GMTI" then return end
		for _, m in pairs(mobili()) do if not (f.dr <= (m.terra and 15 or 3) and not select(2, quota(m.x, m.z))) then local dx, dz = m.x - f.ox, m.z - f.oz; local d = sqrt(dx * dx + dz * dz); local k = floor(gira(atan2(dz, dx) - f.az0) * f.dir / f.da + f.n / 2) + 1
			if k >= 1 and k <= f.n and d < max(f.l * 40, 3e5) then local _, w = quota(m.x, m.z); local j, e = floor(d / f.dr + .5), (f.dr <= 65 and 1 or f.dr <= 260 and .1 or .012) * (w and 6 or m.terra and min(m.lungo / 12, 4) or 1)      -- due celle per verso: una sola potrebbe cadere fra due punti dell'immagine e sparire
				for k_ = k, min(k + 1, f.n) do f.ber[k_] = f.ber[k_] or {}; local a = m.alto or w and 15 or 3; table.insert(f.ber[k_], { j, e, a }); table.insert(f.ber[k_], { j + 1, e, a }) end end
			elseif abs(m.x - f.x) < f.l * .72 + 40 and abs(m.z - f.z) < f.l * .72 + 40 then f.coda[#f.coda + 1] = m end end      -- le sagome si preparano a pezzi, prima della spazzata
	end
	local function piste_(f)                       -- piste vicine: strisce lisce, che non rimandano nulla
		f.piste = {}; if not amb.aeroporto then return end; local a = amb.aeroporto(f, f.l * .75 + 3000); local v = a and f.dr < 200 and amb.piste(a) or {}
		for i = 1, #v - 1, 2 do local q, w = v[i], v[i + 1]; local dx, dz = w.x - q.x, w.z - q.z; local d = sqrt(dx * dx + dz * dz); if d > 100 then f.piste[#f.piste + 1] = { q.x, q.z, dx / d, dz / d, d, max(28, f.dr * .75) } end end
	end
	local function mappa_(im, f)                    -- edifici e strade della zona: la griglia si prepara prima della spazzata e resta finche' l'immagine guarda lo stesso posto
		f.gr = nil; local A = amb.mappa_radar; if not A or not f.quad or f.mp > 65 then return end; local k = ("%.0f %.0f %.1f"):format(f.x, f.z, f.mp)
		if im.k_mappa ~= k then im.k_mappa = k; im.mappa = A.nuova(f.x, f.z, f.l * (r.modo == "DBS" and 1.45 or 1), f.mp, f.az0); im.pronta = false end; f.gr = im.mappa
	end
	local function inquadra(im, passata)            -- prepara una spazzata: posizione dell'aereo e geometria restano ferme fino alla fine
		local g = im.g; local prima = im.f; local f = { ox = S.x, oz = S.z, hq = S.quota, dir = 1, quad = g == R.QD }
		if f.quad then
			local hr = r.modo == "HI-RES"; local c = hr and r.hr or r.cursore(); local b = passata and R.HR[passata][1] or 1; f.x, f.z, f.l = c.x, c.z, hr and r.hr.l or r.lato_mappa(); f.d = N.dist(S, f); f.az0 = N.brg(S, f)
			f.a = r.modo == "DBS" and f.az0 or 0; if prima and prima.quad and r.modo == "DBS" and prima.x == f.x and prima.z == f.z and abs(gira(prima.a - f.a)) < 4 * RAD then f.a = prima.a end      -- MAP e HI-RES: nord in alto; DBS: direzione dell'antenna in alto
			f.mp = f.l / g.n; f.dr = f.mp * b; local dx, dz = S.x - f.x, S.z - f.z; f.ov, f.ou = dx * cos(f.a) + dz * sin(f.a), dz * cos(f.a) - dx * sin(f.a); f.pu, f.pv = f.ou / f.mp + g.nc / 2, f.ov / f.mp + g.n / 2
			local ap = f.d > .75 * f.l and asin(min(1, .7072 * f.l / f.d)) or 75 * RAD; f.da = f.dr / max(f.d, f.l * .5); f.n = ceil(2 * min(ap, 75 * RAD) / f.da)
			f.ko = not hr and not nel_settore(f, 160 * NM) or hr and r.hr.ko; if f.ko then dice "X HAIR OUT OF SECTOR" end; f.T = passata and R.HR[passata][2] or R.TEMPI[r.modo]; f.asse = -math.atan(max(S.quota - (quota(f.x, f.z) or 0), 30) / (f.d + f.l * .7)) + .3 * RAD
		else
			f.x, f.z, f.l, f.a = S.x, S.z, r.portata(), r.centro(); f.az0, f.mp, f.dr, f.ou, f.ov, f.pu, f.pv = f.a, f.l / g.n, f.l / g.n, 0, 0, g.nc / 2, 0; f.da = .4 * RAD; f.n = 300; f.T = R.GIRO_SUOLO; f.dir = prima and -prima.dir or 1
			f.asse = -math.atan(max(S.agl or S.quota, 30) / f.l) + .3 * RAD
		end
		f.passata = passata; mappa_(im, f); piste_(f); bersagli_(f); im.f, im.c, im.t = f, 0, 0; im.finestra = { v = {}, su = {}, cn = {}, da = 1, a = 0 }; r.nf = f; return f
	end
	local function azimut(f, k) return f.az0 + f.dir * (k - .5 - f.n / 2) * f.da end
	local function avanti(im)                       -- un raggio in piu': somma quelli dentro la larghezza del fascio, poi dipinge
		local f, w = im.f, im.finestra; im.c = im.c + 1; local c = im.c; local az = azimut(f, c); local m = floor(larghezza(az) / f.da / 2); local hr = r.modo == "HI-RES"; local macc = not hr and macchie(im.viste < 1 and 40 or 140) or nil
		while w.a < min(f.n, c + m) do w.a = w.a + 1; f.k_ = w.a; local v = raggio(f, azimut(f, w.a), macc); w.v[w.a] = v or false; if v then for j = v.j0, v.j1 do w.su[j] = (w.su[j] or 0) + v[j]; w.cn[j] = (w.cn[j] or 0) + 1 end end end
		while w.da < c - m do local v = w.v[w.da]; w.v[w.da] = nil; w.da = w.da + 1; if v then for j = v.j0, v.j1 do w.su[j] = w.su[j] - v[j]; w.cn[j] = w.cn[j] - 1 end end end
		local v = w.v[c]; if not v then return end; local val = { r0 = (v.j0 - 1) * f.dr, r1 = v.j1 * f.dr }; local base = hr and {} or nil; local mm = hr and macchie(30); local im_ = floor(random() * 2048)
		local att = r.modo == "GMTI" and .5 or 1; local d_ = not f.quad and { f = f, az = az, t = orol, e = 1, r0 = val.r0, r1 = val.r1 }
		for j = v.j0, v.j1 do local p = max(0, w.su[j] / max(1, w.cn[j])); if base then base[j] = p; im_ = im_ % 2048 + 1; p = p * mm[im_] end; local l = livello(p) * att; if d_ then d_[j] = l end; val[j] = lettera(l) end
		if d_ then im.beam[f.dir > 0 and c or f.n + 1 - c] = d_ end
		dipingi(im, f, az, f.da * 1.0001, val, base)
	end
	local function sbiadisci(im)                    -- FADE: il fosforo perde luce con l'eta' del raggio; manopola a zero = nessuna perdita
		for _ = 1, 6 do im.sb = (im.sb or 0) % 300 + 1; local b = im.beam[im.sb]; if b then local e = r.fade < .02 and 1 or 1 - .55 * r.fade * lim((orol - b.t) / R.GIRO_SUOLO / 1.6, 0, 1); if abs(e - b.e) > .06 then b.e = e; local val = { r0 = b.r0, r1 = b.r1 }; for j = 1, R.RB.n do val[j] = b[j] and lettera(b[j] * e) end; dipingi(im, b.f, b.az, b.f.da * 1.0001, val) end end end
	end
	local function rifinisci(im, dt)               -- HI-RES, ultima passata: somma di molte viste della stessa zona, la grana cala
		local n = R.QD.n; im.c = im.c + n * dt / R.FINITURA; local mm = macchie(160); local ns = n / R.QD.seg
		while im.riga < min(n, floor(im.c)) do local y = im.riga; im.riga = y + 1; local i_ = floor(random() * 2048); for c = 1, n do local i = y * n + c; local p = im.base[i]; if p then i_ = i_ % 2048 + 1; im.px[i] = lettera(livello(p * mm[i_])) end end; for s = 1, ns do im.sporca[y * ns + s] = true end end
		return im.riga >= n
	end

	-- ---------------------------------------------------------------- contatti: li vede l'antenna quando ci passa sopra
	local function vista(p, hp)                    -- linea di vista fino a un punto alto hp, col terreno e la curvatura
		local d = N.dist(S, p); if d < 200 then return true end; local e1 = (hp - d * d / TERRA / 2 - S.quota) / d; local m = d > 60000 and 40 or 24
		for k = 1, m - 1 do local q = d * k / m; local h = quota(S.x + (p.x - S.x) * k / m, S.z + (p.z - S.z) * k / m); if h and (h - q * q / TERRA / 2 - S.quota) / q > e1 + .0002 then return false end end; return true
	end
	local function alzo(p, h) local d = N.dist(S, p); return math.atan((h - d * d / TERRA / 2 - S.quota) / max(d, 1)), d end
	function r.candidati()
		local l = amb.aria and amb.aria(); if not l then return amb.tracce() end; local v = {}; for _, q in ipairs(l) do if aria[q.id] then v[#v + 1] = aria[q.id] end end; return v
	end
	local function aggiorna_aria(dt)
		for _, q in pairs(aria) do q.eta = q.eta + dt; q.x, q.z = q.x + q.vx * dt, q.z + q.vz * dt end; local l = amb.aria and amb.aria(); if not l or l == a_ult then return end; a_ult = l; local vivi = {}
		for _, o in ipairs(l) do local q = aria[o.id]; vivi[o.id] = true
			if not q then aria[o.id] = { id = o.id, x = o.x, z = o.z, x0 = o.x, z0 = o.z, alt = o.alt, vx = 0, vz = 0, eta = 0, amico = o.lato == "A", eco = R.eco(o.tipo), tipo = o.lato == "A" and (amb.tipo and amb.tipo(o.tipo) or tostring(o.tipo):upper():sub(1, 10)) or nil }; q = aria[o.id]; q.lungo, q.largo = R.misure(o.tipo); q.alto = max(4, q.lungo * .2); q.nome = o.tipo
			else local t = max(q.eta, .2); local vx, vz = (o.x - q.x0) / t, (o.z - q.z0) / t; local k = q.vista and .5 or 1; if vx * vx + vz * vz < 1e6 then q.vx, q.vz = q.vx + k * (vx - q.vx), q.vz + k * (vz - q.vz) end; q.vista = true; q.x, q.z, q.x0, q.z0, q.alt, q.eta = o.x, o.z, o.x, o.z, o.alt, 0 end; local h = quota(o.x, o.z); q.hdg, q.terra = o.hdg, h ~= nil and o.alt - h < 12 end
		for id in pairs(aria) do if not vivi[id] then aria[id] = nil end end
	end
	local function eco_aria(q, seguito)            -- il radar lo vede? portata secondo l'eco, orizzonte e rilievi, copertura in alzo, notch del Doppler
		local ok, d = nel_settore(q, seguito and 160 * NM); if not ok then return false end; local h = q.alt or S.quota; local el = alzo(q, h); local t = r.inclina(N.brg(S, q)); if abs(el - (seguito and 0 or t)) > (seguito and 45 or 7) * RAD then return false end
		local b = N.brg(S, q); if r.modo == "AIR BCN" then if d > 200 * NM * 10 ^ (-r.atten) then return false end      -- il transponder risponde forte
		else local v = abs((q.vx or 0) * cos(b) + (q.vz or 0) * sin(b)); if d > 95 * NM * ((q.eco or R.eco(q.tipo)) / 80) ^ .25 * 10 ^ (-.75 * r.atten) * (seguito and 1.15 or 1) then return false end; if el < -1.5 * RAD and d > 10 * NM and v < 12 then return false end end
		return vista(q, h), d
	end
	local function spazza(a0, a1)                  -- contatti fra due direzioni dell'antenna (rispetto al centro del settore)
		if a0 > a1 then a0, a1 = a1, a0 end; local c0 = r.centro(); local function sotto(p) local a = gira(N.brg(S, p) - c0); return a >= a0 and a < a1 end
		if r.modo == "GMTI" then for id, m in pairs(mobili()) do if sotto(m) then local ok, d = nel_settore(m, min(r.portata(), 60 * NM)); if ok then local b = N.brg(S, m); local vr = abs(m.vx * cos(b) + m.vz * sin(b)); local h = max(m.alt or 0, quota(m.x, m.z) or 0) + 3; local el = alzo(m, h)
				-- velocita' minima: sale quando l'antenna si allontana dalla rotta, perche' il suolo stesso si allarga in frequenza (manuale F-16C, GMT)
				if vr > 2.2 + .018 * S.gs * abs(sin(b - S.trk)) and vr < 45 and guadagno(el, r.inclina(b), -math.atan(max(S.agl or S.quota, 30) / r.portata()) + .3 * RAD) * smorza() * (20 * NM / max(d, NM)) ^ 2 > .02 and vista(m, h) then colpi[id] = { id = id, m = m, x = m.x, z = m.z, t = orol, vr = vr, d = d } end end end end
		elseif r.modo == "GND BCN" then for _, p in ipairs(amb.vicini(60, "NAV")) do if sotto(p) and nel_settore(p) then local h = (p.alt or quota(p.x, p.z) or 0) + 15; local el, d = alzo(p, h); if abs(el - r.inclina(N.brg(S, p))) < 60 * RAD and d < 200 * NM * 10 ^ (-1.5 * r.atten) and (r.tilt <= .55 or -el + r.inclina(N.brg(S, p)) < 14 * RAD) and vista(p, h) then colpi[p.n] = { n = p.n, p = p, x = p.x, z = p.z, alt = h - 15, t = orol, cod = R.codice(p.n), d = d } end end end
		elseif R.ARIA[r.modo] then for _, q in ipairs(r.candidati()) do local cis = R.cisterna(q.tipo) and q.amico; if sotto(q) and nel_settore(q) and (r.modo == "RNDVS" or cis) and eco_aria(q) then colpi[q.id] = { q = q, x = q.x, z = q.z, cis = cis, t = orol, cod = R.codice(tostring(q.tipo or q.id)), id = q.id } end end end
	end
	local function durata() return (r.modo == "GMTI" and R.GIRO_SUOLO or R.GIRO) * (1.3 + 1.5 * r.fade) end      -- un contatto non piu' colpito resta sullo schermo secondo FADE
	local function vivi() local l = {}; for id, c in pairs(colpi) do if orol - c.t > durata() then colpi[id] = nil else c.d = N.dist(S, c); if nel_settore(c) then l[#l + 1] = c end end end; table.sort(l, function(a, b) return a.d < b.d end); return l end

	-- scrivi(gruppo "S"/"Q", indice, stringa) per i tratti di riga; mostra(nome, numero) per linea di scansione e luce
	local k_modo, k_hr, ang = nil, nil, -R.SETT
	function r.disegna(dt, scrivi, mostra)
		orol = orol + dt; local m = r.modo; local quad = R.QUADRI[m] or false; local suolo = r.on and m ~= "WX" and m ~= "GND BCN" and not R.ARIA[m]
		if m ~= k_modo or not r.on then colpi = {}; k_modo = m; ang = -R.SETT; r.verso = 1; if not suolo then r.nf = nil end end
		r.luci.VID = suolo and 1 or 0; if m == "HI-RES" and not r.hr then r.fotografa() end
		if r.pulisci and rast.Q.fase == "FZ" and m == "HI-RES" then local q = rast.Q; q.fase, q.c, q.riga = "FINE", 0, 0 end; r.pulisci = nil      -- contrasto cambiato: l'immagine ferma si ridisegna dai dati gia' raccolti
		 if not r.on or m == "WX" then mostra("DIR", 0); mostra("QS", 0); r.viste = 0; if not r.on then rast.S.k, rast.Q.k = nil, nil end; return end
		if m == "HI-RES" and abs(r.hr.l - r.portata() / r.exp) > 1 then r.fotografa() end
		if not suolo then                              -- modi senza immagine: gira solo l'antenna
			local a = ang + r.verso * 2 * R.SETT / R.GIRO * dt; spazza(ang, a); if abs(a) >= R.SETT then a = r.verso * R.SETT; r.verso = -r.verso end; ang = a; mostra("QS", 0); mostra("DIR", r.verso > 0 and 1 or 2); mostra("SW", -a); return end
		local im = rast[quad and "Q" or "S"]; local k = m .. (quad and (m == "HI-RES" and r.hr.n or floor(r.lato_mappa())) or r.ant .. r.sc)
		if im.k ~= k then im.k = k; pulisci(im); im.f = nil; im.viste = 0; im.fase = m == "HI-RES" and 1 or nil; inquadra(im, im.fase) end
		local f = im.f; r.nf = f; local ferma = f.ko or im.fase == "FZ"
		if not ferma and im.fase == "FINE" then if rifinisci(im, dt) then im.fase = "FZ"; dice "HI-RES FROZEN" end
		elseif not ferma then
			if f.coda and f.coda[1] then local t0 = os and os.clock and os.clock(); repeat sagoma(f, table.remove(f.coda)) until not f.coda[1] or t0 and os.clock() > t0 + R.TETTO; r.viste, r.fase = im.viste, im.fase; mostra("DIR", 0); return end
			if f.gr and not im.pronta then im.pronta = amb.mappa_radar.lavora(f.gr, os and os.clock and os.clock() + R.TETTO); f = im.f; r.viste, r.fase = im.viste, im.fase; if not im.pronta then mostra("DIR", 0); return end end
			im.t = im.t + dt / f.T; local meta = min(f.n, floor(im.t * f.n)); local t0 = os and os.clock and os.clock(); local a0 = gira(azimut(f, max(im.c, .5)) - r.centro())
			while im.c < meta do avanti(im); if t0 and im.c % 4 == 0 and os.clock() - t0 > R.TETTO then im.t = im.c / f.n; break end end
			if m == "GMTI" then spazza(a0, gira(azimut(f, max(im.c, .5)) - r.centro())) end
			if im.c >= f.n then im.viste = im.viste + 1
				if im.fase then im.fase = im.fase < #R.HR and im.fase + 1 or "FINE"; if im.fase == "FINE" then im.c, im.riga = 0, 0 else inquadra(im, im.fase) end
				else local x, z = f.x, f.z; f = inquadra(im); if f.quad and (f.x ~= x or f.z ~= z) then im.viste = 0 end end end      -- MAP e DBS: cursore mosso, si ricomincia a sommare
		elseif f.ko and m ~= "HI-RES" and nel_settore(r.cursore(), 160 * NM) then inquadra(im) end
		f = im.f; r.viste = im.viste; r.fase = im.fase; if not quad then sbiadisci(im) end
		local gira_ = not ferma and im.fase ~= "FINE"; mostra("DIR", not quad and (f.dir > 0 and 1 or 2) or 0); mostra("QS", quad and gira_ and 1 or 0)
		if gira_ then local th = azimut(f, max(im.c, 1)) - f.a
			if quad then local k_ = R.LQ / f.l; local x, y = f.ou * k_, f.ov * k_; local L = (f.d + f.l) * k_; local a, b, c, d = R.taglia(x, y, x + sin(th) * L, y + cos(th) * L, R.LQ / 2); mostra("QS", a and 1 or 0); if a then mostra("QX1", a); mostra("QY1", b); mostra("QX2", c); mostra("QY2", d) end else mostra("SW", -th) end end
		spedisci(im, scrivi)
	end
	-- punto del suolo (o contatto) -> pollici sullo schermo, con la posizione dell'immagine dipinta; nil se fuori. bordo = true: chi e' fuori dall'immagine quadrata si ferma sul bordo
	function r.schermo(p, bordo)
		local quad = R.QUADRI[r.modo]; local f = r.nf
		if not f or (f.quad or false) ~= (quad or false) then if quad then local c = r.modo == "HI-RES" and r.hr or r.cursore(); f = { x = c.x, z = c.z, a = r.modo == "DBS" and N.brg(S, c) or 0, l = r.lato_mappa() } else f = { x = S.x, z = S.z, a = r.centro(), l = r.portata() } end end
		local dx, dz = p.x - f.x, p.z - f.z; local av, de = dx * cos(f.a) + dz * sin(f.a), -dx * sin(f.a) + dz * cos(f.a)
		if quad then local x, y = de / f.l * R.LQ, av / f.l * R.LQ; local m = R.LQ / 2; if abs(x) < m and abs(y) < m then return x, y + R.YQ elseif bordo then local k = (m - .12) / max(abs(x), abs(y)); return x * k, y * k + R.YQ end; return end
		local d = sqrt(dx * dx + dz * dz); if d >= f.l or abs(atan2(de, av)) > R.SETT then return end; return de / f.l * R.RAGGIO, R.VERTICE + av / f.l * R.RAGGIO
	end
	function r.squadrato() return r.modo == "HI-RES" and r.fase == "FZ" end      -- immagine ferma
	-- riga di stato: passata in corso, viste sommate, avviso di immagine poco nitida verso la rotta
	function r.testo_stato()
		if not r.on then return "" elseif R.ARIA[r.modo] then return r.stato elseif r.modo == "WX" then return "" elseif r.modo == "GND BCN" then return #r.fari() .. " BCN" elseif r.modo == "GMTI" then return r.mt and "GMTT" or #r.mobili() .. " MTI" end
		local q = r.modo ~= "MAP" and R.QUADRI[r.modo] and r.nf and r.squadra(r.nf) < (r.modo == "DBS" and 5 or 8) * RAD and "  LOW SQUINT" or ""
		if r.modo == "HI-RES" then return (r.hr.ko and "NO IMAGE" or r.fase == "FZ" and "FRZ" or r.fase == "FINE" and "SCAN 4/4" or "SCAN " .. tostring(r.fase or 1) .. "/4") .. (r.hr.ko and "" or q) end
		return "LOOK " .. min(4, r.viste + 1) .. q
	end

	-- ---------------------------------------------------------------- elenchi per la pagina
	function r.mobili() local l = {}; if not r.on or r.modo ~= "GMTI" then return l end; for _, c in ipairs(vivi()) do if c.m then c.scelto = r.mt == c.id; if c.scelto then c.x, c.z = c.m.x, c.m.z end; l[#l + 1] = c end end; return l end
	function r.fari() local l = {}; if not r.on or r.modo ~= "GND BCN" then return l end; for _, c in ipairs(vivi()) do if c.n then l[#l + 1] = c end end; return l end
	function r.aerei() local l = {}; if not r.on or not R.ARIA[r.modo] then return l end; for _, c in ipairs(vivi()) do if c.q then if c.q.id == r.id then c.x, c.z = c.q.x, c.q.z end; l[#l + 1] = c end end; return l end
	local function aggancia(id, mano) r.id, r.stato, r.eta, r.t_agg, r.mano, r.scelta, r.ult = id, "ACQ", 0, 0, mano, true, nil end
	function r.scegli(d)                            -- passa al contatto seguente o precedente
		local l = r.aerei(); if #l == 0 then return dice "NO CONTACT" end; local k; for i, q in ipairs(l) do if q.q.id == r.id then k = i end end; k = k and (k - 1 + d) % #l + 1 or 1; aggancia(l[k].q.id, true)
	end
	local function vicino(l) local c, best, d0 = r.cursore(), nil, nil; for _, q in ipairs(l) do local d = N.dist(c, q); if not d0 or d < d0 then best, d0 = q, d end end; if best and d0 < r.portata() * .12 then return best end end
	function r.designa()                            -- DES
		if not r.on then return end
		if R.ARIA[r.modo] then local q = vicino(r.aerei()); if q then aggancia(q.q.id, true) else dice "NO CONTACT" end; return end
		if r.modo == "GMTI" then local q = vicino(r.mobili()); if q then r.mt = q.id; r.eta_mt = 0; r.cur = { x = q.m.x, z = q.m.z }; r.des = r.cursore(); dice "GMT TRACK"; return r.des end end
		if r.modo == "GND BCN" then local q = vicino(r.fari()); if q then r.bc = q.n; r.cur = { x = q.x, z = q.z }; r.des = r.cursore(); dice("BCN " .. q.n); return r.des end end
		r.des = r.cursore(); dice "DESIGNATED"; return r.des
	end
	function r.faro() for _, q in ipairs(r.fari()) do if q.n == r.bc then return q end end; return vicino(r.fari()) end      -- radiofaro scelto con DES, o quello piu' vicino al cursore
	function r.mezzo() return r.mt and mobili()[r.mt] or nil end
	function r.lascia() r.id, r.stato, r.des, r.mano, r.mt, r.bc = nil, "", nil, nil, nil, nil; if R.ARIA[r.modo] then r.scelta = true end end      -- REJ: niente aggancio automatico finche' non si rientra nel modo
	function r.passo(dt)
		r.t_msg = max(0, r.t_msg - dt); if r.t_msg == 0 then r.msg = "" end; aggiorna_aria(dt)
		if not r.on then if r.stato ~= "" or r.mt or r.des then r.lascia() end; r.tk = nil; return end
		if r.mt then local m = r.mezzo()                  -- mezzo inseguito: il cursore e il punto designato lo seguono
			r.t_v = (r.t_v or 0) - dt; if r.t_v <= 0 then r.t_v = .5; r.mt_ok = m and nel_settore(m, 60 * NM) and vista(m, max(m.alt or 0, quota(m.x, m.z) or 0) + 3) end
			if m and r.mt_ok then r.eta_mt = 0; r.cur = { x = m.x, z = m.z }; if r.des then r.des.x, r.des.z, r.des.alt = m.x, m.z, m.alt end; if colpi[r.mt] then colpi[r.mt].t = orol end else r.eta_mt = r.eta_mt + dt; if r.eta_mt > 6 then r.mt = nil; dice "GMT TRACK LOST" end end end
		if not R.ARIA[r.modo] then r.tk = nil; return end
		if not r.id and not r.scelta then for _, q in ipairs(r.aerei()) do if q.cis then aggancia(q.q.id); break end end end      -- entrando nel modo, la prima cisterna alleata si aggancia da sola
		if not r.id then r.tk, r.stato = nil, "SEARCH"; return end
		local t; for _, q in ipairs(r.candidati()) do if q.id == r.id then t = q end end
		if t and not r.bloccata then local a = gira(N.brg(S, t) - S.hdg); local b = a - R.ANT[r.ant]; if abs(b) > 57 * RAD and abs(a) < 118 * RAD then r.ant = abs(a) < 57 * RAD and "FWD" or a < 0 and "L" or "R" end end      -- agganciato: l'antenna passa da sola a L, FWD o R per non perderlo (scelta nostra); con ANT CAGED resta davanti
		r.t_v = (r.t_v or 0) - dt; if r.t_v <= 0 or r.v_id ~= r.id then r.t_v, r.v_id = .5, r.id; r.v_ok = t and eco_aria(t, true) end; if t and not r.v_ok then t = nil end      -- inseguimento: linea di vista e portata ogni mezzo secondo
		if t then r.eta = 0; r.t_agg = (r.t_agg or 0) + dt; r.stato = r.t_agg > 2 and "LOCK" or "ACQ"; if colpi[r.id] then colpi[r.id].t = orol end; local u = r.ult; local om = u and u.om or 0; local h = atan2(t.vz or 0, t.vx or 0); local gs = sqrt((t.vx or 0) ^ 2 + (t.vz or 0) ^ 2)
			local h0, t0 = u and u.h0 or h, (u and u.t0 or 0) + dt; if t0 >= 2 then om = gs > 40 and lim(om + .35 * (gira(h - h0) / t0 - om), -.06, .06) or 0; h0, t0 = h, 0 end      -- quanto vira il bersaglio, misurato ogni due secondi
			r.ult = { id = t.id, x = t.x, z = t.z, alt = t.alt, vx = t.vx or 0, vz = t.vz or 0, tipo = t.tipo, amico = t.amico, om = om, h0 = h0, t0 = t0, t_om = abs(om) > .002 and min((u and u.t_om or 0) + dt, 400) or 0 }
		else r.eta = r.eta + dt; r.stato = "MEM"; if r.ult then r.ult.x, r.ult.z = r.ult.x + r.ult.vx * dt, r.ult.z + r.ult.vz * dt end; if r.eta > 10 or not r.ult or r.ult.id ~= r.id then local a = r.mano; dice "TRACK LOST"; r.lascia(); r.scelta = a; r.tk = nil; return end end      -- dieci secondi di memoria
		if r.stato == "ACQ" then r.tk = nil; return end
		-- dati dell'incontro
		local u = r.ult; local b, d = N.brg(S, u), N.dist(S, u); local dh = (u.alt or S.quota) - S.quota; local vx, vz = S.gs * cos(S.trk), S.gs * sin(S.trk); local chiude = -((u.vx - vx) * cos(b) + (u.vz - vz) * sin(b))
		local k = { id = u.id, tipo = u.tipo, x = u.x, z = u.z, alt = u.alt, brg = b, dist = d, obl = sqrt(d * d + dh * dh), az = gira(b - S.hdg), dh = dh, chiude = chiude, tta = chiude > 5 and d / chiude or nil, gs = sqrt(u.vx ^ 2 + u.vz ^ 2), om = u.om, t_om = u.t_om }
		k.trk = k.gs > 20 and N.verso(atan2(u.vz, u.vx)) or b; k.asp = gira(k.trk - b); r.tk = k
	end
	-- Guida del direttore di volo in TKR RNDVS. Meta: un miglio dietro il bersaglio, sulla sua rotta, mille piedi sotto (scelta nostra). Si cerca un percorso virata-dritto-virata che arrivi li' nello stesso istante del bersaglio:
	-- da qualunque lato si parta (di fronte, di traverso, in coda) ne escono la rotta d'anticipo e il punto della virata finale. Si prova prima con virate larghe (20 gradi di rollio), poi piu' strette. Il tratto dritto deve tenere il bersaglio davanti all'antenna.
	-- Di fronte e troppo vicino un percorso cosi' non esiste: ci si scosta di lato quanto basta per l'inversione. Negli ultimi quattro miglia si tiene la coda.
	local FAM = { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
	function r.guida()
		local k = r.tk; if not k then r.coda, r.ip, r.fam, r.lato_ = nil, nil, nil, nil; return { ok = false } end
		local w, g_, tv = k.om, k.gs, k.t_om or 0
		local function fra(t) local q = abs(w) > .002 and min(t, tv > 60 and 900 or tv) or 0; local x, z, h = k.x, k.z, k.trk; if q > 0 then h = h + w * q; x, z = x + g_ / w * (sin(h) - sin(k.trk)), z - g_ / w * (cos(h) - cos(k.trk)) end; x, z = x + g_ * cos(h) * (t - q), z + g_ * sin(h) * (t - q); return x - NM * cos(h), z - NM * sin(h), h end      -- dove sara' il posto dietro il bersaglio fra t secondi; una virata continua quanto e' gia' durata; oltre il minuto la si prende per continua
		local dx, dz = fra(0); local dietro = { x = dx, z = dz }; local d = N.dist(S, dietro); local gs = max(S.gs, 60); local rotta, dtk, bank, ip; local y, avanti_ = -(S.x - dx) * sin(k.trk) + (S.z - dz) * cos(k.trk), (S.x - dx) * cos(k.trk) + (S.z - dz) * sin(k.trk)
		if (d < 4 * NM or r.coda and d < 7 * NM) and abs(gira(k.trk - S.trk)) < 50 * RAD and g_ > 20 and avanti_ < NM then r.coda = true
			dtk = k.trk; rotta = N.verso(k.trk + w * 5 - lim(atan2(y, gs * 14), -PI / 4, PI / 4)); ip = dietro
		else r.coda = nil; local scelta; local largo = max((r.bloccata and 57 or 112) * RAD, abs(k.az) + 4 * RAD)
			local function in_vista(t, s0, s1, rv, a, dr_, hd)      -- lungo tutto il percorso il bersaglio resta entro la corsa dell'antenna: altrimenti si perderebbe l'aggancio
				local x0, z0, h0 = S.x, S.z, S.trk; local cx, cz = x0 - s0 * rv * sin(h0), z0 + s0 * rv * cos(h0); local x1, z1 = cx + s0 * rv * sin(h0 + s0 * a), cz - s0 * rv * cos(h0 + s0 * a); local x2, z2 = x1 + dr_ * cos(hd), z1 + dr_ * sin(hd); local ex, ez = x2 - s1 * rv * sin(hd), z2 + s1 * rv * cos(hd)
				for i = 1, 14 do local q = gs * t * i / 15; local x, z, h; if q < rv * a then h = h0 + s0 * q / rv; x, z = cx + s0 * rv * sin(h), cz - s0 * rv * cos(h) elseif q < rv * a + dr_ then q = q - rv * a; h = hd; x, z = x1 + q * cos(h), z1 + q * sin(h) else h = hd + s1 * (q - rv * a - dr_) / rv; x, z = ex + s1 * rv * sin(h), ez - s1 * rv * cos(h) end
					local bx, bz, bh = fra(t * i / 15); bx, bz = bx + NM * cos(bh), bz + NM * sin(bh); if abs(gira(atan2(bz - z, bx - x) - h)) > largo then return false end end
				return true
			end
			local gira_ = abs(w) > .002 and tv > 20 and tv < 60      -- bersaglio in virata (circuito): non si puo' prevedere dove uscira', lo si insegue tenendogli il muso dietro la coda
			for _, rb in ipairs(gira_ and {} or { 20, 25, 28 }) do local rv = gs * gs / (9.80665 * tan(rb * RAD))
				for n, q in ipairs(FAM) do local s0, s1 = q[1], q[2]; local function manca(t) local x, z, h = fra(t); local l, a, dr_, hd = R.dubins(S.x, S.z, S.trk, x, z, h, rv, s0, s1); return l and l - gs * t, a, dr_, hd, x, z end
					local t0, g0, passo = 0, manca(0), 4; local fine = scelta and scelta.v or 2400
					while t0 < fine do local t = t0 + passo; local g1 = manca(t)
						if g0 and g1 and g0 > 0 and g1 <= 0 and g0 - g1 < (gs + 1.2 * g_ + 3 * rv * abs(w)) * passo + 200 then      -- incontro vero, non un salto da un giro intero in meno
							local a_, b_ = t0, t; for _ = 1, 14 do local m = (a_ + b_) / 2; local g = manca(m); if g and g <= 0 then b_ = m else a_ = m end end
							local _, a, dr_, hd, x, z = manca(b_); local vale = b_ + (r.fam == n and 0 or 15)
							if vale < (scelta and scelta.v or 1e9) and in_vista(b_, s0, s1, rv, a, dr_, hd) then scelta = { v = vale, t = b_, a = a, hd = hd, x = x, z = z, s = s0, n = n, rb = rb } end; break end
						t0, g0 = t, g1; passo = min(passo * 1.12, 30) end end
				if scelta and scelta.v < 2400 then break end end
			if scelta then r.fam, r.lato_ = scelta.n, nil; ip = { x = scelta.x, z = scelta.z, t = scelta.t }; rotta = N.verso(scelta.hd); dtk = rotta
				if scelta.a > .35 then bank = scelta.s * (scelta.rb + 1) * RAD end
			elseif avanti_ > 0 and g_ > 20 and not gira_ then r.fam = nil; local rv = gs * gs / (9.80665 * tan(28 * RAD)); r.lato_ = r.lato_ or (y >= 0 and 1 or -1); local fuori = y * r.lato_      -- davanti al bersaglio e senza spazio: ci si scosta, poi si inverte
				if avanti_ < g_ * PI * rv / gs and fuori > 1.8 * rv then rotta = k.trk
				else rotta = k.trk + PI - r.lato_ * lim((2.05 * rv - fuori) / rv, -.3, 1) end; rotta = N.verso(k.brg + lim(gira(rotta - k.brg), -52 * RAD, 52 * RAD)); dtk = rotta
			else r.fam, r.lato_ = nil, nil; local t = min(d / gs, gira_ and 20 or 600); local x, z = fra(t); rotta = N.brg(S, { x = x, z = z }); dtk = rotta end      -- bersaglio piu' veloce di noi o quasi fermo: si va verso dove sara'
		end
		bank = bank or N.a_rotta(S, rotta); local xtk = -(S.x - k.x) * sin(dtk) + (S.z - k.z) * cos(dtk); r.ip = ip
		local q = k.alt and k.alt - 304.8 or nil; local dq = q and q - S.quota or 0
		-- velocita' suggerita: lontano quella che c'e'; se lo si insegue da dietro, quella del bersaglio piu' 100 nodi al massimo; negli ultimi quattro miglia la chiusura cala con la distanza
		local vel; if r.coda then vel = max(110, g_ + lim(-avanti_ / 60, -15, 31)) elseif avanti_ < 0 and abs(k.asp) < 60 * RAD and g_ > 60 then vel = g_ + lim(-avanti_ / 240, 31, 51) elseif g_ > 60 then vel = max(g_ + 36, min(S.gs, g_ + 60)) end
		local ch = gs * cos(gira(S.trk - k.brg)) - g_ * cos(gira(k.trk - k.brg)); local ete = ip and ip.t or ch > 3 and max(0, k.dist - NM) / ch or nil      -- tempo all'incontro: quello della guida, o quello della chiusura attuale
		return { ok = true, ete = ete, dtk = dtk, dist = k.dist, xtk = xtk, brg = k.brg, cdi = lim(gira(rotta - S.trk) / (20 * RAD), -1, 1), bank = bank, quota = q, gamma = q and lim(.12 * dq / gs, -.10, .10) or nil, vel = vel, nome = k.tipo or "TRK", ip = ip }
	end
	return r
end
return R
