-- Schermo centrale scorrevole, 9,6 x 7,2 pollici: avvio, tablet a tocco (LAPTOP SELECT su FWD), ripetizione del pod (AFT). Dati e azioni in tablet.lua; le zone di tocco stanno in blender/tablet.py con le stesse misure.
dofile(LockOn_Options.script_path .. "avio/disegno.lua")
local T, O, A_ = dofile(LockOn_Options.script_path .. "avio/tablet.lua"), dofile(LockOn_Options.script_path .. "avio/oso.lua"), dofile(LockOn_Options.script_path .. "avio/atp.lua")
local W, H = 9.6, 7.2; local f = rett(0, 0, W, H, M_ "nero", { nome = "fondo", taglio = h_clip_relations.REWRITE_LEVEL, se = { { "TB_ST", .5, 9 } } })
local COL = { "bianco", "verde", "giallo", "rosso", "ciano", "grigio" }; local h = .14
local function solo(n, a, b) return { { n, a - .5, (b or a) + .5 } } end
local function colorato(par, col, x, y, al, g) for k, c in ipairs(COL) do testo(nil, x, y, h, c, al, { p = g, testo = par, se = solo(col, k) }) end end

-- ---------------------------------------------------------------- avvio e cambio di sorgente
do local g = gruppo(0, 0, { p = f, se = solo("TB_ST", 1) })
	for i = 1, T.N_BOOT do testo(nil, -4.4, 3.1 - (i - 1) * .42, .15, i == 1 and "ciano" or "verde", "Left", { p = g, testo = "TB_B" .. i }) end
	bordo(0, -2.6, 8.8, .30, "verdino", { p = g, sp = .02 }); linea({ { 0, 0 }, { 1, 0 } }, "verde", { p = g, sp = .16, px = -4.3, py = -2.6, punti = { { "ZERO", "ZERO" }, { "TB_BAR", "ZERO", 8.6, 1 } } })
	local s = gruppo(0, 0, { p = f, se = solo("TB_ST", 4) }); testo(nil, 0, .2, .24, "bianco", "Center", { p = s, testo = "TB_SRC" }); testo("SWITCHING SOURCE", 0, -.25, .14, "grigio", "Center", { p = s }) end

-- ---------------------------------------------------------------- AFT: quello che vede l'OSO, senza comandi
do local g = gruppo(0, 0, { p = f, se = solo("TB_ST", 3) }); local u = U; U = u * 1.45; dofile(LockOn_Options.script_path .. "avio/pagina_pod.lua")(g, O, A_, "LUM_TAB", nil, 3.72); U = u end

-- ---------------------------------------------------------------- FWD: tablet
local g = gruppo(0, 0, { p = f, se = solo("TB_ST", 2) })
-- carta: sta sotto a tutto il resto
do local c = gruppo(0, 0, { p = g, se = solo("TB_CARTA", 1) }); local I = LIV + 1; local X, Y, w, a = T.CX, T.CY, 2 * T.MX, 2 * T.MY
	maschera(X, Y, w, a, { p = c }); local c0 = gruppo(X, Y, { p = c, liv = I }); local function m(o) return opz({ p = c0, liv = I }, o) end
	local MP = dofile(LockOn_Options.script_path .. "avio/teatro.lua")
	if MP then for _, t in ipairs(MP) do if t.tipo == "C" then for s = t.da, t.a do local k = T.R / (T.SCALE[s + 1] * 1852); local b = MP.BO; local x0, z0 = t.fogli[1][2], t.fogli[1][3]
		local gs = gruppo(z0 * k, x0 * k, { p = gruppo(0, 0, m { se = solo("TB_SCALA", s) }), liv = I, x = "TB_MPX", y = "TB_MPY", gx = -k * 1000, gy = -k * 1000 })
		for _, q in ipairs(t.fogli) do figura((q[3] - z0) * k, (q[2] - x0) * k, t.lato * k, t.lato * k, FOGLIO("giorno", q[1]), { p = gs, liv = I, uv = { { b, b }, { 1 - b, b }, { 1 - b, 1 - b }, { b, 1 - b } } }) end end end end end
	local function su(n) return solo(n .. "_ON", 1) end
	for i = 1, T.N_PI do local n = "TB_R" .. i; local P = { { n .. "_X1", n .. "_Y1" }, { n .. "_X2", n .. "_Y2" } }
		linea({ { 0, 0 }, { 0, 0 } }, "nero", m { sp = .16, se = su(n), punti = P }); linea({ { 0, 0 }, { 0, 0 } }, "bianco", m { sp = .10, se = su(n), punti = P })
		for k = 1, 2 do testo(nil, 0, 0, .13, "giallo", "Center", { p = gruppo(0, 0, m { x = n .. (k == 1 and "_LX" or "_MX"), y = n .. (k == 1 and "_LY" or "_MY"), se = su(n) }), liv = I, testo = n .. (k == 1 and "_T" or "_V"), alone = "nero" }) end end
	for i = 1, T.N_RT do local n = "TB_G" .. i; linea({ { 0, 0 }, { 0, 0 } }, "magenta", m { sp = .028, alone = "nero", se = su(n), punti = { { n .. "_X1", n .. "_Y1" }, { n .. "_X2", n .. "_Y2" } } }) end
	local function sim(n) return gruppo(0, 0, m { x = n .. "_X", y = n .. "_Y", se = su(n) }) end
	for i = 1, T.N_AP do local n = "TB_A" .. i; local e = sim(n); cerchio(0, 0, .07, "ciano", { p = e, liv = I, n = 16, alone = "nero" }); testo(nil, .13, .10, .11, "ciano", "Left", { p = e, liv = I, testo = n .. "_T", alone = "nero" }) end
	for i = 1, T.N_PT do local n = "TB_P" .. i; local e = sim(n); linea({ { 0, .10 }, { .09, -.06 }, { -.09, -.06 }, { 0, .10 } }, "bianco", { p = e, liv = I, sp = .022, alone = "nero" }); testo(nil, .14, -.12, .12, "bianco", "Left", { p = e, liv = I, testo = n .. "_T", alone = "nero" }) end
	local ae = gruppo(0, 0, { p = sim "TB_AC", liv = I, rot = "TB_ACR" }); sagoma_aereo(.27, "verde", { p = ae, liv = I, alone = "nero" })
	fine_maschera(X, Y, w, a, { p = c }); bordo(X, Y, w, a, "grigio", { p = c, sp = .015 })
	local x = X - T.MX + .35; linea({ { x, Y + T.MY - .55 }, { x, Y + T.MY - .15 } }, "bianco", { p = c, alone = "nero", sp = .02 }); freccia(x, Y + T.MY - .16, 1, "bianco", { p = c }); testo("N", x, Y + T.MY - .70, .12, "bianco", "Center", { p = c, alone = "nero" })
	testo(nil, X + T.MX - .10, Y - T.MY + .15, .12, "bianco", "Right", { p = c, testo = "TB_SCT", alone = "nero" }) end
-- barra alta: BACK, titolo, ora, pagine, luminosita'
rett(0, 3.31, W, .58, M_ "scuro", { p = g }); linea({ { -W / 2, 3.02 }, { W / 2, 3.02 } }, "verdino", { p = g })
testo("< BACK", -4.2, 3.31, h, "bianco", "Center", { p = g, se = solo("TB_IND", 1) }); testo(nil, -3.55, 3.31, .15, "ciano", "Left", { p = g, testo = "TB_TIT" })
testo("<", 1.2, 3.31, .18, "bianco", "Center", { p = g, se = solo("TB_PREV", 1) }); testo(">", 2.2, 3.31, .18, "bianco", "Center", { p = g, se = solo("TB_NEXT", 1) }); testo(nil, 1.7, 3.31, .12, "grigio", "Center", { p = g, testo = "TB_PG" })
testo("BRT -", 3.1, 3.31, .12, "bianco", "Center", { p = g }); testo("BRT +", 4.15, 3.31, .12, "bianco", "Center", { p = g }); testo(nil, 3.62, 3.12, .09, "grigio", "Center", { p = g, testo = "TB_ORA" })
-- caselle
for r = 1, T.RIGHE do local y = 2.76 - .49 * (r - 1)
	for k = 1, 3 do local i = (r - 1) * 3 + k; local x = -3.2 + 3.2 * (k - 1); bordo(x, y, 3.08, .42, "verdino", { p = g, sp = .018, se = solo("TB_S" .. i, 1) }); bordo(x, y, 3.08, .42, "verde", { p = g, sp = .04, se = solo("TB_S" .. i, 2) }); colorato("TB_C" .. i, "TB_K" .. i, x - 1.45, y, "Left", g) end
	colorato("TB_D" .. r, "TB_Q" .. r, W / 2 - .20, y, "Right", g) end
-- schede in basso; FAULTS cambia colore quando c'e' qualcosa di attivo
for i, t in ipairs(T.SCHEDE) do local x = -4.2 + 1.2 * (i - 1); bordo(x, -3.27, 1.12, .50, "verdino", { p = g, sp = .018 }); bordo(x, -3.27, 1.12, .50, "verde", { p = g, sp = .045, se = solo("TB_TAB", i) })
	if i == 2 then for k, c in ipairs { "bianco", "giallo", "rosso" } do testo(t, x, -3.27, .125, c, "Center", { p = g, se = solo("TB_ALLARME", k - 1) }) end else testo(t, x, -3.27, .125, "bianco", "Center", { p = g, lar = i == 5 and .92 or 1 }) end end
vetro(W, H, f, .35)      -- in DCS il riflesso pieno copriva il testo
