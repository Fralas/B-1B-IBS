dofile(LockOn_Options.common_script_path .. "devices_defs.lua")
indicator_type = indicator_types.COMMON
init_pageID = 1
purposes = { render_purpose.SCREENSPACE_INSIDE_COCKPIT }
page_subsets = { [1] = LockOn_Options.script_path .. "avio/pag_LAV_0.lua" }
pages = { { 1 } }
