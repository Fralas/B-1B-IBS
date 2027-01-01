-- Pagina WPN: stessa pagina per lo schermo alto dell'OSO, quello basso dell'OSO e quello grande al centro. Dati da oso.lua; disposizione e scritte sono una scelta nostra (RIFERIMENTI.md, "Postazione OSO").
-- T = tasti { numero = nome }, posto(numero) -> x, y, allineamento della scritta
local M = {}; local A, B = .10, .092
local FRECCE = { ["A-"] = 1, ["A+"] = -1, ["L-"] = 1, ["L+"] = -1 }
local SOLO_CARPET = { LEN = 1, AZ = 1, ALT = 1, QTY = 1, INT = 1, CANCEL = 1 }      -- questi tasti si vedono solo in CARPET (in basso, OSB 11-16)
function M.tasti(g, T, posto, alone) for i, t in pairs(T) do local x, y, al = posto(i); local se = SOLO_CARPET[t] and { { "WP_MODE", 2.5, 3.5 } } or nil; if t:sub(1, 1) == "V" and #t ~= 1 then elseif FRECCE[t] then freccia(x + (al == "Left" and .07 or -.07), y, FRECCE[t], "verde", { p = g, se = se }) else if alone and i > 18 then local w = #t * .0753; rett(x + (al == "Left" and w / 2 or al == "Right" and -w / 2 or 0), y, w + .08, .17, M_("nero", 185), { p = g, se = se }) end; testo(t, x, y, A, "verde", al, { p = g, se = se, alone = alone }) end end end
function M.riq(g, T, posto, nome, par, a, b, alone) for i, t in pairs(T) do if t == nome then local x, y, al = posto(i); local w = #t * .0753; bordo(x + (al == "Left" and w / 2 or al == "Right" and -w / 2 or 0), y, w + .08, .17, "verde", { p = g, se = { { par, a, b } }, alone = alone }) end end end
function M.copri(W, H, f, par, a, b)            -- fondo nero che copre la pagina sotto e ne azzera le maschere
	local lum = LUMINOSITA; LUMINOSITA = nil; rett(0, 0, W, H, M_ "nero", { p = f, taglio = h_clip_relations.REWRITE_LEVEL, se = { { par, a, b } } }); LUMINOSITA = lum
end
function M.campi(g, p, x, y)                -- riquadro delle coordinate: LAT, LON, ELEV
	local q = gruppo(0, 0, { p = g, se = { { p .. "ED", .5, 1.5 } } }); rett(x, y, 2.5, .86, M_("nero", 235), { p = q }); bordo(x, y, 2.5, .86, "ciano", { p = q })
	for i = 1, 3 do local yy = y + .26 - (i - 1) * .22; testo(nil, x - 1.18, yy, A, "verde", "Left", { p = q, testo = p .. "N" .. i }); testo(nil, x - .45, yy, A, "bianco", "Left", { p = q, testo = p .. "E" .. i }); bordo(x + .32, yy, 1.66, .18, "bianco", { p = q, se = { { p .. "EC", i - .5, i + .5 } } }) end
	testo(nil, x, y - .35, B, "giallo", "Center", { p = q, testo = p .. "ERR" })
end


local tasti, riq, campi = M.tasti, M.riq, M.campi
function M.pagina(g, T, posto)
-- ---------------------------------------------------------------- WPN: armi caricate e bersaglio di ognuna
tasti(g, T, posto); local function p(o) return opz({ p = g }, o) end
local X0, X1 = -2.78, 2.78
for i, n in ipairs { "FWD", "INTMD", "AFT" } do local y = 2.24 - (i - 1) * .21; local b = "WP_B" .. i
	testo(n, X0 + .05, y, A, "verde", "Left", p()); testo(nil, X0 + .62, y, A, "bianco", "Left", p { testo = b .. "S" }); testo(nil, -.95, y, A, "bianco", "Right", p { testo = b .. "Q" }); testo(nil, .05, y, A, "bianco", "Right", p { testo = b .. "P" }); testo(nil, .22, y, A, "bianco", "Left", p { testo = b .. "D" })
	bordo((X0 + 1.95) / 2, y, 1.95 - X0, .19, "verde", p { se = { { "WP_STIVA", i - .5, i + .5 } } }) end
testo(nil, X1, 2.24, A, "ciano", "Right", p { testo = "WP_PODS" }); testo(nil, X1, 1.82, A, "giallo", "Right", p { testo = "WP_CON" })
linea({ { X0, 1.66 }, { X1, 1.66 } }, "verdino", p()); linea({ { .82, 1.66 }, { .82, -.36 } }, "verdino", p()); linea({ { X0, -.36 }, { X1, -.36 } }, "verdino", p())
testo(nil, X0 + .05, 1.52, A, "ciano", "Left", p { testo = "WP_AT" }); testo("ELEV FT", .76, 1.52, B, "verdino", "Right", p()); testo(nil, .92, 1.52, A, "ciano", "Left", p { testo = "WP_LT" }); testo("NM", X1, 1.52, B, "verdino", "Right", p())
for i = 1, 8 do local y = 1.32 - (i - 1) * .215; local a, l = "WP_A" .. i, "WP_L" .. i
	testo(nil, X0 + .05, y, B, "verde", "Left", p { testo = a .. "N" }); testo(nil, X0 + .28, y, B, "bianco", "Left", p { testo = a .. "T" }); testo(nil, X0 + 1.17, y, B, "bianco", "Left", p { testo = a .. "C", lar = .85 }); testo(nil, .76, y, B, "bianco", "Right", p { testo = a .. "E" })
	bordo((X0 + .80) / 2, y, .80 - X0, .19, "verde", p { se = { { "WP_ASEL", i - .5, i + .5 } } })
	testo(nil, .92, y, B, "bianco", "Left", p { testo = l .. "T" }); testo(nil, X1 - .04, y, B, "bianco", "Right", p { testo = l .. "C" }); bordo((.86 + X1) / 2, y, X1 - .86, .19, "verde", p { se = { { "WP_LSEL", i - .5, i + .5 } } }) end
testo("SELECTED", X0 + .05, -.52, B, "verdino", "Left", p()); testo(nil, X0 + .05, -.74, A, "ciano", "Left", p { testo = "WP_DN" }); testo(nil, X0 + .05, -.96, A, "bianco", "Left", p { testo = "WP_DC" }); testo(nil, X0 + .05, -1.18, A, "bianco", "Left", p { testo = "WP_DE" }); testo(nil, X0 + .05, -1.40, A, "bianco", "Left", p { testo = "WP_DB" })
testo(nil, X0 + .05, -1.70, A, "bianco", "Left", p { testo = "WP_RQ" }); testo(nil, X1, -1.70, A, "ciano", "Right", p { testo = "WP_STK" }); testo(nil, X0 + .05, -1.90, A, "verde", "Left", p { testo = "WP_RSI" }); testo(nil, X0 + .05, -1.90, A, "giallo", "Left", p { testo = "WP_RNO" }); testo(nil, X0 + .05, -2.10, B, "ciano", "Left", p { testo = "WP_CFG" })
campi(g, "WP_", 1.45, -.95); testo(nil, X0 + .05, -2.30, B, "giallo", "Left", p { testo = "WP_MSG" }); testo(nil, X1, -2.30, B, "ciano", "Right", p { testo = "WP_IN" })
local function r(n, par, a, b) riq(g, T, posto, n, par, a, b) end
r("MAN", "WP_MODE", .5, 1.5); r("CCRP", "WP_MODE", 1.5, 2.5); r("CARPET", "WP_MODE", 2.5, 3.5); r("ALL", "WP_TUTTE", .5, 1.5); r("WPT", "WP_FON", .5, 1.5); r("MARK", "WP_FON", 1.5, 2.5); r("COORD", "WP_ED", .5, 1.5)
testo("LAT LONG", X1, 2.03, A, "verdino", "Right", p { se = { { "WP_MG", -.5, .5 } } }); testo("MGRS GRID", X1, 2.03, A, "verdino", "Right", p { se = { { "WP_MG", .5, 1.5 } } })
end
return M
