-- Pagina inferiore dei quattro schermi anteriori, uguale su PFD e TSD (richiesta dell'utente): 1 HSI, 2 TER FLW, 3 SA (tabelle NAV, LINK, SYS), 4 ENTITY. La pagina scelta e' <schermo>_PB.
-- o = { f fondo, l prefisso del pilota, pre prefisso della tabella di questo schermo, sch nome dello schermo, yt altezza delle scritte in basso, scala e sposta per HSI e TER FLW, tsd = vero sul TSD }
return function(o)
local l, t, PB, ENT, pi, I = o.l, o.pre, o.sch .. "_PB", o.sch .. "_ENT", math.pi, LIV + 1; local U0 = U; ZONA = "I"
local f = gruppo(0, o.sposta or 0, { p = o.f }); U = U * (o.scala or 1)      -- stesso disegno, ridotto
-- ---------------------------------------------------------------- HSI
local function pag(n, o) return opz(o, { p = f, se = { { PB, n - .5, n + .5 }, unpack(o and o.se or {}) } }) end
local HY, R = -2.30, 1.27
local h = gruppo(0, HY, pag(1)); local c = gruppo(0, 0, { p = h, rot = "P_H" })
for g = 0, 355, 5 do local a, l = g * pi / 180, g % 10 == 0 and .12 or .07; linea({ { R * math.sin(a), R * math.cos(a) }, { (R - l) * math.sin(a), (R - l) * math.cos(a) } }, "bianco", { p = c, sp = g % 30 == 0 and .020 or .013 })
	if g % 30 == 0 then local t = gruppo((R - .25) * math.sin(a), (R - .25) * math.cos(a), { p = c, rot = "P_H", gr = -1 }); testo(({ [0] = "N", [90] = "E", [180] = "S", [270] = "W" })[g] or tostring(g / 10), 0, 0, .13, "bianco", "Center", { p = t }) end end
for g = 45, 315, 45 do local a = g * pi / 180; rett((R + .16) * math.sin(a), (R + .16) * math.cos(a), .045, .045, M_ "bianco", { p = h }) end
local d = gruppo(0, 0, { p = h, rot = "P_H_DTK", se = { { "P_H_OK", .5, 1.5 } } })
linea({ { 0, R - .32 }, { 0, .55 } }, "magenta", { p = d, sp = .026 }); linea({ { 0, -.55 }, { 0, -R + .32 } }, "magenta", { p = d, sp = .026 }); poli({ { 0, R - .30 }, { .07, R - .46 }, { -.07, R - .46 } }, M_ "magenta", { p = d })
linea({ { 0, -.5 }, { 0, .5 } }, "magenta", { p = d, sp = .026, x = "P_H_CDI", gx = .6 }); for _, x in ipairs { -.6, -.3, .3, .6 } do cerchio(x, 0, .025, "bianco", { p = d, n = 12 }) end
local g_ = gruppo(0, 0, { p = h, rot = "P_H_BRG", se = { { "P_H_OK", .5, 1.5 } } }); poli({ { 0, R + .15 }, { .06, R + .02 }, { -.06, R + .02 } }, M_ "ciano", { p = g_ }); linea({ { 0, -R - .02 }, { 0, -R - .14 } }, "ciano", { p = g_, sp = .03 })
local k = gruppo(0, 0, { p = h, rot = "P_H_TRK" }); linea({ { 0, R }, { .05, R - .07 }, { 0, R - .14 }, { -.05, R - .07 }, { 0, R } }, "verde", { p = k, sp = .016 })
local bu = gruppo(0, 0, { p = h, rot = "P_H_BUG", se = { { "P_H_BUG_OK", .5, 1.5 } } }); linea({ { -.11, R + .01 }, { -.11, R + .09 }, { -.04, R + .09 }, { 0, R + .03 }, { .04, R + .09 }, { .11, R + .09 }, { .11, R + .01 } }, "magenta", { p = bu, sp = .018 })
-- sagoma dell'aereo al centro
sagoma_aereo(.32, "bianco", { p = h })
linea({ { 0, R + .02 }, { 0, R + .14 } }, "bianco", { p = h, sp = .022 }); bordo(0, HY + R + .26, .52, .22, "bianco", pag(1, { sp = .016 })); testo(nil, 0, HY + R + .26, .15, "bianco", "Center", pag(1, { testo = "P_HDG" }))
testo(nil, -1.02, -.80, .12, "magenta", "Center", pag(1, { testo = "P_H6A" })); testo(nil, -1.02, -.98, .12, "magenta", "Center", pag(1, { testo = "P_H6B" }))
testo(nil, 1.02, -.80, .12, "bianco", "Center", pag(1, { testo = "P_H2A" })); testo(nil, 1.02, -.98, .12, "bianco", "Center", pag(1, { testo = "P_H3" }))
testo(nil, 2.70, -1.24, .12, "verde", "Right", pag(1, { testo = "P_H1" })); testo(nil, 2.70, -3.42, .12, "bianco", "Right", pag(1, { testo = "P_H7" }))
testo(nil, -2.70, -1.24, .12, "bianco", "Left", pag(1, { testo = "P_H4" })); testo(nil, -2.70, -1.42, .12, "bianco", "Left", pag(1, { testo = "P_H5" }))
testo(nil, -2.70, -3.42, .12, "magenta", "Left", pag(1, { testo = "P_H8" })); testo(nil, -2.70, -3.24, .12, "magenta", "Left", pag(1, { testo = "P_ILS" })); testo(nil, 2.70, -3.24, .12, "giallo", "Right", pag(1, { testo = "P_HMSG" }))
-- TER FLW. Documentato (Flight International 2000): terzo basso dello schermo, profilo lineare dal muso fino a 20 km, si vede quale ostacolo comanda (tesi Gates). Simboli, colori e scritte: scelta nostra, nessuna foto pubblica della pagina.
local Q = dofile(LockOn_Options.script_path .. "avio/mfd.lua")
local x0, W, y0, H = -2.15, 4.3, -3.38, 2.3; local mx, my = x0 + W / 2, y0 + H / 2
local function se2(...) return { p = f, liv = I, se = { { PB, 1.5, 2.5 }, ... } } end
maschera(mx, my, W, H, { p = f, se = { { PB, 1.5, 2.5 } } })
for i = 1, 4 do linea({ { x0 + i * W / 4, y0 }, { x0 + i * W / 4, y0 + H } }, "scuro", se2()) end      -- distanze
for i = 1, Q.N_TF do local w = W / Q.N_TF; local x = x0 + (i - .5) * w
	local function c(da, a, pieno) local o = se2({ "P_TV" .. i, da, a }); o.y, o.gy, o.fondo = "P_TY" .. i, H, pieno; return o end
	rett(x, y0 - H * .6, w * 1.02, H * 1.2, M_("verdino", 120), c(.5, 1.5, true)); rett(x, y0 - .02, w * 1.02, .04, M_ "verde", c(.5, 1.5))      -- eco dell'ultima scansione
	rett(x, y0 - .012, w * .6, .024, M_ "verdino", c(1.5, 2.5))                                                                          -- in ombra: resta la misura di prima
end
for i = 1, Q.N_DFP do local o = se2({ "P_TD_ON", .5, 1.5 }); o.px, o.py, o.sp, o.punti = x0 + (i - 1) * W / Q.N_DFP, y0, .020, { { "ZERO", "P_TD" .. (i - 1), 1, H }, { "UNO", "P_TD" .. i, W / Q.N_DFP, H } }; linea({ { 0, 0 }, { W / Q.N_DFP, 0 } }, "magenta", o) end
do local o = se2({ "P_TC_ON", .5, 1.5 }); o.x, o.gx, o.y, o.gy = "P_TC_X", W, "P_TC_Y", H; poli({ { x0 - .07, y0 + .15 }, { x0 + .07, y0 + .15 }, { x0, y0 + .03 } }, M_ "giallo", o) end      -- ostacolo che comanda
local ga = gruppo(x0, y0 + .6 * H, opz(se2(), { rot = "P_T_G" })); linea({ { .20, 0 }, { .95, 0 } }, "bianco", { p = ga, liv = I, sp = .016 })
poli({ { x0 + .19, y0 + .6 * H }, { x0, y0 + .6 * H - .065 }, { x0, y0 + .6 * H + .065 } }, M_ "bianco", se2())
fine_maschera(mx, my, W, H, { p = f, se = { { PB, 1.5, 2.5 } } })
linea({ { x0, y0 + H }, { x0, y0 }, { x0 + W, y0 } }, "grigio", pag(2)); for i = 1, 4 do linea({ { x0 + i * W / 4, y0 }, { x0 + i * W / 4, y0 + .07 } }, "grigio", pag(2)) end
testo("0", x0, y0 - .13, .11, "bianco", "Center", pag(2)); for i = 1, 4 do testo(nil, x0 + i * W / 4, y0 - .13, .11, "bianco", "Center", pag(2, { testo = "P_TR" .. i })) end
for _, q in ipairs { { "P_T1T", -.85, -.76, "ciano" }, { "P_T2T", .45, -.76, "verde" }, { "P_T4T", -.85, -.95, "bianco" }, { "P_T5T", .45, -.95, "bianco" }, { "P_T6T", 1.45, -.95, "ciano" } } do testo(nil, q[2], q[3], .12, q[4], "Center", pag(2, { testo = q[1] })) end
testo(nil, 2.70, -.76, .12, "verde", "Right", pag(2, { testo = "P_T3T" })); testo(nil, 2.70, -.95, .11, "grigio", "Right", pag(2, { testo = "P_TS" }))
-- FLY UP
local fu = gruppo(0, -1.52, pag(2, { se = { { "P_TFU", .5, 1.5 } } })); rett(0, 0, 1.35, .58, M_ "nero", { p = fu }); bordo(0, 0, 1.35, .58, "rosso", { p = fu, sp = .028 }); testo("FLY UP", 0, .10, .21, "rosso", "Center", { p = fu }); testo(nil, 0, -.17, .11, "giallo", "Center", { p = fu, testo = "P_TFUT" })
U = U0; local function su(a, b, q) return opz({ p = o.f, se = { { PB, a, b }, unpack(q and q.se or {}) } }, (function() local r = opz(q); r.se = nil; return r end)()) end
-- ---------------------------------------------------------------- SA ed ENTITY: struttura del formato TAC (pagina_tsd.lua)
do local sa = gruppo(0, 0, su(2.5, 4.5)); local H, PA, MX = .115, .172, 2.76; local function p(q) return opz({ p = sa }, q) end
-- riga dei messaggi in tre caselle: da qui la pagina inferiore
for _, q in ipairs(o.tsd and { { -2.40, .66 }, { .02, 4.06 }, { 2.43, .62 } } or { { -2.40, .66 }, { .365, 4.75 } }) do bordo(q[1], -1.31, q[2], .19, "bianco", p { sp = .014 }) end
testo(nil, -2.40, -1.31, .105, "verde", "Center", p { testo = t .. "TAB" }); testo(nil, o.tsd and .02 or .365, -1.31, .105, "giallo", "Center", p { testo = l .. "MSG" }); if o.tsd then testo(nil, 2.43, -1.31, .105, "verde", "Center", p { testo = l .. "NMT" }) end
-- tabella: intestazione gialla, riga attiva su fondo viola
rett(0, -1.52, 5.44, .165, M_ "viola", p { y = t .. "SEL", gy = -.175, se = { { t .. "SEL", .5, 9 } } })
for i = 1, Q.RIGHE do for j, x in ipairs { -2.68, .10, .82, 1.80, 2.68, -1.85 } do testo(nil, x, -1.52 - (i - 1) * .175, H, i == 1 and "giallo" or "verde", (j == 1 or j == 6) and "Left" or "Right", p { testo = t .. "G" .. i .. "_" .. j }) end end
bordo(0, -1.52, 5.45, .168, "giallo", p { y = t .. "BOX", gy = -.175, sp = .014, se = { { t .. "BOX", .5, 9 } } })      -- traccia scelta in TABLE
linea({ { -MX, -2.72 }, { MX, -2.72 } }, "viola", p { sp = .02 })
-- riquadro verde in basso a sinistra: stato e scelta della tabella
bordo(-1.52, -3.20, 2.36, .80, "verdino", p()); for _, y in ipairs { -3.02, -3.24, -3.40 } do linea({ { -2.70, y }, { -.34, y } }, "verdino", p()) end
testo(nil, -2.62, -2.91, H, "verde", "Left", p { testo = l .. "F1" }); testo(nil, -2.62, -3.13, H, "verde", "Left", p { testo = l .. "F2" })
for i, n in ipairs { "WPT", "MKPT", "TGT", "LINK", "SYS" } do local x = -2.70 + (i - .5) * .472; testo(n, x, -3.50, .105, "verde", "Center", p()); bordo(x, -3.50, .42, .155, "giallo", p { sp = .014, se = { { t .. "TABN", i - .5, i + .5 } } }) end
for i = 1, 4 do testo(nil, .30, -2.92 - (i - 1) * PA, H, "verde", "Left", p { testo = l .. "N" .. i }) end
end
-- ---------------------------------------------------------------- scritte dei tasti: solo quelle della pagina aperta, riquadro sulla pagina in uso
for i, n in ipairs { "HSI", "TER FLW", "SA", "ENTITY" } do local x = -2.36 + .945 * (i - 1); testo(n, x, o.yt, .115, "verde", "Center", { p = o.f, se = i == 4 and { { ENT, .5, 1.5 } } or nil }); bordo(x, o.yt, #n * .087 + .10, .2, "verde", su(i - .5, i + .5)) end
for i, n in ipairs { "ENG", "SYS" } do testo(n, -2.36 + .945 * (i + 3), o.yt, .115, "verde", "Center", { p = o.f }) end      -- 11 e 12: pagine a schermo intero (pagina_motori.lua)
local CHIUSO = o.tsd and { l .. "OVM", -.5, .5 } or nil
for i = 1, 4 do local y = 3.15 - .9 * (i + 3); local ch = i == 1 and CHIUSO or nil; ZONA = i == 1 and "S" or "I"      -- tasti 17-20 e 25-28; sul TSD 17 e 25 a menu OVLY aperto sono MARKS e COMPASS
	local cr = { "P_CR", 1.5, 2.5 }      -- CRS e +10/-10 solo con TACAN o VOR; la prua si regola con la manopola HDG (scelta dell'utente)
	if i < 3 then verticale("CRS", -2.90, y - .06, .105, "verde", su(.5, 1.5, { se = { cr, ch } })); freccia(-2.90, y + .24, i == 1 and 1 or -1, "verde", su(.5, 1.5, { se = { cr, ch } })) else verticale(i == 3 and "+10" or "-10", -2.90, y, .105, "verde", su(.5, 1.5, { se = { cr } })) end
	verticale(i < 3 and "MIN" or "CLR", 2.90, y - .06, .105, "verde", su(1.5, 2.5, { se = { ch } })); freccia(2.90, y + .24, i % 2 == 1 and 1 or -1, "verde", su(1.5, 2.5, { se = { ch } })) end
ZONA = "I"; verticale("TAB", -2.90, -1.35, .105, "verde", su(2.5, 4.5)); for i = 1, 2 do freccia(-2.90, -1.35 - .9 * i, i == 1 and 1 or -1, "verde", su(2.5, 4.5, { se = { { t .. "FR", .5, 1.5 } } })) end      -- 18, 19 e 20
ZONA = "S"
end
