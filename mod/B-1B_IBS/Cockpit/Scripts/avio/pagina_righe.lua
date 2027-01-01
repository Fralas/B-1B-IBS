-- Schermo alto sinistro del DSO (R_DSO_MFD_1), 9,2 x 6,9 pollici: MFD difensivo a QUATTRO pagine (SCELTA NOSTRA).
--   1 TEWS, 2 LIST, 3 PROGRAMS, 4 ECM. Impaginazione rifatta il 30/12/2026 (RIFERIMENTI.md, "MFD del DSO: impaginazione").
-- Stessa struttura su ogni pagina, dall'alto in basso: pagina | messaggio e allarme di lancio | striscia di stato (doppia riga e casella, come nella foto 12189267143) | linguette delle pagine accanto ai tasti in basso.
-- Colori uguali ovunque: verde = normale, giallo = attenzione o in uso, rosso = lancio, guasto o esaurito, grigio = spento, ciano = scelta o posizione stimata.
-- Si comanda con gli OSB FISICI attorno allo schermo (argomenti 1720-1753, instradati da avio/sistema.lua a dso.osb) o coi comandi da tastiera 10231-10234.
-- Numerazione OSB da blender/spec_retro.py: 1-9 sopra, 10-18 sotto, 19-26 a sinistra (alto->basso), 27-34 a destra (alto->basso). Quali tasti: M.OSB_* in avio/dso.lua.
-- Le scritte vere non si leggono in nessuna fonte: sono una scelta nostra, con dati veri dell'avionica (avio/dso.lua, parametri DS_*).
dofile(LockOn_Options.script_path .. "avio/disegno.lua")
local DS = dofile(LockOn_Options.script_path .. "avio/dso.lua")
local Q = dofile(LockOn_Options.script_path .. "avio/mfd.lua")
local W, H = 9.2, 6.9; local f = fondo(W, H)
local function P(par) return function(o) return opz({ p = par }, o or {}) end end
local p = P(f)
-- posizione degli OSB fisici (stessi passi di blender/pannelli.py)
local SX, STY = W * .88 / 8, H * .86 / 7
local function oxt(n) return (n - 5) * SX end                                   -- sopra: OSB 1-9
local function oxb(n) return (n - 14) * SX end                                  -- sotto: OSB 10-18
local function oys(n) return 2.97 - (n - (n < 27 and 19 or 27)) * STY end       -- lati: OSB 19-26 sinistra, 27-34 destra
local XM, SU, TIT, STR, GIU = 4.40, 3.30, 2.86, -2.34, -2.98                    -- cornice: mezza larghezza, cima, fondo del titolo, cima della striscia, fondo
-- Altezze delle scritte UGUALI a quelle della mappa accanto (pagina_carta.lua: .125, .100 e .095 per ZOOM 1,25): titoli, testo e tasti, tabelle e didascalie. Richiesta dell'utente, 30/12/2026.
local T1, T2, T3 = .156, .125, .119
local function tra(par, i) return { par, i - .5, i + .5 } end                   -- condizione "il parametro vale i"
-- scritta che cambia colore: un elemento per colore, acceso dal parametro par (1, 2, 3, ...)
local function colorata(tx, x, y, h, al, col, par, o) for i, c in ipairs(col) do testo(nil, x, y, h, c, al, opz(o, { testo = tx, se = { tra(par, i) } })) end end
local SPIA = { "verde", "giallo", "rosso", "grigio" }                           -- 1 normale, 2 attenzione, 3 allarme, 4 spento
local MINACCIA = { "verde", "giallo", "rosso" }                                 -- 1 SEARCH, 2 TRACK, 3 LAUNCH
-- simbolo della minaccia, lo stesso sullo scopo e negli elenchi. FORMA = che cos'e' (categorie di avio/tipi_radar.lua), COLORE = che cosa fa (SEARCH, TRACK, LAUNCH); al lancio anche un cerchio rosso attorno. SCELTA NOSTRA, legenda in basso nella pagina TEWS.
-- La sigla (6, 10, 27) sta DENTRO la forma (richiesta dell'utente): t = parametro del testo; s = grandezza.
local arco = {}; for i = 0, 12 do local a = math.pi * (i / 12 - .5); arco[i + 1] = { .23 * math.sin(a), .30 * math.cos(a) - .10 } end; arco[14] = arco[1]
local FORME = {
	{ { -.22, .06 }, { 0, .25 }, { .22, .06 } },                                                           -- 1 aereo: punta sopra la sigla
	{ { 0, .25 }, { .25, 0 }, { 0, -.25 }, { -.25, 0 }, { 0, .25 } },                                      -- 2 missili da terra: rombo
	{ { -.26, .17 }, { .26, .17 }, { 0, -.24 }, { -.26, .17 } },                                          -- 3 cannoni: triangolo in giu'
	arco,                                                                                                  -- 4 radar di scoperta: cupola
	{ { 0, .25 }, { 0, .09 }, { -.28, .09 }, { -.17, -.14 }, { .17, -.14 }, { .28, .09 }, { 0, .09 } },      -- 5 nave: scafo e albero
	{ { 0, .25 }, { .12, .08 }, { .12, -.18 }, { -.12, -.18 }, { -.12, .08 }, { 0, .25 } },                  -- 6 missile
	{} }                                                                                                  -- 7 ignoto: cerchio
for i = 0, 20 do local a = i / 20 * 2 * math.pi; FORME[7][i + 1] = { .19 * math.sin(a), .19 * math.cos(a) } end
local function forma(k, x, y, col, o, s) s = s or 1; local v = {}; for i, q in ipairs(FORME[k]) do v[i] = { x + q[1] * s, y + q[2] * s } end; linea(v, col, opz(o, { sp = .024 })) end
-- s = grandezza. Rimpiccioliti di un terzo su richiesta dell'utente (31/12/2026), che non vuole un fondo scuro dietro
local SCO, SEL, SIG = .70, .64, .105      -- grandezza sullo scopo e negli elenchi, altezza della sigla
local function simbolo(x, y, base, o, t, s)
	for k = 1, #FORME do for i, col in ipairs(MINACCIA) do forma(k, x, y, col, opz(o, { se = { tra(base .. "_CAT", k), tra(base .. "_ON", i), i == 3 and tra("DS_LMP", 1) or nil } }), s) end end      -- LAUNCH: forma e cerchio lampeggiano, la sigla resta ferma e si legge sempre
	colorata(t, x, y, SIG, "Center", MINACCIA, base .. "_ON", opz(o, { y = base .. "_DY", gy = s or 1 }))
	cerchio(x, y, .28 * (s or 1), "rosso", opz(o, { sp = .026, n = 28, se = { tra(base .. "_ON", 3), tra("DS_LMP", 1) } }))
end

-- ================================================================ PARTI COMUNI
local acceso = gruppo(0, 0, p { se = { { "DS_PAG", .5, 4.5 } } }); local c = P(acceso)
bordo(0, (SU + GIU) / 2, 2 * XM, SU - GIU, "verdino", c { sp = .03 })
for i, t in ipairs { "TEWS", "LIST", "PROGRAMS", "ECM" } do local x = oxb(DS.OSB_PAG[i])      -- linguette accanto ai tasti in basso: quella aperta e' gialla e incorniciata (il nero su giallo in DCS non si legge)
	testo(t, x, -3.18, T2, "verde", "Center", c())
	rett(x, -3.18, .92, .23, M_ "scuro", c { se = { tra("DS_PAG", i) } }); bordo(x, -3.18, .92, .23, "giallo", c { sp = .04, se = { tra("DS_PAG", i) } }); testo(t, x, -3.18, T2, "giallo", "Center", c { se = { tra("DS_PAG", i) } })
end
-- niente riga del titolo su nessuna pagina (richieste dell'utente, 30 e 31/12/2026). Avvisi delle pagine LIST ed ECM: in basso, sopra la striscia di stato. Bianco = conferma, giallo = comando rifiutato
local function avvisi(o, ym, yl) colorata("DS_MSG", 0, ym, T2, "Center", { "bianco", "giallo" }, "DS_MSGC", o())
	local l = o { se = { { "DS_LAN", .5, 1.5 } } }; rett(0, yl, 2 * XM - .10, .28, M_ "rosso", l); testo("MISSILE LAUNCH", 0, yl, T1, "bianco", "Center", l) end
-- striscia di stato: sempre visibile, dice perche' un comando parte o non parte
for _, y in ipairs { STR, STR - .07 } do linea({ { -XM, y }, { XM, y } }, "verdino", c { sp = .025 }) end
bordo(-3.58, -2.695, 1.42, .47, "verde", c { sp = .025 })
for _, q in ipairs { { -4.22, "PROGRAM", "DS_ZP" }, { -2.72, "MASTER ARM", "DS_ZA" }, { -1.62, "CHAFF", "DS_ZC" }, { -.82, "FLARE", "DS_ZF" }, { -.02, "DECOY", "DS_ZD" }, { 1.86, "JAMMER", "DS_ZE" }, { 3.32, "RFS", "DS_ZR" } } do
	testo(q[2], q[1], -2.56, T3, "grigio", "Left", c()); colorata(q[3], q[1], -2.79, T2, "Left", SPIA, q[3] .. "_C", c()) end

-- ================================================================ PAGINA 1  TEWS: a sinistra lo scopo (prua in alto), a destra la minaccia seguita e l'elenco
local e1 = P(gruppo(0, 0, p { se = { tra("DS_PAG", 1) } })); local sc = DS.SCOPE; local XV = .96      -- XV = riga fra scopo ed elenco
-- carta e overlay, gli stessi della mappa accanto (avio/carta.lua), con lo stesso centro, portata e verso dello scopo; tutto spento = fondo nero
dofile(LockOn_Options.script_path .. "avio/carta.lua")("TW_", e1 {}.p, Q, { cx = sc.cx, cy = sc.cy, su = SU, giu = STR, mx = (XM + XV) / 2, r = Q.TEWS.r, scale = Q.TEWS.scale, da = Q.TEWS.da, a = Q.TEWS.a, senza_cursore = true, senza_aereo = true })
rett(oxt(DS.OSB_MAPPA), 3.13, .60, .23, M_ "nero", e1()); rett(oxt(DS.OSB_OVLY), 3.13, .50, .23, M_ "nero", e1())
testo(nil, oxt(DS.OSB_MAPPA), 3.13, T2, "verde", "Center", e1 { testo = "DS_MPN" }); bordo(oxt(DS.OSB_MAPPA), 3.13, .60, .23, "verde", e1 { se = { { "DS_MPA", .5, 1.5 } } })
testo("OVLY", oxt(DS.OSB_OVLY), 3.13, T2, "verde", "Center", e1()); bordo(oxt(DS.OSB_OVLY), 3.13, .50, .23, "verde", e1 { se = { { "DS_OVM", .5, 1.5 } } })
local go = gruppo(sc.cx, sc.cy, e1()); local s0 = P(go); local function s1(o) return opz(s0(o), { alone = "nero" }) end      -- gruppo col centro dello scopo: i parametri _X e _Y partono dall'aereo
-- fasci di disturbo (richiesta dell'utente, 31/12/2026): settore giallo trasparente verso ogni radar disturbato, sopra la carta e sotto cerchi e simboli. Ruota come l'ellisse d'incertezza. Opacita' 15: DCS mescola in spazio lineare, con 60 il fascio copriva la sigla (visto in cabina)
for i = 1, DS.NTW do local n = ("DS_TW%d"):format(i); local g = gruppo(0, 0, s0 { rot = n .. "_JA", gr = -1, se = { { n .. "_JM", .5, 1.5 } } }); local v = { { 0, 0 } }
	for j = -4, 4 do local a = math.rad(DS.FASCIO * j / 4); v[#v + 1] = { sc.r * math.sin(a), sc.r * math.cos(a) } end
	poli(v, M_("giallo", 15), { p = g }); linea({ v[2], v[1], v[#v] }, "giallo", { p = g, sp = .018, a = 150 }) end
for i, q in ipairs { 1 / 3, 2 / 3, 1 } do cerchio(0, 0, sc.r * q, "grigio", s1 { sp = i == 3 and .026 or .016, n = 72 })
	testo(nil, .05, -sc.r * q + .10, T3, "grigio", "Left", s1 { testo = "DS_RG" .. i }) end      -- portata di ogni cerchio
for i = 0, 11 do local a = i * math.pi / 6; local k = i % 3 == 0 and .80 or .93; linea({ { sc.r * k * math.sin(a), sc.r * k * math.cos(a) }, { sc.r * math.sin(a), sc.r * math.cos(a) } }, "grigio", s1 { sp = .018 }) end
testo(nil, sc.cx, sc.cy + sc.r + .16, T2, "bianco", "Center", e1 { testo = "DS_HDG", alone = "nero" })
sagoma_aereo(.30, "bianco", { p = go, alone = "nero" })
for i = 1, DS.NTW do
	local n = ("DS_TW%d"):format(i)
	-- solo direzione, distanza ignota: linea dall'aereo al simbolo. Nessuna linea = posizione stimata
	linea({ { 0, 0 }, { 0, 0 } }, "grigio", s1 { sp = .018, se = { { n .. "_ON", .5, 3.5 }, { n .. "_LOC", -.5, .5 } }, punti = { { n .. "_X", n .. "_Y", .14, .14 }, { n .. "_X", n .. "_Y", .93, .93 } } })
	local e0 = P(gruppo(0, 0, s0 { x = n .. "_X", y = n .. "_Y", se = { { n .. "_ON", .5, 3.5 } } })); local function eo(o) return opz(e0(o), { alone = "nero" }) end
	-- ellisse d'incertezza: gruppo ruotato sull'azimut relativo (gr=-1, come la sagoma dell'aereo sulla carta); punti scalati da _ET (tangenziale) e _ER (radiale). Il verso va verificato in DCS.
	local gell = gruppo(0, 0, e0 { rot = n .. "_RA", gr = -1, se = { { n .. "_EL", .5, 1.5 } } })
	local V, PU, NE = {}, {}, 20
	for j = 0, NE do local a = j / NE * 2 * math.pi; V[j + 1] = { 0, 0 }; PU[j + 1] = { n .. "_ET", n .. "_ER", math.sin(a), math.cos(a) } end
	linea(V, "ciano", { p = gell, sp = .016, punti = PU })
	simbolo(0, 0, n, eo(), n .. "_T", SCO)
	bordo(0, 0, .45, .45, "bianco", eo { sp = .024, se = { { n .. "_PRI", .5, 1.5 } } })
end
-- riquadro della minaccia seguita (scelta da PRTY, altrimenti la piu' pericolosa)
local X0, X1 = XV + .12, 4.12      -- a destra resta il posto delle frecce
colorata("DS_MSG", sc.cx, -2.19, T2, "Center", { "bianco", "giallo" }, "DS_MSGC", e1 { alone = "nero" })      -- conferma o rifiuto di un comando: sotto lo scopo, solo quando c'e'
testo(nil, X0, 3.06, T3, "grigio", "Left", e1 { testo = "DS_TWP" })
colorata("DS_TWN", X0, 2.74, T1, "Left", MINACCIA, "DS_TWC", e1())      -- codice e nome NATO
colorata("DS_TWS", X1, 3.06, T2, "Right", MINACCIA, "DS_TWC", e1())
do local o = e1 { se = { { "DS_LAN", .5, 1.5 } } }; rett((XV + XM) / 2, 3.08, XM - XV - .06, .36, M_ "rosso", o); testo("MISSILE LAUNCH", (XV + XM) / 2, 3.08, T1, "bianco", "Center", o) end      -- allarme di lancio: sopra il riquadro, mai sopra lo scopo dove coprirebbe una minaccia
testo(nil, X1, 2.41, T2, "bianco", "Right", e1 { testo = "DS_TWB" }); testo(nil, X0, 2.41, T2, "bianco", "Left", e1 { testo = "DS_TWR" })
linea({ { X0 - .12, 2.21 }, { XM, 2.21 } }, "verdino", e1 { sp = .022 }); linea({ { X0 - .12, SU }, { X0 - .12, STR } }, "verdino", e1 { sp = .022 })
local CT = { 1.26, 1.56, 1.72, 3.62, 4.10, 2.64 }
for _, q in ipairs { { CT[3], "TYPE", "Left" }, { CT[6], "STATUS", "Left" }, { CT[4], "BRG", "Right" }, { CT[5], "NM", "Right" } } do testo(q[2], q[1], 2.06, T3, "grigio", q[3], e1()) end
for i = 1, DS.NTW do local y = DS.TAB[1].y - (i - 1) * DS.TAB[1].passo; local n = ("DS_R%d"):format(i)
	simbolo(CT[1], y, n, e1(), n .. "K", SEL); testo(nil, CT[3], y, T2, "bianco", "Left", e1 { testo = n .. "T" }); testo(nil, CT[2], y, T2, "bianco", "Center", e1 { testo = n .. "A" })
	colorata(n .. "B", CT[6], y, T2, "Left", MINACCIA, n .. "_ON", e1())
	testo(nil, CT[4], y, T2, "bianco", "Right", e1 { testo = n .. "C" }); testo(nil, CT[5], y, T2, "bianco", "Right", e1 { testo = n .. "E" })
	bordo((X0 + X1) / 2, y, X1 - X0 + .12, .45, "bianco", e1 { sp = .020, se = { { n .. "_PRI", .5, 1.5 } } })
end
linea({ { X0 - .12, -1.76 }, { XM, -1.76 } }, "verdino", e1 { sp = .022 })      -- legenda delle forme
local el = P(gruppo(0, 0, e1 { se = { { "DS_OVM", -.5, .5 } } })); for i, t in ipairs(DS.TIPI.CAT) do local x, y = ({ 1.20, 1.94, 2.90, 3.62 })[(i - 1) % 4 + 1], i < 5 and -1.92 or -2.18; forma(i, x, y, "grigio", el(), .42); testo(t, x + .17, y, T3, "grigio", "Left", el()) end
testo(nil, (X0 + X1) / 2, 0, T2, "giallo", "Center", e1 { testo = "DS_VUO" })

-- ================================================================ PAGINA 2  LIST: sette righe orizzontali, dal formato della foto 12189267143; stessi numeri della pagina TEWS
local e2 = P(gruppo(-.16, 0, p { se = { tra("DS_PAG", 2) } }))
local CL = { -3.85, -3.52, -.62, .84, 1.84, 2.86, 3.04, -3.34, -2.40 }
for _, q in ipairs { { CL[8], "TYPE", "Left" }, { CL[9], "NAME", "Left" }, { CL[3], "STATUS", "Left" }, { CL[4], "BRG", "Right" }, { CL[5], "OFF NOSE", "Right" }, { CL[6], "RANGE NM", "Right" }, { CL[7], "SIGNAL", "Left" } } do testo(q[2], q[1], 3.12, T3, "grigio", q[3], e2()) end
avvisi(P(gruppo(0, 0, p { se = { tra("DS_PAG", 2) } })), -1.82, -2.12)
for i = 1, DS.RIGHE do local y = DS.TAB[2].y - (i - 1) * DS.TAB[2].passo; local n = ("DS_R%d"):format(i)
	linea({ { -4.14, y - .28 }, { 4.24, y - .28 } }, "verdino", e2 { sp = .022 })
	simbolo(CL[1], y, n, e2(), n .. "K", SEL); testo(nil, CL[8], y, T2, "bianco", "Left", e2 { testo = n .. "T" }); testo(nil, CL[9], y, T2, "bianco", "Left", e2 { testo = n .. "N" }); testo(nil, CL[2], y, T2, "bianco", "Center", e2 { testo = n .. "A" })
	colorata(n .. "B", CL[3], y, T2, "Left", MINACCIA, n .. "_ON", e2())
	testo(nil, CL[4], y, T2, "bianco", "Right", e2 { testo = n .. "C" }); testo(nil, CL[5], y, T2, "bianco", "Right", e2 { testo = n .. "D" }); testo(nil, CL[6], y, T2, "bianco", "Right", e2 { testo = n .. "E" })
	-- intensita' del segnale: barra da 0 a 1
	bordo(CL[7] + .60, y, 1.20, .15, "grigio", e2 { sp = .018, se = { { n .. "_ON", .5, 3.5 } } })
	linea({ { 0, 0 }, { 0, 0 } }, "verde", { p = gruppo(CL[7], y, e2 { se = { { n .. "_ON", .5, 3.5 } } }), sp = .10, punti = { { n .. "_S", n .. "_S", 0, 0 }, { n .. "_S", n .. "_S", 1.20, 0 } } })
	bordo(.06, y, 8.44, .53, "bianco", e2 { sp = .022, se = { { n .. "_PRI", .5, 1.5 } } })
end
testo(nil, 0, .36, T2, "giallo", "Center", e2 { testo = "DS_VUO" })

-- frecce (stessi tasti della mappa accanto) e cursore, comuni a TEWS e LIST
for pg, g in ipairs { P(gruppo(0, 0, e1 { se = { { "DS_OVM", -.5, .5 } } })), e2 } do local x = pg == 2 and 4.44 or 4.28; freccia(x, oys(DS.OSB_SU), 1, "verde", g()); freccia(x, oys(DS.OSB_GIU), -1, "verde", g()) end
local gc = P(gruppo(0, 0, c { x = "DS_CX", y = "DS_CY", se = { { "DS_CON", .5, 1.5 }, { "DS_PAG", .5, 3.5 } } }))
for _, q in ipairs { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do linea({ { q[1] * .07, q[2] * .07 }, { q[1] * .24, q[2] * .24 } }, "ciano", gc { sp = .034 }) end
testo(nil, -4.24, -2.18, T3, "ciano", "Left", e1 { testo = "DS_CT", alone = "nero" })
-- menu OVLY: una voce accanto a ogni tasto, come sulla mappa
local gm = P(gruppo(0, 0, e1 { se = { { "DS_OVM", .5, 1.5 } } }))
for i, k in ipairs(DS.OSB_OV) do local t = Q.OVERLAY[i][2]; local w = #t * .10 + .12; local x, y = (k < 27 and -1 or 1) * (XM - .05 - w / 2), oys(k); local s = { { "DS_OV" .. i, .5, 1.5 } }
	rett(x, y, w, .26, M_ "nero", gm()); testo(t, x, y, T2, "grigio", "Center", gm { se = { { "DS_OV" .. i, -.5, .5 } } }); testo(t, x, y, T2, "verde", "Center", gm { se = s }); bordo(x, y, w, .26, "verde", gm { sp = .024, se = s }) end

-- ================================================================ PAGINA 3  PROGRAMS: a sinistra i preset modificabili (il lancio usa d.prog_cfg), a destra la sagoma con lo stato dei sistemi difensivi (richiesta dell'utente, 31/12/2026)
local e3 = P(gruppo(0, 0, p { se = { tra("DS_PAG", 3) } })); local O = DS.OSB_PROG
local XD = .55; local XC = (-XM + XD) / 2; local colx = {}; for i, n in ipairs(O.colonne) do colx[i] = oxt(n) end      -- XD = riga fra tabella e aereo
-- niente titolo ne' suggerimenti (richiesta dell'utente, 31/12/2026): i nomi delle colonne stanno in cima, accanto ai tasti che le scelgono
for i, q in ipairs { { "CHAFF", "PER BURST" }, { "FLARE", "PER BURST" }, { "BURSTS", "COUNT" }, { "INTERVAL", "SECONDS" } } do local s = { tra("DS_PGCOL", i) }
	testo(q[2], colx[i], 2.78, T3, "grigio", "Center", e3())
	testo(q[1], colx[i], 3.06, T2, "verde", "Center", e3()); rett(colx[i], 3.06, .90, .26, M_ "scuro", e3 { se = s }); bordo(colx[i], 3.06, .90, .26, "ciano", e3 { sp = .04, se = s }); testo(q[1], colx[i], 3.06, T2, "ciano", "Center", e3 { se = s }) end      -- nome accanto al tasto: incorniciato se e' la colonna scelta
linea({ { -XM, 2.58 }, { XD, 2.58 } }, "verdino", e3 { sp = .022 }); linea({ { XD, SU }, { XD, STR } }, "verdino", e3 { sp = .022 }); linea({ { -XM, -.90 }, { XD, -.90 } }, "verdino", e3 { sp = .022 })
local COL = { "C", "F", "N", "I" }
for r = 1, 4 do local y = oys(O.righe[r]); local att = { tra("DS_PGACT", r) }
	rett(XC, y, 4.80, .56, M_ "scuro", e3 { se = att }); bordo(XC, y, 4.80, .56, "giallo", e3 { sp = .026, se = att })      -- programma che parte col lancio
	testo(DS.ORDINE[r], -4.00, y, T1, "verde", "Center", e3 { se = { { "DS_PGACT", -.5, r - .5 } } }); testo(DS.ORDINE[r], -4.00, y, T1, "verde", "Center", e3 { se = { { "DS_PGACT", r + .5, 4.5 } } })
	testo(DS.ORDINE[r], -4.00, y + .10, T1, "giallo", "Center", e3 { se = att }); testo("ACTIVE", -4.00, y - .13, T3, "giallo", "Center", e3 { se = att })
	for i = 1, 4 do testo(nil, colx[i], y, T2, "bianco", "Center", e3 { testo = ("DS_PG%d%s"):format(r, COL[i]) })
		bordo(colx[i], y, .80, .32, "ciano", e3 { sp = .034, se = { tra("DS_PGSEL", (r - 1) * 4 + i) } }) end      -- casella che + e - cambiano
end
for i, t in ipairs { "+", "-" } do local y = oys(i == 1 and O.piu or O.meno); bordo(-4.14, y, .36, .36, "ciano", e3 { sp = .028 }); testo(t, -4.14, y, T1, "ciano", "Center", e3()) end
-- programma della casella scelta: totale e linea del tempo, una tacca per raffica (chaff sopra, flare sotto)
local XB = -1.68; testo(nil, XB, -1.09, T2, "bianco", "Center", e3 { testo = "DS_PGT" })
do local L, y = DS.LINEA, -1.50; linea({ { L.x - .08, y }, { L.x + L.w + .08, y } }, "grigio", e3 { sp = .018 }); testo("C", -3.74, y + .13, T3, "bianco", "Center", e3()); testo("F", -3.74, y - .13, T3, "arancio", "Center", e3())
	for i = 1, DS.TACCHE do local n = ("DS_TK%d"):format(i); local g = gruppo(0, y, e3 { x = n .. "_X" })
		for k, c2 in ipairs { { "bianco", "arancio" }, { "grigio", "grigio" } } do for v, par in ipairs { "DS_TKC", "DS_TKF" } do linea({ { 0, 0 }, { 0, 0 } }, c2[v], { p = g, sp = .10, se = { tra(n .. "_ON", k), { par, .01, 1.1 } }, punti = { { par, par, 0, 0 }, { par, par, 0, v == 1 and .30 or -.30 } } }) end end end end
colorata("DS_MSG", XB, -1.88, T2, "Center", { "bianco", "giallo" }, "DS_MSGC", e3())      -- conferma o rifiuto di un comando
do local o = e3 { se = { { "DS_LAN", .5, 1.5 } } }; rett(XB, -2.15, 4.34, .28, M_ "rosso", o); testo("MISSILE LAUNCH", XB, -2.15, T1, "bianco", "Center", o) end

-- ---- sagoma del B-1B vista dall'alto, muso in su: disegno schematico nostro (44,5 m), ali alla freccia vera. AX = asse, AY = punta del muso, K = pollici per metro
local AX, AY, K = 2.46, 2.35, .070; local ga = P(gruppo(AX, AY, e3()))
local function spezzata(l) local v = {}; for i, q in ipairs(l) do v[i] = { q[1] * K, -q[2] * K } end; return v end
for s = -1, 1, 2 do
	local ala = { { -1, -2.4 }, { 15.6, -2.4 }, { 16.4, -1.6 }, { 16.4, 0 }, { -1, 4.2 } }; local stab = { { .9, 36 }, { 6.8, 40.6 }, { 6.8, 42.4 }, { .8, 41.4 } }
	local function meta(l) local r = {}; for i = 1, #l do local q = l[s == 1 and i or #l + 1 - i]; r[i] = { q[1] * s, q[2] } end; return spezzata(r) end
	local g = gruppo(5.0 * K * s, -20.5 * K, ga { rot = "DS_SW", gr = -s }); local v = meta(ala); poli(v, M_ "scuro", { p = g }); v[#v + 1] = v[1]; linea(v, "verdino", { p = g, sp = .024 })
	v = meta(stab); poli(v, M_ "scuro", ga()); v[#v + 1] = v[1]; linea(v, "verdino", ga { sp = .024 })
end
local FUS = { { .05, 0 }, { .55, 1.5 }, { 1.05, 4 }, { 1.40, 8 }, { 1.6, 12 }, { 2.4, 15 }, { 4.6, 19 }, { 5.2, 20.8 }, { 5.2, 24 }, { 4.9, 33 }, { 1.7, 33.4 }, { 1.3, 38 }, { .8, 42 }, { .1, 44.5 } }
for i = 2, #FUS do local a, b = FUS[i - 1], FUS[i]; poli(spezzata { { -a[1], a[2] }, { a[1], a[2] }, { b[1], b[2] }, { -b[1], b[2] } }, M_ "scuro", ga()) end
do local v = {}; for i = 1, #FUS do v[#v + 1] = FUS[i] end; for i = #FUS, 1, -1 do v[#v + 1] = { -FUS[i][1], FUS[i][2] } end; v[#v + 1] = FUS[1]; linea(spezzata(v), "verdino", ga { sp = .028 }) end
-- punti di stato: 1 verde, 2 giallo, 3 rosso, 4 grigio
local function punto(par, f) for i, c1 in ipairs(SPIA) do f(c1, ga { se = { tra(par, i) } }) end end
for s = -1, 1, 2 do local l = s < 0 and "L" or "R"
	-- lanciatori: due per lato, in alto dietro la cabina (posizioni di aereo.lua, allargate per vederle)
	punto("DS_DP" .. l, function(c1, o) for i = 0, 1 do rett(s * .055, -8.2 * K - i * .13, .07, .10, M_(c1), o) end; testo(l, s * .22, -8.2 * K - .065, T3, c1, "Center", o) end)
	for i = 1, 3 do cerchio(s * .345, -8.2 * K + .075 - i * .10, .018 + i * .008, "arancio", ga { sp = .03, n = 14, se = { { "DS_DF" .. l, .5, 1.5 } } }) end      -- cartucce in uscita da questo lato
	-- ricevitori RFS nelle carenature delle ali
	punto("DS_RF" .. l, function(c1, o) cerchio(s * 3.4 * K, -19.6 * K, .055, c1, opz(o, { sp = .045, n = 18 })); testo("RFS", s * .52, -15.2 * K, T3, c1, "Center", o) end)
	for i = 1, 2 do local v = {}; for j = 0, 10 do local a = math.rad(25 + j * 9); v[j + 1] = { s * (3.4 * K + (.06 + i * .11) * math.sin(a)), -19.6 * K + (.06 + i * .11) * math.cos(a) } end; linea(v, "giallo", ga { sp = .034, se = { { "DS_TX", .5, 1.5 } } }) end      -- disturbo in trasmissione
end
punto("DS_TWL", function(c1, o) cerchio(0, -41 * K, .05, c1, opz(o, { sp = .045, n = 18 })); testo("TWS", .30, -44.4 * K, T3, c1, "Left", o) end)
-- esca trainata: il cavo si allunga mentre esce
do local s, y, L = { { "DS_CBN", .5, 1.5 } }, -44.5 * K, 1.20; linea({ { 0, 0 }, { 0, 0 } }, "giallo", { p = gruppo(0, y, ga()), sp = .022, se = s, punti = { { "DS_CB", "DS_CB", 0, 0 }, { "DS_CB", "DS_CB", 0, -L } } })
	local g = gruppo(0, y, ga { y = "DS_CB", gy = -L, se = s }); poli({ { 0, .07 }, { .055, -.03 }, { .055, -.13 }, { -.055, -.13 }, { -.055, -.03 } }, M_ "giallo", { p = g }) end
-- scorte, a sinistra del muso
local X0, X1 = XD + .14, 1.96
for i, q in ipairs { { "CHAFF", "DS_ZC", "DS_GC" }, { "FLARE", "DS_ZF", "DS_GF" } } do local y = 3.08 - (i - 1) * .44
	testo(q[1], X0, y, T3, "grigio", "Left", e3()); colorata(q[2], X1, y, T2, "Right", SPIA, q[2] .. "_C", e3()); bordo((X0 + X1) / 2, y - .18, X1 - X0, .10, "grigio", e3 { sp = .018 })
	for k, c1 in ipairs(SPIA) do linea({ { 0, 0 }, { 0, 0 } }, c1, { p = gruppo(X0, y - .18, e3 { se = { tra(q[2] .. "_C", k) } }), sp = .07, punti = { { q[3], q[3], 0, 0 }, { q[3], q[3], X1 - X0, 0 } } }) end end
testo(nil, X0, 2.18, T3, "grigio", "Left", e3 { testo = "DS_RUT" }); colorata("DS_RUN", X0, 1.96, T2, "Left", SPIA, "DS_RUN_C", e3())
-- alimentazioni, a destra del muso
for i, t in ipairs { "EXP", "ECM", "TWS", "DECOY", "COOL" } do local y = 3.08 - (i - 1) * .23; testo(t .. (i < 5 and " PWR" or " PUMP"), 2.96, y, T3, "grigio", "Left", e3()); colorata("DS_PW" .. i, 4.28, y, T2, "Right", SPIA, "DS_PW" .. i .. "_C", e3()) end
-- esche rimaste e bande del disturbatore, ai lati della coda
testo("DECOYS", X0, -1.06, T3, "grigio", "Left", e3()); colorata("DS_DCT", X0, -1.90, T2, "Left", SPIA, "DS_ZD_C", e3())
for i = 1, DS.ESCHE do local x = X0 + .09 + (i - 1) * .27; local v = { { x, -1.27 }, { x + .08, -1.40 }, { x + .08, -1.67 }, { x - .08, -1.67 }, { x - .08, -1.40 } }
	for _, q in ipairs { { 1, "verde" }, { 2, "giallo" }, { 4, "grigio" } } do poli(v, M_(q[2]), e3 { se = { tra("DS_ED" .. i, q[1]) } }) end
	local w = opz({}, v); w[6] = v[1]; linea(w, "grigio", e3 { sp = .018, se = { tra("DS_ED" .. i, 0) } }) end      -- vuota = consumata
testo("ECM BANDS", 2.88, -1.06, T3, "grigio", "Left", e3()); colorata("DS_ZE", 2.88, -1.90, T2, "Left", SPIA, "DS_ZE_C", e3())
for i = 1, 8 do local x, y, b = 3.03 + (i - 1) % 4 * .36, i < 5 and -1.34 or -1.60, ("DS_EC%d_C"):format(i)
	for _, q in ipairs { { 4, "grigio" }, { 1, "verde" }, { 2, "giallo" } } do local s = { tra(b, q[1]) }; bordo(x, y, .30, .21, q[2], e3 { sp = .022, se = s }); testo(("%d"):format(i), x, y, T3, q[2], "Center", e3 { se = s }) end end

-- ================================================================ PAGINA 4  ECM: bande reali, potenza divisa (dso_lavoro/RICERCA_BANDE.md)
-- Quattro bande per lato, ognuna accanto al suo tasto: lo stesso tasto l'accende e la spegne (come BAND SELECT sul pannello)
local e4 = P(gruppo(0, 0, p { se = { tra("DS_PAG", 4) } }))
for i, n in ipairs(DS.OSB_BANDE) do local x, y = n < 27 and -2.17 or 2.17, oys(n) - .06; local b = ("DS_EC%d"):format(i)
	bordo(x, y, 4.10, .58, "grigio", e4 { sp = .020, se = { tra(b .. "_ON", 0) } })
	rett(x, y, 4.10, .58, M_ "scuro", e4 { se = { tra(b .. "_ON", 1) } }); bordo(x, y, 4.10, .58, "verde", e4 { sp = .034, se = { tra(b .. "_ON", 1) } })
	for k, q in ipairs { { 4, "grigio", "grigio" }, { 1, "verde", "bianco" }, { 2, "giallo", "bianco" } } do local s = { tra(b .. "_C", q[1]) }
		testo(("%d"):format(i), x - 1.83, y, T1, q[2], "Center", e4 { se = s }); testo(DS.BANDE[i].s, x - 1.50, y + .10, T2, q[3], "Left", e4 { se = s }); testo(DS.BANDE[i].f .. " GHZ", x - 1.50, y - .11, T3, "grigio", "Left", e4 { se = s })
		testo(nil, x + 1.90, y, T2, q[2], "Right", e4 { testo = b .. "_P", se = s }) end
end
linea({ { -XM, -.12 }, { XM, -.12 } }, "verdino", e4 { sp = .022 })
-- spettro (scelto dall'utente fra tre proposte, 31/12/2026): una colonna a tacche per banda, 2 dB a tacca; verde = scelta, giallo = sta trasmettendo; riquadro rosso = c'e' un radar ma la banda e' spenta
local XS, GI, SUB = 1.96, -1.72, .092      -- riga fra spettro e stato, base delle colonne, passo delle tacche
linea({ { XS, -.12 }, { XS, STR } }, "verdino", e4 { sp = .022 })
for i, q in ipairs { { 0, "0" }, { 5, "-10" }, { 10, "-20" } } do local y = GI + (10 - q[1]) * SUB; testo(q[2], -3.98, y, T3, "grigio", "Right", e4()); linea({ { -3.92, y }, { -3.84, y } }, "grigio", e4 { sp = .016 }) end
testo("DB", -4.24, -.42, T3, "grigio", "Left", e4())
for i = 1, 8 do local x, n, b = -3.50 + (i - 1) * .72, "DS_B" .. i, ("DS_EC%d"):format(i); local h = DS.TACCHE_ECM * SUB
	for k, col in pairs { [1] = "verde", [3] = "rosso", [4] = "grigio" } do bordo(x, GI + h / 2, .54, h + .06, col, e4 { sp = k == 4 and .016 or .024, se = { tra(n .. "_B", k) } }) end
	for j = 1, DS.TACCHE_ECM do for k, col in ipairs { "verde", "giallo" } do rett(x, GI + (j - .5) * SUB, .46, SUB - .024, M_(col), e4 { se = { { n .. "_H", j - .5, 99 }, tra(b .. "_C", k) } }) end end
	simbolo(x, -.46, n, e4(), n .. "T", SEL); testo(nil, x + .20, -.36, T3, "bianco", "Left", e4 { testo = n .. "N" })
	for k, col in ipairs { "bianco", "bianco", "bianco", "grigio" } do testo(DS.BANDE[i].s, x, GI - .16, T2, col, "Center", e4 { se = { tra(b .. "_C", k) } }) end end
do local x, xd = XS + .14, 4.24
	testo("JAMMER", x, -.32, T3, "grigio", "Left", e4()); testo(nil, xd, -.32, T2, "bianco", "Right", e4 { testo = "DS_ES2" }); colorata("DS_ECJ", x, -.56, T1, "Left", SPIA, "DS_ZE_C", e4()); testo(nil, x, -.80, T2, "bianco", "Left", e4 { testo = "DS_ES1" })
	colorata("DS_NCT", x, -1.06, T2, "Left", SPIA, "DS_NCC", e4()); testo(nil, x, -1.26, T2, "bianco", "Left", e4 { testo = "DS_NC1" }); testo(nil, x, -1.45, T2, "bianco", "Left", e4 { testo = "DS_NC2" })
	testo("HEAT", x, -1.69, T3, "grigio", "Left", e4()); colorata("DS_HTP", xd, -1.69, T3, "Right", SPIA, "DS_HTPC", e4()); bordo((x + xd) / 2, -1.86, xd - x, .14, "grigio", e4 { sp = .018 })
	for k, col in ipairs { "verde", "giallo", "rosso" } do linea({ { 0, 0 }, { 0, 0 } }, col, { p = gruppo(x, -1.86, e4 { se = { tra("DS_HTC", k), { "DS_HT", .01, 1.5 } } }), sp = .09, punti = { { "DS_HT", "DS_HT", 0, 0 }, { "DS_HT", "DS_HT", xd - x, 0 } } }) end
	-- avvisi: messaggio sotto lo spettro, allarme di lancio sotto lo stato
	colorata("DS_MSG", (XS - XM) / 2, -2.14, T2, "Center", { "bianco", "giallo" }, "DS_MSGC", e4())
	local l = e4 { se = { { "DS_LAN", .5, 1.5 } } }; rett((XS + XM) / 2, -2.14, XM - XS - .08, .28, M_ "rosso", l); testo("MISSILE LAUNCH", (XS + XM) / 2, -2.14, T1, "bianco", "Center", l) end

do local x = oxb(DS.OSB_ESCA); colorata("DS_DK", x, -3.18, T2, "Center", SPIA, "DS_DK_C", e4())      -- tasto dell'esca trainata: dice che cosa fara'; incorniciato se e' fuori
	bordo(x, -3.18, 1.00, .23, "giallo", e4 { sp = .04, se = { tra("DS_DK_C", 2) } }) end

vetro(W, H, f, .3)      -- vano posteriore: solo quattro finestrini piccoli, il riflesso pieno copriva la pagina
