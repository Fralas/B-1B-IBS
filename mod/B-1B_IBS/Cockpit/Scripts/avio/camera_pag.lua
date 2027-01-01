-- DCS riprende la telecamera solo se la sua pagina usa la propria immagine: un quadretto fuori campo col materiale della ripresa, piu' il controllo di serie che lo chiede in ogni caso
dofile(LockOn_Options.common_script_path .. "elements_defs.lua")
SetCustomScale(1.0)
local C = dofile(LockOn_Options.script_path .. "avio/camera.lua")
local e = CreateElement "ceTexPoly"
e.name, e.material, e.controllers = "camera_viva", "render_target_" .. (C.SCHERMO + 1), { { "increase_render_target_counter" } }
e.vertices, e.indices, e.tex_coords, e.screenspace = { { 40, 41 }, { 41, 41 }, { 41, 40 }, { 40, 40 } }, { 0, 1, 2, 0, 2, 3 }, { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 } }, ScreenType.SCREENSPACE_TRUE
Add(e)
