-- Pagine WPN e TGT POD dell'OSO, disegnate sopra la carta dello schermo alto (richiamato da pagina_carta.lua; LATO "O"). Dati da oso.lua.
-- Disposizione e quasi tutte le scritte sono una scelta nostra: nessuna fonte pubblica mostra queste pagine leggibili (RIFERIMENTI.md, "Postazione OSO").
return function(f, W, H, tx, ty, YT)
local O = dofile(LockOn_Options.script_path .. "avio/oso.lua"); local A_ = dofile(LockOn_Options.script_path .. "avio/atp.lua")
local A, B = .10, .092
local lum = LUMINOSITA; LUMINOSITA = nil
local copre = rett(0, 0, W, H, M_ "nero", { p = f, taglio = h_clip_relations.REWRITE_LEVEL, se = { { "O_PAG", 1.5, 3.5 } } }); LUMINOSITA = lum      -- copre la carta e ne azzera le maschere
-- scelta della pagina, visibile anche con la carta
local scelta = gruppo(0, 0, { p = f, se = { { "O_NOMI", .5, 1.5 } } }); for i, t in ipairs(O.PAGINE) do local x = tx(6 + i); testo(t, x, -YT, A, "verde", "Center", { p = scelta }); bordo(x, -YT, #t * .078 + .10, .17, "verde", { p = scelta, se = { { "O_PAG", i - .5, i + .5 } } }) end
local WP = dofile(LockOn_Options.script_path .. "avio/pagina_wpn.lua")
local function posto(i) if i <= 9 then return tx(i), YT, "Center" elseif i <= 18 then return tx(i - 9), -YT, "Center" elseif i <= 26 then return -W / 2 + .08, ty(i - 18), "Left" end; return W / 2 - .08, ty(i - 26), "Right" end
local campi = WP.campi
WP.pagina(gruppo(0, 0, { p = f, se = { { "O_PAG", 1.5, 2.5 } } }), O.TASTI[2], posto)

-- ---------------------------------------------------------------- TGT POD: ripresa vera, simboli e dati
-- la ripresa riempie lo schermo: i nomi dei tasti laterali rientrano dentro l'immagine
local posto0 = posto; local function posto(i) local x, y, al = posto0(i); if i > 18 then x = x + (al == "Left" and .12 or -.12); y = y * .97 end; return x, y, al end
local function riq(g, n, par, a, b) WP.riq(g, O.TASTI[3], posto, n, par, a, b, "nero") end
local g0 = gruppo(0, 0, { p = f, se = { { "O_PAG", 2.5, 3.5 } } }); local g = dofile(LockOn_Options.script_path .. "avio/pagina_pod.lua")(g0, O, A_, "VID_O1", "GUA_O1", 3.60)
WP.tasti(gruppo(0, 0, { p = g0, se = { { "TP_SIM", -.5, .5 } } }), { [32] = "DCLT" }, posto, "nero"); riq(g0, "DCLT", "TP_SIM", -.5, .5)      -- col DCLT resta solo il suo tasto
 WP.tasti(g, O.TASTI[3], posto, "nero"); campi(g, "TP_", 0, -.95)
for i, n in ipairs { "WPT", "MARK", "TGT" } do WP.riq(g, { [18 + i] = n }, posto, n, "TP_VM", i - .5, i + .5, "nero") end; riq(g, "MT", "TP_VM", 3.5, 4.5)
do local x, y, al = posto(28); testo("DEL", x, y, .10, "giallo", al, { p = g, se = { { "TP_VM", 3.5, 4.5 } } }) end      -- cancella la traccia scelta, solo col menu MT aperto
 -- frecce del menu dei punti: compaiono solo a menu aperto (OSB 22 e 23)
for i, s in ipairs { 1, -1 } do local x, y = posto(21 + i); x = x + .17; local q = gruppo(0, 0, { p = g, se = { { "TP_VM", .5, 4.5 } } }); bordo(x, y, .34, .30, "ciano", { p = q }); poli({ { x - .10, y - .075 * s }, { x, y + .085 * s }, { x + .10, y - .075 * s } }, M_ "verde", { p = q }) end
riq(g, "SHO WPT", "TP_SW", .5, 1.5); riq(g, "SHO MK", "TP_SK", .5, 1.5); riq(g, "LASE", "TP_LASN", .5, 1.5); riq(g, "PTR", "TP_PTN", .5, 1.5); riq(g, "CODE", "TP_CDN", .5, 1.5); riq(g, "COORD", "TP_ED", .5, 1.5); riq(g, "RDR LINK", "TP_LEG", .5, 1.5)
end
