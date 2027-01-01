local r = external_profile("Config/Input/Aircrafts/base_keyboard_binding.lua")
local n = r.keyCommands
local miei = { ["1"] = true, ["2"] = true, ["3"] = true, ["4"] = true, ["C"] = true }
for _i, x in pairs(n) do
	if x.combos then
		local c = {}
		for _, q in ipairs(x.combos) do if not (miei[q.key] and not (q.reformers and #q.reformers > 0)) then c[#c + 1] = q end end
		x.combos = #c > 0 and c or nil
	end
	if x.down and x.down == iCommandPlaneFonar and x.combos then local c = {}; for _, q in ipairs(x.combos) do if q.key ~= "C" then c[#c + 1] = q end end; x.combos = #c > 0 and c or nil end
	if x.down and x.down == iCommandMissionResourcesManagement then x.combos = { {key = "C", reformers = {"LCtrl"}}, {key = "C", reformers = {"RCtrl"}}, {key = "'", reformers = {"LAlt"}} }; x.name = _("EFB: loadout, rearm and refuel") end
end
local tr, volo = _, {}; for _, c in ipairs { "Flight Control", "Systems", "Modes", "Weapons", "Countermeasures" } do volo[c] = true; volo[tr(c)] = true end
for _i, x in pairs(n) do if volo[x.category] then x.combos = nil end end
for _, x in pairs(r.axisCommands or {}) do x.combos = nil end
-- comandi di serie: restano solo quelli che l'aereo esegue davvero
do local cat, tr, via = {}, _, {}
	if iCommandPlaneUpStart then cat[iCommandPlaneUpStart] = "Flight: Stick" end
	if iCommandPlaneDownStart then cat[iCommandPlaneDownStart] = "Flight: Stick" end
	if iCommandPlaneLeftStart then cat[iCommandPlaneLeftStart] = "Flight: Stick" end
	if iCommandPlaneRightStart then cat[iCommandPlaneRightStart] = "Flight: Stick" end
	if iCommandPlaneTrimUp then cat[iCommandPlaneTrimUp] = "Flight: Stick" end
	if iCommandPlaneTrimDown then cat[iCommandPlaneTrimDown] = "Flight: Stick" end
	if iCommandPlaneTrimLeft then cat[iCommandPlaneTrimLeft] = "Flight: Stick" end
	if iCommandPlaneTrimRight then cat[iCommandPlaneTrimRight] = "Flight: Stick" end
	if iCommandPlaneLeftRudderStart then cat[iCommandPlaneLeftRudderStart] = "Flight: Rudder" end
	if iCommandPlaneRightRudderStart then cat[iCommandPlaneRightRudderStart] = "Flight: Rudder" end
	if iCommandPlaneTrimLeftRudder then cat[iCommandPlaneTrimLeftRudder] = "Flight: Rudder" end
	if iCommandPlaneTrimRightRudder then cat[iCommandPlaneTrimRightRudder] = "Flight: Rudder" end
	if iCommandThrottleIncrease then cat[iCommandThrottleIncrease] = "Flight: Throttles" end
	if iCommandThrottleDecrease then cat[iCommandThrottleDecrease] = "Flight: Throttles" end
	if iCommandThrottle1Increase then cat[iCommandThrottle1Increase] = "Flight: Throttles" end
	if iCommandThrottle1Decrease then cat[iCommandThrottle1Decrease] = "Flight: Throttles" end
	if iCommandThrottle2Increase then cat[iCommandThrottle2Increase] = "Flight: Throttles" end
	if iCommandThrottle2Decrease then cat[iCommandThrottle2Decrease] = "Flight: Throttles" end
	if iCommandPlaneAUTIncreaseRegime then cat[iCommandPlaneAUTIncreaseRegime] = "Flight: Throttles" end
	if iCommandPlaneAUTDecreaseRegime then cat[iCommandPlaneAUTDecreaseRegime] = "Flight: Throttles" end
	if iCommandPlaneAirBrake then cat[iCommandPlaneAirBrake] = "Flight: Wings & Speed Brake" end
	if iCommandPlaneAirBrakeOn then cat[iCommandPlaneAirBrakeOn] = "Flight: Wings & Speed Brake" end
	if iCommandPlaneAirBrakeOff then cat[iCommandPlaneAirBrakeOff] = "Flight: Wings & Speed Brake" end
	if iCommandPlaneFlaps then cat[iCommandPlaneFlaps] = "Flight: Wings & Speed Brake" end
	if iCommandPlaneFlapsOn then cat[iCommandPlaneFlapsOn] = "Flight: Wings & Speed Brake" end
	if iCommandPlaneFlapsOff then cat[iCommandPlaneFlapsOff] = "Flight: Wings & Speed Brake" end
	if iCommandPlaneGear then cat[iCommandPlaneGear] = "Flight: Landing Gear & Brakes" end
	if iCommandPlaneGearUp then cat[iCommandPlaneGearUp] = "Flight: Landing Gear & Brakes" end
	if iCommandPlaneGearDown then cat[iCommandPlaneGearDown] = "Flight: Landing Gear & Brakes" end
	if iCommandPlaneWheelBrakeOn then cat[iCommandPlaneWheelBrakeOn] = "Flight: Landing Gear & Brakes" end
	if iCommandEnginesStart then cat[iCommandEnginesStart] = "Flight: Engines & APU" end
	if iCommandEnginesStop then cat[iCommandEnginesStop] = "Flight: Engines & APU" end
	if iCommandLeftEngineStart then cat[iCommandLeftEngineStart] = "Flight: Engines & APU" end
	if iCommandLeftEngineStop then cat[iCommandLeftEngineStop] = "Flight: Engines & APU" end
	if iCommandRightEngineStart then cat[iCommandRightEngineStart] = "Flight: Engines & APU" end
	if iCommandRightEngineStop then cat[iCommandRightEngineStop] = "Flight: Engines & APU" end
	if iCommandPlaneCockpitIllumination then cat[iCommandPlaneCockpitIllumination] = "Flight: Overhead Lights" end
	if iCommandPlaneEject then cat[iCommandPlaneEject] = "Flight: Ejection" end
	for _i, c in ipairs { "Flight Control", "Systems", "Modes", "Weapons", "Countermeasures" } do via[c] = true; via[tr(c)] = true end
	for _i, x in ipairs { iCommandPlaneShipTakeOff or false, iCommandCockpitShowPilotOnOff or false, iCommandViewLeftMirrorOn or false, iCommandViewRightMirrorOn or false, iCommandToggleMirrors or false } do if x then via[x] = true end end
	local b = {}; for _i, x in pairs(n) do local c = x.down or x.pressed; if cat[c] then x.category = tr(cat[c]); b[#b + 1] = x elseif not (via[x.category] or c and via[c]) then b[#b + 1] = x end end
	n = b; r.keyCommands = b
end
n[#n + 1] = { down = 10193, name = _("MAP scale +"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 10194, name = _("MAP scale -"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 10195, name = _("MAP next source"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 10196, name = _("MAP DCTR, on/off"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 10199, name = _("MAP N UP, on/off"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 10197, name = _("MAP OVLY menu, on/off"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 10198, up = 10198, value_down = 1, value_up = 0, name = _("LAMP TEST (hold)"), category = _("DSO Lights") }
n[#n + 1] = { down = 10200, name = _("ANNUNCIATORS, DIM/BRT toggle"), category = _("DSO Lights") }
n[#n + 1] = { down = 10203, value_down = 1, name = _("EXCM OPS, launch selected program"), category = _("DSO Countermeasures") }
n[#n + 1] = { down = 10204, value_down = 1, name = _("EXCM AUTO, on/off"), category = _("DSO Countermeasures") }
n[#n + 1] = { down = 10205, value_down = 1, name = _("EXCM next program (A, B, C, D)"), category = _("DSO Countermeasures") }
n[#n + 1] = { down = 10206, value_down = 1, name = _("ECM JAM, on/off"), category = _("DSO Countermeasures") }
n[#n + 1] = { down = 10207, value_down = 1, name = _("DECOY, deploy/retract"), category = _("DSO Countermeasures") }
n[#n + 1] = { down = 10208, value_down = 1, name = _("DECOY SEVER"), category = _("DSO Countermeasures") }
n[#n + 1] = { down = 10209, value_down = 1, name = _("RFS AUDIO, on/off"), category = _("DSO Countermeasures") }
n[#n + 1] = { down = 10234, value_down = 1, name = _("DEF next page (TEWS, LIST, PROGRAMS, ECM)"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 10231, value_down = 1, name = _("PROGRAMS next item"), category = _("DSO Programs") }
n[#n + 1] = { down = 10232, value_down = 1, name = _("PROGRAMS value +"), category = _("DSO Programs") }
n[#n + 1] = { down = 10233, value_down = 1, name = _("PROGRAMS value -"), category = _("DSO Programs") }
n[#n + 1] = { combos = {{key = '0', reformers = {'RCtrl'}}}, down = 10243, value_down = 1, name = _("PROGRAMS type 0"), category = _("DSO Programs") }
n[#n + 1] = { combos = {{key = '1', reformers = {'RCtrl'}}}, down = 10244, value_down = 1, name = _("PROGRAMS type 1"), category = _("DSO Programs") }
n[#n + 1] = { combos = {{key = '2', reformers = {'RCtrl'}}}, down = 10245, value_down = 1, name = _("PROGRAMS type 2"), category = _("DSO Programs") }
n[#n + 1] = { combos = {{key = '3', reformers = {'RCtrl'}}}, down = 10246, value_down = 1, name = _("PROGRAMS type 3"), category = _("DSO Programs") }
n[#n + 1] = { combos = {{key = '4', reformers = {'RCtrl'}}}, down = 10247, value_down = 1, name = _("PROGRAMS type 4"), category = _("DSO Programs") }
n[#n + 1] = { combos = {{key = '5', reformers = {'RCtrl'}}}, down = 10248, value_down = 1, name = _("PROGRAMS type 5"), category = _("DSO Programs") }
n[#n + 1] = { combos = {{key = '6', reformers = {'RCtrl'}}}, down = 10249, value_down = 1, name = _("PROGRAMS type 6"), category = _("DSO Programs") }
n[#n + 1] = { combos = {{key = '7', reformers = {'RCtrl'}}}, down = 10250, value_down = 1, name = _("PROGRAMS type 7"), category = _("DSO Programs") }
n[#n + 1] = { combos = {{key = '8', reformers = {'RCtrl'}}}, down = 10251, value_down = 1, name = _("PROGRAMS type 8"), category = _("DSO Programs") }
n[#n + 1] = { combos = {{key = '9', reformers = {'RCtrl'}}}, down = 10252, value_down = 1, name = _("PROGRAMS type 9"), category = _("DSO Programs") }
n[#n + 1] = { combos = {{key = '.', reformers = {'RCtrl'}}}, down = 10253, value_down = 1, name = _("PROGRAMS type decimal point"), category = _("DSO Programs") }
n[#n + 1] = { combos = {{key = 'Back', reformers = {'RCtrl'}}}, down = 10254, value_down = 1, name = _("PROGRAMS delete last digit"), category = _("DSO Programs") }
n[#n + 1] = { combos = {{key = 'Enter', reformers = {'RShift'}}}, down = 10235, value_down = 1, name = _("PROGRAMS enter"), category = _("DSO Programs") }
n[#n + 1] = { combos = {{key = 'Up', reformers = {'RCtrl'}}}, down = 10163, up = 10163, value_down = 1, value_up = 0, name = _("TEWS CURSOR up (hold)"), category = _("DSO TEWS") }
n[#n + 1] = { combos = {{key = 'Down', reformers = {'RCtrl'}}}, down = 10164, up = 10164, value_down = 1, value_up = 0, name = _("TEWS CURSOR down (hold)"), category = _("DSO TEWS") }
n[#n + 1] = { combos = {{key = 'Left', reformers = {'RCtrl'}}}, down = 10165, up = 10165, value_down = 1, value_up = 0, name = _("TEWS CURSOR left (hold)"), category = _("DSO TEWS") }
n[#n + 1] = { combos = {{key = 'Right', reformers = {'RCtrl'}}}, down = 10166, up = 10166, value_down = 1, value_up = 0, name = _("TEWS CURSOR right (hold)"), category = _("DSO TEWS") }
n[#n + 1] = { combos = {{key = 'Insert', reformers = {'RCtrl'}}}, down = 10169, name = _("TEWS CURSOR select threat"), category = _("DSO TEWS") }
n[#n + 1] = { combos = {{key = 'PageDown', reformers = {'RCtrl'}}}, down = 10241, value_down = 1, name = _("TEWS next threat"), category = _("DSO TEWS") }
n[#n + 1] = { combos = {{key = 'PageUp', reformers = {'RCtrl'}}}, down = 10242, value_down = 1, name = _("TEWS previous threat"), category = _("DSO TEWS") }
n[#n + 1] = { combos = {{key = 'N', reformers = {'LShift'}}}, down = 10263, value_down = 1, name = _("MY WINDOW, open/close"), category = _("DSO Drawing Board") }
n[#n + 1] = { combos = {{key = 'N', reformers = {'LCtrl'}}}, down = 10264, value_down = 1, name = _("MY NOTEPAD, open/close"), category = _("DSO Drawing Board") }
n[#n + 1] = { combos = {{key = 'P', reformers = {'RShift', 'RCtrl'}}}, down = 10162, name = _("SHOW/HIDE own body"), category = _("DSO Crew") }
n[#n + 1] = { combos = {{key = 'V', reformers = {'RShift', 'RCtrl'}}}, down = 10175, name = _("HELMET VISOR, up/down"), category = _("DSO Crew") }
n[#n + 1] = { combos = {{key = 'M', reformers = {'RShift', 'RCtrl'}}}, down = 10236, name = _("OXYGEN MASK, on/off"), category = _("DSO Crew") }
n[#n + 1] = { down = 10237, name = _("OXYGEN MASK, on/off: pilot"), category = _("DSO Crew") }
n[#n + 1] = { down = 10238, name = _("OXYGEN MASK, on/off: copilot"), category = _("DSO Crew") }
n[#n + 1] = { down = 10239, name = _("OXYGEN MASK, on/off: DSO"), category = _("DSO Crew") }
n[#n + 1] = { down = 10240, name = _("OXYGEN MASK, on/off: OSO"), category = _("DSO Crew") }
n[#n + 1] = { combos = {{key = 'C', reformers = {'LShift'}}}, down = 10230, value_down = 1, name = _("CREW LADDER, lower/raise"), category = _("DSO Crew") }
n[#n + 1] = { combos = {{key = 'U', reformers = {'LShift'}}}, down = 10255, value_down = 1, name = _("STAND UP / SIT DOWN"), category = _("DSO Crew") }
n[#n + 1] = { combos = {{key = 'W'}}, down = 10256, up = 10256, value_down = 1, value_up = 0, name = _("WALK forward"), category = _("DSO Crew") }
n[#n + 1] = { combos = {{key = 'S'}}, down = 10257, up = 10257, value_down = 1, value_up = 0, name = _("WALK backward"), category = _("DSO Crew") }
n[#n + 1] = { combos = {{key = 'A'}}, down = 10258, up = 10258, value_down = 1, value_up = 0, name = _("WALK left"), category = _("DSO Crew") }
n[#n + 1] = { combos = {{key = 'D'}}, down = 10259, up = 10259, value_down = 1, value_up = 0, name = _("WALK right"), category = _("DSO Crew") }
n[#n + 1] = { combos = {{key = 'L', reformers = {'RShift', 'RCtrl'}}}, down = 10265, value_down = 1, name = _("CREW CUSTOMIZATION, open/close"), category = _("DSO Crew") }
n[#n + 1] = { combos = {{key = "1"}}, down = iCommandViewCockpitChangeSeat, value_down = 1, name = _("SEAT: pilot"), category = _("DSO Crew") }
n[#n + 1] = { combos = {{key = "2"}}, down = iCommandViewCockpitChangeSeat, value_down = 2, name = _("SEAT: copilot"), category = _("DSO Crew") }
n[#n + 1] = { combos = {{key = "3"}}, down = iCommandViewCockpitChangeSeat, value_down = 3, name = _("SEAT: DSO"), category = _("DSO Crew") }
n[#n + 1] = { combos = {{key = "4"}}, down = iCommandViewCockpitChangeSeat, value_down = 4, name = _("SEAT: OSO"), category = _("DSO Crew") }
n[#n + 1] = { combos = {{key = "C"}}, down = iCommandNetCrewRequestControl, name = _("REQUEST AIRCRAFT CONTROL"), category = _("DSO Crew") }
n[#n + 1] = { down = 10210, value_down = 1, name = _("RADIO next channel"), category = _("DSO Radio & ICS") }
n[#n + 1] = { down = 10211, value_down = 1, name = _("RADIO previous channel"), category = _("DSO Radio & ICS") }
n[#n + 1] = { down = 10212, value_down = 1, name = _("RADIO XMIT, UHF 1 / UHF 2"), category = _("DSO Radio & ICS") }
n[#n + 1] = { down = 10213, value_down = 1, name = _("RADIO volume +"), category = _("DSO Radio & ICS") }
n[#n + 1] = { down = 10214, value_down = 1, name = _("RADIO volume -"), category = _("DSO Radio & ICS") }
n[#n + 1] = { down = 10215, value_down = 1, name = _("RADIO PRST/MAN"), category = _("DSO Radio & ICS") }
n[#n + 1] = { down = 10216, value_down = 1, name = _("RADIO GUARD 243/MAN"), category = _("DSO Radio & ICS") }
n[#n + 1] = { down = 10217, value_down = 1, name = _("RADIO +1 MHz"), category = _("DSO Radio & ICS") }
n[#n + 1] = { down = 10218, value_down = 1, name = _("RADIO -1 MHz"), category = _("DSO Radio & ICS") }
n[#n + 1] = { down = 10219, value_down = 1, name = _("RADIO +25 kHz"), category = _("DSO Radio & ICS") }
n[#n + 1] = { down = 10220, value_down = 1, name = _("RADIO -25 kHz"), category = _("DSO Radio & ICS") }
if iCommandVoIPRadioPushToTalkEnableDisableVoice then n[#n + 1] = { down = iCommandVoIPRadioPushToTalkEnableDisableVoice, up = iCommandVoIPRadioPushToTalkEnableDisableVoice, value_down = 1.0, value_up = 0.0, name = _("PTT selected radio (hold)"), category = _("DSO Radio & ICS") } end
if iCommandVoIPRadioPushToTalkEnableDisableVoice_1 then n[#n + 1] = { down = iCommandVoIPRadioPushToTalkEnableDisableVoice_1, up = iCommandVoIPRadioPushToTalkEnableDisableVoice_1, value_down = 1.0, value_up = 0.0, name = _("PTT UHF 1 (hold)"), category = _("DSO Radio & ICS") } end
if iCommandVoIPIntercomPushToTalkEnableDisableVoice then n[#n + 1] = { down = iCommandVoIPIntercomPushToTalkEnableDisableVoice, up = iCommandVoIPIntercomPushToTalkEnableDisableVoice, value_down = 1.0, value_up = 0.0, name = _("PTT INTERCOM (hold)"), category = _("DSO Radio & ICS") } end
n[#n + 1] = { down = 12404, up = 12404, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("FLOOD LT - step up, hold = fast"), category = _("DSO Lights") }
n[#n + 1] = { down = 12404, up = 12404, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("FLOOD LT - step down, hold = fast"), category = _("DSO Lights") }
n[#n + 1] = { down = 12404, value_down = 10, cockpit_device_id = 1, name = _("FLOOD LT - 0 %"), category = _("DSO Lights") }
n[#n + 1] = { down = 12404, value_down = 11, cockpit_device_id = 1, name = _("FLOOD LT - 25 %"), category = _("DSO Lights") }
n[#n + 1] = { down = 12404, value_down = 12, cockpit_device_id = 1, name = _("FLOOD LT - 50 %"), category = _("DSO Lights") }
n[#n + 1] = { down = 12404, value_down = 13, cockpit_device_id = 1, name = _("FLOOD LT - 75 %"), category = _("DSO Lights") }
n[#n + 1] = { down = 12404, value_down = 14, cockpit_device_id = 1, name = _("FLOOD LT - 100 %"), category = _("DSO Lights") }
n[#n + 1] = { down = 12405, value_down = 3, cockpit_device_id = 1, name = _("SPOT/FLOOD select - toggle"), category = _("DSO Lights") }
n[#n + 1] = { down = 12405, value_down = 10, cockpit_device_id = 1, name = _("SPOT/FLOOD select - SPOT"), category = _("DSO Lights") }
n[#n + 1] = { down = 12405, value_down = 11, cockpit_device_id = 1, name = _("SPOT/FLOOD select - FLOOD"), category = _("DSO Lights") }
n[#n + 1] = { down = 12406, up = 12406, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SPOT/FLOOD level - step up, hold = fast"), category = _("DSO Lights") }
n[#n + 1] = { down = 12406, up = 12406, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("SPOT/FLOOD level - step down, hold = fast"), category = _("DSO Lights") }
n[#n + 1] = { down = 12406, value_down = 10, cockpit_device_id = 1, name = _("SPOT/FLOOD level - 0 %"), category = _("DSO Lights") }
n[#n + 1] = { down = 12406, value_down = 11, cockpit_device_id = 1, name = _("SPOT/FLOOD level - 25 %"), category = _("DSO Lights") }
n[#n + 1] = { down = 12406, value_down = 12, cockpit_device_id = 1, name = _("SPOT/FLOOD level - 50 %"), category = _("DSO Lights") }
n[#n + 1] = { down = 12406, value_down = 13, cockpit_device_id = 1, name = _("SPOT/FLOOD level - 75 %"), category = _("DSO Lights") }
n[#n + 1] = { down = 12406, value_down = 14, cockpit_device_id = 1, name = _("SPOT/FLOOD level - 100 %"), category = _("DSO Lights") }
n[#n + 1] = { down = 12407, value_down = 3, cockpit_device_id = 1, name = _("ANNUNCIATOR TEST - toggle"), category = _("DSO Lights") }
n[#n + 1] = { down = 12407, value_down = 10, cockpit_device_id = 1, name = _("ANNUNCIATOR TEST - DIM"), category = _("DSO Lights") }
n[#n + 1] = { down = 12407, value_down = 11, cockpit_device_id = 1, name = _("ANNUNCIATOR TEST - BRT"), category = _("DSO Lights") }
n[#n + 1] = { down = 12408, value_down = 3, cockpit_device_id = 1, name = _("ANNUNCIATOR INT - toggle"), category = _("DSO Lights") }
n[#n + 1] = { down = 12408, value_down = 10, cockpit_device_id = 1, name = _("ANNUNCIATOR INT - DIM"), category = _("DSO Lights") }
n[#n + 1] = { down = 12408, value_down = 11, cockpit_device_id = 1, name = _("ANNUNCIATOR INT - BRT"), category = _("DSO Lights") }
n[#n + 1] = { down = 12409, value_down = 3, cockpit_device_id = 1, name = _("DATA CASE - toggle"), category = _("DSO Lights") }
n[#n + 1] = { down = 12409, value_down = 10, cockpit_device_id = 1, name = _("DATA CASE - OFF"), category = _("DSO Lights") }
n[#n + 1] = { down = 12409, value_down = 11, cockpit_device_id = 1, name = _("DATA CASE - ON"), category = _("DSO Lights") }
n[#n + 1] = { down = 12416, up = 12416, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("AFT STA TEMP - step up, hold = fast"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12416, up = 12416, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("AFT STA TEMP - step down, hold = fast"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12416, value_down = 10, cockpit_device_id = 1, name = _("AFT STA TEMP - 0 %"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12416, value_down = 11, cockpit_device_id = 1, name = _("AFT STA TEMP - 25 %"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12416, value_down = 12, cockpit_device_id = 1, name = _("AFT STA TEMP - 50 %"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12416, value_down = 13, cockpit_device_id = 1, name = _("AFT STA TEMP - 75 %"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12416, value_down = 14, cockpit_device_id = 1, name = _("AFT STA TEMP - 100 %"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12417, value_down = 3, cockpit_device_id = 1, name = _("TEMP AUTO MAN - toggle"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12417, value_down = 10, cockpit_device_id = 1, name = _("TEMP AUTO MAN - MAN"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12417, value_down = 11, cockpit_device_id = 1, name = _("TEMP AUTO MAN - AUTO"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12424, value_down = 3, cockpit_device_id = 1, name = _("CITS RESET - toggle"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12424, value_down = 10, cockpit_device_id = 1, name = _("CITS RESET - OFF"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12424, value_down = 11, cockpit_device_id = 1, name = _("CITS RESET - RESET"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12425, value_down = 3, cockpit_device_id = 1, name = _("CITS RESET GUARD - toggle"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12425, value_down = 10, cockpit_device_id = 1, name = _("CITS RESET GUARD - CLOSED"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12425, value_down = 11, cockpit_device_id = 1, name = _("CITS RESET GUARD - OPEN"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12456, value_down = 3, cockpit_device_id = 1, name = _("BLOS CT2 - toggle"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12456, value_down = 10, cockpit_device_id = 1, name = _("BLOS CT2 - OFF"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12456, value_down = 11, cockpit_device_id = 1, name = _("BLOS CT2 - ON"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12457, value_down = 3, cockpit_device_id = 1, name = _("BLOS PDPS - toggle"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12457, value_down = 10, cockpit_device_id = 1, name = _("BLOS PDPS - OFF"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12457, value_down = 11, cockpit_device_id = 1, name = _("BLOS PDPS - ON"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12459, value_down = 3, cockpit_device_id = 1, name = _("DDR PWR - toggle"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12459, value_down = 10, cockpit_device_id = 1, name = _("DDR PWR - OFF"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12459, value_down = 11, cockpit_device_id = 1, name = _("DDR PWR - ON"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12460, value_down = 3, cockpit_device_id = 1, name = _("DDR RECORD - toggle"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12460, value_down = 10, cockpit_device_id = 1, name = _("DDR RECORD - OFF"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12460, value_down = 11, cockpit_device_id = 1, name = _("DDR RECORD - ON"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12461, value_down = 3, cockpit_device_id = 1, name = _("DDR BIT - toggle"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12461, value_down = 10, cockpit_device_id = 1, name = _("DDR BIT - OFF"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12461, value_down = 11, cockpit_device_id = 1, name = _("DDR BIT - ON"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12462, up = 12462, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DDR PWR LT"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12463, up = 12463, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DDR REC LT"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12464, up = 12464, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DDR FULL"), category = _("Aft Center Console") }
n[#n + 1] = { down = 12522, value_down = 3, cockpit_device_id = 1, name = _("EXP MASTER ARM - toggle"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12522, value_down = 10, cockpit_device_id = 1, name = _("EXP MASTER ARM - SAFE"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12522, value_down = 11, cockpit_device_id = 1, name = _("EXP MASTER ARM - ARM"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12523, value_down = 3, cockpit_device_id = 1, name = _("EXP MASTER ARM GUARD - toggle"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12523, value_down = 10, cockpit_device_id = 1, name = _("EXP MASTER ARM GUARD - CLOSED"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12523, value_down = 11, cockpit_device_id = 1, name = _("EXP MASTER ARM GUARD - OPEN"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12524, value_down = 3, cockpit_device_id = 1, name = _("EXP JETT - toggle"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12524, value_down = 10, cockpit_device_id = 1, name = _("EXP JETT - OFF"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12524, value_down = 11, cockpit_device_id = 1, name = _("EXP JETT - JETT"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12525, value_down = 3, cockpit_device_id = 1, name = _("EXP JETT GUARD - toggle"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12525, value_down = 10, cockpit_device_id = 1, name = _("EXP JETT GUARD - CLOSED"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12525, value_down = 11, cockpit_device_id = 1, name = _("EXP JETT GUARD - OPEN"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12526, value_down = 3, cockpit_device_id = 1, name = _("DECOY SEVER - toggle"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12526, value_down = 10, cockpit_device_id = 1, name = _("DECOY SEVER - NORM"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12526, value_down = 11, cockpit_device_id = 1, name = _("DECOY SEVER - SEVER"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12527, value_down = 3, cockpit_device_id = 1, name = _("DECOY SEVER GUARD - toggle"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12527, value_down = 10, cockpit_device_id = 1, name = _("DECOY SEVER GUARD - CLOSED"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12527, value_down = 11, cockpit_device_id = 1, name = _("DECOY SEVER GUARD - OPEN"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12528, value_down = 3, cockpit_device_id = 1, name = _("RFS PWR - toggle"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12528, value_down = 10, cockpit_device_id = 1, name = _("RFS PWR - OFF"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12528, value_down = 11, cockpit_device_id = 1, name = _("RFS PWR - ON"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12529, value_down = 3, cockpit_device_id = 1, name = _("ECM PWR - toggle"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12529, value_down = 10, cockpit_device_id = 1, name = _("ECM PWR - OFF"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12529, value_down = 11, cockpit_device_id = 1, name = _("ECM PWR - ON"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12530, value_down = 3, cockpit_device_id = 1, name = _("TWS PWR - toggle"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12530, value_down = 10, cockpit_device_id = 1, name = _("TWS PWR - OFF"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12530, value_down = 11, cockpit_device_id = 1, name = _("TWS PWR - ON"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12531, value_down = 3, cockpit_device_id = 1, name = _("EXP PWR - toggle"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12531, value_down = 10, cockpit_device_id = 1, name = _("EXP PWR - OFF"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12531, value_down = 11, cockpit_device_id = 1, name = _("EXP PWR - ON"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12532, value_down = 3, cockpit_device_id = 1, name = _("DECOY PWR - toggle"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12532, value_down = 10, cockpit_device_id = 1, name = _("DECOY PWR - OFF"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12532, value_down = 11, cockpit_device_id = 1, name = _("DECOY PWR - ON"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12533, value_down = 3, cockpit_device_id = 1, name = _("COOL PUMP - toggle"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12533, value_down = 10, cockpit_device_id = 1, name = _("COOL PUMP - OFF"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12533, value_down = 11, cockpit_device_id = 1, name = _("COOL PUMP - ON"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12534, up = 12534, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("BAND 1"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12535, up = 12535, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("BAND 2"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12536, up = 12536, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("BAND 3"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12537, up = 12537, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("BAND 4"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12538, up = 12538, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("BAND 5"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12539, up = 12539, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("BAND 6"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12540, up = 12540, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("BAND 7"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12541, up = 12541, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("BAND 8"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12542, up = 12542, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("BAND ALL"), category = _("DSO Defensive Panel") }
n[#n + 1] = { down = 12561, up = 12561, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RFS LEFT"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12562, up = 12562, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RFS RIGHT"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12563, up = 12563, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RNG 25"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12564, up = 12564, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RNG 50"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12565, up = 12565, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RNG 100"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12566, up = 12566, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RNG 200"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12567, up = 12567, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DATA CLR"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12576, up = 12576, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ALARM RESET"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12577, up = 12577, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RFS AUDIO"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12578, up = 12578, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ECM PRTY"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12579, up = 12579, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ECM JAM"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12580, up = 12580, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ECM ERP"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12581, up = 12581, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ECM ERP +"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12590, up = 12590, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("EXCM AUTO"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12591, up = 12591, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("EXCM OPS"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12592, up = 12592, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("EXCM LEFT"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12593, up = 12593, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("EXCM RIGHT"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12594, up = 12594, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("EXCM A"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12595, up = 12595, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("EXCM B"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12596, up = 12596, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("EXCM C"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12597, up = 12597, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("EXCM D"), category = _("DSO RFS, ECM & EXCM") }
n[#n + 1] = { down = 12720, up = 12720, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 1: TEWS: map"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12721, up = 12721, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 2: TEWS: OVLY; PROGRAMS: CHAFF"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12722, up = 12722, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 3: PROGRAMS: FLARE"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12723, up = 12723, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 4: PROGRAMS: BURSTS"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12724, up = 12724, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 5: PROGRAMS: INTERVAL"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12730, up = 12730, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 11: TEWS page"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12732, up = 12732, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 13: LIST page"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12733, up = 12733, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 14: ECM: DECOY"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12734, up = 12734, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 15: PROGRAMS page"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12736, up = 12736, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 17: ECM page"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12738, up = 12738, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 19: ECM band 1"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12739, up = 12739, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 20: PROGRAM A; ECM band 2; AIRPORTS"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12740, up = 12740, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 21: PROGRAM B; ECM band 3; NAVAIDS"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12741, up = 12741, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 22: PROGRAM C; ECM band 4; ROUTE"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12742, up = 12742, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 23: PROGRAM D; TGT"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12743, up = 12743, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 24: PROGRAMS: value +; MARKS"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12744, up = 12744, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 25: PROGRAMS: value -"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12746, up = 12746, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 27: ECM band 5"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12747, up = 12747, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 28: ECM band 6; D/L"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12748, up = 12748, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 29: previous threat; ECM band 7; RWR"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12749, up = 12749, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 30: next threat; ECM band 8; HOLD"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12750, up = 12750, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 31: TREND"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12751, up = 12751, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 32: OVLY: COMPASS"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12752, up = 12752, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DEF OSB 33: OVLY: TGT POD"), category = _("DSO Defensive Screen") }
n[#n + 1] = { down = 12754, up = 12754, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 1: map source"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12755, up = 12755, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 2: FREEZE"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12756, up = 12756, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 3: DCTR"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12757, up = 12757, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 4: N UP"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12758, up = 12758, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 5: OVLY menu"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12759, up = 12759, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 6: ZOOM"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12763, up = 12763, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 10: WPT table"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12764, up = 12764, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 11: MKPT table"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12765, up = 12765, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 12: TGT table"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12766, up = 12766, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 13: LINK table"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12767, up = 12767, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 14: SYS table"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12768, up = 12768, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 15: ENTITY"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12772, up = 12772, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 19: OVLY: AIRPORTS"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12773, up = 12773, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 20: OVLY: NAVAIDS"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12774, up = 12774, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 21: row up; OVLY: ROUTE"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12775, up = 12775, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 22: row down; OVLY: TGT"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12776, up = 12776, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 23: OVLY: MARKS"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12780, up = 12780, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 27: scale +; OVLY: D/L"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12781, up = 12781, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 28: OVLY: RWR"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12782, up = 12782, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 29: scale -; OVLY: HOLD"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12783, up = 12783, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 30: OVLY: TREND"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12784, up = 12784, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 31: OVLY: COMPASS"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12785, up = 12785, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MAP OSB 32: OVLY: TGT POD"), category = _("DSO Map Screen") }
n[#n + 1] = { down = 12788, up = 12788, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 1: WPN: MAN"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12789, up = 12789, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 2: WPN: CCRP"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12790, up = 12790, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 3: WPN: CARPET"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12797, up = 12797, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 10: WPN: LEN"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12798, up = 12798, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 11: WPN: AZ"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12799, up = 12799, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 12: WPN: ALT"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12800, up = 12800, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 13: WPN: QTY"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12801, up = 12801, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 14: WPN: INT"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12802, up = 12802, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 15: WPN: CANCEL"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12804, up = 12804, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 17: LIST page, station status"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12805, up = 12805, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 18: WPN page"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12809, up = 12809, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 22: WPN: previous weapon"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12810, up = 12810, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 23: WPN: next weapon"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12811, up = 12811, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 24: WPN: ALL"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12812, up = 12812, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 25: WPN: CLR"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12813, up = 12813, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 26: WPN: LL/MGRS"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12814, up = 12814, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 27: WPN: waypoint list"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12815, up = 12815, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 28: WPN: markpoint list"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12816, up = 12816, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 29: WPN: COORD"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12817, up = 12817, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 30: WPN: list up"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12818, up = 12818, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 31: WPN: list down"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12819, up = 12819, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 32: WPN: ASSIGN"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12820, up = 12820, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 33: WPN: target from pod"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12821, up = 12821, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CENTER OSB 34: WPN: target from radar cursor"), category = _("Aft Center Screen") }
n[#n + 1] = { down = 12912, up = 12912, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 1"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12913, up = 12913, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 2"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12914, up = 12914, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 3"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12915, up = 12915, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 4"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12916, up = 12916, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 5"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12917, up = 12917, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 6"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12918, up = 12918, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 7"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12919, up = 12919, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 8"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12920, up = 12920, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 9"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12921, up = 12921, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY DOT"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12922, up = 12922, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 0"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12923, up = 12923, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY CLR"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12924, up = 12924, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY LIST"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12925, up = 12925, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY BKSP"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12926, up = 12926, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY ENTR"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12927, up = 12927, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY UP ARROW"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12928, up = 12928, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY DOWN ARROW"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12929, up = 12929, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY LEFT ARROW"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 12930, up = 12930, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY RIGHT ARROW"), category = _("DSO Keyboard") }
n[#n + 1] = { down = 13240, value_down = 3, cockpit_device_id = 1, name = _("EJECT handle left - toggle"), category = _("DSO Crew") }
n[#n + 1] = { down = 13240, value_down = 10, cockpit_device_id = 1, name = _("EJECT handle left - STOWED"), category = _("DSO Crew") }
n[#n + 1] = { down = 13240, value_down = 11, cockpit_device_id = 1, name = _("EJECT handle left - PULLED"), category = _("DSO Crew") }
n[#n + 1] = { down = 13241, value_down = 3, cockpit_device_id = 1, name = _("EJECT handle right - toggle"), category = _("DSO Crew") }
n[#n + 1] = { down = 13241, value_down = 10, cockpit_device_id = 1, name = _("EJECT handle right - STOWED"), category = _("DSO Crew") }
n[#n + 1] = { down = 13241, value_down = 11, cockpit_device_id = 1, name = _("EJECT handle right - PULLED"), category = _("DSO Crew") }
return r
