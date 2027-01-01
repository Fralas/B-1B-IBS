-- Visiera abbassata vista da chi la porta. Tipo HELMET, come i visori HMD: e' agganciata alla testa, quindi segue lo sguardo e in VR si disegna per tutti e due gli occhi.
-- Il proprio casco non si disegna mai (corpi.lua), quindi la lente del modello non si vedrebbe.
dofile(LockOn_Options.common_script_path .. "devices_defs.lua")
indicator_type = indicator_types.HELMET
purposes = { render_purpose.GENERAL, render_purpose.HUD_ONLY_VIEW }
page_subsets = { [1] = LockOn_Options.script_path .. "avio/pag_visiera.lua" }
pages = { { 1 } }
init_pageID = 1
use_parser = false
