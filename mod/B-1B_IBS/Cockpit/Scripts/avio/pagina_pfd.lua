-- PFD. Posizioni e colori misurati sulla foto del 21/01/2014 (B-1_cockpit_12189640256): assetto a tutta larghezza nella meta' alta, colonne piu' scure per velocita' e quota,
-- scala del rollio in basso, prua a nastro in alto, scala della velocita' verticale all'estrema destra, HSI sotto a destra e scritte dei tasti verdi e verticali.
dofile(LockOn_Options.script_path .. "avio/disegno.lua")
local f = fondo(6, 8); local pi = math.pi; local I = LIV + 1; local SCH = LUMINOSITA:sub(5); ZONA = "S"      -- pagina superiore: assetto, colonne e righe sotto; ZONA e' letta da disegno.lua
local function p(o) return opz({ p = f }, o) end
local function q_(o) return opz({ p = f, liv = I }, o) end
-- ---------------------------------------------------------------- assetto
local CX, CY, G = 0, 1.85, .085                 -- pollici per grado
local BASSO, ALTO = .02, 3.96
maschera(0, (ALTO + BASSO) / 2, 5.94, ALTO - BASSO, { p = f })
local r = gruppo(CX, CY, q_ { rot = "P_ROLL" })
local b = gruppo(0, 0, { p = r, y = "P_BECC", gy = -G, liv = I })
local function s_(o) return opz({ p = b, liv = I }, o) end
rett(0, 9, 14, 18, M_ "blu", s_()); rett(0, -9, 14, 18, M_ "marrone", s_())
for _, q in ipairs { { 9, "blu" }, { -9, "marrone" } } do luce(0, q[1], 14, 18, q[2], s_ { op = "GUA_" .. SCH .. "_S" }) end      -- GAIN, BRT e CON sopra il normale: cielo e terra piu' chiari
linea({ { -7, 0 }, { 7, 0 } }, "bianco", s_ { sp = .028 })
fine_maschera(0, (ALTO + BASSO) / 2, 5.94, ALTO - BASSO, { p = f })
-- scala di beccheggio in una finestra sua, per non coprire la prua e l'arco del rollio
maschera(0, 1.79, 2.9, 3.54, { p = f }); r = gruppo(CX, CY, q_ { rot = "P_ROLL" }); b = gruppo(0, 0, { p = r, y = "P_BECC", gy = -G, liv = I })
-- come nella foto ravvicinata (fornita dall'utente): sopra l'orizzonte righe piene, con dente in giu' ai 5 gradi; sotto righe tratteggiate un poco cadenti, dente interno in su e segno meno
for g = 2.5, 90, 2.5 do if g <= 30 or g % 5 == 0 then for _, d in ipairs { -1, 1 } do
	local y, da, a = g * G, .15, g % 10 == 0 and .60 or g % 5 == 0 and .44 or .27; local o = s_ { sp = .016 }
	linea(g % 10 == 5 and { { d * da, y }, { d * a, y }, { d * a, y - .06 } } or { { d * da, y }, { d * a, y } }, "bianco", o)
	if g % 5 ~= 0 then linea({ { d * da, -y }, { d * a, -y } }, "bianco", o) else
		linea({ { d * da, -y + .06 }, { d * (da + .02), -y }, { d * (da + .10), -y - .008 } }, "bianco", o); for x = da + .17, a - .05, .165 do linea({ { d * x, -y - (x - da) * .09 }, { d * (x + .10), -y - (x + .10 - da) * .09 } }, "bianco", o) end end
	if g % 10 == 0 then testo(tostring(g), d * (a + .17), y, .125, "bianco", "Center", s_()); testo("-" .. g, d * (a + .20), -y - .04, .125, "bianco", "Center", s_()) end
end end end
fine_maschera(0, 1.79, 2.9, 3.54, { p = f }); maschera(0, (ALTO + BASSO) / 2, 5.94, ALTO - BASSO, { p = f }); r = gruppo(CX, CY, q_ { rot = "P_ROLL" })
-- scala del rollio in basso, indice che gira con l'orizzonte
local RR = 1.43
for _, g in ipairs { -60, -45, -30, -20, -10, 0, 10, 20, 30, 45, 60 } do local a, l = pi + g * pi / 180, (g % 30 == 0) and .15 or .09; linea({ { CX + RR * math.sin(a), CY + RR * math.cos(a) }, { CX + (RR + l) * math.sin(a), CY + (RR + l) * math.cos(a) } }, "bianco", q_ { sp = .018 }) end
poli({ { 0, -RR + .02 }, { .075, -RR + .17 }, { -.075, -RR + .17 } }, M_ "bianco", { p = r, liv = I })
-- colonne laterali piu' scure
rett(-2.32, 2, 1.26, 4, M_("nero", 115), q_()); rett(2.32, 2, 1.26, 4, M_("nero", 115), q_())
-- nastro della prua
rett(0, 3.76, 2.6, .36, M_("nero", 95), q_())
fine_maschera(0, (ALTO + BASSO) / 2, 5.94, ALTO - BASSO, { p = f })
maschera(0, 3.76, 2.6, .38, { p = f }); local hn = gruppo(0, 3.76, q_ { x = "P_HT_SP" })
for i = 1, 7 do local x = (i - 4) * .46; testo(nil, x, .06, .115, "bianco", "Center", { p = hn, liv = I, testo = "P_HT" .. i }); linea({ { x, -.17 }, { x, -.06 } }, "bianco", { p = hn, liv = I }); linea({ { x + .23, -.17 }, { x + .23, -.10 } }, "bianco", { p = hn, liv = I }) end
fine_maschera(0, 3.76, 2.6, .38, { p = f })
rett(0, 3.79, .5, .25, M_ "nero", p()); linea({ { -.25, 3.915 }, { .25, 3.915 }, { .25, 3.665 }, { .06, 3.665 }, { 0, 3.585 }, { -.06, 3.665 }, { -.25, 3.665 }, { -.25, 3.915 } }, "bianco", p { sp = .016 }); testo(nil, 0, 3.79, .16, "bianco", "Center", p { testo = "P_HDG" })
-- simbolo dell'aereo (due barre bianche con dente interno e punto, dalla foto ravvicinata; le estremita' verdi non sono riprodotte: significato ignoto), direttore, vettore di volo
for _, q in ipairs { { "nero", .03 }, { "bianco", 0 } } do local m, k = M_(q[1]), q[2]; for _, s in ipairs { -1, 1 } do rett(CX + s * .645, CY, .59 + k, .05 + k, m, p { simbolo = true }); rett(CX + s * .375, CY - .055, .05 + k, .11 + k, m, p { simbolo = true }) end; rett(CX, CY, .075 + k, .075 + k, m, p { simbolo = true }) end
linea({ { 0, -.7 }, { 0, .7 } }, "magenta", p { px = CX, py = CY, sp = .026, x = "P_FD_X", gx = .75, se = { { "P_FD", .5, 1.5 } } })
linea({ { -.7, 0 }, { .7, 0 } }, "magenta", p { px = CX, py = CY, sp = .026, y = "P_FD_Y", gy = .75, se = { { "P_FDP", .5, 1.5 } } })
local v = gruppo(CX, CY, p { x = "P_FPV_X", y = "P_FPV_Y", gx = G, gy = G }); cerchio(0, 0, .075, "verde", { p = v, n = 24, sp = .016 }); for _, q in ipairs { { -.2, 0, -.075, 0 }, { .075, 0, .2, 0 }, { 0, .075, 0, .16 } } do linea({ { q[1], q[2] }, { q[3], q[4] } }, "verde", { p = v, sp = .016 }) end
-- scale di localizzatore e sentiero
for _, q in ipairs { -.8, -.4, .4, .8 } do cerchio(q, .17, .03, "bianco", p { n = 12, se = { { "P_LOC", .5, 1.5 } } }); cerchio(1.44, CY + q, .03, "bianco", p { n = 12, se = { { "P_GSI", .5, 1.5 } } }) end
linea({ { 0, .10 }, { 0, .24 } }, "bianco", p { se = { { "P_LOC", .5, 1.5 } } }); linea({ { 1.37, CY }, { 1.51, CY } }, "bianco", p { se = { { "P_GSI", .5, 1.5 } } })
poli({ { 0, .25 }, { .055, .17 }, { 0, .09 }, { -.055, .17 } }, M_ "magenta", p { x = "P_LOC_X", gx = .8, se = { { "P_LOC", .5, 1.5 } } })
poli({ { 1.44, CY + .08 }, { 1.495, CY }, { 1.44, CY - .08 }, { 1.385, CY } }, M_ "magenta", p { y = "P_GSI_Y", gy = .8, se = { { "P_GSI", .5, 1.5 } } })
-- ---------------------------------------------------------------- colonne laterali
-- Misurate sulle due PFD accese della foto 12189640256: a sinistra incidenza e velocita' affiancate con un riquadro doppio, barra rossa della velocita' minima, arco dei g e Mach; a destra quota e velocita' verticale.
-- Conferma in volo: video youtube HdJHeCysc0k, 126-142 s. Letture dedotte dalla spaziatura (cifre sfocate): incidenza ogni 2 gradi, velocita' ogni 25 nodi (tacche ogni 5), quota ogni 500 piedi, lette nella foto ravvicinata.
local SEMI = 1.08
local function nastro(n, k, ps, x1, x2, x, al, xt, div, destra)          -- numeri e tacche che scorrono fra x1 e x2
	local xm, w = (x1 + x2) / 2, x2 - x1; maschera(xm, CY, w, 2 * SEMI, { p = f }); local g = gruppo(0, CY, q_ { y = n .. "_SP" }); local o = { p = g, liv = I }
	for i = 1, k do local y = (i - (k + 1) / 2) * ps; testo(nil, x, y, .125, "bianco", al, opz(o, { testo = n .. i })); for d = 0, div - 1 do local l = d == 0 and .09 or .055; local a = destra and xt + .09 - l or xt; linea({ { a, y + d * ps / div }, { a + l, y + d * ps / div } }, "bianco", opz(o, { sp = .015 })) end end
	fine_maschera(xm, CY, w, 2 * SEMI, { p = f })
end
for _, y in ipairs { 3.46, 3.02 } do for _, x in ipairs { -2.36, 2.36 } do rett(x, y, 1.26, .05, M_("nero", 70), p()) end end      -- divisori sopra i nastri
nastro("P_AA", 7, .43, -2.97, -2.49, -2.74, "Center", -2.58, 2); nastro("P_V", 7, .54, -2.40, -1.86, -2.00, "Right", -1.95, 5, true); nastro("P_Q", 5, .68, 1.74, 2.62, 2.54, "Right", 1.84, 2)
for _, x in ipairs { -1.86, 1.84 } do linea({ { x, CY + SEMI }, { x, CY - SEMI } }, "bianco", p { sp = .02 }) end      -- bordo della scala: ci finiscono le tacche, la punta del riquadro e V1/VR/V2 (richiesta dell'utente)
do local v = {}; for i = -12, 12 do local u = i / 24 * pi; v[#v + 1] = { -2.58 + .08 * (1 - 1.95 * math.abs(math.cos(u)) ^ 1.7), 3.19 + .06 * math.sin(3 * u) } end; linea(v, "bianco", p { sp = .016 }) end      -- alfa sopra la scala dell'incidenza (richiesta dell'utente); il carattere non ha lettere greche
-- barre rosse appoggiate alle tacche di velocita' e incidenza (richiesta dell'utente, come sul 737): tratteggiate poco prima del limite (20 nodi, 2 gradi), piene oltre
for _, q in ipairs { { "P_VR_Y", 1, -1.82 }, { "P_VO_Y", -1, -1.82 }, { "P_AL_Y", -1, -2.45 } } do local s, x = q[2], q[3]      -- s = verso del tratteggio: in su per lo stallo, in giu' per overspeed e incidenza
	maschera(x, CY, .08, 2 * SEMI, { p = f }); local g = gruppo(0, CY, q_ { y = q[1] }); local o = { p = g, liv = I }
	rett(x, -s * 1.3, .07, 2.6, M_ "rosso", o); for i = 1, 4 do rett(x, s * (i * .108 - .03), .07, .06, M_ "rosso", o) end
	fine_maschera(x, CY, .08, 2 * SEMI, { p = f })
end
local function cornice(x1, x2, h, punta)       -- riquadro nero ad angoli smussati; punta = sporgenza della freccia, positiva a destra, negativa a sinistra
	local a, t = h / 2, .07; rett((x1 + x2) / 2, CY, x2 - x1 - .03, h - .03, M_ "nero", p()); local v = {}
	local function freccia_(x, su) local d = punta > 0 and 1 or -1; poli(d > 0 and { { x - .03, CY + .075 }, { x + punta - .005, CY }, { x - .03, CY - .075 } } or { { x + .03, CY + .075 }, { x + .03, CY - .075 }, { x + punta + .005, CY } }, M_ "nero", p()); v[#v + 1] = { x, CY + su * .065 }; v[#v + 1] = { x + punta, CY }; v[#v + 1] = { x, CY - su * .065 } end
	for _, q in ipairs { { x1 + t, CY + a }, { x2 - t, CY + a }, { x2, CY + a - t } } do v[#v + 1] = q end; if punta > 0 then freccia_(x2, 1) end
	for _, q in ipairs { { x2, CY - a + t }, { x2 - t, CY - a }, { x1 + t, CY - a }, { x1, CY - a + t } } do v[#v + 1] = q end; if punta < 0 then freccia_(x1, -1) end
	v[#v + 1] = { x1, CY + a - t }; v[#v + 1] = { x1 + t, CY + a }; linea(v, "bianco", p { sp = .024 })
end
cornice(-2.97, -1.96, .34, .10); linea({ { -2.48, CY + .17 }, { -2.48, CY - .17 } }, "bianco", p { sp = .018 })
testo(nil, 0, -.54, .12, "ciano", "Center", p { testo = "P_BMSG" }); testo(nil, 0, -.54, .12, "giallo", "Center", p { testo = "P_BNO" })
for _, s in ipairs { 1, -1 } do poli(s > 0 and { { -2.74, CY + .24 }, { -2.68, CY + .17 }, { -2.80, CY + .17 } } or { { -2.80, CY - .17 }, { -2.68, CY - .17 }, { -2.74, CY - .24 } }, M_ "bianco", p()) end
testo(nil, -2.52, CY, .12, "bianco", "Right", p { testo = "P_ALFA" }); testo(nil, -2.00, CY, .165, "bianco", "Right", p { testo = "P_CAS" })
cornice(1.94, 2.60, .34, -.10); testo(nil, 2.56, CY, .15, "bianco", "Right", p { testo = "P_ALT" })
-- valore comandato o preparato, sempre magenta, sopra ogni nastro; sulla scala una freccia vuota col solo bordo (richiesta dell'utente, come sul 737)
for _, q in ipairs { { "P_CMD_V", -1.90 }, { "P_SEL_V", -1.90 }, { "P_CMD_Q", 2.56 }, { "P_SEL_Q", 2.56 } } do testo(nil, q[2], 3.24, .135, "magenta", "Right", p { testo = q[1] }) end
for _, q in ipairs { { "V", -1.85, 1 }, { "Q", 1.83, -1 } } do local x, d = q[2], q[3]      -- x = punta, d = verso del corpo
	linea({ { x, CY }, { x + d * .09, CY + .075 }, { x + d * .32, CY + .075 }, { x + d * .32, CY - .075 }, { x + d * .09, CY - .075 }, { x, CY } }, "magenta", p { y = "P_BUG_" .. q[1] .. "Y", gy = 1, sp = .013, se = { { "P_BUG_" .. q[1], .5, 2.5 } } }) end
-- G in alto, Mach sotto il nastro come sul 737 (richiesta dell'utente; nella foto li' c'e' un arco con 1.0)
testo(nil, -1.90, 3.72, .135, "bianco", "Right", p { testo = "P_G" }); testo(nil, -2.00, .46, .145, "bianco", "Right", p { testo = "P_MACH" })
-- velocita' di decollo calcolate dalla CDU, solo con le ruote a terra (richiesta dell'utente, disegno nostro)
for i, s in ipairs { "V1", "VR", "V2" } do local se = { { "P_VM" .. i, .5, 1.5 } }
	linea({ { -1.87, CY }, { -1.74, CY } }, "verde", p { y = "P_VM" .. i .. "Y", gy = 1, se = se, sp = .028 }); testo(s, -1.71, CY, .135, "verde", "Left", p { y = "P_VM" .. i .. "T", gy = 1, se = se }) end
-- velocita' verticale: scala 6 2 1 0 1 2 6 all'estrema destra
linea({ { 2.93, CY - 1.22 }, { 2.93, CY + 1.22 } }, "bianco", p { sp = .012 })
for _, q in ipairs { { 1, .48 }, { 2, .77 }, { 6, 1.15 } } do for _, s in ipairs { 1, -1 } do testo(tostring(q[1]), 2.76, CY + s * q[2], .11, "bianco", "Center", p()); linea({ { 2.84, CY + s * q[2] }, { 2.93, CY + s * q[2] } }, "bianco", p()) end end
for _, y in ipairs { .24, .625, .96 } do for _, s in ipairs { 1, -1 } do linea({ { 2.88, CY + s * y }, { 2.93, CY + s * y } }, "bianco", p()) end end
linea({ { 2.61, 0 }, { 2.69, 0 }, { 2.85, 0 }, { 2.93, 0 } }, "bianco", p { px = 0, py = CY, sp = .022, punti = { { "P_PV_X", "ZERO" }, { "P_PV_X2", "ZERO" }, { "P_PV_X3", "P_VV_Y" }, { "P_PV_X4", "P_VV_Y" } } })      -- dal riquadro della quota alla scala, estremi orizzontali (disegno dell'utente)
testo(nil, 2.90, .40, .12, "bianco", "Right", p { testo = "P_VVI" }); testo(nil, 2.70, -.13, .125, "bianco", "Right", p { testo = "P_RALT" })
rett(0, .98, 1.02, .24, M_ "nero", p { se = { { "P_MINALT", .5, 1.5 } } }); bordo(0, .98, 1.02, .24, "giallo", p { se = { { "P_MINALT", .5, 1.5 } } }); testo("MIN ALT", 0, .98, .16, "giallo", "Center", p { se = { { "P_MINALT", .5, 1.5 } } })
-- righe sotto l'assetto: sorgente, modi dell'autopilota, avvisi
testo(nil, 0, -.13, .12, "bianco", "Center", p { testo = "P_SRC" }); testo(nil, 2.70, .13, .125, "magenta", "Right", p { testo = "P_QNH" }); testo(nil, 2.08, -.13, .12, "magenta", "Right", p { testo = "P_MIN_T" })
for i, x in ipairs { -2.35, -.85, .85, 2.2 } do testo(nil, x, -.36, .12, "verde", "Center", p { testo = "P_A" .. i }) end; testo(nil, 0, -.57, .125, "giallo", "Center", p { testo = "P_AMSG" })
for i = 1, 3 do testo(nil, -2.70, -.42 - i * .175, .12, "ciano", "Left", p { testo = "P_TC" .. i }) end
-- pagina inferiore: HSI, TER FLW, SA o ENTITY, uguale sul TSD
dofile(LockOn_Options.script_path .. "avio/pagina_bassa.lua") { f = f, l = LATO .. "_", pre = LATO .. "P_", sch = SCH, yt = -3.83 }
dofile(LockOn_Options.script_path .. "avio/pagina_motori.lua") { f = f, sch = SCH, conf = -.68, yt = -3.83 }
dofile(LockOn_Options.script_path .. "avio/pagina_carburante.lua") { f = f, sch = SCH, conf = -.68, yt = -3.83 }
-- confine fra le due pagine a y = -.68; a sinistra scende sotto le tre righe del TACAN, a destra sotto la scritta MIN
veli(f, { S = { { -3, -.68, 3, 4 }, { -3, -1.06, -1.72, -.68 }, { 2.78, -1.06, 3, -.68 } }, I = { { -3, -4, 3, -1.06 }, { -1.72, -1.06, 2.78, -.68 } } }); vetro(6, 8, f)
