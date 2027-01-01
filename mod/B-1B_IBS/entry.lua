-- B-1B pilotabile con cabina IBS.
local ID = "B-1B IBS"
self_ID = ID

declare_plugin(ID, {
	installed     = true,
	dirName       = current_mod_path,
	displayName   = _("B-1B IBS"),
	fileMenuName  = _("B-1B IBS"),
	shortName     = "B-1B IBS",
	developerName = "",
	version       = "0.2",
	binaries      = { "B1B_IBS_FM" },
	state         = "installed",
	info          = _("B-1B con cabina IBS (versione di prova)"),
	-- un raccoglitore di comandi per postazione; il cambio al cambio di posto e' in fm/dcs.cpp
	InputProfiles = { ["B-1B_IBS"] = current_mod_path .. "/Input", ["B-1B_IBS_DSO"] = current_mod_path .. "/Input/DSO", ["B-1B_IBS_OSO"] = current_mod_path .. "/Input/OSO" },
	LogBook       = { { name = _("B-1B IBS"), type = "B-1B_IBS" } },
	Options       = { { name = _("B-1B IBS"), nameId = "B-1B_IBS", dir = "Options" } },
})

mount_vfs_model_path(current_mod_path .. "/Shapes")
mount_vfs_texture_path(current_mod_path .. "/Textures")
mount_vfs_model_path(current_mod_path .. "/Cockpit/Shape")
mount_vfs_texture_path(current_mod_path .. "/Cockpit/Textures")

dofile(current_mod_path .. "/telai_carico.lua")
dofile(current_mod_path .. "/atp_carico.lua")
dofile(current_mod_path .. "/aereo.lua")
dofile(current_mod_path .. "/Views.lua")
make_view_settings("B-1B_IBS", ViewSettings, SnapViews)
-- Modello di volo esterno: bin/B1B_IBS_FM.dll, sorgente e fonti in mod/sorgenti/fm
dofile(current_mod_path .. "/sospensioni.lua")
make_flyable("B-1B_IBS", current_mod_path .. "/Cockpit/Scripts/", {
	[1] = self_ID, [2] = "B1B_IBS_FM",
	center_of_mass    = { 0, 0, 0 },
	moment_of_inertia = { 2.4e6, 1.02e7, 8.0e6, 0 },      -- a vuoto, kg m2: stima dai raggi d'inerzia tipici, nessun valore pubblico
	suspension        = sospensioni,
}, current_mod_path .. "/comm.lua")

plugin_done()
