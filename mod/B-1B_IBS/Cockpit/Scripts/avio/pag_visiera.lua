dofile(LockOn_Options.common_script_path .. "elements_defs.lua")
SetCustomScale(1.0)
for tipo = 0, 4 do      -- lente scelta nella personalizzazione (aspetto.lua): fumo, trasparente, gialla, blu, oro
local v = CreateElement "ceTexPoly"
v.name = "visiera" .. tipo
v.material = MakeMaterial(LockOn_Options.script_path .. "avio/scr_visiera" .. (tipo > 0 and "_" .. tipo or "") .. ".dds", { 255, 255, 255, 255 })      -- strumenti/visiera.py: lascia passare il 30% della luce
v.vertices = { { -4, 4 }, { 4, 4 }, { 4, -4 }, { -4, -4 } }
v.tex_coords = { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 } }
v.indices = { 0, 1, 2, 0, 2, 3 }
v.collimated = true
v.h_clip_relation = h_clip_relations.REWRITE_LEVEL
v.level = DEFAULT_LEVEL
v.use_mipfilter = true
v.element_params = { "B1B_VISIERA", "B1B_VISIERA_SU", "B1B_VISIERA_TIPO" }
v.controllers = { { "opacity_using_parameter", 0 }, { "move_up_down_using_parameter", 1, 1 }, { "parameter_in_range", 2, tipo - .5, tipo + .5 } }      -- scende dall'alto
Add(v)
end
