-- PROVA: telecamera fissa del pod. ccGunCamera e' la cinemitragliatrice interna di DCS (stesso uso dell'MB-339); la ripresa finisce nello schermo interno 0 (mfd0).
dofile(LockOn_Options.common_script_path .. "devices_defs.lua")
dofile(LockOn_Options.common_script_path .. "ViewportHandling.lua")
local C = dofile(LockOn_Options.script_path .. "avio/camera.lua")
render_target       = C.SCHERMO
render_target_always = true
indicator_type      = indicator_types.COMMON
page_subsets        = { LockOn_Options.script_path .. "avio/camera_pag.lua" }
pages               = { { 1 } }
init_pageID         = 1
-- Contatore di DCS, fisso a 30: il ritmo vero delle immagini lo decide la libreria (fm/pod_camera.h, tocca): una ripresa ogni tre fotogrammi
shots_per_second    = 30
maximum_frame_count = 2000000000      -- e' un limite totale: finito quello la ripresa si ferma per sempre
camera              = { pos = C.POS, elevation = C.EL, fov = C.CAMPO }
options_source      = "B-1B_IBS"      -- opzioni speciali del modulo: gunCamera = 2 (sempre)
update_screenspace_diplacement(C.ASP, false, 0)
dedicated_viewport_arcade = dedicated_viewport
-- PROVA: nel registro il valore dell'opzione letto da DCS (2 = sempre accesa; nil o 0 = la telecamera resta spenta)
if log and log.write and get_plugin_option_value then pcall(function() log.write("B-1B", log.INFO, "telecamera pod: gunCamera = " .. tostring(get_plugin_option_value(options_source, "gunCamera", "local"))) end) end
