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
-- PROVA 19 stazioni: gruppi di armi uguali sul lanciatore rotante, uno per ogni insieme di posti. Campi dei carichi interi MPRL di DCS (B_1B.lua); il telaio serve per gli attacchi, il suo peso e' gia' sulla stazione 1-3.
for n = 1, #V.TIPI do local q = V.TIPI[n]; local tutti = V.maschere(q)
	local sp; if q.spolette then sp = Get_Fuze_GUISettings_Preset and Get_Fuze_GUISettings_Preset(q.spolette) elseif q.insieme then sp = Get_Combined_GUISettings_Preset and Get_Combined_GUISettings_Preset(q.insieme) end
	for j = 1, #tutti do local p = tutti[j]; local el, nomi = { { ShapeName = V.SISTEMA.MPRL.forma, IsAdapter = true } }, {}
		for a = 1, #p do el[#el + 1] = { payload_CLSID = q.singolo, connector_name = V.attacco(p[a]) }; nomi[a] = tostring(p[a]) end
		declare_loadout {
			category = q.missile and CAT_MISSILES or CAT_BOMBS, CLSID = V.gruppo_id(q, p), attribute = { 4, q.missile and 4 or 5, 32, WSTYPE_PLACEHOLDER }, wsTypeOfWeapon = (q.missile and "weapons.missiles." or "weapons.bombs.") .. q.tipo,
			Count = #p, Weight = #p * q.kg, Weight_Empty = 0, Cx_pil = 0, Cx_item = 0, displayName = #p .. " x " .. q.s .. " MPRL " .. table.concat(nomi, " ") .. _(" (B-1B IBS)"), Picture = "", settings = sp,
			ejectVelocity = V.SPINTA, ejectDirection = { 0, -1, 0 }, ejectPitchRate = V.BECCHEGGIO, kind_of_shipping = 0, Elements = el,
		}
	end
end
