-- Interruttori minori che prima si muovevano senza fare nulla. Significati dal video del 28 BW (walkaround_lavoro/VIDEO.md).
-- Dove la simulazione ha qualcosa da cambiare, cambia; dove DCS non offre niente (lavaggio vetri, antenne, giro del combustibile caldo...) il comando dice solo in che posizione sta: e' voluto, non un guasto.
-- STIME nostre: tempo di surriscaldamento dei disturbatori senza pompa, temperature di cabina, 370 nodi per le prese di raffreddamento (questo detto nel video).
local M = {}
M.INIZIO = { [1528] = 1, [1529] = 1, [1530] = 1, [1531] = 1, [1532] = 1, [1533] = 1, [1543] = .7, [1544] = .7, [505] = .5, [483] = .1, [487] = 0, [440] = 0, [463] = 1, [793] = 0, [523] = 1 }
M.CALDO, M.PRESE = 120, 370      -- secondi, nodi
M.CODICE = { "ZERO", "A", "B", "HOLD" }
function M.collega(e, X, S, F)
	local arg, stato = e.arg, e.stato
	local function v(a, manca) local x = arg[a] and stato[arg[a]]; return tonumber(x) or manca or 0 end
	local m = { v = v, owf = { L = false, R = false }, zero = false, caldo = 0, cabina = 22 }; X.minori = m
	local function dice(t) X.afcs.msg, X.afcs.t_msg = t, 4 end
	local function dietro(t) if X.oso and X.oso.radar then X.oso.radar.dice(t) end end
	local function anche(a, f) local g = F[a]; F[a] = function(x) if g then g(x) end; f(x) end end      -- non toglie quello che il comando gia' faceva
	local function due(a, n, no, si, d) anche(a, function(x) (d or dice)(n .. " " .. (x > .5 and si or no)) end) end
	local function tre(a, n, giu, mezzo, su) anche(a, function(x) dice(n .. " " .. (x > .5 and su or x < -.5 and giu or mezzo)) end) end
	local function premi(a, f) anche(a, function(x) if x > .5 then f() end end) end
	-- ------------------------------------------------------------ equipaggio
	function m.prep() return v(401) > .5 or v(411) > .5 end      -- campana in cabina e spia PREP TO EJECT dietro
	due(401, "PREP TO EJECT", "OFF", "ON"); due(411, "PREP TO EJECT", "OFF", "ON")
	due(43, "STICKS", "CONNECTED", "DISCONNECTED"); function m.barra(l) return v(43) <= .5 or l == ((e.posto and e.posto()) == 1 and "DX" or "SX") end      -- barre staccate: si muove solo quella di chi pilota
	for a, l in pairs { [16] = "L", [32] = "R" } do local prima; premi(a, function()      -- VSD DECLUTTER: con l'IBS toglie dalla carta del proprio schermo tutto tranne rotta e bussola (scelta nostra)
		local ov = X.mfd and X.mfd[l] and X.mfd[l].ov; if not ov then return end
		if prima then for n, x in pairs(prima) do ov[n] = x end; prima = nil; dice "DECLUTTER OFF" else prima = {}; for n, x in pairs(ov) do prima[n] = x; if n ~= "ROUTE" and n ~= "COMPASS" then ov[n] = false end end; dice "DECLUTTER ON" end end) end
	for _, a in ipairs { 17, 33 } do premi(a, function() local q = X.dso; if not q then return dice "EXCM: NO DATA" end; q.lancia(q.prog); dice(q.t_msg > 0 and q.msg or "EXCM") end) end      -- EXCM dei piloti: lancia il programma scelto dal DSO
	due(793, "LAPTOP", "FWD", "AFT"); due(511, "DATA CASE LT", "OFF", "ON"); function m.custodia() return v(511) > .5 end
	anche(505, function(x) dice(("TCN VOL %.0f%%"):format(x * 100)) end)
	-- ------------------------------------------------------------ incendio: due anelli per ogni zona. NORM = devono scattare tutti e due, A o B = ne basta uno
	for a, l in pairs { [423] = "L", [424] = "R" } do premi(a, function() m.owf[l] = not m.owf[l]; dice(l .. " OWF AGENT " .. (m.owf[l] and "ARMED" or "SAFE")) end) end
	m.anelli = { [2071] = "ENG 1", [2072] = "ENG 2", [2073] = "ENG 3", [2074] = "ENG 4", [2083] = "L APU", [2084] = "R APU", [2090] = "L OWF", [2091] = "R OWF" }
	for a, n in pairs(m.anelli) do tre(a, "FIRE DETR " .. n, "LOOP B", "NORM", "LOOP A") end
	-- ------------------------------------------------------------ consenso alle armi: serve quello dei piloti e quello dell'OSO
	function m.consenso() return v(440) > .5 end; due(440, "PSP WEAPONS", "SAFE", "RELEASE")
	-- ------------------------------------------------------------ carburante
	for a, n in pairs { [441] = "FWD/INTMD", [442] = "AFT", [466] = "FWD", [467] = "INTMD", [468] = "AFT" } do anche(a, function() dice("ST BAY TK " .. n .. ": NOT INSTALLED") end) end
	premi(462, function() dice "FUEL SEQ INITIALIZED" end)
	function m.presa() return v(463) > .5 and (S.ias or S.cas or 0) * 1.943844 < M.PRESE end
	anche(463, function(x) dice("CLG SCOOP " .. (x > .5 and "AUTO - " .. (m.presa() and "OPEN" or "CLOSED") or "CLOSED")) end)
	anche(464, function(x) dice("GND COOL " .. (x > .5 and (S.terra and "ON" or "- GROUND ONLY") or "OFF")) end); due(2112, "FUEL CLG LOOP RTN", "NORM", "OPEN - TO TANKS")
	tre(436, "FCGMS SYS", "2", "NORM", "1")
	-- ------------------------------------------------------------ IFF: il modo 4 vero e' cifrato, qui conta solo se il codice c'e'
	function m.codice() return M.CODICE[math.floor(v(483) * 10 + 1.5)] or "A" end
	anche(483, function() local c = m.codice(); if c == "ZERO" then m.zero = true elseif c ~= "HOLD" and S.terra then m.zero = false end; dice("IFF CODE " .. c .. (m.zero and " - MODE 4 ZEROIZED" or "")) end)
	premi(484, function() dice("MODE 4 " .. (m.zero and "NO CODE" or m.codice() == "HOLD" and "HOLD" or "CODE " .. m.codice()) .. " - NO REPLY") end)
	tre(487, "IFF AUDIO", "LIGHT", "OUT", "AUDIO"); tre(492, "IFF RAD", "MON", "OUT", "TEST OK"); due(2134, "IFF CMPTR", "2", "1")
	due(2135, "UHF BKUP", "PLT UHF-1", "OFF"); for a, n in pairs { [2130] = "IFF", [2131] = "UHF 1", [2132] = "UHF 2", [2133] = "TACAN" } do tre(a, "CTC " .. n .. " ANT", "UP", "AUTO", "LWR") end
	-- ------------------------------------------------------------ soffitto: aria, vetri, rifornimento
	due(2037, "AR MODE", "NORM", "REV"); premi(2053, function() local n = X.tab and #X.tab.guasti or 0; dice(n > 0 and ("CITS: %d FAULT%s"):format(n, n > 1 and "S" or "") or "CITS: NO FAULTS") end)
	due(2104, "AIR SOURCE 2", "ON", "OFF"); due(2105, "AIR SOURCE ST", "ON", "OFF"); due(2106, "AIR SOURCE CREW", "NORM", "ALTER"); due(2108, "AVIONICS AIR CREW/CTL", "NORM", "RAM"); due(2109, "AVIONICS AIR WHL WELL", "NORM", "RAM")
	function m.temperatura() return v(2110) > .5 and 10 + 25 * (1 - v(2111, .5)) or 22 end      -- manopola: a sinistra HOT, a destra COLD
	due(2110, "CREW TEMP", "AUTO", "MAN"); anche(2111, function() dice(v(2110) > .5 and ("CREW TEMP MAN %.0f C"):format(m.temperatura()) or "CREW TEMP AUTO") end)
	tre(2113, "WSHLD", "BOTH", "L OR R", "OFF"); tre(2114, "WSHLD", "L", "BOTH/OFF", "R"); tre(2115, "WSHLD", "ALTER DEFOG", "DEFOG ANTI-ICE", "ALTER ANTI-ICE")
	due(2116, "CRSVR", "NORM", "OPEN"); due(2117, "WASH RSVR HTR", "ON", "OFF"); due(2118, "PITOT HTR", "ON", "OFF (AUTO)")
	for a, n in pairs { [2119] = "WSHLD WASH", [2120] = "RAIN REPEL" } do anche(a, function(x) if math.abs(x) > .5 then dice(n .. (x > 0 and " R" or " L")) end end) end
	-- ------------------------------------------------------------ DSO: alimentazioni. Senza RFS niente emettitori; senza pompa i disturbatori si scaldano
	for a, n in pairs { [1528] = "RFS", [1529] = "ECM", [1530] = "TWS", [1531] = "EXP", [1532] = "DECOY" } do due(a, n .. " PWR", "OFF", "ON", dietro) end; due(1533, "COOL PUMP", "OFF", "ON", dietro)
	anche(1543, function(x) dietro(("DSO TONE VOL %.0f%%"):format(x * 100)) end); anche(1544, function(x) dietro(("MSL VOL %.0f%%"):format(x * 100)) end)
	function m.rfs() return v(1528, 1) > .5 end; function m.tws() return v(1530, 1) > .5 end
	function m.scalda() return m.caldo / M.CALDO end      -- 0 freddo, 1 surriscaldato: barra HEAT della pagina ECM
	function m.ecm_guasto() return v(1529, 1) <= .5 or m.caldo >= M.CALDO end
	premi(1576, function() m.zitto = true; dietro "ALARM RESET" end)
	function m.passo(dt)
		m.caldo = math.max(0, math.min(M.CALDO, m.caldo + (v(1529, 1) > .5 and v(1533, 1) <= .5 and dt or -dt)))
		local t = m.temperatura(); m.cabina = m.cabina + math.max(-dt * .1, math.min(dt * .1, t - m.cabina))
	end
	return m
end
return M
