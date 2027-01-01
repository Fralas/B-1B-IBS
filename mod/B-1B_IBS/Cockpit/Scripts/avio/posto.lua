-- Postazione OSO e colonna centrale: luci del vano posteriore, prova spie, alimentazioni, sorgenti di navigazione, aggiornamenti di posizione, transponder radar, CITS, DDR, SATCOM, BLOS, radio, interfono, clima, tasti F.
-- Le scritte vengono dal modello (dcs/CONTRATTO_OSO.md). Le fonti danno solo i nomi: il comportamento e' una scelta nostra. Il riscontro sta in basso sullo schermo radar (messaggio) e nella pagina LIST dello schermo centrale, seconda facciata.
-- Volutamente senza logica: armi nucleari, missili e lanciatori esterni (M.ESCLUSI). Gli espulsori del DSO (1522-1527) hanno funzione dal 30/12/2026: avio/dso.lua. Lo sgancio delle bombe a caduta libera (1501, 1502, 1628, 1634, 1636) e' in sgancio.lua, le spie in spie.lua.
local M = {}
M.ESCLUSI = {}; for _, q in ipairs { { 1470, 1474 }, { 1477, 1477 }, { 1499, 1500 }, { 1507, 1507 }, { 1511, 1511 }, { 1620, 1627 }, { 1629, 1633 }, { 1637, 1637 }, { 1640, 1640 } } do for a = q[1], q[2] do M.ESCLUSI[a] = true end end
-- posizioni iniziali. Il vano non ha finestrini: luci accese a un livello buono, di giorno e di notte
M.INIZIO = { [1404] = .7, [1410] = .7, [1405] = 0, [1411] = 0, [1406] = .5, [1412] = .5, [1655] = .8, [1407] = 0, [1413] = 0, [1408] = 1, [1414] = 1, [1409] = 0, [1415] = 0, [1400] = 1, [1401] = 0,
	[1416] = .5, [1417] = 1, [1418] = 1, [1420] = 1, [1422] = 1, [1426] = .7, [1427] = .3, [1430] = 0, [1454] = 1, [1455] = 1, [1456] = 1, [1457] = 1, [1458] = 1, [1459] = 1, [1639] = .7, [1654] = .5 }
for a = 1644, 1653 do M.INIZIO[a] = .7 end
-- ------------------------------------------------------------ luci: v(argomento) = posizione, corrente = c'e' rete o batteria
-- FLOOD regola il vano; SPOT/FLOOD regola il faretto, oppure (leva su FLOOD) altra luce d'ambiente; DATA CASE = lampada del portacarte; ANNUNCIATOR INT = DIM/BRT delle scritte; TEST = tutte al massimo
function M.luci(v, corrente)
	local r = { RETRO = 0, RETRO_DSO = 0, SCRITTE_OSO = 0, FARO_OSO = 0, SCRITTE_DSO = 0, FARO_DSO = 0 }; if not corrente then return r end
	local function posto(flood, leva, spot, custodia) local s = v(spot); local piena = v(leva) > .5; return math.min(1, v(flood) + (piena and .6 * s or 0) + (v(custodia) > .5 and .15 or 0)), piena and 0 or s end
	r.RETRO, r.FARO_OSO = posto(1410, 1411, 1412, 1415); r.RETRO_DSO, r.FARO_DSO = posto(1404, 1405, 1406, 1409)      -- ambiente separato: RETRO e' il lato OSO
	r.SCRITTE_OSO = v(1413) > .5 and 1 or v(1655) * (v(1414) > .5 and 1 or .5); r.SCRITTE_DSO = v(1407) > .5 and 1 or v(1404) * (v(1408) > .5 and 1 or .5); return r
end

function M.collega(e, N, nav, S, X, F, C)      -- C = { oso, radar, pod, rad, avviso(testo) }
	local o, R, P, rad = C.oso, C.radar, C.pod, C.rad; local dice = R.dice; local arg, stato = e.arg, e.stato; local lim = N.lim
	local function v(a) return tonumber(arg[a] and stato[arg[a]]) or 0 end
	local p = { v = v, ESCLUSI = M.ESCLUSI, luci = function(corrente) return M.luci(v, corrente) end }
	local function su(a, f) F[a] = function(x) if x > .5 then f() end end end      -- tasto premuto
	local function leva(a, nome, no, si) F[a] = function(x) dice(nome .. " " .. (x > .5 and (si or "ON") or (no or "OFF"))) end end
	local function perc(a, nome) F[a] = function(x) dice(("%s %.0f%%"):format(nome, x * 100)) end end
	local function terzi(a) local x = v(a); return x < .25 and "OFF" or x < .75 and "STBY" or "ON" end
	local function scatto(a, n) return math.floor(v(a) * n + .5) end
	-- luci: il riscontro e' la luce stessa; per la prova spie anche un messaggio
	F[1413] = function(x) dice(x > .5 and "LAMP TEST" or "LAMP TEST OFF") end; F[1407] = F[1413]; leva(1414, "ANNUNCIATORS", "DIM", "BRT"); leva(1408, "ANNUNCIATORS", "DIM", "BRT")
	-- ------------------------------------------------------------ processori e alimentazioni
	local proc = { [1476] = "GNAV", [1478] = "DSPL", [1479] = "BKUP", [1480] = "ACU 1", [1481] = "AFT IBS", [1482] = "ACU 3", [1483] = "CITS" }; p.proc = {}
	for a, n in pairs(proc) do p.proc[n] = true; su(a, function() p.proc[n] = not p.proc[n]; dice(n .. " PROC " .. (p.proc[n] and "ON" or "OFF")) end) end
	p.dvs = true; su(1487, function() p.dvs = not p.dvs; dice("DVS " .. (p.dvs and "ON" or "OFF")); if not p.dvs and p.vel == "DVS" then p.vel = "GPS" end end)
	-- INS: allineamento 4 minuti a terra, 1 in volo col GPS (stima); errore stimato che cresce col tempo dall'ultimo aggiornamento, in miglia all'ora. La posizione usata dalla cabina resta quella vera: DCS non da' un errore da correggere
	M.DERIVA = { ["INS 1"] = .5, ["INS 2"] = .6, DR = 12 }; p.ins = {}; for i = 1, 2 do p.ins["INS " .. i] = { on = true, t = 0, err = .02 } end; p.modo, p.vel, p.dr = "GPS", "GPS", .02
	local function lascia_ins(n) if p.modo == n then p.modo = "GPS"; dice(n .. " LOST - NAV GPS") end; if p.vel == n then p.vel = "GPS" end end
	local function allinea(n) local q = p.ins[n]; if not q.on then return dice(n .. " OFF") end; q.t = S.terra and 240 or 60; q.err = nil; lascia_ins(n); dice(n .. " ALIGN") end
	for i = 1, 2 do local n = "INS " .. i; local q = p.ins[n]
		su(1484 + i, function() q.on = not q.on; if q.on then allinea(n) else q.t, q.err = 0, nil; dice(n .. " OFF"); lascia_ins(n) end end); su(1487 + i, function() allinea(n) end) end
	local function pronta(n) local q = p.ins[n]; return not q or q.on and q.t <= 0 end
	for a, n in pairs { [1490] = "GPS", [1491] = "INS 1", [1492] = "INS 2", [1493] = "DR" } do su(a, function() if not pronta(n) then return dice(n .. " NOT READY") end; if n == "DR" and p.modo ~= "DR" then p.dr = p.errore() end; p.modo = n; dice("NAV MODE " .. n) end) end
	for a, n in pairs { [1494] = "DVS", [1495] = "INS 1", [1496] = "INS 2", [1497] = "GPS", [1498] = "TAS" } do su(a, function() if not pronta(n) or n == "DVS" and not p.dvs then return dice(n .. " NOT READY") end; p.vel = n; dice("VEL " .. n) end) end
	function p.errore() return p.modo == "GPS" and .01 or p.modo == "DR" and p.dr or p.ins[p.modo].err or .01 end
	-- UPDATE: il tasto propone una correzione, ACPT l'accetta, REJ la scarta (REJ senza proposte lascia il contatto del radar)
	local function proponi(t, d) p.prop = { t = t, d = d }; dice(("UPD %s %.2fNM ACPT/REJ"):format(t, d)) end
	su(1503, function() p.prop = { t = "ALT", d = 0 }; dice(("UPD ALT %.0fFT ACPT/REJ"):format((S.agl or S.quota) * 3.28084)) end)
	su(1504, function() local w = nav.fp[nav.att]; if not w or N.dist(S, w) > 2 * N.NM then return dice "OV FLY: NO WPT IN 2NM" end; proponi("OV FLY", p.errore()) end)
	su(1505, function() if not R.des then return dice "RDR UPD: NO DES" end; proponi("RDR", p.errore()) end); su(1506, function() proponi("GPS", p.errore()) end)
	su(1509, function() local q = p.prop; p.prop = nil; if not q then return dice "NO UPDATE" end; if q.t ~= "ALT" then p.dr = .02; for _, i in pairs(p.ins) do if i.err then i.err = .02 end end end; dice(q.t .. " UPD ACCEPTED") end)
	local rej = F[1510]; F[1510] = function(x) if x > .5 and p.prop then p.prop = nil; return dice "UPD REJECTED" end; if rej then rej(x) end end
	-- STEER: rotta attuale tenuta, oppure volo verso il waypoint (stessa regola del selettore STEER anteriore). STEER BOMB e' escluso
	local function guida(sel) local a = arg[408]; if not a then return end; for _, n in ipairs { 408, 418 } do if arg[n] then e.muovi(arg[n], sel / 10) end end; F[408](sel / 10) end
	su(1512, function() X.afcs.prua = S.hdg; guida(1); dice(("STEER TRACK %03.0f"):format(N.mag(S.hdg, S.decl) * 180 / math.pi % 360)) end); su(1513, function() if not nav.fp[nav.att] then return dice "NO WPT" end; guida(2); dice("STEER " .. nav.fp[nav.att].n) end)
	-- X HAIR: NAV = davanti al muso; 1-4 = ultimi markpoint, o i waypoint dopo quello attivo; OFFSET = stesso scarto dal waypoint attivo, memorizzato alla prima pressione
	su(1514, function() R.cur = nil; o.punta_radar(R.cursore()); dice "X HAIR NAV" end)
	for i, a in ipairs { 1516, 1517, 1520, 1521 } do su(a, function() local q = nav.marche[#nav.marche + 1 - i] or nav.fp[nav.att + i]; if not q then return dice("X HAIR " .. i .. " EMPTY") end; o.punta_radar(q); dice("X HAIR " .. i .. " " .. q.n) end) end
	su(1519, function() local w = nav.fp[nav.att]; if not w then return dice "NO WPT" end; if not p.ofs then local c = R.cursore(); p.ofs = { x = c.x - w.x, z = c.z - w.z }; return dice(("OFFSET SET %.1fNM"):format(N.dist(w, c) / N.NM)) end
		if N.dist(R.cursore(), { x = w.x + p.ofs.x, z = w.z + p.ofs.z }) < 50 then p.ofs = nil; return dice "OFFSET CLEAR" end; o.punta_radar { x = w.x + p.ofs.x, z = w.z + p.ofs.z }; dice "X HAIR OFFSET" end)
	-- ------------------------------------------------------------ radar: tasti che erano vuoti
	su(1599, function() R.metti "DBS" end); su(1604, function() R.muto = not R.muto; R.on = not R.muto; dice(R.muto and "RDR XMIT DISABLED" or "RDR XMIT ENABLED") end)
	su(1608, function() R.contrasto = not R.contrasto; R.pulisci = true; dice(R.contrasto and "CONTRAST HIGH" or "CONTRAST NORM") end); su(1609, function() p.vdr = not p.vdr; dice(p.vdr and "VDR RECORD" or "VDR STOP") end)
	su(1618, function() R.libera = not R.libera; dice(R.libera and "ANT STAB OFF" or "ANT STAB ON") end); su(1619, function() R.bloccata = not R.bloccata; if R.bloccata then R.ant = "FWD" end; dice(R.bloccata and "ANT CAGED" or "ANT UNCAGED") end)
	for _, a in ipairs { 1615, 1617 } do local f = F[a]; F[a] = function(x) if x > .5 and R.bloccata then return dice "ANT CAGED" end; if f then f(x) end end end
	leva(1475, "RDR ECCM", "NORM", "ENBL"); F[1401] = function(x) dice(x > .5 and "SCOPE SOURCE: NO VIDEO" or "SCOPE SOURCE NORM") end
	-- transponder radar: codici 1-8
	local function xp() local s = terzi(1420); dice(("RDR XPNDR %s E%d D%d"):format(s == "ON" and "OPR" or s, scatto(1419, 7) + 1, scatto(1421, 7) + 1)) end; for a = 1419, 1421 do F[a] = xp end
	do local f = F[1484]; F[1484] = function(x) if x > .5 and R.muto then R.muto = nil; R.on = false end; f(x); if x > .5 then dice(R.on and "RDR ON" or "RDR OFF") end end end      -- NAV PWR RDR toglie anche il divieto di trasmettere
	-- ------------------------------------------------------------ TGT POD: spie premute
	su(1466, function() dice(P.presente and "ATP PRESENT" or "NO POD") end); su(1467, function() dice(not P.presente and "NO POD" or P.arm and "POD LASER ARM" or "POD LASER SAFE") end)
	-- ------------------------------------------------------------ CITS e registratore dati
	leva(1422, "CITS RECORD"); F[1423] = function(x) if x > .5 then p.xfer = 6; dice "CITS DATA XFER" else p.xfer = nil; dice "CITS DATA NORMAL" end end
	F[1424] = function(x) if x > .5 then if v(1425) < .5 then return end; p.cits_t = e.fm "N21" > .5 and "NO FAULTS" or "CLEAR"; dice "CITS FAULTS RESET" end end
	p.ddr = 0; M.DDR_MIN = 120; leva(1459, "DDR PWR"); F[1460] = function(x) dice(x > .5 and (v(1459) > .5 and "DDR RECORDING" or "DDR POWER OFF") or "DDR RECORD OFF") end
	F[1461] = function(x) if x > .5 then p.bit = v(1459) > .5 and 5 or nil; dice(p.bit and "DDR BIT..." or "DDR POWER OFF") else p.bit = nil end end
	local function registra() return v(1459) > .5 and v(1460) > .5 and p.ddr < M.DDR_MIN end
	su(1462, function() dice(v(1459) > .5 and "DDR READY" or "DDR OFF") end); su(1463, function() dice(registra() and "DDR RUN" or "DDR STOP") end); su(1464, function() dice(("DDR %.0f%% FULL"):format(p.ddr / M.DDR_MIN * 100)) end); su(1465, function() dice "DDR NO FAIL" end)
	-- ------------------------------------------------------------ SATCOM e BLOS: canale, antenna e modo; nessun collegamento vero in DCS
	p.sat = { ch = 1, ant = "BOTH", modo = "ASR", brt = 7 }; local s = p.sat; local function sat(f) return function() if terzi(1455) == "OFF" then return dice "SATCOM OFF" end; if s.zero and f ~= s.menu then s.zero = nil end; f(); dice(p.satcom()) end end
	function p.satcom() local z = terzi(1455); return z == "OFF" and "SATCOM OFF" or ("SATCOM %s CH%d %s %s"):format(z, s.ch, s.ant, s.modo) end
	for i = 1, 8 do su(1430 + i, sat(function() s.ch = i end)) end
	su(1439, sat(function() s.brt = math.min(10, s.brt + 1) end)); su(1440, sat(function() s.brt = math.max(1, s.brt - 1) end)); su(1444, sat(function() s.ch = (s.ch - 2) % 8 + 1 end)); su(1445, sat(function() s.ch = s.ch % 8 + 1 end)); su(1442, sat(function() s.ch = 1 end)); su(1443, sat(function() end))
	su(1441, function() dice(terzi(1455) == "OFF" and "SATCOM OFF" or "SATCOM TEST OK") end); for a, n in pairs { [1446] = "L", [1447] = "BOTH", [1448] = "R" } do su(a, sat(function() s.ant = n end)) end; for a, n in pairs { [1449] = "ASR", [1450] = "MAN" } do su(a, sat(function() s.modo = n end)) end
	F[1451] = function(x) if x > .5 and v(1452) > .5 then s.ch, s.modo = 1, "ASR"; dice "SATCOM ZEROIZED" end end; F[1453] = function() dice("SATCOM ACTION " .. scatto(1453, 4) + 1) end; leva(1454, "SATCOM ANT", "SEVERED", "DEPLOYED"); F[1455] = function() dice(p.satcom()) end
	function p.blos() return v(1456) > .5 and v(1457) > .5 and terzi(1455) == "ON" and v(1454) > .5 end
	for a, n in pairs { [1456] = "BLOS CT2", [1457] = "PDPS", [1458] = "BLOS DISPLAY" } do F[a] = function(x) dice(n .. (x > .5 and " ON" or " OFF") .. (p.blos() and "  LINK UP" or "  NO LINK")) end end
	-- ------------------------------------------------------------ radio UHF, interfono, toni
	perc(1426, "UHF VOL"); perc(1427, "UHF SQL"); perc(1639, "TONE VOL"); su(1428, function() dice(rad.accesa() and "UHF TEST OK" or "UHF OFF") end)
	su(1429, function() rad.pre[rad.ch] = rad.man; dice(("CH %d = %.3f"):format(rad.ch, rad.man)) end); leva(1430, "UHF CMD", "PILOT", "OSO"); F[1638] = function(x) dice(x < .33 and "XMIT UHF 1" or x < .67 and "XMIT OFF" or "XMIT UHF 2") end
	for i, n in ipairs { "UHF 1", "UHF 2", "HF", "SATCOM", "LINK", "ILS", "TACAN", "IFF", "MSL", "RWR" } do perc(1643 + i, "ICS " .. n) end; F[1654] = function(x) dice("MIC " .. (x < .33 and "COLD" or x < .67 and "CALL" or "HOT")) end
	-- ------------------------------------------------------------ clima: temperatura del vano verso quella scelta (16-30 C)
	p.temp = 21; F[1416] = function(x) dice(("AFT TEMP %.0fC"):format(16 + 14 * x)) end; leva(1417, "AFT TEMP", "MAN", "AUTO"); leva(1418, "RAD FILTER")
	-- interruttori automatici: senza scritta, quindi numerati; tenuti a mente ma nessun impianto ne dipende
	p.aperti = {}; for a = 1656, 1715 do su(a, function() p.aperti[a] = not p.aperti[a] or nil; dice(("CB %02d %s"):format(a - 1655, p.aperti[a] and "OPEN" or "CLOSED")) end) end
	-- F1-F8 della tastiera OSO: scorciatoie
	local FN = { function() o.pagina(1) end, function() o.pagina(2) end, function() o.pagina(3) end, P.sensore, P.cambia_campo, P.punto, P.area, function() o.marca() end }; p.FN = { "MAP", "WPN", "TGT POD", "TV/IR", "FOV", "POINT", "AREA", "MARK" }; for i, f in ipairs(FN) do su(1552 + i, f) end
	-- ------------------------------------------------------------ ciclo e pagina di stato
	function p.passo(dt)
		for _, q in pairs(p.ins) do if q.on and q.t > 0 then if not q.fermo then q.t = q.t - dt end; if q.t <= 0 then q.t, q.err = 0, .02 end elseif q.err then q.err = q.err + .5 * dt / 3600 end end
		p.dr = p.dr + (p.modo == "DR" and M.DERIVA.DR or 0) * dt / 3600
		if p.xfer then p.xfer = p.xfer - dt; if p.xfer <= 0 then p.xfer = nil; dice "XFER COMPLETE" end end; if p.bit then p.bit = p.bit - dt; if p.bit <= 0 then p.bit = nil; dice "DDR BIT PASS" end end
		if registra() then p.ddr = math.min(M.DDR_MIN, p.ddr + dt / 60) end
		local t = 16 + 14 * v(1416); p.temp = p.temp + (t - p.temp) * (v(1417) > .5 and dt / 60 or dt / 180)
	end
	local function velocita() if p.vel == "TAS" then return S.mach * 20.05 * math.sqrt(math.max(180, 273.15 + e.fm "TEMP")) end; return S.gs end
	function p.righe()                             -- 17 righe { valore, descrizione }
		local z = {}; local function a(x, d) z[#z + 1] = { x, d } end; local function ins(n) local q = p.ins[n]; return not q.on and "OFF" or q.t > 0 and ("ALIGN %.0f"):format(q.t) or ("%.2f NM"):format(q.err) end; local function on(x) return x and "ON" or "OFF" end
		a(p.modo, "NAV MODE"); a(("%.2f NM"):format(p.errore()), "EST ERROR"); a(ins "INS 1", "INS 1"); a(ins "INS 2", "INS 2"); a(("%s %.0f"):format(p.vel, velocita() * 1.94384), "VELOCITY KT"); a(on(p.dvs), "DVS")
		local k, n = 0, 0; for _, q in pairs(p.proc) do n = n + 1; if q then k = k + 1 end end; a(("%d OF %d"):format(k, n), "PROCESSORS ON"); a(R.muto and "XMIT DIS" or R.on and R.modo or "OFF", "RADAR"); a(v(1475) > .5 and "ENBL" or "NORM", "RDR ECCM"); a(terzi(1420) == "ON" and "OPR" or terzi(1420), "RDR XPNDR")
		a(terzi(1455) == "OFF" and "OFF" or ("CH%d %s"):format(s.ch, s.ant), "SATCOM"); a(p.blos() and "LINK UP" or "NO LINK", "BLOS"); a(p.xfer and "XFER" or on(v(1422) > .5), "CITS RECORD"); a(registra() and ("RUN %.0f%%"):format(p.ddr / M.DDR_MIN * 100) or v(1459) > .5 and "READY" or "OFF", "DDR"); a(on(p.vdr), "VDR")
		a(("%.0f C"):format(p.temp), "AFT STA TEMP"); k = 0; for _ in pairs(p.aperti) do k = k + 1 end; a(("%d"):format(k) .. " OPEN", "CIRCUIT BREAKERS"); return z
	end
	return p
end
return M
