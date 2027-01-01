-- Disegno delle lavagne (lavagna.lua). LAV = 0: il pannello fisso sullo schermo; LAV = 1-6: i tratti sul vetro o sul foglio, pollici dal centro dei connettori PTR-LAV_n (blender/cabina_lavagne.py).
dofile(LockOn_Options.script_path .. "avio/disegno.lua")
local L = dofile(LockOn_Options.script_path .. "avio/lavagna.lua")
local function tratti(k, sp, colori, luce, p, extra)      -- ogni linea esiste nei quattro colori: il parametro C dice quale si vede (0 = nessuna). Quella nera c'e' sempre sotto: copre il fondo come un pennarello vero, e il colore sopra puo' attenuarsi al buio senza diventare trasparente
	for n = 1, L.N do local s = "LV" .. k .. "_" .. n .. "_"; local pt, v = {}, {}; for j = 1, L.K do pt[j] = { s .. "X" .. j, s .. "Y" .. j, k > 0 and L.SUP[k].verso or 1 }; v[j] = { j * 1e-3, 0 } end
		for c, nome in ipairs(colori) do local se = { { s .. "C", c - .5, c == 1 and #colori + .5 or c + .5 } }; for _, q in ipairs(extra or {}) do se[#se + 1] = q end; linea(v, nome, { p = p, sp = sp, vero = true, punti = pt, se = se, op = not nome:find "nero" and luce or nil }) end end
end
if LAV > 0 then
	local q = L.SUP[LAV]; local f = rett(0, q.oy, q.w + .4, q.h + .4, M_ "nero", { nome = "fondo", invisibile = true, taglio = h_clip_relations.REWRITE_LEVEL })      -- non si vede: serve solo a DCS per ritagliare
	tratti(LAV, q.sp, q.carta and L.COL.carta or L.COL.vetro, q.carta and "LV_LUCE_P" or LAV < 3 and "LV_LUCE_A" or "LV_LUCE_V", gruppo(0, 0, { p = f })); return
end
-- pannello sullo schermo: qui l'unita' e' mezza altezza dello schermo
local asp = LockOn_Options.screen and LockOn_Options.screen.aspect or 16 / 9; SetCustomScale(1.0); U = L.scala(asp)
local Add0 = Add; Add = function(e) e.screenspace = ScreenType.SCREENSPACE_TRUE; Add0(e) end
local A = gruppo(0, L.BY / U, { x = "LV_X", gx = 1 / U, se = { { "LV_ON", .5, 1.5 } } })
local OM = 2 * L.OMBRA; local FIG = { [1] = "vetro", [3] = "oblo", [4] = "carta" }
for f, i in ipairs { 1, 3, 4 } do local q = L.SUP[i]; local w, h = q.w * q.s, q.h * q.s; local hb, su, giu = L.base(q); local colori = {}; for n, c in ipairs(q.carta and L.COL.carta or L.COL.vetro) do colori[n] = "s_" .. c end
	local se = { { "LV_ON", .5, 1.5 }, { "LV_FORMA", f - .5, f + .5 } }; local function img(x, y, a, b, nome, o) figura(x, y, a, b, M_("pieno", 255, "lav_" .. nome), o) end
	local b = rett(0, (su + giu) / 2, 2 * hb + OM, su - giu + OM, M_ "nero", { p = A, se = se, invisibile = true, taglio = h_clip_relations.REWRITE_LEVEL }); local t = gruppo(0, 0, { p = b }); local g, z = gruppo(L.x_foglio(), 0, { p = t }), gruppo(L.x_barra(q), 0, { p = t })
	img(0, 0, w + OM, h + OM, FIG[i], { p = g, op = not q.carta and "LV_LUCE_S" or nil }); if q.carta then rett(0, 0, w, h, M_ "nero", { p = g, op = "LV_BUIO" }) end      -- foglio o vetro; di notte la carta si scurisce
	tratti(0, q.sp * q.s, colori, "LV_LUCE_S", g, { { "LV_FORMA", f - .5, f + .5 } })
	img(0, h / 2 - .075, .62 + OM, .07 + OM, "piena", { p = g, se = { { "LV_PIENA", .5, 1.5 } } })
	-- barra: colori, gomma, annulla, svuota, chiudi
	img(0, 0, L.BW + OM, L.BH + OM, q.carta and "barra_c" or "barra_v", { p = z, op = "LV_LUCE_S" })
	for n = 1, #L.PULS do local y = L.y_puls(n); figura(0, y, .10, .10, M_("pieno", 26, "lav_disco"), { p = z, se = { { "LV_SOPRA", n - .5, n + .5 } } }); if n < 6 then img(0, y, .094, .094, "anello", { p = z, op = "LV_LUCE_S", se = { { "LV_COL", n - .5, n + .5 } } }) end end      -- sotto il mouse; in uso
	-- punta: pallino del colore in uso con un bordo chiaro, o cerchio della gomma
	local m = gruppo(0, 0, { p = g, x = "LV_PX", y = "LV_PY", se = { { "LV_PX", -3, 3 } } }); local d = math.max(q.sp * q.s * 1.3, .011)
	for n, c in ipairs(colori) do local s = { { "LV_COL", n - .5, n + .5 } }; figura(0, 0, d + .008, d + .008, M_("bianco", 200, "lav_disco"), { p = m, op = "LV_LUCE_S", se = s }); figura(0, 0, d, d, M_(c, 255, "lav_disco"), { p = m, se = s }) end
	local s = { { "LV_COL", 4.5, 5.5 } }; cerchio(0, 0, L.GOMMA, "scuro", { p = m, n = 28, sp = .007, vero = true, se = s }); cerchio(0, 0, L.GOMMA, "bianco", { p = m, n = 28, sp = .003, vero = true, se = s })
end
