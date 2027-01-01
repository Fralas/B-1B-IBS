local DbOption = require('Options.DbOption')
local _ = require('i18n').ptranslate
-- schermata di carico (Carico/carico_dcs.lua): si avvia da qui perche' DCS esegue questo file nell'interfaccia; da entry.lua require non si vede. Un errore non tocca le opzioni.
do
	local MOD = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("\\", "/"):match("^(.*)/Options/[^/]*$") or require("lfs").writedir() .. "Mods/aircraft/B-1B_IBS"
	local ok, e = pcall(function() dofile(MOD .. "/Carico/carico_dcs.lua").init({ ambiente = package.loaded._G or _G }, MOD .. "/Carico/", MOD) end)
	if not ok and log then log.write("B-1B IBS", log.INFO, "carico: ERRORE all'avvio: " .. tostring(e)) end
	ok, e = pcall(function() dofile(MOD .. "/Carico/sguardo.lua")(package.loaded._G or _G, "opzioni") end)      -- direzione dello sguardo per la camminata
	if not ok and log then log.write("B-1B IBS", log.INFO, "cammina: ERRORE: " .. tostring(e)) end
end
-- 2 = telecamera sempre disponibile (valori fissati da DCS per ccGunCamera)
return { gunCamera = DbOption.new():setValue(2):combo({ DbOption.Item(_('OFF')):Value(0), DbOption.Item(_('ONLY FOR TRACKS')):Value(1), DbOption.Item(_('ON')):Value(2) }),
	-- telecamera orientabile: riscrive in memoria l'inquadratura di DCS; OFF = telecamera fissa
	podSteer = DbOption.new():setValue(1):combo({ DbOption.Item(_('OFF')):Value(0), DbOption.Item(_('ON')):Value(1) }),
	-- laser e puntatore IR veri (fm/laser.h); OFF = il laser da' solo la distanza
	podLaser = DbOption.new():setValue(1):combo({ DbOption.Item(_('OFF')):Value(0), DbOption.Item(_('ON')):Value(1) }) }
