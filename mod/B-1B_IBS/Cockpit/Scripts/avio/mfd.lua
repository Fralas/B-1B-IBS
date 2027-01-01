-- Pagine dei quattro MPCD anteriori: PFD (assetto sopra) e TSD (formato TAC: mappa, rotta, datalink); sotto, su tutti e quattro, la pagina scelta coi tasti in basso: HSI, TER FLW, SA (tabelle) o ENTITY.
-- Fonti: tesi Gates 2023 fig. C-27..C-31, tesi Malycke 2022 par. 1.1.5 e fig. 9, foto notturna IBS. Tasti nella fig. C-30/31; dove manca la fonte e' scelta nostra (vedi RIFERIMENTI.md).
local M = {}
local PI, RAD, FT, KT = math.pi, math.pi / 180, 3.28084, 1.94384
local sin, cos, floor, abs, max, min = math.sin, math.cos, math.floor, math.abs, math.max, math.min
M.SCALE = { 5, 10, 20, 40, 80, 160, 320 }        -- NM all'anello esterno
M.R, M.CY, M.GRIGLIA, M.LATO = 1.94, 1.14, 31, 5.52         -- pollici: raggio dell'anello, centro della mappa, celle del rilievo, lato
M.N_WP, M.N_TR, M.N_AP, M.N_MK, M.RIGHE = 14, 16, 6, 6, 7
M.N_NV, M.N_TG, M.N_RW = 8, 12, 12
M.N_TF, M.N_DFP, M.TF_ALT = 72, 36, { 1500, 3000, 6000, 12000, 24000, 48000 }      -- TER FLW: colonne del radar, tratti della traiettoria, scale verticali in piedi
M.FRANCHI = { 200, 300, 400, 500, 600, 750, 1000, 1250, 1500, 1750, 2000 }        -- SET CLR A-K: estremi e 1000 ft pubblicati, altri passi nostri
-- Overlay del TSD, menu OVLY (scelta dell'utente, nessuna fonte): { tasto, nome, acceso all'inizio }
M.OVERLAY = { { 13, "AIRPORTS", true }, { 14, "NAVAIDS", false }, { 15, "ROUTE", true }, { 16, "TGT", true }, { 17, "MARKS", true }, { 21, "D/L", true }, { 22, "RWR", true }, { 23, "HOLD", true }, { 24, "TREND", true }, { 25, "COMPASS", true }, { 26, "TGT POD", true } }      -- TGT POD: linea dall'aereo al punto guardato dal pod (richiesta dell'utente, 30/12/2026)

-- Carta sotto lo scopo TEWS del DSO (prefisso TW_, richiesta dell'utente, 30/12/2026): prua in alto, stesso raggio (SCOPE.r) e stesse portate (PORTATE) di dso.lua; ogni portata usa i fogli della scala piu' vicina (25 NM quelli da 20, 50 da 40, 100 da 80, 200 da 160)
M.TEWS = { r = 2.48, scale = { 5, 10, 25, 50, 100, 200, 320 }, da = 3, a = 6 }

-- Tutti i parametri di testo. DCS va in crash se un "%s" legge un parametro che non contiene una stringa: vanno riempiti prima che gli schermi partano.
function M.testi()
	local t = {}; local function a(p, s) for q in s:gmatch "%S+" do t[#t + 1] = p .. q end end; local function n(p, k, d) for i = 1, k do t[#t + 1] = p .. i .. (d or "") end end
	a("P_", "CAS ALT MACH ALFA G VVI RALT HDG MIN_T QNH AMSG CMD_V CMD_Q SEL_V SEL_Q HMSG BMSG BNO T1T T2T T3T T4T T5T T6T TS TFUT TCN ILS SRC H1 H3 H4 H5 H7 H8 H2A H6A H6B"); n("P_TR", 4); n("P_V", 7); n("P_AA", 7); n("P_Q", 5); n("P_A", 4); n("P_HT", 7); n("P_TC", 3); for _, l in ipairs { "LP_", "RP_" } do a(l, "TAB"); for i = 1, M.RIGHE do n(l .. "G" .. i .. "_", 6) end end
	for _, l in ipairs { "L_", "R_", "D_", "O_" } do a(l, "MAPN RNG RNG2 NMT SU PD TAB MSG F1 F2"); n(l .. "A", 6); n(l .. "E", 4); n(l .. "N", 4); n(l .. "B", 5); n(l .. "C", 4); for i = 1, M.RIGHE do n(l .. "G" .. i .. "_", 6) end; n(l .. "W", M.N_WP, "_T"); n(l .. "K", M.N_MK, "_T"); n(l .. "AP", M.N_AP, "_T"); n(l .. "NV", M.N_NV, "_T"); n(l .. "TG", M.N_TG, "_T"); n(l .. "TR", M.N_TR, "_T"); a(l, "GA_T"); if l == "D_" or l == "O_" then for i = 1, M.RIGHE do n(l .. "Q" .. i .. "_", 4) end; n(l .. "Z", 4) end end
	a("TW_", "MAPN RNG RNG2 NMT SU PD"); n("TW_W", M.N_WP, "_T"); n("TW_K", M.N_MK, "_T"); n("TW_AP", M.N_AP, "_T"); n("TW_NV", M.N_NV, "_T"); n("TW_TG", M.N_TG, "_T"); n("TW_TR", M.N_TR, "_T")
	a("C_", "T I P N"); for _, q in ipairs { "C_L", "C_R", "C_H", "C_S" } do n(q, 4) end; return t
end

function M.nuovo(N, nav, afcs, S, amb, D)
	-- D(nome, valore) scrive un parametro; amb come per la CDU, piu' amb.tracce() e amb.quota(x,z) -> metri, mare
	local m = { min_alt = 0, rng = 10, L = { sc = 4, mappa = 2, su = true, dec = false, cx = 0, cy = 0, riga = 0 }, R = { sc = 4, mappa = 0, su = true, dec = false, cx = 0, cy = 0, riga = 0 } }
	-- pilota e copilota: pb = pagina inferiore di ogni schermo (1 HSI, 2 TER FLW, 3 SA, 4 ENTITY), st = tabella di SA (1 WPT, 6 MKPT, 7 TGT, 2 LINK, 3 SYS, nell'ordine di GIRO) e scorrimento; l'entita' scelta (gancio) e' una per pilota
	for _, l in ipairs { "L", "R" } do m[l].pb, m[l].st = { PFD = 1, TSD = 3 }, { PFD = { tab = 1, pag = 0 }, TSD = { tab = 1, pag = 0 } }; m[l].eng = { PFD = 0, TSD = 0 } end      -- eng = pagina ENG a schermo intero (pagina_motori.lua): 0 chiusa, 1 ENG, 2 SYS, 3 FUEL (pagina_carburante.lua)
	-- D e O: carte in movimento di DSO e OSO (pagina_carta.lua), stesso motore dei TSD anteriori
	for _, l in ipairs { "D", "O" } do m[l] = { tab = l == "D" and 2 or 1, sc = 4, mappa = 2, su = true, dec = false, cx = 0, cy = 0, riga = 0, pag = 0, retro = true } end
	for _, l in ipairs { "L", "R", "D", "O" } do m[l].ov = {}; for _, o in ipairs(M.OVERLAY) do m[l].ov[o[2]] = o[3] end end
	m.TW = { sc = 4, mappa = 0, su = true, cx = 0, cy = 0, riga = 0, retro = true, tews = true, scale = M.TEWS.scale, r = M.TEWS.r, ov = {} }; for _, o in ipairs(M.OVERLAY) do m.TW.ov[o[2]] = false end      -- la comanda dso.lua
	local PAGINE = { [31] = 1, [32] = 6, [33] = 7, [34] = 2, [35] = 3 }      -- carte posteriori: tasti in basso -> tabella di SA, come sul TSD del pilota; il 36 e' ENTITY (5)
	-- SA degli schermi anteriori (richiesta dell'utente, 28/12/2026): la vecchia NAV e' divisa per tipo di punto. GIRO = ordine del tasto TAB; i numeri 1, 2 e 3 sono quelli di sempre
	local GIRO, NOMI = { 1, 6, 7, 2, 3 }, { [1] = "WPT", [6] = "MKPT", [7] = "TGT", [2] = "LINK", [3] = "SYS" }
	local TIPO, DI = { [1] = "WPT", [6] = "MARK", [7] = "TGT" }, { WPT = 1, MARK = 6, TGT = 7 }
	local function in_giro(t) for i, q in ipairs(GIRO) do if q == t then return i end end; return 1 end
	-- il tasto 2 passa da una mappa alla successiva e poi a OFF. MAP carta attenuata, CHART carta piena, ELEV rilievo, LINE curve di livello; nei teatri senza mappe resta il rilievo dal vivo
	local MAPPE = { "ELEV" }; if amb.mappe then local c = {}; for _, s in ipairs(amb.mappe) do c[s.tipo] = true end; MAPPE = { "MAP", "CHART" }; if c.E then MAPPE[3] = "ELEV"; if c.L then MAPPE[4] = "LINE" end end end; for _, l in ipairs { "L", "D", "O" } do m[l].mappa = min(m[l].mappa, #MAPPE) end; M.MAPPE = MAPPE; m.MAPPE, m.OVERLAY = MAPPE, M.OVERLAY
	local function deg(a) local g = floor((a - (S.decl or 0)) / RAD + 0.5) % 360; return ("%03d"):format(g == 0 and 360 or g) end      -- gradi bussola MAGNETICI (vero - declinazione)
	local function nm(d) d = d / N.NM; return d < 100 and ("%.1f"):format(d) or ("%.0f"):format(d) end
	local function gr(t) return t end      -- nel nostro carattere l'asterisco e' il segno dei gradi
	local function lim(x, a, b) return N.lim(x, a, b) end
	-- traccia scelta: una sola per schermo, la stessa in TABLE (riquadro) ed ENTITY (dati) e sulla carta
	local function traccia_viva(id) for i, q in ipairs(amb.tracce()) do if q.id == id then return q, i end end end
	local function aggancio_traccia(q) local id = q.id; return { p = q, t = "TRACK " .. id, id = id, vivo = function() return (traccia_viva(id)) end } end
	m.aggancio_traccia = aggancio_traccia
	local function scelta(v) local g = v.gancio; if g and g.id then local _, i = traccia_viva(g.id); return i end end
	function m.scegli(l, d, giro)                    -- d = +1 successiva, -1 precedente; giro = dopo l'ultima torna alla prima
		local v, tr = m[l], amb.tracce(); if #tr == 0 then return end; local i = scelta(v)
		if not i then i = v.ult and lim(v.ult, 1, #tr) or d > 0 and 1 or #tr elseif giro then i = (i - 1 + d) % #tr + 1 else i = lim(i + d, 1, #tr) end
		v.gancio, v.ult = aggancio_traccia(tr[i]), i
	end
	-- punti: WPT = piano di volo, MARK = markpoint dal piu' recente, TGT = punti del piano chiamati TGT o TARGET, poi i bersagli dati alle armi (m.bersagli) che non coincidono con uno di quelli
	local function e_tgt(q) return q.n and (q.n:match "^TGT" or q.n:match "^TARGET") and true or false end
	local function elenco(k)                         -- { p = punto, t = scritta }
		local l = {}
		if k == "WPT" then for i, q in ipairs(nav.fp) do l[i] = { p = q, t = i .. " " .. q.n } end
		elseif k == "MARK" then for i = #nav.marche, 1, -1 do l[#l + 1] = { p = nav.marche[i], t = nav.marche[i].n } end
		else
			for i, q in ipairs(nav.fp) do if e_tgt(q) then l[#l + 1] = { p = q, t = i .. " " .. q.n } end end
			for _, q in ipairs(m.bersagli and m.bersagli() or {}) do local gia = false; for _, w in ipairs(l) do gia = gia or N.dist(w.p, q) < 1 end; if not gia then l[#l + 1] = { p = q, t = q.n } end end
		end
		return l
	end
	-- posto del punto scelto g in un elenco. EXEC della CDU rifa' tutti i punti: se l'oggetto non c'e' piu' vale lo stesso posto con lo stesso nome (fra piu' uguali il piu' vicino in lista), poi, solo con nome = true, un nome unico (punto spostato)
	local function indice(l, g, nome)
		for i, q in ipairs(l) do if q.p == g.p then return i end end
		local r, d; for i, q in ipairs(l) do if N.dist(q.p, g.p) < 1 then local e = abs(i - (g.i or 1)) + (q.p.n == g.p.n and 0 or 1000); if not r or e < d then r, d = i, e end end end; if r then return r end
		if nome then for i, q in ipairs(l) do if q.p.n == g.p.n then if r then return end; r = i end end end; return r
	end
	local function rinfresca(v)                      -- la scelta segue il suo punto; se e' stato cancellato cade
		local g = v.gancio; if not (g and g.k) then return end; local e = elenco(g.k); local i = indice(e, g, true)
		if i then g.p, g.t, g.i = e[i].p, e[i].t, i else v.gancio = nil end
	end
	function m.scorri(l, k, d, giro)                 -- frecce sulle liste dei punti: cambia solo la scelta, mai il punto attivo. Senza scelta si parte dal punto attivo (WPT) o dal primo
		local v, e = m[l], elenco(k); if #e == 0 then return end; local g = v.gancio; local i = g and g.k and indice(e, g)
		if not i then i = k == "WPT" and lim(nav.att, 1, #e) or 1 elseif giro then i = (i - 1 + d) % #e + 1 else i = lim(i + d, 1, #e) end
		v.gancio = { p = e[i].p, t = e[i].t, k = k, i = i }
	end

	-- ------------------------------------------------------------ PFD
	local KV, KQ, KA = .54 / 25, .68 / 500, .43 / 2      -- pollici per nodo, piede e grado: misurati sulla foto del 2014
	local function nastro(p, v, passo, molla, k, neg)      -- k etichette che scorrono
		local b = floor(v / passo + 0.5) * passo
		D(p .. "_SP", (b - v) / passo * molla)
		for i = 1, k do local q = b + (i - (k + 1) / 2) * passo; D(p .. i, (neg or q >= 0) and ("%d"):format(q) or "") end
	end
	local function X_brg(g) return g.brg or g.dtk end
	-- altimetro: finche' non si tocca BARO segue da solo il QNH del posto; poi vale la regolazione scelta (m.baro) e la quota mostrata si sposta come in un altimetro vero
	function m.gira_baro(n) m.std = nil; m.baro = lim(floor((m.baro or m.qnh or 29.92) * 100 + .5) + n, 2810, 3100) / 100 end
	function m.standard() if m.std then m.baro = m.std > 0 and m.std or nil; m.std = nil else m.std = m.baro or 0; m.baro = 29.92 end end
	local function scarto() return m.baro and m.qnh and 145366.45 * ((m.baro / 29.92126) ^ .190263 - (m.qnh / 29.92126) ^ .190263) or 0 end      -- piedi
	local function pfd()
		local dq = scarto(); local pr = amb.fianco and amb.fianco.prova(); local kt, ft, al, ma = pr and pr.cas or S.cas * KT, pr and pr.quota or S.quota * FT + dq, pr and pr.alfa or S.alfa, pr and pr.mach or S.mach      -- pr = ADC TEST a terra (fianco.lua)
		D("P_ROLL", S.roll); D("P_BECC", lim(S.becc / RAD, -90, 90)); D("P_FPV_Y", lim((S.gamma - S.becc) / RAD, -20, 15)); D("P_FPV_X", lim((S.deriva or 0) / RAD, -20, 20))
		nastro("P_V", kt, 25, .54, 7); nastro("P_Q", ft, 500, .68, 5); nastro("P_AA", al, 2, .43, 7, true)
		-- barre rosse solo in volo. Stallo: velocita' all'incidenza limite, cresce con i g. Overspeed: N.velocita_max, segue freccia, quota, carrello, slat e flap
		m.nzf = (m.nzf or 1) + .1 * (S.nz - (m.nzf or 1)); local vs = (S.vmin or 0) * math.sqrt(lim(m.nzf, .2, 4)); local vo = N.velocita_max(S.freccia, S.quota, S.carrello_pos, S.slat, S.flap)
		D("P_VR_Y", S.terra and -9 or lim((vs - kt) * KV, -9, 1.1)); D("P_VO_Y", S.terra and 9 or lim((vo - kt) * KV, -1.1, 9))
		D("P_AL_Y", S.terra and 9 or lim(((S.alfa_lim or 15) - S.alfa) * KA, -1.1, 9))      -- incidenza limite: l'allarme di stallo suona al 95%
		D("P_CAS", ("%.0f"):format(kt)); D("P_ALT", ("%.0f"):format(ft)); D("P_MACH", (("%.3f"):format(ma):gsub("^0", ""))); D("P_ALFA", ("%.1f"):format(al)); D("P_G", "G" .. ("%.1f"):format(abs(S.nz) < .05 and 0 or S.nz))
		D("P_VVI", ("%+.0f"):format(floor(S.vz * FT * 60 / 50 + 0.5) * 50)); D("P_RALT", S.ralt and ("%.0fR"):format(S.ralt * FT) or ""); local vf = S.vz * FT * 60 / 1000; local va = abs(vf); D("P_VV_Y", (vf < 0 and -1 or 1) * (va < 1 and va * .48 or va < 2 and .48 + (va - 1) * .29 or .77 + (min(va, 6.5) - 2) * .095)); D("P_PV_X", 2.61); D("P_PV_X2", 2.69); D("P_PV_X3", 2.85); D("P_PV_X4", 2.93)
		local g = (S.hdg - (S.decl or 0)) / RAD % 360; local b = floor(g / 10 + .5); D("P_HT_SP", (b - g / 10) * .46); for i = 1, 7 do D("P_HT" .. i, ("%03d"):format(((b + i - 5) % 36 + 1) * 10)) end; D("P_HDG", (not amb.fianco or amb.fianco.prua_ok()) and deg(S.hdg) or "---")      -- nastro prua in gradi MAGNETICI
		D("P_MINALT", (m.min_alt > 0 and S.ralt and S.ralt * FT < m.min_alt and not S.carrello) and 1 or 0); D("P_MIN_T", m.min_alt > 0 and ("MIN %d"):format(m.min_alt) or "MIN OFF")
		if amb.meteo and (not m.qnh or (S.ralt or 9999) < 1500) then local w = amb.meteo(); local h = w.elev / 3.28084; m.qnh = w.qnh * ((1 - .0065 * h / 288.15) * (1 + .0065 * h / (w.t + 273.15))) ^ 5.25588 end; D("P_QNH", (m.baro or m.qnh) and ("%.2f"):format(m.baro or m.qnh) or "")      -- regolazione dell'altimetro: la quota del PFD e' quella vera, quindi mostriamo il QNH del posto, ridotto con la temperatura misurata (come nel briefing), aggiornato vicino al suolo
		local a = afcs
		D("P_A1", a.eng and "AFCS" or ""); D("P_A2", a.eng and (a.css_b and "PITCH INT" or ({ FPA = "FLT PATH", GS = "G/S", ALT = "ALT HOLD", MACH = "MACH HOLD", IAS = "A/S HOLD", TF = "TER FLW" })[a.b]) or "")
		D("P_A3", a.eng and ((a.appr == "LOC" or a.appr == "GS") and (a.sel == 6 and "AILA CRS" or "LOC") or a.appr and (a.arm == 2 and "NAV" or "HDG") or a.fd and a.sorgente(true) or "ROLL") or ""); D("P_A4", a.at and "AUTO THROT" or ""); D("P_AMSG", a.msg)
		D("P_CMD_V", a.at == "MACH" and ("%.2fM"):format(a.at_rif) or a.at and ("%.0f"):format(a.at_rif * KT) or a.b == "MACH" and ("%.2fM"):format(a.rif) or a.b == "IAS" and ("%.0f"):format(a.rif * KT) or "")
		D("P_CMD_Q", a.b == "ALT" and ("%.0f"):format(a.rif * FT + dq) or a.b == "TF" and ("CLR %.0f"):format(a.franco * FT) or "")
		-- valori preparati con PFR COMMAND SET e non ancora usati; indici sui nastri: 1 inserito, 2 preparato (stesso colore)
		local pv = not a.at and not (a.b == "MACH" or a.b == "IAS") and a.vsel; local pq = a.b ~= "ALT" and a.b ~= "TF" and a.qsel
		D("P_SEL_V", pv and (pv.u == "MACH" and ("%.2fM"):format(pv.v) or ("%.0f"):format(pv.v * KT)) or ""); D("P_SEL_Q", pq and ("%.0f"):format(pq * FT + dq) or "")
		local um = a.at == "MACH" or not a.at and a.b == "MACH" or pv and pv.u == "MACH"; local vv = a.at and a.at_rif or (a.b == "MACH" or a.b == "IAS") and a.rif or pv and pv.v; if vv and um then vv = S.mach > .1 and vv / S.mach * S.cas or nil end
		local qq = a.b == "ALT" and a.rif or pq; D("P_BUG_V", vv and (pv and 2 or 1) or 0); D("P_BUG_VY", vv and lim((vv - S.cas) * KT * KV, -1.08, 1.08) or 0); D("P_BUG_Q", qq and (pq and 2 or 1) or 0); D("P_BUG_QY", qq and lim((qq - S.quota) * FT * KQ, -1.08, 1.08) or 0)
		-- V1, VR, V2 della pagina TAKEOFF DATA: tacca sulla velocita' esatta, scritta spostata in su se copre quella sotto
		local o, prima = amb.velocita and amb.velocita(), -9
		for i, k in ipairs { "v1", "vr", "v2" } do local y = o and (o[k] - kt) * KV; local ok = y and abs(y) <= 1.08; D("P_VM" .. i, ok and 1 or 0); D("P_VM" .. i .. "Y", ok and y or 0); local t = ok and max(y, prima + .135) or 0; if ok then prima = t end; D("P_VM" .. i .. "T", t) end
		-- Barre F/D e AFCS condividono la prua CCRP/CARPET quando MAN HDG e CCRP o CARPET sono attivi.
		local ril = m.rilascio and m.rilascio() or nil; local att = ril and (ril.modo == "CCRP" or ril.modo == "CARPET"); local bomba = att and ril.sol or nil
		local prua_cue = a.prua_cue and a.prua_cue(); local hdg_cue = prua_cue ~= nil
		local prua_bug = hdg_cue and prua_cue or a.prua
		local ok, rr = false, 0
		if a.sel == 1 then ok = not att or hdg_cue ~= nil; rr = N.prua(S, prua_bug or S.hdg) elseif a.sel == 2 and nav.valida then ok, rr = true, nav.bank elseif a.gd and a.gd.ok then ok, rr = true, a.gd.bank end
		local fdc = not amb.fianco or amb.fianco.fdc(); local gc = fdc and a.barra() or nil; D("P_FDP", gc and 1 or 0); D("P_FD_Y", gc and lim((gc - S.gamma) / RAD / 10, -1, 1) or 0)
		local rg = (a.sel == 3 or a.sel == 4 or a.sel == 5 or a.sel == 6 or a.sel == 7) and (a.gd or { ok = false }) or nil; local ils = rg and a.sel ~= 3 and a.sel ~= 5 and not a.vor
		D("P_LOC", ils and rg.ok and 1 or 0); D("P_LOC_X", ils and rg.ok and rg.cdi or 0); D("P_GSI", ils and rg.gs_ok and 1 or 0); D("P_GSI_Y", ils and rg.gs_ok and rg.gsi or 0)
		-- in basso solo il nome della stazione o l'avviso: distanza e tempo stanno in alto a destra della rosa (richiesta dell'utente)
		D("P_ILS", rg and (rg.ok and (a.sel == 3 and "" or ("%s %s"):format(a.sorgente(), rg.nome or "")) or a.sel == 3 and "NO SIGNAL" or ("%s %s"):format(a.sorgente(), a.sel == 6 and (rg.nome and "NO GUIDANCE" or "NOT ACTIVE") or "NO SIGNAL")) or "")
		D("P_CR", a.regola_crs() and 2 or 1); D("P_SRC", "NAV " .. a.sorgente() .. (a.appr and (a.appr == "ARM" and "  APPR ARM" or a.appr == "LOC" and "  G/S ARM" or "  APPR") or ""))
		D("P_FD", ok and fdc and not S.terra and 1 or 0); D("P_FD_X", lim((rr - S.roll) / RAD / 30, -1, 1))
		-- HSI
		local w = nav.fp[nav.att]
		D("P_H", N.verso(S.hdg - (S.decl or 0))); D("P_H_OK", w and 1 or 0)      -- rosa HSI MAGNETICA; gli aghi sotto sono differenze (prua - rilevamento), invarianti alla declinazione
		D("P_H_BRG", w and S.hdg - nav.brg or 0); D("P_H_DTK", w and S.hdg - nav.dtk or 0); D("P_H_CDI", w and lim(-nav.xtk / N.NM / 5, -1, 1) or 0)
		D("P_H_TRK", S.hdg - S.trk); D("P_H_BUG", prua_bug and S.hdg - prua_bug or 0); D("P_H_BUG_OK", prua_bug and 1 or 0)
		D("P_H1", w and ("%d %s"):format(nav.att, w.n) or "NO WPT"); D("P_H2A", w and nm(nav.dist) .. "NM" or ""); D("P_H3", w and N.hms(S.gs > 20 and nav.dist / S.gs or nil) or "")
		D("P_H4", ("GS %.0f"):format(S.gs * KT)); D("P_H5", S.vento and gr(("%s*/%.0f"):format(deg(S.vento[1]), S.vento[2] * KT)) or ""); D("P_H6A", w and "DTK" or ""); D("P_H6B", w and deg(nav.dtk) .. "*" or "")
		if rg then      -- distanza e tempo di cio' che e' scelto sul FLT DIR; la cisterna si muove, il suo tempo lo da' la guida dell'incontro
			local di = rg.ok and not rg.senza_dme and rg.dist; local te; if di then if a.sel == 3 then te = rg.ete elseif S.gs > 20 then te = di / S.gs end end; D("P_H2A", di and nm(di) .. "NM" or ""); D("P_H3", di and N.hms(te) or "")
			D("P_H_OK", rg.ok and 1 or 0); if rg.ok then D("P_H_BRG", S.hdg - ((a.sel == 3 or a.sel == 5 or a.vor) and X_brg(rg) or rg.dtk)); D("P_H_DTK", S.hdg - rg.dtk); D("P_H_CDI", rg.cdi); D("P_H6A", "CRS"); D("P_H6B", deg(rg.dtk) .. "*") end
		end
		D("P_H7", rg and (rg.ok and not rg.senza_dme and ("XTK %s%s"):format(rg.xtk >= 0 and "R" or "L", nm(abs(rg.xtk))) or "") or w and ("XTK %s%s"):format(nav.xtk >= 0 and "R" or "L", nm(abs(nav.xtk))) or ""); D("P_H8", prua_bug and "HDG " .. deg(prua_bug) or ""); D("P_HMSG", nav.msg)
		local bmsg = m.attacco and m.attacco() or ""; if att and not hdg_cue then bmsg = "" end; local bno = m.avviso and m.avviso() or ""; D("P_BNO", bno); D("P_BMSG", bno == "" and bmsg or "")
		-- TER FLW: ritorni del radar, lineari dal muso fino alla portata scelta con RNG
		if m.L.pb.PFD == 2 or m.L.pb.TSD == 2 or m.R.pb.PFD == 2 or m.R.pb.TSD == 2 then
			local tf, L, NC = S.tfr, m.rng * N.NM, M.N_TF
			for i = 1, 4 do D("P_TR" .. i, ("%.4g"):format(m.rng * i / 4)) end
			-- scala verticale a scatti: l'aereo sta fermo al 60% dell'altezza; devono entrare il suolo sotto e la cima piu' alta davanti
			local sotto = S.ralt or (tf.ult and S.quota - tf.ult) or S.agl or 1000; sotto = max(sotto, a.franco) * FT
			local cima = 0; if tf.on then for i = 1, NC do local c = tf.cella_a((i - .5) * L / NC); if c and c.h then cima = max(cima, (c.h - S.quota) * FT) end end end; sotto = max(sotto, cima * 1.6)
			local e = m.tf_e or 1; while e < #M.TF_ALT and sotto > .55 * M.TF_ALT[e] do e = e + 1 end; while e > 1 and sotto < .45 * M.TF_ALT[e - 1] do e = e - 1 end; m.tf_e = e
			local campo = M.TF_ALT[e] / FT; local base = S.quota - .6 * campo; local function y(h) return lim((h - base) / campo, -.2, 1.2) end
			for i = 1, NC do local c = tf.on and tf.cella_a((i - .5) * L / NC); local v = c and c.h and c.stato or 0; D("P_TV" .. i, v); D("P_TY" .. i, v > 0 and y(c.h) or 0) end
			local ok = tf.on and tf.dfp; D("P_TD_ON", ok and 1 or 0); if ok then for i = 0, M.N_DFP do D("P_TD" .. i, y(tf.quota_dfp(i * L / M.N_DFP))) end end
			local c = ok and tf.crit; c = c and c.h and c.d < L and c; D("P_TC_ON", c and 1 or 0); D("P_TC_X", c and c.d / L or 0); D("P_TC_Y", c and min(y(c.h), .97) or 0)
			local pq = campo / 2.3 / (L / 4.3); D("P_T_G", lim(math.atan(math.tan(S.gamma) / pq), -1.3, 1.3)); D("P_TS", ("%.0fFT"):format(M.TF_ALT[e]))      -- il vettore ha la pendenza della scala disegnata
			local lett; for i, f in ipairs(M.FRANCHI) do if abs(a.franco * FT - f) < 1 then lett = ("ABCDEFGHIJK"):sub(i, i) end end
			D("P_T1T", ("CLR %s%.0f"):format(lett and lett .. " " or "", a.franco * FT)); D("P_T3T", S.ralt and ("RALT %.0f"):format(S.ralt * FT) or "RALT ----")
			D("P_T2T", not a.tf_on and "TF OFF" or a.b == "TF" and (a.msg == "AUTO LTDN" and "AUTO LTDN" or "TF ENGAGED") or ok and "TF STBY" or "TF SCAN")
			D("P_T4T", "RIDE " .. ({ S = "SOFT", M = "MED", H = "HARD" })[a.corsa]); D("P_T5T", "PRTY " .. (S.tf_map and "MAP" or "TF")); D("P_T6T", S.pioggia and "RAIN REJ" or "")
			D("P_TFU", tf.on and tf.causa and 1 or 0); D("P_TFUT", tf.on and tf.causa and ({ TEST = "TEST", RALT = "RAD ALT", LOW = "LOW ALT", OBST = "OBSTACLE" })[tf.causa] or "")
		end
	end

	-- ------------------------------------------------------------ TSD
	-- aeroporti e radioassistenze da disegnare: i piu' vicini all'aereo; con FREEZE o ZOOM la carta puo' essere altrove, quindi quelli dentro la carta (elenco rifatto ogni secondo)
	local function in_vista(v, tipo, dentro, su, n)
		if not (v.gelo or v.zoom) then v.elenchi = nil; return amb.vicini(n, tipo) end
		v.elenchi = v.elenchi or {}; local q = v.elenchi[tipo]; if q and q.giri < 10 then q.giri = q.giri + 1; return q end
		q = { giri = 1 }; for _, a in ipairs(amb.vicini(9999, tipo)) do if #q < n and dentro(su(a)) then q[#q + 1] = a end end; v.elenchi[tipo] = q; return q
	end
	local function entita(v) return v.gancio and not v.gancio.libero end      -- un punto vuoto della carta non e' un'entita'
	-- scheda ENTITY: soltanto dati che la mod ha gia' (database del terreno, piano di volo, tracce)
	local function scheda(T, g, q)
		local d = N.dist(S, q); T[1] = { "SELECTED", g.t .. (q.tipo and " " .. q.tipo or ""), "", "", q.tipo == "APT" and q.nome ~= q.n and q.nome or "" }
		local la, lo = amb.geo(q.x, q.z); local t1, t2 = "", ""; if la then t1, t2 = N.geo(la, lo) end
		T[2] = { "POSITION", t1, "", t2 }; T[3] = { "BRG/DIST", ("%s*/%s"):format(deg(N.brg(S, q)), nm(d)), "", "ETE", N.hms(S.gs > 20 and d / S.gs or nil) }; T[4] = { q.tipo == "APT" and "ELEV" or "ALT", q.alt and ("%.0f FT"):format(q.alt * FT) or "----" }
		if g.id then T[5] = { "STATUS", q.amico and "FRIEND" or q.ostile and "HOSTILE" or "UNKNOWN" }
		elseif q.tipo == "APT" then
			local r, l = {}, amb.piste and amb.piste(q) or {}; for i = 1, #l - 1, 2 do r[#r + 1] = ("%s/%s %.0fFT"):format(l[i].n, l[i + 1].n, l[i].lun) end      -- le due direzioni di una pista sono di seguito
			for i = 1, 2 do local a, b = r[2 * i - 1], r[2 * i]; if a then T[4 + i] = { i == 1 and "RUNWAY" or "", "", "", "", a .. (b and "   " .. b or "") } end end
			local f = amb.radio and amb.radio(q):match "ILS [%d%./]+$"; if f then T[#T + 1] = { "RADIO", "", "", "", f } end
		elseif q.tipo then T[5] = { "RADIO", "", "", "", amb.radio and amb.radio(q) or "" }
		else for i, w in ipairs(nav.fp) do if w == q then T[5] = { "FPLN", ("%d/%d"):format(i, #nav.fp), "", i == nav.att and "ACTIVE" or "" }; T[6] = q.vmax and { "SPD", ("%.0fKT"):format(q.vmax) } or nil end end end
	end
	local tabella
	local function tsd(l)
		local v, p = m[l], l .. "_"; rinfresca(v)
		-- FREEZE: centro e rotta fermi (gelo). ZOOM: la scala subito sotto, cioe' il doppio esatto, coi fogli piu' fini di quella scala; il punto che era sotto il cursore (zoom) resta fermo sullo schermo
		local cen, zoom = v.gelo or S, v.zoom; local sc = v.sc - (zoom and 1 or 0); local SCALE, R = v.scale or M.SCALE, v.r or M.R
		local range = SCALE[sc] * N.NM; local k, rot = R / range, v.tews and S.hdg or v.su and cen.trk or 0
		local ox, oy = 0, v.dec and -1.35 or 0; if zoom then ox, oy = -zoom.x, 2 * oy - zoom.y end
		local cr, sr = cos(rot), sin(rot)
		local function su(q) local dx, dz = q.x - cen.x, q.z - cen.z; return (-dx * sr + dz * cr) * k + ox, (dx * cr + dz * sr) * k + oy end      -- mondo -> pollici dal centro mappa
		local function giu(x, y) x, y = x - ox, y - oy; return { x = cen.x + (y * cr - x * sr) / k, z = cen.z + (y * sr + x * cr) / k } end
		local ax, ay = su(S)      -- l'aereo sulla carta
		if not v.retro then      -- il cursore e' legato all'icona dell'aereo: la segue anche con DCTR, FREEZE e cambi di scala. Con ZOOM resta sul punto ingrandito
			if v.zoom ~= v.zprec or not v.rx then v.zprec, v.rx, v.ry = v.zoom, v.cx - ax, v.cy - ay elseif ax ~= v.iax or ay ~= v.iay then v.cx, v.cy = lim(ax + v.rx, -M.LATO / 2 + .05, M.LATO / 2 - .05), lim(ay + v.ry, -2.28, 2.28) end; v.iax, v.iay = ax, ay end
		m[l].giu, m[l].su_ = giu, su
		local H = M.LATO / 2
		local function dentro(x, y) return abs(x) < H and abs(y) < H end
		local function segno(n, q, t, extra) local x, y = 0, 0; if q then x, y = su(q) end; local ok = q and dentro(x, y); D(p .. n .. "_ON", ok and (extra or 1) or 0); if ok then D(p .. n .. "_X", x); D(p .. n .. "_Y", y); if t then D(p .. n .. "_T", t) end end end
		local function tratto(n, a, b, on)
			local ok = on and a and b; local x1, y1, x2, y2
			if ok then x1, y1 = su(a); x2, y2 = su(b); local L = 60; ok = abs(x1) < L and abs(y1) < L and abs(x2) < L and abs(y2) < L and not (min(x1, x2) > H or max(x1, x2) < -H or min(y1, y2) > H or max(y1, y2) < -H) end
			D(p .. n .. "_ON", ok and 1 or 0); if ok then D(p .. n .. "_X1", x1); D(p .. n .. "_Y1", y1); D(p .. n .. "_X2", x2); D(p .. n .. "_Y2", y2) end
		end
		D(p .. "OX", ox); D(p .. "OY", oy); D(p .. "AX", lim(ax, -20, 20)); D(p .. "AY", lim(ay, -20, 20)); D(p .. "ROSA", rot); D(p .. "IO", S.hdg - rot); D(p .. "RNG", ("%d"):format(SCALE[sc])); D(p .. "RNG2", ("%g"):format(SCALE[sc] / 2)); D(p .. "SU", v.su and "TRK " .. deg(S.trk) .. "*" or "NORTH UP"); D(p .. "PD", ("HDG %s*  %.0fKT"):format(deg(S.hdg), S.cas * KT)); D(p .. "NMT", SCALE[sc] .. "NM"); D(p .. "DEC", v.dec and 1 or 0); D(p .. "SUN", v.su and 1 or 0)
		D(p .. "MAPPA", v.mappa); D(p .. "SCALA", sc); D(p .. "MAPN", MAPPE[v.mappa] or "OFF"); D(p .. "MPX", cen.z / 1000); D(p .. "MPY", cen.x / 1000)
		-- griglia: rilievo dal vivo dove mancano le mappe, celle rosse di TER AVD sempre; due righe per passo
		local griglia = v.mappa > 0 and (not amb.mappe or S.ter_avd); if v.griglia ~= griglia and not griglia then for i = 1, M.GRIGLIA ^ 2 do D(p .. "M" .. i, 0) end end; v.griglia = griglia
		if griglia then
			local g = M.GRIGLIA; local c = M.LATO / g; v.h = v.h or {}; local forte = (1.2 + c / k / 1400) / (c / k)      -- pendenza esaltata alle scale larghe
			for _ = 1, 2 do
				v.riga = v.riga % g + 1
				for i = 1, g do
					local q = giu(-H + (i - .5) * c, -H + (v.riga - .5) * c); local h, mare = amb.quota(q.x, q.z); if h then local s, d = h, c / k * .27; for a = -1, 1, 2 do s = s + (amb.quota(q.x + a * d, q.z + d) or h) + (amb.quota(q.x + a * d, q.z - d) or h) end; h = s / 5 end      -- media di cinque punti: senza, le montagne escono a scacchi
					local id = (v.riga - 1) * g + i; v.h[id] = h or 0; local ox, su_ = i > 1 and v.h[id - 1] or h or 0, v.riga > 1 and v.h[id - g] or h or 0
					local luce = lim(.52 + forte * ((h or 0) - ox - (h or 0) + su_), .10, 1.15)      -- luce da nord-ovest dello schermo
					D(p .. "M" .. (v.riga - 1) * g + i, S.ter_avd and h and h > S.quota - S.clr_pln and 2 or (not h or mare or amb.mappe) and 0 or lim((0.34 + 0.60 * math.sqrt(max(h, 0) / 3000)) * luce, 0.05, 1))      -- 2 = sopra il piano CLR PLN: cella rossa (resa nostra)
				end
			end
		end
		local ov = v.ov; D(p .. "OVM", v.menu and 1 or 0); for i, o in ipairs(M.OVERLAY) do D(p .. "OV" .. i, ov[o[2]] and 1 or 0) end; D(p .. "ROSA_ON", ov.COMPASS and 1 or 0)
		-- LAR from the weapon's DCS LaunchDistData / MinLaunchDistData, re-evaluated at current height and speed every frame.
		local lz = m.programmati and m.programmati() or {}; for i = 1, 88 do local e = lz[i]; local x, y; if e then x, y = su(e.p) end; local h = e and math.max(0, (S.quota or 0) - (e.p.alt or 0)) or 0
			local rmin_m, rmax_m; if e and amb.inviluppo then rmin_m, rmax_m = amb.inviluppo(e.tipo, h, S.gs or 0) end
			local ok = e and rmin_m and rmax_m and x and y and abs(x) < 60 and abs(y) < 60
			-- Convert physical metres once, with this display's current map scale.
			local rmax, rmin = ok and rmax_m * k or 0, ok and rmin_m * k or 0
			local az = e and x and math.atan2(ax - x, ay - y) or 0
			D(p .. "LZ" .. i .. "_ON", ok and 1 or 0); D(p .. "LZ" .. i .. "_X", ok and x or 0); D(p .. "LZ" .. i .. "_Y", ok and y or 0); D(p .. "LZ" .. i .. "_RMAX", rmax); D(p .. "LZ" .. i .. "_RMIN", rmin); D(p .. "LZ" .. i .. "_AZ", az)
		end
		-- CARPET: la striscia di sgancio = solo la LUNGHEZZA della drop zone (retta dal punto di mira lungo l'azimut, senza tacche), disegnata coi DUE CAPI proiettati da su() come le rotte: niente rotazione, resta sul terreno con lo stesso verso della mappa. Solo in modo CARPET con overlay TGT.
		local cp = ov.TGT and m.carpet and m.carpet() or nil; local cok = false
		if cp and cp.p then
			local az = cp.az * RAD; local dx, dz = cos(az), sin(az)      -- versore azimut nel mondo (x = nord, z = est; bussola da nord verso est)
			local len = cp.lung or 0
			local x1, y1 = su(cp.p); local x2, y2 = su({ x = cp.p.x + dx * len, z = cp.p.z + dz * len })
			cok = abs(x1) < 60 and abs(y1) < 60 and abs(x2) < 60 and abs(y2) < 60
			if cok then D(p .. "CP_X1", x1); D(p .. "CP_Y1", y1); D(p .. "CP_X2", x2); D(p .. "CP_Y2", y2) end
		end
		D(p .. "CP_ON", cok and 1 or 0)
		-- rotta: finestra di punti attorno a quello attivo
		local i0 = max(1, min(nav.att - 3, #nav.fp - M.N_WP + 1))
		for i = 1, M.N_WP do
			local n = i0 + i - 1; local w = nav.fp[n]
			segno("W" .. i, ov.ROUTE and w, w and ("%d %s"):format(n, w.n), n == nav.att and 2 or 1)
			tratto("RT" .. i, nav.fp[n - 1], w, ov.ROUTE and i > 1 and n ~= nav.att)
		end
		local w = nav.fp[nav.att]; tratto("RTA", nav.da, w, ov.ROUTE and w and not (nav.attesa and nav.attesa.fase))
		for i = 1, M.N_MK do local q = nav.marche[#nav.marche + 1 - i]; segno("K" .. i, ov.MARKS and q, q and q.n) end
		local ap = {}; for _, q in ipairs(ov.AIRPORTS and in_vista(v, "APT", dentro, su, 30) or {}) do local vicino = false; for _, w_ in ipairs(ap) do vicino = vicino or N.dist(q, w_) * k < 0.3 end; if not vicino and #ap < M.N_AP then ap[#ap + 1] = q end end      -- un solo nome dove se ne sovrapporrebbero due
		for i = 1, M.N_AP do segno("AP" .. i, ap[i], ap[i] and ap[i].n) end
		-- radioassistenze (esagono), bersagli = elenco TGT (triangolo)
		local nv = ov.NAVAIDS and in_vista(v, "NAV", dentro, su, M.N_NV) or {}; v.visti = { ap = ap, nv = nv }; for i = 1, M.N_NV do segno("NV" .. i, nv[i], nv[i] and nv[i].n) end
		local tg = {}; if ov.TGT then for i, q in ipairs(elenco "TGT") do tg[i] = q.p end end; for i = 1, M.N_TG do segno("TG" .. i, tg[i], tg[i] and tg[i].n) end
		-- RWR: solo la direzione, il simbolo sta sempre alla stessa distanza dal centro perche' quella vera non e' nota
		local rw = ov.RWR and amb.emettitori and amb.emettitori() or {}; for i = 1, M.N_RW do local q, n = rw[i], p .. "RW" .. i; D(n .. "_ON", q and (q.stato > 1 and 2 or 1) or 0); if q then local a = S.hdg - rot + q.az; D(n .. "_X", R * .8 * sin(a) + ax); D(n .. "_Y", R * .8 * cos(a) + ay) end end
		local tr = amb.tracce(); for i = 1, M.N_TR do local q = tr[i]; segno("TR" .. i, ov["D/L"] and q, q and ("%d"):format(q.id), q and (q.amico and 1 or q.ostile and 2 or 3)) end
		local h = nav.attesa; local c = h and N.circuito(h, S.gs) or {}; for i = 1, 10 do tratto("HO" .. i, c[i], c[i + 1], ov.HOLD and h) end
		-- punto guardato dal pod (m.pod, oso.lua) e linea dall'aereo
		local function pod_carta() local q, s = nil, "NO POD"; if m.pod then q, s = m.pod() end; tratto("TPL", S, q, ov["TGT POD"] and q); segno("TPP", ov["TGT POD"] and q); return q, s end; v.pod_carta = pod_carta      -- m.veloce la richiama fra un disegno e l'altro
		local pd, stato = pod_carta()
		-- traccia prevista a 2,5 5 e 10 NM
		local a = S; for i, d in ipairs { 1.25, 2.5, 3.75, 5, 7.5, 10 } do local b = N.prevista(S, d * N.NM); tratto("PR" .. i, a, b, ov.TREND and S.gs > 40); a = b end
		for i, d in ipairs { 2.5, 5, 10 } do segno("PM" .. i, ov.TREND and S.gs > 40 and N.prevista(S, d * N.NM) or nil) end
		if v.tews then D(p .. "GA_ON", 0); return end      -- sotto il TEWS solo carta e overlay
		-- dati agli angoli, come nella fig. 9 di Malycke
		local function r(n, t) D(p .. n, gr(t)) end
		r("A1", w and ("%03d %s"):format(nav.att, w.n) or "NO WPT"); r("A2", w and ("R%s*/ %s"):format(deg(nav.brg), nm(nav.dist)) or ""); r("A3", w and N.hms(S.gs > 20 and nav.dist / S.gs or nil) or ""); r("A4", ("%.2fM"):format(S.mach)); r("A5", ("%.0fG"):format(S.gs * KT)); r("A6", deg(S.trk) .. "*")
		local la, lo = amb.geo(S.x, S.z); local t1, t2 = "", ""; if la then t1, t2 = N.geo(la, lo) end
		r("B1", ("+%05.0f"):format(max(0, S.quota * FT))); r("B2", "INS/GPS"); r("B3", S.vento and ("%s*/ %.0f"):format(deg(S.vento[1]), S.vento[2] * KT) or ""); r("B4", t1); r("B5", t2)
		-- cursore: posizione e distanza
		local cu = giu(v.cx, v.cy); D(p .. "CX", v.cx); D(p .. "CY", v.cy); la, lo = amb.geo(cu.x, cu.z); t1, t2 = "", ""; if la then t1, t2 = N.geo(la, lo) end
		local hq = amb.quota(cu.x, cu.z); r("C1", hq and ("%+06.0f"):format(hq * FT) or ""); r("C2", ("%s*/ %s"):format(deg(N.brg(S, cu)), nm(N.dist(S, cu)))); r("C3", t1); r("C4", t2)
		local g = v.gancio; segno("GA", g and (g.vivo and g.vivo() or g.p)); D(p .. "MSG", nav.msg ~= "" and nav.msg or afcs.msg)
		local gp = g and (g.vivo and g.vivo() or g.p); D(p .. "E_ON", gp and 1 or 0); r("E1", gp and g.t or ""); r("E2", gp and ("%s*/ %s"):format(deg(N.brg(S, gp)), nm(N.dist(S, gp))) or ""); t1, t2 = "", ""; if gp then la, lo = amb.geo(gp.x, gp.z); if la then t1, t2 = N.geo(la, lo) end end; r("E3", t1); r("E4", t2)
		local si = amb.sistemi(); local tot = N.totale(nav, S); r("F1", ("FUEL %s  GW %s"):format(si[6][2], si[6][4])); r("F2", ("SWEEP %s  FLAP %s"):format(si[7][2], si[7][4]))
		r("N1", ("FPLN %d/%d"):format(nav.att, #nav.fp)); r("N2", "TO GO " .. nm(tot) .. "NM"); r("N3", "ETE " .. N.hms(S.gs > 20 and tot / S.gs or nil)); r("N4", h and (h.fase and "HOLD " .. h.fase or "HOLD ARMED") or "")
		if v.retro then
			if g and g.id and not traccia_viva(g.id) then v.gancio = nil end; if v.tab == 5 and not entita(v) then v.tab = v.prec or 1 end
			tabella(v, v, p, v.tab); D(p .. "TAB", NOMI[v.tab] or "ENTITY"); D(p .. "TABN", v.tab == 5 and 6 or in_giro(v.tab)); D(p .. "GELO", v.gelo and 1 or 0); D(p .. "ZOOM", v.zoom and 1 or 0); D(p .. "ZOK", v.sc > 1 and 1 or 0)
			t1, t2 = "", ""; if pd then la, lo = amb.geo(pd.x, pd.z); if la then t1, t2 = N.geo(la, lo) end end; r("Z1", stato); r("Z2", pd and ("%s*/ %sNM"):format(deg(N.brg(S, pd)), nm(N.dist(S, pd))) or ""); r("Z3", t1); r("Z4", t2); return end
		-- pagine inferiori dei due schermi del pilota: prima il contenuto, poi il numero di pagina
		if g and g.id and not traccia_viva(g.id) then v.gancio = nil end      -- traccia sparita: ENTITY si spegne e si torna a SA
		local ent = entita(v)
		for _, q in ipairs { { "PFD", l .. "P_" }, { "TSD", p } } do local st, w = v.st[q[1]], q[2]; if v.pb[q[1]] == 4 and not ent then v.pb[q[1]] = 3 end; local b = v.pb[q[1]]
			if b >= 3 then tabella(v, st, w, b == 4 and 5 or st.tab); D(w .. "TAB", b == 4 and "ENTITY" or NOMI[st.tab]); D(w .. "TABN", b == 4 and 0 or in_giro(st.tab)); D(w .. "FR", (b == 4 and (v.gancio.id or v.gancio.k) or b == 3 and st.tab ~= 3) and 1 or 0) end
			D(l .. "_" .. q[1] .. "_ENT", ent and 1 or 0); D(l .. "_" .. q[1] .. "_PB", b); D(l .. "_" .. q[1] .. "_ENG", v.eng[q[1]]) end
		D(p .. "GELO", v.gelo and 1 or 0); D(p .. "ZOOM", v.zoom and 1 or 0); D(p .. "ZOK", v.sc > 1 and 1 or 0)
	end
	function tabella(v, st, p, quale)               -- quale: 1 WPT, 2 LINK, 3 SYS, 5 ENTITY, 6 MKPT, 7 TGT; st = scorrimento
		local tr, g = amb.tracce(), v.gancio; local la, lo, t1, t2
		-- tabella
		local T, sel, box = {}, 0, 0
		if quale == 1 then
			T[1] = { "WPT", "CRS", "DIST", "ETE", "ALT" }; local i1 = max(1, nav.att - 1) + st.pag; local d = 0
			do local vis = M.RIGHE - 1; local i = g and g.k and indice(elenco "WPT", g)      -- riquadro sulla scelta, la lista scorre solo quando uscirebbe; senza scelta segue il punto attivo
				st.pag = lim(i and lim(st.pag, i - vis, i - 1) or nav.att - 2, 0, max(0, #nav.fp - vis)); i1 = st.pag + 1; if i then box = i - st.pag end end
			for n = max(nav.att, 1), i1 - 1 do d = d + N.dist(n == nav.att and S or nav.fp[n - 1], nav.fp[n]) end      -- strada fino alla prima riga mostrata
			for i = 1, M.RIGHE - 1 do
				local n = i1 + i - 1; local q = nav.fp[n]
				if q then local da = n == nav.att and S or nav.fp[n - 1] or S; local x = N.dist(da, q); if n >= nav.att then d = d + x end
					if n == nav.att then sel = i end
					T[i + 1] = { n .. " " .. q.n, deg(N.brg(da, q)), nm(x), n >= nav.att and N.hms(S.gs > 20 and d / S.gs or nil) or "", q.alt and ("%.0f"):format(q.alt * FT) or "" } end
			end
			if #nav.fp == 0 then T[2] = { "NO WAYPOINTS" } end
		elseif quale == 6 or quale == 7 then             -- markpoint e bersagli: rilevamento e distanza dall'aereo; fondo viola su quello verso cui si vola
			local e, vis, w = elenco(TIPO[quale]), M.RIGHE - 1, nav.fp[nav.att]; T[1] = { NOMI[quale], "BRG", "DIST", "ETE", "ALT" }
			local i = g and g.k and indice(e, g); st.pag = lim(i and lim(st.pag, i - vis, i - 1) or 0, 0, max(0, #e - vis)); if i then box = i - st.pag end
			for r = 1, vis do local q = e[r + st.pag]; if q then local x = N.dist(S, q.p); if w and N.dist(w, q.p) < 1 then sel = r end
				T[r + 1] = { q.t, deg(N.brg(S, q.p)), nm(x), N.hms(S.gs > 20 and x / S.gs or nil), q.p.alt and ("%.0f"):format(q.p.alt * FT) or "" } end end
			if #e == 0 then T[2] = { quale == 6 and "NO MARKS" or "NO TARGETS" } end
		elseif quale == 2 then
			T[1] = { "TRACK", "ID", "BRG", "DIST", "ALT", "STATUS" }      -- la sesta colonna sta tra TRACK e ID
			local k = scelta(v); if k then v.ult = k; st.pag = lim(st.pag, k - (M.RIGHE - 1), k - 1) end      -- la lista scorre solo quando la scelta uscirebbe dalle righe visibili
			st.pag = lim(st.pag, 0, max(0, #tr - (M.RIGHE - 1))); if k then box = k - st.pag end
			for i = 1, M.RIGHE - 1 do local q = tr[i + st.pag]; if q then T[i + 1] = { ("%d"):format(q.id), q.tipo or "", deg(N.brg(S, q)), nm(N.dist(S, q)), q.alt and ("%.0f"):format(q.alt * FT) or "", q.amico and "FRIEND" or q.ostile and "HOSTILE" or "UNKNOWN" } end end
			if #tr == 0 then T[2] = { "NO TRACKS", "", "", "", "" } end
		elseif quale == 3 then T = amb.sistemi()
		else scheda(T, g, g.vivo and g.vivo() or g.p) end
		D(p .. "SEL", sel); D(p .. "BOX", box)
		for i = 1, M.RIGHE do for j = 1, 6 do D(p .. "G" .. i .. "_" .. j, (T[i] and T[i][j] or "")) end end
		if not v.retro then return end      -- la stessa tabella, stretta, nella colonna della carta posteriore: nome a sinistra, tre colonne a destra (Q1_1..Q7_4)
		for i = 1, M.RIGHE do local a = T[i] or {}; local q
			if quale == 2 then q = { (a[1] or "") .. (i > 1 and a[2] and a[2] ~= "" and " " .. a[2]:sub(1, 11 - #a[1]) or ""), a[3], a[4], i == 1 and "STAT" or ({ FRIEND = "FRND", HOSTILE = "HOST", UNKNOWN = "UNK" })[a[6]] }
			elseif quale == 3 then q = i > 5 and { (a[1] or "") .. " " .. (a[2] or ""), "", "", (a[3] or "") .. " " .. (a[4] or "") } or { a[1] and (i == 1 and a[1] or "ENG " .. a[1]), a[2], a[4], a[5] }
			elseif quale == 5 then local d = a[2] and a[2] ~= "" and a[2] or a[6] or a[5] or ""; q = { a[1], "", "", i == 2 and "" or d:sub(1, 22) }; if i == 2 then q[4] = (a[2] or "") .. " " .. (a[4] or "") end
			else q = { a[1], a[2], a[3], a[4] } end
			for j = 1, 4 do D(p .. "Q" .. i .. "_" .. j, q[j] or "") end end
	end

	D("ZERO", 0); D("UNO", 1); local passo = 0; for _, l in ipairs { "L", "R", "D", "O", "TW" } do for i = 1, M.N_TG do D(l .. "_TG" .. i .. "_X", 0); D(l .. "_TG" .. i .. "_Y", 0) end end
	for _, n in ipairs { "TPL_X1", "TPL_Y1", "TPL_X2", "TPL_Y2", "TPP_X", "TPP_Y", "CP_X1", "CP_Y1", "CP_X2", "CP_Y2" } do D("TW_" .. n, 0) end
	function m.aggiorna() pfd(); passo = passo + 1; tsd(passo % 2 == 0 and "L" or "R"); if passo % 4 == 1 then tsd "D" elseif passo % 4 == 3 then tsd "O" elseif passo % 4 == 0 and (m.TW.attivo or m.TW.vista ~= false) then tsd "TW"; m.TW.vista = m.TW.attivo or false end end      -- TW solo se serve; un giro in piu' quando si spegne, per cancellare
	-- passo veloce: la carta si ridisegna 10 volte al secondo davanti e 5 dietro, ma linea e simbolo del pod seguono la mira fino a 60 (richiesta dell'utente, 30/12/2026)
	function m.veloce(oso_carta) for _, l in ipairs { "L", "R", "D", "O", "TW" } do local v = m[l]; if v.pod_carta and (l ~= "TW" or v.attivo) and v.ov["TGT POD"] and (l ~= "O" or oso_carta) and not (v.eng and v.eng.TSD > 0) then v.pod_carta() end end end
	local function sotto(l)                         -- simbolo piu' vicino al cursore, entro 0,35 pollici; se non c'e', il punto della carta
		local v = m[l]; local best, d0 = nil, 0.35; if not v.su_ then return end; local vis = not v.retro and v.visti
		local function prova(q, t, vivo, id, k) local x, y = v.su_(q); local d = math.sqrt((x - v.cx) ^ 2 + (y - v.cy) ^ 2); if d < d0 then best, d0 = { p = q, t = t, vivo = vivo, id = id, k = k }, d end end
		local ov = v.ov      -- si aggancia solo quello che si vede
		for i, q in ipairs(nav.fp) do local b = ov.TGT and e_tgt(q); if ov.ROUTE or b then prova(q, i .. " " .. q.n, nil, nil, b and "TGT" or "WPT") end end; if ov.MARKS then for _, q in ipairs(nav.marche) do prova(q, q.n, nil, nil, "MARK") end end; if ov.TGT then for _, q in ipairs(elenco "TGT") do prova(q.p, q.t, nil, nil, "TGT") end end; if ov.AIRPORTS then for _, q in ipairs(vis and vis.ap or amb.vicini(M.N_AP, "APT")) do prova(q, q.n) end end; if ov.NAVAIDS then for _, q in ipairs(vis and vis.nv or amb.vicini(M.N_NV, "NAV")) do prova(q, q.n) end end
		if ov["D/L"] then for _, q in ipairs(amb.tracce()) do local a = aggancio_traccia(q); prova(q, a.t, a.vivo, a.id) end end
		if best and best.k then best.i = indice(elenco(best.k), best) end
		if not best then local c = v.giu(v.cx, v.cy); best = { p = { x = c.x, z = c.z, alt = amb.quota(c.x, c.z) }, t = "CURSOR", libero = true } end
		return best
	end
	function m.aggancia(l)                         -- tasto SELEZIONA del cursore: waypoint, markpoint e bersagli aprono la loro tabella di SA con la riga scelta, le altre entita' la pagina ENTITY; un punto vuoto resta solo segnato
		local v = m[l]; if v.eng and v.eng.TSD > 0 then return end; local g = sotto(l); if not g then return end; v.gancio = g; if v.retro then if not g.libero then v.tab = 5 end elseif g.k then v.pb.TSD = 3; v.st.TSD.tab = DI[g.k] elseif not g.libero then v.pb.TSD = 4 end
	end
	function m.ins(l)                              -- INS: su un'entita' ne apre la scheda; su un punto vuoto ne scrive le coordinate nel blocco note della CDU, nella forma che la CDU accetta (N4139.67W11324.71)
		local v = m[l]; if v.eng and v.eng.TSD > 0 then return end; local g = sotto(l); if not g then return end
		if not g.libero then v.gancio = g; v.pb.TSD = 4; return end
		local la, lo = amb.geo(g.p.x, g.p.z); if la and amb.blocco then local a, b = N.geo(la, lo); amb.blocco((a .. b):gsub("%*", ""), nil) end
	end
	function m.gela(l) local v = m[l]; v.elenchi = nil; v.gelo = not v.gelo and { x = S.x, z = S.z, trk = S.trk } or nil end
	local function scala(v, s) v.sc, v.elenchi = s, nil; if s == 1 then v.zoom = nil end end
	function m.portata(l) scala(m[l], m[l].sc % #M.SCALE + 1) end      -- RANGE: la successiva, dopo l'ultima la prima
	function m.ingrandisci(l) local v = m[l]; v.elenchi = nil; if v.zoom then v.zoom = nil elseif v.sc > 1 then v.zoom = { x = v.cx, y = v.cy } end end
	function m.muovi(l, dx, dy) local v, H = m[l], M.LATO / 2 - .05; local G = v.retro and H or 2.28; v.cx, v.cy = lim(v.cx + dx, -H, H), lim(v.cy + dy, -G, G); if v.iax then v.rx, v.ry = v.cx - v.iax, v.cy - v.iay end; D(l .. "_CX", v.cx); D(l .. "_CY", v.cy) end      -- davanti la carta e' alta 4,67 pollici; scritto subito: il resto della pagina si aggiorna a passi alterni
	local function flyto(l)                         -- FLYTO: diretto al simbolo scelto o al cursore
		local v = m[l]; rinfresca(v)
		if not v.gancio and not v.retro then v.gancio = sotto(l) end      -- le carte posteriori non hanno un cursore: serve una riga scelta con le frecce
		local g = v.gancio; if not g then return end; local q = g.vivo and g.vivo() or g.p; local k
		for n, w in ipairs(nav.fp) do if w == g.p then k = n end end
		if not k and g.k then for n, w in ipairs(nav.fp) do if N.dist(w, g.p) < 1 and (not k or k < nav.att and n >= nav.att) then k = n end end end      -- markpoint o bersaglio gia' nel piano: non si inserisce due volte
		if not k then k = max(nav.att, 1); m.n_cur = (m.n_cur or 0) + (g.libero and 1 or 0); if not N.inserisci(nav, k, { n = g.libero and "CUR" .. m.n_cur or (g.t:gsub("TRACK ", "TK"):gsub("^%d+ ", "")), x = q.x, z = q.z, alt = nil }) then return end; if not g.k then g.p = nav.fp[k]; g.t = k .. " " .. g.p.n; g.vivo, g.libero, g.id = nil, nil, nil; g.k, g.i = "WPT", k end end      -- un markpoint o un bersaglio resta scelto nella sua lista
		N.vai(nav, k, S)
	end
	local function retro(l, i)                      -- carte di DSO e OSO: gli stessi comandi del TSD, coi numeri di R.TASTI (retro.lua)
		local v = m[l]
		if i == 3 then v.menu = not v.menu; return end      -- OVLY apre e chiude il menu
		if v.menu then for _, o in ipairs(M.OVERLAY) do if o[1] == i then v.ov[o[2]] = not v.ov[o[2]]; return end end end
		if i == 1 then m.gela(l) elseif i == 2 then v.mappa = (v.mappa + 1) % (#M.MAPPE + 1) elseif i == 4 then v.dec = not v.dec elseif i == 5 then v.su = not v.su
		elseif i == 6 then                             -- ZOOM: attorno alla riga scelta se si vede, altrimenti attorno all'aereo
			local g = v.gancio; local x, y = v.su_(S); if g then local a, b = v.su_(g.vivo and g.vivo() or g.p); if abs(a) < 2.1 and abs(b) < 2.1 then x, y = a, b end end; v.cx, v.cy = x, y; m.ingrandisci(l)
		elseif i == 21 then scala(v, min(#M.SCALE, v.sc + 1)) elseif i == 23 then scala(v, max(1, v.sc - 1))
		elseif PAGINE[i] then v.tab, v.pag, v.prec = PAGINE[i], 0, PAGINE[i]
		elseif i == 36 or i == 15 or i == 16 then local d, g = i == 15 and -1 or 1, v.gancio      -- frecce: terzo e quarto tasto a sinistra; niente FLYTO dietro (scelta dell'utente)
			if i == 36 and v.tab ~= 5 then             -- ENTITY: la scheda della riga scelta; senza scelta prende la prima della tabella aperta
				if not entita(v) then if TIPO[v.tab] then m.scorri(l, TIPO[v.tab], 0) else m.scegli(l, 1) end end
				if entita(v) then v.prec, v.tab = v.tab, 5 end
			elseif v.tab == 5 then if g and g.id then m.scegli(l, d, true) elseif g and g.k then m.scorri(l, g.k, d, true) end      -- premuto ancora, o frecce: la scheda dopo
			elseif v.tab == 2 then m.scegli(l, d) elseif TIPO[v.tab] then m.scorri(l, TIPO[v.tab], d) end end
	end
	-- pagina inferiore, uguale su PFD e TSD: 7 HSI, 8 TER FLW, 9 SA, 10 ENTITY; i tasti laterali valgono solo per la pagina aperta
	local function basso(l, quale, i)
		local v = m[l]; local pb, st = v.pb, v.st[quale]; local b = pb[quale]
		if i >= 7 and i <= 9 then pb[quale] = i - 6 elseif i == 10 then if entita(v) then pb[quale] = 4 end
		elseif b == 1 then local d = ({ [17] = 1, [18] = -1, [19] = 10, [20] = -10 })[i]; if d then afcs.regola(d) end
		elseif b == 2 then
			if i == 25 then m.min_alt = min(5000, m.min_alt + 100) elseif i == 26 then m.min_alt = max(0, m.min_alt - 100)
			elseif i == 27 then afcs.franco = min(2000, afcs.franco * FT + 100) / FT elseif i == 28 then afcs.franco = max(200, afcs.franco * FT - 100) / FT end
		elseif i == 18 then local g = v.gancio; if b == 4 then pb[quale] = 3; if g and g.k then st.tab = DI[g.k] end else st.tab, st.pag = GIRO[in_giro(st.tab) % #GIRO + 1], 0 end      -- TAB: da ENTITY torna alla tabella del punto scelto, o all'ultima
		elseif i == 19 or i == 20 then local d = i == 19 and -1 or 1
			if b == 4 then local g = v.gancio; if g and g.id then m.scegli(l, d, true) elseif g and g.k then m.scorri(l, g.k, d, true) end elseif st.tab == 2 then m.scegli(l, d) elseif TIPO[st.tab] then m.scorri(l, TIPO[st.tab], d) end end
	end
	-- tasti di cornice: 1-6 sopra, 7-12 sotto, 13-20 sinistra, 21-28 destra
	function m.osb(l, quale, i)
		local v = m[l]; if v.retro then return retro(l, i) end
		if i == 11 then v.eng[quale] = 1; return elseif i == 12 then v.eng[quale] = 2; return end      -- barra in basso, a schermo intero: 11 ENG, 12 SYS
		if i == 26 and v.eng[quale] == 2 then v.eng[quale] = 3; return end      -- FUEL: solo dalla pagina SYS (scelta dell'utente); SYS (12) torna indietro
		if v.eng[quale] == 3 and (i < 7 or i > 12) then if m.carburante then m.carburante(i) end; return end
		if v.eng[quale] > 0 then if i < 7 or i > 10 or i == 10 and not entita(v) then return end; v.eng[quale] = 0; return basso(l, quale, i) end      -- le altre pagine della barra chiudono ENG e SYS
		if quale == "PFD" then return basso(l, quale, i) end
		if i == 3 then v.menu = not v.menu; return end      -- OVLY apre e chiude il menu, che ha la precedenza sui tasti laterali
		if v.menu then for _, o in ipairs(M.OVERLAY) do if o[1] == i then v.ov[o[2]] = not v.ov[o[2]]; return end end end
		if i == 1 then m.gela(l) elseif i == 2 then v.mappa = (v.mappa + 1) % (#M.MAPPE + 1) elseif i == 4 then v.dec = not v.dec elseif i == 5 then v.su = not v.su elseif i == 6 then m.ingrandisci(l)
		elseif i == 21 then scala(v, min(#M.SCALE, v.sc + 1)) elseif i == 23 then scala(v, max(1, v.sc - 1)) elseif i == 15 then flyto(l) elseif i == 16 then m.ins(l)
		else basso(l, quale, i) end
	end
	return m
end
return M
