-- Combustibile e baricentro (FCGMS, Fuel / Center of Gravity Management System): serbatoi, travasi, scarico, rifornimento, guasti. Nessuna dipendenza da DCS: prova in prove/collaudo_combustibile.lua.
-- Fonti e grado di certezza in RIFERIMENTI.md, "Combustibile e baricentro". Segni: (d) documentato, (r) ricavato da foto o da piu' fonti, (s) stima o scelta nostra.
local C = {}
local function lim(x, a, b) return x < a and a or x > b and b or x end
C.NOMI = { "F1", "F2", "F3", "F4", "WL", "WR", "ML", "MR" }                                    -- quattro di fusoliera, due alari, due principali (d)
C.CAP = { F1 = 33224, F2 = 37970, F3 = 25000, F4 = 52209, WL = 17086, WR = 17086, ML = 11000, MR = 11000 }      -- libbre: la somma 204.575 e' (d), la divisione segue i fondo scala delle foto (r)
C.PIENO = 0; for _, c in pairs(C.CAP) do C.PIENO = C.PIENO + c end
C.BRACCIO = { F1 = -36, F2 = -17, ML = -9, MR = -9, WL = 3, WR = 3, F3 = 15, F4 = 30 }          -- piedi dal baricentro a vuoto, positivi verso coda (s): ordine e proporzioni dal disegno sul pannello, ali a 25 gradi
C.ALA = 19.7                                                                                    -- piedi: quanto arretra il serbatoio alare, per il seno della freccia (s)
C.CORDA, C.CG0 = 15.3, 20                                                                       -- piedi (d), % corda a vuoto (s)
C.PORTATA = { F1 = 100, F4 = 100, F2 = 60, F3 = 60, WL = 60, WR = 60 }                          -- pompe di travaso, lb/s (s)
C.PERDITA = 25                                                                                  -- guasto "perdita", lb/s (s): la massa la toglie fm/dcs.cpp, PERDITA
C.RIPRENDE, C.BASSO, C.FERMA = .75, .65, .98                                                    -- principali: il travaso riparte al 75 % (d), avviso sotto il 65 % (d), si ferma quasi al pieno (s)
C.POMPA = { F3 = 451, F2 = 452, WL = 453, WR = 454, F1 = 455, F4 = 456 }                        -- in colonna sotto le valvole FILL con lo stesso nome
C.RIEMPI = { F3 = 443, F2 = 444, WL = 445, WR = 446, F1 = 447, F4 = 448, ML = 449, MR = 450 }
C.SERVITI = { "F1", "F2", "F3", "F4", "WL", "WR" }
local GR = math.pi / 180
-- baricentro voluto: 14 % con gli slat fuori, 28 % a 25 gradi, 32 % a 67,5: valori misurati nei voli di prova (d); in mezzo una retta (s)
function C.previsto(slat, freccia) local p = 28 + 4 * lim((freccia - 25) / 42.5, 0, 1); return p + (14 - p) * slat end
-- campo ammesso (s): dentro il 14-34 % provato in volo (d); piu' le ali sono indietro, meno si puo' stare avanti
function C.limiti(slat, freccia) local k = lim((freccia - 25) / 42.5, 0, 1); local a, b = 14 + 8 * k, 31 + 3 * k; return a + (8 - a) * slat, b + (22 - b) * slat end

function C.nuovo(v)                             -- v(arg) = posizione dell'interruttore
	local s = { mc = 0, q = {}, br = {}, cg = C.CG0, tgt = 28, rif = 28, slat = 0, min = 14, max = 31, secco = { false, false }, scarica = false, riempie = { ML = false, MR = false }, gira = {}, ko = {}, canali = { true, true }, attivo = true, basso = { false, false } }
	s.usc, s.ent, s.imb = {}, {}, 0      -- libbre uscite da ogni serbatoio con la sua pompa, entrate dalla sua valvola, arrivate dal tanker: sommate dall'inizio, per la pagina FUEL
	local q, br = s.q, s.br; for _, n in ipairs(C.NOMI) do q[n] = 0; s.usc[n], s.ent[n] = 0, 0; br[n] = C.BRACCIO[n] end
	local freccia, resto, bil, init = 25, {}, false, false
	function s.cap(n) return C.CAP[n] * (s.k or 1) end                                          -- k > 1 solo se DCS desse piu' del pieno
	function s.momento() local m = s.mc; for n, b in pairs(br) do m = m + q[n] * b end; return m end      -- libbre per piede, armi comprese
	local function peso(gw) return math.max(gw, 150000) * C.CORDA / 100 end                     -- momento di un punto percentuale
	local function baric(gw) return C.CG0 + s.momento() / peso(gw) end
	local function ali(f) freccia = f; local x = C.ALA * (math.sin(f * GR) - math.sin(25 * GR)); br.WL, br.WR = C.BRACCIO.WL + x, C.BRACCIO.WR + x end
	local function sposta(a, b, x) x = math.min(x, q[a], math.max(0, s.cap(b) - q[b])); if x > 0 then q[a], q[b] = q[a] - x, q[b] + x; return x end; return 0 end
	local function pompa(a, b, x) x = sposta(a, b, math.min(x, resto[a] or 0)); if x > 0 then resto[a] = resto[a] - x; s.gira[a] = true; s.usc[a] = s.usc[a] + x; s.ent[b] = s.ent[b] + x end; return x end
	-- fra serbatoi anteriori e posteriori, verso il baricentro voluto: prima la zavorra 1 e 4, poi 2 e 3 se quella non basta
	local function bilancia(gw, si, muovi, una)
		for _, k in ipairs { { "F1", "F4" }, { "F2", "F4" }, { "F1", "F3" }, { "F2", "F3" } } do
			local m = (s.tgt - baric(gw)) * peso(gw); local da, a = k[1], k[2]; if m < 0 then da, a = a, da end
			if math.abs(m) > 1 and si(da, a) and muovi(da, a, m / (br[a] - br[da])) > 0 and una then return end end
	end
	-- distribuzione iniziale (s): principali, zavorra fin dove serve al baricentro, 2 e 3, il resto della zavorra, ali per ultime (sono le prime a svuotarsi)
	function s.riparti(tot, gw, f)
		s.k = math.max(1, tot / C.PIENO); if f then ali(f) end; for _, n in ipairs(C.NOMI) do q[n] = 0 end
		local r = tot; local function versa(l, x) x = math.min(x, r); local t = 0; for _, n in ipairs(l) do t = t + s.cap(n) - q[n] end; if t <= 0 then return end; local k = math.min(1, x / t); for _, n in ipairs(l) do local y = (s.cap(n) - q[n]) * k; q[n] = q[n] + y; r = r - y end end
		versa({ "ML", "MR" }, 1e9); versa({ "F1", "F4" }, 40000); versa({ "F2", "F3" }, 1e9); versa({ "F1", "F4" }, 1e9); versa({ "WL", "WR" }, 1e9)
		bilancia(gw, function() return true end, sposta)
		for _, da in ipairs(baric(gw) < s.tgt and { "F1", "F2" } or { "F4", "F3" }) do for k, a in ipairs { "WL", "WR" } do local m = (s.tgt - baric(gw)) * peso(gw) / (br[a] - br[da]); if m > 1 then sposta(da, a, k == 1 and m / 2 or m) end end end      -- con armi tutte davanti o dietro si usano anche le ali
		s.tot = tot; s.cg = baric(gw); s.riempie.ML, s.riempie.MR = false, false
	end
	local function togli(l, x) local t = 0; for _, n in ipairs(l) do t = t + q[n] end; if t <= 0 then return x end; local k = math.min(1, x / t); for _, n in ipairs(l) do q[n] = q[n] * (1 - k) end; return x - t * k end
	-- tot, gw in libbre; fl = consumo dei motori in lb/s; slat 0-1; amb: ac = corrente alternata, freccia in gradi, perdita = lb/s dall'ala sinistra
	function s.passo(dt, tot, gw, fl, slat, amb)
		amb = amb or {}; local ac = amb.ac ~= false; ali(amb.freccia or freccia); local f = freccia
		local modo = v(435); s.tgt = modo < -.5 and 10 + 50 * lim(v(437), 0, 1) or C.previsto(slat > .5 and 1 or 0, f)
		local sis = v(436); s.attivo = ac and (sis > .5 and s.canali[1] or sis < -.5 and s.canali[2] or math.abs(sis) <= .5 and (s.canali[1] or s.canali[2])) or false
		for n in pairs(s.gira) do s.gira[n] = nil end; for n, p in pairs(C.PORTATA) do resto[n] = ac and not s.ko[n] and v(C.POMPA[n]) > -.5 and p * dt or 0 end
		if not s.tot or math.abs(s.tot - tot) > 3000 then s.riparti(tot, gw); s.slat = slat > .5 and 1 or 0 end
		local d = s.tot - tot; s.tot = tot
		if d < 0 then                                           -- rifornimento: dove le valvole sono aperte o in AUTO, in proporzione al posto libero (s)
			d = -d; for giro = 1, 2 do local t, l = 0, {}
				for _, n in ipairs(C.NOMI) do local p = v(C.RIEMPI[n]); local ok = giro == 2 or (n:sub(1, 1) == "M" and p > .5 or n:sub(1, 1) ~= "M" and p > -.5); local sp = s.cap(n) - q[n]; if ok and sp > 0 then l[n] = sp; t = t + sp end end
				if t > 0 then local x = math.min(d, t); for n, sp in pairs(l) do q[n] = q[n] + x * sp / t; s.ent[n] = s.ent[n] + x * sp / t end; s.imb = s.imb + x; d = d - x end; if d <= 0 then break end end
			if d > 0 then q.F2 = q.F2 + d end
		else
			local perde = math.min(d, (amb.perdita or 0) * dt, q.WL); q.WL = q.WL - perde; d = d - perde
			local a, b = fl[1] + fl[2], fl[3] + fl[4]; local c = s.scarica and math.min(d, (a + b) * dt) or d; local altro = d - c
			local ka = a + b > 0 and a / (a + b) or .5; if v(457) > .5 then ka = q.ML + q.MR > 0 and q.ML / (q.ML + q.MR) or .5 end      -- XFEED: si beve da entrambi
			local xa = math.min(q.ML, c * ka); local xb = math.min(q.MR, c - xa); q.ML, q.MR = q.ML - xa, q.MR - xb; altro = altro + c - xa - xb
			for _, l in ipairs { { "WL", "WR" }, { "F2", "F3" }, { "F1", "F4" }, { "ML", "MR" } } do if altro > 0 then altro = togli(l, altro) end end      -- scarico: prima le ali (d), poi la fusoliera (s)
		end
		-- principali. AUTO: il sistema riparte al 75 % e sceglie da dove; pompa su ON: travasa sempre, verso le valvole aperte a mano o, se non ce ne sono, verso i principali
		local isola = v(461); local premuto = v(462) > .5; local inizio = premuto and not init; init = premuto      -- SEQ INIT: fa ripartire subito il riempimento (s)
		for _, m in ipairs { "ML", "MR" } do local r = q[m] / s.cap(m); if not s.attivo or r >= C.FERMA then s.riempie[m] = false elseif r < C.RIPRENDE or inizio then s.riempie[m] = true end end
		local function aperto(n) return v(C.RIEMPI[n]) > (n:sub(1, 1) == "M" and .5 or -.5) end
		local mano = {}; for _, n in ipairs(C.SERVITI) do if v(C.RIEMPI[n]) > .5 then mano[#mano + 1] = n end end
		for _, n in ipairs(C.SERVITI) do if v(C.POMPA[n]) > .5 then
			if #mano > 0 then local k = 0; for _, a in ipairs(mano) do if a ~= n then k = k + 1 end end; local x = k > 0 and resto[n] / k or 0; for _, a in ipairs(mano) do if a ~= n then pompa(n, a, x) end end
			else local l = n == "WR" and { "MR", "ML" } or { "ML", "MR" }; local x = n:sub(1, 1) == "W" and resto[n] or resto[n] / 2; for _, m in ipairs(l) do if aperto(m) then pompa(n, m, x) end end; if n:sub(1, 1) ~= "W" then for _, m in ipairs(l) do if aperto(m) then pompa(n, m, resto[n]) end end end end end end
		local avanti = s.tgt < baric(gw)                        -- serve alleggerire la coda: si beve prima dietro
		for _, m in ipairs { "ML", "MR" } do if s.riempie[m] and aperto(m) then
			local l = m == "ML" and { "WL", "WR" } or { "WR", "WL" }; local c = avanti and { "F3", "F2" } or { "F2", "F3" }; local z = avanti and { "F4", "F1" } or { "F1", "F4" }
			if isola > .5 then l = { l[1], l[2], z[1], c[1], c[2], z[2] } else l[3], l[4] = c[1], c[2]; if isola > -.5 then l[5], l[6] = z[1], z[2] end end      -- BLST TK ISLN: CL esclude la zavorra, OPEN la fa lavorare come gli altri (s)
			local quante = q[m] < .70 * s.cap(m) and 2 or 1; for _, n in ipairs(l) do if quante > 0 and math.abs(v(C.POMPA[n])) <= .5 and q[n] > 0 and (resto[n] or 0) > 0 then if pompa(n, m, C.PORTATA[n] * dt / (s.riempie.ML and s.riempie.MR and n:sub(1, 1) ~= "W" and 2 or 1)) > 0 then quante = quante - 1 end end end end end
		-- baricentro
		local e = math.abs(s.tgt - baric(gw)); if e > .15 then bil = true elseif e < .03 then bil = false end
		if s.attivo and bil then bilancia(gw, function(da, a) return v(C.POMPA[da]) > -.5 and v(C.RIEMPI[a]) > -.5 and (isola > -.5 or da:match "[23]" and a:match "[23]") end, pompa, true) end
		s.cg = baric(gw); local x = v(457) > .5
		s.secco[1], s.secco[2] = q.ML < 20 and not (x and q.MR >= 20), q.MR < 20 and not (x and q.ML >= 20)
		s.basso[1], s.basso[2] = q.ML < C.BASSO * s.cap "ML", q.MR < C.BASSO * s.cap "MR"
		s.scarica = ac and v(458) > .5 and v(459) > .5 and tot - q.ML - q.MR > 500 or false      -- i principali non si scaricano (s)
		-- riferimento per il volo: la parte dovuta agli slat cambia al passo che il travaso sa tenere, quella dovuta alle ali subito
		local passo = .9 * 100 * (C.BRACCIO.F4 - C.BRACCIO.F1) / peso(gw) / 14 * dt; s.slat = lim(slat > .5 and 1 or 0, s.slat - passo, s.slat + passo)
		s.rif = C.previsto(s.slat, f); s.min, s.max = C.limiti(s.slat, f); s.fuori = s.cg < s.min or s.cg > s.max
	end
	-- libbre che i serbatoi con la valvola FILL aperta (o in AUTO) possono ancora prendere dal tanker
	function s.posto() local t = 0; for _, n in ipairs(C.NOMI) do local p = v(C.RIEMPI[n]); if n:sub(1, 1) == "M" and p > .5 or n:sub(1, 1) ~= "M" and p > -.5 then t = t + math.max(0, s.cap(n) - q[n]) end end; return t end
	function s.scelta()                                         -- contatori QTY secondo SEL TK
		local k = math.floor(v(465) * 10 + .5); local p = ({ [2] = { "F2", "F3" }, [3] = { "WL", "WR" }, [4] = { "F1", "F4" }, [5] = { "ML", "MR" } })[k]
		if p then return q[p[1]], q[p[2]] end; return 0, 0      -- serbatoi nelle stive: non installati
	end
	return s
end
return C
