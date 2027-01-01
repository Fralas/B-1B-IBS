-- TSD, formato TAC. Struttura: tesi Gates fig. C-30/C-31 (cornice, dati agli angoli, rosa punteggiata, riga dei messaggi, tabella, scritte dei tasti) e tesi Malycke fig. 9;
-- proporzioni e colori dalla foto del 21/01/2014: cornice azzurra, testo verde piccolo, anello interno grigio pieno, riga attiva viola, riquadro verde in basso.
dofile(LockOn_Options.script_path .. "avio/disegno.lua")
local Q = dofile(LockOn_Options.script_path .. "avio/mfd.lua"); local l = LATO .. "_"; local f = fondo(6, 8); local pi = math.pi
local CY, R, LA, GR = Q.CY, Q.R, Q.LATO, Q.GRIGLIA; local I = LIV + 1
local SU, GIU, MX = 3.47, -1.20, 2.76             -- bordi della carta
ZONA = "S"      -- pagina superiore: la carta; ZONA e' letta da disegno.lua
local MP = dofile(LockOn_Options.script_path .. "avio/carta.lua")(l, f, Q, { cx = 0, cy = CY, su = SU, giu = GIU, mx = MX })
-- ---------------------------------------------------------------- cornice e dati agli angoli
local function p(o) return opz({ p = f }, o) end
local BASSO = -1.205; for _, q in ipairs { { "S", 3.71, 1 }, { "I", -3.71, -1 } } do ZONA = q[1]; local d = 2.78 * q[3]; linea({ { -d, BASSO }, { -d, q[2] }, { d, q[2] }, { d, BASSO } }, "ciano", p { sp = .022 }) end; ZONA = "S"      -- cornice in due pezzi, uno per pagina
linea({ { -MX, SU }, { MX, SU } }, "verdino", p())
testo(nil, -1.4, 3.59, .115, "verde", "Center", p { testo = l .. "SU" }); testo(nil, 1.4, 3.59, .115, "verde", "Center", p { testo = l .. "PD" })
local H, PA = .115, .172
local CHIUSO = { l .. "OVM", -.5, .5 }      -- vero quando il menu OVLY e' chiuso
-- dati agli angoli: colorati su una targhetta scura quando c'e' una mappa. La fig. C-31 li ha neri sulla carta, ma in DCS cosi' non si leggono
local function targa(sx, a, n, w, on) local h = n * PA + .06; rett(sx * (2.76 - w / 2), a - (n - 1) * PA / 2, w, h, M_("nero", 190), p { se = { { l .. "MAPPA", .5, 9 }, CHIUSO, on } }) end
targa(-1, 3.34, 4, 1.02, { l .. "E_ON", .5, 1.5 }); targa(1, 3.34, 6, 1.12); targa(-1, -.57, 4, 1.02); targa(1, -.40, 5, 1.02)
local function dato(x, y, c, al, n) testo(nil, x, y, H, c, al, p { testo = l .. n, se = { CHIUSO } }) end
for i = 1, 4 do dato(-2.70, 3.34 - (i - 1) * PA, "verde", "Left", "E" .. i) end      -- simbolo agganciato
for i = 1, 6 do dato(2.70, 3.34 - (i - 1) * PA, "verde", "Right", "A" .. i) end     -- navigazione
for i = 1, 4 do dato(-2.70, -.57 - (i - 1) * PA, "bianco", "Left", "C" .. i) end    -- cursore
for i = 1, 5 do dato(2.70, -.40 - (i - 1) * PA, "bianco", "Right", "B" .. i) end    -- aereo
-- pagina inferiore: HSI, TER FLW, SA o ENTITY, uguale sul PFD; HSI e TER FLW ridotte per stare sotto la mappa
dofile(LockOn_Options.script_path .. "avio/pagina_bassa.lua") { f = f, l = l, pre = l, sch = LUMINOSITA:sub(5), yt = -3.85, scala = .79, sposta = -.704, tsd = true }
-- ---------------------------------------------------------------- scritte dei tasti documentate, solo dove il tasto fa qualcosa; riquadro se attivo
ZONA = "S"
for i, t in pairs { [4] = "DCTR", [5] = "TRKUP" } do local x = -2.36 + .945 * (i - 1); testo(t, x, 3.85, .115, "verde", "Center", p()); bordo(x, 3.85, #t * .087 + .10, .2, "verde", p { se = { { l .. ({ [4] = "DEC", [5] = "SUN" })[i], .5, 9 } } }) end
-- tasto 2: al posto della scritta fissa della fig. C-31 c'e' il nome della mappa in uso (scelta dell'utente), riquadrato se accesa
testo(nil, -1.415, 3.85, .115, "verde", "Center", p { testo = l .. "MAPN" }); for i, t in ipairs(MP and { "MAP", "CHART", "ELEV", "LINE" } or { "ELEV" }) do bordo(-1.415, 3.85, #t * .087 + .10, .2, "verde", p { se = { { l .. "MAPPA", i - .5, i + .5 } } }) end
-- tasti 1 FREEZE e 6 ZOOM (assente alla scala piu' piccola, che non ha fogli piu' fini), 15 FLYTO, 16 INS a sinistra (scelta dell'utente: in basso 11 e 12 sono ENG e SYS)
local XT = function(i) return -2.36 + .945 * (i - 1) end
testo("FREEZE", XT(1), 3.85, .115, "verde", "Center", p()); bordo(XT(1), 3.85, .62, .2, "verde", p { se = { { l .. "GELO", .5, 1.5 } } })
testo("ZOOM", XT(6), 3.85, .115, "verde", "Center", p { se = { { l .. "ZOK", .5, 1.5 } } }); bordo(XT(6), 3.85, .45, .2, "verde", p { se = { { l .. "ZOOM", .5, 1.5 } } })
for _, q in ipairs { { "GELO", "FREEZE", 3.26, "giallo", 1.08, .19 }, { "ZOOM", "ZOOM 2X", 2.99, "ciano", .92, .14 } } do local o = p { se = { { l .. q[1], .5, 1.5 } } }
	rett(0, q[3], q[5], q[6] + .09, M_("nero", 215), o); testo(q[2], 0, q[3], q[6], q[4], "Center", o); if q[1] == "GELO" then bordo(0, q[3], q[5], q[6] + .09, "giallo", opz(o, { sp = .018 })) end end
verticale("FLYTO", -2.90, 1.35, .105, "verde", p { se = { CHIUSO } }); verticale("INS", -2.90, .45, .105, "verde", p { se = { CHIUSO } })
testo(nil, 2.89, 2.25, .105, "verde", "Center", p { testo = l .. "RNG", lar = .8, se = { CHIUSO } }); freccia(2.89, 3.15, 1, "verde", p { se = { CHIUSO } }); freccia(2.89, 1.35, -1, "verde", p { se = { CHIUSO } })
-- ---------------------------------------------------------------- OVLY: menu degli overlay sopra la mappa, un nome accanto a ogni tasto laterale; riquadro verde = acceso
testo("OVLY", -.47, 3.85, .115, "verde", "Center", p()); bordo(-.47, 3.85, .45, .2, "verde", p { se = { { l .. "OVM", .5, 1.5 } } })
local gm = gruppo(0, 0, p { se = { { l .. "OVM", .5, 1.5 } } })
for i, o in ipairs(Q.OVERLAY) do ZONA = o[1] == 26 and "I" or "S"      -- il tasto 26 sta all'altezza della riga dei messaggi: la sua scritta copre la scala
	local sx = o[1] < 20; local y = 3.15 - .9 * (o[1] - (sx and 13 or 21)); local w = #o[2] * .098 + .14; local x = (sx and -1 or 1) * (2.68 - w / 2); local acceso = { { l .. "OV" .. i, .5, 1.5 } }
	rett(x, y, w, .26, M_("nero", 235), { p = gm }); testo(o[2], x, y, .13, "grigio", "Center", { p = gm, se = { { l .. "OV" .. i, -.5, .5 } } }); testo(o[2], x, y, .13, "verde", "Center", { p = gm, se = acceso }); bordo(x, y, w, .26, "verde", { p = gm, sp = .018, se = acceso })
end
ZONA = "S"
dofile(LockOn_Options.script_path .. "avio/pagina_motori.lua") { f = f, sch = LUMINOSITA:sub(5), conf = BASSO, yt = -3.85 }
dofile(LockOn_Options.script_path .. "avio/pagina_carburante.lua") { f = f, sch = LUMINOSITA:sub(5), conf = BASSO, yt = -3.85 }
veli(f, { S = { { -2.80, BASSO, 3, 4 }, { -3, -1.12, -2.80, 4 } }, I = { { -3, -4, 3, BASSO }, { -3, BASSO, -2.80, -1.12 } } }); vetro(6, 8, f)
