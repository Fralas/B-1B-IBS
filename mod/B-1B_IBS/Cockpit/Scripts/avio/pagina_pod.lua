-- Ripresa del pod con simboli e dati: la stessa per la pagina TGT POD dell'OSO (pagina_oso.lua) e per la ripetizione sullo schermo centrale (pag. tablet). g = gruppo; VID, GUA = parametri di opacita' dell'immagine e della copia sommata (GUA puo' mancare).
-- LARGA = mezza larghezza della ripresa in unita' di U: riempie lo schermo, dati e nomi dei tasti stanno sopra l'immagine col contorno nero (richiesta dell'utente). Sullo schermo centrale, che e' 4:3, i lati della ripresa 3:2 escono dal vetro.
-- DCLT (TP_SIM = 0) toglie tutto tranne la ripresa e l'avviso che manca; restituisce il gruppo che sparisce, a cui pagina_oso.lua appende i nomi dei tasti
return function(g, O, A_, VID, GUA, LARGA)
local A = .10; local MX, YC = LARGA, 0; local K, DX = MX / 2.65, 2.65; local MY = MX * A_.ASP; local function video(a, b) return gruppo(0, YC, { p = g, se = { { "TP_CAM", a, b } } }) end
do local l = LUMINOSITA; LUMINOSITA = nil; rett(0, YC, 2 * MX, 2 * MY, M_ "nero", { p = g }); LUMINOSITA = l end      -- fondo sempre pieno, anche a BRT basso
-- "mfd0" e' lo schermo interno della telecamera; sRGB come F-16C e AH-64D. Contrasto negativo = schermo nero, quindi il nero caldo non si puo' fare.
-- La ripresa di DCS arriva velata, azzurrina e troppo pulita: O.STILI (oso.lua) ne da' tinta, contrasto e sporco, diversi per TV e infrarosso (richiesta dell'utente, 30/12/2026; scelta nostra).
-- Sfocatura vera: la stessa immagine disegnata in 24 copie sparse su un disco di raggio TP_SF; l'opacita' 1/k della copia k ne fa la media. TP_SF cresce quando cambiano campo e zoom (autofocus, oso.lua).
do local SPOSTA = {}; for i = 1, 24 do local a, r = i * 2.39996, math.sqrt((i - .5) / 24); SPOSTA[i] = { r * math.sin(a), r * math.cos(a) } end
	for n, stile in ipairs(O.STILI) do if n == O.STILE or O.VIDEO_PROVA then for ir = 0, 1 do local c = stile[ir + 1]
		local k = gruppo(0, 0, { p = video(.5, 2.5), se = { { "TP_IR", ir - .5, ir + .5 }, O.VIDEO_PROVA and { "TP_VAR", n - .5, n + .5 } or nil } })
		local function copia(i, q, opaco, somma) local e = CreateElement "ceTexPoly"; local x, b = MX * U, MY * U
			e.vertices, e.indices, e.tex_coords, e.material = { { -x, b }, { x, b }, { x, -b }, { -x, -b } }, { 0, 1, 2, 0, 2, 3 }, { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 } }, MakeMaterial("mfd0", { c.tinta[1], c.tinta[2], c.tinta[3], opaco }); e.input_space_SRGB = true
			if somma then e.additive_alpha = true end; aggiungi(e, { p = k, nome = ("camera_pod%d_%d_%d%s"):format(n, ir, i, somma and "s" or ""), x = "TP_SF", gx = q[1], y = "TP_SF", gy = q[2], op = somma and GUA or VID, extra = { "set_contrast_raw", c.contrasto }, se = somma and { { GUA, .01, 2 } } or nil }) end      -- la copia sommata (CONT alto) va nascosta quando non serve: a opacita' 0 schiariva lo stesso
		for i, q in ipairs(SPOSTA) do copia(i, q, math.floor(255 / i + .5)) end; if GUA then for i = 1, 6 do copia(i, SPOSTA[4 * i - 1], 43, true) end end
		local w, h = 2 * MX, 2 * MY; local function strato(m, o) figura(0, 0, w, h, m, opz({ p = k, op = VID }, o)) end
		if c.velo > 0 then rett(0, 0, w, h, M_("grigio", c.velo), { p = k, op = VID }) end      -- velo grigio: spegne i colori e abbassa il contrasto
		if c.grana > 0 then for g = 1, 4 do local se, a, b = { { "TP_GR", g - .5, g + .5 } }, g * .37, g * .61; local function uv(z) return { { a + z, b + z }, { a + z + 1.6, b + z }, { a + z + 1.6, b + z + 1.07 }, { a + z, b + z + 1.07 } } end      -- quattro grane che si alternano a caso, una scura e una chiara ciascuna
			strato(M_("nero", c.grana, "video"), { se = se, uv = uv(0) }); strato(M_("bianco", math.floor(c.grana * .25), "video"), { se = se, uv = uv(.23) }) end end
		if c.righe > 0 then strato(M_("nero", c.righe, "righe"), { uv = { { 0, 0 }, { 1, 0 }, { 1, 7.5 }, { 0, 7.5 } } }) end      -- 240 righe
		if c.bordi > 0 then strato(M_("nero", c.bordi, "bordi")) end
	end end end end
for _, q in ipairs { { 0, MY + .04, 2 * MX + .16, .08 }, { 0, -MY - .04, 2 * MX + .16, .08 }, { MX + .04, 0, .08, 2 * MY }, { -MX - .04, 0, .08, 2 * MY } } do local l = LUMINOSITA; LUMINOSITA = nil; rett(q[1], YC + q[2], q[3], q[4], M_ "nero", { p = g }); LUMINOSITA = l end      -- copre cio' che le copie spostate fanno uscire dal riquadro
testo(nil, 0, YC, .16, "giallo", "Center", { p = g, testo = "TP_STBY" })
g = gruppo(0, 0, { p = g, se = { { "TP_SIM", .5, 1.5 } } })      -- da qui in poi tutto sparisce col DCLT (richiesta dell'utente, 30/12/2026)
local v = video(.5, 1.5); local function q(o) return opz({ p = v }, o) end
if GUA then bordo(0, YC, 2 * MX, 2 * MY, "verdino", { p = g }) end
for _, q in ipairs { { MY - .13, .26 }, { -MY + .235, .47 } } do rett(0, q[1], 2 * MX, q[2], M_("nero", 185), { p = g }) end      -- velo scuro sotto le righe dei dati
local function mossi(k, n, c, disegna, a, b) for i = 1, n do local s = k .. i; local e = gruppo(0, 0, q { x = s .. "_X", y = s .. "_Y", gx = MX, gy = MX, se = { { s .. "_ON", a or .5, b or 2.5 } } }); disegna(e); testo(nil, .11, .09, .085, c, "Left", { p = e, testo = s .. "_T", alone = "nero" }) end end
mossi("TP_W", O.N_WP, "ciano", function(e) cerchio(0, 0, .06, "ciano", { p = e, n = 12, alone = "nero" }) end); mossi("TP_K", O.N_MK, "giallo", function(e) linea({ { -.06, -.05 }, { 0, .07 }, { .06, -.05 }, { -.06, -.05 } }, "giallo", { p = e, alone = "nero" }) end)
-- tracce MT: quattro angoli a L attorno al mezzo (oso.lua ne calcola i bordi) e il numero in alto a destra; angoli doppi = traccia scelta
for i = 1, O.N_MT do local s = "TP_MT" .. i
	for _, c in ipairs { { "_XA", "_YA", 1, 1 }, { "_XB", "_YA", -1, 1 }, { "_XA", "_YB", 1, -1 }, { "_XB", "_YB", -1, -1 } } do local dx, dy = c[3], c[4]
		local e = gruppo(0, 0, q { x = s .. c[1], y = s .. c[2], gx = MX, gy = MX, se = { { s .. "_ON", .5, 2.5 } } }); linea({ { .08 * dx, 0 }, { 0, 0 }, { 0, .08 * dy } }, "verde", { p = e, alone = "nero" })
		linea({ { .06 * dx, -.03 * dy }, { -.03 * dx, -.03 * dy }, { -.03 * dx, .06 * dy } }, "verde", { p = e, alone = "nero", se = { { s .. "_ON", 1.5, 2.5 } } })
		if dx < 0 and dy < 0 then testo(nil, .07, .05, .10, "verde", "Left", { p = e, testo = s .. "_T", alone = "nero" }) end end end
-- reticolo: croce appena aperta al centro (in POINT si apre fuori dal quadro stretto); quadro largo = AREA, quadro stretto = POINT. Verde in TV, bianco in infrarosso (scelta dell'utente)
for ir, col in ipairs { "verde", "bianco" } do local r = gruppo(0, 0, { p = video(.5, 1.5), se = { { "TP_IR", ir - 1.5, ir - .5 } } }); local function c(o) return opz({ p = r, alone = "nero" }, o) end
	local function croce(a, bx, by, o) for _, s in ipairs { { { -bx, 0 }, { -a, 0 } }, { { a, 0 }, { bx, 0 } }, { { 0, a }, { 0, by } }, { { 0, -a }, { 0, -by } } } do linea(s, col, c(o)) end end
	croce(.035 * K, .55 * K, .40 * K, { se = { { "TP_TRK", -.5, 1.5 } } }); croce(.12 * K, .55 * K, .40 * K, { se = { { "TP_TRK", 1.5, 2.5 } } })
	bordo(0, 0, .62 * K, .46 * K, col, c { se = { { "TP_TRK", .5, 1.5 } } }); bordo(0, 0, .20 * K, .16 * K, col, c { se = { { "TP_TRK", 1.5, 2.5 } } })
	for i = 1, O.N_RIC do local k = (i - 1) / (O.N_RIC - 1); bordo(0, 0, (.20 + .90 * k) * K, (.16 + .64 * k) * K, col, c { se = { { "TP_RIC", i - .5, i + .5 } } }) end end      -- ricerca col tasto tenuto: il quadrato si allarga fino alle punte
-- chi ha lo SLEW (oso.lua, o.ctrl): riquadro pieno = il pod; scritta sola = il cursore del radar
do local y = MY - .36; local a, b = { { "RR_CTL", -.5, .5 } }, { { "RR_CTL", .5, 1.5 } }; local r = video(.5, 2.5); rett(0, y, .74, .16, M_ "verde", { p = r, se = a }); testo("SLEW TGP", 0, y, .095, "nero", "Center", { p = r, se = a }); testo("SLEW RDR", 0, y, .095, "verde", "Center", { p = r, se = b, alone = "nero" }) end
local NX, NY = DX - .10, MY - .52; local nord = gruppo(NX, NY, q { rot = "TP_N" }); linea({ { 0, -.16 }, { 0, .16 } }, "verde", { p = nord, alone = "nero" }); linea({ { -.05, .08 }, { 0, .16 }, { .05, .08 } }, "verde", { p = nord, alone = "nero" }); testo("N", NX, NY - .26, .085, "verde", "Center", q { alone = "nero" })
testo(nil, 0, -.62, .12, "giallo", "Center", q { testo = "TP_OT", alone = "nero" })
-- ripresa fissa: solo se l'orientamento non e' disponibile; il quadratino segna il punto guardato dal pod
do local k = video(1.5, 2.5); bordo(0, 0, .22, .22, "verde", { p = k, x = "TP_CX", gx = MX, y = "TP_CY", gy = MY, alone = "nero", se = { { "TP_CV", .5, 1.5 } } }); testo("FIXED CAMERA", -DX, MY - .36, .085, "giallo", "Left", { p = k, alone = "nero" }) end
local function t(x, y, n, c, al) testo(nil, x, y, A, c or "bianco", al or "Left", { p = g, testo = "TP_" .. n, alone = "nero" }) end
local Y1, Y2, Y3, Y4 = MY - .13, -MY + .34, -MY + .13, -MY + .56
t(-DX, Y1, "SENS"); t(-DX + .34, Y1, "POL"); t(-DX + .82, Y1, "FOV"); t(DX, Y1, "MODO", "ciano", "Right"); t(-.10, Y1, "ACQ", "ciano", "Center"); bordo(-.10, Y1, 1.10, .19, "ciano", { p = g, alone = "nero" })
t(-DX, Y2, "LA"); t(-DX + 1.20, Y2, "LO"); t(.25, Y2, "EL"); t(DX, Y2, "RNG", nil, "Right"); t(-DX, Y3, "BRG"); t(-DX + .85, Y3, "LAS", "giallo"); if not GUA then t(-DX + 1.35, Y3, "PTR", "giallo") end; t(.10, Y3, "COD"); t(DX, Y3, "MTN", nil, "Right"); t(0, Y4, "MSG", "giallo", "Center")
testo("LASE", 0, -.45 + YC, .13, "giallo", "Center", { p = g, alone = "nero", se = { { "TP_LASN", .5, 1.5 } } })
-- menu dei punti (tasti WPT, MARK, TGT, MT): sopra l'immagine, a sinistra del reticolo
do local w, h = 1.66, 1.98; local x, y = -DX + .05 + w / 2, YC + .28; local m = gruppo(0, 0, { p = g, se = { { "TP_VM", .5, 4.5 } } }); rett(x, y, w, h, M_("nero", 235), { p = m }); bordo(x, y, w, h, "ciano", { p = m })
	testo(nil, x - w / 2 + .07, y + h / 2 - .14, A, "ciano", "Left", { p = m, testo = "TP_VT" }); testo("NM", x + w / 2 - .07, y + h / 2 - .14, .085, "verdino", "Right", { p = m }); linea({ { x - w / 2, y + h / 2 - .26 }, { x + w / 2, y + h / 2 - .26 } }, "verdino", { p = m })
	for i = 1, O.N_VOCI do local yy = y + h / 2 - .39 - (i - 1) * .205; local v = "TP_V" .. i; testo(nil, x - w / 2 + .07, yy, .092, "bianco", "Left", { p = m, testo = v .. "T" }); testo(nil, x + w / 2 - .07, yy, .092, "bianco", "Right", { p = m, testo = v .. "C" }); bordo(x, yy, w - .06, .18, "verde", { p = m, se = { { "TP_VSEL", i - .5, i + .5 } } }) end end
return g
end
