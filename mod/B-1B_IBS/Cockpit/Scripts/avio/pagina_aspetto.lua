-- Menu della personalizzazione dell'equipaggio (aspetto.lua), a tutto schermo: personaggio al centro, punti e linee verso i nomi; primo piano dell'oggetto scelto con due frecce.
-- Immagini di strumenti/aspetto_ui_tex.py. Ogni foto e' fatta di strati trasparenti (blender/aspetto_foto.py), nell'ordine di ORD.
dofile(LockOn_Options.script_path .. "avio/disegno.lua")
local C = LockOn_Options.script_path .. "avio/"; local L, D, I = dofile(C .. "aspetto.lua"), dofile(C .. "aspetto_dati.lua"), dofile(C .. "aspetto_img.lua")
local asp = LockOn_Options.screen and LockOn_Options.screen.aspect or 16 / 9; SetCustomScale(1.0); U = L.scala(asp)
local Add0 = Add; Add = function(e) e.screenspace = ScreenType.SCREENSPACE_TRUE; Add0(e) end
local ON = { "LK_ON", .5, 1.5 }; local PW, PH = 2 * asp / U + .02, 2 / U + .02
local b = rett(0, 0, PW, PH, M_ "nero", { se = { ON }, invisibile = true, taglio = h_clip_relations.REWRITE_LEVEL })
local function e_(n, v) return { "LK_" .. n, v - .5, v + .5 } end
local function fuori(n, v) return { "LK_" .. n, v + .5, 99 } end
figura(0, 0, PW, PH, M_("pieno", 255, "look_fondo"), { p = b, se = { ON } })
local function img(f, foglio, x, y, w, h, q, se, c, a, p, op) local s = { ON }; for _, k in ipairs(se or {}) do s[#s + 1] = k end
	local u0, v0, u1, v1 = q[1] / f.w, q[2] / f.h, (q[1] + q[3]) / f.w, (q[2] + q[4]) / f.h; figura(x, y, w, h, M_(c or "pieno", a or 255, "look_" .. foglio), { p = p or b, se = s, op = op, uv = { { u0, v0 }, { u1, v0 }, { u1, v1 }, { u0, v1 } } }) end
-- foto: si sposta tutta insieme quando cambia la vista
local fg = gruppo(0, 0, { p = b, x = "LK_DX", y = "LK_DY" })
local ORD = { "tuta", "corpo", "guanti", "braccia", "sciarpa", "volto", "barba", "occhiali", "elmo", "casco", "visiera", "petto", "spalla_sx", "spalla_dx", "orologio" }; local NV = {}; for _, v in ipairs(D.VOCI) do NV[v.k] = #v end
for n, vi in ipairs(I.viste) do
	local function strato(k, se) local q = vi.p[k]; if q then se[#se + 1] = e_("VISTA", n); img(vi, "v_" .. vi.n, q[5], q[6], q[7], q[8], q, se, nil, nil, fg) end end
	for _, k in ipairs(ORD) do
		if k == "corpo" or k == "elmo" then strato(k, {})
		elseif k == "barba" then for f = 0, NV.volto - 1 do for i = 1, NV.barba - 1 do strato("barba_" .. f .. "_" .. i, { e_("volto", f), e_("barba", i) }) end end
		else local da = k == "braccia" and "volto" or k; for i = 0, NV[da] - 1 do strato(k .. "_" .. i, k == "visiera" and { e_(da, i), e_("CALOTTA", 1) } or { e_(da, i) }) end end
	end
end
local T = I.scritte; local function segno(n, x, y, w, h, se, c, a, p, op) img(T, "scritte", x, y, w, h, T.p[n], se, c, a, p, op) end
segno("velo", 0, .02, 2.5, 2.5, nil, "nero", nil, nil, "LK_VELO")      -- copre la foto mentre cambia
segno("velo", 0, -.86, 2.2, .62, { e_("VISTA", 1), { "LK_FUO", .5, 99 } }, "nero", 130)      -- la tuta si guarda intera: ombra sotto il nome, che cadrebbe sulle gambe
-- scritta alta h (corpo del carattere), con al = -1 comincia in x, 0 centrata, 1 finisce in x
local function scritta(n, x, y, h, al, se, c, a) local q = T.p[n]; local g = h * 1.5 / q[4]; local w = q[3] * g; segno(n, x - (al or 0) * (w / 2 - 3 * g), y, w, q[4] * g, se, c, a) end
-- in alto: posti, chiudi; nel primo piano, torna
for i = 1, 4 do local x = (i - 2.5) * L.TP; scritta("posto_" .. i, x, L.ALTO, .036, 0, { fuori("POSTO", i) }, nil, 115); if i > 1 then scritta("posto_" .. i, x, L.ALTO, .036, 0, { { "LK_POSTO", 0, i - .5 } }, nil, 115) end
	scritta("posto_" .. i, x, L.ALTO, .036, 0, { e_("SU", i) }); scritta("posto_" .. i, x, L.ALTO, .036, 0, { e_("POSTO", i) }); segno("pieno", x, L.ALTO - .045, .10, .005, { e_("POSTO", i) }, "scelta") end
segno("chiudi", L.XCH, L.ALTO, .055, .055, nil, nil, 140); segno("chiudi", L.XCH, L.ALTO, .055, .055, { e_("SU", 5) })
local FU = { "LK_FUO", .5, 99 }; for _, q in ipairs { { nil, 140 }, { e_("SU", 6), 255 } } do segno("torna", L.XTO - .085, L.ALTO, .03, .045, { FU, q[1] }, nil, q[2]); scritta("b_BACK", L.XTO + .02, L.ALTO, .030, 0, { FU, q[1] }, nil, q[2]) end
local INT = e_("FUO", 0)
for i, q in ipairs(L.BOT) do scritta("b_" .. q[1], q[2], L.BY_, .030, 0, { INT }, nil, 140); scritta("b_" .. q[1], q[2], L.BY_, .030, 0, { INT, e_("SU", 6 + i) }) end
-- vista intera: punto, linea, nome della voce e scelta attuale; giallo sotto il mouse
for j, v in ipairs(D.VOCI) do local k = v.k; local c, n = { "LK_N_" .. k, -.5, 99 }, I.nomi[k]; local s, y, p = n[1], n[2], I.viste[1].punti[k]; local x = s * I.XN
	local V = { { p[1], p[2] }, { s * (I.XN - .20), y }, { s * (I.XN - .02), y } }
	linea(V, "bianco", { p = b, sp = .0042, vero = true, a = 130, se = { ON, INT, c } }); linea(V, "scelta", { p = b, sp = .006, vero = true, se = { ON, INT, c, e_("SU", 20 + j) } })
	segno("punto", p[1], p[2], .020, .020, { INT, c }); segno("punto", p[1], p[2], .026, .026, { INT, c, e_("SU", 20 + j) }, "scelta"); segno("cerchio", p[1], p[2], .058, .058, { INT, c, e_("SU", 20 + j) }, "scelta")
	scritta("t_" .. k, x, y + .030, .026, -s, { INT, c }, nil, 150); scritta("t_" .. k, x, y + .030, .026, -s, { INT, c, e_("SU", 20 + j) }, "scelta")
	for i = 0, #v - 1 do scritta(k .. "_" .. i, x, y - .020, .046, -s, { INT, e_("N_" .. k, i) }) end
	-- primo piano: nome grande, titolo piccolo, puntini
	local F = e_("FUO", j); scritta("t_" .. k, 0, L.NY.titolo, .028, 0, { F }, nil, 150); for i = 0, #v - 1 do scritta(k .. "_" .. i, 0, L.NY.nome, .072, 0, { F, e_("N_" .. k, i) }) end
	-- negli altri primi piani: punto per saltare a un oggetto vicino, col nome sotto il mouse
	for n = 1, #I.viste do local q = I.viste[n].punti[k]; if q and n > 1 then local se = { e_("VISTA", n), c, FU }
		for _, z in ipairs { { "LK_FUO", .5, j - .5 }, { "LK_FUO", j + .5, 99 } } do if z[3] > z[2] then segno("punto", q[1], q[2], .018, .018, { se[1], c, z }, nil, 170) end end
		local h = { se[1], c, FU, e_("SU", 20 + j) }; segno("punto", q[1], q[2], .024, .024, h, "scelta"); segno("cerchio", q[1], q[2], .056, .056, h, "scelta"); scritta("t_" .. k, q[1], q[2] + .055, .026, 0, h) end end
end
local fatti = {}; for _, v in ipairs(D.VOCI) do local n = v.k == "volto" and 6 or #v; if not fatti[n] then fatti[n] = true; for i = 1, n do segno("punto", (i - 1 - (n - 1) / 2) * L.PP, L.NY.pagina, .011, .011, { FU, e_("PN", n) }, nil, 100) end end end
do local q = T.p.punto; figura(0, L.NY.pagina, .016, .016, M_("scelta", 255, "look_scritte"), { p = b, x = "LK_PX", se = { ON, FU }, uv = { { q[1] / T.w, q[2] / T.h }, { (q[1] + q[3]) / T.w, q[2] / T.h }, { (q[1] + q[3]) / T.w, (q[2] + q[4]) / T.h }, { q[1] / T.w, (q[2] + q[4]) / T.h } } }) end
for i, n in ipairs { "indietro", "avanti" } do local x = (i * 2 - 3) * L.FR; segno(n, x, L.FRY, .084, .14, { FU }, nil, 150); segno(n, x, L.FRY, .096, .16, { FU, e_("SU", 9 + i) }) end
local VO; for j, v in ipairs(D.VOCI) do if v.k == "volto" then VO = e_("FUO", j) end end
for i, n in ipairs { "MALE", "FEMALE" } do local x = (i * 2 - 3) * L.SX; scritta("b_" .. n, x, L.SY, .030, 0, { VO }, nil, 100); scritta("b_" .. n, x, L.SY, .030, 0, { VO, e_("SU", 11 + i) }); scritta("b_" .. n, x, L.SY, .030, 0, { VO, e_("sesso", i - 1) }); segno("pieno", x, L.SY - .036, .08, .004, { VO, e_("sesso", i - 1) }, "scelta") end
