-- Pagina ENG a schermo intero dei quattro schermi anteriori: facciata 1 ENG (motori e avvisi), 2 SYS (impianti). Aspetto ripreso dall'Engine Display e dal System Status del C-130J (DCS C-130J User Manual, pagg. 215 e 220):
-- quadranti verdi con la cifra nell'angolo aperto, nomi al centro, valori bianchi che diventano gialli o rossi col riquadro. Per il B-1B e' una scelta dell'utente: nessuna fonte la mostra. Dati: motori.lua.
-- o = { f fondo, sch nome dello schermo, conf altezza del confine fra le pagine superiore e inferiore (basculanti BRT e CON) }
return function(o)
local Q = dofile(LockOn_Options.script_path .. "avio/motori.lua"); local PG = o.sch .. "_ENG"; local pi, RAD = math.pi, math.pi / 180
do local lum = LUMINOSITA; LUMINOSITA = nil; rett(0, 0, 6, 8, M_ "nero", { p = o.f, taglio = h_clip_relations.REWRITE_LEVEL, se = { { PG, .5, 3.5 } } }); LUMINOSITA = lum end      -- copre la pagina sotto e ne azzera le maschere
local g; local function p(q) return opz({ p = g }, q) end
local function zona(y) ZONA = y > o.conf and "S" or "I" end
local function T(t, x, y, h, c, al, q) zona(y); testo(t, x, y, h, c, al or "Center", p(q)) end
local function sezione(t, y) zona(y); local w = t and #t * .15 * .753 / 2 + .08 or 0; if t then for _, s in ipairs { -1, 1 } do linea({ { s * 2.75, y }, { s * w, y } }, "verde", p { sp = .026 }) end; testo(t, 0, y, .15, "verde", "Center", p()) else linea({ { -2.75, y }, { 2.75, y } }, "verde", p { sp = .026 }) end end
-- valore: bianco; con allarme anche giallo o rosso nel riquadro. n = cifre previste per il riquadro
local function V(n, x, y, al, allarme, cifre, h) h = h or .135; local par = "EN_" .. n; T(nil, x, y, h, "bianco", al, { testo = par, se = allarme and { { par .. "_C", -.5, .5 } } or nil })
	if allarme then local w = cifre * h * .753 + .08; local xc = al == "Right" and x - w / 2 + .04 or al == "Left" and x + w / 2 - .04 or x
		for k, c in ipairs { "giallo", "rosso" } do local s = { { par .. "_C", k - .5, k + .5 } }; T(nil, x, y, h, c, al, { testo = par, se = s }); bordo(xc, y, w, h + .075, c, p { sp = .016, se = s }) end end end
-- ---------------------------------------------------------------- facciata 1: motori
g = gruppo(0, 0, { p = o.f, se = { { PG, .5, 1.5 } } })
local XC, R = { -2.17, -1.02, 1.02, 2.17 }, .43
for i, x in ipairs(XC) do T(tostring(i), x, 3.66, .14, "verde") end; T("ENG", 0, 3.66, .14, "verde")
for k, q in ipairs(Q.QUADRANTI) do local y = ({ 3.05, 1.92, .85 })[k]; local n, fondo_, gia, ros = unpack(q)
	T(({ "FAN", "TEMP", "CORE" })[k], 0, y + .10, .15, "verde"); T(({ "RPM %", "*C", "RPM %" })[k], 0, y - .12, .115, "verde")
	for i, x in ipairs(XC) do zona(y)
		local function pt(v, r) local a = v / fondo_ * Q.GIRO * RAD; return { x + r * math.sin(a), y + r * math.cos(a) } end
		local function arco(da, a, c, r) local v, m = {}, math.max(2, math.ceil((a - da) / fondo_ * 36)); for j = 0, m do v[j + 1] = pt(da + (a - da) * j / m, r) end; linea(v, c, p { sp = .034 }) end
		arco(0, gia, "verde", R); arco(gia, ros, "giallo", R); arco(ros, fondo_, "rosso", R); linea({ pt(gia, R), pt(gia, R + .09) }, "giallo", p { sp = .03 }); linea({ pt(ros, R), pt(ros, R + .09) }, "rosso", p { sp = .03 })
		linea({ { x, y + R }, { x, y + R - .10 } }, "verde", p { sp = .026 }); for v = fondo_ / 6, gia - 1, fondo_ / 6 do linea({ pt(v, R), pt(v, R - .10) }, "verde", p { sp = .026 }) end
		local a = gruppo(x, y, p { rot = "EN_" .. n .. i .. "_A" }); linea({ { 0, 0 }, { 0, R - .05 } }, "bianco", { p = a, sp = .032 })
		V(n .. i, x - .05, y + .31, "Right", true, n == "TEMP" and 4 or 3)
	end end
for i, x in ipairs(XC) do for k, c in ipairs { "bianco", "giallo", "rosso" } do T(nil, x, 2.47, .125, c, "Center", { testo = "EN_M" .. i, se = { { "EN_M" .. i .. "_C", k - 1.5, k - .5 } } }) end end
sezione(nil, .27)
local RIGHE = { { "FF", "FF PPH", .08 }, { "NOZ", "NOZ %", -.13 }, { "OP", "PSI", -.54, true, 3 }, { "OQ", "QTY %", -.75, true, 3 } }
for _, r in ipairs(RIGHE) do T(r[2], 0, r[3], .135, "verde"); for i, x in ipairs(XC) do V(r[1] .. i, x + .27, r[3], "Right", r[4], r[5]) end end
sezione("OIL", -.335)
for i, x in ipairs(XC) do for _, z in ipairs { { "S", 3.78, math.max(o.conf, -.88), 1 }, { "I", -.88, o.conf, -1 } } do ZONA = z[1]; if (z[2] - z[3]) * z[4] > .02 then local d = .565; local w = { se = { { "EN_BOX" .. i, .5, 1.5 } }, sp = .02 }; linea({ { x - d, z[3] }, { x - d, z[2] }, { x + d, z[2] }, { x + d, z[3] } }, "bianco", p(w)) end end end
if o.conf < -.88 then ZONA = "S"; for i, x in ipairs(XC) do linea({ { x - .565, -.88 }, { x + .565, -.88 } }, "bianco", p { se = { { "EN_BOX" .. i, .5, 1.5 } }, sp = .02 }) end end
-- avvisi: due colonne da otto, rossi sopra i gialli; i nuovi a colori invertiti
sezione("FAULTS", -1.00); ZONA = "I"; for j = 0, 9 do linea({ { 0, -1.20 - j * .24 }, { 0, -1.33 - j * .24 } }, "verde", p { sp = .026 }) end
for i = 1, Q.AVVISI do local dx = i > Q.AVVISI / 2; local x, y = dx and .10 or -2.75, -1.27 - ((i - 1) % (Q.AVVISI / 2)) * .285; local par = "EN_V" .. i
	for k, c in ipairs { "giallo", "rosso" } do T(nil, x, y, .115, c, "Left", { testo = par, se = { { par .. "_C", k - .5, k + .5 } } }); local s = { { par .. "_C", k + 1.5, k + 2.5 } }; rett(x + 1.30, y, 2.66, .21, M_(c), p { se = s }); for _ = 1, k == 1 and 3 or 1 do T(nil, x, y, .115, k == 1 and "nero" or "bianco", "Left", { testo = par, se = s }) end end end      -- in DCS il nero sottile si perde nel colore: bianco sul rosso, nero ripetuto sul giallo
T(nil, 2.75, -3.265, .115, "giallo", "Right", { testo = "EN_ALTRI" })
-- ---------------------------------------------------------------- facciata 2: impianti
g = gruppo(0, 0, { p = o.f, se = { { PG, 1.5, 2.5 } } }); T("SYSTEM STATUS", 0, 3.66, .16, "verde")
local A = .13; local function nome(t, y, x) T(t, x or -1.15, y, A, "verde", "Right") end; local function capi(l, y) for _, q in ipairs(l) do T(q[2], q[1], y, A, "verde", "Right") end end
sezione("ELECTRICAL", 3.38); local XG = { -.45, .25, .95 }; nome("GENERATOR", 3.14); capi({ { XG[1], "1" }, { XG[2], "2" }, { XG[3], "4" }, { 1.85, "EMERG" } }, 3.14); nome("VOLTS", 2.93); nome("HZ", 2.72); nome("ON LINE", 2.51)
for k, x in ipairs(XG) do V("GV" .. k, x, 2.93, "Right", true, 3); V("GH" .. k, x, 2.72, "Right", true, 3); V("GS" .. k, x, 2.51, "Right", true, 3) end; V("EV", 1.85, 2.93, "Right", true, 3); T("LOAD KW", 2.75, 3.14, A, "verde", "Right"); V("KW", 2.75, 2.93, "Right")
capi({ { XG[1], "FWD" }, { XG[2], "AFT" } }, 2.27); nome("DC BUS VOLTS", 2.06); nome("BATTERY %", 1.85); for k = 1, 2 do V("DV" .. k, XG[k], 2.06, "Right", true, 3); V("BT" .. k, XG[k], 1.85, "Right", true, 3) end
sezione("HYDRAULIC", 1.57); local XH = { -.35, .55, 1.45, 2.35 }; nome("SYSTEM", 1.33); nome("PSI", 1.12); nome("QTY GAL", .91); for i, x in ipairs(XH) do T(tostring(i), x, 1.33, A, "verde", "Right"); V("HP" .. i, x, 1.12, "Right", true, 4); V("HQ" .. i, x, .91, "Right", true, 4) end
sezione("APU", .63); capi({ { XH[1], "L" }, { XH[2], "R" } }, .39); nome("RPM %", .18); nome("TEMP *C", -.03); nome("ACCUM %", -.24); for k = 1, 2 do V("AN" .. k, XH[k], .18, "Right", true, 3); V("AT" .. k, XH[k], -.03, "Right", true, 4); V("AC" .. k, XH[k], -.24, "Right") end
sezione("FUEL QUANTITY LB", -.52)
for r, l in ipairs { { { "FUS 1", "F1" }, { "FUS 2", "F2" }, { "FUS 3", "F3" }, { "FUS 4", "F4" } }, { { "L WING", "WL" }, { "L MAIN", "ML" }, { "R MAIN", "MR" }, { "R WING", "WR" } } } do local y = -.77 - (r - 1) * .50
	for k, q in ipairs(l) do local x = -1.72 + (k - 1) * 1.42; T(q[1], x, y, A, "verde", "Right"); V("Q_" .. q[2], x, y - .21, "Right", q[2]:sub(1, 1) == "M", 5) end end
for k, q in ipairs { { "TOTAL", "TOT", true }, { "TOTAL FF", "FFT" }, { "GROSS WT", "GW" }, { "CG %", "CG", true } } do local x = -1.72 + (k - 1) * 1.42; T(q[1], x, -1.77, A, "verde", "Right"); V(q[2], x, -1.98, "Right", q[3], q[2] == "TOT" and 6 or 4) end
T("TGT %", 2.54, -2.22, A, "verde", "Right"); V("CGT", 2.54, -2.43, "Right")
sezione("AIRFRAME", -2.67); for k, q in ipairs { { "SWEEP *", "SW" }, { "FLAP %", "FL" }, { "SLAT", "SL" }, { "SPD BRK %", "SB" }, { "CABIN FT", "CAB", true } } do local x = -1.85 + (k - 1) * 1.13; T(q[1], x, -2.92, .12, "verde", "Right"); V(q[2], x, -3.14, "Right", q[3], 5) end
-- ---------------------------------------------------------------- barra in basso: la stessa delle altre pagine, 7-12
g = gruppo(0, 0, { p = o.f, se = { { PG, .5, 3.5 } } })
for i, n in ipairs { "HSI", "TER FLW", "SA", "ENTITY", "ENG", "SYS" } do local x = -2.36 + .945 * (i - 1); T(n, x, o.yt, .115, "verde", "Center", i == 4 and { se = { { o.sch .. "_ENT", .5, 1.5 } } } or nil); if i > 4 then bordo(x, o.yt, #n * .087 + .10, .2, "verde", p { se = { { PG, i - 4.5, i - 3.5 } } }) end end
ZONA = "S"; verticale("FUEL", 2.90, -1.35, .105, "verde", p { se = { { PG, 1.5, 2.5 } } })      -- 26: apre FUEL, solo dalla pagina SYS (mfd.lua)
ZONA = "S"
end
