-- Oculari del visore notturno visti da chi lo porta, mentre scendono davanti agli occhi o quando e' spento. L'immagine accesa la disegna DCS (avNightVisionGoggles). Come ind_visiera.lua: agganciato alla testa, vale anche in VR.
dofile(LockOn_Options.common_script_path .. "devices_defs.lua")
indicator_type = indicator_types.HELMET
purposes = { render_purpose.GENERAL, render_purpose.HUD_ONLY_VIEW }
page_subsets = { [1] = LockOn_Options.script_path .. "avio/pag_nvg.lua" }
pages = { { 1 } }
init_pageID = 1
use_parser = false
