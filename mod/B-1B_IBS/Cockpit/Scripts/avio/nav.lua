-- Navigazione: piano di volo, tratte, punti marcati, attese, guida laterale. Nessuna dipendenza da DCS.
-- Coordinate DCS: x nord, z est, metri. Angoli in radianti, orari dal nord. Il piano tiene fino a 250 punti (tesi Gates 2023, CNMS).
local N = {}
local PI, G, NM = math.pi, 9.80665, 1852
local sin, cos, abs, max, min, sqrt = math.sin, math.cos, math.abs, math.max, math.min, math.sqrt
local function lim(x, a, b) return x < a and a or x > b and b or x end
local function gira(a) return (a + PI) % (2 * PI) - PI end      -- -pi..pi
local function verso(a) return a % (2 * PI) end                 -- 0..2pi
local function atan2(y, x) return math.atan2(y, x) end
N.lim, N.gira, N.verso, N.NM, N.MAX = lim, gira, verso, NM, 250
-- Conversione fra nord vero (matematica interna) e nord magnetico (cio' che vede/inserisce il pilota). decl = declinazione est positivo (rad). vero = magnetico + decl.
function N.mag(a, decl) return verso(a - (decl or 0)) end      -- vero -> magnetico, per i display
function N.vero(a, decl) return verso(a + (decl or 0)) end      -- magnetico -> vero, per gli inserimenti

function N.brg(a, b) return verso(atan2(b.z - a.z, b.x - a.x)) end
function N.dist(a, b) return sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2) end
function N.sposta(p, rv, d) return { x = p.x + d * cos(rv), z = p.z + d * sin(rv) } end

function N.nuova()
	return { fp = {}, att = 0, da = nil, auto = true, marche = {}, n_marca = 0, attesa = nil, msg = "", dtk = 0, xtk = 0, dist = 0, brg = 0, bank = 0, valida = false }
end

-- ---------------------------------------------------------------- piano di volo
function N.inserisci(s, i, p)
	if #s.fp >= N.MAX then return false, "FPLN FULL" end
	i = lim(i, 1, #s.fp + 1); table.insert(s.fp, i, { n = p.n, x = p.x, z = p.z, alt = p.alt, fo = p.fo, vmax = p.vmax, proc = p.proc, nome = p.nome, ap = p.ap, tr = p.tr })
	if s.att == 0 then s.att = 1 elseif i <= s.att and #s.fp > 1 then s.att = s.att + 1 end
	return true
end
function N.cancella(s, i)
	if not s.fp[i] then return false, "NO WAYPOINT" end
	if s.attesa and s.attesa.wp == s.fp[i] then s.attesa = nil end
	table.remove(s.fp, i)
	if i < s.att then s.att = s.att - 1 end
	if s.att > #s.fp then s.att = #s.fp end
	if i == s.att then s.da = nil end
	return true
end
function N.vai(s, i, pos)                       -- diretto al punto i dalla posizione attuale
	if not s.fp[i] then return false, "NO WAYPOINT" end
	s.att, s.da = i, pos and { x = pos.x, z = pos.z } or nil
	if s.attesa and s.attesa.wp ~= s.fp[i] then s.attesa = nil end
	return true
end
function N.tratta(s, i)                         -- rende attiva la tratta (i-1) -> i
	if not s.fp[i] then return false, "NO WAYPOINT" end
	s.att, s.da = i, nil; if s.attesa and s.attesa.fase then s.attesa = nil end
	return true
end
function N.inverti(s, pos)
	local r = {}; for i = #s.fp, 1, -1 do r[#r + 1] = s.fp[i] end
	s.fp, s.attesa = r, nil; if #r > 0 then N.vai(s, 1, pos) end
end
function N.marca(s, pos, alt)
	s.n_marca = s.n_marca + 1
	local m = { n = "MK" .. s.n_marca, x = pos.x, z = pos.z, alt = alt }
	table.insert(s.marche, m); if #s.marche > 20 then table.remove(s.marche, 1) end
	return m
end
function N.totale(s, pos)                       -- distanza lungo la rotta fino all'ultimo punto
	local d, p = 0, pos
	for i = max(s.att, 1), #s.fp do d = d + N.dist(p, s.fp[i]); p = s.fp[i] end
	return d
end

-- ---------------------------------------------------------------- SID, STAR e transizioni
-- gruppi: DEP dopo l'aeroporto di partenza, ARR e poi APP prima di quello d'arrivo. Una procedura nuova sostituisce quella dello stesso gruppo.
local VIA = 10000      -- un punto entro 10 km dall'aeroporto lo rappresenta
local function togli(s, scarta) for i = #s.fp, 1, -1 do if scarta(s.fp[i]) then if s.attesa and s.attesa.wp == s.fp[i] then s.attesa = nil end; table.remove(s.fp, i) end end end
local function riattiva(s, w, i, pos)         -- ritrova il punto attivo; se non c'e' piu' si va diretti al punto i
	for k, p in ipairs(s.fp) do if p == w then s.att = k; return end end
	if #s.fp == 0 then s.att, s.da = 0, nil else N.vai(s, lim(i, 1, #s.fp), pos) end
end
function N.togli_proc(s, g, pos)
	local w, i, n = s.fp[s.att], s.att, #s.fp; togli(s, function(p) return p.proc == g end); riattiva(s, w, i, pos); return #s.fp < n
end
function N.proc(s, g)                           -- nome e aeroporto della procedura inserita
	for _, p in ipairs(s.fp) do if p.proc == g and p.nome then return p.nome, p.ap end end
end
function N.metti_proc(s, g, nome, apt, punti, pos)
	if #s.fp + #punti + 1 > N.MAX then return false, "FPLN FULL" end
	local w, i0 = s.fp[s.att], s.att; local gia = N.proc(s, g) ~= nil
	togli(s, function(p) return p.proc == g or g ~= "DEP" and (p.proc == "ARR" or p.proc == "APP") and p.ap ~= apt.n end)
	local i
	if g == "DEP" then i = s.fp[1] and N.dist(s.fp[1], apt) < VIA and 2 or 1
	else
		local u = s.fp[#s.fp]
		if not u or N.dist(u, apt) > VIA or #s.fp == 1 and N.dist(pos, apt) < VIA then table.insert(s.fp, { n = apt.n, x = apt.x, z = apt.z, alt = apt.alt, proc = "ARR", ap = apt.n }) end
		i = #s.fp; if g == "ARR" then for k, p in ipairs(s.fp) do if p.proc == "APP" then i = k; break end end end
	end
	local prossimo = s.fp[i]; local primo
	for k, p in ipairs(punti) do local q = { n = p.n, x = p.x, z = p.z, alt = p.alt, fo = p.fo, vmax = p.vmax, proc = g, nome = nome, ap = apt.n }; primo = primo or q; table.insert(s.fp, i + k - 1, q) end
	for k = #s.fp, 2, -1 do local a, b = s.fp[k - 1], s.fp[k]      -- lo stesso punto alla fine di un gruppo e all'inizio del seguente: ne resta uno
		if a.n == b.n and N.dist(a, b) < 50 and (a.proc or b.proc) then if w == b then w = a end; if primo == b then primo = a end; a.alt = a.alt or b.alt; table.remove(s.fp, k) end end
	local vivo; for _, p in ipairs(s.fp) do if p == w then vivo = true end end
	if not w or not vivo or w == prossimo and not gia then for k, p in ipairs(s.fp) do if p == primo then N.vai(s, k, pos); return true, k end end end      -- si stava andando al punto subito dopo: ora si comincia dalla procedura (non se se ne sostituisce una gia' volata)
	riattiva(s, w, i0, pos); for k, p in ipairs(s.fp) do if p == primo then return true, k end end
	return true, i
end

-- ---------------------------------------------------------------- attese
-- gradi = rotta in avvicinamento (inbound), dx = virate a destra, lato = metri oppure secondi
function N.attesa(s, i, gradi, dx, lato, tempo)
	local w = s.fp[i]; if not w then return false, "NO WAYPOINT" end
	s.attesa = { wp = w, inb = verso(gradi), dx = dx ~= false, lato = lato or 10 * NM, tempo = tempo or false }
	return true
end
function N.ingresso(at, trk)                    -- regola standard dei settori: diretto, a goccia, parallelo
	local a = gira(trk - at.inb); if not at.dx then a = -a end
	-- a = rotta di arrivo rispetto all'inbound, con virate riportate a destra
	local d = a / PI * 180
	if d >= -70 and d <= 110 then return "DIRECT" elseif d > 110 then return "PARALLEL" else return "TEARDROP" end
end
local function insegui(da, rv, p, gs)           -- rotta da tenere per stare sulla linea che passa per 'da' con direzione rv
	local dx, dz = p.x - da.x, p.z - da.z
	local xtk = -dx * sin(rv) + dz * cos(rv)       -- >0 a destra della linea
	return verso(rv - lim(atan2(xtk, max(gs, 60) * 14), -PI / 4, PI / 4)), xtk, dx * cos(rv) + dz * sin(rv)
end
local function raggio(gs, bank) return gs * gs / (G * math.tan(bank)) end
N.raggio = raggio

local function vola_attesa(s, S, dt)
	local h, w = s.attesa, s.attesa.wp
	local sg, out = h.dx and 1 or -1, h.inb + PI
	h.t = (h.t or 0) + dt
	local lato = h.tempo and h.lato * S.gs or h.lato
	local R = raggio(S.gs, 25 * PI / 180)
	local lontano = (S.x - w.x) * cos(out) + (S.z - w.z) * sin(out)      -- avanzamento lungo l'allontanamento
	local function fase(f) h.fase, h.t = f, 0 end
	if h.fase == "OUTTURN" then                   -- virata verso l'allontanamento, sempre dal lato giusto
		local e = gira(out - S.trk)
		if abs(e) < 0.15 then fase "OUTBOUND" end
		if e * sg < -0.3 then e = e + sg * 2 * PI end
		return nil, lim(e * 1.5, -1, 1) * 25 * PI / 180
	elseif h.fase == "OUTBOUND" then
		local p = N.sposta(w, h.inb + sg * PI / 2, 2 * R)
		if lontano >= lato then fase "INTURN" end
		return (insegui(p, verso(out), S, S.gs))
	elseif h.fase == "PARALLEL" then
		if lontano >= lato then fase "PARTURN" end
		return (insegui(w, verso(out), S, S.gs))
	elseif h.fase == "TEARDROP" then
		if lontano >= lato then fase "INTURN" end
		return (insegui(w, verso(out - sg * PI / 6), S, S.gs))
	elseif h.fase == "INTURN" or h.fase == "PARTURN" then
		local v = h.fase == "INTURN" and sg or -sg; local e = gira(h.inb - S.trk)
		if abs(e) < 0.5 and h.t > 3 then fase "INBOUND" end
		if e * v < -0.3 then e = e + v * 2 * PI end
		return nil, lim(e * 1.5, -1, 1) * 25 * PI / 180
	end
	local c, _, lungo = insegui(w, h.inb, S, S.gs)          -- INBOUND
	if lungo > -S.gs * 0.5 then h.giri = (h.giri or 0) + 1; fase "OUTTURN" end
	return c
end

-- punti per disegnare il circuito: due semicerchi e due lati
function N.circuito(h, gs)
	local sg, R, lato = h.dx and 1 or -1, raggio(max(gs, 100), 25 * PI / 180), h.tempo and h.lato * gs or h.lato
	local t, c1 = {}, N.sposta(h.wp, h.inb + sg * PI / 2, R)
	for i = 0, 4 do t[#t + 1] = N.sposta(c1, h.inb - sg * PI / 2 + sg * i * PI / 4, R) end
	local c2 = N.sposta(c1, h.inb + PI, lato)
	for i = 0, 4 do t[#t + 1] = N.sposta(c2, h.inb + sg * PI / 2 + sg * i * PI / 4, R) end
	t[#t + 1] = t[1]
	return t
end

-- ---------------------------------------------------------------- guida
function N.sorvola(s, w) if w.tr then return w.tr == "P-P" end; return (w.fo or s.pp) and true or false end      -- P-P: si passa sopra il punto; CP: virata anticipata
-- S = { x, z, alt, gs, trk }: aggiorna rotta, distanza, scarto e rollio richiesto
function N.aggiorna(s, S, dt)
	local w = s.fp[s.att]
	s.valida = w ~= nil and S.gs > 40; s.msg = ""
	if not w then s.dist, s.xtk, s.bank = 0, 0, 0; return end
	s.brg, s.dist = N.brg(S, w), N.dist(S, w)
	if not s.da then s.da = s.att > 1 and { x = s.fp[s.att - 1].x, z = s.fp[s.att - 1].z } or { x = S.x, z = S.z } end
	if N.dist(s.da, w) < 50 then s.da = N.sposta(w, s.brg + PI, max(s.dist, 1000)) end
	s.dtk = N.brg(s.da, w)
	local h, chi, bank = s.attesa, nil, nil
	if h and h.wp == w and h.fase then
		chi, bank = vola_attesa(s, S, dt); s.msg = "HOLD " .. h.fase
		local _, x = insegui(w, h.inb, S, S.gs); s.xtk, s.dtk = x, h.inb
	else
		local lungo; chi, s.xtk, lungo = insegui(s.da, s.dtk, S, S.gs)
		local resto = N.dist(s.da, w) - lungo
		if S.gs > 40 then
			if h and h.wp == w then
				if resto < S.gs * 1.0 then
					h.tipo = N.ingresso(h, S.trk); h.t, h.giri = 0, 0
					h.fase = h.tipo == "DIRECT" and "OUTTURN" or h.tipo
				end
			elseif s.auto and s.fp[s.att + 1] then       -- anticipo di virata: si passa alla tratta dopo restando raccordati
				local dopo = abs(gira(N.brg(w, s.fp[s.att + 1]) - s.dtk))
				local ant = raggio(S.gs, 25 * PI / 180) * math.tan(min(dopo, 2.1) / 2) + S.gs * 3; local fo = N.sorvola(s, w); if fo then ant = 0 end      -- fly-over: si gira solo dopo averlo passato
				if resto < lim(ant, fo and S.gs * .1 or S.gs * 2, 12 * NM) then s.att = s.att + 1; s.da = { x = w.x, z = w.z }; s.passato = w.n end
			elseif resto < 0 then s.msg = s.fp[s.att + 1] and "MAN SEQ" or "END OF ROUTE" end
		end
	end
	s.chi = chi
	if not bank then
		local e = gira(chi - S.trk); bank = math.atan(max(S.gs, 60) * lim(e * 0.10, -0.2, 0.2) / G)
	end
	s.bank = lim(bank, -30 * PI / 180, 30 * PI / 180)
end

function N.a_rotta(S, chi)                      -- rollio per portare la rotta sul valore chiesto
	return lim(math.atan(max(S.gs, 60) * lim(gira(chi - S.trk) * 0.10, -0.2, 0.2) / G), -30 * PI / 180, 30 * PI / 180)
end
function N.prua(S, prua)                        -- rollio per andare a una prua scelta (28-34 gradi: tesi Gates)
	return lim(math.atan(max(S.gs, 60) * lim(gira(prua - S.hdg) * 0.10, -0.2, 0.2) / G), -30 * PI / 180, 30 * PI / 180)
end
-- Cattura di una linea (rotta, radiale, azimut, course): prua da tenere per portarsi sulla linea di direzione 'dir' (rad) con scarto laterale 'xtk' (m, >0 a destra della linea) e poi tenerla.
-- Legge a FRENATA, nostra, tarata sul rollio lento del modello (rateo max 4 gradi/s, fm/modello.h): si comanda la velocita' di chiusura dello scarto che si riesce ancora ad azzerare, con un anticipo
-- di 6 s per il ritardo di rollio e un margine 0,6 sull'accelerazione laterale, cosi' non si scavalca la linea e non si oscilla a sinistra/destra. La prua la insegue poi N.prua/N.a_rotta. Verificata in collaudo_nav.lua.
function N.cattura(S, dir, xtk)
	local V = max(S.gs or 0, 60)
	local offdot = V * sin(gira((S.trk or S.hdg or dir) - dir))      -- velocita' con cui lo scarto cambia (m/s): >0 ci si sta allontanando verso destra
	local prev = xtk + offdot * 6                                    -- scarto previsto fra 6 s (anticipo per il rollio lento)
	local acc = 0.6 * G * math.tan(30 * PI / 180)                    -- accelerazione laterale disponibile a 30 gradi di bank, col margine 0,6 per non scavalcare
	local vchiu = min(sqrt(2 * acc * abs(prev)), V * sin(PI / 4))    -- velocita' di chiusura, al massimo come un intercetto a 45 gradi
	return verso(dir - math.asin(lim((prev >= 0 and vchiu or -vchiu) / V, -1, 1)))
end

-- posizione prevista fra d metri: arco con il rateo di virata attuale (marcatori a 2,5 5 e 10 NM, tesi Malycke)
function N.prevista(S, d)
	local w = S.gs > 40 and G * math.tan(lim(S.roll or 0, -1.2, 1.2)) / S.gs / S.gs or 0      -- curvatura, 1/m
	if abs(w) < 1e-7 then return N.sposta(S, S.trk, d) end
	local a = w * d
	return { x = S.x + (sin(S.trk + a) - sin(S.trk)) / w, z = S.z - (cos(S.trk + a) - cos(S.trk)) / w }
end

-- ---------------------------------------------------------------- testo
function N.lat(v, h1, h2, cifre)
	local s = v >= 0 and h1 or h2; v = abs(v); local g = math.floor(v); local m = math.floor((v - g) * 6000 + 0.5) / 100
	if m >= 60 then g, m = g + 1, 0 end
	return ("%s%0" .. cifre .. "d*%05.2f"):format(s, g, m)
end
function N.geo(la, lo) return N.lat(la, "N", "S", 2), N.lat(lo, "E", "W", 3) end
function N.leggi_geo(t)                         -- N4139.67W11324.71
	local a, g, m, b, k, n = t:match "^([NS])(%d%d)(%d%d%.?%d*)([EW])(%d%d%d)(%d%d%.?%d*)$"
	if not a then return end
	m, n = tonumber(m), tonumber(n); if m >= 60 or n >= 60 or tonumber(g) > 90 or tonumber(k) > 180 then return end
	return (a == "S" and -1 or 1) * (g + m / 60), (b == "W" and -1 or 1) * (k + n / 60)
end
function N.hms(t) if not t or t ~= t or t < 0 or t > 359999 then return "--:--:--" end; t = math.floor(t + 0.5); return ("%02d:%02d:%02d"):format(t / 3600 % 24, t / 60 % 60, t % 60) end
-- velocita' calibrata (m/s) che corrisponde a un Mach alla quota h (m), atmosfera standard; stessa formula del modello di volo
function N.cas_mach(mach, h)
	local d = h < 11000 and (1 - 2.25577e-5 * h) ^ 5.25588 or .223361 * math.exp((11000 - h) / 6341.6)
	return 340.294 * math.sqrt(5 * ((d * ((1 + .2 * mach * mach) ^ 3.5 - 1) + 1) ^ (2 / 7) - 1))
end
-- velocita' massima (nodi calibrati) nella configurazione del momento: vince il limite piu' basso. freccia in gradi, quota in m, carrello/slat/flap 0..1 come posizione vera, non della leva
-- Mach: 0,70 a 15-20 gradi, 1,0 sotto 7500 ft e 1,20 sopra ad ali indietro (tesi Gates tab. 1); 0,85 a 25 gradi (salita prevista nella tesi Malycke, app. A); in mezzo si interpola (nostro)
-- Carrello 275, slat 250: manuale del simulatore Virtavia, non ufficiale. Flap: 250 appena fuori, 230 tutti fuori (stima nostra: i 180-220 di Virtavia starebbero sotto le velocita' di decollo a pieno carico)
function N.velocita_max(freccia, quota, carrello, slat, flap)
	local alto = quota * 3.28084 < 7500 and 1.0 or 1.20
	local m = freccia <= 20 and .70 or freccia <= 25 and .70 + .15 * (freccia - 20) / 5 or .85 + (alto - .85) * math.min(1, (freccia - 25) / 42.5)
	local v = N.cas_mach(m, quota) * 1.94384
	if carrello > .02 then v = math.min(v, 275) end
	if slat > .02 then v = math.min(v, 250) end
	if flap > .02 then v = math.min(v, 250 - 20 * flap) end
	return v
end
return N
