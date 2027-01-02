-- Sgancio MAN, CCRP e CARPET dal pannello ARMAMENTO dell'OSO. Il comando finale e' avio/armi.lua (avSimpleWeaponSystem, launch_station); la soluzione CCRP delle bombe libere usa un tempo di caduta stimato.
-- JDAM/JSOW in CCRP: la soluzione e' la LAR dell'arma successiva (inviluppo.lua: distanza minima e massima dal suo bersaglio programmato, angolo fuori asse). Con BOMB AUTO il rilascio parte da solo quando si resta dentro la LAR per 0,08 s; finita un'arma, nella stessa stiva si passa alla successiva col suo bersaglio. Scelta nostra: si usa solo la stiva scelta sulla pagina WPN e non si saltano le armi senza bersaglio. Il punto del bersaglio arriva a DCS dal modello di volo (bin/B1B_IBS_FM.dll, canali B1BCMD_ARM_*), non da un comando pubblico di avSimpleWeaponSystem.
-- CARPET (scelta nostra, 28/12/2026): una sola mira (ARM.carpet) e un numero di bombe QTY del tipo scelto, prese FWD->AFT su tutte le stive (bersagli.lua carpet_disponibili: su MPRL ruota, su CBM/SECBM solo la serie iniziale dello stesso tipo). L'iesima bomba mira a un punto spostato di INT (intervallo d'impatto, piedi) lungo l'azimut; LEN = (QTY-1)*INT, l'utente mette QTY o INT e l'altro si calcola. Il tempo fra uno sgancio e l'altro lo decide la velocita' (la soluzione arriva sul punto spostato). Con BOMB AUTO il rilascio parte da solo, bomba per bomba, quando la soluzione sta sul punto per 0,08 s (stesso latch del CCRP). Stiva intera: DCS sceglie la prossima bomba.
-- Consensi: WPN PWR acceso, CONV su ARM (sotto guardia), modo scelto, stiva scelta sulla pagina WPN, portelli aperti del tutto, aereo in volo; poi il pulsante di sgancio.
-- Stiva intera: DCS sceglie da se' la prossima bomba. Stiva caricata posto per posto (anche mista): parte l'arma scelta sulla pagina WPN, poi le altre dello stesso tipo; finite quelle si ferma, non passa mai da sola a un altro tipo. In CARPET, se lo stick contiene bombe di piu' stive, si parte dalla stiva piu' avanti (FWD) e, dentro la stiva, dal posto piu' basso (scelta nostra, vedi bersagli.lua stick_elenco).
-- Tenuto premuto ripete ogni M.INTERVALLO secondi; sul lanciatore rotante quando la bomba seguente e' arrivata in basso (M.GIRO). L'ordine dei consensi e l'intervallo sono una scelta nostra: le fonti pubbliche danno solo i nomi dei comandi.
local M = {}
M.INTERVALLO, M.LUCE = .25, 1.5
M.GIRO = 1      -- secondi perche' il lanciatore rotante faccia un posto (45 gradi). STIMA: nessun dato pubblico
M.LIBERE = { ["MK-82"] = true, ["MK-82AIR"] = true, ["MK-84"] = true, ["MK-84AIR"] = true, ["CBU-87"] = true, ["CBU-97"] = true }
M.GUIDATE = { ["GBU-31"] = true, ["GBU-31V3"] = true, ["GBU-38"] = true, ["GBU-54"] = true, ["CBU-103"] = true, ["CBU-105"] = true, ["AGM-154A"] = true, ["AGM-154C"] = true }      -- CBU-103/105 (WCMD): finestra stretta attorno alla caduta balistica, vedi inviluppo.lua
-- Limiti d'assetto (richiesti dall'utente, 27/12/2026): fuori da questi l'arma non parte, perche' puo' toccare l'aereo. SCELTA NOSTRA ricavata dalle prove di distacco in DCS (provato fino a 0,53 g e 46 gradi), non dati pubblicati.
M.G_MIN, M.BANK, M.BANK_ALI = .5, 45, 20      -- g minimo; gradi di bank per le bombe; gradi per le AGM-154, che aprono le ali: a 46 gradi una e' passata a pochi decimetri dalla nostra
M.ALI = { ["AGM-154A"] = true, ["AGM-154C"] = true }
M.G = 9.80665
-- Coefficiente di gittata K di una bomba libera: il tiro in avanti e' v * sqrt(2h/G) * K (K e' il tempo di caduta relativo al vuoto, gia' scontato l'attrito orizzontale).
-- MISURATO in DCS senza vento (mod/prove/serie_bali.ps1 + analizza_bali.py, quote 600-6000 m, 200-250 m/s): per le lisce la gittata reale e' ~0.76 volte quella del vecchio modello a OGNI quota
-- (la forma v*sqrt(2h/G) e' giusta, il coefficiente no) -> K=0.95; CBU (dispenser) ~0.86; le AIR a frenata ~0.13 (fisica diversa, qui solo indicativo). Prima un unico 1.25 sovrastimava il tiro del ~30% (bombe corte). Vedi RIFERIMENTI.md.
M.DRAG = { ["MK-82"] = 0.95, ["MK-84"] = 0.95, ["CBU-87"] = 0.86, ["CBU-97"] = 0.86, ["MK-82AIR"] = 0.13, ["MK-84AIR"] = 0.13 }; M.DRAG_DEF = 0.95
function M.drag(sigla) return (type(M.DRAG) == "table" and M.DRAG[sigla]) or M.DRAG_DEF end
function M.collega(e, S, F, v, amb, ARM, STV)      -- STV = stive.lua
	local s = { pwr = false, modo = nil, auto = false, auto_rilasciato = false, t_luce = 0, premuto = false, t = 0, n = 0, usciti = {}, tam = { 0, 0, 0 }, fermo = { 1, 1, 1 }, tolte = {}, visto = {}, carpet = { lung = 3000, az = 0, alt = 25000 / 3.28084, qty = 1, intervallo = 0, ultimo = "QTY" }, input = nil, buffer = "", run = 0, cue = "", mira = 0 }; local dice = ARM.dice      -- carpet: lung e intervallo in piedi; qty = bombe da sganciare; ultimo = QTY o INT (quale ha messo l'utente, l'altro e' calcolato)
	local auto_chiave, piano = nil, nil      -- auto_chiave: arma/target gia' rilasciati in AUTO dalla stiva a display; piano: CARPET, voci dello stick e mira del passaggio in corso (solo locali)
		local auto_t2, auto_ril2, auto_ch2 = { 0, 0, 0 }, { false, false, false }, {}      -- AUTO CCRP cross-bay: stato per stiva delle ALTRE stive (non a display), ognuna sgancia le sue guidate in LAR per conto suo
	function s.armato() return s.pwr and v(1634) > .5 end
	F[1628] = function(x) if x > .5 then s.pwr = not s.pwr; s.premuto = false; dice("WPN PWR " .. (s.pwr and "ON" or "OFF")) end end
	local function posa(a, x) if e.arg[a] then e.muovi(e.arg[a], x) end end
	F[1634] = function(x) s.premuto = false; if x > .5 and v(1635) <= .5 then posa(1634, 0); return dice "CONV: GUARD CLOSED" end; dice(x > .5 and (s.pwr and "CONV ARM" or "CONV ARM - WPN PWR OFF") or "CONV SAFE") end
	F[1635] = function(x) if x <= .5 and v(1634) > .5 then posa(1634, 0); s.premuto = false; dice "CONV SAFE" end end      -- la guardia che si chiude riporta la leva su SAFE
	function s.seleziona(q) s.modo = q; s.premuto, s.run, s.auto_rilasciato, s.t = false, 0, false, 0; piano, auto_chiave = nil, nil; dice("BOMB " .. (q or "OFF")) end
	function s.cambia_modo() local l = { "OFF", "MAN", "CCRP", "CARPET" }; local i = 1; for k, q in ipairs(l) do if q == (s.modo or "OFF") then i = k end end; local q = l[i % #l + 1]; s.seleziona(q ~= "OFF" and q or nil) end
	-- CARPET: LEN e' la lunghezza dell'area (ft), QTY il numero di bombe, INT l'intervallo d'impatto a terra (ft). Legame LEN = (QTY-1)*INT; l'utente mette uno fra QTY e INT, l'altro si calcola
	local function ricalcola()
		local c = s.carpet
		if c.ultimo == "INT" and c.intervallo and c.intervallo > 0 then c.qty = math.max(2, math.ceil(c.lung / c.intervallo) + 1)
		else c.intervallo = c.qty > 1 and c.lung / (c.qty - 1) or 0 end
	end
	s.ricalcola = ricalcola
	function s.regola(k, d)                        -- correzioni a passo (non usato dagli OSB, resta per compatibilita')
		if k == "LEN" then s.carpet.lung = math.max(100, math.min(60000, s.carpet.lung + d * 500)); ricalcola()
		elseif k == "AZ" then s.carpet.az = (s.carpet.az + d * 5) % 360
		elseif k == "ALT" then s.carpet.alt = math.max(1000, math.min(50000, s.carpet.alt * 3.28084 + d * 1000)) / 3.28084
		elseif k == "QTY" then s.carpet.qty = math.max(1, math.min(28, s.carpet.qty + d)); s.carpet.ultimo = "QTY"; ricalcola()
		elseif k == "INT" then s.carpet.intervallo = math.max(50, math.min(10000, s.carpet.intervallo + d * 50)); s.carpet.ultimo = "INT"; ricalcola() end
	end
	local INPUT = { LEN = 1, AZ = 1, ALT = 1, QTY = 1, INT = 1 }
	function s.inizia_input(k) if INPUT[k] then s.input, s.buffer = k, "" end end
	function s.annulla_input() s.input, s.buffer = nil, "" end
	function s.input_attivo() return s.input ~= nil end
	function s.input_testo() return not s.input and "" or ("%s  %s_"):format(({ LEN = "LENGTH FT", AZ = "AZIMUTH DEG", ALT = "ALTITUDE FT", QTY = "QUANTITY", INT = "INTERVAL FT" })[s.input], s.buffer) end
	function s.tastiera(k)
		if not s.input then return false end
		if k:match "^%d$" then if #s.buffer < 5 then s.buffer = s.buffer .. k end
		elseif k == "BKSP" then s.buffer = s.buffer:sub(1, -2)
		elseif k == "CLR" then s.buffer = ""
		elseif k == "ENTR" then
			local v = tonumber(s.buffer); local campo = s.input
			if not v then dice(campo .. " NO VALUE")
			elseif campo == "LEN" and (v < 100 or v > 60000) then dice "LEN RANGE 100-60000 FT"
			elseif campo == "AZ" and (v < 0 or v > 359) then dice "AZ RANGE 000-359"
			elseif campo == "ALT" and (v < 1000 or v > 50000) then dice "ALT RANGE 1000-50000 FT"
			elseif campo == "QTY" and (v < 1 or v > 28 or v ~= math.floor(v)) then dice "QTY RANGE 1-28"
			elseif campo == "INT" and (v < 50 or v > 10000) then dice "INT RANGE 50-10000 FT"
			else
				if campo == "LEN" then s.carpet.lung = v
				elseif campo == "AZ" then s.carpet.az = (v + (S.decl or 0) * 180 / math.pi) % 360      -- l'utente digita l'azimut MAGNETICO; dentro si tiene vero (az vero = magnetico + declinazione)
				elseif campo == "ALT" then s.carpet.alt = v / 3.28084
				elseif campo == "QTY" then s.carpet.qty, s.carpet.ultimo = v, "QTY"
				elseif campo == "INT" then s.carpet.intervallo, s.carpet.ultimo = v, "INT" end
				ricalcola(); s.input, s.buffer = nil, ""; dice(campo .. " SET")
			end
		end
		return true
	end
	local function firma_voce(e) return e.i .. "/" .. e.staz .. "/" .. e.tipo end      -- identita' stabile di una voce (il posto k cambia quando la lista si riordina)
	local function disp_carpet()                    -- bombe CARPET sganciabili, meno quelle appena partite (le stive si rileggono ogni mezzo secondo)
		local l, r, usati = ARM.carpet_disponibili(), {}, {}
		for _, e in ipairs(l) do
			if e.staz > 3 then if not s.usciti[e.staz] then r[#r + 1] = e end
			else usati[e.i] = (usati[e.i] or 0) + 1; if usati[e.i] > (s.tolte[e.i] and s.tolte[e.i].n or 0) then r[#r + 1] = e end end
		end
		return r
	end
	s.disp_carpet = disp_carpet
	local function totale_piano() return piano and #piano.voci or 0 end
	local function aggiorna_piano()                 -- CARPET: il piano sono le prime QTY bombe del tipo scelto; se cambiano mira, tipo o QTY il passaggio riparte dalla prima
		if s.modo ~= "CARPET" then piano = nil; return end
		local q, tipo, disp = ARM.carpet, ARM.carpet_tipo(), disp_carpet(); local N = s.carpet.qty or 1
		if not q or not tipo then piano, s.run = nil, 0; return end
		local p = piano
		if p and (p.x ~= q.x or p.z ~= q.z or p.alt ~= q.alt or p.tipo ~= tipo or p.qty ~= N) then p = nil end
		if p then local rem = #p.voci - s.run; if rem < 0 or #disp < rem then p = nil else for j = 1, rem do if firma_voce(disp[j]) ~= p.voci[s.run + j] then p = nil; break end end end end
		if not p then
			s.run = 0
			if #disp >= N and N > 0 then p = { x = q.x, z = q.z, alt = q.alt, tipo = tipo, qty = N, voci = {} }; for j = 1, N do p.voci[j] = firma_voce(disp[j]) end; piano = p
			else piano = nil end
		end
	end
	F[1501] = function(x) if x > .5 then s.auto = true; if s.modo ~= "CARPET" then s.seleziona("CCRP") end end end      -- BOMB AUTO: rilascio automatico in CCRP e CARPET; da MAN o OFF passa a CCRP
	F[1502] = function(x) if x > .5 then s.auto = false; s.seleziona("MAN") end end
	F[1636] = function(x) if x > .5 then ARM.cambia(ARM.stiva % 3 + 1) end end      -- LCHR STEP: stiva seguente (scelta nostra)
	local function baia_di(staz) if staz <= 3 then return staz end; return STV.di_stazione(staz) end
	function s.baia() local e = s.modo == "CARPET" and disp_carpet()[1]; return e and e.i or ARM.stiva end      -- stiva della prossima bomba (per il lancio e il lanciatore rotante)
	-- prossima arma di una stiva caricata posto per posto. s.tipo: il tipo fissato quando si e' premuto il pulsante; s.usciti: stazioni gia' ordinate, che DCS svuota un attimo dopo
	function s.prossima(i, posti)
		local v = ARM.posto(i); local tipo = s.premuto and s.tipo or v and v.s or posti[1] and posti[1].s; local primo, dopo
		for _, p in ipairs(posti) do if p.s == tipo and not s.usciti[p.staz] then if v and p.staz == v.staz then return p, tipo end; primo = primo or p; if v and p.staz > v.staz then dopo = dopo or p end end end
		return dopo or primo, tipo
	end
	function s.testa(i, p)                  -- PROVA 19 stazioni: la prima ancora a bordo dello stesso tipo di p, quella che DCS lascia davvero
		local q = (amb.stive() or {})[i]; if not p or not p.reale then return p end; for _, x in ipairs(q and q.posti or {}) do if x.reale == p.reale and not s.usciti[x.staz] then return x end end; return p
	end
	local function obiettivo()                    -- punto da colpire con la prossima bomba: in CARPET la mira spostata lungo l'azimut secondo quante bombe dello stick sono gia' partite
		if s.modo ~= "CARPET" then return ARM.scelto() end
		local q = ARM.carpet; if not q then return nil end
		local N = piano and #piano.voci or 0; if N < 1 or s.run >= N then return nil end
		if s.run == 0 then return { n = q.n, x = q.x, z = q.z, alt = q.alt, fonte = q.fonte } end
		local d = s.run * s.carpet.intervallo / 3.28084; local a = s.carpet.az * math.pi / 180      -- intervallo in piedi -> metri; ogni bomba un intervallo piu' avanti lungo l'azimut
		return { n = q.n, x = q.x + d * math.cos(a), z = q.z + d * math.sin(a), alt = q.alt, fonte = q.fonte }
	end
	local function prossima_guidata(i)      -- arma guidata successiva di una stiva (predefinita quella scelta), il suo bersaglio e la sua stazione
		i = i or ARM.stiva; local l = amb.stive(); local g = l and l[i]; if not g or not g.s then return end
		if g.posti then local p, tipo = s.prossima(i, g.posti); if p then return i, p, tipo, ARM.bersaglio(i, p.staz), p.staz end
		elseif M.GUIDATE[g.s] and i == ARM.stiva then return i, nil, g.s, ARM.scelto(), i end      -- stiva intera guidata: il bersaglio e' quello scelto, vale solo per la stiva a display
	end
	function s.lar(stiva)                   -- LAR dell'arma guidata successiva (di una stiva, predefinita quella scelta): ok = dentro l'inviluppo e dentro l'angolo fuori asse
		local i, p, tipo, q, staz = prossima_guidata(stiva); if not i or not M.GUIDATE[tipo] or not q or not q.x then return nil end
		local dx, dz = q.x - S.x, q.z - S.z; local dist = math.sqrt(dx * dx + dz * dz); local h = math.max(0, (S.alt or 0) - (q.alt or 0)); local gs = S.gs or 0
		local rmin, rmax, ang = amb.inviluppo(tipo, h, gs); ang = ang or 45; local trk = S.trk or S.hdg or 0
		local off = (math.atan2(dz, dx) - trk + math.pi) % (2 * math.pi) - math.pi
		local ok = rmin ~= nil and rmax ~= nil and dist >= rmin and dist <= rmax and math.abs(off) <= ang * math.pi / 180
		return { ok = ok, q = q, tipo = tipo, sigla = tipo, staz = staz, i = i, dist = dist, h = h, off = off, rmin = rmin, rmax = rmax, ang = ang, gs = gs }
	end
	function s.soluzione()
		local i, p, tipo = prossima_guidata()
		if s.modo == "CCRP" and M.GUIDATE[tipo] then       -- JDAM/JSOW: comanda la LAR, non la caduta balistica
			local l = s.lar(); if not l then return nil end
			local trk = S.trk or S.hdg; local dx, dz = l.q.x - S.x, l.q.z - S.z; local want = math.atan2(dz, dx); local deriva = S.deriva or 0; local v = l.gs * math.cos(l.off)
			l.want, l.hdg = want, (want - deriva) % (2 * math.pi); l.xtk = -dx * math.sin(trk) + dz * math.cos(trk); l.allinea = math.abs(l.off) <= l.ang * math.pi / 180
			l.eta = v > 1 and (l.dist - (l.rmax or l.dist)) / v or 0; l.da = l.rmax and l.dist - l.rmax or l.dist
			return l
		end
		local q = obiettivo(); if not q or not q.x then return nil end
		local h = math.max(0, S.alt - (q.alt or 0)); if h < 1 then return nil end
		local trk = S.trk or S.hdg; local dx, dz = q.x - S.x, q.z - S.z
		local bombt = tipo; if s.modo == "CARPET" then local e_ = disp_carpet()[1]; bombt = e_ and e_.tipo end      -- tipo della bomba che cade ora (in CARPET e' quella dello stick, non la scelta sulla pagina WPN)
		local t = math.sqrt(2 * h / M.G) * M.drag(bombt)                                                           -- tempo-di-tiro: coefficiente K per tipo, misurato in DCS (vedi riga ~15)
		local lungo = dx * math.cos(trk) + dz * math.sin(trk); local da = lungo - S.gs * t; local eta = da / math.max(S.gs, 1); local deriva = S.deriva or 0
		if s.modo == "CARPET" then                     -- CARPET: il direttore porta l'aereo sulla radiale (retta per la mira all'azimut) e la fa tenere all'autopilota, cosi' si arriva al punto di sgancio gia' allineati; il rilascio e' sulla distanza misurata lungo l'azimut (non lungo la rotta del momento) e la mira e' il leading edge: la prima bomba cade proprio li'
			local a = s.carpet.az * math.pi / 180
			local vlungo = math.max(S.gs * math.cos((trk - a + math.pi) % (2 * math.pi) - math.pi), 1)      -- velocita' verso la mira misurata lungo l'azimut (m/s)
			local lungo_a = dx * math.cos(a) + dz * math.sin(a); da = lungo_a - vlungo * t; eta = da / vlungo      -- distanza alla mira e tempo al punto di sgancio, lungo l'azimut
			local off = -(S.x - q.x) * math.sin(a) + (S.z - q.z) * math.cos(a)      -- scarto laterale dalla radiale (m), con segno
			local offdot = S.gs * math.sin((trk - a + math.pi) % (2 * math.pi) - math.pi)      -- velocita' con cui lo scarto cambia (m/s)
			-- Intercetta della radiale (scelta nostra, stessa legge di nav.lua N.cattura). Si frena lo scarto come in una virata: si punta fino a 45 gradi quando si e' lontani e si riduce avvicinandosi, con un anticipo
			-- di 6 s e un margine 0,6 sull'accelerazione laterale, per spianarsi sulla radiale senza scavalcarla col rollio lento del modello (max 4 gradi/s). Prima erano 4 s e margine pieno: scavalcava e oscillava (misurato offline, collaudo_lar/collaudo_nav).
			local acc = 0.6 * M.G * math.tan(30 * math.pi / 180); local vmax = S.gs * math.sin(math.pi / 4)      -- accelerazione laterale disponibile a 30 gradi, margine 0,6; chiusura al massimo come 45 gradi
			local prev = off + offdot * 6                                                       -- scarto previsto fra 6 s (anticipo per il rollio lento): se si sta gia' rientrando, si intercetta di meno
			local vchiu = math.min(math.sqrt(2 * acc * math.abs(prev)), vmax)                   -- velocita' di chiusura che permette ancora di fermarsi sulla radiale
			local inter = math.asin(math.max(-1, math.min(1, -(prev >= 0 and vchiu or -vchiu) / math.max(S.gs, 1))))
			local prua = (a + inter) % (2 * math.pi); local diff = (trk - a + math.pi) % (2 * math.pi) - math.pi
			local allinea = math.abs(off) < 200 and math.abs(diff) < 6 * math.pi / 180           -- allineati: vicini alla radiale e con la prua quasi sull'azimut (soglie: stima nostra)
			return { q = q, t = t, da = da, eta = eta, xtk = off, want = a, hdg = (prua - deriva) % (2 * math.pi), allinea = allinea, ok = da <= S.gs * .08 and da > -S.gs * .5 and allinea }      -- sgancio al punto (da~0): la soglia alta compensa gli 0,08 s del fermo d'armamento, cosi' la bomba cade sulla mira
		end
		local xtk = -dx * math.sin(trk) + dz * math.cos(trk); local want = math.atan2(dz, dx); local diff = (trk - want + math.pi) % (2 * math.pi) - math.pi
		local allinea = math.abs(xtk) < 450 and math.abs(diff) < 8 * math.pi / 180
		return { q = q, t = t, da = da, eta = eta, xtk = xtk, want = want, hdg = (want - deriva) % (2 * math.pi), allinea = allinea, ok = math.abs(da) < math.max(90, S.gs * .12) and allinea }
	end
	function s.limite(sigla)                       -- assetto non adatto al distacco: motivo, o nil
		if S.terra then return nil elseif S.nz and S.nz < M.G_MIN then return S.nz < 0 and "NEGATIVE G" or "LOW G" elseif S.roll and math.abs(math.deg(S.roll)) > (M.ALI[sigla] and M.BANK_ALI or M.BANK) then return "BANK ANGLE" end; return nil
	end
	function s.impedimento(ab)                     -- primo motivo per cui non si puo' sganciare (dalla stiva ab, predefinita quella a display), nil = tutto pronto; secondo valore: stazione da usare
		local l = amb.stive() or {}
		local i, g, p, tipo, sigla, staz, e_, disp
		if s.modo == "CARPET" then disp = disp_carpet(); e_ = disp[1]; if e_ then i, staz, sigla = e_.i, e_.staz, e_.tipo end; g = i and l[i]
		else i = ab or ARM.stiva; g = l[i]; if g and g.posti then p, tipo = s.prossima(i, g.posti) end; sigla = g and (g.posti and tipo or g.s); staz = p and p.staz or i end
		if not s.corrente then return "NO POWER" elseif not s.pwr then return "WPN PWR OFF" elseif v(1634) <= .5 then return "CONV SAFE" elseif amb.consenso and not amb.consenso() then return "PSP WEAPONS SAFE" elseif not s.modo then return "NO MODE" elseif S.terra then return "ON GROUND"
		elseif s.modo == "CARPET" and not e_ then return "NO BOMBS"
		elseif s.modo ~= "CARPET" and (not g or not g.s or g.n - (not g.posti and s.tolte[i] and s.tolte[i].n or 0) < 1) then return "BAY EMPTY"
		elseif s.modo ~= "CARPET" and g.posti and not p then return (sigla or "WEAPON") .. ": NONE LEFT"
		elseif not M.LIBERE[sigla] and not (s.modo == "CCRP" and M.GUIDATE[sigla]) then return sigla .. ": NOT AVAIL"
		elseif e.est(amb.portelli[i]) < .99 then return "BAY DOOR NOT OPEN" end
		local lim = s.limite(sigla); if lim then return lim, nil, true end
		if s.modo == "CARPET" then if not ARM.carpet then return "NO TGT" end; if #disp < (s.carpet.qty or 1) - s.run then return "NOT ENOUGH" end; if math.abs(S.alt * 3.28084 - s.carpet.alt * 3.28084) > 500 then return "ALTITUDE CHECK" end
		elseif s.modo == "CCRP" then
			if ab then if g and g.posti and p and not ARM.bersaglio(i, p.staz) then return "NO TGT" end      -- stiva non a display: conta il bersaglio della sua prossima arma, non quello scelto a display
			elseif not ARM.scelto() then return "NO TGT" end
		end
		return nil, staz
	end
	-- Lanciatore rotante: gira finche' la prossima arma e' in basso, e solo allora sgancia. A carico cambiato e' gia' al posto giusto; poi si muove solo con corrente e WPN PWR.
	s.pros, s.ang = {}, {}
	function s.gira(dt)
		local l = amb.stive() or {}; local stick = s.modo == "CARPET" and disp_carpet() or nil
		for i = 1, 3 do
			local g, w, c = l[i], s.visto[i], s.tolte[i]; local n = g and g.n or 0
			if c then c.t = c.t - dt; if w and n < w.n then c.n = c.n - (w.n - n) end; if c.t <= 0 or c.n <= 0 then s.tolte[i] = nil end end
			local nuovo = not w or w.sis ~= (g and g.sis) or n > w.n; if nuovo then s.tolte[i] = nil end; s.visto[i] = { sis = g and g.sis, n = n }
			local p; if g and g.posti then      -- CARPET: la prossima bomba dello stick in questa stiva (se c'e'); altrimenti l'arma scelta sulla pagina WPN
				if stick then for _, e in ipairs(stick) do if e.i == i then p = { s = e.tipo, staz = e.staz, k = e.kfis }; break end end end
				if not p then
					if i == ARM.stiva then p = s.prossima(i, g.posti)      -- stiva a display: sempre, di qualunque tipo
					elseif s.auto and s.modo == "CCRP" then local pp, tt = s.prossima(i, g.posti); if tt and M.GUIDATE[tt] then p = pp end end      -- AUTO CCRP: anche le altre stive portano in basso la loro prossima guidata, cosi' possono sganciare senza cambiare la stiva a display
				end
			end
			p = s.testa(i, p)
			local a = STV.giro(g, n - (s.tolte[i] and s.tolte[i].n or 0), p); if not a and nuovo then a = STV.giro(g, n, g.posti and g.posti[1]) or 0 end
			s.pros[i], s.ang[i] = p, a      -- per la pagina SMS: arma attesa in basso e angolo a cui deve fermarsi il tamburo (nil = resta com'e')
			if a then local d = (a - s.tam[i] + .5) % 1 - .5; local passo = dt / M.GIRO / 8
				if nuovo or (g and g.sis) ~= "MPRL" then s.tam[i] = a; s.fermo[i] = 1 elseif math.abs(d) < 1e-6 then s.fermo[i] = s.fermo[i] + dt
				else s.fermo[i] = 0; if s.corrente and s.pwr then s.tam[i] = math.abs(d) <= passo and a or (s.tam[i] + (d > 0 and passo or -passo)) % 1 end end end
		end
	end
	function s.allineato(i) return s.fermo[i] >= .1 end      -- fermo da un attimo: DCS deve aver gia' mosso il modello
	local function uno(ab)      -- ab: stiva da cui sganciare in AUTO cross-bay; nil = stiva a display (MAN, manuale, CARPET, AUTO della stiva a display)
		local no, staz = s.impedimento(ab); if no then if not ab then s.premuto = false; dice("NO REL: " .. no) end; return false end      -- stiva non a display: niente messaggi, ci riprova da sola
		local e_ = s.modo == "CARPET" and disp_carpet()[1] or nil
		local baia = e_ and e_.i or baia_di(staz)
		if not s.allineato(baia) then if not ab then s.t = M.INTERVALLO; dice "LCHR ROTATING" end; return false end      -- tenendo premuto aspetta, un tocco no
		local qg
		if s.modo == "CCRP" then local ig, ip, itg, iq = prossima_guidata(ab); if ig and itg and M.GUIDATE[itg] and (not ip or ip.staz == staz) then qg = iq; s.mira = .5 end end      -- bersaglio solo per l'arma guidata che parte ora
		local vero = staz; if staz > 3 then for _, x in ipairs((amb.stive() or {})[baia].posti or {}) do if x.staz == staz then local h = s.testa(baia, x); if h ~= x then ARM.scala(baia, h, x) end; staz, vero = h.staz, h.reale or h.staz; break end end end
		if staz > 3 then s.usciti[staz] = 2 else local c = s.tolte[staz] or { n = 0 }; c.n, c.t = c.n + 1, 2; s.tolte[staz] = c end; if not ab then s.t = 0 end; s.fermo[baia] = 0; e.sgancia(vero, qg); s.n = s.n + 1; s.t_luce = M.LUCE
		if e_ then s.run = s.run + 1 end      -- CARPET: la bomba e' partita; esce da disp_carpet grazie a s.usciti/s.tolte finche' le stive non si rileggono
		dice("RELEASE " .. s.n); return true
	end
	local function auto_guidata(i, dt)      -- AUTO CCRP: la stiva i (non a display) sgancia la sua prossima guidata quando e' in LAR, allineata e senza impedimenti; stato (timer, latch, chiave) per stiva
		local l = s.lar(i)
		if not l or not l.ok then auto_ril2[i], auto_t2[i], auto_ch2[i] = false, 0, nil; return end
		local ch = l.staz .. "/" .. tostring(l.q and l.q.n or "")      -- arma/bersaglio gia' rilasciati: la chiave cambia quando avanza la stazione
		if ch ~= auto_ch2[i] then auto_ch2[i], auto_ril2[i], auto_t2[i] = ch, false, 0 end
		if auto_ril2[i] then return end
		if s.impedimento(i) or not s.allineato(i) then auto_t2[i] = 0      -- consensi o lanciatore non pronti: aspetta, senza messaggi
		else auto_t2[i] = (auto_t2[i] or 0) + dt; if auto_t2[i] >= .08 and uno(i) then auto_ril2[i] = true end end
	end
	function s.pulsante(x) local giu = x > .5; if giu and not s.premuto then local p = ARM.posto(ARM.stiva); s.tipo = p and p.s; s.premuto = true; if s.modo == "MAN" then uno() end elseif not giu then s.premuto = false end end
	function s.passo(dt, corrente)
		if s.mira > 0 then s.mira = s.mira - dt; if s.mira <= 0 then e.ordina("ARM_PRONTO", 0) end end      -- il bersaglio vale solo per lo sgancio appena ordinato
		for k, x in pairs(s.usciti) do s.usciti[k] = x > dt and x - dt or nil end; s.corrente = corrente; s.t_luce = math.max(0, s.t_luce - dt); s.gira(dt)
		aggiorna_piano()
		local lar = s.modo == "CCRP" and s.lar() or nil
		local sol = (s.modo == "CCRP" or s.modo == "CARPET") and s.soluzione() or nil
		if lar then
			if not lar.rmin or not lar.rmax then s.cue = "NO LAR"
			elseif math.abs(lar.off) > lar.ang * math.pi / 180 then s.cue = "ALIGN AZ"
			elseif lar.ok then s.cue = "REL NOW"
			elseif lar.dist > lar.rmax then local v = lar.gs * math.cos(lar.off); s.cue = v > 1 and ("REL IN %02dS"):format(math.floor((lar.dist - lar.rmax) / v + .5)) or "OUT OF RNG"
			else s.cue = "PAST TGT" end
		else s.cue = sol and (not sol.allinea and "ALIGN AZ" or sol.ok and "REL NOW" or sol.eta > 0 and ("REL IN %02dS"):format(math.floor(sol.eta + .5)) or ("PAST %02dS"):format(math.floor(-sol.eta + .5))) or "" end
		if s.modo == "CARPET" and not sol and #disp_carpet() == 0 then s.cue = "NO BOMBS" end
		if s.premuto and s.modo == "MAN" then s.t = s.t + dt; if s.t >= M.INTERVALLO then local resto = s.t - M.INTERVALLO; if uno() then s.t = math.min(resto, M.INTERVALLO) end end
		elseif s.premuto and (s.modo == "CCRP" or s.modo == "CARPET") then
			if sol and sol.ok then
				s.t = s.t + dt
				if s.t >= .08 and uno() then
					s.t = 0
					if s.modo ~= "CARPET" or s.run >= totale_piano() then s.premuto = false end
				end
			else s.t = 0 end
		elseif s.auto and (s.modo == "CCRP" or s.modo == "CARPET") then
			if s.esegue and not s.esegue() then s.t, s.auto_rilasciato = 0, sol ~= nil and sol.ok or false; return end      -- multicrew: il rilascio automatico lo ordina una cabina sola. Chi subentra dentro la soluzione non ripete lo sgancio
			local ch
			if s.modo == "CARPET" then
				local q, l = ARM.carpet, disp_carpet()
				ch = q and ("CARPET/" .. q.x .. "/" .. q.z .. "/" .. s.run .. "/" .. (l[1] and firma_voce(l[1]) or "") .. "/" .. s.n) or nil
			else ch = lar and (lar.staz .. "/" .. tostring(lar.q and lar.q.n or "") .. "/" .. tostring(lar.tipo) .. "/" .. s.n) or nil end
			if ch ~= auto_chiave then auto_chiave, s.auto_rilasciato, s.t = ch, false, 0 end
			if not sol or not sol.ok then s.auto_rilasciato, s.t = false, 0
			elseif not s.auto_rilasciato then
				if s.impedimento() or not s.allineato(s.baia()) then s.t = 0      -- consensi o lanciatore non pronti: niente messaggi a raffica, si aspetta
				else s.t = s.t + dt; if s.t >= .08 and uno() then s.auto_rilasciato = true end end
			end
			if s.modo == "CCRP" then for i = 1, 3 do if i ~= ARM.stiva then auto_guidata(i, dt) end end end      -- AUTO cross-bay: sgancia le guidate in LAR anche dalle altre stive, senza cambiare la stiva a display (richiesta dell'utente 02/01/2027)
		else s.auto_rilasciato = false end
	end
	-- tasti: accendono e armano muovendo i comandi della cabina
	s.K = { [10188] = function() F[1628](1) end, [10189] = function() local su = v(1634) <= .5; if su then posa(1635, 1); posa(1634, 1); F[1634](1) else posa(1634, 0); posa(1635, 0); F[1634](0) end end, [10190] = function() F[1502](1) end, [10191] = function() F[1636](1) end }
	function s.riga() return not s.pwr and "WPN OFF" or (v(1634) > .5 and "ARM" or "SAFE") .. (s.modo and " " .. s.modo or "") .. (s.auto and (s.modo == "CCRP" or s.modo == "CARPET") and " AUTO" or "") end
	function s.avviso() if s.modo and s.armato() then local no, _, assetto = s.impedimento(); if assetto then return "NO REL: " .. no end end; return "" end      -- assetto fuori limiti: giallo sul PFD dei piloti; l'OSO ha gia' WP_RNO
	function s.indicazione()
		if s.modo == "CARPET" then return ("CARPET %03d*  %.0fFT  LEN %.0f  QTY %d  INT %.0f  %s"):format(math.floor((s.carpet.az - (S.decl or 0) * 180 / math.pi) % 360 + .5), s.carpet.alt * 3.28084, s.carpet.lung, s.carpet.qty, s.carpet.intervallo, s.cue) end      -- azimut mostrato in MAGNETICO
		if s.modo ~= "CCRP" then return "" end
		local l = s.lar(); if l then return ("CCRP LAR %s  %s"):format(l.q.n or "TGT", s.cue) end
		return "CCRP  " .. s.cue
	end
	return s
end
return M
