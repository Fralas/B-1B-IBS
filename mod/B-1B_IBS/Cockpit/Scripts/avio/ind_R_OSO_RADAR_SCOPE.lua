dofile(LockOn_Options.common_script_path .. "devices_defs.lua")
indicator_type = indicator_types.COMMON
init_pageID = 1
purposes = { render_purpose.GENERAL }
page_subsets = { [1] = LockOn_Options.script_path .. "avio/pag_R_OSO_RADAR_SCOPE.lua" }
pages = { { 1 } }
dynamically_update_geometry = true      -- tutti gli schermi si muovono: tremori dei pannelli (cabina_effetti.py), schermo centrale scorrevole
