-- Postazione dell'OSO: unisce pagina armi (bersagli.lua), pod (atp.lua) e radar (radar.lua) a tasti, IKB, pannelli TGT POD e RADAR e schermi.
-- Lo schermo alto dell'OSO ha tre pagine: 1 carta, 2 WPN, 3 TGT POD. Le frecce e i numeri della IKB lavorano sulla pagina mostrata; le frecce, i tasti e gli assi HOTAS SLEW muovono il cursore del radar oppure il pod secondo o.ctrl, scritto in basso sullo schermo radar e in alto sull'immagine del pod.
local O = {}
O.PAGINE = { "MAP", "WPN", "TGT POD" }
-- Aspetto del video del pod, { TV, infrarosso }: tinta (piu' bassa = piu' scuro), contrasto, opacita' 0-255 di velo grigio, grana, righe e bordi scuri, fuoco = sfocatura fissa in pollici. STILE = quello in uso
O.STILI = {
	{ { tinta = { 200, 155, 105 }, contrasto = 3.2, velo = 0, grana = 0, righe = 0, bordi = 0, fuoco = 0 }, { tinta = { 200, 200, 200 }, contrasto = 3.2, velo = 0, grana = 0, righe = 0, bordi = 0, fuoco = 0 } },
	{ { tinta = { 165, 135, 98 }, contrasto = 3.0, velo = 8, grana = 14, righe = 35, bordi = 60, fuoco = .012 }, { tinta = { 165, 165, 165 }, contrasto = 3.0, velo = 0, grana = 18, righe = 35, bordi = 60, fuoco = .014 } },
	{ { tinta = { 140, 118, 88 }, contrasto = 2.8, velo = 18, grana = 26, righe = 55, bordi = 90, fuoco = .020 }, { tinta = { 140, 140, 140 }, contrasto = 2.8, velo = 8, grana = 32, righe = 55, bordi = 90, fuoco = .022 } },
	{ { tinta = { 118, 104, 82 }, contrasto = 2.6, velo = 30, grana = 42, righe = 80, bordi = 120, fuoco = .028 }, { tinta = { 118, 118, 118 }, contrasto = 2.6, velo = 14, grana = 50, righe = 80, bordi = 120, fuoco = .031 } } }
O.STILE, O.VIDEO_PROVA = 3, false      -- VIDEO_PROVA: disegna tutti gli stili, scelti da TP_VAR (solo per autoprova_video.lua)
O.FUOCO = { MAX = .045, CALO = 2.4, GIRO = .35 }      -- autofocus (scelta nostra): raggio massimo in pollici, spegnimento al secondo, secondi fra un passaggio a fuoco e l'altro
O.N_WP, O.N_MK, O.N_OG, O.N_MT, O.N_RT, O.N_RB, O.N_RL = 8, 6, 24, 8, 16, 8, 8; O.N_RW, O.N_RK = 8, 6; O.N_VOCI, O.N_RIC, O.N_SMS, O.N_TIPI = 8, 17, 28, 6      -- righe del menu dei punti
local IKB = { "1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0", "CLR", "LIST", "BKSP", "ENTR", "SU", "GIU", "SX", "DX" }      -- argomenti 1931-1949; le lettere A-Z sono 1950-1975, Enter 1976, Del 1977
-- scritte accanto ai tasti dello schermo alto: scelta nostra, tranne FWD, INTMD, AFT, WPN, TGT POD, MAP e X HAIR (pannelli). Numeri: 1-9 sopra, 10-18 sotto, 19-26 sinistra, 27-34 destra
O.TASTI = {
	[2] = { [1] = "MAN", [2] = "CCRP", [3] = "CARPET", [10] = "LEN", [11] = "AZ", [12] = "ALT", [13] = "QTY", [14] = "INT", [15] = "CANCEL", [22] = "A-", [23] = "A+", [24] = "ALL", [25] = "CLR", [26] = "LL/MGRS", [27] = "WPT", [28] = "MARK", [29] = "COORD", [30] = "L-", [31] = "L+", [32] = "ASSIGN", [33] = "POD PNT", [34] = "X HAIR" },      -- LEN/AZ/ALT/QTY/INT/CANCEL in basso (10-15), solo in CARPET; OSB 16-18 sono le pagine MAP/WPN/TGT POD; stive scelte dai tasti della dash (1622/1624/1626)
	[3] = { [1] = "TV/IR", [3] = "FOV", [7] = "FLYTO", [10] = "LASE", [11] = "PTR", [12] = "CODE", [13] = "MARK",      -- guarda il cursore, traccia MT e punto all'arma: solo da tastiera e joystick (scelta dell'utente)
		[19] = "WPT", [20] = "MARK", [21] = "TGT", [22] = "V-", [23] = "V+", [24] = "SLAVE", [25] = "COORD", [26] = "LL/MGRS", [27] = "MT", [28] = "V DEL", [29] = "SHO WPT", [30] = "SHO MK", [31] = "RDR LINK", [32] = "DCLT" },
}
-- la stessa pagina WPN sugli altri due schermi: quello basso dell'OSO (28 tasti: 1-8 sopra, 9-16 sotto, 17-22 sinistra, 23-28 destra) e quello grande al centro (34 tasti, disposti come lo schermo alto)
O.BASSO = { [1] = "ALL", [2] = "CLR", [3] = "COORD", [4] = "LL/MGRS", [5] = "POD PNT", [6] = "X HAIR", [9] = "LEN", [10] = "AZ", [11] = "ALT", [12] = "QTY", [13] = "INT", [14] = "CANCEL", [20] = "A-", [21] = "A+", [23] = "WPT", [24] = "MARK", [25] = "L-", [26] = "L+", [27] = "ASSIGN" }
O.PAG_BASSO, O.PAG_CENTRO = { [15] = "SMS", [16] = "WPN" }, { [17] = "LIST", [18] = "WPN" }      -- schermo basso OSO: SMS (Stores Management System, le 3 stive coi lanciatori), piu' WPN; schermo centrale: LIST e WPN
	function O.testi()
	local t = {}; local function a(p, s) for q in s:gmatch "%S+" do t[#t + 1] = p .. q end end; local function n(p, k, d) for i = 1, k do t[#t + 1] = p .. i .. (d or "") end end
	for i = 1, 3 do a("WP_B" .. i, "S Q P D") end; a("WP_", "PODS CON LT AT DN DC DE DB MSG IN RQ RSI RNO CFG STK E1 E2 E3 N1 N2 N3 ERR"); for i = 1, 8 do a("WP_A" .. i, "N T C E"); a("WP_L" .. i, "T C") end
	a("SM_", "CON OK NO"); for i = 1, 3 do a("SM_" .. i, "S N E X T1 T2 T3 T4 T5 T6 Q1 Q2 Q3 Q4 Q5 Q6"); n("SM_" .. i .. "_", O.N_SMS, "L") end      -- pagina SMS
	a("TP_", "SENS POL FOV MODO LAS PTR COD LA LO EL RNG BRG ACQ VT MSG STBY MTN E1 E2 E3 N1 N2 N3 ERR OT"); n("TP_W", O.N_WP, "_T"); n("TP_K", O.N_MK, "_T"); n("TP_MT", O.N_MT, "_T"); for i = 1, O.N_VOCI do a("TP_V" .. i, "T C") end
	a("RR_", "MODO SC1 SC2 SC3 SC4 ANT EXP CU1 CU2 CU3 CU4 MSG TK1 TK2 TK3 TK4 TK5 TK6 STATO LEG BAR"); n("RR_B", O.N_RB, "_T"); n("RR_W", O.N_RW, "_T"); n("RR_K", O.N_RK, "_T")
		local RD = dofile(AVIO_CARTELLA .. "radar.lua"); for _, g in ipairs { RD.RB, RD.QD } do n("RR_" .. g.k, g.n * g.nc / g.seg) end; return t      -- tratti di riga dell'immagine radar
end

function O.collega(e, N, nav, S, amb, mfd, D, B, A, RD, X, F, C)
	local CAM, SL = dofile(AVIO_CARTELLA .. "camera.lua"), dofile(AVIO_CARTELLA .. "slew.lua"); local STV, SAG = dofile(AVIO_CARTELLA .. "stive.lua"), dofile(AVIO_CARTELLA .. "sagome_armi.lua")
	local o = { pag = 1, basso = 1, centro = 1, coord = "LL", simboli = true, legati = true, sho_w = true, sho_m = true, frecce = { SU = 0, GIU = 0, SX = 0, DX = 0 }, tocco = {}, asse = { 0, 0 }, rampa = SL.nuova(), sms0 = { { posti = {}, ora = {} }, { posti = {}, ora = {} }, { posti = {}, ora = {} } } }      -- sms0: per stiva, posti visti carichi (k -> sigla), cosi' quelli sganciati restano disegnati
	-- chi comanda lo SLEW: "RDR" cursore del radar, "TGP" pod. Regola unica: aprire la pagina TGT POD (col pod a bordo) lo da' al pod, chiuderla lo rende al radar, il comando 10176 lo passa da uno all'altro in ogni momento (e apre la pagina del pod se serve)
	o.ctrl = "RDR"; local function passa(k) if k == o.ctrl then return end; o.ctrl = k; o.tocco = {}; o.rampa = SL.nuova() end
	-- telecamera orientabile: opzione del modulo podSteer (accesa se manca); 0 = telecamera fissa e nessun aggancio a DCS
	local ORI; function o.orienta() if ORI == nil then local k, q = pcall(function() return get_plugin_option_value("B-1B_IBS", "podSteer", "local") end); ORI = not (k and tonumber(q) == 0) end; return ORI end
	-- laser vero: opzione del modulo podLaser (acceso se manca); 0 = solo distanza, come prima
	local LAS; function o.laser_vero() if LAS == nil then local k, q = pcall(function() return get_plugin_option_value("B-1B_IBS", "podLaser", "local") end); LAS = not (k and tonumber(q) == 0) end; return LAS end
	local function formato() return o.coord end; local ARM = B.nuovo(N, nav, S, amb, C, formato); local P = A.nuovo(N, S, amb, amb.monte_pod); local R = RD.nuovo(N, S, amb); o.arm, o.pod, o.radar = ARM, P, R
	local function modo() return o.attacco and o.attacco.modo end      -- modo di sgancio scelto (MAN, CCRP, CARPET): in CARPET cambia il senso di STICK, ALL e CLR
	amb.nota = amb.nota or e.nota
	amb.mobili = function() return P.mobili end
	local ed = B.editor(N, amb, S, C, formato); o.ed = ed;                          -- coordinate da cercare col pod; cod = codice laser in battitura
	local FT = 3.28084
	local function gradi(a) local g = math.floor((a - (S.decl or 0)) * 180 / math.pi + .5) % 360; return ("%03d"):format(g == 0 and 360 or g) end      -- gradi bussola MAGNETICI (vero - declinazione)
	local function geo(p) local la, lo = amb.geo(p.x, p.z); if not la then return "", "" end; return N.geo(la, lo) end
	local function dms(p) local la, lo = p.la, p.lo; if not la then la, lo = amb.geo(p.x, p.z) end; return la, lo end      -- le coordinate battute restano quelle battute
	local function due(p) local la, lo = dms(p); if not la then return "", "" end; return C.coppia(la, lo, o.coord) end
	local function riga(p, stretta) local la, lo = dms(p); return la and C.riga(la, lo, o.coord, stretta) or "" end
	function o.formato() o.coord = o.coord == "LL" and "MGRS" or "LL"; ARM.ed.converti(); ed.converti() end
	local function nm(d) d = d / N.NM; return d < 100 and ("%.1f"):format(d) or ("%.0f"):format(d) end
	-- ------------------------------------------------ pod: sorgenti e passaggi
	local function su_wp() P.cerca(function() local w = nav.fp[nav.att]; return w and { x = w.x, z = w.z } end, "WPT") end; su_wp()      -- il terreno sotto al punto: w.alt e' la quota di rotta
	-- ACQ: il punto su cui porta SLAVE. Si sceglie dai menu WPT, MARK e TGT della pagina TGT POD; finche' non si sceglie nulla e' il waypoint attivo
	o.acq = nil; o.menu = nil                   -- acq = { k = "WPT" "MARK" "TGT", p = punto }; o.menu = menu aperto
	local TIPI, VUOTI = { WPT = 1, MARK = 2, TGT = 3, MT = 4 }, { MT = "NO TRACKS", WPT = "NO WAYPOINTS", MARK = "NO MARKS", TGT = "NO TARGETS" }
	local function voci(k)                          -- { s = sigla, n = nome, p = punto }: waypoint in ordine di rotta, markpoint dal piu' recente, bersagli delle armi stiva per stiva
		local l = {}
		if k == "WPT" then for i, w in ipairs(nav.fp) do l[i] = { s = "WP" .. i, n = w.n, p = w } end
		elseif k == "MARK" then for i = #nav.marche, 1, -1 do local m = nav.marche[i]; l[#l + 1] = { s = m.n, n = "", p = m } end
		elseif k == "MT" then for i, q in ipairs(P.mt) do local m = q.id and P.mobili[q.id]; l[i] = { s = "MT" .. q.num, n = not q.id and "GROUND" or m and m.vx ^ 2 + m.vz ^ 2 > 2 and "MOVING" or "", p = q, i = i } end      -- tracce del pod
		else local visti = {}; if modo() == "CARPET" and ARM.carpet then visti[ARM.carpet] = true; l[#l + 1] = { s = "TG1", n = ARM.carpet.n, p = ARM.carpet } end; for i = 1, 3 do for j = 1, ARM.quante(i) do local q = ARM.bers[i][j]; if q and not visti[q] then visti[q] = true; l[#l + 1] = { s = "TG" .. #l + 1, n = q.n, p = q } end end end end
		return l
	end
	local function indice(l, p)                     -- la CDU riscrive il piano di volo a ogni EXEC: se il punto non e' piu' lo stesso oggetto si cerca per nome e posizione, poi per nome
		for i, q in ipairs(l) do if q.p == p then return i end end; if p.num then return end      -- una traccia MT cancellata non ha sostituti
		for giro = 1, 2 do for i, q in ipairs(l) do if q.p.n == p.n and (giro == 2 or math.abs(q.p.x - p.x) + math.abs(q.p.z - p.z) < 1) then return i end end end
	end
	local function scelto()                         -- voce ACQ e suo numero nell'elenco; nil se il punto non c'e' piu'
		if not o.acq then local l = voci "WPT"; return l[nav.att], nav.att end
		local l = voci(o.acq.k); local i = indice(l, o.acq.p); if i then o.acq.p = l[i].p; return l[i], i end
	end
	function o.apri_menu(k)                         -- premuto di nuovo chiude; aprendo, la riga evidenziata e' gia' l'ACQ
		if o.menu == k then o.menu = nil; return end; o.menu = k; ed.chiudi(); o.cod = nil; o.frecce.SU, o.frecce.GIU, o.tocco.SU, o.tocco.GIU = 0, 0, nil, nil
		local l = voci(k); local _, i = scelto(); if (o.acq and o.acq.k or "WPT") ~= k or not i then local q = l[k == "WPT" and nav.att or k == "MT" and P.i_mt or 1] or l[1]; if q then o.acq = { k = k, p = q.p } end end
	end
	function o.scorri(d) local l = voci(o.menu); if #l == 0 then return end; local _, i = scelto(); if (o.acq and o.acq.k or "WPT") ~= o.menu then i = nil end; i = i and N.lim(i + d, 1, #l) or 1; o.acq = { k = o.menu, p = l[i].p } end
	function o.gira_mt(d) P.gira(d); local q = P.mt[P.i_mt]; if q and (o.menu == "MT" or o.acq and o.acq.k == "MT") then o.acq = { k = "MT", p = q } end end      -- tasti rapidi: traccia successiva o precedente
	function o.cancella_mt()                       -- DEL del menu MT: toglie la riga scelta e passa a quella dopo
		if o.menu ~= "MT" then return end; local l = voci "MT"; if #l == 0 then return end; local i = o.acq and o.acq.k == "MT" and indice(l, o.acq.p) or P.i_mt; if P.cancella(i) then local q = P.mt[math.min(i, #P.mt)]; o.acq = q and { k = "MT", p = q } or nil end
	end
	function o.slave()                              -- porta sull'ACQ chi ha lo SLEW: il pod o il cursore del radar (legati, vanno insieme)
		local q = scelto(); if not q then (o.ctrl == "RDR" and R or P).dice "NO ACQ"; return end; o.menu = nil
		if o.ctrl == "RDR" then if not R.on then R.dice "RADAR OFF" else o.punta_radar(q.p) end; return end
		if not o.acq then su_wp(); return end; if o.acq.k == "MT" then P.vai(q.i); return end
		local k, p = o.acq.k, q.p; P.cerca(function()
			if k == "WPT" then local l = voci "WPT"; local i = indice(l, p); if i then p = l[i].p end; return { x = p.x, z = p.z } end; return p end, q.s)
	end
	local function punto_pod() if not P.pronto or not P.P or P.cielo then P.dice "NO POINT"; return end; return { x = P.P.x, z = P.P.z, alt = P.P.alt } end
	function o.marca() if o.ctrl == "RDR" and R.on then local c = R.cursore(); local m = N.marca(nav, c, c.alt); R.dice(m.n); return m end; local p = punto_pod(); if p then local m = N.marca(nav, p, p.alt); P.dice(m.n); return m end end
	local function leva_pod() if e.arg[1468] then e.muovi(e.arg[1468], P.acceso and 1 or 0) end end
	function o.accendi()                            -- aprire la pagina TGT POD accende il pod, senza attesa; la leva POD PWR lo segue
		P.presente = amb.pod(); if P.presente and not P.acceso then P.acceso = true; leva_pod() end; P.pronto = P.presente and P.acceso
	end
	-- UNDESIGNATE, secondo chi ha lo SLEW: radar = lascia la designazione; altrimenti spegne laser e puntatore, molla la traccia e torna sul waypoint attivo
	function o.togli()
		if o.ctrl == "RDR" then R.lascia(); local g = mfd.O.gancio; if g and g.t == "RDR DES" then mfd.O.gancio = nil end; R.dice "UNDESIGNATE"; return end
		local i = P.sotto_reticolo(); if i then local q = P.mt[i]; P.cancella(i); if o.acq and o.acq.p == q then o.acq = nil end; return end      -- reticolo su una traccia MT: cancella solo quella
		P.lase, P.ptr = false, false; su_wp(); P.dice "UNDESIGNATE"
	end
	function o.stato_pod() return not P.presente and "NO POD" or not P.acceso and "POD OFF" or P.maschera and "MASK" or nil end
	function o.passa_arma() local p = punto_pod(); if p then local ok = ARM.assegna(p, "POD", "TGT POD", modo()); P.dice(ARM.msg); return ok end; ARM.dice(o.stato_pod() or "POD ON SKY") end
	function o.rotta()                              -- FLYTO: il punto guardato entra nel piano di volo e diventa la destinazione, come il FLYTO della carta
		local p = punto_pod(); if not p then return end; o.n_fly = (o.n_fly or 0) + 1; local k = math.max(nav.att, 1); if N.inserisci(nav, k, { n = "POD" .. o.n_fly, x = p.x, z = p.z }) then N.vai(nav, k, S); P.dice("FLYTO POD" .. o.n_fly) else P.dice "FPLN FULL" end
	end
	-- ------------------------------------------------ radar e pod legati: guida l'ultimo mosso. Il pod asservito a X HAIR segue il cursore del radar; in ogni altro modo e' il cursore a seguire il punto guardato dal pod
	local cur_ = nil; local function da_radar() if not RD.ARIA[R.modo] or not cur_ then cur_ = R.cursore() end; return cur_ end      -- coi modi aria-aria il cursore sceglie aerei: il pod resta dov'era
	local function segue_radar() return P.modo == "SLAVE" and P.slave_n == "X HAIR" end
	local function guida_radar()                    -- l'operatore ha mosso il cursore: true se si puo'
		if not o.legati or RD.ARIA[R.modo] or segue_radar() then return true end; if P.pronto and (P.lase or P.ptr) then R.dice "POD LASING"; return false end      -- col laser acceso il pod non si sposta
		P.cerca(da_radar, "X HAIR"); return true
	end
	function o.riprendi()                           -- multicrew: questa cabina riprende il pod da un'altra
		P.riprendi(); if P.modo == "SLAVE" then if P.slave_n == "X HAIR" then P.cerca(da_radar, "X HAIR") elseif P.P then local p = P.P; P.cerca(function() return p end, P.slave_n) end end
	end
	-- per le carte (mfd.lua, overlay TGT POD): punto guardato, se c'e', e stato del pod in una riga
	function mfd.pod() if not P.presente then return nil, "NO POD" elseif not P.pronto then return nil, "OFF" elseif P.maschera then return nil, "MASKED" elseif P.cielo or not P.P then return nil, "NO GROUND POINT" end; return P.P, P.lase and P.modo .. " LASE" or P.modo end
	function o.punta_radar(p) if p and guida_radar() then R.cur = { x = p.x, z = p.z } end end
	function o.cambia_ctrl()
		if o.ctrl == "TGP" then passa "RDR"; return end
		P.presente = amb.pod(); if not P.presente then R.dice "SLEW TGP: NO POD"; return end; if o.pag ~= 3 then o.pagina(3) else o.accendi(); passa "TGP" end
	end
	function o.des_radar() local p = R.designa(); if p then guida_radar(); mfd.O.gancio = { p = p, t = "RDR DES", libero = true } end end      -- tasto DES
	-- ------------------------------------------------ tasti dello schermo alto
	-- CARPET: LEN/AZ/ALT/QTY/INT impostano la passata (QTY e INT si escludono, l'altro e' calcolato); ALL tutta la stiva (MAN/CCRP), CLR cancella la mira CARPET o toglie il bersaglio; ASSIGN, POD PNT, X HAIR e COORD danno la mira unica. Le stive si scelgono dai tasti della dash (1622/1624/1626)
	local function tasto_all() if modo() ~= "CARPET" then ARM.tutte = not ARM.tutte end end
	local function tasto_clr() ARM.togli(modo()) end
	local W = { MAN = function() if o.attacco then o.attacco.seleziona("MAN") end end, CCRP = function() if o.attacco then o.attacco.seleziona("CCRP") end end, CARPET = function() if o.attacco then o.attacco.seleziona("CARPET") end end,
		LEN = function() if o.attacco then o.attacco.inizia_input("LEN") end end, AZ = function() if o.attacco then o.attacco.inizia_input("AZ") end end, ALT = function() if o.attacco then o.attacco.inizia_input("ALT") end end,
		QTY = function() if o.attacco then o.attacco.inizia_input("QTY") end end, INT = function() if o.attacco then o.attacco.inizia_input("INT") end end, CANCEL = function() if o.attacco then o.attacco.annulla_input() end end,
		COORD = function() if ARM.ed.attivo then ARM.ed.chiudi() else ed.chiudi(); ARM.ed.apri() end end,
		["A-"] = function() ARM.arma(-1) end, ["A+"] = function() ARM.arma(1) end, ALL = tasto_all, CLR = tasto_clr, ["LL/MGRS"] = o.formato,
		WPT = function() ARM.lista "WPT" end, MARK = function() ARM.lista "MARK" end, ["L-"] = function() ARM.scorri(-1) end, ["L+"] = function() ARM.scorri(1) end,
		ASSIGN = function() if ARM.ed.attivo then o.ikb "ENTR" else ARM.conferma(modo()) end end, ["POD PNT"] = o.passa_arma, ["X HAIR"] = function() if R.on then ARM.assegna(R.cursore(), "X HAIR", "RADAR", modo()) else ARM.dice "RADAR OFF" end end }
	local function arma_osb(n) if n and W[n] then W[n]() end end
	-- zoom, INR, POINT, guarda il cursore, MT e punto all'arma (4, 5, 6, 8, 9, 14) e AREA (qui al 15: il 7 e' FLYTO) solo da tastiera e joystick: scelta dell'utente
	local T = { P.sensore, false, P.cambia_campo, function() P.ingrandisci(1) end, function() P.ingrandisci(-1) end, P.inr, o.rotta, P.punto, P.multi, P.spara, P.puntatore, function() o.cod = not o.cod and "" or nil; ed.chiudi() end, o.marca, o.passa_arma, P.area,
		[19] = function() o.apri_menu "WPT" end, [20] = function() o.apri_menu "MARK" end, [21] = function() o.apri_menu "TGT" end, [22] = function() if o.menu then o.scorri(-1) end end, [23] = function() if o.menu then o.scorri(1) end end, [24] = o.slave,
		[5] = function() if o.legati then P.cerca(da_radar, "X HAIR") else local c = R.cursore(); P.cerca(function() return c end, "X HAIR FIX") end end,
		[25] = function() o.cod, o.menu = nil, nil; if ed.attivo then ed.chiudi() else ARM.ed.chiudi(); ed.apri() end end, [26] = o.formato, [27] = function() o.apri_menu "MT" end, [28] = o.cancella_mt, [29] = function() o.sho_w = not o.sho_w end, [30] = function() o.sho_m = not o.sho_m end, [32] = function() o.simboli = not o.simboli end, [31] = function() o.legati = not o.legati; if not o.legati and segue_radar() then P.inr() end end }
	function o.pagina(k) if k == 3 then o.accendi() end; if k ~= o.pag then if k == 3 and P.presente then passa "TGP" elseif k ~= 3 then passa "RDR" end; o.pag, o.menu = k, nil; for q in pairs(o.frecce) do o.frecce[q] = 0 end; o.tocco = {}; o.rampa = SL.nuova(); P.ingrandisci(0); ed.chiudi(); o.cod = nil; if o.basso ~= 2 and o.centro ~= 2 then ARM.ed.chiudi() end end end
	function o.osb(k) if o.pag == 2 then arma_osb(O.TASTI[2][k]) elseif O.TASTI[3][k] and T[k] then T[k]() end end
	for k = 1, 34 do local prima = F[1821 + k]; F[1821 + k] = function(v)
		if k >= 16 and k <= 18 then if v > .5 then o.pagina(k - 15) end elseif o.pag == 1 then if prima then prima(v) end elseif v > .5 then o.osb(k) end end end
	for k = 1, 28 do F[1883 + k] = function(v) if v > .5 then if O.PAG_BASSO[k] then o.basso = k - 14 elseif o.basso == 2 then arma_osb(O.BASSO[k]) end end end end
	for k = 1, 34 do F[1787 + k] = function(v) if v > .5 then if O.PAG_CENTRO[k] then if k == 17 then X.facciata = o.centro == 1 and X.facciata ~= 2 and 2 or 1 end; o.centro = k - 16 elseif o.centro == 2 then arma_osb(O.TASTI[2][k]) end end end end
	-- ------------------------------------------------ IKB: prima le coordinate aperte, poi la pagina dello schermo alto
	function o.ikb(k)
		if o.attacco and o.attacco.tastiera(k) then return end
		if ARM.ed.attivo then local p = ARM.ed.tasto(k); if p then ARM.assegna(p, "COORD", "COORD", modo()) end
		elseif o.pag == 2 then
			if k == "ENTR" then ARM.conferma(modo()) elseif k == "LIST" then ARM.lista(ARM.fonte == "WPT" and "MARK" or "WPT") elseif k == "SU" then ARM.scorri(-1) elseif k == "GIU" then ARM.scorri(1) elseif k == "SX" then ARM.arma(-1) elseif k == "DX" then ARM.arma(1) elseif k == "CLR" then ARM.togli(modo()) end
		elseif o.pag == 3 then
			if ed.attivo then local p = ed.tasto(k); if p then P.cerca(function() return p end, "COORD") end
			elseif o.menu and (k == "SU" or k == "GIU") then o.scorri(k == "SU" and -1 or 1) elseif o.menu and k == "ENTR" then o.slave() elseif o.menu and k == "CLR" then o.menu = nil
			elseif o.cod then if k:match "^%d$" then if #o.cod < 4 then o.cod = o.cod .. k end elseif k == "BKSP" then o.cod = o.cod:sub(1, -2) elseif k == "CLR" then o.cod = "" elseif k == "ENTR" then if P.metti_codice(o.cod) then o.cod = nil end end end
		else if k == "ENTR" then if R.designa() then guida_radar() end elseif k == "LIST" and RD.ARIA[R.modo] then R.scegli(1) end end
	end
	local function scrive() return ARM.ed.attivo or o.attacco and o.attacco.input_attivo() or o.pag == 2 or o.pag == 3 and ed.attivo end      -- le frecce scorrono o scelgono l'emisfero invece di muovere pod o cursore
	local function nel_menu(k) return o.menu and o.pag == 3 and (k == "SU" or k == "GIU") end      -- menu aperto: su e giu' scelgono la riga
	function o.freccia(k, v) if nel_menu(k) and not scrive() then o.frecce[k] = 0; if v > .5 then o.scorri(k == "SU" and -1 or 1) end; return end; o.frecce[k] = v > .5 and 1 or 0; if v > .5 then o.tocco[k] = 1 end end      -- un tocco piu' corto di un passo conta lo stesso
	for i, k in ipairs(IKB) do F[1930 + i] = function(v)
		if o.frecce[k] and not scrive() then o.freccia(k, v); return end
		if o.frecce[k] and v <= .5 then o.frecce[k] = 0 end; if v > .5 then o.ikb(k) end end end
	for i = 1, 28 do local k = i == 27 and "ENTR" or i == 28 and "BKSP" or string.char(64 + i); F[1949 + i] = function(v) if v > .5 then o.ikb(k) end end end
	-- ------------------------------------------------ pannelli
	F[1468] = function(v) o.leva_toccata = true; P.acceso = v > .5; P.pronto = P.presente and P.acceso end; F[1469] = function(v) P.arm = v > .5 end
	for a, m in pairs { [1598] = "HI-RES", [1600] = "RB", [1601] = "MAP", [1602] = "RNDVS", [1603] = "GMTI", [1605] = "GND BCN", [1606] = "WX", [1607] = "AIR BCN" } do F[a] = function(v) if v > .5 then R.metti(m) end end end
	F[1610] = function(v) if v > .5 then R.gira_scala() end end      -- basculante UP/DN: nel modello e' un tasto solo, quindi gira le scale
	F[1611] = function(v) R.atten = v end; F[1612] = function(v) R.fade = v end; F[1613] = function(v) R.tilt = v end; F[1614] = function(v) R.exp = v > .5 and 4 or 8 end
	for a, k in pairs { [1615] = "L", [1616] = "FWD", [1617] = "R" } do F[a] = function(v) if v > .5 then R.antenna(k) end end end
	F[1484] = function(v) if v > .5 then R.on = not R.on end end      -- NAV PWR RDR
	F[1508] = function(v) if v > .5 then o.des_radar() end end; F[1510] = function(v) if v > .5 then R.lascia() end end      -- DES, REJ
	F[1515] = function(v) if v > .5 and nav.fp[nav.att] then o.punta_radar(nav.fp[nav.att]) end end      -- X HAIR DEST
	F[1518] = function(v) if v > .5 then local q = ARM.scelto(modo()); if q then o.punta_radar(q) else R.dice "NO TGT" end end end      -- X HAIR TO TGT (in CARPET la mira unica)
	-- comandi da tastiera e joystick (genera_mod.py)
	o.fermo = {}; for i, n in ipairs { "orizzontale", "verticale" } do o.fermo[i] = SL.riposo(function(s) e.nota("HOTAS SLEW " .. n .. ": " .. s) end) end
	o.K = { [10146] = 1, [10148] = 3, [10149] = 4, [10150] = 5, [10151] = 15, [10152] = 8, [10153] = 9, [10154] = 10, [10155] = 11, [10156] = 13, [10157] = 14 }
	local MODI_R = { "RB", "MAP", "HI-RES", "DBS", "GMTI", "GND BCN", "WX", "RNDVS", "AIR BCN" }
	local ALTRI = {      -- 10177-10186, 10201, 10202
		[10177] = function() if o.ctrl == "RDR" then o.des_radar() else P.spara() end end, [10178] = function() local k = 0; for i, m in ipairs(MODI_R) do if m == R.modo then k = i end end; R.metti(MODI_R[k % #MODI_R + 1]); R.dice(R.modo) end,
		[10179] = T[5], [10180] = P.inr, [10181] = su_wp, [10201] = o.slave, [10182] = T[31], [10183] = function() if e.arg[1469] then e.muovi(e.arg[1469], P.arm and 0 or 1) end; F[1469](P.arm and 0 or 1) end, [10184] = o.rotta, [10185] = function() o.gira_mt(1) end, [10202] = function() o.gira_mt(-1) end, [10186] = function() if F[1484] then F[1484](1) end end,
	}
	function o.comando(c, v)
		if c == 10176 then o.cambia_ctrl(); return true elseif ALTRI[c] then ALTRI[c](); return true end
		local f = ({ [10140] = "SX", [10141] = "DX", [10142] = "SU", [10143] = "GIU" })[c]; if f then o.freccia(f, v); return true end
		if c == 10144 or c == 10145 then o.fermo[c - 10143].grezzo(v); return true end
		if c == 10161 then o.togli(); return true end
		if c == 10158 then o.pagina(o.pag % 3 + 1); return true elseif c == 10159 or c == 10160 then R.scala(c == 10159 and 1 or -1); return true end
		if c == 10149 or c == 10150 then P.ingrandisci(v > .5 and (c == 10149 and 1 or -1) or 0); return true end      -- zoom tenuto
		if c == 10152 then P.premi(v > .5); return true end      -- POINT TRACK: tocco o tenuto
		if o.K[c] then T[o.K[c]](); return true end
	end
	-- ------------------------------------------------ scrittura delle pagine
	local visti = {}
	local function segno(n, x, y, t, st) D(n .. "_ON", x and (st or 1) or 0); if not x and not visti[n] then visti[n] = true; D(n .. "_X", 0); D(n .. "_Y", 0); if n:match "^TP_MT" then for _, k in ipairs { "_XA", "_XB", "_YA", "_YB" } do D(n .. k, 0) end end end; if x then D(n .. "_X", x); D(n .. "_Y", y); if t then D(n .. "_T", t) end end end
	local function campi(p, q) for c = 1, 3 do D(p .. "E" .. c, q.testo(c)); D(p .. "N" .. c, q.nome(c)) end; D(p .. "ED", q.attivo and 1 or 0); D(p .. "EC", q.campo); D(p .. "ERR", q.err) end
	local STATO = { [0] = "CL", "MOVE", "OPEN" }
	local function pag_armi()
		local s = ARM.s or {}; local md = modo(); local cp = md == "CARPET"; D("WP_STIVA", ARM.stiva)
		D("WP_TUTTE", ((not cp and ARM.tutte) and 1 or 0))
		local csel, cqty = {}, 0      -- CARPET: le prime QTY bombe del tipo scelto (ordine FWD->AFT) sono quelle che partono; le evidenzio nella lista
		if cp then cqty = (X.sgancio and X.sgancio.carpet.qty) or 1; local disp = ARM.carpet_disponibili(); for idx = 1, math.min(cqty, #disp) do local ce = disp[idx]; csel[ce.i .. "/" .. ce.k] = true end end
		for i = 1, 3 do local q = s[i]; local c = q and q.s and q.n > 0; local p = e.est(amb.portelli[i]); D("WP_B" .. i .. "S", q and q.s or ""); D("WP_B" .. i .. "Q", c and ("%d"):format(q.n) or ""); D("WP_B" .. i .. "P", q and q.lb > 0 and ("%.0f LB"):format(q.lb) or ""); D("WP_B" .. i .. "D", (c and "LOADED" or "EMPTY") .. "  DOOR " .. STATO[p >= .99 and 2 or p > .01 and 1 or 0]) end
		D("WP_PODS", P.presente and (P.pronto and "ATP  READY" or "ATP  OFF") or "NO POD"); D("WP_CON", X.sgancio and X.sgancio.riga() or ""); D("WP_CFG", X.sgancio and X.sgancio.indicazione() or ""); D("WP_MODE", X.sgancio and ({ MAN = 1, CCRP = 2, CARPET = 3 })[X.sgancio.modo] or 0)
		local st, k, n = s[ARM.stiva], ARM.sel[ARM.stiva], ARM.quante(ARM.stiva); local da = N.lim(k - 4, 0, math.max(0, n - 8)); D("WP_AT", n > 0 and ("%s  %d/%d"):format(ARM.sigla(ARM.stiva), k, n) or "NO WEAPONS"); D("WP_ASEL", n > 0 and k - da or 0)
		for i = 1, 8 do local j = i + da; local p = "WP_A" .. i
			if cp then      -- CARPET: elenco delle bombe della stiva (tipo); DROP su quelle che partono in questa passata (prime QTY del tipo scelto); nessun bersaglio per bomba
				local pst = st and st.posti and st.posti[j]; D(p .. "N", j <= n and ("%02d"):format(j) or ""); D(p .. "T", j <= n and (pst and pst.s or st and st.s or "") or ""); D(p .. "C", j <= n and csel[ARM.stiva .. "/" .. j] and "DROP" or ""); D(p .. "E", "")
			else
				local q = j <= n and ARM.bers[ARM.stiva][j]; local mix = j <= n and st.s == "MIXED" and st.posti and st.posti[j]; D(p .. "N", j <= n and ("%02d"):format(j) or ""); D(p .. "T", mix and mix.s or q and q.n:sub(1, 12) or j <= n and "NO TGT" or ""); D(p .. "C", mix and (q and q.n:sub(1, 20) or "NO TGT") or q and riga(q, true) or ""); D(p .. "E", q and ("%.0f"):format(q.alt * FT) or "")
			end
		end
		local q = ARM.scelto(md); if not cp and n == 0 then q = nil end
		D("WP_DN", q and (cp and ("AIM  %s  (%s)"):format(q.n, q.fonte) or ("%s %02d  %s  (%s)"):format(ARM.sigla(ARM.stiva), k, q.n, q.fonte)) or ""); D("WP_DC", q and riga(q) or ""); D("WP_DE", q and ("ELEV %.0f FT"):format(q.alt * FT) or ""); D("WP_DB", q and ("%s*/%sNM"):format(gradi(N.brg(S, q)), nm(N.dist(S, q))) or "")
		if cp then local tot = ARM.carpet_quante(); D("WP_STK", ("QTY %d  AVAIL %d"):format(cqty, tot)); D("WP_STKS", 0) else D("WP_STK", ""); D("WP_STKS", 0) end
		-- sotto l'arma scelta: quante ne restano di quel tipo e il primo consenso che manca allo sgancio
		local sg = ARM.sigla(ARM.stiva); local c = n; if n > 0 and st.posti then c = 0; for _, p in ipairs(st.posti) do if p.s == sg then c = c + 1 end end end; D("WP_RQ", n > 0 and ("%s  %d LEFT"):format(sg, c) or "")
		local no = X.sgancio and X.sgancio.impedimento(); local b_ = X.sgancio and X.sgancio.baia(); if X.sgancio and not no and b_ and not X.sgancio.allineato(b_) then no = "LCHR ROTATING" end; D("WP_RSI", X.sgancio and not no and "REL READY" or ""); D("WP_RNO", no and "NO REL: " .. no or "")
		local l, r = ARM.elenco(), ARM.riga[ARM.fonte]; if r > math.max(1, #l) then r = math.max(1, #l); ARM.riga[ARM.fonte] = r end; local d0 = N.lim(r - 4, 0, math.max(0, #l - 8)); D("WP_FON", ARM.fonte == "WPT" and 1 or 2); D("WP_LT", ("%s  %d/%d"):format(ARM.fonte, #l > 0 and r or 0, #l)); D("WP_LSEL", #l > 0 and r - d0 or 0)
		for i = 1, 8 do local w = l[i + d0]; D("WP_L" .. i .. "T", w and w.t:sub(1, 12) or ""); D("WP_L" .. i .. "C", w and nm(N.dist(S, w.p)) or "") end
		campi("WP_", ARM.ed); D("WP_MSG", ARM.msg); D("WP_IN", X.sgancio and X.sgancio.input_testo() or ""); D("WP_MG", o.coord == "MGRS" and 1 or 0)
	end
	-- SMS (Stores Management System): le 3 stive coi lanciatori visti da dietro, guardando il muso (destra dell'aereo a destra). Disegno in pagina_tabella.lua.
	-- SM_<i>_<k> = posto k della stiva i: 0 mai caricato, 1 carico, 2 sganciato, 3 prossima arma (in CARPET: le bombe che partono). SM_<i>_<k>L = numero del posto; SM_<i>_<k>G = 1 bersaglio assegnato.
	-- SM_<i>Y = lanciatore (0 niente, 1 CBM, 2 SECBM, 3 MPRL), SM_<i>A = angolo del tamburo, lo stesso mandato al modello esterno (sgancio.lua, tam), SM_<i>P = apertura dei portelli, SM_<i>PC = 1 chiusi 2 in moto 3 aperti
	local TELAI = { CBM = 1, SECBM = 2, MPRL = 3 }
	local function leggi_sms(i)      -- posti della stiva nell'ordine delle armi: lista { k, s }, caricati, mai visti
		local q, mem, sg = ARM.s and ARM.s[i], o.sms0[i], X.sgancio; local sis = q and q.sis; if not sis and mem.sis and not S.terra then mem.ora = {}; return {}, mem end      -- in volo, ultima arma uscita e stazione sparita: il lanciatore c'e' ancora, vuoto
		if not sis then o.sms0[i] = { posti = {}, ora = {} }; return {}, o.sms0[i] end
		local l, ora = {}, {}
		if q.posti then for j, p in ipairs(q.posti) do l[j] = { k = p.k, s = p.s, via = sg and sg.usciti[p.staz] } end      -- via: gia' ordinata, DCS la toglie un attimo dopo
		else local r = STV.ordine(sis, q.pieni); local n, tolte = q.n, sg and sg.tolte[i] and sg.tolte[i].n or 0; if r then for j = 1, n do l[j] = { k = r[#r - n + j], s = q.s, via = j <= tolte } end end end
		for _, p in ipairs(l) do ora[p.k] = p.s end
		local nuova = mem.sis ~= sis or mem.pieni ~= q.pieni; for k, s in pairs(ora) do if mem.ora[k] ~= s then nuova = true end end      -- un posto che si riempie = ricarica: la memoria riparte
		if nuova then mem = { sis = sis, pieni = q.pieni, posti = {} }; o.sms0[i] = mem; if not q.posti and #l > 0 then for _, k in ipairs(STV.ordine(sis, q.pieni)) do mem.posti[k] = q.s end end end
		mem.ora = ora; for k, s in pairs(ora) do mem.posti[k] = s end; return l, mem
	end
	local tam0 = {}
	local function gira_sms() local sg = X.sgancio; for i = 1, 3 do D("SM_" .. i .. "A", sg and sg.tam[i] or 0); D("SM_" .. i .. "P", N.lim(e.est(amb.portelli[i]), 0, 1)) end end
	local function pag_sms(mostra)
		local sg = X.sgancio; local cp, via = modo() == "CARPET", { {}, {}, {} }
		if cp and sg then local d = sg.disp_carpet(); for j = 1, math.min(#d, math.max(0, (sg.carpet.qty or 1) - sg.run)) do via[d[j].i][d[j].k] = true end end
		for i = 1, 3 do local l, mem = leggi_sms(i)
			if mostra then
				local q = ARM.s and ARM.s[i] or {}; local b = "SM_" .. i; local sis = q.sis or mem.sis; local st, tg, pross = {}, {}, nil; local att = sg and sg.pros[i]
				for k in pairs(mem.posti) do st[k] = 2 end
				for j, p in ipairs(l) do if not p.via then st[p.k] = 1; if not cp and ARM.bers[i][j] then tg[p.k] = 1 end
					if cp then if via[i][j] then st[p.k] = 3; pross = pross or p end
					elseif q.posti then if att and att.k == p.k then st[p.k] = 3; pross = p end
					elseif i == ARM.stiva and not pross then st[p.k] = 3; pross = p end end end
				-- tipi presenti, nell'ordine dei posti: rimaste / caricate. SM_<i>_<k>C = sagoma * 4 + stato (sagome_armi.lua), SM_<i>F<r> = sagoma della riga r dell'elenco
				local tipi, per = {}, {}; for k = 1, O.N_SMS do local s = mem.posti[k]; if s then local t = per[s]; if not t then t = { s = s, n = 0, tot = 0 }; per[s] = t; tipi[#tipi + 1] = t end; t.tot = t.tot + 1; if st[k] ~= 2 then t.n = t.n + 1 end end end
				for k = 1, O.N_SMS do local s = mem.posti[k]; D(b .. "_" .. k, st[k] or 0); D(b .. "_" .. k .. "C", s and (SAG.N[s] or 0) * 4 + st[k] or 0); D(b .. "_" .. k .. "G", tg[k] or 0); D(b .. "_" .. k .. "L", s and tostring(k) or "") end
				for r = 1, O.N_TIPI do local t = tipi[r]; D(b .. "F" .. r, t and SAG.N[t.s] or 0); D(b .. "T" .. r, t and t.s or ""); D(b .. "Q" .. r, t and t.n .. "/" .. t.tot or "") end
				local n, tot = 0, 0; for _, t in ipairs(tipi) do n, tot = n + t.n, tot + t.tot end
				D(b .. "Y", TELAI[sis] or 0); D(b .. "S", sis or ""); D(b .. "N", tot > 0 and n .. "/" .. tot or ""); D(b .. "E", q.s == "UNKNOWN" and "UNKNOWN STORE" or not sis and "EMPTY" or "")
				D(b .. "X", pross and ("NEXT %d %s"):format(pross.k, pross.s) or "")
				-- lanciatore rotante: 1 in posizione, 2 gira, 3 fermo fuori posizione (senza corrente o WPN PWR)
				local a, v = 0, sg and sg.tam[i]; if sis == "MPRL" and sg then local m = sg.ang[i]; if tam0[i] and math.abs(v - tam0[i]) > 1e-6 then a = 2 elseif m and pross then a = math.abs((m - v + .5) % 1 - .5) < 1e-5 and 1 or 3 end end; D(b .. "R", a)
				local p = e.est(amb.portelli[i]); D(b .. "PC", p >= .99 and 3 or p > .01 and 2 or 1)
			end
			tam0[i] = sg and sg.tam[i]
		end
		if not mostra then return end
		local no = sg and sg.impedimento(); if sg and not no and not sg.allineato(sg.baia()) then no = "LCHR ROTATING" end
		D("SM_SEL", ARM.stiva); D("SM_CON", sg and sg.riga() or ""); D("SM_OK", sg and not no and "REL READY" or ""); D("SM_NO", no and "NO REL: " .. no or "")
	end
	-- punto laser e puntatore IR veri, per le armi e gli aerei altrui (fm/laser.h). In multicrew lo accende una cabina sola, quella dove gira il volo. Se DCS non lo permette si avvisa una volta: resta la distanza
	local n_las, detto = 0, false
	local function manda_laser()
		local l = X.link; local qui = not l or not l.collegato() or l.pilota == l.id; local k, x, y, z = 0; if qui and o.laser_vero() then k, x, y, z = P.fascio() end
		if k > 0 then e.ordina("LAS_X", x); e.ordina("LAS_Y", y); e.ordina("LAS_Z", z); e.ordina("LAS_COD", tonumber(P.codice) or 0) end; n_las = (n_las + 1) % 1e6; e.ordina("LAS_N", n_las); e.ordina("LAS", k)
		if (P.lase or P.ptr) and e.fm "LASER" < -.5 then if not detto then detto = true; P.dice "LASER RANGE ONLY" end else detto = false end
	end
	local n_mira, t_fissa = 0, 0
	local function spegni_camera() e.ordina("CAMERA", 0); e.ordina("POD_CAMPO", 0); t_fissa = 0 end      -- pagina chiusa: DCS smette di riprendere
	-- punto guardato e segni legati all'immagine: a ogni passo veloce, o nel passo completo se il veloce non c'e'
	-- DCS da' la quota dei mezzi alle ruote: in POINT la telecamera guarda 2 m piu' su, a meta' del mezzo; coordinate e quota mostrate restano quelle a terra
	local function manda_mira()
		local mira = P.pronto and o.orienta() and P.P and P.o; e.ordina("POD_CAMPO", mira and P.fov() or 0)
		if mira then n_mira = n_mira + 1; e.ordina("POD_X", P.P.x); e.ordina("POD_Y", (P.P.alt or 0) + (P.modo == "POINT" and 2 or 0)); e.ordina("POD_Z", P.P.z); e.ordina("POD_N", n_mira) end
		return mira
	end
	-- autofocus: a ogni cambio di campo o di zoom l'immagine perde il fuoco, lo cerca passandoci sopra e si ferma in circa un secondo; finche' lo zoom si muove resta sfocata
	local fov0, forza, t_fuoco, t_grana = nil, 0, 9, 0
	local function fuoco(dt)
		local f = P.fov(); local q = O.STILI[o.stile or O.STILE][P.sens == "IR" and 2 or 1]; t_fuoco = t_fuoco + dt; local F = O.FUOCO
		if fov0 and math.abs(f / fov0 - 1) > 1e-4 then local resto = forza * math.exp(-F.CALO * t_fuoco); forza, t_fuoco = math.min(1, resto + .25 + math.abs(math.log(f / fov0))), 0 end; fov0 = f
		local z = t_fuoco < 2 and forza * math.exp(-F.CALO * t_fuoco) * math.abs(math.cos(math.pi / 2 * t_fuoco / F.GIRO)) or 0; o.sfocato = z; D("TP_SF", q.fuoco + F.MAX * z)
		t_grana = t_grana - dt; if t_grana <= 0 then t_grana = 1 / 20; o.grana = ((o.grana or 1) + math.random(1, 3) - 1) % 4 + 1; D("TP_GR", o.grana) end
	end
	local function segni_pod()
		local v = P.pronto and not P.maschera; local q_ = A.ASP; local function dentro(p_) local x, y = P.proietta(p_); if x and math.abs(x) < 1 and math.abs(y) < q_ then return x, y end end
		local n = 0; if v and o.sho_w then for i, w in ipairs(nav.fp) do if n < O.N_WP then local x, y = dentro { x = w.x, z = w.z, alt = amb.quota(w.x, w.z) or 0 }; if x then n = n + 1; segno("TP_W" .. n, x, y, i .. " " .. w.n) end end end end; for i = n + 1, O.N_WP do segno("TP_W" .. i) end
		n = 0; if v and o.sho_m then for i = #nav.marche, 1, -1 do local w = nav.marche[i]; if n < O.N_MK then local x, y = dentro { x = w.x, z = w.z, alt = amb.quota(w.x, w.z) or 0 }; if x then n = n + 1; segno("TP_K" .. n, x, y, w.n) end end end end; for i = n + 1, O.N_MK do segno("TP_K" .. i) end
		for i = 1, O.N_MT do local w = P.mt[i]; local x, y; local s = "TP_MT" .. i; if v and w then local p_ = { x = w.x, z = w.z, alt = w.alt + (w.id and A.SU or 0) }; x, y = dentro(p_)
			if x then local r = P.raggio_img(p_) * 1.15; local hx, hy = math.max(.045, r), math.max(.040, r * .6); D(s .. "_XA", N.lim(x - hx, -.98, .98)); D(s .. "_XB", N.lim(x + hx, -.98, .98)); D(s .. "_YA", N.lim(y - hy, -q_ * .97, q_ * .97)); D(s .. "_YB", N.lim(y + hy, -q_ * .97, q_ * .97)) end end      -- angoli attorno al mezzo, con una misura minima
			segno(s, x, y, w and tostring(w.num) or "", i == P.i_mt and 2 or 1) end
	end
	local function pag_pod()
		local v = P.pronto and not P.maschera; D("TP_STBY", o.stato_pod() or ""); D("TP_LEG", o.legati and 1 or 0); D("TP_SIM", o.simboli and 1 or 0); D("TP_IR", P.sens == "IR" and 1 or 0)
		-- la ripresa resta accesa anche in MASK: spegnerla e riaccenderla costerebbe un istante di nero
		e.ordina("CAMERA", P.pronto and 1 or 0); e.ordina("POD_RITMO", o.ritmo); local vuole = o.orienta(); local mira = P.pronto and vuole and P.P and P.o; e.ordina("POD_ORIENTA", vuole and 1 or 0); if not X.rapido then manda_mira() end; e.ordina("POD_SENSORE", P.sens == "IR" and 11 or 1)
		-- TP_CAM: 0 niente immagine, 1 ripresa orientata, 2 ripresa fissa (orientamento rifiutato o spento nelle opzioni), dichiarata solo dopo un secondo e mezzo
		local ori = mira and e.fm "POD_ORIENTA" > .5; t_fissa = (ori or not P.pronto) and 0 or t_fissa + .05; local cam = not v and 0 or ori and 1 or (not vuole or t_fissa > 1.5 or e.fm "POD_ORIENTA" < -.5) and 2 or 0; D("TP_CAM", cam)
		do local x, y; if cam == 2 and P.P and P.o then x, y = P.nella_camera(P.P, CAM) end; D("TP_CX", x or 0); D("TP_CY", y or 0); D("TP_CV", x and 1 or 0) end; D("TP_MG", o.coord == "MGRS" and 1 or 0)
		D("TP_SENS", P.sens); D("TP_POL", P.sens == "IR" and P.pol or ""); D("TP_FOV", ("%s Z%.1f"):format(A.CAMPI[P.campo].n, P.zoom)); D("TP_MODO", not P.pronto and "" or P.modo == "SLAVE" and "SLAVE " .. (P.slave_n or "") or P.modo); do local q, i = scelto(); D("TP_ACQ", "ACQ: " .. (q and q.s or "---")); local l = o.menu and voci(o.menu) or {}; if (o.acq and o.acq.k or "WPT") ~= o.menu then i = nil end; local d0 = N.lim((i or 1) - 4, 0, math.max(0, #l - O.N_VOCI))
			D("TP_VM", TIPI[o.menu] or 0); D("TP_VT", o.menu and (#l == 0 and VUOTI[o.menu] or ("%s  %d/%d"):format(o.menu, i or 0, #l)) or ""); D("TP_VSEL", i and o.menu and i - d0 or 0)
			for r = 1, O.N_VOCI do local v_ = l[r + d0]; D("TP_V" .. r .. "T", v_ and (v_.s .. " " .. v_.n):sub(1, 14) or ""); D("TP_V" .. r .. "C", v_ and nm(N.dist(S, v_.p)) or "") end end
		D("TP_LAS", P.lase and "LASE" or P.arm and "ARM" or "SAFE"); D("TP_LASN", P.lase and 1 or 0); D("TP_PTR", P.ptr and "PTR" or ""); D("TP_PTN", P.ptr and 1 or 0); D("TP_CDN", o.cod and 1 or 0); D("TP_COD", "CODE " .. (o.cod and o.cod .. "_" or P.codice)); D("TP_MSG", P.msg); D("TP_MTN", P.mt[P.i_mt] and ("MT%d  %d/%d"):format(P.mt[P.i_mt].num, #P.mt, A.MAX_MT) or ("MT  0/%d"):format(A.MAX_MT)); D("TP_SW", o.sho_w and 1 or 0); D("TP_SK", o.sho_m and 1 or 0); campi("TP_", ed)
		local p = v and P.P; local a, b = "", ""; if p and not P.cielo then a, b = due(p) end; D("TP_LA", a); D("TP_LO", b); D("TP_EL", p and not P.cielo and ("%.0fFT"):format(p.alt * FT) or ""); D("TP_RNG", p and P.dist and not P.cielo and nm(P.dist_l or P.dist) .. (P.dist_l and "L" or "T") or ""); D("TP_BRG", p and P.az and gradi(P.az) .. "*" or ""); D("TP_OT", v and P.coperto and "OBSCURED" or "")
		D("TP_N", v and P.az and P.az or 0); D("TP_RIC", v and P.ric and P.ric >= A.TOCCO and 1 + math.floor(P.quadro() * (O.N_RIC - 1) + .5) or 0); D("TP_TRK", (not v or P.ric and P.ric >= A.TOCCO) and 0 or P.modo == "POINT" and 2 or P.modo == "AREA" and 1 or 0)
		if not X.rapido then segni_pod(); fuoco(.05) end
	end
	local function cursore_radar()
		local pos, aria = R.schermo, RD.ARIA[R.modo]
		local c = R.cursore(); local x, y = pos(c); if not R.on then x = nil end; segno("RR_C", x, y); local a, b = due(c); local on = R.on; D("RR_LEG", on and o.legati and not aria and P.pronto and (segue_radar() and "TGP SLAVED" or "RDR SLAVED") or ""); D("RR_CU1", on and a or ""); D("RR_CU2", on and b or ""); D("RR_CU3", on and ("%s*/%sNM"):format(gradi(N.brg(S, c)), nm(N.dist(S, c))) or ""); D("RR_CU4", on and ("%.0fFT"):format(c.alt * FT) or "")
	end
	local function afcs_tkr() return X.afcs and X.afcs.sel == 3 end      -- il direttore di volo sta seguendo il radar
	local BARRE = { .01, .02, .05, .1, .2, .5, 1, 2, 5, 10, 20 }
	local function lato_(x1, n) return x1 and x1 + .22 + .09 * #tostring(n) > 3.6 and 2 or 1 end      -- 2 = nome a sinistra, vicino al bordo destro
	local function kt(v) return v * 1.94384 end
	local function dati(l) for i = 1, 6 do D("RR_TK" .. i, l and l[i] or "") end end
	local function rilev(p) local b = N.brg(S, p); local a = N.gira(b - S.hdg); return ("BRG %s* %s%.0f*"):format(gradi(b), a < 0 and "L" or "R", math.abs(a) * 180 / math.pi) end
	local function pag_radar()
		local aria, quad = RD.ARIA[R.modo], RD.QUADRI[R.modo]; local on, pos = R.on, R.schermo; D("RR_ON", not on and 0 or quad and 2 or 1); D("RR_MODO", on and R.modo or R.muto and "XMIT OFF" or "RDR OFF"); for i = 1, 4 do D("RR_SC" .. i, quad and "" or ("%g"):format(RD.SCALE[R.sc] * i / 4)) end
		D("RR_ANT", "ANT " .. R.ant); D("RR_EXP", quad and (R.lato_mappa() < 1852 and "%s%.2fNM" or "%s%.1fNM"):format(R.modo ~= "MAP" and "EXP " .. R.exp .. ":1  " or "", R.lato_mappa() / N.NM) or ""); D("RR_MSG", R.msg); D("RR_STATO", R.testo_stato())
		cursore_radar()
		-- immagine quadrata: nord e scala, senza il simbolo del nostro aereo (scelta dell'utente); in MAP anche piano di volo e aeroporti
		local nf = quad and on and R.nf; if nf and nf.quad then
			D("RR_N_R", nf.a); local k = 1; for i, b in ipairs(BARRE) do if b * N.NM / nf.l * RD.LQ <= .9 then k = i end end; local w = BARRE[k] * N.NM / nf.l * RD.LQ / 2; D("RR_BX1", -3.22 - w); D("RR_BX2", -3.22 + w); D("RR_BY", -2.32); D("RR_BAR", ("%gNM"):format(BARRE[k]))
		else if not visti.barra then visti.barra = true; for _, q in ipairs { "RR_N_R", "RR_BX1", "RR_BX2", "RR_BY" } do D(q, 0) end end end
		local map = nf and nf.quad and R.modo == "MAP"; local nw, nl, nk = 0, 0, 0
		if map then local px, py; local ca, sa, k = math.cos(nf.a), math.sin(nf.a), RD.LQ / nf.l; local M = RD.LQ / 2
			for i, w in ipairs(nav.fp) do local dx, dz = w.x - nf.x, w.z - nf.z; local x, y = (dz * ca - dx * sa) * k, (dx * ca + dz * sa) * k
				if px and nl < O.N_RL then local a, b, c, d = RD.taglia(px, py, x, y, M); if a then nl = nl + 1; local s = "RR_L" .. nl .. "_"; D(s .. "ON", 1); D(s .. "X1", a); D(s .. "Y1", b); D(s .. "X2", c); D(s .. "Y2", d) end end; px, py = x, y
				local x1, y1 = pos(w); if x1 and nw < O.N_RW then nw = nw + 1; segno("RR_W" .. nw, x1, y1, i .. " " .. w.n, lato_(x1 + 1, w.n)) end end
			for _, a in ipairs(amb.vicini(40, "APT")) do local x1, y1 = pos(a); if x1 and nk < O.N_RK then nk = nk + 1; segno("RR_K" .. nk, x1, y1, a.n, lato_(x1 + 1, a.n)) end end end
		for i = nl + 1, O.N_RL do local s = "RR_L" .. i .. "_"; D(s .. "ON", 0); if not visti[s] then visti[s] = true; for _, q in ipairs { "X1", "Y1", "X2", "Y2" } do D(s .. q, 0) end end end; for i = nw + 1, O.N_RW do segno("RR_W" .. i) end; for i = nk + 1, O.N_RK do segno("RR_K" .. i) end
		-- contatti in aria, mobili a terra
		local l = R.aerei(); local bcn = R.modo == "AIR BCN" and l or R.fari()
		for i = 1, O.N_RT do local q = l[i]; local x1, y1; if q then x1, y1 = pos(q) end; segno("RR_T" .. i, x1, y1, nil, q and (q.q.id == R.id and 3 or q.cis and 2 or 1)) end
		l = R.mobili(); for i = 1, O.N_OG do local q = l[i]; local x1, y1; if q then x1, y1 = pos(q) end; segno("RR_G" .. i, x1, y1, nil, q and q.scelto and 2 or 1) end
		-- risposte dei radiofari: arco largo quanto il fascio, poi gli impulsi del codice
		local fc = R.modo == "GND BCN" and on and R.faro() or nil
		local messi = {}      -- due nomi vicini: il secondo passa dall'altro lato
		for i = 1, O.N_RB do local s, q = "RR_B" .. i, bcn[i]; local x1, y1; if q then x1, y1 = pos(q) end; local t = q and (q.n or (q.q.tipo or "TKR") .. (q.q.alt and (" FL%03.0f"):format(q.q.alt * FT / 100) or "")) or ""; local st = lato_(x1, t); if x1 then for j = 1, i - 1 do local u = messi[j]; if u and math.abs(u[2] - y1) < .16 and math.abs(u[1] - x1) < .8 and u[3] == st then st = 3 - st end end; messi[i] = { x1, y1, st } end; segno(s, x1, y1, t, st); D(s .. "_F", x1 and q == fc and 1 or 0)
			local w, c, r = 0, 0, 0; if x1 then r = math.sqrt(x1 * x1 + (y1 - RD.VERTICE) ^ 2); w, c = N.lim(r * .035, .05, .14), q.cod; r = -math.atan2(x1, y1 - RD.VERTICE) end; D(s .. "_R", r); D(s .. "_S", -w); D(s .. "_D", w); D(s .. "_P0", 0)
			for k = 1, RD.CODICI do D(s .. "_P" .. k, .07 * k); D(s .. "_C" .. k, math.floor(c / 2 ^ (k - 1)) % 2) end end
		-- dati del contatto: aereo agganciato, mezzo inseguito o radiofaro scelto
		local k, m = R.tk, R.mezzo(); local v, ip = 0, nil
		if k then dati { k.tipo or ("TRACK %03d"):format(k.id % 1000), ("RNG %sNM"):format(nm(k.obl)), ("BRG %s* %s%.0f*"):format(gradi(k.brg), k.az < 0 and "L" or "R", math.abs(k.az) * 180 / math.pi), ("ALT %+.0fFT"):format(k.dh * FT), ("CLSR %+.0fKT"):format(kt(k.chiude)), "TTG " .. N.hms(k.tta) }
			local x1, y1 = pos(k); local x2, y2 = pos { x = k.x + k.gs * 60 * math.cos(k.trk), z = k.z + k.gs * 60 * math.sin(k.trk) }; if x1 and x2 then v = 1; D("RR_VX1", x1); D("RR_VY1", y1); D("RR_VX2", x2); D("RR_VY2", y2) end; if afcs_tkr() then ip = R.ip end
		elseif m then local b = N.brg(S, m); dati { "GMT TRK", ("RNG %sNM"):format(nm(N.dist(S, m))), rilev(m), ("SPD %.0fKT"):format(kt(math.sqrt(m.vx ^ 2 + m.vz ^ 2))), ("TRK %s*"):format(gradi(math.atan2(m.vz, m.vx))), ("RV %+.0fKT"):format(kt(-(m.vx * math.cos(b) + m.vz * math.sin(b)))) }
		elseif fc then local q = fc.p; dati { ("%s %s"):format(fc.n, q.tipo or ""), ("RNG %sNM"):format(nm(N.dist(S, q))), rilev(q), q.canale and ("CH %d%s"):format(q.canale, q.banda or "X") or q.f and ("%.2f"):format(q.f / 100) or "", ("CODE %02d"):format(fc.cod), ("EL %.0fFT"):format(fc.alt * FT) }
		else dati() end
		D("RR_V_ON", v); if v == 0 and not visti.vett then visti.vett = true; for _, q in ipairs { "RR_VX1", "RR_VY1", "RR_VX2", "RR_VY2" } do D(q, 0) end end; local xi, yi; if ip then xi, yi = pos(ip) end; segno("RR_I1", xi, yi)
	end
	local n, t, camera = 0, 9, false
	local function muovi(dt)                       -- comandi della mano: cursore del radar o pod
		local function giu(k) return math.max(o.frecce[k], o.tocco[k] or 0) end; local kx, ky = giu "DX" - giu "SX", giu "SU" - giu "GIU"; o.tocco = {}
		for i, q in ipairs(o.fermo) do q.passo(dt); o.asse[i] = SL.asse(i == 2 and -q.v or q.v) end
		local sx, sy = o.rampa.passo(dt, kx, ky, o.asse[1], o.asse[2]); o.slew_x, o.slew_y = sx, sy; if o.moto and (sx ~= 0 or sy ~= 0) then o.moto() end      -- li legge la mano (mano.lua)
		P.passo(dt, o.ctrl == "TGP" and sx or 0, o.ctrl == "TGP" and sy or 0); manda_laser(); if o.ctrl == "RDR" and (sx ~= 0 or sy ~= 0) and guida_radar() then R.muovi(sx, sy, dt) end
		if o.legati and not P.altrui and P.pronto and P.P and not P.cielo and not P.maschera and not RD.ARIA[R.modo] and not segue_radar() then R.cur = { x = P.P.x, z = P.P.z } end      -- guida il pod: il cursore del radar lo segue
	end
	function o.veloce(dt)
		muovi(dt); if o.pag == 3 or o.ripeti then manda_mira(); segni_pod(); fuoco(dt) end; if R.on then cursore_radar() end
	end
	o.ritmo = 0      -- cadenza delle riprese: la decide la libreria (fm/pod_camera.h); valori negativi solo nelle autoprove
	function o.passo(dt)
		n = n + 1; t = t + dt; if t >= .5 then t = 0; ARM.passo(.5, amb.stive()); P.presente = amb.pod(); o.eta = (o.eta or 0) + .5
			if o.eta <= 5 and not o.leva_toccata and P.presente and not P.acceso and e.fm "N21" > .5 then P.acceso = true; leva_pod() end end      -- missione cominciata a motori accesi: pod gia' acceso e pronto
		if not X.rapido then muovi(dt) end
		R.passo(dt); D("RR_CTL", o.ctrl == "RDR" and 1 or 0); D("O_PAG", o.pag); D("O_NOMI", (o.pag ~= 3 or o.simboli) and 1 or 0); D("O_BP", o.basso); D("C_BP", o.centro)
		if n % 4 == 1 then if o.pag == 2 or o.basso == 2 or o.centro == 2 or n == 1 then pag_armi() end; pag_sms(o.basso == 1 or n == 1) end; if o.basso == 1 or n == 1 then gira_sms() end      -- la memoria dei posti si aggiorna anche a pagina chiusa; il tamburo si muove a ogni passo
		if o.pag == 3 or o.ripeti or n == 1 then pag_pod(); camera = true end; if camera and o.pag ~= 3 and not o.ripeti then camera = false; spegni_camera() end
		if n % 2 == 0 then pag_radar() end; R.disegna(dt, function(g, i, v) D("RR_" .. g .. i, v) end, function(g, v) D("RR_" .. g, v) end); do local l = (X.lum.LUM_DIS or 1) ^ 1.5; for g, v in pairs(R.luci) do D("RR_" .. g, v * l) end end
	end
	return o
end
return O
