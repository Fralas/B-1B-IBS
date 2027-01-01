-- Carta in movimento con rotta, tracce, RWR e simboli: comune ai TSD anteriori (pagina_tsd.lua) e alle carte posteriori (pagina_carta.lua). Va chiamata dopo disegno.lua.
-- l = prefisso dei parametri; f = fondo; Q = mfd.lua; G = { cx, cy centro, su, giu, mx = bordi e mezza larghezza, senza_cursore, senza_aereo; r, scale, da, a = raggio, portate e prima e ultima scala del TEWS (Q.TEWS) }
return function(l, f, Q, G)
local pi, I = math.pi, LIV + 1; local CX, CY, R, LA, GR = G.cx, G.cy, G.r or Q.R, Q.LATO, Q.GRIGLIA; local SU, GIU, MX = G.su, G.giu, G.mx
local MP
maschera(CX, (SU + GIU) / 2, 2 * MX, SU - GIU, { p = f }); local c0 = gruppo(CX, CY, { p = f, liv = I })
local function m(o) return opz({ p = c0, liv = I }, o) end
local function on(n, a, b) return { { l .. n .. "_ON", a or .5, b or 9 } } end
-- mappa: fogli gia' pronti (mappe.lua) che scorrono e ruotano sotto la maschera; una serie di fogli per scala
MP = dofile(LockOn_Options.script_path .. "avio/teatro.lua")
if MP then
	local gi = gruppo(0, 0, { p = gruppo(0, 0, m { x = l .. "OX", y = l .. "OY", se = { { l .. "MAPPA", .5, 9 } } }), liv = I, rot = l .. "ROSA" })
	for _, t in ipairs(MP) do for s = math.max(t.da, G.da or 1), math.min(t.a, G.a or 99) do
		local k = R / ((G.scale or Q.SCALE)[s] * 1852); local b = MP.BO; local x0, z0 = t.fogli[1][2], t.fogli[1][3]; local w = t.lato * k
		local g0 = gruppo(-0, 0, { p = gi, liv = I, se = { { l .. "SCALA", s - .5, s + .5 } } }); local gs = gruppo(z0 * k, x0 * k, { p = g0, liv = I, x = l .. "MPX", y = l .. "MPY", gx = -k * 1000, gy = -k * 1000 })
		for _, q in ipairs(t.tipo == "C" and { { "penombra", 1 }, { "giorno", 2 } } or { { "pieno", t.tipo == "E" and 3 or 4 } }) do
			local gm = gruppo(0, 0, { p = gs, liv = I, se = { { l .. "MAPPA", q[2] - .5, q[2] + .5 } } })
			for _, f in ipairs(t.fogli) do figura((f[3] - z0) * k, (f[2] - x0) * k, w, w, FOGLIO(q[1], f[1]), { p = gm, liv = I, uv = { { b, b }, { 1 - b, b }, { 1 - b, 1 - b }, { b, 1 - b } } }) end
			if ZONA then local gl = gruppo(0, 0, { p = gm, liv = I, se = { { "GUA_" .. LUMINOSITA:sub(5) .. "_S", .01, 2 } } })      -- GAIN, BRT e CON sopra il normale: seconda copia del foglio, sommata
				for _, f in ipairs(t.fogli) do figura((f[3] - z0) * k, (f[2] - x0) * k, w, w, FOGLIO(q[1], f[1]), { p = gl, liv = I, somma = true, op = "GUA_" .. LUMINOSITA:sub(5) .. "_S", uv = { { b, b }, { 1 - b, b }, { 1 - b, 1 - b }, { b, 1 - b } } }) end end
		end
	end end
end
-- griglia di macchie a tenda: rilievo dal vivo nei teatri senza mappe, celle rosse di TER AVD ovunque
local mp = gruppo(0, 0, m { se = { { l .. "MAPPA", .5, 9 } } }); if not MP then rett(0, 0, LA, LA, M_ "mare", { p = mp, liv = I }) end
local ce = LA / GR; for j = 1, GR do for i = 1, GR do local n = l .. "M" .. (j - 1) * GR + i; local x, y = -LA / 2 + (i - .5) * ce, -LA / 2 + (j - .5) * ce
	if y > GIU - CY - ce and y < SU - CY + ce then if not MP then figura(x, y, 2 * ce, 2 * ce, M_("terra", 255, "tenda"), { p = mp, liv = I, op = n, somma = true, se = { { n, .02, 1.5 } } }) end; figura(x, y, 2 * ce, 2 * ce, M_("rosso", 200, "tenda"), { p = mp, liv = I, op = ZONA and not MP and "UNO" or nil, se = { { n, 1.5, 3 } } }) end end end
if ZONA and not MP then local s = LUMINOSITA:sub(5) .. "_S"; luce(0, 0, LA, LA, "scuro", { p = mp, liv = I, op = "GUA_" .. s }); rett(0, 0, LA, LA, M_ "nero", { p = mp, liv = I, op = "BUI_" .. s }) end      -- rilievo dal vivo: l'opacita' delle celle e' il rilievo stesso, quindi la luminosita' si regola con un velo nero
local testo0, linea0 = testo, linea      -- dentro la mappa ogni linea e scritta ha un contorno nero
function linea(v, c, o) o = o or {}; if o.alone == nil then o = opz(o, { alone = "nero" }) end; return linea0(v, c, o) end
function testo(t, x, y, h, c, al, o) o = o or {}; if o.alone == nil then o = opz(o, { alone = "nero" }) end; return testo0(t, x, y, h, c, al, o) end
-- anelli, rosa, aereo: AX e AY = posto dell'aereo, fuori dal centro con FREEZE e ZOOM
local ro = gruppo(0, 0, m { x = l .. "AX", y = l .. "AY" }); if not G.scale then cerchio(0, 0, R / 2, "grigio", { p = ro, liv = I, sp = .03, n = 72, se = { { l .. "ROSA_ON", .5, 1.5 } } }) end      -- lo scopo TEWS ha gia' i suoi cerchi
local rs = gruppo(0, 0, { p = ro, liv = I, rot = l .. "ROSA", se = { { l .. "ROSA_ON", .5, 1.5 } } })
for g = 0, 355, 5 do local a = g * pi / 180; if g % 30 ~= 0 then local q = g % 45 == 0 and .16 or .022; linea({ { (R - q / 2) * math.sin(a), (R - q / 2) * math.cos(a) }, { (R + q / 2) * math.sin(a), (R + q / 2) * math.cos(a) } }, "bianco", { p = rs, liv = I, sp = q > .1 and .018 or .034 })
	else local t = gruppo(R * math.sin(a), R * math.cos(a), { p = rs, liv = I, rot = l .. "ROSA", gr = -1 }); local s = ({ [0] = "N", [90] = "E", [180] = "S", [270] = "W" })[g] or ("%02d"):format(g / 10); rett(0, 0, #s * .098 + .05, .18, M_("nero", 210), { p = t, liv = I }); testo(s, 0, 0, .13, "bianco", "Center", { p = t, liv = I })
		if #s == 1 then linea({ { (R + .10) * math.sin(a), (R + .10) * math.cos(a) }, { (R + .22) * math.sin(a), (R + .22) * math.cos(a) } }, "bianco", { p = rs, liv = I, sp = .018 }) end end end
if not G.scale then testo(nil, R * .5 * .72, R * .5 * .72 + .03, .105, "grigio", "Left", { p = ro, liv = I, testo = l .. "RNG2", se = { { l .. "ROSA_ON", .5, 1.5 } } }) end
-- linee
local function seg(n, col, sp) linea({ { 0, 0 }, { 0, 0 } }, col, m { sp = sp, se = on(n), punti = { { l .. n .. "_X1", l .. n .. "_Y1" }, { l .. n .. "_X2", l .. n .. "_Y2" } } }) end
for i = 1, Q.N_WP do seg("RT" .. i, "bianco", .015) end; seg("RTA", "magenta", .024); for i = 1, 10 do seg("HO" .. i, "ciano", .015) end; for i = 1, 6 do seg("PR" .. i, "verde", .013) end
seg("TPL", "arancio", .022)      -- linea dall'aereo al punto guardato dal pod
-- simboli
local function sim(n, o) return gruppo(0, 0, m(opz({ x = l .. n .. "_X", y = l .. n .. "_Y", se = on(n) }, o))) end
local function sc(n, col, g, a, b) testo(nil, .10, .09, .105, col, "Left", { p = g, liv = I, testo = l .. n .. "_T", se = a and on(n, a, b) or nil }) end
for i = 1, Q.N_AP do local n = "AP" .. i; local g = sim(n); cerchio(0, 0, .055, "ciano", { p = g, liv = I, n = 20 }); linea({ { -.035, -.035 }, { .035, .035 } }, "ciano", { p = g, liv = I }); sc(n, "ciano", g) end
for i = 1, Q.N_NV do local n = "NV" .. i; local g = sim(n); local v = {}; for k = 0, 6 do v[k + 1] = { .07 * math.sin(k * pi / 3 + pi / 6), .07 * math.cos(k * pi / 3 + pi / 6) } end; linea(v, "ciano", { p = g, liv = I, sp = .016 }); rett(0, 0, .024, .024, M_ "ciano", { p = g, liv = I }); sc(n, "ciano", g) end
for i = 1, Q.N_TG do local n = "TG" .. i; local g = sim(n); linea({ { 0, .13 }, { .115, -.075 }, { -.115, -.075 }, { 0, .13 } }, "rosso", { p = g, liv = I, sp = .022 }) end
-- LAR: il settore e' disegnato con i vertici comandati da RMAX/RMIN (pollici sulla carta, gia' moltiplicati per la scala
-- corrente in mfd.lua), cosi' a ogni zoom o portata resta agganciato al terreno come la mappa. I raggi delle due linee
-- vengono presi dai parametri; i fattori sin/cos sono i vertici del settore di 90 gradi.
for i = 1, 88 do
	local n = "LZ" .. i; local g = gruppo(0, 0, m { x = l .. n .. "_X", y = l .. n .. "_Y", se = on(n) }); local fan = gruppo(0, 0, { p = g, liv = I, rot = l .. n .. "_AZ" })
	local outer, inner, po, pi, half, N = {}, {}, {}, {}, math.rad(45), 16; local rmax, rmin = l .. n .. "_RMAX", l .. n .. "_RMIN"
	for j = 0, N do
		local a = -half + 2 * half * j / N; local sx, sy = math.sin(a), math.cos(a)
		outer[#outer + 1], po[#po + 1] = { 0, 0 }, { rmax, rmax, sx, sy }; inner[#inner + 1], pi[#pi + 1] = { 0, 0 }, { rmin, rmin, sx, sy }
	end
	outer[#outer + 1], po[#po + 1] = { 0, 0 }, { rmax, rmax, 0, 0 }      -- vertice al bersaglio: chiude i due raggi
	outer[#outer + 1], po[#po + 1] = { 0, 0 }, { rmax, rmax, -math.sin(half), math.cos(half) }
	linea(outer, "ciano", { p = fan, liv = I, sp = .018, punti = po })
	linea(inner, "giallo", { p = fan, liv = I, sp = .018, punti = pi })
end
-- CARPET: la striscia di sgancio = solo la lunghezza della drop zone, disegnata coi DUE CAPI gia' proiettati da su() in mfd.lua (come le rotte, NON con una rotazione: resta agganciata al terreno con lo stesso verso della mappa). Niente tacche d'impatto (richiesta dell'utente).
seg("CP", "rosso", .018)
for i = 1, Q.N_RW do local n = "RW" .. i; local g = sim(n); for k, q in ipairs { "giallo", "rosso" } do local s = on(n, k - .5, k + .5); linea({ { 0, .10 }, { .10, 0 }, { 0, -.10 }, { -.10, 0 }, { 0, .10 } }, q, { p = g, liv = I, sp = .022, se = s }); testo("R", 0, 0, .09, q, "Center", { p = g, liv = I, se = s }) end end
for i = 1, Q.N_WP do local n = "W" .. i; local g = sim(n); for k, q in ipairs { "bianco", "magenta" } do local s = on(n, k - .5, k + .5); cerchio(0, 0, .06, q, { p = g, liv = I, n = 24, se = s, sp = .018 }); sc(n, q, g, k - .5, k + .5) end end
for i = 1, Q.N_MK do local n = "K" .. i; local g = sim(n); linea({ { -.055, -.055 }, { .055, .055 } }, "giallo", { p = g, liv = I, sp = .018 }); linea({ { -.055, .055 }, { .055, -.055 } }, "giallo", { p = g, liv = I, sp = .018 }); sc(n, "giallo", g) end
-- datalink: 1 amico (cerchio verde), 2 ostile (rombo rosso), 3 non identificato (quadrato giallo)
for i = 1, Q.N_TR do local n = "TR" .. i; local g = sim(n)
	cerchio(0, 0, .065, "verde", { p = g, liv = I, n = 24, sp = .02, se = on(n, .5, 1.5) }); linea({ { 0, .085 }, { .085, 0 }, { 0, -.085 }, { -.085, 0 }, { 0, .085 } }, "rosso", { p = g, liv = I, sp = .02, se = on(n, 1.5, 2.5) }); bordo(0, 0, .125, .125, "giallo", { p = g, liv = I, sp = .02, se = on(n, 2.5, 3.5) })
	for k, q in ipairs { "verde", "rosso", "giallo" } do sc(n, q, g, k - .5, k + .5) end end
for i = 1, 3 do local g = sim("PM" .. i); rett(0, 0, .05, .05, M_ "verde", { p = g, liv = I }); testo(({ "2.5", "5", "10" })[i], .07, 0, .09, "verde", "Left", { p = g, liv = I }) end
do local g = sim "TPP"; bordo(0, 0, .13, .13, "arancio", { p = g, liv = I, sp = .02 }); for _, q in ipairs { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do linea({ { .065 * q[1], .065 * q[2] }, { .13 * q[1], .13 * q[2] } }, "arancio", { p = g, liv = I, sp = .02 }) end end
bordo(0, 0, .21, .21, "bianco", { p = sim "GA", liv = I, sp = .016 })
if not G.senza_cursore then local cu = gruppo(0, 0, m { x = l .. "CX", y = l .. "CY" }); for _, q in ipairs { { -.09, 0, -.022, 0 }, { .022, 0, .09, 0 }, { 0, -.09, 0, -.022 }, { 0, .022, 0, .09 } } do linea({ { q[1], q[2] }, { q[3], q[4] } }, "giallo", { p = cu, liv = I, sp = .018 }) end end
if not G.senza_aereo then local io = gruppo(0, 0, { p = ro, liv = I, rot = l .. "IO", gr = -1 }); sagoma_aereo(.25, "bianco", { p = io, liv = I, alone = "nero" }) end      -- per ultimo: l'aereo sta sopra a ogni linea, simbolo e cursore (richiesta dell'utente)
fine_maschera(CX, (SU + GIU) / 2, 2 * MX, SU - GIU, { p = f })
linea, testo = linea0, testo0
return MP
end
