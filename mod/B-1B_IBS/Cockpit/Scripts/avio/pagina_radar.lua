-- Schermo radar dell'OSO, 7,6 x 6,6 pollici. Formato del video (168 s): settore, archi di distanza e linea al centro. Simboli e scritte sono una scelta nostra (radar.lua, oso.lua).
-- L'immagine e' fatta di righe di testo: ogni lettera del carattere scr_radar.dds e' una macchia sfumata di un tono, larga due punti, che si somma alle vicine: il risultato e' continuo, senza quadretti (strumenti/radar_toni.py) e ogni stringa e' un tratto di riga. radar.lua calcola i toni e riscrive solo i tratti cambiati.
-- Regola: niente deve uscire dallo schermo. La misura e' in prove/collaudo_retro.lua. BORDO = margine lasciato alla cornice, che ha lo smusso di 0,11 pollici.
dofile(LockOn_Options.script_path .. "avio/disegno.lua")
local O, R = dofile(LockOn_Options.script_path .. "avio/oso.lua"), dofile(LockOn_Options.script_path .. "avio/radar.lua")
local W, H = 7.6, 6.6; local f = fondo(W, H); local function p(o) return opz({ p = f }, o) end
local V, A, RG = R.VERTICE, R.SETT, R.RAGGIO; local function pt(r, a) return { r * math.sin(a), r * math.cos(a) } end
local QUAD = { 0, 1, 2, 0, 2, 3 }
local function rete(V_, T_, I_, m, o)            -- ceTexPoly con vertici e coordinate liberi
	local e = CreateElement "ceTexPoly"; local v = {}; for i, q in ipairs(V_) do v[i] = { q[1] * U, q[2] * U } end; e.vertices, e.tex_coords, e.indices, e.material, e.init_pos = v, T_, I_, m, { 0, 0, 0 }; if o.somma then e.additive_alpha = true end; aggiungi(e, o)
end
-- ---------------------------------------------------------------- immagine
local SEGNI = {}; for i = 1, 80 do SEGNI[i] = { 0, 32, 32 } end      -- ordine del foglio: riga per riga; tono t in riga 1 + t % 4, colonna 1 + t / 4, col margine attorno
for t = 0, #R.TONI - 1 do SEGNI[(1 + t % 4) * 16 + math.floor(t / 4) + 2] = { R.TONI:byte(t + 1), 32, 32 } end
local _, tinta = nil, { 96, 255, 60 }; for i = 1, 3 do tinta[i] = math.floor(255 * (tinta[i] / 255) ^ 2.2 + .5) end      -- fosforo, in spazio lineare come disegno.lua
local TONI = MakeFont({ texture = LockOn_Options.script_path .. "avio/scr_radar.dds", size = { 16, 16 }, resolution = { 512, 512 }, default = { 32, 32 }, chars = SEGNI }, { tinta[1], tinta[2], tinta[3], 255 })
local function immagine(g, grp, px, x0, y0, vale)      -- x0 = bordo sinistro, y0 = bordo alto
	local ns = g.nc / g.seg
	for y = 1, g.n do for s = 1, ns do if not vale or vale(y, s) then
		local e = CreateElement "ceStringPoly"; e.material, e.alignment, e.init_pos = TONI, "LeftCenter", { (x0 + ((s - 1) * g.seg - .5) * px) * U, (y0 - (y - .5) * px) * U, 0 }
		e.stringdefs, e.formats = { 2 * px * U, 2 * px * U, -px * U, 0 }, { "%s" }; e.additive_alpha = true; aggiungi(e, { p = grp, testo = "RR_" .. g.k .. (y - 1) * ns + s, op = "RR_VID" }) end end end
end
-- ---------------------------------------------------------------- settore
local sett = gruppo(0, V, p { se = { { "RR_ON", .5, 1.5 } } }); local R0 = .12
do local px = RG / R.RB.n; immagine(R.RB, sett, px, -R.RB.nc / 2 * px, RG, R.tratto) end
local linea_ = gruppo(0, 0, { p = sett, rot = "RR_SW" })
for k, s in ipairs { -1, 1 } do rete({ pt(RG, 0), pt(RG, s * .035), pt(.1, s * .035), pt(.1, 0) }, { { .5, .5 }, { 1, .5 }, { 1, .5 }, { .5, .5 } }, QUAD, M_("fosforo", 40, "tenda"), { p = linea_, op = "LUM_RADAR", somma = true, se = { { "RR_DIR", k - .5, k + .5 } } }) end      -- scia breve dietro la linea
linea({ pt(R0, 0), pt(RG, 0) }, "fosforo", { p = linea_, sp = .010, a = 120, se = { { "RR_DIR", .5, 2.5 } } })
-- reticolo sottile, sopra l'immagine senza coprirla: archi ai quarti di scala, centro, bordi, tacche ogni dieci gradi
for i = 1, 4 do local r = RG * i / 4; local v = {}; for k = 0, 40 do v[#v + 1] = pt(r, -A + 2 * A * k / 40) end; linea(v, "fosforo", { p = sett, sp = i == 4 and .014 or .010, a = i == 4 and 150 or 80 }); local q = pt(r, -A); if i < 4 then testo(nil, q[1] - .05, q[2] - .07, .10, "fosforo", "Right", { p = sett, testo = "RR_SC" .. i, alone = "nero" }) end end
testo(nil, .06, RG + .10, .10, "fosforo", "Left", { p = sett, testo = "RR_SC4", alone = "nero" })
linea({ pt(R0, 0), pt(RG, 0) }, "fosforo", { p = sett, sp = .010, a = 60 }); for _, s in ipairs { -1, 1 } do linea({ pt(R0, s * A), pt(RG, s * A) }, "fosforo", { p = sett, sp = .014, a = 150 }) end
for k = -5, 5 do local a = k * math.pi / 18; linea({ pt(RG, a), pt(RG + (k % 3 == 0 and .09 or .05), a) }, "fosforo", { p = sett, sp = .012, a = 150 }) end

-- ---------------------------------------------------------------- immagine quadrata (MAP, HI-RES e DBS)
local quad = gruppo(0, R.YQ, p { se = { { "RR_ON", 1.5, 2.5 } } }); local L = R.LQ
immagine(R.QD, quad, L / R.QD.n, -L / 2, L / 2)
local function tratto_(n, g, o) linea({ { 0, 0 }, { 0, 0 } }, o.c or "fosforo", opz(o, { p = g, punti = { { n .. "X1", n .. "Y1" }, { n .. "X2", n .. "Y2" } } })) end      -- linea con gli estremi nei parametri
tratto_("RR_Q", quad, { sp = .010, a = 130, se = { { "RR_QS", .5, 1.5 } } })      -- direzione dell'antenna mentre dipinge
bordo(0, 0, L, L, "fosforo", { p = quad, sp = .012, a = 150 })
for k = -3, 3 do for _, s in ipairs { -1, 1 } do local q = k * L / 8; linea({ { q, s * L / 2 }, { q, s * (L / 2 + .07) } }, "fosforo", { p = quad, sp = .012, a = 150 }); linea({ { s * L / 2, q }, { s * (L / 2 + .07), q } }, "fosforo", { p = quad, sp = .012, a = 150 }) end end
-- piano di volo e aeroporti (solo MAP)
for i = 1, O.N_RL do local s = "RR_L" .. i; tratto_(s .. "_", quad, { sp = .016, a = 200, se = { { s .. "_ON", .5, 1.5 } } }) end
-- margine sinistro: nord e scala delle distanze
do local g = gruppo(-3.22, 1.75, { p = quad, rot = "RR_N_R" }); linea({ { 0, -.24 }, { 0, .24 } }, "fosforo", { p = g, sp = .02 }); linea({ { -.08, .10 }, { 0, .24 }, { .08, .10 } }, "fosforo", { p = g, sp = .02 }); testo("N", 0, -.36, .13, "fosforo", "Center", { p = g })
	linea({ { 0, 0 }, { 0, 0 } }, "fosforo", { p = quad, sp = .02, punti = { { "RR_BX1", "RR_BY" }, { "RR_BX2", "RR_BY" } } }); for _, s in ipairs { "RR_BX1", "RR_BX2" } do local t_ = gruppo(0, 0, { p = quad, x = s, y = "RR_BY" }); linea({ { 0, -.05 }, { 0, .05 } }, "fosforo", { p = t_, sp = .02 }) end
	testo(nil, -3.22, -2.12, .11, "fosforo", "Center", { p = quad, testo = "RR_BAR" }) end

-- ---------------------------------------------------------------- simboli
local function mossi(k, m, disegna) for i = 1, m do local s = k .. i; disegna(s, gruppo(0, 0, p { x = s .. "_X", y = s .. "_Y", se = { { s .. "_ON", .5, 3.5 } } })) end end
local function nome_(s, g, st1, st2, d, h) testo(nil, d, 0, h, "fosforo", "Left", { p = g, testo = s .. "_T", alone = "nero", se = { { s .. "_ON", st1 - .5, st1 + .5 } } }); testo(nil, -d, 0, h, "fosforo", "Right", { p = g, testo = s .. "_T", alone = "nero", se = { { s .. "_ON", st2 - .5, st2 + .5 } } }) end
mossi("RR_W", O.N_RW, function(s, g) cerchio(0, 0, .06, "pieno", { p = g, n = 12, sp = .016, alone = "nero" }); nome_(s, g, 1, 2, .11, .10) end)      -- waypoint
mossi("RR_K", O.N_RK, function(s, g) linea({ { 0, .08 }, { .08, 0 }, { 0, -.08 }, { -.08, 0 }, { 0, .08 } }, "fosforo", { p = g, sp = .018, alone = "nero" }); nome_(s, g, 1, 2, .12, .10) end)      -- aeroporti
mossi("RR_G", O.N_OG, function(s, g) rett(0, 0, .085, .085, M_ "pieno", { p = g }); bordo(0, 0, .22, .22, "pieno", { p = g, sp = .02, se = { { s .. "_ON", 1.5, 2.5 } } }) end)      -- GMTI: quadrati pieni; con la cornice = mezzo inseguito
-- radiofaro (GND BCN) o cisterna che risponde (AIR BCN): primo impulso sulla posizione, poi il codice, piu' lontano lungo lo stesso raggio
for i = 1, O.N_RB do local s = "RR_B" .. i; local g = gruppo(0, 0, p { x = s .. "_X", y = s .. "_Y", se = { { s .. "_ON", .5, 2.5 } } }); local r = gruppo(0, 0, { p = g, rot = s .. "_R" })
	for k = 0, R.CODICI do linea({ { 0, 0 }, { 0, 0 } }, "pieno", { p = r, sp = k == 0 and .04 or .026, vero = true, se = k > 0 and { { s .. "_C" .. k, .5, 1.5 } } or nil, punti = { { s .. "_S", s .. "_P" .. k }, { s .. "_D", s .. "_P" .. k } } }) end
	bordo(0, 0, .34, .34, "fosforo", { p = g, sp = .02, se = { { s .. "_F", .5, 1.5 } } })      -- quello scelto
	nome_(s, g, 1, 2, .22, .11) end
mossi("RR_T", O.N_RT, function(s, g) rett(0, 0, .13, .07, M_ "pieno", { p = g }); cerchio(0, 0, .13, "fosforo", { p = g, n = 20, se = { { s .. "_ON", 1.5, 2.5 } } }); bordo(0, 0, .30, .30, "fosforo", { p = g, sp = .03, se = { { s .. "_ON", 2.5, 3.5 } } }) end)      -- cerchio = cisterna, quadro = contatto agganciato
tratto_("RR_V", f, { sp = .018, c = "pieno", se = { { "RR_V_ON", .5, 1.5 } } })      -- rotta del contatto agganciato: un minuto di volo
mossi("RR_I", 1, function(s, g) cerchio(0, 0, .09, "pieno", { p = g, n = 16, sp = .018 }); linea({ { 0, -.15 }, { 0, .15 } }, "pieno", { p = g, sp = .016 }); linea({ { -.15, 0 }, { .15, 0 } }, "pieno", { p = g, sp = .016 }) end)      -- punto dove la guida porta dietro il bersaglio
local c = gruppo(0, 0, p { x = "RR_C_X", y = "RR_C_Y", se = { { "RR_C_ON", .5, 1.5 } } }); for _, s in ipairs { { { -.22, 0 }, { -.06, 0 } }, { { .06, 0 }, { .22, 0 } }, { { 0, .06 }, { 0, .22 } }, { { 0, -.06 }, { 0, -.22 } } } do linea(s, "pieno", { p = c, sp = .016, alone = "nero" }) end
-- ---------------------------------------------------------------- scritte: tre righe sopra e tre sotto l'immagine, fuori dall'immagine quadrata
local X, h = 3.65, .115; local function t(n_, x, y, al, k) testo(nil, x, y, k or h, "fosforo", al, p { testo = "RR_" .. n_, alone = "nero" }) end
t("MODO", -X, 3.10, "Left", .14); t("ANT", -X, 2.90, "Left"); t("EXP", -X + 1.15, 2.90, "Left"); t("STATO", -X, 2.70, "Left")
for i = 1, 3 do t("TK" .. i, X, 3.10 - (i - 1) * .2, "Right"); t("TK" .. i + 3, X - 1.55, 3.10 - (i - 1) * .2, "Right") end
t("CU1", -X, -2.78, "Left"); t("CU2", -X, -2.96, "Left"); t("CU3", -X + 1.6, -2.78, "Left"); t("CU4", -X + 1.6, -2.96, "Left"); t("LEG", X, -2.78, "Right"); t("MSG", X, -2.96, "Right")
-- chi ha lo SLEW (oso.lua, o.ctrl): riquadro pieno = questo schermo; scritta spenta = il pod
do local a, b = { { "RR_CTL", .5, 1.5 } }, { { "RR_CTL", -.5, .5 } }; rett(0, -3.13, .98, .20, M_ "fosforo", p { se = a }); testo("SLEW RDR", 0, -3.13, .12, "nero", "Center", p { se = a }); testo("SLEW TGP", 0, -3.13, .12, "fosforo", "Center", p { se = b }) end
vetro(W, H, f, .3)      -- vano posteriore: solo quattro finestrini piccoli, il riflesso pieno copriva la pagina
