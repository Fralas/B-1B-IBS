-- Indicatori luminosi nei tasti (ON, SEL, ...) e spie con scritta della plancia, del piedistallo e del soffitto. L'elenco sta in spie_dati.lua, generato da strumenti/spie_dati.py.
-- Ogni luce segue lo stato vero dell'avionica. I tasti senza una funzione nella simulazione (M.SCELTE) ricordano solo di essere stati scelti: accendono la luce e nient'altro. Le scritte sono una stima (RIFERIMENTI.md).
local M = { DIM = .35, STACCO = 6 }      -- luce attenuata; secondi di AFCS OFF e A/T OFF dopo lo stacco
-- tasti di sola scelta. gruppo = uno per volta; gli altri si accendono e si spengono da soli
M.GRUPPI = { { 1499, 1500 }, { 1563, 1564, 1565, 1566 }, { 1583, 1584, 1585, 1587, 1588 }, { 1590, 1591 } }
M.SCELTE = { 1470, 1471, 1472, 1473, 1474, 1477, 1507, 1511, 1561, 1562, 1577, 1578, 1579, 1580, 1582, 1586, 1592, 1593, 1594, 1595, 1596, 1597, 1620, 1621, 1623, 1625, 1627, 1633 }
for a = 1568, 1575 do M.SCELTE[#M.SCELTE + 1] = a end
M.INIZIO = { 1477, 1565, 1577 }; for a = 1568, 1575 do M.INIZIO[#M.INIZIO + 1] = a end      -- accesi all'avvio: come nella foto 12189267143 (TSF DATA e AUDIO), piu' WPN PROC e portata 100

function M.collega(e, X, S, F, amb, dati)
	local s = { scelte = {}, banda = {} }; local pst, o, a_ = X.posto, X.oso, X.afcs; local R, P, ARM, v, fm = o.radar, o.pod, o.arm, X.posto.v, e.fm; local sc = s.scelte
	for _, a in ipairs(M.INIZIO) do sc[a] = true end; for i = 1, 8 do s.banda[i] = true end
	-- ------------------------------------------------------------ tasti di sola scelta
	local function anche(a, f) local g = F[a]; F[a] = function(x) if g then g(x) end; if x > .5 then f() end end end
	for _, a in ipairs(M.SCELTE) do anche(a, function() sc[a] = not sc[a] or nil end) end
	for _, g in ipairs(M.GRUPPI) do for _, a in ipairs(g) do anche(a, function() local era = sc[a]; for _, b in ipairs(g) do sc[b] = nil end; sc[a] = (g[1] == 1563 or not era) and true or nil end) end end      -- la portata resta sempre scelta
	for i = 1, 8 do anche(1533 + i, function() s.banda[i] = not s.banda[i] end) end
	local function tutte() for i = 1, 8 do if not s.banda[i] then return false end end; return true end
	anche(1542, function() local q = not tutte(); for i = 1, 8 do s.banda[i] = q end end)
	for i, a in ipairs { 1622, 1624, 1626 } do anche(a, function() ARM.cambia(i) end) end      -- BAY: la stiva scelta della pagina WPN
	anche(1512, function() sc[1511] = nil end); anche(1513, function() sc[1511] = nil end)
	-- X HAIR: resta acceso l'ultimo tasto usato finche' il cursore non viene spostato
	local xh, xh_cur
	for _, a in ipairs { 1514, 1515, 1516, 1517, 1518, 1520, 1521 } do local g = F[a]; F[a] = function(x) local prima = R.cur; if g then g(x) end; if x > .5 and R.cur ~= prima then xh, xh_cur = a, R.cur end end end
	-- ------------------------------------------------------------ stato di ogni tasto: funzioni per numero
	local L = {}; local function k(a, f) L[a] = f end
	for _, a in ipairs(M.SCELTE) do k(a, function() return sc[a] end) end; for _, g in ipairs(M.GRUPPI) do for _, a in ipairs(g) do k(a, function() return sc[a] end) end end
	for a, n in pairs { [1476] = "GNAV", [1478] = "DSPL", [1479] = "BKUP", [1480] = "ACU 1", [1481] = "AFT IBS", [1482] = "ACU 3", [1483] = "CITS" } do k(a, function() return pst.proc[n] end) end
	k(1484, function() return R.on end); k(1487, function() return pst.dvs end)
	for i = 1, 2 do local n = "INS " .. i; k(1484 + i, function() return pst.ins[n].on end); k(1487 + i, function() local q = pst.ins[n]; return q.on and q.t > 0 end) end
	for a, n in pairs { [1490] = "GPS", [1491] = "INS 1", [1492] = "INS 2", [1493] = "DR" } do k(a, function() return pst.modo == n end) end
	for a, n in pairs { [1494] = "DVS", [1495] = "INS 1", [1496] = "INS 2", [1497] = "GPS", [1498] = "TAS" } do k(a, function() return pst.vel == n end) end
	k(1501, function() return X.sgancio.modo == "CCRP" or X.sgancio.modo == "CARPET" and X.sgancio.auto end); k(1502, function() return X.sgancio.modo == "MAN" end)
	for a, n in pairs { [1503] = "ALT", [1504] = "OV FLY", [1505] = "RDR", [1506] = "GPS" } do k(a, function() return pst.prop and pst.prop.t == n end) end
	k(1508, function() return R.des end); k(1509, function() return pst.prop end); k(1510, function() return pst.prop or R.des end)
	local function guida(x) return not sc[1511] and math.abs(v(408) - x) < .03 end; k(1512, function() return guida(.1) end); k(1513, function() return guida(.2) end)
	for _, a in ipairs { 1514, 1515, 1516, 1517, 1518, 1520, 1521 } do k(a, function() return xh == a and xh_cur == R.cur end) end; k(1519, function() return pst.ofs end)
	for i = 1, 8 do k(1533 + i, function() return s.banda[i] end); k(1430 + i, function() return v(1455) >= .25 and pst.sat.ch == i end) end; k(1542, tutte)
	-- pannello RFS/ECM/EXCM del DSO: la luce segue lo stato vero (avio/dso.lua), anche quando lo cambiano tastiera, schermo o un altro posto. EXCM A B C D: accesa solo quella del programma scelto (richiesta dell'utente, 31/12/2026)
	local q_ = X.dso; if q_ then
		for i, a in ipairs { 1594, 1595, 1596, 1597 } do local n = ("ABCD"):sub(i, i); k(a, function() return q_.prog == n end) end
		k(1590, function() return q_.auto end); k(1591, function() return v(1591) > .5 or #q_.coda > 0 end)      -- OPS: accesa mentre il programma sta uscendo
		k(1592, function() return q_.lato_on "LEFT" end); k(1593, function() return q_.lato_on "RIGHT" end)
		for i = 1, 4 do k(1562 + i, function() return q_.portata == i end) end; k(1561, function() return q_.rfs_l end); k(1562, function() return q_.rfs_r end)
		k(1577, function() return q_.audio end); k(1578, function() return q_.prty > 0 end); k(1579, function() return q_.jam end)
		for i = 1, 8 do k(1533 + i, function() return q_.bande[i] end) end; k(1542, function() for i = 1, 8 do if not q_.bande[i] then return false end end; return true end)
	end
	for a, n in pairs { [1598] = "HI-RES", [1599] = "DBS", [1600] = "RB", [1601] = "MAP", [1602] = "RNDVS", [1603] = "GMTI", [1605] = "GND BCN", [1606] = "WX", [1607] = "AIR BCN" } do k(a, function() return R.on and R.modo == n end) end
	k(1604, function() return R.muto end); k(1608, function() return R.contrasto end); k(1609, function() return pst.vdr end); k(1618, function() return not R.libera end); k(1619, function() return R.bloccata end)
	for a, n in pairs { [1615] = "L", [1616] = "FWD", [1617] = "R" } do k(a, function() return R.ant == n end) end
	for i, a in ipairs { 1622, 1624, 1626 } do k(a, function() return ARM.stiva == i end) end
	k(1628, function() return X.sgancio.pwr end); k(1637, function() for i = 1, 3 do if X.sgancio.fermo[i] == 0 then return true end end end)
	for a, n in pairs { [1446] = "L", [1447] = "BOTH", [1448] = "R" } do k(a, function() return v(1455) >= .25 and pst.sat.ant == n end) end; for a, n in pairs { [1449] = "ASR", [1450] = "MAN" } do k(a, function() return v(1455) >= .25 and pst.sat.modo == n end) end
	k(1462, function() return v(1459) > .5 end); k(1463, function() return v(1459) > .5 and v(1460) > .5 and pst.ddr < 120 end); k(1464, function() return pst.ddr >= 120 end); k(1465, function() end)
	k(1466, function() return P.presente end); k(1467, function() return P.presente and P.arm end)
	k(1289, function() return not pst.ins["INS 1"].err and not pst.ins["INS 2"].err end); k(1290, function() return not sc[1477] end)      -- INS ATT: nessuna piattaforma inerziale pronta; WPN FLT: processore delle armi spento (scelte nostre)
	-- davanti
	local function vano(i) return (e.est(amb.portelli[i]) or 0) > .01 end; local function vani() return vano(1) or vano(2) or vano(3) end
	k(439, vani); k(509, function() return fm "PARK" > .5 end)
	for i = 1, 4 do k(425 + i, function() return X.imp.fuoco and X.imp.fuoco[i] end); k((425 + i) .. "B", function() return X.imp.taglio[i] end) end
	k("425B", function() return X.imp.taglio_apu.L end); k("430B", function() return X.imp.taglio_apu.R end); for _, a in ipairs { 423, 424, 425, 430 } do k(a, function() end) end      -- incendio di APU e OWF: la simulazione non lo prevede, solo prova
	-- ------------------------------------------------------------ condizioni delle spie con scritta
	local G, C = {}, {}      -- guasti presenti adesso (tablet.lua), condizioni nostre
	local function bit(x, n) return math.floor(x / n) % 2 == 1 end
	for i = 1, 4 do C["TAGLIO" .. i] = function() return X.imp.taglio[i] end end; for i = 1, 3 do C["VANO" .. i] = function() return vano(i) end end
	for i = 1, 2 do C["APU" .. i] = function() return fm("APU" .. i) > .95 end; C["INS" .. i] = function() return not pst.ins["INS " .. i].err end end
	C.PRESA_ESTERNA = function() return bit(fm "BARRE", 128) end; C.SPILLO_CHIUSO = function() for a = 2099, 2102 do if v(a) > .5 then return true end end end; C.SCIVOLO = function() return v(2040) > .5 end
	C.ALA = function() local c = fm "FRECCIA_CMD"; return c >= 15 and math.abs(c - fm "FRECCIA") > .5 end; C.AEROFRENO = function() return fm "AEROFRENO" > .03 end; C.PARCHEGGIO = L[509]; C.STERZO_TAXI = function() return v(512) < .5 end
	C.TRIM = function() return v(514) < .5 or v(515) < .5 or v(516) < .5 end; C.ARIA_CABINA = function() local q = e.soffitto(); return q and not q.aria end; C.SCALA = function() return X.avviamento and X.avviamento.servizi.scala end
	C.PROVA_TF = function() return S.prova_tf end; C.RADAR_SPENTO = function() return not R.on end; C.DVS = function() return not pst.dvs end; C.WPN_PROC = function() return not sc[1477] end
	C.MASTER = function() return s.master end; C.FUOCO = function() local q = X.imp.fuoco; return q and (q[1] or q[2] or q[3] or q[4]) end; C.AFCS_STACCATO = function() return s.t_afcs > 0 end; C.AT_STACCATA = function() return s.t_at > 0 end
	C.CARRELLO_MOTO = function() local p = S.carrello_pos or 0; return p > .02 and p < .98 end; C.LOC = function() return a_.appr == "LOC" or a_.appr == "GS" end; C.GS = function() return a_.appr == "GS" end
	local function uno(m) return function() for n in pairs(G) do if n:find(m) then return true end end end end
	C.OLIO, C.IDRAULICA, C.GENERATORE, C.APU_FERMA, C.BATTERIA = uno "OIL PRESS", uno "^HYD", uno "^GEN ", uno "^APU", uno "^BATTERY"; C.VANI = vani; C.INS = function() return C.INS1() or C.INS2() end
	C.JETT1, C.JETT2, C.JETT3 = function() return v(2000) < .5 end, function() return v(2002) < .5 end, function() return v(2004) < .5 end; C.JETT_TK = function() return v(2096) < .5 or v(2097) < .5 or v(2098) < .5 end
	C.CSD1, C.CSD2, C.CSD4 = function() return v(2010) > .5 end, function() return v(2012) > .5 end, function() return v(2014) > .5 end; C.AR_ORIDE = function() return v(2036) > .5 end
	local cond = {}; for _, q in ipairs(dati.SPIE) do local n, c = q[1], q[2]; local t, r = c:match "^(%u):(.+)$"
		if t == "G" then cond[n] = r:find "^APU . SHUTDOWN$" and function() return G[r .. ", OVERTEMP"] or G[r .. ", UNDERSPEED"] end or function() return G[r] end elseif t == "P" then cond[n] = function() return not pst.proc[r] end else cond[n] = assert(C[c], c) end end
	s.cond, s.L, s.C = cond, L, C
	s.t_afcs, s.t_at, s.master = 0, 0, false; for _, a in ipairs { 400, 410 } do anche(a, function() s.master = false end) end      -- MSTR AUDIO CUTOUT spegne anche MASTER CAUTION, fino al prossimo guasto
	local eng, at
	function s.passo(dt)
		local ora = {}; for _, g in ipairs(X.tab.guasti) do ora[g.n] = true; if not G[g.n] then s.master = true end end; if not next(ora) then s.master = false end; G = ora
		s.t_afcs, s.t_at = math.max(0, s.t_afcs - dt), math.max(0, s.t_at - dt); if eng and not a_.eng then s.t_afcs = M.STACCO elseif a_.eng then s.t_afcs = 0 end; if at and a_.at == nil then s.t_at = M.STACCO elseif a_.at ~= nil then s.t_at = 0 end; eng, at = a_.eng, a_.at ~= nil
	end
	function s.accesa(n) local f = cond[n]; return f and f() and true or false end
	-- luce di ogni tasto: davanti seguono prova e DIM del soffitto, dietro quelli della propria postazione; un tasto senza stato si accende finche' e' premuto
	function s.tasti(sof)
		local r = {}; local c, oso, dso = sof.corrente, { v(1413) > .5, v(1414) > .5 }, { v(1407) > .5, v(1408) > .5 }
		for _, q in ipairs(dati.TASTI) do local a, n = q[1], q[2]; local x = 0
			if c then local f = L[n:match "B$" and a .. "B" or a]; local on; if f then on = f() else on = v(a) > .5 end
				if a < 1000 then x = on and (sof.dim and M.DIM or 1) or sof.prova_altre or 0 else local p = a >= 1534 and a <= 1597 and dso or oso; x = p[1] and 1 or on and (p[2] and 1 or M.DIM) or 0 end end
			r[n] = x end
		return r
	end
	-- spie della plancia e del piedistallo; quelle del soffitto le scrive soffitto.lua, che chiede accesa(nome)
	function s.spie(sof)
		local r = {}; local forza = sof.dim and M.DIM or 1; local prova = sof.corrente and sof.prova_altre or 0
		for n, f in pairs(cond) do if n:sub(1, 4) ~= "OVH_" then r[n] = sof.corrente and f() and forza or prova end end
		local gira = X.imp and X.imp.comb.gira or {}; for i = 1, 9 do local n = ({ "F1", "F2", "WL", "WR", "F3", "F4" })[i]; r["FUEL_ACFT_" .. i] = sof.corrente and n and gira[n] and forza or prova end      -- pompa di travaso in funzione: dedotto, i nove puntini sono i nove serbatoi con pompa
		r.TACAN_ROSSA = prova      -- funzione non nota: si accende solo nella prova
		return r
	end
	return s
end
return M
