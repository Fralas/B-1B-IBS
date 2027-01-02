dofile(LockOn_Options.common_script_path .. "elements_defs.lua")
SetCustomScale(1.0)
local v = CreateElement "ceTexPoly"
v.name = "nvg"
v.material = MakeMaterial(LockOn_Options.script_path .. "avio/scr_nvg.dds", { 255, 255, 255, 255 })      -- strumenti/nvg_tex.py
v.vertices = { { -1, 1 }, { 1, 1 }, { 1, -1 }, { -1, -1 } }      -- piano a distanza 1 dagli occhi: il campo del visore, 40 gradi, e' un cerchio di raggio .364
v.tex_coords = { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 } }
v.indices = { 0, 1, 2, 0, 2, 3 }
v.collimated = true
v.h_clip_relation = h_clip_relations.REWRITE_LEVEL
v.level = DEFAULT_LEVEL
v.use_mipfilter = true
v.element_params = { "B1B_NVG_VELO", "B1B_NVG_SU" }
v.controllers = { { "opacity_using_parameter", 0 }, { "move_up_down_using_parameter", 1, 1 } }      -- scende dall'alto
Add(v)
