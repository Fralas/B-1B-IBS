-- Schermo centrale scorrevole. Si accende da solo quando e' tutto fuori: prima l'avvio, poi LAPTOP SELECT decide: AFT = ripetizione del video del pod visto dall'OSO, senza comandi; FWD = tablet a tocco.
-- Che cosa mostri davvero quello schermo non e' pubblico: pagine e aspetto sono una scelta nostra, chiesta dall'utente. I dati sono quelli veri della simulazione.
-- Zone di tocco (blender/tablet.py): 1-5 in alto (BACK, PREV, NEXT, BRT -, BRT +), 6-13 schede in basso, 14-49 caselle, 12 righe x 3 colonne. Comandi 4910 + zona, argomenti 2700 + zona.
local T = {}
T.COM, T.ARG, T.ZONE, T.RIGHE = 4910, 2700, 49, 12
T.SCHEDE = { "CHKLIST", "FAULTS", "DATA", "MEMO", "AIRPORTS", "CHARTS", "MAP", "ROUTE" }
T.SCALE = { 2, 5, 10, 20, 40, 80, 160, 320 }      -- miglia dal centro al bordo alto; da 5 in su sono le stesse dei TSD e hanno la carta sotto
T.N_PI, T.N_RT, T.N_PT, T.N_AP = 6, 24, 16, 12      -- piste, tratti, punti, aeroporti disegnati
T.CX, T.CY, T.MX, T.MY, T.R = -1.6, .065, 3.18, 2.92, 2.6      -- riquadro della carta, pollici dal centro dello schermo
T.CORSA, T.BOOT, T.CAMBIO = 1 / .42, 6.5, .8      -- secondi: apertura (genera_mod.py, scorri), avvio, cambio di sorgente
T.N_BOOT = 11
local FT, KT, KG = 3.28084, 1.94384, 2.20462
local BIANCO, VERDE, GIALLO, ROSSO, CIANO, GRIGIO = 1, 2, 3, 4, 5, 6

function T.testi()
	local t = { "TB_TIT", "TB_ORA", "TB_PG", "TB_SCT", "TB_SRC" }; for i = 1, T.RIGHE * 3 do t[#t + 1] = "TB_C" .. i end; for i = 1, T.RIGHE do t[#t + 1] = "TB_D" .. i end
	for i = 1, T.N_BOOT do t[#t + 1] = "TB_B" .. i end; for i = 1, T.N_PT do t[#t + 1] = "TB_P" .. i .. "_T" end; for i = 1, T.N_AP do t[#t + 1] = "TB_A" .. i .. "_T" end; for i = 1, T.N_PI do t[#t + 1] = "TB_R" .. i .. "_T"; t[#t + 1] = "TB_R" .. i .. "_V" end; return t
end

function T.collega(e, N, nav, S, X, D)
	local fm, amb, testi = e.fm, X.amb, dofile(AVIO_CARTELLA .. "tablet_testi.lua"); local lim = N.lim
	local function v(a) return tonumber(e.arg[a] and e.stato[e.arg[a]]) or 0 end
	local function su(s, n) return s:upper():gsub("[^\32-\126]", ""):sub(1, n or 80) end
	local function gradi(a) return ("%03.0f"):format(math.floor((a - (S.decl or 0)) * 180 / math.pi + .5) % 360) end      -- gradi bussola MAGNETICI (vero - declinazione)
	local function nm(d) d = d / N.NM; return d < 100 and ("%.1f"):format(d) or ("%.0f"):format(d) end
	local function ora() local s = amb.ora and amb.ora() or 0; return s % 86400 end
	local function hm(s) return ("%02d:%02d"):format(s / 3600 % 24, s / 60 % 60) end
	local function dms(g, p, m) local h = g < 0 and m or p; g = math.abs(g); local q = math.floor(g * 6000 + .5); return ("%s%02d*%05.2f'"):format(h, math.floor(q / 6000), q % 6000 / 100) end
	local t = { stato = 0, t = 0, aperto = 0, brt = 1, scheda = 1, pila = {}, pagina = 1, guasti = {}, storia = {}, spunte = {} }
	X.lum.LUM_TAB = 1

	-- ------------------------------------------------------------ contesto per liste e guasti
	local c = { v = v, fm = fm, S = S, comb = X.imp.comb }
	function c.portelli() local m = 0; for _, a in ipairs(amb.portelli) do m = math.max(m, e.est(a) or 0) end; return m end
	function c.punti() return #nav.fp end
	function c.ins(i, fatto) local q = X.posto.ins["INS " .. i]; if fatto then return q.err ~= nil end; return q.on end
	function c.taglio() local q = X.imp.taglio; return q[1] or q[2] or q[3] or q[4] or false end
	function c.rossi() local n = 0; for _, g in ipairs(t.guasti) do if g.liv == ROSSO then n = n + 1 end end; return n end

	-- ------------------------------------------------------------ guasti: condizioni vere della simulazione. { nome, gravita', secondi prima di dichiararlo, condizione, lista di emergenza }
	local G = {}; local function g_(n, liv, att, f, l) G[#G + 1] = { n = n, liv = liv, att = att, f = f, lista = l, t = 0 } end
	local gira = {}; local function acceso(i) return fm("N2" .. i) > .55 end
	for i = 1, 4 do
		g_("ENG " .. i .. " FIRE", ROSSO, .2, function() return fm("FUOCO" .. i) > .5 end, "ENGINE FIRE")
		g_("ENG " .. i .. " FLAMEOUT", ROSSO, 1, function() if acceso(i) then gira[i] = true elseif S.terra and fm("N2" .. i) < .2 then gira[i] = false end; return gira[i] and not S.terra and not acceso(i) or false end, "ENGINE FAILURE")
		g_("ENG " .. i .. " OVERTEMP", ROSSO, 5, function() return acceso(i) and fm("EGT" .. i) > 970 end, "ENGINE FAILURE")
		g_("ENG " .. i .. " OIL PRESS LOW", ROSSO, 10, function() return acceso(i) and fm("OLIO" .. i) < 13 end, "ENGINE FAILURE")
		g_("ENG " .. i .. " OIL QTY LOW", GIALLO, 5, function() return acceso(i) and fm("OLIOQ" .. i) < .25 end)
		g_("HYD " .. i .. " PRESS LOW", GIALLO, 3, function() return acceso(i) and fm("PSI" .. i) < 2500 end, "HYDRAULIC FAILURE")
		g_("HYD " .. i .. " QTY LOW", GIALLO, 5, function() return fm("HQTY" .. i) < ((i == 1 or i == 4) and 3 or 5) end, "HYDRAULIC FAILURE")
	end
	for k, i in ipairs { 1, 2, 4 } do g_("GEN " .. i .. " OFF LINE", GIALLO, 5, function() return acceso(i) and fm("GV" .. k) < 200 end, "GENERATOR FAILURE") end
	g_("ONE GENERATOR LEFT", ROSSO, 4, function() return fm "LIVELLO" == 3 end, "GENERATOR FAILURE"); g_("ON EMERGENCY GENERATOR", ROSSO, 2, function() return fm "LIVELLO" == 2 end, "GENERATOR FAILURE")
	local function volo() return not S.terra end
	g_("CABIN ALTITUDE HIGH", ROSSO, 3, function() local s = X.soffitto and X.soffitto(); return volo() and s and s.cab and s.cab > 12000 or false end, "CABIN PRESSURE LOSS")
	g_("L MAIN FUEL LOW", GIALLO, 2, function() return c.comb.tot and c.comb.basso[1] or false end, "FUEL / CG FAILURE"); g_("R MAIN FUEL LOW", GIALLO, 2, function() return c.comb.tot and c.comb.basso[2] or false end, "FUEL / CG FAILURE")      -- sotto il 65 % [Combat Edge 2010]
	g_("TOTAL FUEL BELOW 25000 LB", GIALLO, 5, function() return S.carb > 0 and S.carb < 25000 end); g_("BINGO FUEL", GIALLO, 1, function() return X.fuel and X.fuel.sotto() or false end); g_("FUEL DUMP ON", GIALLO, 1, function() return c.comb.scarica or false end)
	g_("CG OUT OF LIMITS", ROSSO, 2, function() return volo() and c.comb.tot and c.comb.fuori or false end, "FUEL / CG FAILURE"); g_("FCGMS FAIL", GIALLO, 2, function() return c.comb.tot and not c.comb.attivo and fm "LIVELLO" > 2.5 or false end, "FUEL / CG FAILURE")      -- il secondo testo e' nostro
	for a, n in pairs { [518] = "PITCH", [519] = "ROLL", [520] = "YAW", [521] = "SPOILER" } do g_(n .. " AUG OFF", GIALLO, 1, function() return v(a) < -.5 end) end
	for k, n in pairs { SCAS_B = "PITCH", SCAS_R = "ROLL", SCAS_Y = "YAW" } do g_(n .. " SCAS 1 CH", GIALLO, 1, function() return fm "ATTIVO" > .5 and math.abs(fm(k) - 1) < .1 end) end      -- una centralina guasta: testo nostro
	g_("SMCS OFF", GIALLO, 1, function() return v(524) < -.5 end); g_("ANTI-SKID OFF", GIALLO, 1, function() return v(508) < -.5 end); g_("FLAP / SLAT POWER OFF", GIALLO, 1, function() return v(517) < -.5 end, "WING / FLAP FAILURE")
	g_("FLAP LOCK, WINGS AFT OF 20*", GIALLO, 3, function() return fm "FLAP_CMD" >= 2 and fm "FRECCIA" > 20.6 end, "WING / FLAP FAILURE")
	g_("RAD ALT OFF", GIALLO, 5, function() return v(481) < .05 end); g_("TER FLW FLY UP", ROSSO, .2, function() local a = X.afcs; return a.tf_on and a.ps == "TER FLW" and S.tfr.causa ~= nil or false end)
	g_("GEAR SPEED", GIALLO, .5, function() return volo() and (S.carrello_pos or 0) > .05 and S.cas * KT > 280 end); g_("FLAP SPEED", GIALLO, .5, function() return volo() and (S.flap or 0) > .05 and S.cas * KT > 235 end)
	g_("BAY DOOR SPEED", GIALLO, .5, function() return c.portelli() > .02 and S.cas * KT > 495 end)
	g_("STALL WARNING", ROSSO, .2, function() return S.stallo and volo() end, "STALL / LOSS OF CONTROL"); g_("BATTERY OFF", GIALLO, 1, function() return v(2025) > -.5 end); g_("BATTERY LOW", ROSSO, 2, function() return fm "BARRE" > 0 and math.min(fm "BATF", fm "BATA") < .25 end, "GENERATOR FAILURE")
	for k, i in ipairs { 1, 2, 4 } do g_("GEN " .. i .. " TRIPPED", GIALLO, .5, function() return math.floor(fm "GKO" / 2 ^ (k - 1)) % 2 == 1 end, "GENERATOR FAILURE") end
	for k, l in ipairs { "L", "R" } do for b, s in ipairs { "OVERTEMP", "UNDERSPEED" } do g_("APU " .. l .. " SHUTDOWN, " .. s, GIALLO, .2, function() return fm("APUB" .. k) == b end) end end
	g_("AVIONICS HOT", GIALLO, 5, function() local a = X.avviamento; return a and a.caldo() or false end, "AVIONICS OVERHEAT")
	function t.controlla(dt)
		t.guasti = {}; for _, g in ipairs(G) do
			if g.f() then g.t = g.t + dt; if g.t >= g.att and not g.on then g.on = { n = g.n, liv = g.liv, da = ora(), lista = g.lista }; table.insert(t.storia, 1, g.on); if #t.storia > 60 then table.remove(t.storia) end end
			else g.t = 0; if g.on then g.on.a = ora(); g.on = nil end end
			if g.on then t.guasti[#t.guasti + 1] = g.on end end
		table.sort(t.guasti, function(a, b) if a.liv ~= b.liv then return a.liv == ROSSO end; if a.da ~= b.da then return a.da > b.da end; return a.n < b.n end)
	end

	-- ------------------------------------------------------------ composizione di una pagina: caselle con testo, colore e azione al tocco
	local C, DX, AZ, titolo, vista, pagine      -- caselle, testi a destra, azioni, titolo, carta da disegnare, numero di pagine
	local function pulisci() C, DX, AZ, titolo, vista, pagine = {}, {}, {}, "", nil, 1 end
	local function casella(r, k, s, col, f, scelta) local i = (r - 1) * 3 + k; C[i] = { su(s, k == 3 and 29 or 82), col or BIANCO, f and (scelta and 2 or 1) or 0 }; if f then AZ[i] = f end end
	local function riga(r, a, b, col, col2, f) C[(r - 1) * 3 + 1] = { su(a, 80), col or BIANCO, 0 }; if b and b ~= "" then DX[r] = { su(b, 60), col2 or col or VERDE } end; if f then for k = 1, 3 do AZ[(r - 1) * 3 + k] = f end end end
	local function apri(p) t.pila[#t.pila + 1] = p; t.pagina = 1 end
	-- elenco a pagine: n righe utili da r0; scrivi(r, voce, indice)
	local function elenco(l, r0, r1, scrivi) local n = r1 - r0 + 1; pagine = math.max(1, math.ceil(#l / n)); t.pagina = lim(t.pagina, 1, pagine); for r = 1, n do local i = (t.pagina - 1) * n + r; if l[i] then scrivi(r0 + r - 1, l[i], i) end end end
	local function griglia(l, r0, r1, scrivi) local n = (r1 - r0 + 1) * 3; pagine = math.max(1, math.ceil(#l / n)); t.pagina = lim(t.pagina, 1, pagine); for k = 1, n do local i = (t.pagina - 1) * n + k; if l[i] then scrivi(r0 + math.floor((k - 1) / 3), (k - 1) % 3 + 1, l[i], i) end end end

	-- ------------------------------------------------------------ CHKLIST
	local function fatta(l, i) local q = l[i]; if q[3] then return q[3](c) and true or false end; return (t.spunte[l.n] or {})[i] or false end
	local function resta(l) local n = 0; for i = 1, #l do if not fatta(l, i) then n = n + 1 end end; return n end
	local function lista(k)
		return function() local l = testi.LISTE[k]; titolo = l.n; local prima
			elenco(l, 1, 11, function(r, q, i) local ok = fatta(l, i); if not ok and not prima then prima = i end
				riga(r, (ok and "[X] " or "[ ] ") .. q[1], q[2], ok and VERDE or prima == i and CIANO or BIANCO, ok and VERDE or prima == i and CIANO or BIANCO, not q[3] and function() local s = t.spunte[l.n] or {}; t.spunte[l.n] = s; s[i] = not s[i] or nil end or nil) end)
			local n = resta(l); casella(12, 1, "RESET", BIANCO, function() t.spunte[l.n] = nil end); casella(12, 2, n == 0 and "COMPLETE" or n .. " TO GO", n == 0 and VERDE or GIALLO)
			local p = testi.LISTE[k + 1]; if p and not p.em == not l.em then casella(12, 3, "NEXT: " .. p.n, BIANCO, function() t.pila[#t.pila] = lista(k + 1); t.pagina = 1 end) end end
	end
	local function apri_lista(n) for k, l in ipairs(testi.LISTE) do if l.n == n then t.scheda = 1; t.pila = { }; apri(lista(k)); return end end end
	local radice = {}
	radice[1] = function() titolo = "CHECKLISTS"; local r = 1; casella(1, 1, "NORMAL", GRIGIO); casella(7, 1, "EMERGENCY", ROSSO); local a, b = 0, 0
		for k, l in ipairs(testi.LISTE) do local i; if l.em then i = b; b = b + 1; r = 8 else i = a; a = a + 1; r = 2 end; local ok = not l.em and resta(l) == 0; casella(r + math.floor(i / 3), i % 3 + 1, l.n, ok and VERDE or l.em and GIALLO or BIANCO, function() apri(lista(k)) end) end
		riga(12, "SIMULATOR USE ONLY. WRITTEN FOR THIS MOD, NOT THE USAF CHECKLIST", nil, GRIGIO) end
	-- ------------------------------------------------------------ FAULTS
	radice[2] = function() titolo = "FAULTS"; local st = t.vedi_storia; casella(1, 1, "ACTIVE " .. #t.guasti, #t.guasti > 0 and (c.rossi() > 0 and ROSSO or GIALLO) or VERDE, function() t.vedi_storia = false; t.pagina = 1 end, not st); casella(1, 2, "LOG " .. #t.storia, BIANCO, function() t.vedi_storia = true; t.pagina = 1 end, st)
		if st then casella(1, 3, "CLEAR LOG", BIANCO, function() local r = {}; for _, q in ipairs(t.storia) do if not q.a then r[#r + 1] = q end end; t.storia = r end) end
		local l = st and t.storia or t.guasti; if #l == 0 then riga(3, st and "LOG EMPTY" or "NO ACTIVE FAULTS", nil, VERDE) end
		elenco(l, 2, 11, function(r, q) local col = q.a and GRIGIO or q.liv; riga(r, hm(q.da) .. "  " .. q.n, (q.a and "CLEARED " .. hm(q.a) or "ACTIVE") .. (q.lista and "  >" or ""), col, col, q.lista and function() apri_lista(q.lista) end) end)
		riga(12, "TOUCH A LINE WITH > TO OPEN ITS CHECKLIST", nil, GRIGIO) end
	-- ------------------------------------------------------------ DATA
	local function tabella(q) return function() titolo = q.n; elenco(q, 1, 11, function(r, x) riga(r, x[1], x[2], BIANCO, VERDE) end); if q.nota then riga(12, q.nota, nil, GRIGIO) end end end
	local function motori() titolo = "ENGINES"; riga(1, "            ENG 1      ENG 2      ENG 3      ENG 4", nil, GRIGIO)
		local function r_(r, n, f) local s = ("%-11s"):format(n); for i = 1, 4 do s = s .. (" %-10s"):format(f(i)) end; riga(r, s) end
		r_(2, "CORE RPM", function(i) return ("%.0f %%"):format(fm("N2" .. i) * 100) end); r_(3, "FAN RPM", function(i) return ("%.0f %%"):format(fm("N1" .. i) * 100) end); r_(4, "TEMP", function(i) return ("%.0f*C"):format(fm("EGT" .. i)) end); r_(5, "FF KPPH", function(i) return ("%.1f"):format(fm("FF" .. i) * 7.93664) end)
		r_(6, "OIL PSI", function(i) return ("%.0f"):format(fm("OLIO" .. i)) end); r_(7, "OIL QTY", function(i) return ("%.0f %%"):format(fm("OLIOQ" .. i) * 100) end); r_(8, "HYD PSI", function(i) return ("%.0f"):format(fm("PSI" .. i)) end); r_(9, "HYD GAL", function(i) return ("%.1f"):format(fm("HQTY" .. i)) end)
		r_(10, "GEN VOLT", function(i) local k = ({ 1, 2, false, 3 })[i]; return k and ("%.0f"):format(fm("GV" .. k)) or "-" end); riga(11, ("APU         L %.0f %%      R %.0f %%"):format(fm "APU1" * 100, fm "APU2" * 100)) end
	local function rete() titolo = "POWER AND APU"; local b = fm "BARRE"; local function si(n) return math.floor(b / n) % 2 == 1 end; local function r_(r, n, x, ok) riga(r, n, x, BIANCO, ok and VERDE or GIALLO) end; local P, a = X.posto.ins, X.avviamento
		r_(1, "AC BUS 1 - 4", si(1) and "ON" or "OFF", si(1)); r_(2, "ESSENTIAL AC BUS", si(16) and "ON" or "OFF", si(16)); r_(3, "DC BUS FWD / AFT", ("%.0f V / %.0f V"):format(fm "DCV", fm "DCV2"), si(32) and si(64)); r_(4, "BATTERY FWD / AFT", ("%.0f %% / %.0f %%"):format(fm "BATF" * 100, fm "BATA" * 100), math.min(fm "BATF", fm "BATA") > .25)
		r_(5, "GEN 1 / 2 / 4", (si(512) and "ON" or "OFF") .. " / " .. (si(1024) and "ON" or "OFF") .. " / " .. (si(2048) and "ON" or "OFF"), si(512) and si(1024) and si(2048)); r_(6, "EXT PWR / EMERG GEN", (si(128) and "ON" or "OFF") .. " / " .. (si(256) and "ON" or "OFF"), true)
		r_(7, "LOAD / LOAD MODE", ("%.0f KW / LM %d"):format(fm "KW", fm "MODO"), fm "MODO" == 4)
		for k, l in ipairs { "L", "R" } do r_(7 + k, "APU " .. l, ("%.0f %%  %.0f*C  ACCUM %.0f %%"):format(fm("APU" .. k) * 100, fm("APUT" .. k), fm("APUC" .. k) * 100), fm("APUB" .. k) == 0) end
		local function ins(q) return not q.on and "OFF" or q.t > 0 and ("ALIGN %.0f S"):format(q.t) or "READY" end; r_(10, "INS 1 / INS 2", ins(P["INS 1"]) .. " / " .. ins(P["INS 2"]), P["INS 1"].err and P["INS 2"].err); if a then r_(11, "AVIONICS TEMP", ("%.0f*C  %s"):format(a.temp, a.raffredda and "COOLING ON" or "NO COOLING"), not a.caldo()) end end
	local function carburante() titolo = "FUEL AND BALANCE"; local q, s = c.comb.q, c.comb; for i, n in ipairs { { "F1", "FUS 1" }, { "F2", "FUS 2" }, { "F3", "FUS 3" }, { "F4", "FUS 4" }, { "WL", "LEFT WING" }, { "WR", "RIGHT WING" }, { "ML", "LEFT MAIN" }, { "MR", "RIGHT MAIN" } } do riga(i, n[2], ("%.0f LB"):format(q[n[1]]), BIANCO, VERDE) end
		riga(9, "TOTAL FUEL", ("%.0f LB"):format(S.carb), BIANCO, VERDE); riga(10, "GROSS WEIGHT", ("%.0f LB"):format(fm "MASSA" * KG), BIANCO, VERDE); riga(11, "CG / TARGET", ("%.1f %% / %.1f %%"):format(s.cg, s.tgt), BIANCO, s.fuori and ROSSO or VERDE); riga(12, "CG LIMITS NOW / FCGMS", ("%.1f - %.1f %% / %s"):format(s.min, s.max, s.attivo and "AUTO" or "OFF"), BIANCO, s.attivo and VERDE or GIALLO) end
	local function autonomia() local f = S.flusso; if f < .5 then return end; local h = S.carb / f / 3600; return h, S.gs * KT * h end
	local function volo_() titolo = "FLIGHT DATA"; local h, m = autonomia(); local w = amb.meteo(); local r = 0; local function a(n, x, k) r = r + 1; riga(r, n, x, BIANCO, k or VERDE) end
		a("CAS / MACH", ("%.0f KT / %.2f"):format(S.cas * KT, S.mach)); a("GROUND SPEED / TRACK", ("%.0f KT / %s*"):format(S.gs * KT, gradi(S.trk))); a("ALTITUDE / RADAR", ("%.0f FT / %s"):format(S.quota * FT, S.ralt and ("%.0f FT"):format(S.ralt * FT) or "---")); a("AOA / LOAD FACTOR", ("%.1f* / %.1f G"):format(S.alfa or 0, S.nz or 1)); a("MIN SPEED NOW", (S.vmin or 0) > 0 and volo() and ("%.0f KT"):format(S.vmin * KT) or "---")
		a("WIND", ("%s* / %.0f KT"):format(gradi(w.vento[1]), w.vento[2])); a("OUTSIDE AIR / QNH", ("%.0f*C / %.2f"):format(w.t, w.qnh)); a("WING SWEEP", ("%.0f*"):format(fm "FRECCIA")); a("FUEL FLOW", ("%.1f KPPH"):format(S.flusso * 3.6)); a("ENDURANCE AT THIS FLOW", h and N.hms(math.min(h, 90) * 3600) or "---"); a("RANGE AT THIS SPEED", m and S.gs > 40 and ("%.0f NM"):format(m) or "---") end
	local function carico() titolo = "BAYS AND LOAD"; local l, tot = amb.stive() or {}, 0; for i, n in ipairs { "FORWARD BAY", "INTERMEDIATE BAY", "AFT BAY" } do local q = l[i]; tot = tot + (q and q.lb or 0); riga(i, n, q and q.s and q.n > 0 and ("%d X %s  %.0f LB"):format(q.n, q.s, q.lb) or "EMPTY", BIANCO, VERDE); riga(i + 4, n .. " DOORS", ({ [0] = "CLOSED", "MOVING", "OPEN" })[(function(p) return p > .99 and 2 or p > .01 and 1 or 0 end)(e.est(amb.portelli[i]) or 0)], BIANCO, VERDE) end
		riga(8, "TOTAL LOAD", ("%.0f LB"):format(tot), BIANCO, VERDE); riga(9, "TARGETING POD", amb.pod() and "FITTED" or "NOT FITTED", BIANCO, VERDE) end
	radice[3] = function() titolo = "AIRCRAFT DATA"; local l = { { "FLIGHT DATA", volo_ }, { "ENGINES", motori }, { "POWER AND APU", rete }, { "FUEL AND BALANCE", carburante }, { "BAYS AND LOAD", carico } }; for _, q in ipairs(testi.DATI) do l[#l + 1] = { q.n, tabella(q) } end; griglia(l, 1, 11, function(r, k, q) casella(r * 2 - 1, k, q[1], BIANCO, function() apri(q[2]) end) end) end
	-- ------------------------------------------------------------ MEMO: promemoria fissi, cronometro e note dell'utente (Saved Games\...\B1B_note.txt)
	local crono = { t = 0 }
	local function note() titolo = "MY NOTES"; if not t.note then t.note = {}; local f = e.note and io and io.open and io.open(e.note, "r"); if f then for s in f:lines() do s = s:gsub("[\r\t]", " "); repeat t.note[#t.note + 1] = s:sub(1, 80); s = s:sub(81) until s == "" or #t.note > 400 end; f:close() end end
		if #t.note == 0 then riga(1, "NO NOTES FOUND"); riga(3, "WRITE THEM IN A TEXT FILE CALLED B1B_NOTE.TXT", nil, GRIGIO); riga(4, "IN SAVED GAMES, INSIDE THE DCS FOLDER", nil, GRIGIO) end; elenco(t.note, 1, 11, function(r, s) riga(r, s) end); casella(12, 1, "READ AGAIN", BIANCO, function() t.note = nil end) end
	radice[4] = function() titolo = "MEMO"; local l = { { "MY NOTES", note } }; for _, q in ipairs(testi.MEMO) do l[#l + 1] = { q.n, tabella(q) } end; griglia(l, 1, 4, function(r, k, q) casella(r * 2 - 1, k, q[1], BIANCO, function() apri(q[2]) end) end)
		riga(9, "STOPWATCH", nil, GRIGIO); casella(9, 2, N.hms(crono.t), crono.on and VERDE or BIANCO); casella(10, 1, crono.on and "STOP" or "START", BIANCO, function() crono.on = not crono.on end); casella(10, 2, "ZERO", BIANCO, function() crono.t = 0 end) end
	-- ------------------------------------------------------------ AIRPORTS
	local function aeroporti() return amb.vicini(400, "APT") end
	local function nome(a) return a.nome and a.nome ~= a.n and a.n .. "  " .. a.nome or a.n end
	local function ils(a, p) for _, b in ipairs(X.ILS) do if not b.gs and N.dist(b, a) < 6000 and math.abs(N.gira(b.dir - p.hdg)) < .12 then return b end end end
	local function tacan(a) local m, r = 8000; for _, q in ipairs(amb.vicini(400, "NAV")) do if q.canale and N.dist(q, a) < m then r, m = q, N.dist(q, a) end end; return r end
	local function vento(p) local w = amb.meteo().vento; local d = w[1] - p.hdg; return w[2] * math.cos(d), w[2] * math.sin(d) end      -- in prua, da destra
	local carta
	local function scheda(a) return function() titolo = nome(a); local la, lo = amb.geo(a.x, a.z); riga(1, "BEARING / DISTANCE", ("%s* / %s NM"):format(gradi(N.brg(S, a)), nm(N.dist(S, a))), BIANCO, VERDE); riga(2, "POSITION", la and dms(la, "N", "S") .. "  " .. dms(lo, "E", "W") or "", BIANCO, VERDE); riga(3, "ELEVATION", ("%.0f FT"):format((a.alt or 0) * FT), BIANCO, VERDE)
		local k = tacan(a); riga(4, "TACAN", k and ("%s  CH %d%s"):format(k.n, k.canale, k.banda == "Y" and "Y" or "X") or "NONE", BIANCO, VERDE); riga(5, "RWY   COURSE   LENGTH      ILS        WIND NOW AT THE AIRCRAFT", nil, GRIGIO)
		elenco(amb.piste(a), 6, 11, function(r, p) local b = ils(a, p); local w, x = vento(p); riga(r, ("%-5s %s*     %-11s %-10s %s %.0f KT, CROSS %.0f %s"):format(p.n, gradi(p.hdg), ("%.0f FT"):format(p.lun), b and ("%.2f"):format(b.f / 100) or "-", w >= 0 and "HEAD" or "TAIL", math.abs(w), math.abs(x), x >= 0 and "R" or "L"), nil, w >= 0 and BIANCO or GRIGIO) end)
		casella(12, 1, "CHART", BIANCO, function() t.scheda = 6; t.pila = {}; apri(carta(a)) end) end end
	local function scegli(f) return function(r, k, a) casella(r, k, ("%s %s"):format(nm(N.dist(S, a)), nome(a)), BIANCO, function() apri(f(a)) end) end end
	radice[5] = function() titolo = "AIRPORTS, NEAREST FIRST (NM)"; local l = aeroporti(); if #l == 0 then riga(2, "NO AIRPORT DATA") end; griglia(l, 1, 12, scegli(scheda)) end
	-- ------------------------------------------------------------ CHARTS e MAP
	local function zoom(q, r) casella(r, 3, "ZOOM +", BIANCO, function() q.sc = math.max(1, q.sc - 1) end); casella(r + 1, 3, "ZOOM -", BIANCO, function() q.sc = math.min(#T.SCALE, q.sc + 1) end) end
	local function punto(b) if b.x then return b end; local x, z = amb.metri(b.la, b.lo); return x and { n = b.n, x = x, z = z, alt = b.alt, vmax = b.vmax } end
	local function adatta(q, l) local m = 0; for _, b in ipairs(l) do m = math.max(m, math.abs(b.x - q.x) / T.MY * T.R, math.abs(b.z - q.z) / T.MX * T.R) end; q.sc = #T.SCALE; for i = #T.SCALE, 1, -1 do if T.SCALE[i] * N.NM >= m * 1.05 then q.sc = i end end end
	local function procedura(a, p) local q = { x = a.x, z = a.z, sc = 4, a = a, punti = {} }; for _, b in ipairs(p) do local w = punto(b); if w then q.punti[#q.punti + 1] = w end end; adatta(q, q.punti)
		return function() titolo = a.n .. "  " .. p.n .. (p.rwy ~= "" and "  RWY " .. p.rwy or ""); vista = q; zoom(q, 1); casella(3, 3, "POINT    FT        MAX KT", GRIGIO); elenco(q.punti, 4, 10, function(r, w) casella(r, 3, ("%-9s%-10s%s"):format(w.n, w.alt and ("%.0f"):format(w.alt * FT) or "", w.vmax or ""), CIANO) end); if p.nota and p.nota ~= "" then casella(11, 3, p.nota, GIALLO) end; casella(12, 3, "SIMULATOR USE ONLY", GRIGIO) end end
	function carta(a) local q = { x = a.x, z = a.z, sc = 1, a = a, punti = {} }; local pr = amb.procedure(a)
		return function() titolo = nome(a); vista = q; zoom(q, 1); casella(3, 3, "INFO", BIANCO, function() t.scheda = 5; t.pila = {}; apri(scheda(a)) end); local l = {}
			for _, k in ipairs { "SID", "STAR", "ILS", "EXIT", "ENTRY" } do for _, p in ipairs(pr and pr[k] or {}) do l[#l + 1] = { k, p } end end
			if #l == 0 then casella(5, 3, "NO PROCEDURES ON FILE", GRIGIO) end; elenco(l, 4, 12, function(r, x) casella(r, 3, x[1] .. " " .. x[2].n .. (x[2].rwy ~= "" and " " .. x[2].rwy or ""), BIANCO, function() apri(procedura(a, x[2])) end) end) end end
	radice[6] = function() titolo = "CHARTS (GREEN = PROCEDURES ON FILE)"; local l = {}; for _, a in ipairs(aeroporti()) do local p = amb.procedure(a); l[#l + 1] = { a, p and true or false } end; if #l == 0 then riga(2, "NO AIRPORT DATA") end; griglia(l, 1, 12, function(r, k, q) casella(r, k, nome(q[1]), q[2] and VERDE or BIANCO, function() apri(carta(q[1])) end) end) end
	local mappa = { sc = 4, segue = true }
	radice[7] = function() titolo = "MAP, NORTH UP"; vista = mappa; if mappa.segue or not mappa.x then mappa.x, mappa.z = S.x, S.z end; mappa.punti, mappa.rotta = nav.fp, true; zoom(mappa, 1); casella(3, 3, "FOLLOW AIRCRAFT", mappa.segue and VERDE or BIANCO, function() mappa.segue = true end, mappa.segue)
		local function s(r, n, x, z) casella(r, 3, n, BIANCO, function() local d = T.SCALE[mappa.sc] * N.NM * .6; mappa.segue = false; mappa.x, mappa.z = mappa.x + x * d, mappa.z + z * d end) end; s(5, "NORTH", 1, 0); s(6, "SOUTH", -1, 0); s(7, "WEST", 0, -1); s(8, "EAST", 0, 1)
		local w = nav.fp[nav.att]; if w then casella(10, 3, "TO " .. w.n, CIANO); casella(11, 3, ("%s* %s NM"):format(gradi(N.brg(S, w)), nm(N.dist(S, w))), CIANO) end end
	-- ------------------------------------------------------------ ROUTE
	radice[8] = function() titolo = "ROUTE"; if #nav.fp == 0 then riga(1, "NO FLIGHT PLAN. ENTER IT ON THE CDU"); return end; riga(1, "WPT          CRS     LEG NM    TOTAL NM", "ETA      FUEL KLB", GRIGIO, GRIGIO)
		local l, p, d = {}, S, 0; for i, w in ipairs(nav.fp) do local q = { i = i, w = w }; if i >= nav.att then q.brg, q.leg = N.brg(p, w), N.dist(p, w); d = d + q.leg; q.d = d; p = w end; l[i] = q end
		if t.pagina == 1 and not t.rotta_vista then t.rotta_vista = true; t.pagina = math.max(1, math.ceil(nav.att / 11)) end
		elenco(l, 2, 12, function(r, q) local s = S.gs > 40 and q.d and q.d / S.gs; local col = q.i == nav.att and VERDE or q.i < nav.att and GRIGIO or BIANCO; local f = s and S.flusso > .5 and (S.carb - S.flusso * s) / 1000; riga(r, ("%-3d%-10s"):format(q.i, q.w.n) .. (q.d and ("%s*    %-10s%s"):format(gradi(q.brg), nm(q.leg), nm(q.d)) or ""), s and hm(ora() + s) .. ("  %8s"):format(f and ("%.1f"):format(f) or "") or "", col, f and f < 0 and ROSSO or col) end) end

	-- ------------------------------------------------------------ tocco
	t.giornale = {}      -- tocchi dall'ultima scheda aperta: in multicrew un'altra cabina li ripete per arrivare alla stessa pagina (collegamento.lua)
	function t.tocco(z)
		if t.stato ~= 2 then return end
		if z >= 6 and z <= 13 then t.giornale = { z } elseif z ~= 4 and z ~= 5 then t.giornale[#t.giornale + 1] = z; if #t.giornale > 200 then t.giornale = {} end end
		if z == 1 then if #t.pila > 0 then t.pila[#t.pila] = nil; t.pagina = 1 end elseif z == 2 then t.pagina = math.max(1, t.pagina - 1) elseif z == 3 then t.pagina = math.min(t.n_pagine or 1, t.pagina + 1)
		elseif z == 4 or z == 5 then t.brt = lim(math.floor((t.brt + (z == 4 and -.1 or .1)) * 10 + .5) / 10, .1, 1); X.lum.LUM_TAB = t.brt; D("LUM_TAB", t.brt)
		elseif z <= 13 then t.scheda, t.pila, t.pagina, t.rotta_vista = z - 5, {}, 1, false; if z == 12 then mappa.segue = true end
		else local f = AZ and AZ[z - 13]; if not f then return end; f() end
		t.fresco = true
	end

	function t.adegua(g, brt, spunte)
		local diverso = #g ~= #t.giornale; for i = 1, #g do if g[i] ~= t.giornale[i] then diverso = true end end
		if diverso and t.stato == 2 then t.scheda, t.pila, t.pagina, t.rotta_vista, t.giornale = 1, {}, 1, false, {}; t.pagina_attiva(); for i = 1, #g do t.tocco(g[i]); t.pagina_attiva() end end
		t.spunte = spunte; if brt and brt ~= t.brt then t.brt = brt; X.lum.LUM_TAB = brt; if not X.spento then D("LUM_TAB", brt) end end; t.fresco = true
	end

	-- ------------------------------------------------------------ disegno
	local visti = {}
	local function segno(n, x, y, s) D(n .. "_ON", x and 1 or 0); if x then D(n .. "_X", x); D(n .. "_Y", y); if s then D(n .. "_T", s) end elseif not visti[n] then visti[n] = true; D(n .. "_X", 0); D(n .. "_Y", 0) end end
	local function tratto(n, a, b) D(n .. "_ON", a and 1 or 0); D(n .. "_X1", a and a[1] or 0); D(n .. "_Y1", a and a[2] or 0); D(n .. "_X2", b and b[1] or 0); D(n .. "_Y2", b and b[2] or 0) end
	local function disegna()
		local q = vista; D("TB_CARTA", q and 1 or 0); if not q then return end
		local k = T.R / (T.SCALE[q.sc] * N.NM); D("TB_SCALA", q.sc - 1); D("TB_MPX", q.z / 1000); D("TB_MPY", q.x / 1000); D("TB_SCT", ("%g NM"):format(T.SCALE[q.sc]))
		local function xy(p) return lim((p.z - q.z) * k, -40, 40), lim((p.x - q.x) * k, -40, 40) end
		local function dentro(p) local x, y = xy(p); if math.abs(x) < T.MX + .1 and math.abs(y) < T.MY + .1 then return x, y end end
		local x, y = dentro(S); segno("TB_AC", x, y); D("TB_ACR", -S.hdg)
		-- piste: dell'aeroporto della carta, solo alle scale in cui si distinguono
		local n = 0; if q.a and q.sc <= 4 then for i, p in ipairs(amb.piste(q.a)) do if i % 2 == 1 and n < T.N_PI then n = n + 1; local fine = { x = p.x + p.m * math.cos(p.hdg), z = p.z + p.m * math.sin(p.hdg) }; local x1, y1 = xy(p); local x2, y2 = xy(fine); tratto("TB_R" .. n, { x1, y1 }, { x2, y2 }); local dx, dy = .24 * math.sin(p.hdg), .24 * math.cos(p.hdg); D("TB_R" .. n .. "_LX", x1 - dx); D("TB_R" .. n .. "_LY", y1 - dy); D("TB_R" .. n .. "_MX", x2 + dx); D("TB_R" .. n .. "_MY", y2 + dy); D("TB_R" .. n .. "_T", p.n); D("TB_R" .. n .. "_V", (amb.piste(q.a)[i + 1] or p).n) end end end; for i = n + 1, T.N_PI do tratto("TB_R" .. i); D("TB_R" .. i .. "_T", ""); D("TB_R" .. i .. "_V", ""); for _, k in ipairs { "_LX", "_LY", "_MX", "_MY" } do D("TB_R" .. i .. k, 0) end end
		-- rotta o procedura
		local l = q.punti or {}; local da = q.rotta and #l > T.N_PT and lim(nav.att - 2, 1, #l - T.N_PT + 1) or 1; local pr; n = 0; local m = 0
		if q.rotta and l[nav.att] and da <= nav.att then n = 1; tratto("TB_G1", { xy(S) }, { xy(l[nav.att]) }) end
		for i = da, math.min(#l, da + T.N_PT - 1) do local p = l[i]; if pr and n < T.N_RT then n = n + 1; tratto("TB_G" .. n, { xy(pr) }, { xy(p) }) end; pr = p; m = m + 1; local a, b = dentro(p); segno("TB_P" .. m, a, b, p.n) end
		for i = n + 1, T.N_RT do tratto("TB_G" .. i) end; for i = m + 1, T.N_PT do segno("TB_P" .. i) end
		n = 0; for _, p in ipairs(aeroporti()) do if n >= T.N_AP then break end; if not (q.a and p == q.a and q.sc <= 4) then local a, b = dentro(p); if a then n = n + 1; segno("TB_A" .. n, a, b, p.n) end end end; for i = n + 1, T.N_AP do segno("TB_A" .. i) end
	end
	function t.pagina_attiva()
		pulisci(); (t.pila[#t.pila] or radice[t.scheda])(); t.n_pagine = pagine
		for i = 1, T.RIGHE * 3 do local q = C[i]; D("TB_C" .. i, q and q[1] or ""); D("TB_K" .. i, q and q[2] or 0); D("TB_S" .. i, q and q[3] or 0) end
		for i = 1, T.RIGHE do local q = DX[i]; D("TB_D" .. i, q and q[1] or ""); D("TB_Q" .. i, q and q[2] or 0) end
		D("TB_TIT", su(titolo, 44)); D("TB_PG", pagine > 1 and ("%d/%d"):format(t.pagina, pagine) or ""); D("TB_ORA", hm(ora())); D("TB_TAB", t.scheda); D("TB_IND", #t.pila > 0 and 1 or 0); D("TB_PREV", t.pagina > 1 and 1 or 0); D("TB_NEXT", t.pagina < pagine and 1 or 0); D("TB_ALLARME", c.rossi() > 0 and 2 or #t.guasti > 0 and 1 or 0); disegna()
	end
	-- avvio: righe che compaiono una alla volta, con i valori veri
	local function avvio()
		local r = { "B-1B CENTER DISPLAY", "PANEL TEST ............ OK", ("AIRCRAFT POWER ........ %s"):format(fm "LIVELLO" >= 3 and "MAIN AC" or "EMERGENCY AC"), ("ENGINE AND SYSTEMS BUS  %s"):format(fm "ATTIVO" > .5 and "OK" or "NO DATA"), ("NAVIGATION DATA ....... %d IDENTS"):format(X.n_db or 0), ("AIRPORTS .............. %d"):format(#aeroporti()),
			("MOVING MAP ............ %s"):format(amb.mappe and su(amb.mappe.nome or "OK") or "NO CHARTS"), ("FLIGHT PLAN ........... %d WAYPOINTS"):format(#nav.fp), ("TARGETING POD ......... %s"):format(amb.pod() and "FITTED" or "NOT FITTED"), ("LAPTOP SELECT ......... %s"):format(v(793) > .5 and "AFT" or "FWD"), "STARTING" }
		for i = 1, T.N_BOOT do D("TB_B" .. i, t.t > .7 + (i - 1) * .42 and r[i] or "") end; D("TB_BAR", lim((t.t - .7) / (T.BOOT - 1), 0, 1))
	end
	local function passa(s) t.stato, t.t = s, 0; D("TB_ST", s) end
	local n = 0; local function ripeti(x) X.oso.ripeti = x end      -- oso.lua tiene viva la ripresa anche con la pagina TGT POD chiusa
	-- Zone di tocco valide solo da aperto. Dietro ci sono due sbarramenti che fermano il clic lungo la visuale vera: i comandi coperti non si spengono piu' con un elenco fisso, che con la testa spostata o in VR era sbagliato
	local ora_, presa_
	function t.copri(aperto)
		if not e.nascondi then return end
		local pos = e.cabina and e.cabina(792); local presa = aperto or presa_ and type(pos) == "number" and pos > .02      -- la maniglia aperta resta cliccabile finche' la corsa di chiusura non e' finita
		if presa ~= presa_ then presa_ = presa; e.nascondi(2805, not presa) end
		if aperto == ora_ then return end; ora_ = aperto; local buone = 0
		for a = 2751, 2804 do if a ~= 2802 and a ~= 2803 and e.nascondi(a, not aperto) then buone = buone + 1 end end
		if e.nota then e.nota(("schermo centrale: zone %s, trovate %d su 52"):format(aperto and "attive" or "spente", buone)) end
	end
	function t.passo(dt)
		n = n + 1; if crono.on then crono.t = crono.t + dt end; if n % 5 == 1 then t.controlla(5 * dt) end
		-- tutto fuori: tempo della corsa trascorso e, se DCS la dice, posizione vera dell'animazione
		if v(792) > .5 then t.aperto = t.aperto + dt else t.aperto = 0 end; local vera = e.cabina and e.cabina(792)
		local fuori; if type(vera) == "number" then fuori = vera > .985 else fuori = t.aperto >= T.CORSA end      -- in DCS il comando arriva a corsa finita (visto nel registro): conta solo la posizione vera
		t.copri(fuori); local liv = fm "LIVELLO"; if not fuori or liv < 2 then if t.stato ~= 0 or n == 1 then passa(0) end; ripeti(false); return end
		t.t = t.t + dt; if t.stato == 0 then t.pila, t.pagina, t.giornale = {}, 1, {}; passa(1) end; local aft = v(793) > .5
		if t.stato == 1 then avvio(); if t.t >= T.BOOT then passa(aft and 3 or 2) end elseif t.stato == 4 then if t.t >= T.CAMBIO then passa(aft and 3 or 2) end elseif (t.stato == 3) ~= aft then passa(4); D("TB_SRC", aft and "AFT VIDEO" or "TABLET") end
		ripeti(t.stato == 3 or t.stato == 4 and aft)
		if t.stato == 2 and (t.fresco or n % 5 == 0) then t.fresco = false; t.pagina_attiva() end
	end
	return t
end
return T
