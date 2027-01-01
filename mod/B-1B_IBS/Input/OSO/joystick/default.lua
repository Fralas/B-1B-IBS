local r = external_profile("Config/Input/Aircrafts/base_joystick_binding.lua")
local n = r.keyCommands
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
if iCommandPlanePickleOn and iCommandPlanePickleOff then n[#n + 1] = { down = iCommandPlanePickleOn, up = iCommandPlanePickleOff, name = _("WEAPON RELEASE, pickle button (hold)"), category = _("OSO Weapons") } end
r.axisCommands = r.axisCommands or {}
do local a = r.axisCommands; local cat = {}
	if iCommandPlanePitch then cat[iCommandPlanePitch] = { "Flight: Stick", "PITCH" } end
	if iCommandPlaneRoll then cat[iCommandPlaneRoll] = { "Flight: Stick", "ROLL" } end
	if iCommandPlaneRudder then cat[iCommandPlaneRudder] = { "Flight: Rudder", "RUDDER (yaw)" } end
	if iCommandPlaneThrustCommon then cat[iCommandPlaneThrustCommon] = { "Flight: Throttles", "THROTTLE, all engines" } end
	if iCommandPlaneThrustLeft then cat[iCommandPlaneThrustLeft] = { "Flight: Throttles", "THROTTLE LEFT, engines 1-2" } end
	if iCommandPlaneThrustRight then cat[iCommandPlaneThrustRight] = { "Flight: Throttles", "THROTTLE RIGHT, engines 3-4" } end
	for _i, x in pairs(a) do local c = cat[x.action]; if c then x.category, x.name = _(c[1]), _(c[2]) end end
	a[#a + 1] = { action = iCommandWheelBrake or 2101, name = _("WHEEL BRAKES, both"), category = _("Flight: Landing Gear & Brakes") }
	a[#a + 1] = { action = iCommandLeftWheelBrake or 2112, name = _("WHEEL BRAKE LEFT"), category = _("Flight: Landing Gear & Brakes") }
	a[#a + 1] = { action = iCommandRightWheelBrake or 2113, name = _("WHEEL BRAKE RIGHT"), category = _("Flight: Landing Gear & Brakes") }
end
n[#n + 1] = { down = 10176, name = _("SLEW: radar cursor or TGP"), category = _("OSO Slew & Designate") }
n[#n + 1] = { down = 10140, up = 10140, value_down = 1, value_up = 0, name = _("SLEW left (hold)"), category = _("OSO Slew & Designate") }
n[#n + 1] = { down = 10141, up = 10141, value_down = 1, value_up = 0, name = _("SLEW right (hold)"), category = _("OSO Slew & Designate") }
n[#n + 1] = { down = 10142, up = 10142, value_down = 1, value_up = 0, name = _("SLEW up (hold)"), category = _("OSO Slew & Designate") }
n[#n + 1] = { down = 10143, up = 10143, value_down = 1, value_up = 0, name = _("SLEW down (hold)"), category = _("OSO Slew & Designate") }
n[#n + 1] = { down = 10177, name = _("DESIGNATE: DES on radar, laser on TGP"), category = _("OSO Slew & Designate") }
n[#n + 1] = { down = 10161, name = _("UNDESIGNATE"), category = _("OSO Slew & Designate") }
n[#n + 1] = { down = 10156, name = _("MARK, TGP or radar cursor point"), category = _("OSO Slew & Designate") }
n[#n + 1] = { down = 10152, up = 10152, value_down = 1, value_up = 0, name = _("TGP POINT TRACK (press: center, hold: search)"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10151, name = _("TGP AREA TRACK"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10180, name = _("TGP INR, free line of sight"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10154, name = _("TGP LASE, on/off"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10183, name = _("TGP POD LASER, ARM/SAFE"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10155, name = _("TGP IR POINTER"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10146, name = _("TGP TV/IR"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10148, name = _("TGP FOV, WIDE/NARO"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10149, up = 10149, value_down = 1, value_up = 0, name = _("TGP ZOOM + (hold)"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10150, up = 10150, value_down = 1, value_up = 0, name = _("TGP ZOOM - (hold)"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10201, name = _("SLAVE TGP or radar to ACQ point"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10181, name = _("TGP to active waypoint"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10179, name = _("TGP to radar cursor"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10153, name = _("TGP add MT track"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10185, name = _("TGP next MT track"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10202, name = _("TGP previous MT track"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10157, name = _("TGP point to selected weapon"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10184, name = _("TGP FLYTO point"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 10159, name = _("RDR scale +"), category = _("OSO Radar") }
n[#n + 1] = { down = 10160, name = _("RDR scale -"), category = _("OSO Radar") }
n[#n + 1] = { down = 10178, name = _("RDR next mode"), category = _("OSO Radar") }
n[#n + 1] = { down = 10186, name = _("RDR on/off"), category = _("OSO Radar") }
n[#n + 1] = { down = 10182, name = _("RDR LINK, radar and TGP"), category = _("OSO Radar") }
n[#n + 1] = { down = 10158, name = _("UPPER next page (MAP, WPN, TGT POD)"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 10187, up = 10187, value_down = 1, value_up = 0, name = _("WEAPON RELEASE (hold)"), category = _("OSO Weapons") }
n[#n + 1] = { down = 10188, name = _("WPN PWR"), category = _("OSO Weapons") }
n[#n + 1] = { down = 10189, name = _("CONV, ARM/SAFE"), category = _("OSO Weapons") }
n[#n + 1] = { down = 10190, name = _("BOMB MAN"), category = _("OSO Weapons") }
n[#n + 1] = { down = 10191, name = _("NEXT BAY"), category = _("OSO Weapons") }
n[#n + 1] = { down = 10192, up = 10192, value_down = 1, value_up = 0, name = _("LAMP TEST (hold)"), category = _("OSO Lights") }
n[#n + 1] = { down = 10263, value_down = 1, name = _("MY WINDOW, open/close"), category = _("OSO Drawing Board") }
n[#n + 1] = { down = 10264, value_down = 1, name = _("MY NOTEPAD, open/close"), category = _("OSO Drawing Board") }
n[#n + 1] = { down = 10162, name = _("SHOW/HIDE own body"), category = _("OSO Crew") }
n[#n + 1] = { down = 10175, name = _("HELMET VISOR, up/down"), category = _("OSO Crew") }
n[#n + 1] = { down = 10236, name = _("OXYGEN MASK, on/off"), category = _("OSO Crew") }
n[#n + 1] = { down = 10237, name = _("OXYGEN MASK, on/off: pilot"), category = _("OSO Crew") }
n[#n + 1] = { down = 10238, name = _("OXYGEN MASK, on/off: copilot"), category = _("OSO Crew") }
n[#n + 1] = { down = 10239, name = _("OXYGEN MASK, on/off: DSO"), category = _("OSO Crew") }
n[#n + 1] = { down = 10240, name = _("OXYGEN MASK, on/off: OSO"), category = _("OSO Crew") }
n[#n + 1] = { down = 10230, value_down = 1, name = _("CREW LADDER, lower/raise"), category = _("OSO Crew") }
n[#n + 1] = { down = 10255, value_down = 1, name = _("STAND UP / SIT DOWN"), category = _("OSO Crew") }
n[#n + 1] = { down = 10256, up = 10256, value_down = 1, value_up = 0, name = _("WALK forward"), category = _("OSO Crew") }
n[#n + 1] = { down = 10257, up = 10257, value_down = 1, value_up = 0, name = _("WALK backward"), category = _("OSO Crew") }
n[#n + 1] = { down = 10258, up = 10258, value_down = 1, value_up = 0, name = _("WALK left"), category = _("OSO Crew") }
n[#n + 1] = { down = 10259, up = 10259, value_down = 1, value_up = 0, name = _("WALK right"), category = _("OSO Crew") }
n[#n + 1] = { down = 10265, value_down = 1, name = _("CREW CUSTOMIZATION, open/close"), category = _("OSO Crew") }
n[#n + 1] = { down = iCommandViewCockpitChangeSeat, value_down = 1, name = _("SEAT: pilot"), category = _("OSO Crew") }
n[#n + 1] = { down = iCommandViewCockpitChangeSeat, value_down = 2, name = _("SEAT: copilot"), category = _("OSO Crew") }
n[#n + 1] = { down = iCommandViewCockpitChangeSeat, value_down = 3, name = _("SEAT: DSO"), category = _("OSO Crew") }
n[#n + 1] = { down = iCommandViewCockpitChangeSeat, value_down = 4, name = _("SEAT: OSO"), category = _("OSO Crew") }
n[#n + 1] = { down = iCommandNetCrewRequestControl, name = _("REQUEST AIRCRAFT CONTROL"), category = _("OSO Crew") }
n[#n + 1] = { down = 10210, value_down = 1, name = _("RADIO next channel"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 10211, value_down = 1, name = _("RADIO previous channel"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 10212, value_down = 1, name = _("RADIO XMIT, UHF 1 / UHF 2"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 10213, value_down = 1, name = _("RADIO volume +"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 10214, value_down = 1, name = _("RADIO volume -"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 10215, value_down = 1, name = _("RADIO PRST/MAN"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 10216, value_down = 1, name = _("RADIO GUARD 243/MAN"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 10217, value_down = 1, name = _("RADIO +1 MHz"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 10218, value_down = 1, name = _("RADIO -1 MHz"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 10219, value_down = 1, name = _("RADIO +25 kHz"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 10220, value_down = 1, name = _("RADIO -25 kHz"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 10221, value_down = 1, name = _("UHF 1 TAKE CMD, on/off"), category = _("OSO Radio & ICS") }
if iCommandVoIPRadioPushToTalkEnableDisableVoice then n[#n + 1] = { down = iCommandVoIPRadioPushToTalkEnableDisableVoice, up = iCommandVoIPRadioPushToTalkEnableDisableVoice, value_down = 1.0, value_up = 0.0, name = _("PTT selected radio (hold)"), category = _("OSO Radio & ICS") } end
if iCommandVoIPRadioPushToTalkEnableDisableVoice_1 then n[#n + 1] = { down = iCommandVoIPRadioPushToTalkEnableDisableVoice_1, up = iCommandVoIPRadioPushToTalkEnableDisableVoice_1, value_down = 1.0, value_up = 0.0, name = _("PTT UHF 1 (hold)"), category = _("OSO Radio & ICS") } end
if iCommandVoIPIntercomPushToTalkEnableDisableVoice then n[#n + 1] = { down = iCommandVoIPIntercomPushToTalkEnableDisableVoice, up = iCommandVoIPIntercomPushToTalkEnableDisableVoice, value_down = 1.0, value_up = 0.0, name = _("PTT INTERCOM (hold)"), category = _("OSO Radio & ICS") } end
n[#n + 1] = { down = 12400, up = 12400, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCOPE SCOPE SYM BRT - step up, hold = fast"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12400, up = 12400, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("SCOPE SCOPE SYM BRT - step down, hold = fast"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12400, value_down = 10, cockpit_device_id = 1, name = _("SCOPE SCOPE SYM BRT - 0 %"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12400, value_down = 11, cockpit_device_id = 1, name = _("SCOPE SCOPE SYM BRT - 25 %"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12400, value_down = 12, cockpit_device_id = 1, name = _("SCOPE SCOPE SYM BRT - 50 %"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12400, value_down = 13, cockpit_device_id = 1, name = _("SCOPE SCOPE SYM BRT - 75 %"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12400, value_down = 14, cockpit_device_id = 1, name = _("SCOPE SCOPE SYM BRT - 100 %"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12401, value_down = 3, cockpit_device_id = 1, name = _("SCOPE SCOPE SOURCE - toggle"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12401, value_down = 10, cockpit_device_id = 1, name = _("SCOPE SCOPE SOURCE - NORM"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12401, value_down = 11, cockpit_device_id = 1, name = _("SCOPE SCOPE SOURCE - OTHER"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12402, up = 12402, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCOPE SCOPE X HAIR RNG MK - step up, hold = fast"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12402, up = 12402, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("SCOPE SCOPE X HAIR RNG MK - step down, hold = fast"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12402, value_down = 10, cockpit_device_id = 1, name = _("SCOPE SCOPE X HAIR RNG MK - 0 %"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12402, value_down = 11, cockpit_device_id = 1, name = _("SCOPE SCOPE X HAIR RNG MK - 25 %"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12402, value_down = 12, cockpit_device_id = 1, name = _("SCOPE SCOPE X HAIR RNG MK - 50 %"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12402, value_down = 13, cockpit_device_id = 1, name = _("SCOPE SCOPE X HAIR RNG MK - 75 %"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12402, value_down = 14, cockpit_device_id = 1, name = _("SCOPE SCOPE X HAIR RNG MK - 100 %"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12403, up = 12403, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCOPE SCOPE DIS BRT - step up, hold = fast"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12403, up = 12403, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("SCOPE SCOPE DIS BRT - step down, hold = fast"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12403, value_down = 10, cockpit_device_id = 1, name = _("SCOPE SCOPE DIS BRT - 0 %"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12403, value_down = 11, cockpit_device_id = 1, name = _("SCOPE SCOPE DIS BRT - 25 %"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12403, value_down = 12, cockpit_device_id = 1, name = _("SCOPE SCOPE DIS BRT - 50 %"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12403, value_down = 13, cockpit_device_id = 1, name = _("SCOPE SCOPE DIS BRT - 75 %"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12403, value_down = 14, cockpit_device_id = 1, name = _("SCOPE SCOPE DIS BRT - 100 %"), category = _("OSO Radar Scope") }
n[#n + 1] = { down = 12410, up = 12410, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("FLOOD LT - step up, hold = fast"), category = _("OSO Lights") }
n[#n + 1] = { down = 12410, up = 12410, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("FLOOD LT - step down, hold = fast"), category = _("OSO Lights") }
n[#n + 1] = { down = 12410, value_down = 10, cockpit_device_id = 1, name = _("FLOOD LT - 0 %"), category = _("OSO Lights") }
n[#n + 1] = { down = 12410, value_down = 11, cockpit_device_id = 1, name = _("FLOOD LT - 25 %"), category = _("OSO Lights") }
n[#n + 1] = { down = 12410, value_down = 12, cockpit_device_id = 1, name = _("FLOOD LT - 50 %"), category = _("OSO Lights") }
n[#n + 1] = { down = 12410, value_down = 13, cockpit_device_id = 1, name = _("FLOOD LT - 75 %"), category = _("OSO Lights") }
n[#n + 1] = { down = 12410, value_down = 14, cockpit_device_id = 1, name = _("FLOOD LT - 100 %"), category = _("OSO Lights") }
n[#n + 1] = { down = 12411, value_down = 3, cockpit_device_id = 1, name = _("SPOT/FLOOD select - toggle"), category = _("OSO Lights") }
n[#n + 1] = { down = 12411, value_down = 10, cockpit_device_id = 1, name = _("SPOT/FLOOD select - SPOT"), category = _("OSO Lights") }
n[#n + 1] = { down = 12411, value_down = 11, cockpit_device_id = 1, name = _("SPOT/FLOOD select - FLOOD"), category = _("OSO Lights") }
n[#n + 1] = { down = 12412, up = 12412, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SPOT/FLOOD level - step up, hold = fast"), category = _("OSO Lights") }
n[#n + 1] = { down = 12412, up = 12412, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("SPOT/FLOOD level - step down, hold = fast"), category = _("OSO Lights") }
n[#n + 1] = { down = 12412, value_down = 10, cockpit_device_id = 1, name = _("SPOT/FLOOD level - 0 %"), category = _("OSO Lights") }
n[#n + 1] = { down = 12412, value_down = 11, cockpit_device_id = 1, name = _("SPOT/FLOOD level - 25 %"), category = _("OSO Lights") }
n[#n + 1] = { down = 12412, value_down = 12, cockpit_device_id = 1, name = _("SPOT/FLOOD level - 50 %"), category = _("OSO Lights") }
n[#n + 1] = { down = 12412, value_down = 13, cockpit_device_id = 1, name = _("SPOT/FLOOD level - 75 %"), category = _("OSO Lights") }
n[#n + 1] = { down = 12412, value_down = 14, cockpit_device_id = 1, name = _("SPOT/FLOOD level - 100 %"), category = _("OSO Lights") }
n[#n + 1] = { down = 12413, value_down = 3, cockpit_device_id = 1, name = _("ANNUNCIATOR TEST - toggle"), category = _("OSO Lights") }
n[#n + 1] = { down = 12413, value_down = 10, cockpit_device_id = 1, name = _("ANNUNCIATOR TEST - DIM"), category = _("OSO Lights") }
n[#n + 1] = { down = 12413, value_down = 11, cockpit_device_id = 1, name = _("ANNUNCIATOR TEST - BRT"), category = _("OSO Lights") }
n[#n + 1] = { down = 12414, value_down = 3, cockpit_device_id = 1, name = _("ANNUNCIATOR INT - toggle"), category = _("OSO Lights") }
n[#n + 1] = { down = 12414, value_down = 10, cockpit_device_id = 1, name = _("ANNUNCIATOR INT - DIM"), category = _("OSO Lights") }
n[#n + 1] = { down = 12414, value_down = 11, cockpit_device_id = 1, name = _("ANNUNCIATOR INT - BRT"), category = _("OSO Lights") }
n[#n + 1] = { down = 12415, value_down = 3, cockpit_device_id = 1, name = _("DATA CASE - toggle"), category = _("OSO Lights") }
n[#n + 1] = { down = 12415, value_down = 10, cockpit_device_id = 1, name = _("DATA CASE - OFF"), category = _("OSO Lights") }
n[#n + 1] = { down = 12415, value_down = 11, cockpit_device_id = 1, name = _("DATA CASE - ON"), category = _("OSO Lights") }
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
n[#n + 1] = { down = 12426, up = 12426, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UHF VOL - step up, hold = fast"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12426, up = 12426, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("UHF VOL - step down, hold = fast"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12426, value_down = 10, cockpit_device_id = 1, name = _("UHF VOL - 0 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12426, value_down = 11, cockpit_device_id = 1, name = _("UHF VOL - 25 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12426, value_down = 12, cockpit_device_id = 1, name = _("UHF VOL - 50 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12426, value_down = 13, cockpit_device_id = 1, name = _("UHF VOL - 75 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12426, value_down = 14, cockpit_device_id = 1, name = _("UHF VOL - 100 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12427, up = 12427, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UHF SQL - step up, hold = fast"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12427, up = 12427, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("UHF SQL - step down, hold = fast"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12427, value_down = 10, cockpit_device_id = 1, name = _("UHF SQL - 0 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12427, value_down = 11, cockpit_device_id = 1, name = _("UHF SQL - 25 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12427, value_down = 12, cockpit_device_id = 1, name = _("UHF SQL - 50 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12427, value_down = 13, cockpit_device_id = 1, name = _("UHF SQL - 75 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12427, value_down = 14, cockpit_device_id = 1, name = _("UHF SQL - 100 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12428, up = 12428, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UHF TEST"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12429, up = 12429, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UHF LOAD"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12430, value_down = 3, cockpit_device_id = 1, name = _("UHF TAKE CMD - toggle"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12430, value_down = 10, cockpit_device_id = 1, name = _("UHF TAKE CMD - OFF"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12430, value_down = 11, cockpit_device_id = 1, name = _("UHF TAKE CMD - ON"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12431, up = 12431, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SAT LSK L1"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12432, up = 12432, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SAT LSK L2"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12433, up = 12433, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SAT LSK L3"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12434, up = 12434, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SAT LSK L4"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12435, up = 12435, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SAT LSK R1"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12436, up = 12436, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SAT LSK R2"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12437, up = 12437, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SAT LSK R3"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12438, up = 12438, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SAT LSK R4"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12439, up = 12439, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SAT BRT up"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12440, up = 12440, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SAT BRT down"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12441, up = 12441, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SAT TECH"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12442, up = 12442, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SAT CLR"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12443, up = 12443, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SAT MENU"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12444, up = 12444, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SAT arrow down"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12445, up = 12445, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SAT arrow up"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12446, up = 12446, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SYSTEM L"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12447, up = 12447, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SYSTEM BOTH"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12448, up = 12448, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SYSTEM R"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12449, up = 12449, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MODE ASR"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12450, up = 12450, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MODE MAN"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12451, value_down = 3, cockpit_device_id = 1, name = _("ZEROIZE - toggle"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12451, value_down = 10, cockpit_device_id = 1, name = _("ZEROIZE - OFF"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12451, value_down = 11, cockpit_device_id = 1, name = _("ZEROIZE - ZEROIZE"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12452, value_down = 3, cockpit_device_id = 1, name = _("ZEROIZE GUARD - toggle"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12452, value_down = 10, cockpit_device_id = 1, name = _("ZEROIZE GUARD - CLOSED"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12452, value_down = 11, cockpit_device_id = 1, name = _("ZEROIZE GUARD - OPEN"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12454, value_down = 3, cockpit_device_id = 1, name = _("DEPLOY SEVER - toggle"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12454, value_down = 10, cockpit_device_id = 1, name = _("DEPLOY SEVER - SEVER"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12454, value_down = 11, cockpit_device_id = 1, name = _("DEPLOY SEVER - DEPLOY"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12455, value_down = 1, cockpit_device_id = 1, name = _("SAT POWER - step up"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12455, value_down = 2, cockpit_device_id = 1, name = _("SAT POWER - step down"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12455, value_down = 10, cockpit_device_id = 1, name = _("SAT POWER - OFF"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12455, value_down = 11, cockpit_device_id = 1, name = _("SAT POWER - STBY"), category = _("OSO SATCOM") }
n[#n + 1] = { down = 12455, value_down = 12, cockpit_device_id = 1, name = _("SAT POWER - ON"), category = _("OSO SATCOM") }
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
n[#n + 1] = { down = 12466, up = 12466, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("POD PRESENT light"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 12467, up = 12467, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("POD ARM light"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 12468, value_down = 3, cockpit_device_id = 1, name = _("POD PWR - toggle"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 12468, value_down = 10, cockpit_device_id = 1, name = _("POD PWR - OFF"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 12468, value_down = 11, cockpit_device_id = 1, name = _("POD PWR - ON"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 12469, value_down = 3, cockpit_device_id = 1, name = _("POD LASER - toggle"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 12469, value_down = 10, cockpit_device_id = 1, name = _("POD LASER - OFF"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 12469, value_down = 11, cockpit_device_id = 1, name = _("POD LASER - ON"), category = _("OSO Targeting Pod") }
n[#n + 1] = { down = 12470, up = 12470, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("WIU BAY FWD"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12471, up = 12471, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("WIU BAY INTMD"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12472, up = 12472, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("WIU BAY AFT"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12473, up = 12473, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("WIU EXT FWD INTMD"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12474, up = 12474, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("WIU EXT INTMD AFT"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12476, up = 12476, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PROC GNAV"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12477, up = 12477, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PROC WPN"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12478, up = 12478, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PROC DSPL"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12479, up = 12479, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PROC BKUP"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12480, up = 12480, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PROC ACU1"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12481, up = 12481, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PROC AFT IBS"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12482, up = 12482, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PROC ACU3"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12483, up = 12483, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PROC CITS"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12484, up = 12484, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("NAV PWR RDR"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12485, up = 12485, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("NAV PWR INS 1"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12486, up = 12486, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("NAV PWR INS 2"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12487, up = 12487, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("NAV PWR DVS"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12488, up = 12488, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("NAV ALIGN INS 1"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12489, up = 12489, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("NAV ALIGN INS 2"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12490, up = 12490, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("NAV MODE GPS"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12491, up = 12491, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("NAV MODE INS 1"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12492, up = 12492, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("NAV MODE INS 2"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12493, up = 12493, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("NAV MODE DR"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12494, up = 12494, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("VEL DVS"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12495, up = 12495, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("VEL INS 1"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12496, up = 12496, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("VEL INS 2"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12497, up = 12497, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("VEL GPS"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12498, up = 12498, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("VEL TAS"), category = _("OSO Nav & Processors") }
n[#n + 1] = { down = 12499, up = 12499, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MSL AUTO"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12500, up = 12500, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MSL MAN"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12501, up = 12501, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("BOMB AUTO"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12502, up = 12502, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("BOMB MAN"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12503, up = 12503, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPDATE ALT"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12504, up = 12504, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPDATE OV FLY"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12505, up = 12505, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPDATE RDR"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12506, up = 12506, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPDATE GPS"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12507, up = 12507, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MPW"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12508, up = 12508, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DES"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12509, up = 12509, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPDATE ACPT"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12510, up = 12510, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("REJ"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12511, up = 12511, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("STEER BOMB"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12512, up = 12512, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("STEER TRACK"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12513, up = 12513, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("STEER FLY TO"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12514, up = 12514, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("X HAIR NAV"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12515, up = 12515, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("X HAIR DEST"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12516, up = 12516, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("X HAIR 1"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12517, up = 12517, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("X HAIR 2"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12518, up = 12518, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("X HAIR TO TGT"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12519, up = 12519, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("X HAIR OFFSET"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12520, up = 12520, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("X HAIR 3"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12521, up = 12521, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("X HAIR 4"), category = _("OSO Bomb Nav") }
n[#n + 1] = { down = 12553, up = 12553, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY F1 (MAP page)"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12554, up = 12554, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY F2 (WPN page)"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12555, up = 12555, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY F3 (TGT POD page)"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12556, up = 12556, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY F4 (TV/IR)"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12557, up = 12557, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY F5 (FOV)"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12558, up = 12558, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY F6 (POINT TRACK)"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12559, up = 12559, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY F7 (AREA TRACK)"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12560, up = 12560, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY F8 (MARK)"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12598, up = 12598, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR HI RES"), category = _("OSO Radar") }
n[#n + 1] = { down = 12599, up = 12599, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR DBS"), category = _("OSO Radar") }
n[#n + 1] = { down = 12600, up = 12600, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR RB"), category = _("OSO Radar") }
n[#n + 1] = { down = 12601, up = 12601, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR MAP"), category = _("OSO Radar") }
n[#n + 1] = { down = 12602, up = 12602, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR RNDVS"), category = _("OSO Radar") }
n[#n + 1] = { down = 12603, up = 12603, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR GMTI"), category = _("OSO Radar") }
n[#n + 1] = { down = 12604, up = 12604, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR DIS"), category = _("OSO Radar") }
n[#n + 1] = { down = 12605, up = 12605, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR GND BCN"), category = _("OSO Radar") }
n[#n + 1] = { down = 12606, up = 12606, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR WX"), category = _("OSO Radar") }
n[#n + 1] = { down = 12607, up = 12607, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR AIR BCN"), category = _("OSO Radar") }
n[#n + 1] = { down = 12608, up = 12608, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR CONT"), category = _("OSO Radar") }
n[#n + 1] = { down = 12609, up = 12609, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR VDR"), category = _("OSO Radar") }
n[#n + 1] = { down = 12610, up = 12610, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RANGE, next scale"), category = _("OSO Radar") }
n[#n + 1] = { down = 12611, up = 12611, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR ATTEN - step up, hold = fast"), category = _("OSO Radar") }
n[#n + 1] = { down = 12611, up = 12611, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR ATTEN - step down, hold = fast"), category = _("OSO Radar") }
n[#n + 1] = { down = 12611, value_down = 10, cockpit_device_id = 1, name = _("RDR RDR ATTEN - 0 %"), category = _("OSO Radar") }
n[#n + 1] = { down = 12611, value_down = 11, cockpit_device_id = 1, name = _("RDR RDR ATTEN - 25 %"), category = _("OSO Radar") }
n[#n + 1] = { down = 12611, value_down = 12, cockpit_device_id = 1, name = _("RDR RDR ATTEN - 50 %"), category = _("OSO Radar") }
n[#n + 1] = { down = 12611, value_down = 13, cockpit_device_id = 1, name = _("RDR RDR ATTEN - 75 %"), category = _("OSO Radar") }
n[#n + 1] = { down = 12611, value_down = 14, cockpit_device_id = 1, name = _("RDR RDR ATTEN - 100 %"), category = _("OSO Radar") }
n[#n + 1] = { down = 12612, up = 12612, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR FADE - step up, hold = fast"), category = _("OSO Radar") }
n[#n + 1] = { down = 12612, up = 12612, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR FADE - step down, hold = fast"), category = _("OSO Radar") }
n[#n + 1] = { down = 12612, value_down = 10, cockpit_device_id = 1, name = _("RDR RDR FADE - 0 %"), category = _("OSO Radar") }
n[#n + 1] = { down = 12612, value_down = 11, cockpit_device_id = 1, name = _("RDR RDR FADE - 25 %"), category = _("OSO Radar") }
n[#n + 1] = { down = 12612, value_down = 12, cockpit_device_id = 1, name = _("RDR RDR FADE - 50 %"), category = _("OSO Radar") }
n[#n + 1] = { down = 12612, value_down = 13, cockpit_device_id = 1, name = _("RDR RDR FADE - 75 %"), category = _("OSO Radar") }
n[#n + 1] = { down = 12612, value_down = 14, cockpit_device_id = 1, name = _("RDR RDR FADE - 100 %"), category = _("OSO Radar") }
n[#n + 1] = { down = 12613, up = 12613, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR TILT - step up, hold = fast"), category = _("OSO Radar") }
n[#n + 1] = { down = 12613, up = 12613, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("RDR RDR TILT - step down, hold = fast"), category = _("OSO Radar") }
n[#n + 1] = { down = 12613, value_down = 10, cockpit_device_id = 1, name = _("RDR RDR TILT - 0 %"), category = _("OSO Radar") }
n[#n + 1] = { down = 12613, value_down = 11, cockpit_device_id = 1, name = _("RDR RDR TILT - 25 %"), category = _("OSO Radar") }
n[#n + 1] = { down = 12613, value_down = 12, cockpit_device_id = 1, name = _("RDR RDR TILT - 50 %"), category = _("OSO Radar") }
n[#n + 1] = { down = 12613, value_down = 13, cockpit_device_id = 1, name = _("RDR RDR TILT - 75 %"), category = _("OSO Radar") }
n[#n + 1] = { down = 12613, value_down = 14, cockpit_device_id = 1, name = _("RDR RDR TILT - 100 %"), category = _("OSO Radar") }
n[#n + 1] = { down = 12614, value_down = 3, cockpit_device_id = 1, name = _("RDR RDR EXP - toggle"), category = _("OSO Radar") }
n[#n + 1] = { down = 12614, value_down = 10, cockpit_device_id = 1, name = _("RDR RDR EXP - 8:1"), category = _("OSO Radar") }
n[#n + 1] = { down = 12614, value_down = 11, cockpit_device_id = 1, name = _("RDR RDR EXP - 4:1"), category = _("OSO Radar") }
n[#n + 1] = { down = 12615, up = 12615, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR ANT L"), category = _("OSO Radar") }
n[#n + 1] = { down = 12616, up = 12616, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR ANT FWD"), category = _("OSO Radar") }
n[#n + 1] = { down = 12617, up = 12617, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR ANT R"), category = _("OSO Radar") }
n[#n + 1] = { down = 12618, up = 12618, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR ANT STAB"), category = _("OSO Radar") }
n[#n + 1] = { down = 12619, up = 12619, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RDR ANT CAGE"), category = _("OSO Radar") }
n[#n + 1] = { down = 12620, up = 12620, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOC BAY"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12621, up = 12621, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SMS EXT"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12622, up = 12622, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("WPN FWD BAY"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12623, up = 12623, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("WPN FWD EXT"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12624, up = 12624, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("WPN INTMD BAY"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12625, up = 12625, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("WPN INTMD EXT"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12626, up = 12626, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("WPN AFT BAY"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12627, up = 12627, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("WPN AFT EXT"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12628, up = 12628, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("WPN PWR ON"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12633, up = 12633, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("WPN ARM SAFE"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12634, value_down = 3, cockpit_device_id = 1, name = _("CONV ARM SAFE - toggle"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12634, value_down = 10, cockpit_device_id = 1, name = _("CONV ARM SAFE - SAFE"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12634, value_down = 11, cockpit_device_id = 1, name = _("CONV ARM SAFE - ARM"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12635, value_down = 3, cockpit_device_id = 1, name = _("CONV ARM SAFE GUARD - toggle"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12635, value_down = 10, cockpit_device_id = 1, name = _("CONV ARM SAFE GUARD - CLOSED"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12635, value_down = 11, cockpit_device_id = 1, name = _("CONV ARM SAFE GUARD - OPEN"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12636, up = 12636, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LCHR STEP"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12638, value_down = 1, cockpit_device_id = 1, name = _("XMIT - step up"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12638, value_down = 2, cockpit_device_id = 1, name = _("XMIT - step down"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12638, value_down = 10, cockpit_device_id = 1, name = _("XMIT - UHF 1"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12638, value_down = 11, cockpit_device_id = 1, name = _("XMIT - OFF"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12638, value_down = 12, cockpit_device_id = 1, name = _("XMIT - UHF 2"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12641, value_down = 3, cockpit_device_id = 1, name = _("BAY DOORS FWD - toggle"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12641, value_down = 10, cockpit_device_id = 1, name = _("BAY DOORS FWD - CL"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12641, value_down = 11, cockpit_device_id = 1, name = _("BAY DOORS FWD - OPEN"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12642, value_down = 3, cockpit_device_id = 1, name = _("BAY DOORS INTMD - toggle"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12642, value_down = 10, cockpit_device_id = 1, name = _("BAY DOORS INTMD - CL"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12642, value_down = 11, cockpit_device_id = 1, name = _("BAY DOORS INTMD - OPEN"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12643, value_down = 3, cockpit_device_id = 1, name = _("BAY DOORS AFT - toggle"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12643, value_down = 10, cockpit_device_id = 1, name = _("BAY DOORS AFT - CL"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12643, value_down = 11, cockpit_device_id = 1, name = _("BAY DOORS AFT - OPEN"), category = _("OSO Weapons") }
n[#n + 1] = { down = 12644, up = 12644, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ICS UHF 1 - step up, hold = fast"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12644, up = 12644, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("ICS UHF 1 - step down, hold = fast"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12644, value_down = 10, cockpit_device_id = 1, name = _("ICS UHF 1 - 0 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12644, value_down = 11, cockpit_device_id = 1, name = _("ICS UHF 1 - 25 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12644, value_down = 12, cockpit_device_id = 1, name = _("ICS UHF 1 - 50 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12644, value_down = 13, cockpit_device_id = 1, name = _("ICS UHF 1 - 75 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12644, value_down = 14, cockpit_device_id = 1, name = _("ICS UHF 1 - 100 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12645, up = 12645, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ICS UHF 2 - step up, hold = fast"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12645, up = 12645, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("ICS UHF 2 - step down, hold = fast"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12645, value_down = 10, cockpit_device_id = 1, name = _("ICS UHF 2 - 0 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12645, value_down = 11, cockpit_device_id = 1, name = _("ICS UHF 2 - 25 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12645, value_down = 12, cockpit_device_id = 1, name = _("ICS UHF 2 - 50 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12645, value_down = 13, cockpit_device_id = 1, name = _("ICS UHF 2 - 75 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12645, value_down = 14, cockpit_device_id = 1, name = _("ICS UHF 2 - 100 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12655, up = 12655, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("INTEGRAL LT - step up, hold = fast"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12655, up = 12655, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("INTEGRAL LT - step down, hold = fast"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12655, value_down = 10, cockpit_device_id = 1, name = _("INTEGRAL LT - 0 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12655, value_down = 11, cockpit_device_id = 1, name = _("INTEGRAL LT - 25 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12655, value_down = 12, cockpit_device_id = 1, name = _("INTEGRAL LT - 50 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12655, value_down = 13, cockpit_device_id = 1, name = _("INTEGRAL LT - 75 %"), category = _("OSO Radio & ICS") }
n[#n + 1] = { down = 12655, value_down = 14, cockpit_device_id = 1, name = _("INTEGRAL LT - 100 %"), category = _("OSO Radio & ICS") }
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
n[#n + 1] = { down = 12822, up = 12822, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 1: MAP: map source; WPN: MAN; POD: TV/IR"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12823, up = 12823, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 2: MAP: FREEZE; WPN: CCRP"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12824, up = 12824, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 3: MAP: DCTR; WPN: CARPET; POD: FOV"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12825, up = 12825, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 4: MAP: N UP"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12826, up = 12826, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 5: MAP: OVLY menu"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12827, up = 12827, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 6: MAP: ZOOM"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12828, up = 12828, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 7: POD: FLYTO"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12831, up = 12831, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 10: MAP: WPT table; WPN: LEN; POD: LASE"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12832, up = 12832, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 11: MAP: MKPT table; WPN: AZ; POD: PTR"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12833, up = 12833, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 12: MAP: TGT table; WPN: ALT; POD: CODE"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12834, up = 12834, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 13: MAP: LINK table; WPN: QTY; POD: MARK"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12835, up = 12835, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 14: MAP: SYS table; WPN: INT"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12836, up = 12836, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 15: MAP: ENTITY; WPN: CANCEL"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12837, up = 12837, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 16: MAP page"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12838, up = 12838, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 17: WPN page"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12839, up = 12839, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 18: TGT POD page"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12840, up = 12840, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 19: MAP: OVLY: AIRPORTS; POD: waypoint menu"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12841, up = 12841, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 20: MAP: OVLY: NAVAIDS; POD: markpoint menu"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12842, up = 12842, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 21: MAP: row up; OVLY: ROUTE; POD: target menu"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12843, up = 12843, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 22: MAP: row down; OVLY: TGT; WPN: previous weapon; POD: menu up"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12844, up = 12844, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 23: MAP: OVLY: MARKS; WPN: next weapon; POD: menu down"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12845, up = 12845, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 24: WPN: ALL; POD: SLAVE"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12846, up = 12846, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 25: WPN: CLR; POD: COORD"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12847, up = 12847, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 26: WPN: LL/MGRS; POD: LL/MGRS"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12848, up = 12848, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 27: MAP: scale +; OVLY: D/L; WPN: waypoint list; POD: MT menu"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12849, up = 12849, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 28: MAP: OVLY: RWR; WPN: markpoint list; POD: DEL"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12850, up = 12850, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 29: MAP: scale -; OVLY: HOLD; WPN: COORD; POD: show waypoints"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12851, up = 12851, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 30: MAP: OVLY: TREND; WPN: list up; POD: show markpoints"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12852, up = 12852, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 31: MAP: OVLY: COMPASS; WPN: list down; POD: RDR LINK"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12853, up = 12853, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 32: MAP: OVLY: TGT POD; WPN: ASSIGN; POD: DCLT"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12854, up = 12854, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 33: WPN: target from pod"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12855, up = 12855, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER OSB 34: WPN: target from radar cursor"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12884, up = 12884, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 1: WPN: ALL"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12885, up = 12885, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 2: WPN: CLR"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12886, up = 12886, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 3: WPN: COORD"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12887, up = 12887, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 4: WPN: LL/MGRS"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12888, up = 12888, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 5: WPN: target from pod"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12889, up = 12889, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 6: WPN: target from radar cursor"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12892, up = 12892, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 9: WPN: LEN"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12893, up = 12893, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 10: WPN: AZ"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12894, up = 12894, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 11: WPN: ALT"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12895, up = 12895, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 12: WPN: QTY"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12896, up = 12896, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 13: WPN: INT"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12897, up = 12897, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 14: WPN: CANCEL"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12898, up = 12898, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 15: TABLE page"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12899, up = 12899, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 16: WPN page"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12903, up = 12903, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 20: WPN: previous weapon"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12904, up = 12904, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 21: WPN: next weapon"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12906, up = 12906, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 23: WPN: waypoint list"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12907, up = 12907, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 24: WPN: markpoint list"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12908, up = 12908, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 25: WPN: list up"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12909, up = 12909, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 26: WPN: list down"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12910, up = 12910, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER OSB 27: WPN: ASSIGN"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12931, up = 12931, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 1"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12932, up = 12932, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 2"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12933, up = 12933, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 3"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12934, up = 12934, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 4"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12935, up = 12935, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 5"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12936, up = 12936, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 6"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12937, up = 12937, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 7"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12938, up = 12938, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 8"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12939, up = 12939, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 9"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12940, up = 12940, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY DOT"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12941, up = 12941, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 0"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12942, up = 12942, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY CLR"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12943, up = 12943, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY LIST"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12944, up = 12944, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY BKSP"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12945, up = 12945, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY ENTR"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12946, up = 12946, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY UP ARROW"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12947, up = 12947, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY DOWN ARROW"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12948, up = 12948, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY LEFT ARROW"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12949, up = 12949, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY RIGHT ARROW"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12950, up = 12950, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY A"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12951, up = 12951, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY B"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12952, up = 12952, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY C"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12953, up = 12953, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY D"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12954, up = 12954, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY E"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12955, up = 12955, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY F"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12956, up = 12956, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY G"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12957, up = 12957, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY H"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12958, up = 12958, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY I"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12959, up = 12959, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY J"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12960, up = 12960, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY K"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12961, up = 12961, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY L"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12962, up = 12962, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY M"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12963, up = 12963, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY N"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12964, up = 12964, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY O"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12965, up = 12965, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY P"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12966, up = 12966, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY Q"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12967, up = 12967, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY R"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12968, up = 12968, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY S"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12969, up = 12969, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY T"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12970, up = 12970, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY U"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12971, up = 12971, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY V"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12972, up = 12972, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY W"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12973, up = 12973, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY X"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12974, up = 12974, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY Y"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12975, up = 12975, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY Z"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12976, up = 12976, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY Enter"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12977, up = 12977, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY Del"), category = _("OSO Keyboard") }
n[#n + 1] = { down = 12978, up = 12978, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER BRT - + (hold)"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12978, up = 12978, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("UPPER BRT - - (hold)"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12979, up = 12979, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UPPER CONT - + (hold)"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12979, up = 12979, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("UPPER CONT - - (hold)"), category = _("OSO Upper Screen") }
n[#n + 1] = { down = 12980, up = 12980, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER BRT - + (hold)"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12980, up = 12980, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("LOWER BRT - - (hold)"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12981, up = 12981, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("LOWER CONT - + (hold)"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 12981, up = 12981, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("LOWER CONT - - (hold)"), category = _("OSO Lower Screen") }
n[#n + 1] = { down = 13242, value_down = 3, cockpit_device_id = 1, name = _("EJECT handle left - toggle"), category = _("OSO Crew") }
n[#n + 1] = { down = 13242, value_down = 10, cockpit_device_id = 1, name = _("EJECT handle left - STOWED"), category = _("OSO Crew") }
n[#n + 1] = { down = 13242, value_down = 11, cockpit_device_id = 1, name = _("EJECT handle left - PULLED"), category = _("OSO Crew") }
n[#n + 1] = { down = 13243, value_down = 3, cockpit_device_id = 1, name = _("EJECT handle right - toggle"), category = _("OSO Crew") }
n[#n + 1] = { down = 13243, value_down = 10, cockpit_device_id = 1, name = _("EJECT handle right - STOWED"), category = _("OSO Crew") }
n[#n + 1] = { down = 13243, value_down = 11, cockpit_device_id = 1, name = _("EJECT handle right - PULLED"), category = _("OSO Crew") }
r.axisCommands[#r.axisCommands + 1] = { action = 10144, cockpit_device_id = 1, name = _("SLEW horizontal axis"), category = _("OSO Slew & Designate") }
r.axisCommands[#r.axisCommands + 1] = { action = 10145, cockpit_device_id = 1, name = _("SLEW vertical axis"), category = _("OSO Slew & Designate") }
r.axisCommands[#r.axisCommands + 1] = { action = 16400, cockpit_device_id = 1, name = _("SCOPE SCOPE SYM BRT - absolute"), category = _("OSO Radar Scope") }
r.axisCommands[#r.axisCommands + 1] = { action = 16402, cockpit_device_id = 1, name = _("SCOPE SCOPE X HAIR RNG MK - absolute"), category = _("OSO Radar Scope") }
r.axisCommands[#r.axisCommands + 1] = { action = 16403, cockpit_device_id = 1, name = _("SCOPE SCOPE DIS BRT - absolute"), category = _("OSO Radar Scope") }
r.axisCommands[#r.axisCommands + 1] = { action = 16410, cockpit_device_id = 1, name = _("FLOOD LT - absolute"), category = _("OSO Lights") }
r.axisCommands[#r.axisCommands + 1] = { action = 16412, cockpit_device_id = 1, name = _("SPOT/FLOOD level - absolute"), category = _("OSO Lights") }
r.axisCommands[#r.axisCommands + 1] = { action = 16416, cockpit_device_id = 1, name = _("AFT STA TEMP - absolute"), category = _("Aft Center Console") }
r.axisCommands[#r.axisCommands + 1] = { action = 16426, cockpit_device_id = 1, name = _("UHF VOL - absolute"), category = _("OSO Radio & ICS") }
r.axisCommands[#r.axisCommands + 1] = { action = 16427, cockpit_device_id = 1, name = _("UHF SQL - absolute"), category = _("OSO Radio & ICS") }
r.axisCommands[#r.axisCommands + 1] = { action = 16455, cockpit_device_id = 1, name = _("SAT POWER - selects the position"), category = _("OSO SATCOM") }
r.axisCommands[#r.axisCommands + 1] = { action = 16611, cockpit_device_id = 1, name = _("RDR RDR ATTEN - absolute"), category = _("OSO Radar") }
r.axisCommands[#r.axisCommands + 1] = { action = 16612, cockpit_device_id = 1, name = _("RDR RDR FADE - absolute"), category = _("OSO Radar") }
r.axisCommands[#r.axisCommands + 1] = { action = 16613, cockpit_device_id = 1, name = _("RDR RDR TILT - absolute"), category = _("OSO Radar") }
r.axisCommands[#r.axisCommands + 1] = { action = 16638, cockpit_device_id = 1, name = _("XMIT - selects the position"), category = _("OSO Weapons") }
r.axisCommands[#r.axisCommands + 1] = { action = 16644, cockpit_device_id = 1, name = _("ICS UHF 1 - absolute"), category = _("OSO Radio & ICS") }
r.axisCommands[#r.axisCommands + 1] = { action = 16645, cockpit_device_id = 1, name = _("ICS UHF 2 - absolute"), category = _("OSO Radio & ICS") }
r.axisCommands[#r.axisCommands + 1] = { action = 16655, cockpit_device_id = 1, name = _("INTEGRAL LT - absolute"), category = _("OSO Radio & ICS") }
return r
