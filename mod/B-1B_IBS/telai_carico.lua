-- Campi come i supporti vuoti di DCS (Count = 0).
-- Sistemi di carico vuoti (solo telaio e peso) per le stive miste: gli oggetti stanno sulle stazioni dei singoli posti. Non sono armi: nessun oggetto agganciato. Forme gia' presenti in DCS (B-1B del gioco), chiamate per nome: nessun file copiato.
local V = dofile(current_mod_path .. "/Cockpit/Scripts/avio/stive.lua")
for i = 1, #V.SISTEMI do local n = V.SISTEMI[i]; local q = V.SISTEMA[n]
	declare_loadout {
		category = CAT_BOMBS, CLSID = q.id, attribute = { 4, 5, 32, WSTYPE_PLACEHOLDER }, Count = 0, Weight = q.kg, Cx_pil = 0,
		displayName = n .. _(" - empty, single stations (B-1B IBS)"), Picture = "",
		Elements = { { ShapeName = q.forma, IsAdapter = true } },
	}
end
-- Oggetti singoli per le stive miste, liberi e guidati: l'arma e' quella di DCS, si aggiunge solo la spinta della rastrelliera (V.SPINTA).
for i = 1, #V.OGGETTI do local q = V.OGGETTI[i]; if q.tipo then
	local sp; if q.spolette then sp = Get_Fuze_GUISettings_Preset and Get_Fuze_GUISettings_Preset(q.spolette) elseif q.insieme then sp = Get_Combined_GUISettings_Preset and Get_Combined_GUISettings_Preset(q.insieme) end      -- pcall qui non esiste
	declare_loadout {
		category = q.missile and CAT_MISSILES or CAT_BOMBS, CLSID = q.id, attribute = { 4, q.missile and 4 or 5, 32, WSTYPE_PLACEHOLDER }, wsTypeOfWeapon = (q.missile and "weapons.missiles." or "weapons.bombs.") .. q.tipo, Count = 1, Weight = q.kg, Weight_Empty = 0, Cx_pil = 0, Cx_item = 0,
		displayName = q.s .. _(" (B-1B IBS)"), Picture = "", settings = sp, ejectVelocity = V.SPINTA, ejectDirection = { 0, -1, 0 }, ejectPitchRate = q.sis ~= "CBM" and V.BECCHEGGIO or nil,
		Elements = { { payload_CLSID = q.singolo } },
	}
end end
