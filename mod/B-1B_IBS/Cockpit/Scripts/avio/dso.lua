-- Postazione DSO: contromisure a lancio, disturbatore, esca trainata e pagina difensiva (schermo alto sinistro, pagina_righe.lua).
-- Sistemi veri (dso_lavoro/RICERCA_DSO.md): AN/ALQ-161A, che svolge sorveglianza in radiofrequenza, contromisure elettroniche, avviso di coda, contromisure a lancio e gestione della difesa
-- (Air Force Magazine, giugno 1986); lanciatore chaff AN/ALE-48, lanciatore flare AN/ALE-49, esca trainata AN/ALE-50(V)1 con 4 esche (designation-systems.net).
-- Quantita' delle cartucce: al massimo 528 in tutto (richiesta dell'utente), scelte nel carico (carico/carico_vista.lua) e lette da DCS. Regola vera ripresa: il sistema non emette finche' non serve (FAS), quindi il disturbatore trasmette solo con una minaccia che aggancia o lancia.
-- SCELTE NOSTRE, dichiarate: programmi A-D e i loro tempi, significato dei tasti EXCM, PRTY, ERP, AUDIO, RFS LEFT/RIGHT, portate della pagina, tempo di stesa e rientro dell'esca (quella vera di solito si taglia), soglia di EXP LOW.
-- VOLUTAMENTE SENZA FUNZIONE, perche' nessuna fonte li descrive e DCS non da' ne' banda ne' tipo della minaccia: TSF DATA (SAM, A, AI, >, F, K, U, DOB) e ECM TECH, 1, 2, 3, ID, 4, 5, PAGE.
-- Quello che DCS non da': potenza del disturbo (ERP e' solo un numero sulla pagina), un'esca trainata che sia un bersaglio (l'effetto sui missili si ottiene spostando l'origine dell'aereo, vedi sotto), banda e tipo del radar che ci illumina.
local M = {}
M.PROGRAMMI = { A = { chaff = 2, flare = 0, n = 4, dt = .5 }, B = { chaff = 0, flare = 1, n = 4, dt = .5 }, C = { chaff = 2, flare = 1, n = 6, dt = .7 }, D = { chaff = 4, flare = 2, n = 8, dt = .4 } }
M.ORDINE = { "A", "B", "C", "D" }
M.CHAFF, M.FLARE = 480, 48            -- finche' DCS non dice quante ce ne sono; come i valori di partenza di aereo.lua
M.BASSO = .2                          -- EXP LOW sotto questa frazione di chaff o di flare
M.ESCHE, M.STESA, M.RIENTRO, M.PAUSA = 4, 8, 12, 20  -- esche dell'ALE-50(V)1; secondi per stendere e per far rientrare l'esca (uguali a fm/esca.h); secondi fra due lanci automatici
-- Esca contro i missili: DCS li fa puntare all'origine dell'aereo. Con l'esca tutta fuori e alimentata l'origine arretra di 46 m, sull'esca (d.protegge; ORIGINE in avionica.lua e fm/dcs.cpp). Il chaff e il baricentro non bastavano (provati in DCS il 31/12/2026).
M.PORTATE = { 25, 50, 100, 200 }      -- NM, dai quattro tasti RNG del pannello
M.RIGHE = 8                           -- righe della pagina LIST: quelle della foto 12189267143
M.ERP_MAX = 5
-- ------------------------------------------------------------ pagine dello schermo alto (R_DSO_MFD_1): 1 TEWS, 2 LIST, 3 PROGRAMS, 4 ECM. Scelte coi tasti pagina del profilo DSO.
M.NPAG = 4
M.NTW = 8                             -- minacce disegnate sullo scopo TEWS
M.SCOPE = { cx = -1.72, cy = .42, r = 2.48 }      -- scopo RWR (pollici): centro e raggio sullo schermo 9,2 x 6,9
-- Tasti dello schermo usati dalle pagine (numeri OSB di blender/spec_retro.py): letti sia da d.osb sia da pagina_righe.lua, cosi' scritta e tasto non si separano. SCELTA NOSTRA.
M.OSB_PAG = { 11, 13, 15, 17 }        -- pagine TEWS, LIST, PROGRAMS, ECM: tasti in basso (richiesta dell'utente, 30/12/2026; prima 2, 4, 6, 8)
M.OSB_PROG = { righe = { 20, 21, 22, 23 }, colonne = { 2, 3, 4, 5 }, piu = 24, meno = 25 }      -- colonne: tasti in alto, scambiati con le pagine
M.LANCIATORI = { LEFT = { 1, 3 }, RIGHT = { 0, 2 } }      -- lanciatori di aereo.lua contati da 0: z positivo = destra
M.SCRIVE = 2.5                        -- secondi senza battere: il numero scritto a meta' viene confermato da solo
M.IKB = { "1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0", "CLR", "LIST", "BKSP", "ENTR", "SU", "GIU", "SX", "DX" }      -- tastierina del DSO, argomenti 1912-1930 (stesso ordine di quella dell'OSO)
M.TACCHE, M.LINEA = 12, { x = -3.42, w = 3.60 }      -- PROGRAMS, linea del tempo: una tacca per raffica
M.OSB_SU, M.OSB_GIU = 29, 30          -- TEWS e LIST: minaccia precedente e successiva, a destra (richiesta dell'utente, 31/12/2026), in PROGRAMS + e - stanno a sinistra (24 e 25)
M.TAB = { { y = 1.73, passo = .46, x = .96 }, { y = 2.72, passo = .58, x = -4.32 } }      -- righe dell'elenco su TEWS e LIST: prima riga, passo, bordo sinistro. Le usa anche il cursore
M.CUR = { X = 4.30, SU = 3.20, GIU = -2.28, PRESA = .40, RESTA = 15 }      -- cursore: limiti (pollici), distanza entro cui prende un simbolo, secondi in cui resta visibile da fermo
M.OSB_MAPPA, M.OSB_OVLY = 1, 2      -- TEWS: tipo di carta sotto lo scopo (fino a NO MAP) e menu degli overlay
M.OSB_OV = { 20, 21, 22, 23, 24, 28, 29, 30, 31, 32, 33 }      -- a menu aperto: un tasto per voce, nell'ordine di mfd.lua OVERLAY
M.OSB_BANDE = { 19, 20, 21, 22, 27, 28, 29, 30 }      -- bande 1-4 a sinistra, 5-8 a destra
M.TACCHE_ECM, M.FASCIO = 10, 12      -- spettro ECM: tacche per colonna, 2 dB l'una; fascio di disturbo sul TEWS: mezza apertura in gradi. SCELTE NOSTRE: DCS non da' ne' livello ne' apertura veri
M.OSB_ESCA = 14                       -- pagina ECM, tasto in basso al centro: stende e fa rientrare l'esca trainata. SCELTA NOSTRA (richiesta dell'utente, 30/12/2026): sul pannello ci sono solo DECOY PWR e DECOY SEVER
-- Otto bande ECM REALI (dso_lavoro/RICERCA_BANDE.md): lettere NATO contigue che coprono tutte le minacce di DCS, dal VHF di preavviso al Ku dei radar di tiro. Gli otto tasti BAND SELECT 1-8 (argomenti 1534-1541) le accendono. La ripartizione fine delle bande 1-8 dell'ALQ-161A non e' pubblica: SCELTA NOSTRA dichiarata, ma scelta sulla tabella radar vera.
M.BANDE = {
	{ s = "A-B", f = "0.1-0.5" },      -- VHF preavviso: Spoon Rest, Tall King, Box Spring, Tall Rack
	{ s = "C-D", f = "0.5-2" },        -- UHF/L: Flat Face (P-19), EWR L, altimetri bassi
	{ s = "E-F", f = "2-4" },          -- S scoperta: Snow Drift, Big Bird, Tin Shield, Tor scoperta, Bar Lock
	{ s = "G",   f = "4-6" },          -- C: Fan Song, Patriot MPQ-53/65, Hawk PAR/CWAR
	{ s = "H",   f = "6-8" },          -- C/H tiro: Straight Flush, Square Pair, Land Roll scoperta
	{ s = "I",   f = "8-10" },         -- X basso: Flap Lid, Low Blow, Hawk HPIR, Sentinel, caccia
	{ s = "J",   f = "10-12" },        -- X alto: Fire Dome, Gun Dish, Dog Ear, Clam Shell, caccia
	{ s = "K",   f = "12-18" },        -- Ku corto raggio: Tor tiro, Roland, Rapier Blindfire, Gepard tiro
}
-- Modifica dei preset dalla pagina PROGRAMS: ogni campo con minimo, massimo e passo. SCELTA NOSTRA i limiti.
M.CAMPI = { { k = "chaff", t = "CHAFF", min = 0, max = 8, passo = 1 }, { k = "flare", t = "FLARE", min = 0, max = 8, passo = 1 }, { k = "n", t = "BURSTS", min = 1, max = 12, passo = 1 }, { k = "dt", t = "INTERVAL", min = .2, max = 2, passo = .1 } }
-- Stima della posizione SAM per triangolazione passiva (SCELTA NOSTRA, dso_lavoro/RICERCA_DSO.md): si accumulano i rilevamenti mentre l'aereo si sposta. Piu' energia ricevuta e base piu' lunga = incertezza piu' stretta. DCS non da' la distanza, solo direzione e potenza.
M.TW_SIGMA = 3 * math.pi / 180        -- errore angolare di base del ricevitore (rad), circa 3 gradi: NOSTRO
M.TW_E0 = 4                           -- energia accumulata (somma dei pesi) che dimezza l'incertezza angolare: NOSTRO
M.TW_BASE = 600                       -- metri di base minima fra i rilevamenti per fidarsi della stima: NOSTRO
M.TW_PASSO = 400                      -- metri di spostamento fra un rilevamento accumulato e il successivo: NOSTRO
M.TW_AZ = 12 * math.pi / 180          -- tolleranza d'azimut per riconoscere lo stesso emettitore (rad): NOSTRO
-- Le tre leve sotto guardia (1522-1527) nascono a 0, cioe' guardia chiusa e levetta al sicuro: e' gia' il valore di partenza di DCS, quindi non serve una tabella INIZIO.

local TIPI = dofile(LockOn_Options.script_path .. "avio/tipi_radar.lua"); M.TIPI = TIPI
function M.testi()
	local t = { "DS_MSG", "DS_HDG", "DS_VUO", "DS_RG1", "DS_RG2", "DS_RG3", "DS_TWP", "DS_TWS", "DS_TWN", "DS_TWB", "DS_TWR", "DS_PGT", "DS_ECJ", "DS_ES1", "DS_ES2", "DS_NCT", "DS_NC1", "DS_NC2", "DS_HTP", "DS_DK", "DS_CT", "DS_MPN", "DS_RUN", "DS_RUT", "DS_DCT" }; for i = 1, 5 do t[#t + 1] = "DS_PW" .. i end; for i = 1, 8 do t[#t + 1] = "DS_B" .. i .. "T"; t[#t + 1] = "DS_B" .. i .. "N" end
	for _, k in ipairs { "P", "A", "C", "F", "D", "E", "R" } do t[#t + 1] = "DS_Z" .. k end      -- striscia di stato
	for i = 1, M.NTW do t[#t + 1] = ("DS_TW%d_T"):format(i); for _, k in ipairs { "A", "B", "C", "D", "E", "T", "N", "K" } do t[#t + 1] = ("DS_R%d%s"):format(i, k) end end      -- righe delle minacce, comuni a TEWS e LIST
	for r = 1, 4 do for _, k in ipairs { "C", "F", "N", "I" } do t[#t + 1] = ("DS_PG%d%s"):format(r, k) end end
	for i = 1, 8 do t[#t + 1] = ("DS_EC%d_P"):format(i) end
	return t
end

-- e = AVIO_LEGAMI, X = avionica, S = dati di volo, F = funzioni dei comandi, amb = ambiente (emettitori, ...), D = scrive sugli schermi
function M.collega(e, X, S, F, amb, D)
	local arg, stato = e.arg, e.stato
	local function v(a, manca) local x = arg[a] and stato[arg[a]]; return tonumber(x) or manca or 0 end
	local d = { v = v, chaff = M.CHAFF, flare = M.FLARE, pieno = { chaff = M.CHAFF, flare = M.FLARE }, prog = "C", lato = "BOTH", auto = false, audio = true,
		jam = false, erp = 3, bande = {}, prty = 0, portata = 2, rfs_l = true, rfs_r = true, pagina = 1, campo = 1, scritto = "", t_scr = 0, prog_cfg = {},
		esca = { n = M.ESCHE, stato = "STOWED", t = 0, tagli = 0 }, coda = {}, msg = "", t_msg = 0, t_auto = 0, trasmette = false, minacce = {}, mappa = 0, ov = {}, ovm = false, cur = { x = M.SCOPE.cx, y = M.SCOPE.cy + 1, t = 0 } }
	X.dso = d
	for i = 1, 8 do d.bande[i] = true end
	for i = 1, #M.OSB_OV do d.ov[i] = false end      -- carta e overlay partono spenti: il TEWS pulito di sempre
	-- preset modificabili: copia dei programmi di partenza (M.PROGRAMMI). La pagina PROGRAMS li cambia, il lancio usa questi. La tabella nasce qui, quindi il collegamento fra le cabine la tiene allineata (specchio.lua: "fissi")
	for _, n in ipairs(M.ORDINE) do local p = M.PROGRAMMI[n]; d.prog_cfg[n] = { chaff = p.chaff, flare = p.flare, n = p.n, dt = p.dt } end
	local TRK = { l = {}, t = 0 }      -- piste del TEWS: tutte di questa cabina (triangolazione dalla propria posizione), non si sincronizzano
	local function dice(t) d.msg, d.t_msg = t, 5; if e.nota then e.nota("DSO: " .. t) end end; d.dice = dice      -- anche nel registro: serve a capire perche' un comando e' stato rifiutato
	local function su(a, f) F[a] = function(x) if x > .5 then f() end end end      -- tasto premuto
	local function leva(a, f) F[a] = function(x) f(x > .5) end end
	local mi = function() return X.minori end      -- minori.lua: RFS/ECM/TWS/EXP/DECOY PWR, COOL PUMP, calore dei disturbatori

	-- ------------------------------------------------------------ alimentazioni e consensi (le levette stanno in minori.lua, qui si leggono)
	function d.exp_on() return v(1531, 1) > .5 end                  -- EXP PWR
	function d.armato() return v(1522) > .5 and d.exp_on() end      -- EXP MASTER ARM sotto guardia
	function d.decoy_on() return v(1532, 1) > .5 end                -- DECOY PWR
	-- d.pieno = quante ne sono state caricate: le scorte basse si misurano su quelle. Un tipo non caricato non e' "scarso"
	local function poche(k) return d.pieno[k] > 0 and d[k] <= d.pieno[k] * M.BASSO end
	function d.basso() return d.exp_on() and (poche "chaff" or poche "flare") or false end      -- spia EXP LOW
	function d.ecm_on() return v(1529, 1) > .5 end                  -- ECM PWR
	local function rfs() local m = mi(); return m and m.rfs() or false end
	local function tws() local m = mi(); return m and m.tws() or false end
	local function guasto() local m = mi(); return m and m.ecm_guasto() or not d.ecm_on() end

	-- ------------------------------------------------------------ contromisure a lancio: una coda di raffiche, una raffica ogni dt
	-- Il lancio passa da e.butta (drop_chaff/drop_flare del dispositivo armi): e' l'unica via che fa uscire davvero le cartucce.
	-- LEFT e RIGHT: due interruttori separati (richiesta dell'utente, 31/12/2026). d.lato = BOTH, LEFT, RIGHT o OFF: escono solo dai lanciatori dei lati accesi, uno per volta a turno
	function d.lato_on(l) return d.lato == "BOTH" or d.lato == l end
	local function cambia_lato(l) local s, r = d.lato_on "LEFT", d.lato_on "RIGHT"; if l == "LEFT" then s = not s else r = not r end
		d.lato = s and r and "BOTH" or s and "LEFT" or r and "RIGHT" or "OFF"; dice("EXCM " .. l .. (d.lato_on(l) and " ON" or " OFF")) end
	local turno = {}
	local function lanciatore(che) local l = {}; for i = 1, 2 do for _, n in ipairs { "LEFT", "RIGHT" } do if d.lato_on(n) then l[#l + 1] = M.LANCIATORI[n][i] end end end
		if #l == 0 then return end; turno[che] = (turno[che] or 0) + 1; return l[(turno[che] - 1) % #l + 1] end
	local function butta(che, n)      -- restituisce quante ne sono uscite per davvero
		if not e.butta then return 0 end; local usciti = 0; for _ = 1, n do local da = lanciatore(che); if da and e.butta(che, da) then usciti = usciti + 1 else break end end; return usciti end
	function d.lancia(n, chi)      -- n = nome del programma; chi = "AUTO" o nil
		local p = d.prog_cfg[n]; if not p then return end      -- in multicrew la raffica si svolge in tutte le cabine, ma le cartucce le ordina una sola: vedi la coda in d.passo
		if not d.exp_on() then return dice "EXCM: EXP PWR OFF" end
		if not d.armato() then return dice "EXCM: MASTER ARM SAFE" end
		if d.lato == "OFF" then return dice "EXCM: LEFT AND RIGHT OFF" end
		if d.chaff < p.chaff and d.flare < p.flare then return dice "EXCM: NO EXPENDABLES" end
		d.coda = {}; for i = 1, p.n do d.coda[i] = { chaff = p.chaff, flare = p.flare } end; d.t_coda = 0; d.dt_coda = p.dt
		dice(("EXCM %s %s%s"):format(n, chi or "MAN", d.lato == "BOTH" and "" or " " .. d.lato))
	end
	function d.getta()      -- EXP JETT sotto guardia: butta via tutte le cartucce
		if not d.exp_on() then return dice "EXCM: EXP PWR OFF" end
		d.chaff, d.flare, d.coda = 0, 0, {}; dice "EXPENDABLES JETTISONED"
	end
	-- ------------------------------------------------------------ esca trainata
	-- carrello o flap comandati fuori (richiesta dell'utente, 31/12/2026): l'esca rientra da sola e non si puo' stendere
	function d.configurato() return e.fm and ((tonumber(e.fm "CARRELLO_CMD") or 0) > .5 or (tonumber(e.fm "FLAP_CMD") or 0) > .5) or false end
	function d.stendi()
		local q = d.esca
		if not d.decoy_on() then return dice "DECOY: PWR OFF" end
		if q.n <= 0 then return dice "DECOY: NONE LEFT" end
		if q.stato == "RETRACTING" and d.configurato() then return dice "DECOY: GEAR OR FLAPS DOWN" end
		if q.stato == "DESTROYED" then return dice "DECOY DESTROYED - SEVER FIRST" end
		if q.stato == "RETRACTING" then q.stato, q.t = "DEPLOYING", M.STESA * (q.t / M.RIENTRO); return dice "DECOY DEPLOYING" end
		if q.stato ~= "STOWED" then return dice("DECOY " .. q.stato) end
		if S.terra then return dice "DECOY: ON GROUND" end
		if d.configurato() then return dice "DECOY: GEAR OR FLAPS DOWN" end
		q.stato, q.t = "DEPLOYING", M.STESA; dice "DECOY DEPLOYING"
	end
	function d.rientra(da_sola)      -- da_sola: carrello o flap fuori, anche senza DECOY PWR
		local q = d.esca
		if not d.decoy_on() and not da_sola then return dice "DECOY: PWR OFF" end
		if q.stato == "DESTROYED" then return dice "DECOY DESTROYED - SEVER FIRST" end
		if q.stato == "STOWED" then return dice "DECOY: NOT DEPLOYED" end
		if q.stato == "RETRACTING" then return dice "DECOY RETRACTING" end
		q.t = q.stato == "OUT" and M.RIENTRO or M.RIENTRO * (1 - q.t / M.STESA); q.stato = "RETRACTING"; dice "DECOY RETRACTING"
	end
	function d.esca_tasto() local s = d.esca.stato; if s == "DEPLOYING" or s == "OUT" then d.rientra() else d.stendi() end end      -- lo stesso tasto stende e fa rientrare: OSB della pagina ECM e tastiera (10207)
	-- al modello di volo (fm/esca.h): fuori o dentro, quale delle quattro (1 SX alto, 2 DX alto, 3 SX basso, 4 DX basso), quante consumate, contatore dei tagli
	function d.manda_esca()
		local q = d.esca; if not e.ordina then return end
		e.ordina("ESCA_POSTO", math.max(1, math.min(M.ESCHE, M.ESCHE - q.n + 1))); e.ordina("ESCA_USATE", M.ESCHE - q.n); e.ordina("ESCA_TAGLI", q.tagli or 0)
		local fuori = (q.stato == "DEPLOYING" or q.stato == "OUT" or q.stato == "DESTROYED") and 1 or 0      -- distrutta: il cavo resta fuori finche' non si taglia
		e.ordina("ESCA", fuori)
		-- La visibilita' dell'esca la scriviamo ANCHE da qui. Il vettore degli argomenti del modello di volo su circa un fotogramma su sei non arriva
		-- (misurato: le posizioni restano, la visibilita' torna a "nascosto" e l'esca lampeggia). Questa scrittura e' persistente e non lampeggia.
		if e.est_metti then local p = math.max(1, math.min(M.ESCHE, M.ESCHE - q.n + 1))
			e.est_metti(460, p % 2 == 1 and fuori or 0); e.est_metti(461, p % 2 == 0 and fuori or 0) end
	end
	function d.taglia()      -- DECOY SEVER sotto guardia
		local q = d.esca
		if q.stato == "STOWED" then return dice "DECOY: NOT DEPLOYED" end
		q.n = math.max(0, q.n - 1); q.stato, q.t, q.tagli = "STOWED", 0, (q.tagli or 0) + 1; dice(("DECOY SEVERED - %d LEFT"):format(q.n))
	end

	local ko_visti; local contate = {}
	local function lancio_vero() if not e.emettitore then return false end; for i = 1, 16 do local a, s = e.emettitore(i); if a and (tonumber(s) or 0) >= 3 then return true end end; return false end

	-- ------------------------------------------------------------ comandi del pannello RFS/ECM e della colonna DSO
	leva(1522, function(x) dice("EXP MASTER ARM " .. (x and "ARM" or "SAFE")) end)
	F[1524] = function(x) if x > .5 and v(1525) > .5 then d.getta() end end                    -- JETT: solo a guardia alzata
	F[1526] = function(x) if x > .5 and v(1527) > .5 then d.taglia() end end                   -- SEVER: solo a guardia alzata
	local function banda(i) d.bande[i] = not d.bande[i]; local n = 0; for _, b in ipairs(d.bande) do if b then n = n + 1 end end; dice(("BAND %d %s - %d ON"):format(i, d.bande[i] and "ON" or "OFF", n)) end
	for i = 1, 8 do su(1533 + i, function() banda(i) end) end
	su(1542, function() local tutte = true; for i = 1, 8 do if not d.bande[i] then tutte = false end end; for i = 1, 8 do d.bande[i] = not tutte end; dice(tutte and "BANDS OFF" or "BANDS ALL") end)
	su(1561, function() d.rfs_l = not d.rfs_l; dice("RFS LEFT " .. (d.rfs_l and "ON" or "OFF")) end)
	su(1562, function() d.rfs_r = not d.rfs_r; dice("RFS RIGHT " .. (d.rfs_r and "ON" or "OFF")) end)
	for i, a in ipairs { 1563, 1564, 1565, 1566 } do su(a, function() d.portata = i; dice(("RNG %d NM"):format(M.PORTATE[i])) end) end
	su(1567, function() d.minacce, d.prty = {}, 0; dice "DATA CLEARED" end)
	su(1577, function() d.audio = not d.audio; dice("RFS AUDIO " .. (d.audio and "ON" or "OFF")) end)
	su(1578, function() local n = math.min(M.NTW, #d.piste()); d.prty = n > 0 and (d.prty % n) + 1 or 0; dice(d.prty > 0 and ("PRIORITY %d"):format(d.prty) or "PRIORITY AUTO") end)
	su(1579, function()
		if not d.ecm_on() then return dice "ECM PWR OFF" end
		d.jam = not d.jam; dice("ECM JAM " .. (d.jam and "ENABLED" or "STANDBY")) end)
	su(1580, function() d.erp = d.erp % M.ERP_MAX + 1; dice(("ECM ERP %d"):format(d.erp)) end)
	F[1581] = function(x) if x ~= 0 then d.erp = math.max(1, math.min(M.ERP_MAX, d.erp + (x > 0 and 1 or -1))); dice(("ECM ERP %d"):format(d.erp)) end end
	su(1590, function() d.auto = not d.auto; dice("EXCM AUTO " .. (d.auto and "ON" or "OFF")) end)
	su(1591, function() d.lancia(d.prog) end)                                                   -- EXCM OPS: lancia adesso
	su(1592, function() cambia_lato "LEFT" end)
	su(1593, function() cambia_lato "RIGHT" end)
	for i, a in ipairs { 1594, 1595, 1596, 1597 } do su(a, function() d.prog = M.ORDINE[i]; dice("EXCM PROGRAM " .. d.prog) end) end
	-- tasti senza fonte: dicono soltanto che non c'e' niente da mostrare, cosi' non sembrano guasti
	for _, a in ipairs { 1568, 1569, 1570, 1571, 1572, 1573, 1574, 1575 } do su(a, function() dice "TSF: NO DATA" end) end
	for _, a in ipairs { 1582, 1583, 1584, 1585, 1586, 1587, 1588, 1589 } do su(a, function() dice "ECM: NO DATA" end) end

	-- ------------------------------------------------------------ modifica dei preset dalla pagina PROGRAMS (il cursore d.campo va da 1 a 16: riga = programma A-D, colonna = chaff/flare/burst/intvl)
	-- numeri scritti a mano nella casella scelta: tastierina del DSO (1912-1930) o tastiera del PC (10235, 10243-10254)
	local dove_scr = 1
	function d.conferma()
		local s = d.scritto; d.scritto, d.t_scr, d.t_dis = "", 0, 0; local x = tonumber(s); if s == "" then return end
		local lim, n = M.CAMPI[(dove_scr - 1) % 4 + 1], M.ORDINE[math.floor((dove_scr - 1) / 4) + 1]; local f = lim.k == "dt" and "%.1f" or "%d"
		if x and lim.k == "dt" then x = math.floor(x * 10 + .5) / 10 end
		if not x or x < lim.min or x > lim.max then return dice(("%s %s: RANGE " .. f .. " TO " .. f):format(n, lim.t, lim.min, lim.max)) end
		if X.link then X.link.tocca "DSO" end; d.prog_cfg[n][lim.k] = x; dice(("%s %s " .. f):format(n, lim.t, x))
	end
	function d.scrivi(k)
		if d.pagina ~= 3 then return end; if d.scritto ~= "" and dove_scr ~= d.campo then d.conferma() end
		local r, c = math.floor((d.campo - 1) / 4), (d.campo - 1) % 4; dove_scr, d.t_dis = d.campo, 0; local s, lim = d.scritto, M.CAMPI[c + 1]
		if k == "ENTR" then return d.conferma() elseif k == "CLR" then d.scritto = "" elseif k == "BKSP" then d.scritto = s:sub(1, -2)
		elseif k == "SU" or k == "GIU" or k == "SX" or k == "DX" then d.conferma(); d.campo = (r + (k == "GIU" and 1 or k == "SU" and -1 or 0)) % 4 * 4 + (c + (k == "DX" and 1 or k == "SX" and -1 or 0)) % 4 + 1; return
		elseif k == "." then if lim.k == "dt" and not s:find(".", 1, true) then d.scritto = (s == "" and "0" or s) .. "." end
		elseif k:match "^%d$" and #s < 4 then d.scritto = s .. k end
		d.t_scr = M.SCRIVE; s = d.scritto; local x = tonumber(s); if not x then return end
		if lim.k == "dt" and s:match "%.%d$" or lim.k ~= "dt" and x > 0 and x * 10 > lim.max or lim.k ~= "dt" and lim.max < 10 then d.conferma() end      -- nessun'altra cifra possibile: vale subito
	end
	local function modifica(dir)
		if d.pagina ~= 3 then return end; d.conferma()
		local r = math.floor((d.campo - 1) / 4) + 1; local c = (d.campo - 1) % 4 + 1
		local lim = M.CAMPI[c]; local p = d.prog_cfg[M.ORDINE[r]]; if not p then return end
		local x = (p[lim.k] or 0) + dir * lim.passo; x = math.max(lim.min, math.min(lim.max, x))
		if lim.k == "dt" then x = math.floor(x * 10 + .5) / 10 end
		p[lim.k] = x; dice(("%s %s %s"):format(M.ORDINE[r], lim.t, lim.k == "dt" and ("%.1f"):format(x) or ("%d"):format(x)))
	end
	d.modifica = modifica

	-- ------------------------------------------------------------ OSB fisici attorno allo schermo (argomenti 1720-1753, instradati da avio/sistema.lua a d.osb; numerazione blender/spec_retro.py: 1-9 sopra, 10-18 sotto, 19-26 sinistra alto->basso, 27-34 destra).
	-- Stessa logica della pagina WPN dell'OSO: OSB che scelgono riga/colonna e OSB +/- per il valore.
	local PAGINE = { "PAGE TEWS", "PAGE LIST", "PAGE PROGRAMS", "PAGE ECM" }
	function d.osb(i)
		local function quale(l) for k, n in ipairs(l) do if n == i then return k end end end
		local pg = quale(M.OSB_PAG); if pg then d.pagina, d.ovm = pg, false; dice(PAGINE[pg]); return end      -- fila bassa: scelta pagina
		if d.pagina == 1 then
			if i == M.OSB_MAPPA then local T = X.mfd and X.mfd.MAPPE or {}; d.mappa = (d.mappa + 1) % (#T + 1); dice("MAP " .. (T[d.mappa] or "OFF")); return end
			if i == M.OSB_OVLY then d.ovm = not d.ovm; return end
			if d.ovm then local k = quale(M.OSB_OV); if k then d.ov[k] = not d.ov[k]; dice((X.mfd and X.mfd.OVERLAY[k][2] or "OVERLAY") .. (d.ov[k] and " ON" or " OFF")) end; return end      -- il menu ha la precedenza sulle frecce, come sulla mappa
		end
		if d.pagina <= 2 then if i == M.OSB_SU then d.scorri(-1) elseif i == M.OSB_GIU then d.scorri(1) end; return end
		if d.pagina == 3 then                                       -- PROGRAMS: riga a sinistra, colonna sopra, + e - sotto le righe
			local r = quale(M.OSB_PROG.righe); if r then d.campo = (r - 1) * 4 + (d.campo - 1) % 4 + 1; return end
			local c = quale(M.OSB_PROG.colonne); if c then d.campo = math.floor((d.campo - 1) / 4) * 4 + c; return end
			if i == M.OSB_PROG.piu then return modifica(1) elseif i == M.OSB_PROG.meno then return modifica(-1) end
		elseif d.pagina == 4 then                                   -- ECM: un tasto per banda, quattro per lato
			local b = quale(M.OSB_BANDE); if b then return banda(b) end
			if i == M.OSB_ESCA then return d.esca_tasto() end
		end
	end

	-- ------------------------------------------------------------ tasti da tastiera del profilo DSO (genera_mod.py)
	d.K = {
		[10234] = function() d.pagina = d.pagina % M.NPAG + 1; dice(({ "PAGE TEWS", "PAGE LIST", "PAGE PROGRAMS", "PAGE ECM" })[d.pagina]) end,      -- 10234: numero libero (10201 e' gia' lo SLAVE del TGP dell'OSO)
		[10231] = function() if d.pagina == 3 then d.campo = d.campo % 16 + 1 end end,      -- PROGRAMS: voce (cella) successiva
		[10232] = function() modifica(1) end,                                               -- PROGRAMS: valore +
		[10233] = function() modifica(-1) end,                                              -- PROGRAMS: valore -
		[10203] = function() d.lancia(d.prog) end,
		[10204] = function() d.auto = not d.auto; dice("EXCM AUTO " .. (d.auto and "ON" or "OFF")) end,
		[10205] = function() for i, n in ipairs(M.ORDINE) do if n == d.prog then d.prog = M.ORDINE[i % #M.ORDINE + 1]; break end end; dice("EXCM PROGRAM " .. d.prog) end,
		[10206] = function() if not d.ecm_on() then return dice "ECM PWR OFF" end; d.jam = not d.jam; dice("ECM JAM " .. (d.jam and "ENABLED" or "STANDBY")) end,
		[10207] = function() d.esca_tasto() end,
		[10208] = function() d.taglia() end,
		[10241] = function() d.scorri(1) end, [10242] = function() d.scorri(-1) end,      -- minaccia successiva, precedente
		[10209] = function() d.audio = not d.audio; dice("RFS AUDIO " .. (d.audio and "ON" or "OFF")) end,
	}
	for i = 0, 9 do d.K[10243 + i] = function() d.scrivi(("%d"):format(i)) end end; d.K[10253], d.K[10254], d.K[10235] = function() d.scrivi "." end, function() d.scrivi "BKSP" end, function() d.scrivi "ENTR" end
	for i, k in ipairs(M.IKB) do su(1911 + i, function() d.scrivi(k) end) end
	function d.comando(c, x) local f = d.K[c]; if f then f(); return true end end      -- NIENTE controllo sul valore: come gli altri tasti del progetto. DCS manda i tasti del profilo con valore 0 se la riga non ha value_down, e il tasto veniva buttato via in silenzio

	-- ------------------------------------------------------------ minacce: dal ricevitore radar di DCS (azimut, stato 1 ricerca / 2 aggancio / 3 lancio, potenza)
	local function sinistra(az) local a = (az + math.pi) % (2 * math.pi) - math.pi; return a < 0 end
	function d.leggi()
		local l = {}
		for _, q in ipairs(amb.emettitori()) do
			local sx = sinistra(q.az)
			if (sx and d.rfs_l or not sx and d.rfs_r) then l[#l + 1] = { az = q.az, stato = q.stato, pot = q.pot or 0, sx = sx } end
		end
		table.sort(l, function(a, b) if a.stato ~= b.stato then return a.stato > b.stato end; return (a.pot or 0) > (b.pot or 0) end)
		return l
	end
	function d.lancio()      -- avviso di lancio: solo col TWS acceso, come la spia MSL LAUNCH
		if not tws() then return false end
		for _, q in ipairs(d.minacce) do if q.stato >= 3 then return true end end
		return false
	end
	-- quanto il disturbo copre una minaccia, dalle bande del suo radar (TIPI.bande) e da quelle accese: 2 tutte, 1 solo una parte, 0 nessuna, nil banda sconosciuta. Secondo valore: bande spente che servirebbero
	function d.copre(p) local b = p.chi and TIPI.bande(p.chi); if not b then return nil, {} end; local si, no = 0, {}; for _, i in ipairs(b) do if d.bande[i] then si = si + 1 else no[#no + 1] = i end end; return #no == 0 and 2 or si > 0 and 1 or 0, no end
	function d.agganciati() for _, q in ipairs(d.minacce) do if q.stato >= 2 then return true end end; return false end

	-- ------------------------------------------------------------ TEWS: piste e stima della posizione SAM per triangolazione passiva (SCELTA NOSTRA, vedi M.TW_* e dso_lavoro/RICERCA_DSO.md)
	-- Ogni emettitore e' seguito nel tempo per azimut vicino. A ogni passo abbastanza lungo si aggiunge un rilevamento: una retta (dall'aereo, lungo l'azimut assoluto).
	-- La posizione e' l'intersezione ai minimi quadrati delle rette (bearing-only). L'incertezza = sigma^2 * A^-1, con sigma stretto dall'energia ricevuta: piu' energia e base piu' lunga = ellisse piu' piccola.
	local function traccia(dt)
		TRK.t = TRK.t + dt; local now = TRK.t
		local cur = {}
		if rfs() then for _, q in ipairs(amb.emettitori()) do local sx = sinistra(q.az); if (sx and d.rfs_l or not sx and d.rfs_r) then cur[#cur + 1] = { az = q.az, stato = q.stato, pot = q.pot or 0, sx = sx, tipo = q.tipo, gen = q.gen, id = q.id } end end end
		local usata = {}
		for _, q in ipairs(cur) do
			local b = S.hdg + q.az      -- rilevamento assoluto (bussola, nord verso est)
			local best, bd
			if q.id then for i, p in ipairs(TRK.l) do if not usata[i] and p.id == q.id then best = i end end end      -- stesso numero di emettitore dato da DCS: e' lui, anche se un altro sta sulla stessa direzione
			if not best then for i, p in ipairs(TRK.l) do if not usata[i] and not (p.id and q.id) then local dd = math.abs(((b - p.b + math.pi) % (2 * math.pi)) - math.pi); if dd < M.TW_AZ and (not bd or dd < bd) then best, bd = i, dd end end end end
			local p = best and TRK.l[best]
			if not p then p = { A11 = 0, A12 = 0, A22 = 0, C1 = 0, C2 = 0, E = 0, obs = 0, base = 0 }; TRK.l[#TRK.l + 1] = p; best = #TRK.l end
			usata[best] = true
			p.az, p.b, p.pot, p.stato, p.sx, p.vista = q.az, b, q.pot, q.stato, q.sx, now
			p.id = q.id or p.id; if q.tipo ~= p.tipo or not p.chi then p.tipo, p.chi = q.tipo, TIPI.trova(q.tipo, q.gen) end      -- chi = { codice, nome, categoria }
			if not p.ox or (S.x - p.ox) ^ 2 + (S.z - p.oz) ^ 2 >= M.TW_PASSO ^ 2 then      -- accumula un rilevamento solo se l'aereo si e' spostato abbastanza
				local w = math.max(.05, p.pot); local n1, n2 = -math.sin(b), math.cos(b); local d0 = n1 * S.x + n2 * S.z
				p.A11 = p.A11 + w * n1 * n1; p.A12 = p.A12 + w * n1 * n2; p.A22 = p.A22 + w * n2 * n2
				p.C1 = p.C1 + w * n1 * d0; p.C2 = p.C2 + w * n2 * d0; p.E = p.E + w; p.obs = p.obs + 1
				if not p.x0 then p.x0, p.z0 = S.x, S.z end; p.ox, p.oz = S.x, S.z
				p.base = math.max(p.base, math.sqrt((S.x - p.x0) ^ 2 + (S.z - p.z0) ^ 2))
			end
			local det = p.A11 * p.A22 - p.A12 * p.A12
			if p.obs >= 2 and p.base >= M.TW_BASE and math.abs(det) > 1e-6 then
				local mx = (p.A22 * p.C1 - p.A12 * p.C2) / det; local mz = (p.A11 * p.C2 - p.A12 * p.C1) / det
				local sig = M.TW_SIGMA / math.sqrt(1 + p.E / M.TW_E0); local s2 = sig * sig
				local c11, c22, c12 = s2 * p.A22 / det, s2 * p.A11 / det, -s2 * p.A12 / det
				local bM = math.atan2(mz - S.z, mx - S.x)                                   -- direzione aereo->SAM
				local ur1, ur2 = math.cos(bM), math.sin(bM); local ut1, ut2 = -math.sin(bM), math.cos(bM)
				p.sr = math.sqrt(math.max(0, ur1 * ur1 * c11 + 2 * ur1 * ur2 * c12 + ur2 * ur2 * c22))      -- incertezza radiale (distanza)
				p.st = math.sqrt(math.max(0, ut1 * ut1 * c11 + 2 * ut1 * ut2 * c12 + ut2 * ut2 * c22))      -- incertezza tangenziale (direzione)
				p.mx, p.mz, p.rng, p.brg, p.ok = mx, mz, math.sqrt((mx - S.x) ^ 2 + (mz - S.z) ^ 2), bM, true
			else p.ok = false end
		end
		for i = #TRK.l, 1, -1 do if now - (TRK.l[i].vista or 0) > 3 then table.remove(TRK.l, i) end end
		table.sort(TRK.l, function(a, b) if a.stato ~= b.stato then return (a.stato or 0) > (b.stato or 0) end; return (a.pot or 0) > (b.pot or 0) end)
	end
	d.piste = function() return TRK.l end
	local scelta, riga_mia = nil, 0
	local function scegli(i) scelta, d.prty = TRK.l[i], i; riga_mia = i; dice(("TARGET %d %s %s"):format(i, scelta.chi[1], scelta.chi[2])) end
	function d.scorri(dir)      -- frecce: dalla minaccia seguita alla prossima, in tondo
		if d.pagina > 2 then return end; local n = math.min(M.NTW, #TRK.l); if n == 0 then return dice "TARGET: NO EMITTERS" end
		scegli(((TRK.l[d.prty] and d.prty or 1) - 1 + dir) % n + 1)
	end
	-- cursore: vale su TEWS (scopo ed elenco) e su LIST (elenco)
	local function limita(x, a, b) return math.max(a, math.min(b, x)) end
	function d.muovi_cursore(dx, dy)
		local c = d.cur; if d.pagina > 3 or dx == 0 and dy == 0 then return end
		c.x, c.y, c.t = limita(c.x + dx, -M.CUR.X, M.CUR.X), limita(c.y + dy, M.CUR.GIU, M.CUR.SU), M.CUR.RESTA; D("DS_CX", c.x); D("DS_CY", c.y); D("DS_CON", 1)
	end
	local function dove(p)      -- posizione della pista sullo scopo, pollici dal centro, e azimut dal muso
		local r = M.SCOPE.r; local a, f
		if p.ok then a, f = p.brg - S.hdg, math.min(1, p.rng / (M.PORTATE[d.portata] * 1852)) else a, f = p.az, math.max(.12, 1 - math.min(1, p.pot or 0)) end      -- senza stima: solo direzione, il raggio viene dall'intensita' (piu' forte = piu' vicino)
		return r * f * math.sin(a), r * f * math.cos(a), a, f
	end
	function d.punta()      -- SELEZIONA del cursore: la riga dell'elenco o il simbolo piu' vicino; un punto vuoto dello scopo torna ad AUTO
		if d.pagina > 3 then return end; local c, n = d.cur, math.min(M.NTW, #TRK.l)
		if c.t <= 0 then c.t = M.CUR.RESTA; D("DS_CX", c.x); D("DS_CY", c.y); D("DS_CON", 1); return end      -- cursore nascosto: il primo tocco lo mostra soltanto
		c.t = M.CUR.RESTA
		if d.pagina == 3 then                         -- PROGRAMS: titolo = colonna, lettera = programma, numero = casella, + e - cambiano il valore
			local function y(k) return 2.97 - (k - (k < 27 and 19 or 27)) * 6.9 * .86 / 7 end; local col, riga      -- posizione dei tasti, come in pagina_righe.lua
			if c.x < -3.85 then for i, k in ipairs { M.OSB_PROG.piu, M.OSB_PROG.meno } do if math.abs(c.y - y(k)) < .3 then return modifica(i == 1 and 1 or -1) end end end
			if c.x > .55 then return end                  -- sagoma dell'aereo: niente da scegliere
			for i, k in ipairs(M.OSB_PROG.colonne) do if math.abs(c.x - (k - 5) * 9.2 * .88 / 8) < .5 then col = i end end; for i, k in ipairs(M.OSB_PROG.righe) do if math.abs(c.y - y(k)) < .35 then riga = i end end
			local r0, c0 = math.floor((d.campo - 1) / 4) + 1, (d.campo - 1) % 4 + 1
			if riga then d.campo = (riga - 1) * 4 + (col or c0) elseif col and c.y > 2.5 then d.campo = (r0 - 1) * 4 + col end; return
		end
		local g = M.TAB[d.pagina]
		if c.x >= g.x then local i = math.floor((g.y - c.y) / g.passo + 1.5); if i >= 1 and i <= n then scegli(i) end; return end
		if d.pagina ~= 1 then return end
		local best, bd; for i = 1, n do local x, y = dove(TRK.l[i]); local q = math.sqrt((M.SCOPE.cx + x - c.x) ^ 2 + (M.SCOPE.cy + y - c.y) ^ 2); if q <= M.CUR.PRESA and (not bd or q < bd) then best, bd = i, q end end
		if best then scegli(best) else scelta, d.prty, riga_mia = nil, 0, 0; dice "PRIORITY AUTO" end
	end

	-- ------------------------------------------------------------ ciclo
	d.t_dis = 0; local zeri = {}
	function d.passo(dt)
		d.t_msg = math.max(0, d.t_msg - dt)
		if d.scritto ~= "" then d.t_scr = d.t_scr - dt; if d.t_scr <= 0 or d.pagina ~= 3 or dove_scr ~= d.campo then d.conferma() end end
		d.minacce = rfs() and d.leggi() or {}
		-- minaccia scelta: si segue la PISTA, non il numero, perche' l'elenco si riordina. d.prty (sincronizzato fra i posti) e' la sua riga; se lo cambia qualcun altro vale quella riga
		if d.prty ~= riga_mia then scelta = TRK.l[d.prty] end
		traccia(dt)      -- piste e stima SAM del TEWS
		d.prty = 0; for i, p in ipairs(TRK.l) do if p == scelta and i <= M.NTW then d.prty = i end end; if d.prty == 0 then scelta = nil end; riga_mia = d.prty
		d.cur.t = math.max(0, d.cur.t - dt); if d.cur.t <= 0 then D("DS_CON", 0) end
		-- cartucce a bordo secondo DCS: si leggono all'inizio (le sceglie la missione) e quando cambiano (riarmo). Uno zero all'inizio si crede solo dopo 5 letture (5 s) e solo dal posto del pilota: il dispositivo potrebbe non essere pronto, o non rispondere nella cabina di un altro giocatore
		d.t_conta = (d.t_conta or 0) - dt; if e.conta_cm and d.t_conta <= 0 and #d.coda == 0 then d.t_conta = 1
			for _, k in ipairs { "chaff", "flare" } do local n = e.conta_cm(k); if n and n ~= contate[k] and (contate[k] or n > 0) then d[k] = n; contate[k] = n; d.pieno[k] = n elseif n == 0 and not contate[k] and e.posto and e.posto() == 0 then zeri[k] = (zeri[k] or 0) + 1; if zeri[k] >= 5 then d[k], contate[k], d.pieno[k] = 0, 0, 0 end end end end
		-- coda delle raffiche
		if #d.coda > 0 and d.lato == "OFF" then d.coda = {}; dice "EXCM: LEFT AND RIGHT OFF" end      -- spenti tutti e due a meta' lancio: si ferma
		if #d.coda > 0 then
			d.t_coda = d.t_coda - dt
			if d.t_coda <= 0 then
				local q = table.remove(d.coda, 1); d.t_coda = d.dt_coda
				local io = X.esegue(2); local function fuori(che, n) return io and butta(che, n) or not io and n or 0 end      -- le altre cabine contano soltanto
				if q.chaff > 0 and d.chaff > 0 then d.chaff = d.chaff - fuori("chaff", math.min(q.chaff, d.chaff)) end
				if q.flare > 0 and d.flare > 0 then d.flare = d.flare - fuori("flare", math.min(q.flare, d.flare)) end
				if io and e.conta_cm then d.chaff = e.conta_cm("chaff") or d.chaff; d.flare = e.conta_cm("flare") or d.flare; contate.chaff, contate.flare = d.chaff, d.flare end      -- in volo comanda il conteggio di DCS, non il nostro
				if d.chaff <= 0 and d.flare <= 0 then d.coda = {}; dice "EXCM: EMPTY" end
			end
		end
		-- EXCM AUTO: una sola volta per allarme, poi una pausa
		d.t_auto = math.max(0, d.t_auto - dt)
		if d.auto and d.armato() and d.t_auto <= 0 and #d.coda == 0 and d.lancio() and X.esegue(2) then
			local function fa() d.lancia(d.prog, "AUTO"); d.t_auto = M.PAUSA; if d.decoy_on() and d.esca.stato == "STOWED" and not S.terra and d.esca.n > 0 then d.stendi() end end
			if X.link then X.link.locale(10203, 1, "fa", fa) else fa() end end      -- alle altre cabine arriva come il tasto di lancio
		-- esca trainata: si stende in M.STESA secondi; senza alimentazione il cavo resta fuori ma l'esca non conta piu'
		local q = d.esca
		if q.stato == "DEPLOYING" then q.t = math.max(0, q.t - dt); if q.t <= 0 then q.stato = "OUT"; dice "DECOY DEPLOYED" end end
		if q.stato == "RETRACTING" then q.t = math.max(0, q.t - dt); if q.t <= 0 then q.stato = "STOWED"; dice "DECOY STOWED" end end
		if (q.stato == "DEPLOYING" or q.stato == "OUT") and d.configurato() then d.rientra(true) end
		-- colpita da un missile: lo dice il modello di volo (contatore B1BFM_ESCA_KO). Va tagliata con DECOY SEVER prima di stenderne un'altra
		local ko = e.fm and tonumber(e.fm "ESCA_KO") or 0; if ko > (ko_visti or ko) and q.stato ~= "STOWED" and q.stato ~= "DESTROYED" then q.stato, q.t = "DESTROYED", 0; dice "DECOY DESTROYED - SEVER" end; ko_visti = ko
		-- l'origine dell'aereo, che i missili inseguono, sta sull'esca solo quando e' tutta fuori, intera e alimentata (avionica.lua)
		d.protegge = q.stato == "OUT" and d.decoy_on() and not S.terra
		local si = d.protegge and lancio_vero() or false; if si ~= (d.eco or false) then d.eco = si; if si then dice "DECOY ACTIVE" end end      -- solo la scritta: un missile in volo e l'esca che lo tira
		d.manda_esca()
		-- disturbatore: acceso solo quando serve (regola vera), con almeno una banda scelta e senza guasto
		local bande = false; for _, b in ipairs(d.bande) do if b then bande = true end end
		local vuole = d.jam and bande and not guasto() and d.agganciati()
		if vuole ~= d.trasmette then d.trasmette = vuole
			if not X.esegue(2) then elseif dcs.disturbo then e.esegui(dcs.disturbo, 1) elseif not d.detto_j then d.detto_j = true; if e.nota then e.nota "DSO: numero del comando ECM di DCS non misurato (comandi_dcs.lua)" end end
			dice(vuole and "ECM TRANSMITTING" or "ECM QUIET") end
		-- la pagina si rifa' cinque volte al secondo: piu' spesso non si vedrebbe e costerebbe stringhe a ogni fotogramma
		d.t_dis = d.t_dis - dt; if d.t_dis <= 0 then d.t_dis = .2; d.disegna() end
	end

	-- ------------------------------------------------------------ schermo alto sinistro del DSO (R_DSO_MFD_1): MFD a quattro pagine (pagina_righe.lua le sceglie con DS_PAG)
	-- Colori delle scritte (parametri _C): 1 verde normale, 2 giallo attenzione, 3 rosso allarme, 4 grigio spento
	local STATO = { "SEARCH", "TRACK", "LAUNCH" }
	local function gradi(a) local g = math.floor((a - (S.decl or 0)) * 180 / math.pi + .5) % 360; return ("%03d"):format(g == 0 and 360 or g) end      -- gradi bussola MAGNETICI (vero - declinazione), come la carta accanto
	local function livello(q) return math.min(3, math.max(1, math.floor(q.stato or 1))) end
	local function miglia(m) return math.floor(m / 1852 + .5) end
	local lampo = 0
	function d.disegna()
		local rf = rfs(); local acceso = rf or d.ecm_on() or d.exp_on(); local pg = acceso and d.pagina or 0
		D("DS_PAG", pg)      -- 0 = schermo spento: nessuna pagina
		if pg == 0 then return end
		do local t, q = X.mfd and X.mfd.TW, false; for i = 1, #M.OSB_OV do q = q or d.ov[i]; D("DS_OV" .. i, d.ov[i] and 1 or 0) end      -- carta e overlay sotto lo scopo: li disegna mfd.lua (prefisso TW_)
			if t and t.mappa ~= math.min(d.mappa, #X.mfd.MAPPE) then t.vista = true end      -- carta cambiata mentre lo scopo non si vedeva: un giro in piu' per non lasciare quella vecchia
			if t then t.mappa, t.sc, t.attivo = math.min(d.mappa, #X.mfd.MAPPE), d.portata + 2, d.pagina == 1 and (d.mappa > 0 or q); for i, o in ipairs(X.mfd.OVERLAY) do if t.ov[o[2]] ~= d.ov[i] then t.vista = true end; t.ov[o[2]] = d.ov[i] end end
			D("DS_MPN", d.mappa > 0 and X.mfd and X.mfd.MAPPE[d.mappa] or "NO MAP"); D("DS_MPA", d.mappa > 0 and 1 or 0); D("DS_OVM", d.ovm and 1 or 0) end
		local msg = d.t_msg > 0 and d.msg or ""; D("DS_MSG", msg); D("DS_MSGC", (msg:find(":", 1, true) or msg:find("PWR OFF", 1, true)) and 2 or 1)      -- i rifiuti di dice() hanno i due punti o PWR OFF: in giallo
		D("DS_LAN", d.lancio() and 1 or 0); lampo = (lampo + 1) % 3; D("DS_LMP", lampo < 2 and 1 or 0)      -- lampeggio dei simboli in LAUNCH: due giri acceso, uno spento (.4 e .2 s)

		-- ---- striscia di stato, su tutte le pagine
		local function z(k, t, c) D("DS_Z" .. k, t); D("DS_Z" .. k .. "_C", c) end
		local exp = d.exp_on(); local function scorta(n, pieno) return (not exp or pieno <= 0) and 4 or n <= 0 and 3 or n <= pieno * M.BASSO and 2 or 1 end
		z("P", d.prog .. (d.auto and " AUTO" or " MAN") .. (({ LEFT = " L", RIGHT = " R", OFF = " --" })[d.lato] or ""), exp and 1 or 4)
		z("A", not exp and "PWR OFF" or d.armato() and "ARM" or "SAFE", not exp and 4 or d.armato() and 2 or 1)
		z("C", ("%d"):format(d.chaff), scorta(d.chaff, d.pieno.chaff)); z("F", ("%d"):format(d.flare), scorta(d.flare, d.pieno.flare))
		local q = d.esca; z("D", ("%d %s"):format(q.n, not d.decoy_on() and "PWR OFF" or q.n <= 0 and "NONE LEFT" or d.eco and "ACTIVE" or q.stato), not d.decoy_on() and 4 or (q.n <= 0 or q.stato == "DESTROYED") and 3 or q.stato == "STOWED" and 1 or 2)
		local rotto = guasto(); z("E", not d.ecm_on() and "PWR OFF" or rotto and "FAULT" or (d.trasmette and "XMIT" or d.jam and "ENBL" or "STBY") .. (" ERP %d"):format(d.erp), not d.ecm_on() and 4 or rotto and 3 or d.trasmette and 2 or 1)
		z("R", not rf and "OFF" or d.rfs_l and d.rfs_r and "ON" or d.rfs_l and "L ONLY" or d.rfs_r and "R ONLY" or "L+R OFF", rf and d.rfs_l and d.rfs_r and 1 or 2)

		-- ---- minacce: le stesse piste, con lo stesso numero, su TEWS e LIST
		local sc = M.SCOPE; local rngm = M.PORTATE[d.portata] * 1852; local k = sc.r / rngm      -- pollici per metro
		local seg = rf and #TRK.l > 0 and (TRK.l[d.prty] and d.prty or 1) or 0                    -- minaccia seguita: quella di PRTY, altrimenti la prima (la piu' pericolosa)
		for i = 1, M.NTW do
			local p = rf and TRK.l[i] or nil; local n, r = ("DS_TW%d"):format(i), ("DS_R%d"):format(i)
			local on, pri = p and livello(p) or 0, i == seg and 1 or 0
			D(n .. "_ON", on); D(r .. "_ON", on); local chi = p and p.chi; D(n .. "_CAT", chi and chi[3] or 0); D(r .. "_CAT", chi and chi[3] or 0); D(r .. "T", chi and chi[1] or ""); D(r .. "N", chi and chi[2] or ""); D(r .. "K", chi and TIPI.sigla(chi) or ""); local dy = chi and TIPI.DY[chi[3]] or 0; D(n .. "_DY", dy); D(r .. "_DY", dy) D(n .. "_PRI", pri); D(r .. "_PRI", pri)
			if p then
				local px, py, azrel = dove(p); local loc = p.ok and 1 or 0; D(n .. "_X", px); D(n .. "_Y", py)      -- dal centro dello scopo; senza stima la pagina disegna la linea di direzione
				D(n .. "_EL", loc == 1 and math.max(p.st, p.sr) * k > .20 and 1 or 0)      -- ellisse solo se e' piu' grande del simbolo: sotto coprirebbe la sigla
				D(n .. "_T", TIPI.sigla(chi)); D(n .. "_LOC", loc); D(n .. "_RA", loc == 1 and azrel or 0)
				D(n .. "_JA", azrel); D(n .. "_JM", d.trasmette and p.stato >= 2 and (d.copre(p) or 0) > 0 and 1 or 0)      -- fascio di disturbo: solo mentre si trasmette, verso chi aggancia, se una sua banda e' accesa
				D(n .. "_ET", loc == 1 and math.min(sc.r, math.max(.05, p.st * k)) or 0)      -- semiasse tangenziale (direzione)
				D(n .. "_ER", loc == 1 and math.min(sc.r, math.max(.05, p.sr * k)) or 0)      -- semiasse radiale (distanza)
				local rel = (azrel + math.pi) % (2 * math.pi) - math.pi; local g = math.floor(math.abs(rel) * 180 / math.pi + .5)
				D(r .. "A", ("%d"):format(i)); D(r .. "B", STATO[on]); D(r .. "C", gradi(S.hdg + azrel)); D(r .. "D", ("%s %03d"):format(rel < 0 and "L" or "R", g)); D(r .. "E", loc == 1 and ("%d"):format(miglia(p.rng)) or "---")
				D(r .. "_S", math.max(.03, math.min(1, p.pot or 0)))
			else
				for _, s in ipairs { "_X", "_Y", "_EL", "_LOC", "_RA", "_ET", "_ER", "_JA", "_JM" } do D(n .. s, 0) end; D(n .. "_T", ""); D(r .. "_S", 0)
				for _, s in ipairs { "A", "B", "C", "D", "E" } do D(r .. s, "") end
			end
		end
		do local c = d.cur; D("DS_CX", c.x); D("DS_CY", c.y); local x, y = c.x - sc.cx, c.y - sc.cy; local q = math.sqrt(x * x + y * y); D("DS_CT", c.t > 0 and pg == 1 and q <= sc.r and ("CUR %s/%d"):format(gradi(S.hdg + math.atan2(x, y)), miglia(q / k)) or "") end      -- direzione e distanza del cursore
		D("DS_VUO", not rf and "RFS OFF" or seg == 0 and "NO EMITTERS" or "")
		D("DS_HDG", "HDG " .. gradi(S.hdg)); for i = 1, 3 do D("DS_RG" .. i, ("%.0f"):format(M.PORTATE[d.portata] * i / 3)) end
		local p = TRK.l[seg]
		D("DS_TWP", p and ("PRIORITY %d   %s"):format(seg, seg == d.prty and "MANUAL" or "AUTO") or ""); D("DS_TWC", p and livello(p) or 0); D("DS_TWS", p and STATO[livello(p)] or ""); D("DS_TWN", p and (p.chi[1] .. "  " .. p.chi[2]) or "")
		D("DS_TWB", p and "BRG " .. gradi(p.ok and p.brg or S.hdg + p.az) or "")
		D("DS_TWR", not p and "" or p.ok and ("EST RANGE %d NM  +-%d"):format(miglia(p.rng), math.max(1, miglia(math.max(p.sr, p.st)))) or "BEARING ONLY - LOCATING")

		-- ---- pagina 3 PROGRAMS: preset modificabili (il lancio usa d.prog_cfg)
		local att = 0
		for r = 1, 4 do local n = M.ORDINE[r]; local c = d.prog_cfg[n]; if n == d.prog then att = r end
			D(("DS_PG%dC"):format(r), ("%d"):format(c.chaff)); D(("DS_PG%dF"):format(r), ("%d"):format(c.flare)); D(("DS_PG%dN"):format(r), ("%d"):format(c.n)); D(("DS_PG%dI"):format(r), ("%.1f"):format(c.dt)) end
		if d.scritto ~= "" then D(("DS_PG%d%s"):format(math.floor((dove_scr - 1) / 4) + 1, ({ "C", "F", "N", "I" })[(dove_scr - 1) % 4 + 1]), d.scritto .. "_") end      -- numero che si sta scrivendo
		D("DS_PGACT", att); D("DS_PGSEL", pg == 3 and d.campo or 0); D("DS_PGCOL", (d.campo - 1) % 4 + 1)
		do local n = M.ORDINE[math.floor((d.campo - 1) / 4) + 1]; local c = d.prog_cfg[n]      -- che cosa esce in tutto dal programma che si sta modificando
			D("DS_PGT", ("PROGRAM %s:  %d CHAFF  %d FLARE  IN %.1f S"):format(n, c.chaff * c.n, c.flare * c.n, (c.n - 1) * c.dt))
			-- linea del tempo: chaff sopra, flare sotto, altezza = quante per raffica; grigie quelle gia' uscite nel lancio in corso
			local uscite = #d.coda > 0 and n == d.prog and c.n - #d.coda or 0
			local function h(x) return x > 0 and .2 + x / 10 or 0 end; D("DS_TKC", h(c.chaff)); D("DS_TKF", h(c.flare))
			for i = 1, M.TACCHE do D(("DS_TK%d_ON"):format(i), i > c.n and 0 or i <= uscite and 2 or 1); D(("DS_TK%d_X"):format(i), M.LINEA.x + (c.n > 1 and M.LINEA.w * math.min(1, (i - 1) / (c.n - 1)) or 0)) end end
		-- sagoma dell'aereo: stato vero dei sistemi difensivi
		do local sc_, sf = scorta(d.chaff, d.pieno.chaff), scorta(d.flare, d.pieno.flare); local peggio = not exp and 4 or sc_ == 4 and sf or sf == 4 and sc_ or math.max(sc_, sf)
			for k_, l in pairs { L = "LEFT", R = "RIGHT" } do local on = d.lato_on(l); D("DS_DP" .. k_, on and peggio or 4); D("DS_DF" .. k_, on and #d.coda > 0 and 1 or 0) end
			D("DS_GC", math.max(0, math.min(1, d.chaff / math.max(1, d.pieno.chaff)))); D("DS_GF", math.max(0, math.min(1, d.flare / math.max(1, d.pieno.flare))))
			local c = d.prog_cfg[d.prog]; local giri; for _, q_ in ipairs { { d.chaff, c.chaff }, { d.flare, c.flare } } do if q_[2] > 0 then giri = math.min(giri or 1e9, math.floor(q_[1] / (q_[2] * c.n))) end end      -- quante volte intere si puo' ancora lanciare il programma attivo
			D("DS_RUT", "PROGRAM " .. d.prog); D("DS_RUN", giri and ("%d RUNS"):format(giri) or "EMPTY"); D("DS_RUN_C", not exp and 4 or (giri or 0) == 0 and 3 or giri <= 2 and 2 or 1)
			D("DS_RFL", rf and d.rfs_l and 1 or 4); D("DS_RFR", rf and d.rfs_r and 1 or 4); D("DS_TWL", not tws() and 4 or d.lancio() and 3 or 1); D("DS_TX", d.trasmette and 1 or 0)
			for i, q_ in ipairs { { d.exp_on(), 1 }, { d.ecm_on(), 1 }, { tws(), 1 }, { d.decoy_on(), 1 }, { v(1533, 1) > .5, 1 } } do D("DS_PW" .. i, q_[1] and "ON" or "OFF"); D("DS_PW" .. i .. "_C", q_[1] and 1 or 4) end
			local f = q.stato == "DEPLOYING" and 1 - q.t / M.STESA or q.stato == "RETRACTING" and q.t / M.RIENTRO or q.stato == "OUT" and 1 or 0; D("DS_CB", math.max(0, math.min(1, f))); D("DS_CBN", q.stato ~= "STOWED" and 1 or 0)
			for i = 1, M.ESCHE do local usate = M.ESCHE - q.n; D("DS_ED" .. i, i <= usate and 0 or not d.decoy_on() and 4 or i == usate + 1 and q.stato ~= "STOWED" and 2 or 1) end
			D("DS_DCT", not d.decoy_on() and "PWR OFF" or q.n <= 0 and "NONE LEFT" or d.eco and "ACTIVE" or q.stato); local w = e.fm and tonumber(e.fm "FRECCIA") or 25; D("DS_SW", w * math.pi / 180) end

		-- ---- pagina 4 ECM: bande reali, potenza divisa fra le bande accese
		local non = 0; for i = 1, 8 do if d.bande[i] then non = non + 1 end end
		local quota = non > 0 and math.floor(100 / non + .5) or 0
		for i = 1, 8 do local b = ("DS_EC%d"):format(i); local su = d.bande[i]; local tx = su and d.trasmette
			D(b .. "_ON", su and 1 or 0); D(b .. "_C", tx and 2 or su and 1 or 4); D(b .. "_P", tx and ("XMIT %d%%"):format(quota) or su and "SELECTED" or "OFF") end
		-- tasto dell'esca: il nome dice che cosa fara' il tasto. Grigio = adesso verrebbe rifiutato (stesse condizioni di d.stendi e d.rientra), giallo = esca fuori
		local fuori = q.stato == "DEPLOYING" or q.stato == "OUT"
		D("DS_DK", fuori and "DECOY IN" or "DECOY OUT"); D("DS_DK_C", (not d.decoy_on() or q.n <= 0 or q.stato == "DESTROYED" or q.stato == "STOWED" and (S.terra or d.configurato())) and 4 or fuori and 2 or 1)
		D("DS_ECJ", not d.ecm_on() and "PWR OFF" or rotto and "FAULT" or non == 0 and "NO BAND SELECTED" or d.trasmette and "TRANSMITTING" or d.jam and "ENABLED" or "STANDBY")
		local db = non > 1 and -10 * math.log(non) / math.log(10) or 0      -- quota per banda in dB rispetto a una sola banda
		D("DS_ES1", ("%d BAND%s  %d%%  %+.0f DB"):format(non, non == 1 and "" or "S", quota, db)); D("DS_ES2", ("ERP %d"):format(d.erp))
		-- spettro: livello di ogni banda = quota di potenza e ERP, in dB sotto il massimo (una banda sola a ERP 5). Sopra ogni colonna il radar piu' pericoloso che lavora li'
		local tacche = non > 0 and not rotto and math.max(1, math.floor(M.TACCHE_ECM + (db + 10 * math.log(d.erp / M.ERP_MAX) / math.log(10)) / 2 + .5)) or 0
		local sopra, scoperte, senza = {}, {}, 0
		if rf then for i = 1, math.min(M.NTW, #TRK.l) do local p = TRK.l[i]; local b = TIPI.bande(p.chi); for _, k_ in ipairs(b or {}) do sopra[k_] = sopra[k_] or {}; table.insert(sopra[k_], p) end
			local quanto, no = d.copre(p); if not b then senza = senza + 1 elseif quanto < 2 then scoperte[#scoperte + 1] = ("%s  BAND %s"):format(p.chi[1], table.concat(no, "+")) end end end
		for i = 1, 8 do local n, s = "DS_B" .. i, sopra[i]; local p = s and s[1]; local su = d.bande[i]; D(n .. "_H", su and tacche or 0); D(n .. "_ON", p and livello(p) or 0); D(n .. "_CAT", p and p.chi[3] or 0); D(n .. "_DY", p and TIPI.DY[p.chi[3]] or 0)
			D(n .. "T", p and TIPI.sigla(p.chi) or ""); D(n .. "N", s and #s > 1 and "+" .. #s - 1 or ""); D(n .. "_B", p and not su and 3 or su and 1 or 4) end
		local nt = rf and #TRK.l or 0; D("DS_NCT", not rf and "RFS OFF" or nt == 0 and "NO EMITTERS" or #scoperte > 0 and "NOT COVERED" or senza < nt and "ALL COVERED" or "BAND UNKNOWN"); D("DS_NCC", nt == 0 and 4 or #scoperte > 0 and 2 or senza < nt and 1 or 4)
		D("DS_NC1", scoperte[1] or senza > 0 and ("%d WITHOUT BAND DATA"):format(senza) or ""); D("DS_NC2", #scoperte > 2 and ("+%d MORE"):format(#scoperte - 1) or scoperte[2] or scoperte[1] and senza > 0 and ("%d WITHOUT BAND DATA"):format(senza) or "")
		-- calore dei disturbatori (minori.lua): pieno = guasto finche' non si raffredda
		local m, pompa = mi(), v(1533, 1) > .5; local h = m and m.scalda and m.scalda() or 0; D("DS_HT", math.max(0, math.min(1, h))); D("DS_HTC", h >= 1 and 3 or h > .5 and 2 or 1); D("DS_HTP", pompa and "COOL PUMP ON" or "COOL PUMP OFF"); D("DS_HTPC", pompa and 1 or 2)
	end
	return d
end
return M
