-- Pagina MAP delle postazioni posteriori (LATO "D" = DSO, "O" = OSO), schermo 9,2 x 6,9 pollici: a destra la stessa carta del TSD del pilota, a sinistra la colonna con la tabella scelta coi tasti in basso.
-- Il formato generale (colonna di dati, barra, cerchio, dati agli angoli) viene dal video 8BDG6c7e55s (111-113 e 168 s) e dalla foto 12189267143. Disposizione dei tasti rifatta su richiesta dell'utente (30/12/2026):
-- via le scritte lette nel video ma senza funzione (JUMP, WPN, TGT M/R STA, cursore "?????"); ogni scritta sta accanto al suo tasto e fa quello che fa sul TSD.
dofile(LockOn_Options.script_path .. "avio/disegno.lua")
local Q = dofile(LockOn_Options.script_path .. "avio/mfd.lua"); local l = LATO .. "_"
local ZOOM = 1.25; U = U * ZOOM                   -- stessi disegni del TSD, un quarto piu' grandi
local W, H = 9.2 / ZOOM, 6.9 / ZOOM; local f = fondo(W, H)
local function tx(i) return (i - 5) * 9.2 * .88 / 8 / ZOOM end; local function ty(i) return (4.5 - i) * 6.9 * .86 / 7 / ZOOM end      -- posizione dei tasti (spec_retro.py)
local XC = W / 2 - .10                            -- cornice
local X0, X1, SU, GIU = -1.06, XC - .27, H / 2 - .45, .47 - H / 2; local CX = (X0 + X1) / 2      -- bordi della carta: a destra resta la striscia della scala
dofile(LockOn_Options.script_path .. "avio/carta.lua")(l, f, Q, { cx = CX, cy = (SU + GIU) / 2, su = SU, giu = GIU, mx = (X1 - X0) / 2, senza_cursore = true })
local function p(o) return opz({ p = f }, o) end
local CHIUSO = { l .. "OVM", -.5, .5 }; local A, PA = .10, .152; local ALTO, FONDO = H / 2 - .25, .25 - H / 2
bordo(0, 0, 2 * XC, ALTO - FONDO, "ciano", p { sp = .022 })
linea({ { X0, ALTO }, { X0, FONDO } }, "ciano", p()); linea({ { X1, SU }, { X1, GIU } }, "verdino", p()); for _, y in ipairs { SU, GIU } do linea({ { X0, y }, { XC, y } }, "verdino", p()) end
-- riga sopra la carta: orientamento, prua e velocita'; riga sotto: messaggi e scala
testo(nil, X0 + .08, (ALTO + SU) / 2, A, "verde", "Left", p { testo = l .. "SU" }); testo(nil, XC - .08, (ALTO + SU) / 2, A, "verde", "Right", p { testo = l .. "PD" })
testo(nil, X0 + .08, (GIU + FONDO) / 2, A, "giallo", "Left", p { testo = l .. "MSG" }); testo(nil, XC - .08, (GIU + FONDO) / 2, A, "verde", "Right", p { testo = l .. "NMT" })
-- angoli della carta, come sul TSD: punto scelto, navigazione, aereo
local function targa(sx, a, n, w, on) rett(sx < 0 and X0 + .02 + w / 2 or X1 - .02 - w / 2, a - (n - 1) * PA / 2, w, n * PA + .05, M_("nero", 190), p { se = { { l .. "MAPPA", .5, 9 }, CHIUSO, on } }) end
local YA, YB = SU - .12, GIU + .12; targa(-1, YA, 4, .90, { l .. "E_ON", .5, 1.5 }); targa(1, YA, 6, 1.02); targa(1, YB + 4 * PA, 5, .90)
for i = 1, 4 do testo(nil, X0 + .07, YA - (i - 1) * PA, A, "verde", "Left", p { testo = l .. "E" .. i, se = { CHIUSO } }) end
for i = 1, 6 do testo(nil, X1 - .07, YA - (i - 1) * PA, A, "verde", "Right", p { testo = l .. "A" .. i, se = { CHIUSO } }) end
for i = 1, 5 do testo(nil, X1 - .07, YB + (5 - i) * PA, A, "bianco", "Right", p { testo = l .. "B" .. i, se = { CHIUSO } }) end
-- FREEZE e ZOOM accesi: avviso in alto sulla carta, come sul TSD
for _, q in ipairs { { "GELO", "FREEZE", SU - .16, "giallo" }, { "ZOOM", "ZOOM 2X", SU - .40, "ciano" } } do local o = p { se = { { l .. q[1], .5, 1.5 } } }; rett(CX, q[3], .86, .21, M_("nero", 215), o); testo(q[2], CX, q[3], .125, q[4], "Center", o) end
-- ---------------------------------------------------------------- colonna: tabella, carburante, piano di volo, pod
local g = gruppo(0, 0, p { se = { CHIUSO } }); local XS, XD = -XC + .28, X0 - .08; local function c(o) return opz({ p = g }, o) end
local function riga(y) linea({ { -XC, y }, { X0, y } }, "verdino", c()) end
local y0, passo = 1.98, .21; testo(nil, (-XC + X0) / 2, ALTO - .14, .125, "ciano", "Center", c { testo = l .. "TAB" }); riga(ALTO - .28)
rett((XS + XD) / 2, y0, XD - XS + .08, passo * .92, M_ "viola", c { y = l .. "SEL", gy = -passo, se = { { l .. "SEL", .5, 9 } } })
for i = 1, Q.RIGHE do for j, x in ipairs { XS, XD - 1.02, XD - .62, XD } do testo(nil, x, y0 - (i - 1) * passo, .095, i == 1 and "giallo" or "verde", j == 1 and "Left" or "Right", c { testo = l .. "Q" .. i .. "_" .. j, lar = .86 }) end end
bordo((XS + XD) / 2, y0, XD - XS + .08, passo * .92, "giallo", c { y = l .. "BOX", gy = -passo, sp = .014, se = { { l .. "BOX", .5, 9 } } })
local y = y0 - Q.RIGHE * passo - .04; riga(y); y = y - .17
for _, n in ipairs { "F1", "F2", false, "N1", "N2", "N3", "N4", false } do if n then testo(nil, XS, y, A, "verde", "Left", c { testo = l .. n, lar = .9 }); y = y - .175 else riga(y + .04); y = y - .13 end end
testo("TGT POD", XS, y, A, "arancio", "Left", c { lar = .9 }); testo(nil, XD, y, A, "arancio", "Right", c { testo = l .. "Z1", lar = .9 }); for i = 2, 4 do testo(nil, XS, y - (i - 1) * .175, A, "bianco", "Left", c { testo = l .. "Z" .. i, lar = .9 }) end
-- ---------------------------------------------------------------- scritte dei tasti; riquadro = acceso o pagina aperta
local YT = H / 2 - .13; local function scritta(t, x, y_, o, par, a, b) testo(t, x, y_, A, "verde", "Center", p(o)); if par then bordo(x, y_, #t * .078 + .10, .17, "verde", p { se = { { l .. par, a or .5, b or 1.5 } } }) end end
testo(nil, tx(1), YT, A, "verde", "Center", p { testo = l .. "MAPN" }); bordo(tx(1), YT, .50, .17, "verde", p { se = { { l .. "MAPPA", .5, 9 } } })
scritta("FREEZE", tx(2), YT, nil, "GELO"); scritta("DCTR", tx(3), YT, nil, "DEC", .5, 9); scritta("N UP", tx(4), YT, nil, "SUN", -.5, .5); scritta("OVLY", tx(5), YT, nil, "OVM"); scritta("ZOOM", tx(6), YT, { se = { { l .. "ZOK", .5, 1.5 } } }, "ZOOM")
for i, t in ipairs { "WPT", "MKPT", "TGT", "LINK", "SYS", "ENTITY" } do scritta(t, tx(i), -YT, nil, "TABN", i - .5, i + .5) end
freccia(-XC + .12, ty(3), 1, "verde", c()); freccia(-XC + .12, ty(4), -1, "verde", c())
freccia(XC - .135, ty(1) - .16, 1, "verde", c()); testo(nil, XC - .135, ty(2), .095, "verde", "Center", c { testo = l .. "RNG", lar = .8 }); freccia(XC - .135, ty(3), -1, "verde", c())
-- menu OVLY: un nome accanto a ogni tasto laterale; la colonna della tabella si svuota
local gm = gruppo(0, 0, p { se = { { l .. "OVM", .5, 1.5 } } }); testo("OVERLAYS", (-XC + X0) / 2, ty(6), .125, "ciano", "Center", { p = gm })
for i, o in ipairs(Q.OVERLAY) do local sx = o[1] < 20; local y_ = ty(o[1] - (sx and 12 or 20)); if y_ > SU - .15 then y_ = SU - .15 end; local w = #o[2] * .09 + .12; local x = (sx and -1 or 1) * (XC - .07 - w / 2); local acceso = { { l .. "OV" .. i, .5, 1.5 } }
	rett(x, y_, w, .23, M_("nero", 235), { p = gm }); testo(o[2], x, y_, .115, "grigio", "Center", { p = gm, se = { { l .. "OV" .. i, -.5, .5 } } }); testo(o[2], x, y_, .115, "verde", "Center", { p = gm, se = acceso }); bordo(x, y_, w, .23, "verde", { p = gm, sp = .018, se = acceso }) end
if LATO == "O" then dofile(LockOn_Options.script_path .. "avio/pagina_oso.lua")(f, W, H, tx, ty, YT) end
if SCHERMO_OSO then local l = LUMINOSITA; LUMINOSITA = nil; rett(0, 0, W, H, M_ "grigio", { p = f, nome = "velo", op = "VEL_O" .. SCHERMO_OSO }); LUMINOSITA = l end      -- contrasto basso
vetro(W, H, f, .3)      -- vano posteriore: solo quattro finestrini piccoli, il riflesso pieno copriva la pagina
