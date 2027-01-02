dofile(LockOn_Options.script_path .. "devices.lua")
dofile(LockOn_Options.common_script_path .. "tools.lua")

MainPanel = { "ccMainPanel", LockOn_Options.script_path .. "mainpanel_init.lua" }

creators = {}
creators[devices.COCKPIT] = { "avLuaDevice", LockOn_Options.script_path .. "ciclo.lua" }
creators[devices.INOLTRO] = { "avLuaDevice", LockOn_Options.script_path .. "inoltro.lua" }      -- clic sui comandi oltre 3999
creators[devices.DATALINK] = { "avSimpleRadar", LockOn_Options.script_path .. "avio/datalink.lua" }
creators[devices.RWR] = { "avSimpleRWR", LockOn_Options.script_path .. "avio/rwr.lua" }
creators[devices.ARMI] = { "avSimpleWeaponSystem", LockOn_Options.script_path .. "avio/armi.lua" }      -- contenuto delle stive per AUTOLOAD
creators[devices.ELETTRICO] = { "avSimpleElectricSystem", LockOn_Options.script_path .. "radio/elettrico.lua" }
-- Una radio creata da Lua non diventa da sola quella con cui DCS parla all'IA: lo fa segui_radio in fm/dcs.cpp, con l'indirizzo passato da avionica.lua
-- avUHF_ARC_164 non lascia comandare accensione, volume, silenziamento e guardia; avDefaultLuaRadio si'. Per tornare indietro basta rimettere qui avUHF_ARC_164: il resto e' protetto
creators[devices.UHF] = { "avDefaultLuaRadio", LockOn_Options.script_path .. "radio/uhf.lua", { devices.INTERFONO, devices.ELETTRICO } }
creators[devices.UHF2] = { "avDefaultLuaRadio", LockOn_Options.script_path .. "radio/uhf2.lua", { devices.INTERFONO, devices.ELETTRICO } }
-- DCS consegna la frequenza scritta nella missione solo ad avUHF_ARC_164 (letto in DCS: 262 contro 10 kHz di avDefaultLuaRadio). Questo apparato serve solo a leggerla: fuori dall'interfono, non trasmette
creators[devices.FREQ_MISSIONE] = { "avUHF_ARC_164", LockOn_Options.script_path .. "radio/freq_missione.lua", { devices.ELETTRICO } }
creators[devices.INTERFONO] = { "avIntercom", LockOn_Options.script_path .. "radio/interfono.lua", { devices.UHF, devices.VHF, devices.FM, devices.UHF2, devices.ELETTRICO } }
-- avVHF_ARC_186 ignora set_frequency (provato in DCS): avDefaultLuaRadio accetta da 30 a 400 MHz
creators[devices.VHF] = { "avDefaultLuaRadio", LockOn_Options.script_path .. "radio/vhf.lua", { devices.INTERFONO, devices.ELETTRICO } }
creators[devices.NVG] = { "avNightVisionGoggles" }      -- immagine del visore notturno: la disegna DCS, anche in VR (un'immagine per occhio). Lo comanda avio/nvg.lua: 3001 guadagno, 3002 acceso o spento
creators[devices.FM] = { "avDefaultLuaRadio", LockOn_Options.script_path .. "radio/fm.lua", { devices.INTERFONO, devices.ELETTRICO } }

indicators = {}
-- PROVA: telecamera fissa del pod. Per prima: e' lei a creare il materiale render_target_1 usato dalla pagina TGT POD
indicators[1] = { "ccGunCamera", LockOn_Options.script_path .. "avio/camera_ini.lua", { {} } }
-- i nomi con R_ sono gli schermi di DSO e OSO
for _, n in ipairs { "MFD_L_PFD", "MFD_L_TSD", "MFD_R_PFD", "MFD_R_TSD", "CNMS_CDU", "R_DSO_MFD_1", "R_DSO_MFD_2", "R_DSO_MFD_3", "R_CENTRO_MFD", "R_OSO_MFD_1", "R_OSO_MFD_2", "R_OSO_RADAR_SCOPE", "TABLET" } do
	indicators[#indicators + 1] = { "ccIndicator", LockOn_Options.script_path .. "avio/ind_" .. n .. ".lua", nil, { { "PTR-" .. n .. "-CENTER", "PTR-" .. n .. "-DOWN", "PTR-" .. n .. "-RIGHT" } } }
end
-- finestre delle radio: il modello non vi ha connettori, quindi si parte dalla terna di uno schermo complanare, mosso dagli stessi argomenti, e ci si sposta (metri: sx_l verso chi guarda se negativo, sy_l in alto, sz_l a destra). Misure dai connettori dei comandi vicini
for _, q in ipairs { { "RADIO_ANT", "CNMS_CDU", .0011, .07804, -.00667 }, { "RADIO_OSO", "R_CENTRO_MFD", -.00043, .42545, -.09525 }, { "SATCOM", "R_CENTRO_MFD", -.00043, .31115, -.09652 } } do
	indicators[#indicators + 1] = { "ccIndicator", LockOn_Options.script_path .. "avio/ind_" .. q[1] .. ".lua", nil, { { "PTR-" .. q[2] .. "-CENTER", "PTR-" .. q[2] .. "-DOWN", "PTR-" .. q[2] .. "-RIGHT" }, { sx_l = q[3], sy_l = q[4], sz_l = q[5] } } }
end
-- lavagne: sei superfici (vetri e notepad, blender/cabina_lavagne.py) e il pannello fisso sullo schermo (avio/pagina_lavagna.lua)
for i = 1, 6 do local n = "LAV_" .. i; indicators[#indicators + 1] = { "ccIndicator", LockOn_Options.script_path .. "avio/ind_" .. n .. ".lua", nil, { { "PTR-" .. n .. "-CENTER", "PTR-" .. n .. "-DOWN", "PTR-" .. n .. "-RIGHT" } } } end
indicators[#indicators + 1] = { "ccIndicator", LockOn_Options.script_path .. "avio/ind_LAV_0.lua", nil }
indicators[#indicators + 1] = { "ccIndicator", LockOn_Options.script_path .. "avio/ind_LOOK.lua", nil }      -- personalizzazione dell'equipaggio (avio/pagina_aspetto.lua)
indicators[#indicators + 1] = { "ccIndicator", LockOn_Options.script_path .. "avio/ind_nvg.lua", nil }      -- oculari scuri del visore notturno mentre scende o da spento
indicators[#indicators + 1] = { "ccIndicator", LockOn_Options.script_path .. "avio/ind_visiera.lua", nil }      -- visiera del casco abbassata: velo scuro su tutta la vista
