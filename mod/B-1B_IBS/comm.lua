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

-- Visore notturno o visiera sul casco (avio/nvg.lua): stesso nome di menu degli aerei di DCS. In Ground Crew a terra e in F9 del menu principale sempre, anche in volo: qui il cambio lo fa il pilota con le sue mani.
-- Il comando passa da Export.LoSetCommand, come fa Carico/sguardo.lua.
local G_ = require and require('_G')
local function casco(c, v) return { perform = function() local E = G_ and G_.Export; if E and E.LoSetCommand then E.LoSetCommand(c, v) elseif G_ and G_.log then G_.log.write('B-1B IBS', G_.log.INFO, 'NVG: LoSetCommand non disponibile') end end } end
menus['Change helmet-mounted device'] = { name = _('Change helmet-mounted device'), items = {
	[1] = { name = _('Setup NVG'), command = casco(10270, 2) },
	[2] = { name = _('Setup visor'), command = casco(10270, 3) },
	[3] = { name = _('NVG green phosphor'), command = casco(10269, 2) },
	[4] = { name = _('NVG white phosphor'), command = casco(10269, 3) } } }
voci[#voci + 1] = { name = _('Change helmet-mounted device'), submenu = menus['Change helmet-mounted device'] }
data.rootItem.builders[#data.rootItem.builders + 1] = function(self, menu) if not menu.items[9] then menu.items[9] = { name = _('Change helmet-mounted device'), submenu = menus['Change helmet-mounted device'] } end end
