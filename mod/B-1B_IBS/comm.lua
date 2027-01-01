-- Menu radio degli aerei di DCS (gregari, torre, AWACS, tanker, Ground Crew). Senza questo file DCS usa il menu dei mezzi di terra.
local parameters = { fighter = false, radar = true, ECM = false, refueling = true }
-- schermata di carico a terra: la finestra "Rearm & Refuel" di DCS vive qui, non nell'interfaccia dell'editor. Un errore non tocca il menu.
if MissionResourcesDialog then
	local g = require('_G'); local ok, e = g.pcall(function() local MOD = require('lfs').writedir() .. 'Mods/aircraft/B-1B_IBS'; g.dofile(MOD .. '/Carico/carico_dcs.lua').a_terra(g, MissionResourcesDialog, MOD, function() return data.pUnit end) end)
	if not ok and g.log then g.log.write('B-1B IBS', g.log.INFO, 'carico: ERRORE nel riarmo: ' .. tostring(e)) end
end
utils.verifyChunk(utils.loadfileIn('Scripts/UI/RadioCommandDialogPanel/Config/LockOnAirplane.lua', getfenv()))(parameters)

-- Aria esterna (ACU): il menu comune di DCS ha solo la corrente, ogni aereo aggiunge l'aria da se' (come F-14 e F/A-18C). La risposta arriva come GroundAirOn / GroundAirOff (avviamento.lua). Niente "Apply": da' aria per avviare i motori, il B-1B usa le APU.
local menus = data.menus
menus['Ground Air Supply'] = { name = _('Ground Air Supply'), items = {
	[1] = { name = _('Connect'), command = sendMessage.new(Message.wMsgLeaderGroundToggleAir, true) },
	[2] = { name = _('Disconnect'), command = sendMessage.new(Message.wMsgLeaderGroundToggleAir, false) } } }
local voci = menus['Ground Crew'].items
voci[#voci + 1] = { name = _('Ground Air Supply'), submenu = menus['Ground Air Supply'] }
