-- Pagina FUEL a schermo intero degli schermi anteriori: tasto 26 della pagina SYS. L'aereo visto dall'alto ha la pianta vera del nostro modello esterno (misurata in metri da esterno/pezzi_lisci.blend) e le ali seguono la freccia.
-- Dentro ci sono i serbatoi col livello, la pompa (cerchio con le pale) e la valvola FILL (cerchio con la barra) di ognuno, e i tubi: dove passa combustibile il tubo e' ciano e le frecce scorrono nel verso del flusso.
-- La posizione dei serbatoi segue l'ordine di combustibile.lua (BRACCIO); il percorso dei tubi e' uno schema nostro, nessuna fonte pubblica lo mostra. Fondo e barra in basso li disegna pagina_motori.lua. o = { f, sch, conf }, come la'. Dati: carburante.lua
return function(o)
local PG = o.sch .. "_ENG"; local g = gruppo(0, 0, { p = o.f, se = { { PG, 2.5, 3.5 } } }); local function p(q) return opz({ p = g }, q) end
local function zona(y) ZONA = y > o.conf and "S" or "I" end
local function T(t, x, y, h, c, al, q) zona(y); testo(t, x, y, h, c, al or "Center", p(q)) end
local COL = { "bianco", "giallo", "rosso", "ciano" }
local function V(n, x, y, al, h, colori) for _, k in ipairs(colori or { 1 }) do T(nil, x, y, h or .12, COL[k], al, { testo = "FU_" .. n, se = colori and { { "FU_" .. n .. "_C", k - 1.5, k - .5 } } or nil }) end end
local TUTTI, GR, GC = { 1, 2, 3, 4 }, { 1, 2, 3 }, { 1, 2, 4 }
local K, Y0 = .145, .02      -- pollici per metro, altezza dell'origine del modello
local function q_(x, y) return { x * K, Y0 + y * K } end
T("FUEL", 0, 3.68, .15, "verde")
-- ---------------------------------------------------------------- sagoma: prima le ali e gli stabilizzatori, poi il corpo pieno che ne copre le radici
ZONA = "S"; local PX, PY = 3.70, .05
local ALA = {}; do local a = math.rad(-2.7); for i, q in ipairs { { 4.0, 2.25 }, { 6.5, 1.58 }, { 20.1, -1.09 }, { 20.6, -1.40 }, { 20.85, -2.0 }, { 20.85, -3.40 }, { 6.8, -3.47 }, { 5.4, -2.2 }, { 4.0, -1.3 } } do local x, y = q[1] - 3.5, q[2] - .45; ALA[i] = { (x * math.cos(a) - y * math.sin(a)) * K, (x * math.sin(a) + y * math.cos(a)) * K } end end      -- ala a 15 gradi, attorno al perno
local function specchia(v, s) if s > 0 then return v end; local r = {}; for i = #v, 1, -1 do r[#r + 1] = { -v[i][1], v[i][2] } end; return r end
local function chiudi(v) local r = {}; for i, q in ipairs(v) do r[i] = q end; r[#r + 1] = v[1]; return r end
for _, q in ipairs { { "R", 1 }, { "L", -1 } } do local n, s = q[1], q[2]; local w = "W" .. n; local a = gruppo(PX * K * s, Y0 + PY * K, p { rot = "FU_ALA_" .. n }); local v = specchia(ALA, s)
	poli(v, M_ "scafo", { p = a, fondo = true }); linea(chiudi(v), "grigio", { p = a, sp = .024 })
	-- serbatoio alare: si riempie dalla radice verso l'estremita'
	local x0, y0, dx, dy = .62, -.246, 1.42, -.188; local bo = { { x0 * s, y0 + .10 }, { (x0 + dx) * s, y0 + dy + .10 }, { (x0 + dx) * s, y0 + dy - .10 }, { x0 * s, y0 - .10 }, { x0 * s, y0 + .10 } }
	for k, c in ipairs { "pienoverde", "pienociano", "pienogiallo" } do linea({ { 0, 0 }, { dx * s * .96, dy * .96 } }, c, { p = a, sp = .170, pieno = true, se = { { "FU_B_" .. w, k - 1.5, k - .5 }, { "FU_L_" .. w, .004, 2 } }, punti = { { "FU_Z", "FU_Z" }, { "FU_L_" .. w, "FU_L_" .. w, dx * s * .96, dy * .96 } }, px = (x0 + dx * .02) * s, py = y0 + dy * .02 }) end
	linea(bo, "verde", { p = a, sp = .018 })
	local st = specchia({ q_(.9, -13.3), q_(6.1, -18.3), q_(6.55, -19.4), q_(6.55, -20.45), q_(.6, -18.3) }, s); poli(st, M_ "scafo", p { fondo = true }); linea(chiudi(st), "grigio", p { sp = .024 })
	local ca = specchia({ q_(1.0, 18.95), q_(1.70, 18.50), q_(1.66, 18.22), q_(1.1, 18.30) }, s); linea(chiudi(ca), "grigio", p { sp = .018 }) end
local CORPO = { { 0, 23.95 }, { .25, 23.5 }, { .45, 23 }, { .70, 22 }, { .87, 21 }, { 1.0, 20 }, { 1.12, 18.8 }, { 1.25, 17 }, { 1.40, 15.2 }, { 1.55, 13.5 }, { 1.75, 12 }, { 1.90, 11 }, { 2.05, 10 }, { 2.30, 9 }, { 2.55, 8 }, { 2.85, 7 }, { 3.20, 6 }, { 3.60, 5 }, { 4.02, 4 }, { 4.50, 3 }, { 4.72, 2.5 }, { 4.80, 1.8 }, { 4.80, -1 }, { 4.95, -2 }, { 5.15, -4 }, { 5.30, -6.5 }, { 5.25, -8 }, { 5.12, -9.0 } }
local CODA = { { 2.02, -9.0 }, { 1.90, -10 }, { 1.70, -11 }, { 1.45, -12 }, { 1.28, -13.2 }, { 1.18, -14.8 }, { 1.0, -16 }, { .76, -17.4 }, { .55, -18.8 }, { .30, -19.6 }, { 0, -19.8 } }
local function pieno(l) for i = 2, #l do local a, b = l[i - 1], l[i]; poli({ q_(-a[1], a[2]), q_(a[1], a[2]), q_(b[1], b[2]), q_(-b[1], b[2]) }, M_ "scafo", p { fondo = true }) end end
pieno(CORPO); pieno(CODA)
local UG = { { 5.12, -9.0 }, { 5.05, -10.0 }, { 3.86, -10.0 }, { 3.80, -9.0 }, { 3.44, -9.0 }, { 3.40, -10.0 }, { 2.20, -10.0 }, { 2.14, -9.0 }, { 2.02, -9.0 } }      -- ugelli
for _, s in ipairs { 1, -1 } do local v = {}; for _, l in ipairs { CORPO, UG, CODA } do for _, q in ipairs(l) do local u = v[#v]; local w = q_(q[1] * s, q[2]); if not u or math.abs(u[1] - w[1]) + math.abs(u[2] - w[2]) > 1e-4 then v[#v + 1] = w end end end; linea(v, "grigio", p { sp = .030 })
	linea({ q_(3.62 * s, -9.0), q_(3.62 * s, -6.8) }, "grigio", p { sp = .016, a = 150 }); linea({ q_(2.02 * s, -9.0), q_(2.06 * s, -4.0) }, "grigio", p { sp = .016, a = 150 }) end      -- divisione fra i motori e fianco della gondola
linea({ q_(-1.02, 17.4), q_(-.88, 19.0), q_(-.45, 19.6), q_(.45, 19.6), q_(.88, 19.0), q_(1.02, 17.4), q_(-1.02, 17.4) }, "grigio", p { sp = .018 }); linea({ q_(0, 17.4), q_(0, 19.6) }, "grigio", p { sp = .014 })      -- vetri
linea({ q_(0, -13.0), q_(-.10, -14.5), q_(-.12, -18.9), q_(0, -19.7), q_(.12, -18.9), q_(.10, -14.5), q_(0, -13.0) }, "grigio", p { sp = .016 })      -- deriva
-- ---------------------------------------------------------------- tubi: tratto fermo verde scuro, ciano dove passa combustibile; le frecce scorrono (FU_PH, da 0 a 1 di continuo)
local PASSO = .13
local function tubo(par, v) for _, q in ipairs(v) do zona(q[2]) end; ZONA = "S"; linea(v, "verdino", p { sp = .030 }); linea(v, "ciano", p { sp = .045, se = { { "FU_G_" .. par, .5, 1.5 } } }); linea(v, "ciano", p { sp = .045, se = { { "FU_G_" .. par, -1.5, -.5 } } })
	for i = 2, #v do local a, b = v[i - 1], v[i]; local ex, ey = b[1] - a[1], b[2] - a[2]; local l = math.sqrt(ex * ex + ey * ey); local n = math.floor(l / PASSO + .15); if n >= 1 then local s = l / n; ex, ey = ex / l, ey / l
		for _, d in ipairs { 1, -1 } do for k = 0, n - 1 do local r = d > 0 and k * s or (k + 1) * s; local x, y = a[1] + ex * r, a[2] + ey * r; local ux, uy = ex * d, ey * d; local w, h = .040, .055
			poli({ { x + ux * h, y + uy * h }, { x + uy * w - ux * h * .4, y - ux * w - uy * h * .4 }, { x - uy * w - ux * h * .4, y + ux * w - uy * h * .4 } }, M_ "bianco", p { se = { { "FU_G_" .. par, d - .5, d + .5 } }, x = "FU_PH", gx = ux * s, y = "FU_PH", gy = uy * s }) end end end end end
local XR = .27; local C1, CX, C2 = 1.14, .40, -1.03      -- collettore a destra della mezzeria; altezze dei rami: serbatoi 1 e 2, traversa dei principali e delle ali, serbatoi 3 e 4
local XM, XA = .515, 1.00      -- mezzeria dei principali, attacco dell'ala
tubo("AR", { q_(0, 20.06), { .215, 2.72 }, { .215, 1.40 }, { XR, 1.32 }, { XR, C1 } })
tubo("D1", { { -.08, C1 }, { .08, C1 } }); tubo("D2", { { -.08, C2 }, { .08, C2 } }); tubo("C1", { { .08, C1 }, { XR, C1 } }); tubo("RU", { { XR, C1 }, { XR, CX } }); tubo("RL", { { XR, C2 }, { XR, CX } }); tubo("C2", { { .08, C2 }, { XR, C2 } })
tubo("WL", { { -XA, CX }, { -XM, CX } }); tubo("HL", { { -XM, CX }, { XR, CX } }); tubo("HR", { { XR, CX }, { XM, CX } }); tubo("WR", { { XA, CX }, { XM, CX } })
-- presa: aperta = verde, chiusa = grigia
do local c = q_(0, 20.06); for k, q in ipairs { { "grigio", -.5, .5 }, { "giallo", .5, 1.5 }, { "verde", 1.5, 2.5 }, { "ciano", 2.5, 3.5 } } do rett(c[1], c[2], .09, .12, M_(q[1]), p { se = { { "FU_RCP", q[2], q[3] } } }) end end
-- ---------------------------------------------------------------- simboli. Pompa: pale che girano = travasa; cerchio verde = pronta, giallo con la barra = spenta, rosso con la croce = guasta o senza corrente. Valvola: barra lungo il tubo = aperta, di traverso = chiusa
local function disco(x, y, r, c, q) local v = {}; for i = 0, 13 do local a = i / 14 * 2 * math.pi; v[i + 1] = { x + r * math.sin(a), y + r * math.cos(a) } end; poli(v, M_(c), p(opz({ simbolo = true }, q))) end
local function pompa(x, y, n, r) r = r or .070; local s = "FU_PU_" .. n; local function se(k) return { { s, k - .5, k + .5 } } end; zona(y); disco(x, y, r, "nero"); disco(x, y, r, "ciano", { se = se(1) })
	local a = gruppo(x, y, p { rot = "FU_GP", se = se(1) }); for i = 0, 2 do local b = i / 3 * 2 * math.pi; local function z(d, m) return { m * math.sin(b + d), m * math.cos(b + d) } end; poli({ { 0, 0 }, z(-.42, r * .9), z(.42, r * .9) }, M_ "nero", { p = a, simbolo = true }) end
	for _, q in ipairs { { 0, "verde" }, { 1, "ciano" }, { 2, "verde" }, { 3, "giallo" }, { 4, "rosso" } } do cerchio(x, y, r, q[2], p { n = 18, sp = .024, se = se(q[1]) }) end
	disco(x, y, r * .42, "verde", { se = se(2) }); linea({ { x - r, y }, { x + r, y } }, "giallo", p { sp = .030, se = se(3) }); local d = r * .7; linea({ { x - d, y - d }, { x + d, y + d } }, "rosso", p { sp = .030, se = se(4) }); linea({ { x - d, y + d }, { x + d, y - d } }, "rosso", p { sp = .030, se = se(4) }) end
local function valvola(x, y, par, vert, r) r = r or .062; local function se(k) return { { par, k - .5, k + .5 } } end; zona(y); disco(x, y, r, "nero"); for k, c in ipairs { "bianco", "giallo", "verde", "ciano" } do cerchio(x, y, r, c, p { n = 18, sp = .024, se = se(k - 1) }); local lungo = (k > 2) == vert; linea(lungo and { { x, y - r }, { x, y + r } } or { { x - r, y }, { x + r, y } }, c, p { sp = .042, se = se(k - 1) }) end end
-- serbatoio: livello che sale (campitura piena e scura, dentro il bordo: verde = fermo, blu = sta ricevendo, ambra = basso), nome, libbre, libbre al minuto: scritte bianche, leggibili su tutti i fondi
local function serb(n, nome, x, y, w, h)
	for k, c in ipairs { "pienoverde", "pienociano", "pienogiallo" } do zona(y); if k == 1 then rett(x, y, w, h, M_ "nero", p()) end; linea({ { 0, 0 }, { 0, h - .02 } }, c, p { px = x, py = y - h / 2 + .01, sp = w - .02, pieno = true, se = { { "FU_B_" .. n, k - 1.5, k - .5 }, { "FU_L_" .. n, .004, 2 } }, punti = { { "FU_Z", "FU_Z" }, { "FU_Z", "FU_L_" .. n, 1, h - .02 } } }) end
	bordo(x, y, w, h, "verde", p { sp = .020 }); T(nome, x, y + .135, .085, "bianco"); V("Q_" .. n, x, y, "Center", .095, GR); V("R_" .. n, x, y - .135, "Center", .080) end
local function rami(n, y0, y1, c) local yp = (y0 + c) / 2; for _, q in ipairs { { -.08, "P" }, { .08, "V" } } do linea({ { q[1], y0 }, { q[1], c } }, "verdino", p { sp = .030 }); linea({ { q[1], y0 }, { q[1], c } }, "ciano", p { sp = .045, se = { q[2] == "P" and { "FU_PU_" .. n, .5, 1.5 } or { "FU_VA_" .. n, 2.5, 3.5 } } }) end; pompa(-.08, yp, n); valvola(.08, yp, "FU_VA_" .. n, true) end
ZONA = "S"; rami("F1", 1.36, 0, C1); rami("F2", .92, 0, C1); rami("F3", -.81, 0, C2); rami("F4", -1.25, 0, C2)
serb("F1", "1", 0, 1.61, .38, .50); serb("F2", "2", 0, .71, .38, .42); serb("F3", "3", 0, -.59, .38, .44); serb("F4", "4", 0, -1.53, .38, .56)
for _, s in ipairs { -1, 1 } do local n = s < 0 and "ML" or "MR"; local x = XM * s; linea({ { x, CX }, { x, .16 } }, "verdino", p { sp = .030 }); linea({ { x, CX }, { x, .16 } }, "ciano", p { sp = .045, se = { { "FU_VA_" .. n, 2.5, 3.5 } } }); valvola(x, .26, "FU_VA_" .. n, true); serb(n, "MAIN", x, -.06, .38, .42)
	-- ala: pompa e valvola in parallelo
	local w = s < 0 and "WL" or "WR"; for _, q in ipairs { { .085, "P" }, { -.085, "V" } } do local v = { { .72 * s, CX }, { .72 * s, CX + q[1] }, { XA * s, CX + q[1] }, { XA * s, CX } }; linea(v, "verdino", p { sp = .030 }); linea(v, "ciano", p { sp = .045, se = { q[2] == "P" and { "FU_PU_" .. w, .5, 1.5 } or { "FU_VA_" .. w, 2.5, 3.5 } } }) end
	for _, c in ipairs { { "verdino", .030 }, { "ciano", .045, { "FU_G_W" .. (s < 0 and "L" or "R"), -1.5, -.5 } }, { "ciano", .045, { "FU_G_W" .. (s < 0 and "L" or "R"), .5, 1.5 } } } do linea({ { XA * s, CX }, { XA * s, CX } }, c[1], p { sp = c[2], se = c[3] and { c[3] }, px = 0, py = 0, punti = { { "FU_WA", "FU_WB", s, 1 }, { "FU_WX", "FU_WY", s, 1 } } }) end      -- fino alla radice del serbatoio alare, che gira con l'ala
	pompa(.86 * s, CX + .105, w); valvola(.86 * s, CX - .105, "FU_VA_" .. w, false)
	T(s < 0 and "L WING" or "R WING", 1.80 * s, 1.24, .10, "verde"); V("Q_" .. w, 1.80 * s, 1.07, "Center", .125, GR); V("R_" .. w, 1.80 * s, .90, "Center", .09, { 1, 4 })
	-- alimentazione: principale sinistro ai motori 1 e 2, destro a 3 e 4
	for j, xe in ipairs { .635, .40 } do local i = s < 0 and j or 5 - j; local par = "E" .. i; local ye = -.98; tubo(par, { { XM * s, -.27 }, { XM * s, -.52 }, { xe * s, -.52 }, { xe * s, -.72 } })
		for k, c in ipairs { "grigio", "verde", "giallo" } do local se = { { "FU_E" .. i, k - 1.5, k - .5 } }; bordo(xe * s, ye, .18, .50, c, p { sp = .022, se = se }); T(tostring(i), xe * s, ye, .12, c, "Center", { se = se }) end end end
-- XFEED: unisce le due alimentazioni
linea({ { -XM, -.32 }, { XM, -.32 } }, "verdino", p { sp = .030 }); linea({ { -XM, -.32 }, { XM, -.32 } }, "ciano", p { sp = .045, se = { { "FU_XV", 1.5, 3.5 } } }); valvola(0, -.32, "FU_XV", false, .055)
-- ---------------------------------------------------------------- blocchi agli angoli, tutti con lo stesso aspetto: titolo sottolineato e righe nome-valore
local function sezione(t, y, a, b) zona(y); linea({ { a, y - .11 }, { b, y - .11 } }, "verde", p { sp = .020 }); T(t, a, y, .115, "verde", "Left") end
-- in alto a sinistra: totale, BINGO (si scrive dalla CNI, pagina FUELS), flusso
sezione("QUANTITY", 3.46, -2.75, -1.30); for i, q in ipairs { { "TOTAL LB", "TOT", GR }, { "BINGO LB", "BNG", { 2, 4 } }, { "FF PPH", "FF" } } do local y = 3.23 - (i - 1) * .18; T(q[1], -2.75, y, .10, "verde", "Left"); V(q[2], -1.30, y, "Right", .115, q[3]) end
-- in alto a destra: rifornimento in volo e, sotto, conto alla rovescia al BINGO con la barra
sezione("AIR REFUELING", 3.46, 1.12, 2.72); for i, q in ipairs { { "DOOR", "DOOR", GR }, { "STATUS", "STAT", GC }, { "LB/MIN", "RATE" } } do local y = 3.23 - (i - 1) * .18; T(q[1], 1.12, y, .10, "verde", "Left"); V(q[2], 2.72, y, "Right", .105, q[3]) end
T(nil, 1.12, 2.69, .10, "verde", "Left", { testo = "FU_ONLN" }); V("ONL", 2.72, 2.69, "Right", .105)
for k, c in ipairs { "ciano", "verde" } do local se = { { "FU_CD", k - .5, k + .5 } }; bordo(1.92, 2.33, 1.68, .42, c, p { sp = .020, se = se }); T(nil, 1.14, 2.44, .095, c, "Left", { testo = "FU_CDN", se = se }); T(nil, 2.70, 2.42, .15, "bianco", "Right", { testo = "FU_CDT", se = se }); T(nil, 1.14, 2.27, .085, c, "Left", { testo = "FU_CDL", se = se })
	linea({ { 0, 0 }, { 1.56, 0 } }, c, p { px = 1.14, py = 2.17, sp = .035, pieno = true, se = { se[1], { "FU_CDP", .003, 2 } }, punti = { { "FU_Z", "FU_Z" }, { "FU_CDP", "FU_Z", 1.56, 1 } } }) end
-- ---------------------------------------------------------------- in basso: autonomia a sinistra della coda, sistema e simboli a destra
sezione("ENDURANCE", -2.27, -2.75, -1.08); sezione("SYSTEM", -2.27, 1.08, 2.75)
for i, q in ipairs { { "TIME TO BINGO", "TTB", { 1, 2 } }, { "BINGO AT", "BAT" }, { "NM TO BINGO", "DTB", { 1, 2 } }, { "TIME TO EMPTY", "TTE", { 1, 2 } }, { "NM TO EMPTY", "RNG" }, { "LB PER NM", "SR" }, { "LB AT LAST WPT", "DST", GR } } do local y = -2.50 - (i - 1) * .18; T(q[1], -2.75, y, .10, "verde", "Left"); V(q[2], -1.08, y, "Right", .105, q[3]) end
for i, q in ipairs { { "LB BURNED", "BRN" }, { "GROSS WT LB", "GW" }, { "CG/TGT %", "CG", GR }, { "FCGMS", "FC", { 1, 2 } }, { "DUMP", "DMP", { 1, 2 } } } do local y = -2.50 - (i - 1) * .18; T(q[1], 1.08, y, .10, "verde", "Left"); V(q[2], 2.75, y, "Right", .105, q[3]) end
-- significato dei simboli: FU_K_n valgono sempre n
do local y = -3.42; pompa(1.15, y, "K1", .058); T("RUN", 1.25, y, .085, "verde", "Left"); pompa(1.66, y, "K0", .058); T("STBY", 1.76, y, .085, "verde", "Left"); pompa(2.27, y, "K3", .058); T("OFF", 2.37, y, .085, "verde", "Left")
	y = -3.60; valvola(1.15, y, "FU_VA_K2", true, .054); T("OPEN", 1.25, y, .085, "verde", "Left"); valvola(1.66, y, "FU_VA_K0", true, .054); T("CLOSED", 1.76, y, .085, "verde", "Left") end
ZONA = "S"; verticale("DISC", 2.90, 3.15, .105, "verde", p())      -- 21: sgancio dal boom
ZONA = "S"
end
