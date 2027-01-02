local r = external_profile("Config/Input/Aircrafts/base_joystick_binding.lua")
local n = r.keyCommands
-- comandi di serie: restano solo quelli che l'aereo esegue davvero
do local cat, tr, via = {}, _, {}
	if iCommandPlaneUpStart then cat[iCommandPlaneUpStart] = "Stick" end
	if iCommandPlaneDownStart then cat[iCommandPlaneDownStart] = "Stick" end
	if iCommandPlaneLeftStart then cat[iCommandPlaneLeftStart] = "Stick" end
	if iCommandPlaneRightStart then cat[iCommandPlaneRightStart] = "Stick" end
	if iCommandPlaneTrimUp then cat[iCommandPlaneTrimUp] = "Stick" end
	if iCommandPlaneTrimDown then cat[iCommandPlaneTrimDown] = "Stick" end
	if iCommandPlaneTrimLeft then cat[iCommandPlaneTrimLeft] = "Stick" end
	if iCommandPlaneTrimRight then cat[iCommandPlaneTrimRight] = "Stick" end
	if iCommandPlaneLeftRudderStart then cat[iCommandPlaneLeftRudderStart] = "Rudder" end
	if iCommandPlaneRightRudderStart then cat[iCommandPlaneRightRudderStart] = "Rudder" end
	if iCommandPlaneTrimLeftRudder then cat[iCommandPlaneTrimLeftRudder] = "Rudder" end
	if iCommandPlaneTrimRightRudder then cat[iCommandPlaneTrimRightRudder] = "Rudder" end
	if iCommandThrottleIncrease then cat[iCommandThrottleIncrease] = "Throttles" end
	if iCommandThrottleDecrease then cat[iCommandThrottleDecrease] = "Throttles" end
	if iCommandThrottle1Increase then cat[iCommandThrottle1Increase] = "Throttles" end
	if iCommandThrottle1Decrease then cat[iCommandThrottle1Decrease] = "Throttles" end
	if iCommandThrottle2Increase then cat[iCommandThrottle2Increase] = "Throttles" end
	if iCommandThrottle2Decrease then cat[iCommandThrottle2Decrease] = "Throttles" end
	if iCommandPlaneAUTIncreaseRegime then cat[iCommandPlaneAUTIncreaseRegime] = "Throttles" end
	if iCommandPlaneAUTDecreaseRegime then cat[iCommandPlaneAUTDecreaseRegime] = "Throttles" end
	if iCommandPlaneAirBrake then cat[iCommandPlaneAirBrake] = "Wings & Speed Brake" end
	if iCommandPlaneAirBrakeOn then cat[iCommandPlaneAirBrakeOn] = "Wings & Speed Brake" end
	if iCommandPlaneAirBrakeOff then cat[iCommandPlaneAirBrakeOff] = "Wings & Speed Brake" end
	if iCommandPlaneFlaps then cat[iCommandPlaneFlaps] = "Wings & Speed Brake" end
	if iCommandPlaneFlapsOn then cat[iCommandPlaneFlapsOn] = "Wings & Speed Brake" end
	if iCommandPlaneFlapsOff then cat[iCommandPlaneFlapsOff] = "Wings & Speed Brake" end
	if iCommandPlaneGear then cat[iCommandPlaneGear] = "Landing Gear & Brakes" end
	if iCommandPlaneGearUp then cat[iCommandPlaneGearUp] = "Landing Gear & Brakes" end
	if iCommandPlaneGearDown then cat[iCommandPlaneGearDown] = "Landing Gear & Brakes" end
	if iCommandPlaneWheelBrakeOn then cat[iCommandPlaneWheelBrakeOn] = "Landing Gear & Brakes" end
	if iCommandEnginesStart then cat[iCommandEnginesStart] = "Engines & APU" end
	if iCommandEnginesStop then cat[iCommandEnginesStop] = "Engines & APU" end
	if iCommandLeftEngineStart then cat[iCommandLeftEngineStart] = "Engines & APU" end
	if iCommandLeftEngineStop then cat[iCommandLeftEngineStop] = "Engines & APU" end
	if iCommandRightEngineStart then cat[iCommandRightEngineStart] = "Engines & APU" end
	if iCommandRightEngineStop then cat[iCommandRightEngineStop] = "Engines & APU" end
	if iCommandPlaneCockpitIllumination then cat[iCommandPlaneCockpitIllumination] = "Overhead Lights" end
	if iCommandPlaneEject then cat[iCommandPlaneEject] = "Ejection" end
	for _i, c in ipairs { "Flight Control", "Systems", "Modes", "Weapons", "Countermeasures" } do via[c] = true; via[tr(c)] = true end
	for _i, x in ipairs { iCommandPlaneShipTakeOff or false, iCommandCockpitShowPilotOnOff or false, iCommandViewLeftMirrorOn or false, iCommandViewRightMirrorOn or false, iCommandToggleMirrors or false } do if x then via[x] = true end end
	local b = {}; for _i, x in pairs(n) do local c = x.down or x.pressed; if cat[c] then x.category = tr(cat[c]); b[#b + 1] = x elseif not (via[x.category] or c and via[c]) then b[#b + 1] = x end end
	n = b; r.keyCommands = b
end
if iCommandPlanePickleOn and iCommandPlanePickleOff then n[#n + 1] = { down = iCommandPlanePickleOn, up = iCommandPlanePickleOff, name = _("WEAPON RELEASE, pickle button (hold)"), category = _("Stick") } end
r.axisCommands = r.axisCommands or {}
do local a = r.axisCommands; local cat = {}
	if iCommandPlanePitch then cat[iCommandPlanePitch] = { "Stick", "PITCH" } end
	if iCommandPlaneRoll then cat[iCommandPlaneRoll] = { "Stick", "ROLL" } end
	if iCommandPlaneRudder then cat[iCommandPlaneRudder] = { "Rudder", "RUDDER (yaw)" } end
	if iCommandPlaneThrustCommon then cat[iCommandPlaneThrustCommon] = { "Throttles", "THROTTLE, all engines" } end
	if iCommandPlaneThrustLeft then cat[iCommandPlaneThrustLeft] = { "Throttles", "THROTTLE LEFT, engines 1-2" } end
	if iCommandPlaneThrustRight then cat[iCommandPlaneThrustRight] = { "Throttles", "THROTTLE RIGHT, engines 3-4" } end
	for _i, x in pairs(a) do local c = cat[x.action]; if c then x.category, x.name = _(c[1]), _(c[2]) end end
	a[#a + 1] = { action = iCommandWheelBrake or 2101, name = _("WHEEL BRAKES, both"), category = _("Landing Gear & Brakes") }
	a[#a + 1] = { action = iCommandLeftWheelBrake or 2112, name = _("WHEEL BRAKE LEFT"), category = _("Landing Gear & Brakes") }
	a[#a + 1] = { action = iCommandRightWheelBrake or 2113, name = _("WHEEL BRAKE RIGHT"), category = _("Landing Gear & Brakes") }
end
n[#n + 1] = { down = 10101, name = _("WINGS aft 5 deg"), category = _("Wings & Speed Brake") }
n[#n + 1] = { down = 10102, name = _("WINGS forward 5 deg"), category = _("Wings & Speed Brake") }
n[#n + 1] = { down = 10103, name = _("WINGS 15 deg"), category = _("Wings & Speed Brake") }
n[#n + 1] = { down = 10104, name = _("WINGS 20 deg"), category = _("Wings & Speed Brake") }
n[#n + 1] = { down = 10105, name = _("WINGS 25 deg"), category = _("Wings & Speed Brake") }
n[#n + 1] = { down = 10106, name = _("WINGS 45 deg"), category = _("Wings & Speed Brake") }
n[#n + 1] = { down = 10107, name = _("WINGS 55 deg"), category = _("Wings & Speed Brake") }
n[#n + 1] = { down = 10108, name = _("WINGS 67.5 deg"), category = _("Wings & Speed Brake") }
n[#n + 1] = { down = 10111, name = _("PARKING BRAKE, on/off"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 10120, name = _("AFCS ENG, engage/disengage"), category = _("AFCS & Autothrottle") }
n[#n + 1] = { down = 10121, name = _("AFCS ALT HOLD"), category = _("AFCS & Autothrottle") }
n[#n + 1] = { down = 10122, name = _("AFCS F/D"), category = _("AFCS & Autothrottle") }
n[#n + 1] = { down = 10123, name = _("AUTOTHROTTLE"), category = _("AFCS & Autothrottle") }
n[#n + 1] = { down = 10124, up = 10124, value_down = 1, value_up = 0, name = _("PITCH INTERRUPT (hold)"), category = _("Stick") }
n[#n + 1] = { down = 10125, name = _("AFCS MACH HOLD"), category = _("AFCS & Autothrottle") }
n[#n + 1] = { down = 10126, name = _("AFCS TFR"), category = _("AFCS & Autothrottle") }
n[#n + 1] = { down = 10127, name = _("CDU MARK"), category = _("CDU") }
n[#n + 1] = { down = 10128, name = _("AFCS DISC"), category = _("Stick") }
n[#n + 1] = { down = 10129, name = _("SELECTED SPEED up"), category = _("AFCS & Autothrottle") }
n[#n + 1] = { down = 10130, name = _("SELECTED SPEED down"), category = _("AFCS & Autothrottle") }
n[#n + 1] = { down = 10131, name = _("SELECTED ALTITUDE +100 ft"), category = _("AFCS & Autothrottle") }
n[#n + 1] = { down = 10132, name = _("SELECTED ALTITUDE -100 ft"), category = _("AFCS & Autothrottle") }
n[#n + 1] = { down = 10133, name = _("AFCS APPR, ILS approach"), category = _("AFCS & Autothrottle") }
n[#n + 1] = { down = 10134, name = _("BAY DOORS FWD"), category = _("Weapon Bays & Stores") }
n[#n + 1] = { down = 10135, name = _("BAY DOORS INTMD"), category = _("Weapon Bays & Stores") }
n[#n + 1] = { down = 10136, name = _("BAY DOORS AFT"), category = _("Weapon Bays & Stores") }
n[#n + 1] = { down = 10137, name = _("BAY DOORS ALL"), category = _("Weapon Bays & Stores") }
n[#n + 1] = { down = 10138, name = _("SLIPWAY DOOR, open/close"), category = _("Air Refueling") }
n[#n + 1] = { down = 10163, up = 10163, value_down = 1, value_up = 0, name = _("CURSOR up (hold)"), category = _("MFD Cursor") }
n[#n + 1] = { down = 10164, up = 10164, value_down = 1, value_up = 0, name = _("CURSOR down (hold)"), category = _("MFD Cursor") }
n[#n + 1] = { down = 10165, up = 10165, value_down = 1, value_up = 0, name = _("CURSOR left (hold)"), category = _("MFD Cursor") }
n[#n + 1] = { down = 10166, up = 10166, value_down = 1, value_up = 0, name = _("CURSOR right (hold)"), category = _("MFD Cursor") }
n[#n + 1] = { down = 10169, name = _("CURSOR select"), category = _("MFD Cursor") }
n[#n + 1] = { down = 10174, name = _("CURSOR to the other screen"), category = _("MFD Cursor") }
n[#n + 1] = { down = 10170, name = _("MAP FREEZE"), category = _("MFD Cursor") }
n[#n + 1] = { down = 10171, name = _("MAP next RANGE"), category = _("MFD Cursor") }
n[#n + 1] = { down = 10172, name = _("MAP ZOOM 2X at cursor"), category = _("MFD Cursor") }
n[#n + 1] = { down = 10173, name = _("MAP INS, entity page or coordinates to CDU"), category = _("MFD Cursor") }
n[#n + 1] = { down = 10261, value_down = 1, name = _("LEFT SIDE WINDOW, open/close"), category = _("Drawing Board") }
n[#n + 1] = { down = 10262, value_down = 1, name = _("RIGHT SIDE WINDOW, open/close"), category = _("Drawing Board") }
n[#n + 1] = { down = 10266, value_down = 1, name = _("NVG, on/off (lower or raise too)"), category = _("Night Vision") }
n[#n + 1] = { down = 10267, value_down = 1, name = _("NVG GAIN up"), category = _("Night Vision") }
n[#n + 1] = { down = 10268, value_down = 1, name = _("NVG GAIN down"), category = _("Night Vision") }
n[#n + 1] = { down = 10269, value_down = 1, name = _("NVG PHOSPHOR, green/white"), category = _("Night Vision") }
n[#n + 1] = { down = 10270, value_down = 1, name = _("SWAP helmet visor / NVG"), category = _("Night Vision") }
n[#n + 1] = { down = 10271, value_down = 1, name = _("NVG, raise/lower"), category = _("Night Vision") }
n[#n + 1] = { down = 10222, value_down = 1, name = _("AUTO START"), category = _("Engines & APU") }
n[#n + 1] = { down = 10223, value_down = 1, name = _("AUTO SHUTDOWN"), category = _("Engines & APU") }
n[#n + 1] = { down = 10224, value_down = 1, name = _("ENGINE 1 STOP, fuel cutoff"), category = _("Engines & APU") }
n[#n + 1] = { down = 10225, value_down = 1, name = _("ENGINE 2 STOP, fuel cutoff"), category = _("Engines & APU") }
n[#n + 1] = { down = 10226, value_down = 1, name = _("ENGINE 3 STOP, fuel cutoff"), category = _("Engines & APU") }
n[#n + 1] = { down = 10227, value_down = 1, name = _("ENGINE 4 STOP, fuel cutoff"), category = _("Engines & APU") }
n[#n + 1] = { down = 10228, value_down = 1, name = _("GROUND POWER, connect/disconnect"), category = _("Ground Services") }
n[#n + 1] = { down = 10229, value_down = 1, name = _("GROUND COOLING AIR, connect/disconnect"), category = _("Ground Services") }
n[#n + 1] = { down = 10162, name = _("SHOW/HIDE own body"), category = _("Crew") }
n[#n + 1] = { down = 10175, name = _("HELMET VISOR, up/down"), category = _("Crew") }
n[#n + 1] = { down = 10236, name = _("OXYGEN MASK, on/off"), category = _("Crew") }
n[#n + 1] = { down = 10237, name = _("OXYGEN MASK, on/off: pilot"), category = _("Crew") }
n[#n + 1] = { down = 10238, name = _("OXYGEN MASK, on/off: copilot"), category = _("Crew") }
n[#n + 1] = { down = 10239, name = _("OXYGEN MASK, on/off: DSO"), category = _("Crew") }
n[#n + 1] = { down = 10240, name = _("OXYGEN MASK, on/off: OSO"), category = _("Crew") }
n[#n + 1] = { down = 10230, value_down = 1, name = _("CREW LADDER, lower/raise"), category = _("Crew") }
n[#n + 1] = { down = 10255, value_down = 1, name = _("STAND UP / SIT DOWN"), category = _("Crew") }
n[#n + 1] = { down = 10256, up = 10256, value_down = 1, value_up = 0, name = _("WALK forward"), category = _("Crew") }
n[#n + 1] = { down = 10257, up = 10257, value_down = 1, value_up = 0, name = _("WALK backward"), category = _("Crew") }
n[#n + 1] = { down = 10258, up = 10258, value_down = 1, value_up = 0, name = _("WALK left"), category = _("Crew") }
n[#n + 1] = { down = 10259, up = 10259, value_down = 1, value_up = 0, name = _("WALK right"), category = _("Crew") }
n[#n + 1] = { down = 10265, value_down = 1, name = _("CREW CUSTOMIZATION, open/close"), category = _("Crew") }
n[#n + 1] = { down = iCommandViewCockpitChangeSeat, value_down = 1, name = _("SEAT: pilot"), category = _("Crew") }
n[#n + 1] = { down = iCommandViewCockpitChangeSeat, value_down = 2, name = _("SEAT: copilot"), category = _("Crew") }
n[#n + 1] = { down = iCommandViewCockpitChangeSeat, value_down = 3, name = _("SEAT: DSO"), category = _("Crew") }
n[#n + 1] = { down = iCommandViewCockpitChangeSeat, value_down = 4, name = _("SEAT: OSO"), category = _("Crew") }
n[#n + 1] = { down = iCommandNetCrewRequestControl, name = _("REQUEST AIRCRAFT CONTROL"), category = _("Crew") }
n[#n + 1] = { down = 10210, value_down = 1, name = _("RADIO next channel"), category = _("Radio & ICS") }
n[#n + 1] = { down = 10211, value_down = 1, name = _("RADIO previous channel"), category = _("Radio & ICS") }
n[#n + 1] = { down = 10212, value_down = 1, name = _("RADIO XMIT, UHF 1 / UHF 2"), category = _("Radio & ICS") }
n[#n + 1] = { down = 10213, value_down = 1, name = _("RADIO volume +"), category = _("Radio & ICS") }
n[#n + 1] = { down = 10214, value_down = 1, name = _("RADIO volume -"), category = _("Radio & ICS") }
n[#n + 1] = { down = 10215, value_down = 1, name = _("RADIO PRST/MAN"), category = _("Radio & ICS") }
n[#n + 1] = { down = 10216, value_down = 1, name = _("RADIO GUARD 243/MAN"), category = _("Radio & ICS") }
n[#n + 1] = { down = 10217, value_down = 1, name = _("RADIO +1 MHz"), category = _("Radio & ICS") }
n[#n + 1] = { down = 10218, value_down = 1, name = _("RADIO -1 MHz"), category = _("Radio & ICS") }
n[#n + 1] = { down = 10219, value_down = 1, name = _("RADIO +25 kHz"), category = _("Radio & ICS") }
n[#n + 1] = { down = 10220, value_down = 1, name = _("RADIO -25 kHz"), category = _("Radio & ICS") }
if iCommandVoIPRadioPushToTalkEnableDisableVoice then n[#n + 1] = { down = iCommandVoIPRadioPushToTalkEnableDisableVoice, up = iCommandVoIPRadioPushToTalkEnableDisableVoice, value_down = 1.0, value_up = 0.0, name = _("PTT selected radio (hold)"), category = _("Radio & ICS") } end
if iCommandVoIPRadioPushToTalkEnableDisableVoice_1 then n[#n + 1] = { down = iCommandVoIPRadioPushToTalkEnableDisableVoice_1, up = iCommandVoIPRadioPushToTalkEnableDisableVoice_1, value_down = 1.0, value_up = 0.0, name = _("PTT UHF 1 (hold)"), category = _("Radio & ICS") } end
if iCommandVoIPIntercomPushToTalkEnableDisableVoice then n[#n + 1] = { down = iCommandVoIPIntercomPushToTalkEnableDisableVoice, up = iCommandVoIPIntercomPushToTalkEnableDisableVoice, value_down = 1.0, value_up = 0.0, name = _("PTT INTERCOM (hold)"), category = _("Radio & ICS") } end
n[#n + 1] = { down = 11013, up = 11013, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TRIM pitch - nose up (hold)"), category = _("Stick") }
n[#n + 1] = { down = 11013, up = 11013, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("TRIM pitch - nose down (hold)"), category = _("Stick") }
n[#n + 1] = { down = 11014, up = 11014, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TRIM roll - right (hold)"), category = _("Stick") }
n[#n + 1] = { down = 11014, up = 11014, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("TRIM roll - left (hold)"), category = _("Stick") }
n[#n + 1] = { down = 11015, up = 11015, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("IFF IDENT (in flight)"), category = _("Stick") }
n[#n + 1] = { down = 11016, up = 11016, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("VSD DECLUTTER"), category = _("Stick") }
n[#n + 1] = { down = 11017, up = 11017, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("EXCM button"), category = _("Stick") }
n[#n + 1] = { down = 11018, up = 11018, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("Trigger: hold PITCH INTERRUPT, double press AFCS DISC"), category = _("Stick") }
n[#n + 1] = { down = 11025, value_down = 3, cockpit_device_id = 1, name = _("EJECT handle left - toggle"), category = _("Ejection") }
n[#n + 1] = { down = 11025, value_down = 10, cockpit_device_id = 1, name = _("EJECT handle left - STOWED"), category = _("Ejection") }
n[#n + 1] = { down = 11025, value_down = 11, cockpit_device_id = 1, name = _("EJECT handle left - PULLED"), category = _("Ejection") }
n[#n + 1] = { down = 11026, value_down = 3, cockpit_device_id = 1, name = _("EJECT handle right - toggle"), category = _("Ejection") }
n[#n + 1] = { down = 11026, value_down = 10, cockpit_device_id = 1, name = _("EJECT handle right - STOWED"), category = _("Ejection") }
n[#n + 1] = { down = 11026, value_down = 11, cockpit_device_id = 1, name = _("EJECT handle right - PULLED"), category = _("Ejection") }
n[#n + 1] = { down = 11043, value_down = 3, cockpit_device_id = 1, name = _("STICK DISCONNECT - toggle"), category = _("Stick") }
n[#n + 1] = { down = 11043, value_down = 10, cockpit_device_id = 1, name = _("STICK DISCONNECT - STOWED"), category = _("Stick") }
n[#n + 1] = { down = 11043, value_down = 11, cockpit_device_id = 1, name = _("STICK DISCONNECT - PULLED"), category = _("Stick") }
n[#n + 1] = { down = 11044, up = 11044, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("AUTO THROT DISC center throttles"), category = _("Throttles") }
n[#n + 1] = { down = 11045, up = 11045, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("AUTO THROT DISC left throttles"), category = _("Throttles") }
n[#n + 1] = { down = 11400, up = 11400, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MSTR AUDIO CUTOUT"), category = _("Glareshield") }
n[#n + 1] = { down = 11401, value_down = 3, cockpit_device_id = 1, name = _("PREP TO EJECT - toggle"), category = _("Glareshield") }
n[#n + 1] = { down = 11401, value_down = 10, cockpit_device_id = 1, name = _("PREP TO EJECT - OFF"), category = _("Glareshield") }
n[#n + 1] = { down = 11401, value_down = 11, cockpit_device_id = 1, name = _("PREP TO EJECT - ON"), category = _("Glareshield") }
n[#n + 1] = { down = 11402, up = 11402, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("BARO - +.01, hold = fast"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11402, up = 11402, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("BARO - -.01, hold = fast"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11402, value_down = 3, cockpit_device_id = 1, name = _("BARO - PULL, standard 29.92"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11402, value_down = 10, cockpit_device_id = 1, name = _("BARO - 28.50"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11402, value_down = 11, cockpit_device_id = 1, name = _("BARO - 29.00"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11402, value_down = 12, cockpit_device_id = 1, name = _("BARO - 29.50"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11402, value_down = 13, cockpit_device_id = 1, name = _("BARO - 30.00"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11402, value_down = 14, cockpit_device_id = 1, name = _("BARO - 30.50"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11402, value_down = 15, cockpit_device_id = 1, name = _("BARO - 31.00"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11403, value_down = 1, cockpit_device_id = 1, name = _("SELECT (what SET changes) - step up"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11403, value_down = 2, cockpit_device_id = 1, name = _("SELECT (what SET changes) - step down"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11403, value_down = 10, cockpit_device_id = 1, name = _("SELECT (what SET changes) - MACH"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11403, value_down = 11, cockpit_device_id = 1, name = _("SELECT (what SET changes) - A/S"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11403, value_down = 12, cockpit_device_id = 1, name = _("SELECT (what SET changes) - ALT"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11403, value_down = 13, cockpit_device_id = 1, name = _("SELECT (what SET changes) - RDR ALT"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11404, up = 11404, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("R/A TEST"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11405, up = 11405, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("HEADING - +1 deg, hold = fast"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11405, up = 11405, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("HEADING - -1 deg, hold = fast"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11405, value_down = 3, cockpit_device_id = 1, name = _("HEADING - PULL, current heading"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11405, value_down = 10, cockpit_device_id = 1, name = _("HEADING - 000"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11405, value_down = 11, cockpit_device_id = 1, name = _("HEADING - 030"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11405, value_down = 12, cockpit_device_id = 1, name = _("HEADING - 060"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11405, value_down = 13, cockpit_device_id = 1, name = _("HEADING - 090"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11405, value_down = 14, cockpit_device_id = 1, name = _("HEADING - 120"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11405, value_down = 15, cockpit_device_id = 1, name = _("HEADING - 150"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11405, value_down = 16, cockpit_device_id = 1, name = _("HEADING - 180"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11405, value_down = 17, cockpit_device_id = 1, name = _("HEADING - 210"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11405, value_down = 18, cockpit_device_id = 1, name = _("HEADING - 240"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11405, value_down = 19, cockpit_device_id = 1, name = _("HEADING - 270"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11405, value_down = 20, cockpit_device_id = 1, name = _("HEADING - 300"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11405, value_down = 21, cockpit_device_id = 1, name = _("HEADING - 330"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11406, up = 11406, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("COURSE - +1 deg, hold = fast"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11406, up = 11406, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("COURSE - -1 deg, hold = fast"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11406, value_down = 3, cockpit_device_id = 1, name = _("COURSE - PULL, current course"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11406, value_down = 10, cockpit_device_id = 1, name = _("COURSE - 000"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11406, value_down = 11, cockpit_device_id = 1, name = _("COURSE - 030"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11406, value_down = 12, cockpit_device_id = 1, name = _("COURSE - 060"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11406, value_down = 13, cockpit_device_id = 1, name = _("COURSE - 090"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11406, value_down = 14, cockpit_device_id = 1, name = _("COURSE - 120"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11406, value_down = 15, cockpit_device_id = 1, name = _("COURSE - 150"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11406, value_down = 16, cockpit_device_id = 1, name = _("COURSE - 180"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11406, value_down = 17, cockpit_device_id = 1, name = _("COURSE - 210"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11406, value_down = 18, cockpit_device_id = 1, name = _("COURSE - 240"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11406, value_down = 19, cockpit_device_id = 1, name = _("COURSE - 270"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11406, value_down = 20, cockpit_device_id = 1, name = _("COURSE - 300"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11406, value_down = 21, cockpit_device_id = 1, name = _("COURSE - 330"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11407, up = 11407, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("STATION POWER"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11408, value_down = 1, cockpit_device_id = 1, name = _("FLT DIR MODE - step up"), category = _("Flight Director") }
n[#n + 1] = { down = 11408, value_down = 2, cockpit_device_id = 1, name = _("FLT DIR MODE - step down"), category = _("Flight Director") }
n[#n + 1] = { down = 11408, value_down = 10, cockpit_device_id = 1, name = _("FLT DIR MODE - OFF"), category = _("Flight Director") }
n[#n + 1] = { down = 11408, value_down = 11, cockpit_device_id = 1, name = _("FLT DIR MODE - MAN HDG"), category = _("Flight Director") }
n[#n + 1] = { down = 11408, value_down = 12, cockpit_device_id = 1, name = _("FLT DIR MODE - NAV"), category = _("Flight Director") }
n[#n + 1] = { down = 11408, value_down = 13, cockpit_device_id = 1, name = _("FLT DIR MODE - TKR RNDVS"), category = _("Flight Director") }
n[#n + 1] = { down = 11408, value_down = 14, cockpit_device_id = 1, name = _("FLT DIR MODE - ILS"), category = _("Flight Director") }
n[#n + 1] = { down = 11408, value_down = 15, cockpit_device_id = 1, name = _("FLT DIR MODE - TACAN"), category = _("Flight Director") }
n[#n + 1] = { down = 11408, value_down = 16, cockpit_device_id = 1, name = _("FLT DIR MODE - AILA"), category = _("Flight Director") }
n[#n + 1] = { down = 11408, value_down = 17, cockpit_device_id = 1, name = _("FLT DIR MODE - ILS BC"), category = _("Flight Director") }
n[#n + 1] = { down = 11409, value_down = 1, cockpit_device_id = 1, name = _("PITCH STEER - step up"), category = _("Flight Director") }
n[#n + 1] = { down = 11409, value_down = 2, cockpit_device_id = 1, name = _("PITCH STEER - step down"), category = _("Flight Director") }
n[#n + 1] = { down = 11409, value_down = 10, cockpit_device_id = 1, name = _("PITCH STEER - TER FLW"), category = _("Flight Director") }
n[#n + 1] = { down = 11409, value_down = 11, cockpit_device_id = 1, name = _("PITCH STEER - OFF"), category = _("Flight Director") }
n[#n + 1] = { down = 11409, value_down = 12, cockpit_device_id = 1, name = _("PITCH STEER - PRES ALT"), category = _("Flight Director") }
n[#n + 1] = { down = 11420, value_down = 3, cockpit_device_id = 1, name = _("STBY ADI cage - toggle"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11420, value_down = 10, cockpit_device_id = 1, name = _("STBY ADI cage - FREE"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11420, value_down = 11, cockpit_device_id = 1, name = _("STBY ADI cage - CAGED"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11421, up = 11421, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("STBY ALTM setting - +.01, hold = fast"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11421, up = 11421, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("STBY ALTM setting - -.01, hold = fast"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11421, value_down = 10, cockpit_device_id = 1, name = _("STBY ALTM setting - 28.00"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11421, value_down = 11, cockpit_device_id = 1, name = _("STBY ALTM setting - 28.50"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11421, value_down = 12, cockpit_device_id = 1, name = _("STBY ALTM setting - 29.00"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11421, value_down = 13, cockpit_device_id = 1, name = _("STBY ALTM setting - 29.50"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11421, value_down = 14, cockpit_device_id = 1, name = _("STBY ALTM setting - 29.92"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11421, value_down = 15, cockpit_device_id = 1, name = _("STBY ALTM setting - 30.00"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11421, value_down = 16, cockpit_device_id = 1, name = _("STBY ALTM setting - 30.50"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11421, value_down = 17, cockpit_device_id = 1, name = _("STBY ALTM setting - 31.00"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11422, value_down = 1, cockpit_device_id = 1, name = _("GS TAS SEL - step up"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11422, value_down = 2, cockpit_device_id = 1, name = _("GS TAS SEL - step down"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11422, value_down = 10, cockpit_device_id = 1, name = _("GS TAS SEL - OFF"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11422, value_down = 11, cockpit_device_id = 1, name = _("GS TAS SEL - TAS"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11422, value_down = 12, cockpit_device_id = 1, name = _("GS TAS SEL - GS"), category = _("Standby Instruments") }
n[#n + 1] = { down = 11423, up = 11423, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("FIRE L OWF"), category = _("Fire Protection") }
n[#n + 1] = { down = 11424, up = 11424, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("FIRE R OWF"), category = _("Fire Protection") }
n[#n + 1] = { down = 11425, up = 11425, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("FIRE L APU"), category = _("Fire Protection") }
n[#n + 1] = { down = 11426, up = 11426, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("FIRE ENG 1"), category = _("Fire Protection") }
n[#n + 1] = { down = 11427, up = 11427, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("FIRE ENG 2"), category = _("Fire Protection") }
n[#n + 1] = { down = 11428, up = 11428, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("FIRE ENG 3"), category = _("Fire Protection") }
n[#n + 1] = { down = 11429, up = 11429, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("FIRE ENG 4"), category = _("Fire Protection") }
n[#n + 1] = { down = 11430, up = 11430, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("FIRE R APU"), category = _("Fire Protection") }
n[#n + 1] = { down = 11431, value_down = 1, cockpit_device_id = 1, name = _("FIRE L AGENT DISCH - step up"), category = _("Fire Protection") }
n[#n + 1] = { down = 11431, value_down = 2, cockpit_device_id = 1, name = _("FIRE L AGENT DISCH - step down"), category = _("Fire Protection") }
n[#n + 1] = { down = 11431, value_down = 10, cockpit_device_id = 1, name = _("FIRE L AGENT DISCH - RESERVE"), category = _("Fire Protection") }
n[#n + 1] = { down = 11431, value_down = 11, cockpit_device_id = 1, name = _("FIRE L AGENT DISCH - center"), category = _("Fire Protection") }
n[#n + 1] = { down = 11431, value_down = 12, cockpit_device_id = 1, name = _("FIRE L AGENT DISCH - MAIN"), category = _("Fire Protection") }
n[#n + 1] = { down = 11432, value_down = 1, cockpit_device_id = 1, name = _("FIRE R AGENT DISCH - step up"), category = _("Fire Protection") }
n[#n + 1] = { down = 11432, value_down = 2, cockpit_device_id = 1, name = _("FIRE R AGENT DISCH - step down"), category = _("Fire Protection") }
n[#n + 1] = { down = 11432, value_down = 10, cockpit_device_id = 1, name = _("FIRE R AGENT DISCH - RESERVE"), category = _("Fire Protection") }
n[#n + 1] = { down = 11432, value_down = 11, cockpit_device_id = 1, name = _("FIRE R AGENT DISCH - center"), category = _("Fire Protection") }
n[#n + 1] = { down = 11432, value_down = 12, cockpit_device_id = 1, name = _("FIRE R AGENT DISCH - MAIN"), category = _("Fire Protection") }
n[#n + 1] = { down = 11433, value_down = 3, cockpit_device_id = 1, name = _("FIRE ANN DIM - toggle"), category = _("Fire Protection") }
n[#n + 1] = { down = 11433, value_down = 10, cockpit_device_id = 1, name = _("FIRE ANN DIM - BRT"), category = _("Fire Protection") }
n[#n + 1] = { down = 11433, value_down = 11, cockpit_device_id = 1, name = _("FIRE ANN DIM - DIM"), category = _("Fire Protection") }
n[#n + 1] = { down = 11434, up = 11434, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("FIRE PUSH TO TEST"), category = _("Fire Protection") }
n[#n + 1] = { down = 11435, value_down = 1, cockpit_device_id = 1, name = _("FCGMS MODE - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11435, value_down = 2, cockpit_device_id = 1, name = _("FCGMS MODE - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11435, value_down = 10, cockpit_device_id = 1, name = _("FCGMS MODE - SET"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11435, value_down = 11, cockpit_device_id = 1, name = _("FCGMS MODE - NORM"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11435, value_down = 12, cockpit_device_id = 1, name = _("FCGMS MODE - OPT CRUISE"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11436, value_down = 1, cockpit_device_id = 1, name = _("FCGMS SYS - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11436, value_down = 2, cockpit_device_id = 1, name = _("FCGMS SYS - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11436, value_down = 10, cockpit_device_id = 1, name = _("FCGMS SYS - 2"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11436, value_down = 11, cockpit_device_id = 1, name = _("FCGMS SYS - NORM"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11436, value_down = 12, cockpit_device_id = 1, name = _("FCGMS SYS - 1"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11437, up = 11437, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CG SET - +1 %, hold = fast"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11437, up = 11437, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("CG SET - -1 %, hold = fast"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11437, value_down = 10, cockpit_device_id = 1, name = _("CG SET - 10 %"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11437, value_down = 11, cockpit_device_id = 1, name = _("CG SET - 20 %"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11437, value_down = 12, cockpit_device_id = 1, name = _("CG SET - 30 %"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11437, value_down = 13, cockpit_device_id = 1, name = _("CG SET - 40 %"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11437, value_down = 14, cockpit_device_id = 1, name = _("CG SET - 50 %"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11437, value_down = 15, cockpit_device_id = 1, name = _("CG SET - 60 %"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11438, value_down = 1, cockpit_device_id = 1, name = _("LDG GR ALTER - step up"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11438, value_down = 2, cockpit_device_id = 1, name = _("LDG GR ALTER - step down"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11438, value_down = 10, cockpit_device_id = 1, name = _("LDG GR ALTER - DN"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11438, value_down = 11, cockpit_device_id = 1, name = _("LDG GR ALTER - NORM"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11438, value_down = 12, cockpit_device_id = 1, name = _("LDG GR ALTER - RESET"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11439, up = 11439, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DOORS CLOSE"), category = _("Weapon Bays & Stores") }
n[#n + 1] = { down = 11440, value_down = 3, cockpit_device_id = 1, name = _("PSP WEAPONS - toggle"), category = _("Weapon Bays & Stores") }
n[#n + 1] = { down = 11440, value_down = 10, cockpit_device_id = 1, name = _("PSP WEAPONS - SAFE"), category = _("Weapon Bays & Stores") }
n[#n + 1] = { down = 11440, value_down = 11, cockpit_device_id = 1, name = _("PSP WEAPONS - RELEASE"), category = _("Weapon Bays & Stores") }
n[#n + 1] = { down = 11443, value_down = 1, cockpit_device_id = 1, name = _("FILL 3 - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11443, value_down = 2, cockpit_device_id = 1, name = _("FILL 3 - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11443, value_down = 10, cockpit_device_id = 1, name = _("FILL 3 - CL"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11443, value_down = 11, cockpit_device_id = 1, name = _("FILL 3 - AUTO"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11443, value_down = 12, cockpit_device_id = 1, name = _("FILL 3 - OPEN"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11444, value_down = 1, cockpit_device_id = 1, name = _("FILL 2 - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11444, value_down = 2, cockpit_device_id = 1, name = _("FILL 2 - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11444, value_down = 10, cockpit_device_id = 1, name = _("FILL 2 - CL"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11444, value_down = 11, cockpit_device_id = 1, name = _("FILL 2 - AUTO"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11444, value_down = 12, cockpit_device_id = 1, name = _("FILL 2 - OPEN"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11445, value_down = 1, cockpit_device_id = 1, name = _("FILL L WG - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11445, value_down = 2, cockpit_device_id = 1, name = _("FILL L WG - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11445, value_down = 10, cockpit_device_id = 1, name = _("FILL L WG - CL"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11445, value_down = 11, cockpit_device_id = 1, name = _("FILL L WG - AUTO"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11445, value_down = 12, cockpit_device_id = 1, name = _("FILL L WG - OPEN"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11446, value_down = 1, cockpit_device_id = 1, name = _("FILL R WG - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11446, value_down = 2, cockpit_device_id = 1, name = _("FILL R WG - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11446, value_down = 10, cockpit_device_id = 1, name = _("FILL R WG - CL"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11446, value_down = 11, cockpit_device_id = 1, name = _("FILL R WG - AUTO"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11446, value_down = 12, cockpit_device_id = 1, name = _("FILL R WG - OPEN"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11447, value_down = 1, cockpit_device_id = 1, name = _("FILL 1 - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11447, value_down = 2, cockpit_device_id = 1, name = _("FILL 1 - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11447, value_down = 10, cockpit_device_id = 1, name = _("FILL 1 - CL"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11447, value_down = 11, cockpit_device_id = 1, name = _("FILL 1 - AUTO"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11447, value_down = 12, cockpit_device_id = 1, name = _("FILL 1 - OPEN"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11448, value_down = 1, cockpit_device_id = 1, name = _("FILL 4 - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11448, value_down = 2, cockpit_device_id = 1, name = _("FILL 4 - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11448, value_down = 10, cockpit_device_id = 1, name = _("FILL 4 - CL"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11448, value_down = 11, cockpit_device_id = 1, name = _("FILL 4 - AUTO"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11448, value_down = 12, cockpit_device_id = 1, name = _("FILL 4 - OPEN"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11449, value_down = 3, cockpit_device_id = 1, name = _("FILL L MAIN - toggle"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11449, value_down = 10, cockpit_device_id = 1, name = _("FILL L MAIN - CL"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11449, value_down = 11, cockpit_device_id = 1, name = _("FILL L MAIN - OPEN"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11450, value_down = 3, cockpit_device_id = 1, name = _("FILL R MAIN - toggle"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11450, value_down = 10, cockpit_device_id = 1, name = _("FILL R MAIN - CL"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11450, value_down = 11, cockpit_device_id = 1, name = _("FILL R MAIN - OPEN"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11451, value_down = 1, cockpit_device_id = 1, name = _("TRANS PUMP FUS 3 - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11451, value_down = 2, cockpit_device_id = 1, name = _("TRANS PUMP FUS 3 - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11451, value_down = 10, cockpit_device_id = 1, name = _("TRANS PUMP FUS 3 - OFF"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11451, value_down = 11, cockpit_device_id = 1, name = _("TRANS PUMP FUS 3 - AUTO"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11451, value_down = 12, cockpit_device_id = 1, name = _("TRANS PUMP FUS 3 - ON"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11452, value_down = 1, cockpit_device_id = 1, name = _("TRANS PUMP FUS 2 - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11452, value_down = 2, cockpit_device_id = 1, name = _("TRANS PUMP FUS 2 - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11452, value_down = 10, cockpit_device_id = 1, name = _("TRANS PUMP FUS 2 - OFF"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11452, value_down = 11, cockpit_device_id = 1, name = _("TRANS PUMP FUS 2 - AUTO"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11452, value_down = 12, cockpit_device_id = 1, name = _("TRANS PUMP FUS 2 - ON"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11453, value_down = 1, cockpit_device_id = 1, name = _("TRANS PUMP L WG - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11453, value_down = 2, cockpit_device_id = 1, name = _("TRANS PUMP L WG - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11453, value_down = 10, cockpit_device_id = 1, name = _("TRANS PUMP L WG - OFF"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11453, value_down = 11, cockpit_device_id = 1, name = _("TRANS PUMP L WG - AUTO"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11453, value_down = 12, cockpit_device_id = 1, name = _("TRANS PUMP L WG - ON"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11454, value_down = 1, cockpit_device_id = 1, name = _("TRANS PUMP R WG - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11454, value_down = 2, cockpit_device_id = 1, name = _("TRANS PUMP R WG - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11454, value_down = 10, cockpit_device_id = 1, name = _("TRANS PUMP R WG - OFF"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11454, value_down = 11, cockpit_device_id = 1, name = _("TRANS PUMP R WG - AUTO"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11454, value_down = 12, cockpit_device_id = 1, name = _("TRANS PUMP R WG - ON"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11455, value_down = 1, cockpit_device_id = 1, name = _("TRANS PUMP FUS 1 - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11455, value_down = 2, cockpit_device_id = 1, name = _("TRANS PUMP FUS 1 - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11455, value_down = 10, cockpit_device_id = 1, name = _("TRANS PUMP FUS 1 - OFF"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11455, value_down = 11, cockpit_device_id = 1, name = _("TRANS PUMP FUS 1 - AUTO"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11455, value_down = 12, cockpit_device_id = 1, name = _("TRANS PUMP FUS 1 - ON"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11456, value_down = 1, cockpit_device_id = 1, name = _("TRANS PUMP FUS 4 - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11456, value_down = 2, cockpit_device_id = 1, name = _("TRANS PUMP FUS 4 - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11456, value_down = 10, cockpit_device_id = 1, name = _("TRANS PUMP FUS 4 - OFF"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11456, value_down = 11, cockpit_device_id = 1, name = _("TRANS PUMP FUS 4 - AUTO"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11456, value_down = 12, cockpit_device_id = 1, name = _("TRANS PUMP FUS 4 - ON"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11457, value_down = 3, cockpit_device_id = 1, name = _("XFEED - toggle"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11457, value_down = 10, cockpit_device_id = 1, name = _("XFEED - CL"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11457, value_down = 11, cockpit_device_id = 1, name = _("XFEED - OPEN"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11458, value_down = 3, cockpit_device_id = 1, name = _("FUEL DUMP - toggle"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11458, value_down = 10, cockpit_device_id = 1, name = _("FUEL DUMP - OFF"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11458, value_down = 11, cockpit_device_id = 1, name = _("FUEL DUMP - ON"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11459, value_down = 3, cockpit_device_id = 1, name = _("FUEL DUMP GUARD - toggle"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11459, value_down = 10, cockpit_device_id = 1, name = _("FUEL DUMP GUARD - CLOSED"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11459, value_down = 11, cockpit_device_id = 1, name = _("FUEL DUMP GUARD - OPEN"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11460, value_down = 1, cockpit_device_id = 1, name = _("FUEL CG TEST - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11460, value_down = 2, cockpit_device_id = 1, name = _("FUEL CG TEST - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11460, value_down = 10, cockpit_device_id = 1, name = _("FUEL CG TEST - LOW"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11460, value_down = 11, cockpit_device_id = 1, name = _("FUEL CG TEST - center"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11460, value_down = 12, cockpit_device_id = 1, name = _("FUEL CG TEST - HIGH"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11461, value_down = 1, cockpit_device_id = 1, name = _("BLST TK ISLN - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11461, value_down = 2, cockpit_device_id = 1, name = _("BLST TK ISLN - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11461, value_down = 10, cockpit_device_id = 1, name = _("BLST TK ISLN - CL"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11461, value_down = 11, cockpit_device_id = 1, name = _("BLST TK ISLN - AUTO"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11461, value_down = 12, cockpit_device_id = 1, name = _("BLST TK ISLN - OPEN"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11462, up = 11462, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SEQ INIT"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11465, value_down = 1, cockpit_device_id = 1, name = _("SEL TK - step up"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11465, value_down = 2, cockpit_device_id = 1, name = _("SEL TK - step down"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11465, value_down = 10, cockpit_device_id = 1, name = _("SEL TK - ST BAY"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11465, value_down = 11, cockpit_device_id = 1, name = _("SEL TK - FWD & INTMD"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11465, value_down = 12, cockpit_device_id = 1, name = _("SEL TK - FUS 2 & 3"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11465, value_down = 13, cockpit_device_id = 1, name = _("SEL TK - WG"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11465, value_down = 14, cockpit_device_id = 1, name = _("SEL TK - FUS 1 & 4"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11465, value_down = 15, cockpit_device_id = 1, name = _("SEL TK - MAIN"), category = _("Fuel & CG") }
n[#n + 1] = { down = 11469, value_down = 3, cockpit_device_id = 1, name = _("TER FLW - toggle"), category = _("Terrain Following") }
n[#n + 1] = { down = 11469, value_down = 10, cockpit_device_id = 1, name = _("TER FLW - OFF"), category = _("Terrain Following") }
n[#n + 1] = { down = 11469, value_down = 11, cockpit_device_id = 1, name = _("TER FLW - ON"), category = _("Terrain Following") }
n[#n + 1] = { down = 11470, value_down = 1, cockpit_device_id = 1, name = _("SET CLR - step up"), category = _("Terrain Following") }
n[#n + 1] = { down = 11470, value_down = 2, cockpit_device_id = 1, name = _("SET CLR - step down"), category = _("Terrain Following") }
n[#n + 1] = { down = 11470, value_down = 10, cockpit_device_id = 1, name = _("SET CLR - A"), category = _("Terrain Following") }
n[#n + 1] = { down = 11470, value_down = 11, cockpit_device_id = 1, name = _("SET CLR - B"), category = _("Terrain Following") }
n[#n + 1] = { down = 11470, value_down = 12, cockpit_device_id = 1, name = _("SET CLR - C"), category = _("Terrain Following") }
n[#n + 1] = { down = 11470, value_down = 13, cockpit_device_id = 1, name = _("SET CLR - D"), category = _("Terrain Following") }
n[#n + 1] = { down = 11470, value_down = 14, cockpit_device_id = 1, name = _("SET CLR - E"), category = _("Terrain Following") }
n[#n + 1] = { down = 11470, value_down = 15, cockpit_device_id = 1, name = _("SET CLR - F"), category = _("Terrain Following") }
n[#n + 1] = { down = 11470, value_down = 16, cockpit_device_id = 1, name = _("SET CLR - G"), category = _("Terrain Following") }
n[#n + 1] = { down = 11470, value_down = 17, cockpit_device_id = 1, name = _("SET CLR - H"), category = _("Terrain Following") }
n[#n + 1] = { down = 11470, value_down = 18, cockpit_device_id = 1, name = _("SET CLR - I"), category = _("Terrain Following") }
n[#n + 1] = { down = 11470, value_down = 19, cockpit_device_id = 1, name = _("SET CLR - J"), category = _("Terrain Following") }
n[#n + 1] = { down = 11470, value_down = 20, cockpit_device_id = 1, name = _("SET CLR - K"), category = _("Terrain Following") }
n[#n + 1] = { down = 11471, value_down = 3, cockpit_device_id = 1, name = _("PRTY - toggle"), category = _("Terrain Following") }
n[#n + 1] = { down = 11471, value_down = 10, cockpit_device_id = 1, name = _("PRTY - MAP"), category = _("Terrain Following") }
n[#n + 1] = { down = 11471, value_down = 11, cockpit_device_id = 1, name = _("PRTY - TER FLW"), category = _("Terrain Following") }
n[#n + 1] = { down = 11472, value_down = 1, cockpit_device_id = 1, name = _("RIDE - step up"), category = _("Terrain Following") }
n[#n + 1] = { down = 11472, value_down = 2, cockpit_device_id = 1, name = _("RIDE - step down"), category = _("Terrain Following") }
n[#n + 1] = { down = 11472, value_down = 10, cockpit_device_id = 1, name = _("RIDE - S"), category = _("Terrain Following") }
n[#n + 1] = { down = 11472, value_down = 11, cockpit_device_id = 1, name = _("RIDE - M"), category = _("Terrain Following") }
n[#n + 1] = { down = 11472, value_down = 12, cockpit_device_id = 1, name = _("RIDE - H"), category = _("Terrain Following") }
n[#n + 1] = { down = 11473, up = 11473, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TER TEST"), category = _("Terrain Following") }
n[#n + 1] = { down = 11475, value_down = 3, cockpit_device_id = 1, name = _("TER AVD - toggle"), category = _("Terrain Following") }
n[#n + 1] = { down = 11475, value_down = 10, cockpit_device_id = 1, name = _("TER AVD - OFF"), category = _("Terrain Following") }
n[#n + 1] = { down = 11475, value_down = 11, cockpit_device_id = 1, name = _("TER AVD - ON"), category = _("Terrain Following") }
n[#n + 1] = { down = 11476, value_down = 1, cockpit_device_id = 1, name = _("RNG - step up"), category = _("Terrain Following") }
n[#n + 1] = { down = 11476, value_down = 2, cockpit_device_id = 1, name = _("RNG - step down"), category = _("Terrain Following") }
n[#n + 1] = { down = 11476, value_down = 10, cockpit_device_id = 1, name = _("RNG - 2.5"), category = _("Terrain Following") }
n[#n + 1] = { down = 11476, value_down = 11, cockpit_device_id = 1, name = _("RNG - 5"), category = _("Terrain Following") }
n[#n + 1] = { down = 11476, value_down = 12, cockpit_device_id = 1, name = _("RNG - 10"), category = _("Terrain Following") }
n[#n + 1] = { down = 11477, value_down = 1, cockpit_device_id = 1, name = _("CLR PLN - step up"), category = _("Terrain Following") }
n[#n + 1] = { down = 11477, value_down = 2, cockpit_device_id = 1, name = _("CLR PLN - step down"), category = _("Terrain Following") }
n[#n + 1] = { down = 11477, value_down = 10, cockpit_device_id = 1, name = _("CLR PLN - 0"), category = _("Terrain Following") }
n[#n + 1] = { down = 11477, value_down = 11, cockpit_device_id = 1, name = _("CLR PLN - 100"), category = _("Terrain Following") }
n[#n + 1] = { down = 11477, value_down = 12, cockpit_device_id = 1, name = _("CLR PLN - 200"), category = _("Terrain Following") }
n[#n + 1] = { down = 11477, value_down = 13, cockpit_device_id = 1, name = _("CLR PLN - 250"), category = _("Terrain Following") }
n[#n + 1] = { down = 11477, value_down = 14, cockpit_device_id = 1, name = _("CLR PLN - 300"), category = _("Terrain Following") }
n[#n + 1] = { down = 11477, value_down = 15, cockpit_device_id = 1, name = _("CLR PLN - 400"), category = _("Terrain Following") }
n[#n + 1] = { down = 11477, value_down = 16, cockpit_device_id = 1, name = _("CLR PLN - 500"), category = _("Terrain Following") }
n[#n + 1] = { down = 11477, value_down = 17, cockpit_device_id = 1, name = _("CLR PLN - 600"), category = _("Terrain Following") }
n[#n + 1] = { down = 11477, value_down = 18, cockpit_device_id = 1, name = _("CLR PLN - 700"), category = _("Terrain Following") }
n[#n + 1] = { down = 11477, value_down = 19, cockpit_device_id = 1, name = _("CLR PLN - 800"), category = _("Terrain Following") }
n[#n + 1] = { down = 11477, value_down = 20, cockpit_device_id = 1, name = _("CLR PLN - 1000"), category = _("Terrain Following") }
n[#n + 1] = { down = 11478, up = 11478, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ILS FREQ left knob - step up, hold = fast"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11478, up = 11478, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("ILS FREQ left knob - step down, hold = fast"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11478, value_down = 10, cockpit_device_id = 1, name = _("ILS FREQ left knob - 108"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11478, value_down = 11, cockpit_device_id = 1, name = _("ILS FREQ left knob - 109"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11478, value_down = 12, cockpit_device_id = 1, name = _("ILS FREQ left knob - 110"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11478, value_down = 13, cockpit_device_id = 1, name = _("ILS FREQ left knob - 111"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11478, value_down = 14, cockpit_device_id = 1, name = _("ILS FREQ left knob - 112"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11478, value_down = 15, cockpit_device_id = 1, name = _("ILS FREQ left knob - 113"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11478, value_down = 16, cockpit_device_id = 1, name = _("ILS FREQ left knob - 114"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11478, value_down = 17, cockpit_device_id = 1, name = _("ILS FREQ left knob - 115"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11478, value_down = 18, cockpit_device_id = 1, name = _("ILS FREQ left knob - 116"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11478, value_down = 19, cockpit_device_id = 1, name = _("ILS FREQ left knob - 117"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, up = 11479, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ILS FREQ right knob - step up, hold = fast"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, up = 11479, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("ILS FREQ right knob - step down, hold = fast"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 10, cockpit_device_id = 1, name = _("ILS FREQ right knob - .00"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 11, cockpit_device_id = 1, name = _("ILS FREQ right knob - .05"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 12, cockpit_device_id = 1, name = _("ILS FREQ right knob - .10"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 13, cockpit_device_id = 1, name = _("ILS FREQ right knob - .15"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 14, cockpit_device_id = 1, name = _("ILS FREQ right knob - .20"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 15, cockpit_device_id = 1, name = _("ILS FREQ right knob - .25"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 16, cockpit_device_id = 1, name = _("ILS FREQ right knob - .30"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 17, cockpit_device_id = 1, name = _("ILS FREQ right knob - .35"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 18, cockpit_device_id = 1, name = _("ILS FREQ right knob - .40"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 19, cockpit_device_id = 1, name = _("ILS FREQ right knob - .45"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 20, cockpit_device_id = 1, name = _("ILS FREQ right knob - .50"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 21, cockpit_device_id = 1, name = _("ILS FREQ right knob - .55"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 22, cockpit_device_id = 1, name = _("ILS FREQ right knob - .60"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 23, cockpit_device_id = 1, name = _("ILS FREQ right knob - .65"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 24, cockpit_device_id = 1, name = _("ILS FREQ right knob - .70"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 25, cockpit_device_id = 1, name = _("ILS FREQ right knob - .75"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 26, cockpit_device_id = 1, name = _("ILS FREQ right knob - .80"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 27, cockpit_device_id = 1, name = _("ILS FREQ right knob - .85"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 28, cockpit_device_id = 1, name = _("ILS FREQ right knob - .90"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11479, value_down = 29, cockpit_device_id = 1, name = _("ILS FREQ right knob - .95"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11480, up = 11480, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("RAD ALT TEST"), category = _("Terrain Following") }
n[#n + 1] = { down = 11481, value_down = 1, cockpit_device_id = 1, name = _("RAD ALT CHAN - step up"), category = _("Terrain Following") }
n[#n + 1] = { down = 11481, value_down = 2, cockpit_device_id = 1, name = _("RAD ALT CHAN - step down"), category = _("Terrain Following") }
n[#n + 1] = { down = 11481, value_down = 10, cockpit_device_id = 1, name = _("RAD ALT CHAN - OFF"), category = _("Terrain Following") }
n[#n + 1] = { down = 11481, value_down = 11, cockpit_device_id = 1, name = _("RAD ALT CHAN - 1"), category = _("Terrain Following") }
n[#n + 1] = { down = 11481, value_down = 12, cockpit_device_id = 1, name = _("RAD ALT CHAN - AUTO"), category = _("Terrain Following") }
n[#n + 1] = { down = 11481, value_down = 13, cockpit_device_id = 1, name = _("RAD ALT CHAN - 2"), category = _("Terrain Following") }
n[#n + 1] = { down = 11482, value_down = 3, cockpit_device_id = 1, name = _("AUTO LTDN - toggle"), category = _("Terrain Following") }
n[#n + 1] = { down = 11482, value_down = 10, cockpit_device_id = 1, name = _("AUTO LTDN - OFF"), category = _("Terrain Following") }
n[#n + 1] = { down = 11482, value_down = 11, cockpit_device_id = 1, name = _("AUTO LTDN - ENBL"), category = _("Terrain Following") }
n[#n + 1] = { down = 11483, value_down = 1, cockpit_device_id = 1, name = _("IFF CODE - step up"), category = _("IFF") }
n[#n + 1] = { down = 11483, value_down = 2, cockpit_device_id = 1, name = _("IFF CODE - step down"), category = _("IFF") }
n[#n + 1] = { down = 11483, value_down = 10, cockpit_device_id = 1, name = _("IFF CODE - ZERO"), category = _("IFF") }
n[#n + 1] = { down = 11483, value_down = 11, cockpit_device_id = 1, name = _("IFF CODE - A"), category = _("IFF") }
n[#n + 1] = { down = 11483, value_down = 12, cockpit_device_id = 1, name = _("IFF CODE - B"), category = _("IFF") }
n[#n + 1] = { down = 11483, value_down = 13, cockpit_device_id = 1, name = _("IFF CODE - HOLD"), category = _("IFF") }
n[#n + 1] = { down = 11485, up = 11485, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("IFF TEST"), category = _("IFF") }
n[#n + 1] = { down = 11486, value_down = 1, cockpit_device_id = 1, name = _("IFF MASTER - step up"), category = _("IFF") }
n[#n + 1] = { down = 11486, value_down = 2, cockpit_device_id = 1, name = _("IFF MASTER - step down"), category = _("IFF") }
n[#n + 1] = { down = 11486, value_down = 10, cockpit_device_id = 1, name = _("IFF MASTER - OFF"), category = _("IFF") }
n[#n + 1] = { down = 11486, value_down = 11, cockpit_device_id = 1, name = _("IFF MASTER - STBY"), category = _("IFF") }
n[#n + 1] = { down = 11486, value_down = 12, cockpit_device_id = 1, name = _("IFF MASTER - LOW"), category = _("IFF") }
n[#n + 1] = { down = 11486, value_down = 13, cockpit_device_id = 1, name = _("IFF MASTER - NORM"), category = _("IFF") }
n[#n + 1] = { down = 11486, value_down = 14, cockpit_device_id = 1, name = _("IFF MASTER - EMER"), category = _("IFF") }
n[#n + 1] = { down = 11488, value_down = 1, cockpit_device_id = 1, name = _("IFF M1 - step up"), category = _("IFF") }
n[#n + 1] = { down = 11488, value_down = 2, cockpit_device_id = 1, name = _("IFF M1 - step down"), category = _("IFF") }
n[#n + 1] = { down = 11488, value_down = 10, cockpit_device_id = 1, name = _("IFF M1 - OUT"), category = _("IFF") }
n[#n + 1] = { down = 11488, value_down = 11, cockpit_device_id = 1, name = _("IFF M1 - ON"), category = _("IFF") }
n[#n + 1] = { down = 11488, value_down = 12, cockpit_device_id = 1, name = _("IFF M1 - TEST"), category = _("IFF") }
n[#n + 1] = { down = 11489, value_down = 1, cockpit_device_id = 1, name = _("IFF M2 - step up"), category = _("IFF") }
n[#n + 1] = { down = 11489, value_down = 2, cockpit_device_id = 1, name = _("IFF M2 - step down"), category = _("IFF") }
n[#n + 1] = { down = 11489, value_down = 10, cockpit_device_id = 1, name = _("IFF M2 - OUT"), category = _("IFF") }
n[#n + 1] = { down = 11489, value_down = 11, cockpit_device_id = 1, name = _("IFF M2 - ON"), category = _("IFF") }
n[#n + 1] = { down = 11489, value_down = 12, cockpit_device_id = 1, name = _("IFF M2 - TEST"), category = _("IFF") }
n[#n + 1] = { down = 11490, value_down = 1, cockpit_device_id = 1, name = _("IFF M3A - step up"), category = _("IFF") }
n[#n + 1] = { down = 11490, value_down = 2, cockpit_device_id = 1, name = _("IFF M3A - step down"), category = _("IFF") }
n[#n + 1] = { down = 11490, value_down = 10, cockpit_device_id = 1, name = _("IFF M3A - OUT"), category = _("IFF") }
n[#n + 1] = { down = 11490, value_down = 11, cockpit_device_id = 1, name = _("IFF M3A - ON"), category = _("IFF") }
n[#n + 1] = { down = 11490, value_down = 12, cockpit_device_id = 1, name = _("IFF M3A - TEST"), category = _("IFF") }
n[#n + 1] = { down = 11491, value_down = 1, cockpit_device_id = 1, name = _("IFF MC - step up"), category = _("IFF") }
n[#n + 1] = { down = 11491, value_down = 2, cockpit_device_id = 1, name = _("IFF MC - step down"), category = _("IFF") }
n[#n + 1] = { down = 11491, value_down = 10, cockpit_device_id = 1, name = _("IFF MC - OUT"), category = _("IFF") }
n[#n + 1] = { down = 11491, value_down = 11, cockpit_device_id = 1, name = _("IFF MC - ON"), category = _("IFF") }
n[#n + 1] = { down = 11491, value_down = 12, cockpit_device_id = 1, name = _("IFF MC - TEST"), category = _("IFF") }
n[#n + 1] = { down = 11493, value_down = 1, cockpit_device_id = 1, name = _("IDENT - step up"), category = _("IFF") }
n[#n + 1] = { down = 11493, value_down = 2, cockpit_device_id = 1, name = _("IDENT - step down"), category = _("IFF") }
n[#n + 1] = { down = 11493, value_down = 10, cockpit_device_id = 1, name = _("IDENT - MIC"), category = _("IFF") }
n[#n + 1] = { down = 11493, value_down = 11, cockpit_device_id = 1, name = _("IDENT - OUT"), category = _("IFF") }
n[#n + 1] = { down = 11493, value_down = 12, cockpit_device_id = 1, name = _("IDENT - IDENT"), category = _("IFF") }
n[#n + 1] = { down = 11494, up = 11494, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MODE 1 digit 1 - step up, hold = fast"), category = _("IFF") }
n[#n + 1] = { down = 11494, up = 11494, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("MODE 1 digit 1 - step down, hold = fast"), category = _("IFF") }
n[#n + 1] = { down = 11494, value_down = 10, cockpit_device_id = 1, name = _("MODE 1 digit 1 - 0"), category = _("IFF") }
n[#n + 1] = { down = 11494, value_down = 11, cockpit_device_id = 1, name = _("MODE 1 digit 1 - 1"), category = _("IFF") }
n[#n + 1] = { down = 11494, value_down = 12, cockpit_device_id = 1, name = _("MODE 1 digit 1 - 2"), category = _("IFF") }
n[#n + 1] = { down = 11494, value_down = 13, cockpit_device_id = 1, name = _("MODE 1 digit 1 - 3"), category = _("IFF") }
n[#n + 1] = { down = 11494, value_down = 14, cockpit_device_id = 1, name = _("MODE 1 digit 1 - 4"), category = _("IFF") }
n[#n + 1] = { down = 11494, value_down = 15, cockpit_device_id = 1, name = _("MODE 1 digit 1 - 5"), category = _("IFF") }
n[#n + 1] = { down = 11494, value_down = 16, cockpit_device_id = 1, name = _("MODE 1 digit 1 - 6"), category = _("IFF") }
n[#n + 1] = { down = 11494, value_down = 17, cockpit_device_id = 1, name = _("MODE 1 digit 1 - 7"), category = _("IFF") }
n[#n + 1] = { down = 11495, up = 11495, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MODE 1 digit 2 - step up, hold = fast"), category = _("IFF") }
n[#n + 1] = { down = 11495, up = 11495, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("MODE 1 digit 2 - step down, hold = fast"), category = _("IFF") }
n[#n + 1] = { down = 11495, value_down = 10, cockpit_device_id = 1, name = _("MODE 1 digit 2 - 0"), category = _("IFF") }
n[#n + 1] = { down = 11495, value_down = 11, cockpit_device_id = 1, name = _("MODE 1 digit 2 - 1"), category = _("IFF") }
n[#n + 1] = { down = 11495, value_down = 12, cockpit_device_id = 1, name = _("MODE 1 digit 2 - 2"), category = _("IFF") }
n[#n + 1] = { down = 11495, value_down = 13, cockpit_device_id = 1, name = _("MODE 1 digit 2 - 3"), category = _("IFF") }
n[#n + 1] = { down = 11495, value_down = 14, cockpit_device_id = 1, name = _("MODE 1 digit 2 - 4"), category = _("IFF") }
n[#n + 1] = { down = 11495, value_down = 15, cockpit_device_id = 1, name = _("MODE 1 digit 2 - 5"), category = _("IFF") }
n[#n + 1] = { down = 11495, value_down = 16, cockpit_device_id = 1, name = _("MODE 1 digit 2 - 6"), category = _("IFF") }
n[#n + 1] = { down = 11495, value_down = 17, cockpit_device_id = 1, name = _("MODE 1 digit 2 - 7"), category = _("IFF") }
n[#n + 1] = { down = 11496, up = 11496, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MODE 3/A digit 1 - step up, hold = fast"), category = _("IFF") }
n[#n + 1] = { down = 11496, up = 11496, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("MODE 3/A digit 1 - step down, hold = fast"), category = _("IFF") }
n[#n + 1] = { down = 11496, value_down = 10, cockpit_device_id = 1, name = _("MODE 3/A digit 1 - 0"), category = _("IFF") }
n[#n + 1] = { down = 11496, value_down = 11, cockpit_device_id = 1, name = _("MODE 3/A digit 1 - 1"), category = _("IFF") }
n[#n + 1] = { down = 11496, value_down = 12, cockpit_device_id = 1, name = _("MODE 3/A digit 1 - 2"), category = _("IFF") }
n[#n + 1] = { down = 11496, value_down = 13, cockpit_device_id = 1, name = _("MODE 3/A digit 1 - 3"), category = _("IFF") }
n[#n + 1] = { down = 11496, value_down = 14, cockpit_device_id = 1, name = _("MODE 3/A digit 1 - 4"), category = _("IFF") }
n[#n + 1] = { down = 11496, value_down = 15, cockpit_device_id = 1, name = _("MODE 3/A digit 1 - 5"), category = _("IFF") }
n[#n + 1] = { down = 11496, value_down = 16, cockpit_device_id = 1, name = _("MODE 3/A digit 1 - 6"), category = _("IFF") }
n[#n + 1] = { down = 11496, value_down = 17, cockpit_device_id = 1, name = _("MODE 3/A digit 1 - 7"), category = _("IFF") }
n[#n + 1] = { down = 11497, up = 11497, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MODE 3/A digit 2 - step up, hold = fast"), category = _("IFF") }
n[#n + 1] = { down = 11497, up = 11497, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("MODE 3/A digit 2 - step down, hold = fast"), category = _("IFF") }
n[#n + 1] = { down = 11497, value_down = 10, cockpit_device_id = 1, name = _("MODE 3/A digit 2 - 0"), category = _("IFF") }
n[#n + 1] = { down = 11497, value_down = 11, cockpit_device_id = 1, name = _("MODE 3/A digit 2 - 1"), category = _("IFF") }
n[#n + 1] = { down = 11497, value_down = 12, cockpit_device_id = 1, name = _("MODE 3/A digit 2 - 2"), category = _("IFF") }
n[#n + 1] = { down = 11497, value_down = 13, cockpit_device_id = 1, name = _("MODE 3/A digit 2 - 3"), category = _("IFF") }
n[#n + 1] = { down = 11497, value_down = 14, cockpit_device_id = 1, name = _("MODE 3/A digit 2 - 4"), category = _("IFF") }
n[#n + 1] = { down = 11497, value_down = 15, cockpit_device_id = 1, name = _("MODE 3/A digit 2 - 5"), category = _("IFF") }
n[#n + 1] = { down = 11497, value_down = 16, cockpit_device_id = 1, name = _("MODE 3/A digit 2 - 6"), category = _("IFF") }
n[#n + 1] = { down = 11497, value_down = 17, cockpit_device_id = 1, name = _("MODE 3/A digit 2 - 7"), category = _("IFF") }
n[#n + 1] = { down = 11498, up = 11498, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MODE 3/A digit 3 - step up, hold = fast"), category = _("IFF") }
n[#n + 1] = { down = 11498, up = 11498, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("MODE 3/A digit 3 - step down, hold = fast"), category = _("IFF") }
n[#n + 1] = { down = 11498, value_down = 10, cockpit_device_id = 1, name = _("MODE 3/A digit 3 - 0"), category = _("IFF") }
n[#n + 1] = { down = 11498, value_down = 11, cockpit_device_id = 1, name = _("MODE 3/A digit 3 - 1"), category = _("IFF") }
n[#n + 1] = { down = 11498, value_down = 12, cockpit_device_id = 1, name = _("MODE 3/A digit 3 - 2"), category = _("IFF") }
n[#n + 1] = { down = 11498, value_down = 13, cockpit_device_id = 1, name = _("MODE 3/A digit 3 - 3"), category = _("IFF") }
n[#n + 1] = { down = 11498, value_down = 14, cockpit_device_id = 1, name = _("MODE 3/A digit 3 - 4"), category = _("IFF") }
n[#n + 1] = { down = 11498, value_down = 15, cockpit_device_id = 1, name = _("MODE 3/A digit 3 - 5"), category = _("IFF") }
n[#n + 1] = { down = 11498, value_down = 16, cockpit_device_id = 1, name = _("MODE 3/A digit 3 - 6"), category = _("IFF") }
n[#n + 1] = { down = 11498, value_down = 17, cockpit_device_id = 1, name = _("MODE 3/A digit 3 - 7"), category = _("IFF") }
n[#n + 1] = { down = 11499, up = 11499, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("MODE 3/A digit 4 - step up, hold = fast"), category = _("IFF") }
n[#n + 1] = { down = 11499, up = 11499, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("MODE 3/A digit 4 - step down, hold = fast"), category = _("IFF") }
n[#n + 1] = { down = 11499, value_down = 10, cockpit_device_id = 1, name = _("MODE 3/A digit 4 - 0"), category = _("IFF") }
n[#n + 1] = { down = 11499, value_down = 11, cockpit_device_id = 1, name = _("MODE 3/A digit 4 - 1"), category = _("IFF") }
n[#n + 1] = { down = 11499, value_down = 12, cockpit_device_id = 1, name = _("MODE 3/A digit 4 - 2"), category = _("IFF") }
n[#n + 1] = { down = 11499, value_down = 13, cockpit_device_id = 1, name = _("MODE 3/A digit 4 - 3"), category = _("IFF") }
n[#n + 1] = { down = 11499, value_down = 14, cockpit_device_id = 1, name = _("MODE 3/A digit 4 - 4"), category = _("IFF") }
n[#n + 1] = { down = 11499, value_down = 15, cockpit_device_id = 1, name = _("MODE 3/A digit 4 - 5"), category = _("IFF") }
n[#n + 1] = { down = 11499, value_down = 16, cockpit_device_id = 1, name = _("MODE 3/A digit 4 - 6"), category = _("IFF") }
n[#n + 1] = { down = 11499, value_down = 17, cockpit_device_id = 1, name = _("MODE 3/A digit 4 - 7"), category = _("IFF") }
n[#n + 1] = { down = 11503, up = 11503, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TCN CHANNEL tens - step up, hold = fast"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11503, up = 11503, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("TCN CHANNEL tens - step down, hold = fast"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11503, value_down = 10, cockpit_device_id = 1, name = _("TCN CHANNEL tens - 00"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11503, value_down = 11, cockpit_device_id = 1, name = _("TCN CHANNEL tens - 10"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11503, value_down = 12, cockpit_device_id = 1, name = _("TCN CHANNEL tens - 20"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11503, value_down = 13, cockpit_device_id = 1, name = _("TCN CHANNEL tens - 30"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11503, value_down = 14, cockpit_device_id = 1, name = _("TCN CHANNEL tens - 40"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11503, value_down = 15, cockpit_device_id = 1, name = _("TCN CHANNEL tens - 50"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11503, value_down = 16, cockpit_device_id = 1, name = _("TCN CHANNEL tens - 60"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11503, value_down = 17, cockpit_device_id = 1, name = _("TCN CHANNEL tens - 70"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11503, value_down = 18, cockpit_device_id = 1, name = _("TCN CHANNEL tens - 80"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11503, value_down = 19, cockpit_device_id = 1, name = _("TCN CHANNEL tens - 90"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11504, up = 11504, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TCN TEST"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11506, up = 11506, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TCN CHANNEL units - step up, hold = fast"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11506, up = 11506, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("TCN CHANNEL units - step down, hold = fast"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11506, value_down = 10, cockpit_device_id = 1, name = _("TCN CHANNEL units - 0"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11506, value_down = 11, cockpit_device_id = 1, name = _("TCN CHANNEL units - 1"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11506, value_down = 12, cockpit_device_id = 1, name = _("TCN CHANNEL units - 2"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11506, value_down = 13, cockpit_device_id = 1, name = _("TCN CHANNEL units - 3"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11506, value_down = 14, cockpit_device_id = 1, name = _("TCN CHANNEL units - 4"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11506, value_down = 15, cockpit_device_id = 1, name = _("TCN CHANNEL units - 5"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11506, value_down = 16, cockpit_device_id = 1, name = _("TCN CHANNEL units - 6"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11506, value_down = 17, cockpit_device_id = 1, name = _("TCN CHANNEL units - 7"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11506, value_down = 18, cockpit_device_id = 1, name = _("TCN CHANNEL units - 8"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11506, value_down = 19, cockpit_device_id = 1, name = _("TCN CHANNEL units - 9"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11507, value_down = 1, cockpit_device_id = 1, name = _("TCN MODE - step up"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11507, value_down = 2, cockpit_device_id = 1, name = _("TCN MODE - step down"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11507, value_down = 10, cockpit_device_id = 1, name = _("TCN MODE - OFF"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11507, value_down = 11, cockpit_device_id = 1, name = _("TCN MODE - REC"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11507, value_down = 12, cockpit_device_id = 1, name = _("TCN MODE - T/R"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11507, value_down = 13, cockpit_device_id = 1, name = _("TCN MODE - A/A REC"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11507, value_down = 14, cockpit_device_id = 1, name = _("TCN MODE - A/A T/R"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11508, value_down = 1, cockpit_device_id = 1, name = _("ANTI SKID - step up"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11508, value_down = 2, cockpit_device_id = 1, name = _("ANTI SKID - step down"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11508, value_down = 10, cockpit_device_id = 1, name = _("ANTI SKID - OFF"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11508, value_down = 11, cockpit_device_id = 1, name = _("ANTI SKID - ON"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11508, value_down = 12, cockpit_device_id = 1, name = _("ANTI SKID - TEST"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11509, up = 11509, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PARKING BRAKE"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11510, value_down = 1, cockpit_device_id = 1, name = _("EMERG BRAKE - step up"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11510, value_down = 2, cockpit_device_id = 1, name = _("EMERG BRAKE - step down"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11510, value_down = 10, cockpit_device_id = 1, name = _("EMERG BRAKE - down"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11510, value_down = 11, cockpit_device_id = 1, name = _("EMERG BRAKE - center"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11510, value_down = 12, cockpit_device_id = 1, name = _("EMERG BRAKE - up"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11511, value_down = 3, cockpit_device_id = 1, name = _("DATA CASE LT - toggle"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11511, value_down = 10, cockpit_device_id = 1, name = _("DATA CASE LT - OFF"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11511, value_down = 11, cockpit_device_id = 1, name = _("DATA CASE LT - ON"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11512, value_down = 3, cockpit_device_id = 1, name = _("NWS - toggle"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11512, value_down = 10, cockpit_device_id = 1, name = _("NWS - TAXI"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11512, value_down = 11, cockpit_device_id = 1, name = _("NWS - TO/LDG"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11513, value_down = 1, cockpit_device_id = 1, name = _("LT LDG TAXI - step up"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11513, value_down = 2, cockpit_device_id = 1, name = _("LT LDG TAXI - step down"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11513, value_down = 10, cockpit_device_id = 1, name = _("LT LDG TAXI - TAXI"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11513, value_down = 11, cockpit_device_id = 1, name = _("LT LDG TAXI - OFF"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11513, value_down = 12, cockpit_device_id = 1, name = _("LT LDG TAXI - LDG"), category = _("Landing Gear & Brakes") }
n[#n + 1] = { down = 11514, value_down = 1, cockpit_device_id = 1, name = _("TRIM PITCH - step up"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11514, value_down = 2, cockpit_device_id = 1, name = _("TRIM PITCH - step down"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11514, value_down = 10, cockpit_device_id = 1, name = _("TRIM PITCH - ALTER"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11514, value_down = 11, cockpit_device_id = 1, name = _("TRIM PITCH - STBY"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11514, value_down = 12, cockpit_device_id = 1, name = _("TRIM PITCH - NORM"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11515, value_down = 1, cockpit_device_id = 1, name = _("TRIM ROLL - step up"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11515, value_down = 2, cockpit_device_id = 1, name = _("TRIM ROLL - step down"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11515, value_down = 10, cockpit_device_id = 1, name = _("TRIM ROLL - ALTER"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11515, value_down = 11, cockpit_device_id = 1, name = _("TRIM ROLL - OFF"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11515, value_down = 12, cockpit_device_id = 1, name = _("TRIM ROLL - NORM"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11516, value_down = 1, cockpit_device_id = 1, name = _("TRIM YAW - step up"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11516, value_down = 2, cockpit_device_id = 1, name = _("TRIM YAW - step down"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11516, value_down = 10, cockpit_device_id = 1, name = _("TRIM YAW - ALTER"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11516, value_down = 11, cockpit_device_id = 1, name = _("TRIM YAW - OFF"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11516, value_down = 12, cockpit_device_id = 1, name = _("TRIM YAW - NORM"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11517, value_down = 1, cockpit_device_id = 1, name = _("FLAP SLAT - step up"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11517, value_down = 2, cockpit_device_id = 1, name = _("FLAP SLAT - step down"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11517, value_down = 10, cockpit_device_id = 1, name = _("FLAP SLAT - OFF"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11517, value_down = 11, cockpit_device_id = 1, name = _("FLAP SLAT - ON"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11517, value_down = 12, cockpit_device_id = 1, name = _("FLAP SLAT - RESET"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11518, value_down = 1, cockpit_device_id = 1, name = _("AUG PITCH - step up"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11518, value_down = 2, cockpit_device_id = 1, name = _("AUG PITCH - step down"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11518, value_down = 10, cockpit_device_id = 1, name = _("AUG PITCH - OFF"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11518, value_down = 11, cockpit_device_id = 1, name = _("AUG PITCH - ON"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11518, value_down = 12, cockpit_device_id = 1, name = _("AUG PITCH - RESET"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11519, value_down = 1, cockpit_device_id = 1, name = _("AUG ROLL - step up"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11519, value_down = 2, cockpit_device_id = 1, name = _("AUG ROLL - step down"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11519, value_down = 10, cockpit_device_id = 1, name = _("AUG ROLL - OFF"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11519, value_down = 11, cockpit_device_id = 1, name = _("AUG ROLL - ON"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11519, value_down = 12, cockpit_device_id = 1, name = _("AUG ROLL - RESET"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11520, value_down = 1, cockpit_device_id = 1, name = _("AUG YAW - step up"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11520, value_down = 2, cockpit_device_id = 1, name = _("AUG YAW - step down"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11520, value_down = 10, cockpit_device_id = 1, name = _("AUG YAW - OFF"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11520, value_down = 11, cockpit_device_id = 1, name = _("AUG YAW - ON"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11520, value_down = 12, cockpit_device_id = 1, name = _("AUG YAW - RESET"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11521, value_down = 1, cockpit_device_id = 1, name = _("AUG SPOILER - step up"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11521, value_down = 2, cockpit_device_id = 1, name = _("AUG SPOILER - step down"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11521, value_down = 10, cockpit_device_id = 1, name = _("AUG SPOILER - OFF"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11521, value_down = 11, cockpit_device_id = 1, name = _("AUG SPOILER - ON"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11521, value_down = 12, cockpit_device_id = 1, name = _("AUG SPOILER - RESET"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11522, value_down = 1, cockpit_device_id = 1, name = _("ALTER WG SWP - step up"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11522, value_down = 2, cockpit_device_id = 1, name = _("ALTER WG SWP - step down"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11522, value_down = 10, cockpit_device_id = 1, name = _("ALTER WG SWP - OFF"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11522, value_down = 11, cockpit_device_id = 1, name = _("ALTER WG SWP - RESET"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11522, value_down = 12, cockpit_device_id = 1, name = _("ALTER WG SWP - HOLD"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11522, value_down = 13, cockpit_device_id = 1, name = _("ALTER WG SWP - FWD"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11523, value_down = 1, cockpit_device_id = 1, name = _("SPD BRK - step up"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11523, value_down = 2, cockpit_device_id = 1, name = _("SPD BRK - step down"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11523, value_down = 10, cockpit_device_id = 1, name = _("SPD BRK - EMERG RETRACT"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11523, value_down = 11, cockpit_device_id = 1, name = _("SPD BRK - ALTER"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11523, value_down = 12, cockpit_device_id = 1, name = _("SPD BRK - NORM"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11524, value_down = 1, cockpit_device_id = 1, name = _("SMCS - step up"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11524, value_down = 2, cockpit_device_id = 1, name = _("SMCS - step down"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11524, value_down = 10, cockpit_device_id = 1, name = _("SMCS - OFF"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11524, value_down = 11, cockpit_device_id = 1, name = _("SMCS - ON"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11524, value_down = 12, cockpit_device_id = 1, name = _("SMCS - RESET"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11525, value_down = 3, cockpit_device_id = 1, name = _("UHF 1 SQ - toggle"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11525, value_down = 10, cockpit_device_id = 1, name = _("UHF 1 SQ - SQ ON"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11525, value_down = 11, cockpit_device_id = 1, name = _("UHF 1 SQ - SQ OFF"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, up = 11526, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UHF 1 CHAN - +1, hold = fast"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, up = 11526, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("UHF 1 CHAN - -1, hold = fast"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 10, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 1"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 11, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 2"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 12, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 3"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 13, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 4"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 14, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 5"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 15, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 6"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 16, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 7"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 17, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 8"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 18, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 9"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 19, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 10"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 20, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 11"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 21, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 12"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 22, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 13"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 23, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 14"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 24, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 15"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 25, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 16"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 26, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 17"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 27, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 18"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 28, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 19"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 29, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 20"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 30, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 21"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 31, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 22"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 32, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 23"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 33, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 24"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 34, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 25"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 35, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 26"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 36, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 27"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11526, value_down = 37, cockpit_device_id = 1, name = _("UHF 1 CHAN - channel 28"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11527, value_down = 1, cockpit_device_id = 1, name = _("UHF 1 FUNCTION - step up"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11527, value_down = 2, cockpit_device_id = 1, name = _("UHF 1 FUNCTION - step down"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11527, value_down = 10, cockpit_device_id = 1, name = _("UHF 1 FUNCTION - ZRO"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11527, value_down = 11, cockpit_device_id = 1, name = _("UHF 1 FUNCTION - OFF"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11527, value_down = 12, cockpit_device_id = 1, name = _("UHF 1 FUNCTION - TEST"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11527, value_down = 13, cockpit_device_id = 1, name = _("UHF 1 FUNCTION - TR+G"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11527, value_down = 14, cockpit_device_id = 1, name = _("UHF 1 FUNCTION - ADF"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11527, value_down = 15, cockpit_device_id = 1, name = _("UHF 1 FUNCTION - CHNG PRST"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11528, value_down = 1, cockpit_device_id = 1, name = _("UHF 1 MODE - step up"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11528, value_down = 2, cockpit_device_id = 1, name = _("UHF 1 MODE - step down"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11528, value_down = 10, cockpit_device_id = 1, name = _("UHF 1 MODE - AJ/M"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11528, value_down = 11, cockpit_device_id = 1, name = _("UHF 1 MODE - AJ"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11528, value_down = 12, cockpit_device_id = 1, name = _("UHF 1 MODE - MAR"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11528, value_down = 13, cockpit_device_id = 1, name = _("UHF 1 MODE - PRST"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11528, value_down = 14, cockpit_device_id = 1, name = _("UHF 1 MODE - MAN"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11528, value_down = 15, cockpit_device_id = 1, name = _("UHF 1 MODE - 243"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11528, value_down = 16, cockpit_device_id = 1, name = _("UHF 1 MODE - 121"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11529, up = 11529, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UHF 1 select digit (>)"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11530, up = 11530, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("UHF 1 digit down (-)"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11531, up = 11531, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CDU BRT"), category = _("CDU") }
n[#n + 1] = { down = 11532, up = 11532, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CDU LSK L1"), category = _("CDU") }
n[#n + 1] = { down = 11533, up = 11533, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CDU LSK L2"), category = _("CDU") }
n[#n + 1] = { down = 11534, up = 11534, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CDU LSK L3"), category = _("CDU") }
n[#n + 1] = { down = 11535, up = 11535, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CDU LSK L4"), category = _("CDU") }
n[#n + 1] = { down = 11536, up = 11536, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CDU LSK R1"), category = _("CDU") }
n[#n + 1] = { down = 11537, up = 11537, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CDU LSK R2"), category = _("CDU") }
n[#n + 1] = { down = 11538, up = 11538, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CDU LSK R3"), category = _("CDU") }
n[#n + 1] = { down = 11539, up = 11539, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CDU LSK R4"), category = _("CDU") }
n[#n + 1] = { down = 11540, up = 11540, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY COM"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11541, up = 11541, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY NAV"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11542, up = 11542, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY IFF"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11543, up = 11543, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY M3"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11544, up = 11544, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY STR"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11545, up = 11545, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY FPLN"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11546, up = 11546, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY PSN"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11547, up = 11547, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY DIR"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11548, up = 11548, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 1"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11549, up = 11549, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 2"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11550, up = 11550, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 3"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11551, up = 11551, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY A"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11552, up = 11552, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY B"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11553, up = 11553, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY C"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11554, up = 11554, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY D"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11555, up = 11555, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY E"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11556, up = 11556, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY F"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11557, up = 11557, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 4"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11558, up = 11558, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 5"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11559, up = 11559, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 6"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11560, up = 11560, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY G"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11561, up = 11561, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY H"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11562, up = 11562, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY I"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11563, up = 11563, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY J"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11564, up = 11564, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY K"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11565, up = 11565, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY L"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11566, up = 11566, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 7"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11567, up = 11567, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 8"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11568, up = 11568, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 9"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11569, up = 11569, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY M"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11570, up = 11570, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY N"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11571, up = 11571, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY O"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11572, up = 11572, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY P"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11573, up = 11573, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY Q"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11574, up = 11574, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY R"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11575, up = 11575, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY DOT"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11576, up = 11576, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY 0"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11577, up = 11577, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY UP ARROW"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11578, up = 11578, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY S"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11579, up = 11579, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY T"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11580, up = 11580, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY U"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11581, up = 11581, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY V"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11582, up = 11582, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY W"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11583, up = 11583, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY X"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11584, up = 11584, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY -"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11585, up = 11585, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY LEFT ARROW"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11586, up = 11586, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY RIGHT ARROW"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11587, up = 11587, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY /"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11588, up = 11588, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY EDIT"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11589, up = 11589, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY IDX"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11590, up = 11590, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY Y"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11591, up = 11591, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY Z"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11592, up = 11592, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY CLR"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11593, up = 11593, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY DOWN ARROW"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11594, up = 11594, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY MSN"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11595, up = 11595, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY DATA"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11596, up = 11596, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY INAV"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11597, up = 11597, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("KEY STAT"), category = _("CDU Keyboard") }
n[#n + 1] = { down = 11599, value_down = 1, cockpit_device_id = 1, name = _("ENG START 1 - step up"), category = _("Engines & APU") }
n[#n + 1] = { down = 11599, value_down = 2, cockpit_device_id = 1, name = _("ENG START 1 - step down"), category = _("Engines & APU") }
n[#n + 1] = { down = 11599, value_down = 10, cockpit_device_id = 1, name = _("ENG START 1 - RUN"), category = _("Engines & APU") }
n[#n + 1] = { down = 11599, value_down = 11, cockpit_device_id = 1, name = _("ENG START 1 - center"), category = _("Engines & APU") }
n[#n + 1] = { down = 11599, value_down = 12, cockpit_device_id = 1, name = _("ENG START 1 - START"), category = _("Engines & APU") }
n[#n + 1] = { down = 11600, value_down = 1, cockpit_device_id = 1, name = _("ENG START 2 - step up"), category = _("Engines & APU") }
n[#n + 1] = { down = 11600, value_down = 2, cockpit_device_id = 1, name = _("ENG START 2 - step down"), category = _("Engines & APU") }
n[#n + 1] = { down = 11600, value_down = 10, cockpit_device_id = 1, name = _("ENG START 2 - RUN"), category = _("Engines & APU") }
n[#n + 1] = { down = 11600, value_down = 11, cockpit_device_id = 1, name = _("ENG START 2 - center"), category = _("Engines & APU") }
n[#n + 1] = { down = 11600, value_down = 12, cockpit_device_id = 1, name = _("ENG START 2 - START"), category = _("Engines & APU") }
n[#n + 1] = { down = 11601, value_down = 1, cockpit_device_id = 1, name = _("ENG START 3 - step up"), category = _("Engines & APU") }
n[#n + 1] = { down = 11601, value_down = 2, cockpit_device_id = 1, name = _("ENG START 3 - step down"), category = _("Engines & APU") }
n[#n + 1] = { down = 11601, value_down = 10, cockpit_device_id = 1, name = _("ENG START 3 - RUN"), category = _("Engines & APU") }
n[#n + 1] = { down = 11601, value_down = 11, cockpit_device_id = 1, name = _("ENG START 3 - center"), category = _("Engines & APU") }
n[#n + 1] = { down = 11601, value_down = 12, cockpit_device_id = 1, name = _("ENG START 3 - START"), category = _("Engines & APU") }
n[#n + 1] = { down = 11602, value_down = 1, cockpit_device_id = 1, name = _("ENG START 4 - step up"), category = _("Engines & APU") }
n[#n + 1] = { down = 11602, value_down = 2, cockpit_device_id = 1, name = _("ENG START 4 - step down"), category = _("Engines & APU") }
n[#n + 1] = { down = 11602, value_down = 10, cockpit_device_id = 1, name = _("ENG START 4 - RUN"), category = _("Engines & APU") }
n[#n + 1] = { down = 11602, value_down = 11, cockpit_device_id = 1, name = _("ENG START 4 - center"), category = _("Engines & APU") }
n[#n + 1] = { down = 11602, value_down = 12, cockpit_device_id = 1, name = _("ENG START 4 - START"), category = _("Engines & APU") }
n[#n + 1] = { down = 11603, value_down = 1, cockpit_device_id = 1, name = _("IGN - step up"), category = _("Engines & APU") }
n[#n + 1] = { down = 11603, value_down = 2, cockpit_device_id = 1, name = _("IGN - step down"), category = _("Engines & APU") }
n[#n + 1] = { down = 11603, value_down = 10, cockpit_device_id = 1, name = _("IGN - OFF"), category = _("Engines & APU") }
n[#n + 1] = { down = 11603, value_down = 11, cockpit_device_id = 1, name = _("IGN - AUTO"), category = _("Engines & APU") }
n[#n + 1] = { down = 11603, value_down = 12, cockpit_device_id = 1, name = _("IGN - CONT"), category = _("Engines & APU") }
n[#n + 1] = { down = 11604, value_down = 3, cockpit_device_id = 1, name = _("SPEED LOCKUP - toggle"), category = _("Engines & APU") }
n[#n + 1] = { down = 11604, value_down = 10, cockpit_device_id = 1, name = _("SPEED LOCKUP - OFF"), category = _("Engines & APU") }
n[#n + 1] = { down = 11604, value_down = 11, cockpit_device_id = 1, name = _("SPEED LOCKUP - ON"), category = _("Engines & APU") }
n[#n + 1] = { down = 11605, value_down = 1, cockpit_device_id = 1, name = _("ANTI ICE - step up"), category = _("Engines & APU") }
n[#n + 1] = { down = 11605, value_down = 2, cockpit_device_id = 1, name = _("ANTI ICE - step down"), category = _("Engines & APU") }
n[#n + 1] = { down = 11605, value_down = 10, cockpit_device_id = 1, name = _("ANTI ICE - OFF"), category = _("Engines & APU") }
n[#n + 1] = { down = 11605, value_down = 11, cockpit_device_id = 1, name = _("ANTI ICE - AUTO"), category = _("Engines & APU") }
n[#n + 1] = { down = 11605, value_down = 12, cockpit_device_id = 1, name = _("ANTI ICE - MAN"), category = _("Engines & APU") }
n[#n + 1] = { down = 11606, value_down = 3, cockpit_device_id = 1, name = _("INC STALL MARG - toggle"), category = _("Engines & APU") }
n[#n + 1] = { down = 11606, value_down = 10, cockpit_device_id = 1, name = _("INC STALL MARG - OFF"), category = _("Engines & APU") }
n[#n + 1] = { down = 11606, value_down = 11, cockpit_device_id = 1, name = _("INC STALL MARG - ON"), category = _("Engines & APU") }
n[#n + 1] = { down = 11607, value_down = 1, cockpit_device_id = 1, name = _("ENG INST TEST - step up"), category = _("Engines & APU") }
n[#n + 1] = { down = 11607, value_down = 2, cockpit_device_id = 1, name = _("ENG INST TEST - step down"), category = _("Engines & APU") }
n[#n + 1] = { down = 11607, value_down = 10, cockpit_device_id = 1, name = _("ENG INST TEST - LOW"), category = _("Engines & APU") }
n[#n + 1] = { down = 11607, value_down = 11, cockpit_device_id = 1, name = _("ENG INST TEST - center"), category = _("Engines & APU") }
n[#n + 1] = { down = 11607, value_down = 12, cockpit_device_id = 1, name = _("ENG INST TEST - HIGH"), category = _("Engines & APU") }
n[#n + 1] = { down = 11608, up = 11608, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ALTER THROT 1 - INC (hold)"), category = _("Throttles") }
n[#n + 1] = { down = 11608, up = 11608, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("ALTER THROT 1 - DECR (hold)"), category = _("Throttles") }
n[#n + 1] = { down = 11609, up = 11609, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ALTER THROT 2 - INC (hold)"), category = _("Throttles") }
n[#n + 1] = { down = 11609, up = 11609, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("ALTER THROT 2 - DECR (hold)"), category = _("Throttles") }
n[#n + 1] = { down = 11610, up = 11610, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ALTER THROT 3 - INC (hold)"), category = _("Throttles") }
n[#n + 1] = { down = 11610, up = 11610, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("ALTER THROT 3 - DECR (hold)"), category = _("Throttles") }
n[#n + 1] = { down = 11611, up = 11611, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ALTER THROT 4 - INC (hold)"), category = _("Throttles") }
n[#n + 1] = { down = 11611, up = 11611, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("ALTER THROT 4 - DECR (hold)"), category = _("Throttles") }
n[#n + 1] = { down = 11612, up = 11612, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("STBY PITCH TRIM - DN (hold)"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11612, up = 11612, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("STBY PITCH TRIM - UP (hold)"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11613, up = 11613, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("YAW TRIM - R (hold)"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11613, up = 11613, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("YAW TRIM - L (hold)"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11614, value_down = 1, cockpit_device_id = 1, name = _("STALL INHIBIT - step up"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11614, value_down = 2, cockpit_device_id = 1, name = _("STALL INHIBIT - step down"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11614, value_down = 10, cockpit_device_id = 1, name = _("STALL INHIBIT - OFF"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11614, value_down = 11, cockpit_device_id = 1, name = _("STALL INHIBIT - SIS"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11614, value_down = 12, cockpit_device_id = 1, name = _("STALL INHIBIT - SEF"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11615, value_down = 3, cockpit_device_id = 1, name = _("ROLL AUG LIMITING - toggle"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11615, value_down = 10, cockpit_device_id = 1, name = _("ROLL AUG LIMITING - OFF"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11615, value_down = 11, cockpit_device_id = 1, name = _("ROLL AUG LIMITING - ON"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11616, up = 11616, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TTO"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11617, value_down = 3, cockpit_device_id = 1, name = _("AFCS PITCH GAIN - toggle"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11617, value_down = 10, cockpit_device_id = 1, name = _("AFCS PITCH GAIN - FIXED"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11617, value_down = 11, cockpit_device_id = 1, name = _("AFCS PITCH GAIN - NORM"), category = _("Flight Control Panel") }
n[#n + 1] = { down = 11695, up = 11695, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ICS UHF 1 - step up, hold = fast"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11695, up = 11695, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("ICS UHF 1 - step down, hold = fast"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11695, value_down = 10, cockpit_device_id = 1, name = _("ICS UHF 1 - 0 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11695, value_down = 11, cockpit_device_id = 1, name = _("ICS UHF 1 - 25 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11695, value_down = 12, cockpit_device_id = 1, name = _("ICS UHF 1 - 50 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11695, value_down = 13, cockpit_device_id = 1, name = _("ICS UHF 1 - 75 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11695, value_down = 14, cockpit_device_id = 1, name = _("ICS UHF 1 - 100 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11696, up = 11696, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ICS UHF 2 - step up, hold = fast"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11696, up = 11696, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("ICS UHF 2 - step down, hold = fast"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11696, value_down = 10, cockpit_device_id = 1, name = _("ICS UHF 2 - 0 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11696, value_down = 11, cockpit_device_id = 1, name = _("ICS UHF 2 - 25 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11696, value_down = 12, cockpit_device_id = 1, name = _("ICS UHF 2 - 50 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11696, value_down = 13, cockpit_device_id = 1, name = _("ICS UHF 2 - 75 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11696, value_down = 14, cockpit_device_id = 1, name = _("ICS UHF 2 - 100 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11698, up = 11698, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ICS TFR/TANKER - step up, hold = fast"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11698, up = 11698, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("ICS TFR/TANKER - step down, hold = fast"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11698, value_down = 10, cockpit_device_id = 1, name = _("ICS TFR/TANKER - 0 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11698, value_down = 11, cockpit_device_id = 1, name = _("ICS TFR/TANKER - 25 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11698, value_down = 12, cockpit_device_id = 1, name = _("ICS TFR/TANKER - 50 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11698, value_down = 13, cockpit_device_id = 1, name = _("ICS TFR/TANKER - 75 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11698, value_down = 14, cockpit_device_id = 1, name = _("ICS TFR/TANKER - 100 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11705, value_down = 1, cockpit_device_id = 1, name = _("ICS XMIT - step up"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11705, value_down = 2, cockpit_device_id = 1, name = _("ICS XMIT - step down"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11705, value_down = 10, cockpit_device_id = 1, name = _("ICS XMIT - ICS"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11705, value_down = 11, cockpit_device_id = 1, name = _("ICS XMIT - UHF 1"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11705, value_down = 12, cockpit_device_id = 1, name = _("ICS XMIT - UHF 2"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11705, value_down = 13, cockpit_device_id = 1, name = _("ICS XMIT - HF"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11705, value_down = 14, cockpit_device_id = 1, name = _("ICS XMIT - COMM 3"), category = _("Radio & ICS") }
n[#n + 1] = { down = 11706, up = 11706, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ADC TEST - HIGH (hold)"), category = _("Side Console") }
n[#n + 1] = { down = 11706, up = 11706, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("ADC TEST - LOW (hold)"), category = _("Side Console") }
n[#n + 1] = { down = 11731, up = 11731, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("AFCS A/S HOLD"), category = _("AFCS & Autothrottle") }
n[#n + 1] = { down = 11744, value_down = 1, cockpit_device_id = 1, name = _("CASTLE switch, screen - step up"), category = _("MFD Cursor") }
n[#n + 1] = { down = 11744, value_down = 2, cockpit_device_id = 1, name = _("CASTLE switch, screen - step down"), category = _("MFD Cursor") }
n[#n + 1] = { down = 11744, value_down = 10, cockpit_device_id = 1, name = _("CASTLE switch, screen - left screen"), category = _("MFD Cursor") }
n[#n + 1] = { down = 11744, value_down = 11, cockpit_device_id = 1, name = _("CASTLE switch, screen - center"), category = _("MFD Cursor") }
n[#n + 1] = { down = 11744, value_down = 12, cockpit_device_id = 1, name = _("CASTLE switch, screen - right screen"), category = _("MFD Cursor") }
n[#n + 1] = { down = 11790, value_down = 3, cockpit_device_id = 1, name = _("TCN CHANNEL hundreds - toggle"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11790, value_down = 10, cockpit_device_id = 1, name = _("TCN CHANNEL hundreds - 0"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11790, value_down = 11, cockpit_device_id = 1, name = _("TCN CHANNEL hundreds - 1"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11791, value_down = 3, cockpit_device_id = 1, name = _("TCN CHANNEL band - toggle"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11791, value_down = 10, cockpit_device_id = 1, name = _("TCN CHANNEL band - X"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11791, value_down = 11, cockpit_device_id = 1, name = _("TCN CHANNEL band - Y"), category = _("TACAN & ILS") }
n[#n + 1] = { down = 11792, value_down = 3, cockpit_device_id = 1, name = _("SLIDING SCREEN - toggle"), category = _("Center Display") }
n[#n + 1] = { down = 11792, value_down = 10, cockpit_device_id = 1, name = _("SLIDING SCREEN - CLOSED"), category = _("Center Display") }
n[#n + 1] = { down = 11792, value_down = 11, cockpit_device_id = 1, name = _("SLIDING SCREEN - OPEN"), category = _("Center Display") }
n[#n + 1] = { down = 11793, value_down = 3, cockpit_device_id = 1, name = _("LAPTOP SELECT - toggle"), category = _("Center Display") }
n[#n + 1] = { down = 11793, value_down = 10, cockpit_device_id = 1, name = _("LAPTOP SELECT - FWD"), category = _("Center Display") }
n[#n + 1] = { down = 11793, value_down = 11, cockpit_device_id = 1, name = _("LAPTOP SELECT - AFT"), category = _("Center Display") }
n[#n + 1] = { down = 11794, up = 11794, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SET - INCR (hold)"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11794, up = 11794, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("SET - DCR (hold)"), category = _("PFR Command Set") }
n[#n + 1] = { down = 11806, up = 11806, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD OSB 7: HSI page"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11807, up = 11807, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD OSB 8: TER FLW page"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11808, up = 11808, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD OSB 9: SA page"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11809, up = 11809, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD OSB 10: ENTITY page"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11810, up = 11810, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD OSB 11: ENG page"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11811, up = 11811, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD OSB 12: SYS page"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11816, up = 11816, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD OSB 17: HSI: heading or course +1"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11817, up = 11817, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD OSB 18: HSI: heading or course -1; SA: next table"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11818, up = 11818, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD OSB 19: HSI: heading or course +10; SA: up"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11819, up = 11819, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD OSB 20: HSI: heading or course -10; SA: down"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11820, up = 11820, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD OSB 21: FUEL: DISC"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11824, up = 11824, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD OSB 25: TER FLW: MIN ALT +100 ft"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11825, up = 11825, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD OSB 26: TER FLW: MIN ALT -100 ft; SYS: FUEL page"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11826, up = 11826, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD OSB 27: TER FLW: clearance +100 ft"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11827, up = 11827, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD OSB 28: TER FLW: clearance -100 ft"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11828, up = 11828, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD upper page BRT - + (hold)"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11828, up = 11828, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("PFD upper page BRT - - (hold)"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11829, up = 11829, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD upper page CONT - + (hold)"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11829, up = 11829, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("PFD upper page CONT - - (hold)"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11830, up = 11830, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD lower page BRT - + (hold)"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11830, up = 11830, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("PFD lower page BRT - - (hold)"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11831, up = 11831, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD lower page CONT - + (hold)"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11831, up = 11831, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("PFD lower page CONT - - (hold)"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11832, up = 11832, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 1: FREEZE"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11833, up = 11833, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 2: map source"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11834, up = 11834, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 3: OVLY menu"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11835, up = 11835, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 4: DCTR"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11836, up = 11836, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 5: TRKUP"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11837, up = 11837, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 6: ZOOM 2X"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11838, up = 11838, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 7: HSI page"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11839, up = 11839, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 8: TER FLW page"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11840, up = 11840, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 9: SA page"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11841, up = 11841, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 10: ENTITY page"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11842, up = 11842, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 11: ENG page"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11843, up = 11843, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 12: SYS page"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11844, up = 11844, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 13: OVLY: AIRPORTS"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11845, up = 11845, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 14: OVLY: NAVAIDS"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11846, up = 11846, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 15: FLYTO; OVLY: ROUTE"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11847, up = 11847, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 16: INS; OVLY: TGT"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11848, up = 11848, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 17: HSI: heading or course +1; OVLY: MARKS"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11849, up = 11849, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 18: HSI: heading or course -1; SA: next table"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11850, up = 11850, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 19: HSI: heading or course +10; SA: up"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11851, up = 11851, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 20: HSI: heading or course -10; SA: down"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11852, up = 11852, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 21: scale +; FUEL: DISC; OVLY: D/L"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11853, up = 11853, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 22: OVLY: RWR"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11854, up = 11854, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 23: scale -; OVLY: HOLD"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11855, up = 11855, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 24: OVLY: TREND"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11856, up = 11856, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 25: TER FLW: MIN ALT +100 ft; OVLY: COMPASS"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11857, up = 11857, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 26: TER FLW: MIN ALT -100 ft; SYS: FUEL page"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11858, up = 11858, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 27: TER FLW: clearance +100 ft"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11859, up = 11859, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD OSB 28: TER FLW: clearance -100 ft"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11860, up = 11860, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD upper page BRT - + (hold)"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11860, up = 11860, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("TSD upper page BRT - - (hold)"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11861, up = 11861, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD upper page CONT - + (hold)"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11861, up = 11861, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("TSD upper page CONT - - (hold)"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11862, up = 11862, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD lower page BRT - + (hold)"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11862, up = 11862, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("TSD lower page BRT - - (hold)"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11863, up = 11863, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD lower page CONT - + (hold)"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11863, up = 11863, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("TSD lower page CONT - - (hold)"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11940, up = 11940, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD GAIN - + (hold)"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11940, up = 11940, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("PFD GAIN - - (hold)"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11941, up = 11941, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PFD SYM - + (hold)"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11941, up = 11941, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("PFD SYM - - (hold)"), category = _("MFD PFD Screen") }
n[#n + 1] = { down = 11942, up = 11942, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD GAIN - + (hold)"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11942, up = 11942, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("TSD GAIN - - (hold)"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11943, up = 11943, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("TSD SYM - + (hold)"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 11943, up = 11943, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("TSD SYM - - (hold)"), category = _("MFD TSD Screen") }
n[#n + 1] = { down = 13010, value_down = 3, cockpit_device_id = 1, name = _("CSD DECOUPLE 1 - toggle"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13010, value_down = 10, cockpit_device_id = 1, name = _("CSD DECOUPLE 1 - NORM"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13010, value_down = 11, cockpit_device_id = 1, name = _("CSD DECOUPLE 1 - DECOUPLE"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13011, value_down = 3, cockpit_device_id = 1, name = _("CSD DECOUPLE 1 GUARD - toggle"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13011, value_down = 10, cockpit_device_id = 1, name = _("CSD DECOUPLE 1 GUARD - CLOSED"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13011, value_down = 11, cockpit_device_id = 1, name = _("CSD DECOUPLE 1 GUARD - OPEN"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13012, value_down = 3, cockpit_device_id = 1, name = _("CSD DECOUPLE 2 - toggle"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13012, value_down = 10, cockpit_device_id = 1, name = _("CSD DECOUPLE 2 - NORM"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13012, value_down = 11, cockpit_device_id = 1, name = _("CSD DECOUPLE 2 - DECOUPLE"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13013, value_down = 3, cockpit_device_id = 1, name = _("CSD DECOUPLE 2 GUARD - toggle"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13013, value_down = 10, cockpit_device_id = 1, name = _("CSD DECOUPLE 2 GUARD - CLOSED"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13013, value_down = 11, cockpit_device_id = 1, name = _("CSD DECOUPLE 2 GUARD - OPEN"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13014, value_down = 3, cockpit_device_id = 1, name = _("CSD DECOUPLE 4 - toggle"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13014, value_down = 10, cockpit_device_id = 1, name = _("CSD DECOUPLE 4 - NORM"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13014, value_down = 11, cockpit_device_id = 1, name = _("CSD DECOUPLE 4 - DECOUPLE"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13015, value_down = 3, cockpit_device_id = 1, name = _("CSD DECOUPLE 4 GUARD - toggle"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13015, value_down = 10, cockpit_device_id = 1, name = _("CSD DECOUPLE 4 GUARD - CLOSED"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13015, value_down = 11, cockpit_device_id = 1, name = _("CSD DECOUPLE 4 GUARD - OPEN"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13019, value_down = 1, cockpit_device_id = 1, name = _("GEN 1 - step up"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13019, value_down = 2, cockpit_device_id = 1, name = _("GEN 1 - step down"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13019, value_down = 10, cockpit_device_id = 1, name = _("GEN 1 - ON"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13019, value_down = 11, cockpit_device_id = 1, name = _("GEN 1 - OFF"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13019, value_down = 12, cockpit_device_id = 1, name = _("GEN 1 - RESET"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13020, value_down = 1, cockpit_device_id = 1, name = _("GEN 2 - step up"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13020, value_down = 2, cockpit_device_id = 1, name = _("GEN 2 - step down"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13020, value_down = 10, cockpit_device_id = 1, name = _("GEN 2 - ON"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13020, value_down = 11, cockpit_device_id = 1, name = _("GEN 2 - OFF"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13020, value_down = 12, cockpit_device_id = 1, name = _("GEN 2 - RESET"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13021, value_down = 1, cockpit_device_id = 1, name = _("GEN 4 - step up"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13021, value_down = 2, cockpit_device_id = 1, name = _("GEN 4 - step down"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13021, value_down = 10, cockpit_device_id = 1, name = _("GEN 4 - ON"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13021, value_down = 11, cockpit_device_id = 1, name = _("GEN 4 - OFF"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13021, value_down = 12, cockpit_device_id = 1, name = _("GEN 4 - RESET"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13025, value_down = 1, cockpit_device_id = 1, name = _("BATT - step up"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13025, value_down = 2, cockpit_device_id = 1, name = _("BATT - step down"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13025, value_down = 10, cockpit_device_id = 1, name = _("BATT - AUTO ON"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13025, value_down = 11, cockpit_device_id = 1, name = _("BATT - ALERT ARM"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13025, value_down = 12, cockpit_device_id = 1, name = _("BATT - OFF"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13026, value_down = 1, cockpit_device_id = 1, name = _("EXT PWR - step up"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13026, value_down = 2, cockpit_device_id = 1, name = _("EXT PWR - step down"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13026, value_down = 10, cockpit_device_id = 1, name = _("EXT PWR - RESET"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13026, value_down = 11, cockpit_device_id = 1, name = _("EXT PWR - ON"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13026, value_down = 12, cockpit_device_id = 1, name = _("EXT PWR - OFF"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13027, value_down = 1, cockpit_device_id = 1, name = _("EMERG GEN - step up"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13027, value_down = 2, cockpit_device_id = 1, name = _("EMERG GEN - step down"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13027, value_down = 10, cockpit_device_id = 1, name = _("EMERG GEN - ON"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13027, value_down = 11, cockpit_device_id = 1, name = _("EMERG GEN - AUTO"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13027, value_down = 12, cockpit_device_id = 1, name = _("EMERG GEN - OFF"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13028, value_down = 3, cockpit_device_id = 1, name = _("EMERG GEN GUARD - toggle"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13028, value_down = 10, cockpit_device_id = 1, name = _("EMERG GEN GUARD - CLOSED"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13028, value_down = 11, cockpit_device_id = 1, name = _("EMERG GEN GUARD - OPEN"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13029, value_down = 1, cockpit_device_id = 1, name = _("VOLTAGE/FREQ - step up"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13029, value_down = 2, cockpit_device_id = 1, name = _("VOLTAGE/FREQ - step down"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13029, value_down = 10, cockpit_device_id = 1, name = _("VOLTAGE/FREQ - GEN 1"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13029, value_down = 11, cockpit_device_id = 1, name = _("VOLTAGE/FREQ - GEN 2"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13029, value_down = 12, cockpit_device_id = 1, name = _("VOLTAGE/FREQ - GEN 4"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13029, value_down = 13, cockpit_device_id = 1, name = _("VOLTAGE/FREQ - EMERG"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13029, value_down = 14, cockpit_device_id = 1, name = _("VOLTAGE/FREQ - BUS 1"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13029, value_down = 15, cockpit_device_id = 1, name = _("VOLTAGE/FREQ - BUS 2"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13029, value_down = 16, cockpit_device_id = 1, name = _("VOLTAGE/FREQ - ESNTL"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13029, value_down = 17, cockpit_device_id = 1, name = _("VOLTAGE/FREQ - FWD DC"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13029, value_down = 18, cockpit_device_id = 1, name = _("VOLTAGE/FREQ - AFT DC"), category = _("Overhead Electrical") }
n[#n + 1] = { down = 13033, up = 13033, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("AR LT EXT - step up, hold = fast"), category = _("Air Refueling") }
n[#n + 1] = { down = 13033, up = 13033, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("AR LT EXT - step down, hold = fast"), category = _("Air Refueling") }
n[#n + 1] = { down = 13033, value_down = 10, cockpit_device_id = 1, name = _("AR LT EXT - 0 %"), category = _("Air Refueling") }
n[#n + 1] = { down = 13033, value_down = 11, cockpit_device_id = 1, name = _("AR LT EXT - 25 %"), category = _("Air Refueling") }
n[#n + 1] = { down = 13033, value_down = 12, cockpit_device_id = 1, name = _("AR LT EXT - 50 %"), category = _("Air Refueling") }
n[#n + 1] = { down = 13033, value_down = 13, cockpit_device_id = 1, name = _("AR LT EXT - 75 %"), category = _("Air Refueling") }
n[#n + 1] = { down = 13033, value_down = 14, cockpit_device_id = 1, name = _("AR LT EXT - 100 %"), category = _("Air Refueling") }
n[#n + 1] = { down = 13034, up = 13034, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("AR LT ANNUNCIATOR - step up, hold = fast"), category = _("Air Refueling") }
n[#n + 1] = { down = 13034, up = 13034, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("AR LT ANNUNCIATOR - step down, hold = fast"), category = _("Air Refueling") }
n[#n + 1] = { down = 13034, value_down = 10, cockpit_device_id = 1, name = _("AR LT ANNUNCIATOR - 0 %"), category = _("Air Refueling") }
n[#n + 1] = { down = 13034, value_down = 11, cockpit_device_id = 1, name = _("AR LT ANNUNCIATOR - 25 %"), category = _("Air Refueling") }
n[#n + 1] = { down = 13034, value_down = 12, cockpit_device_id = 1, name = _("AR LT ANNUNCIATOR - 50 %"), category = _("Air Refueling") }
n[#n + 1] = { down = 13034, value_down = 13, cockpit_device_id = 1, name = _("AR LT ANNUNCIATOR - 75 %"), category = _("Air Refueling") }
n[#n + 1] = { down = 13034, value_down = 14, cockpit_device_id = 1, name = _("AR LT ANNUNCIATOR - 100 %"), category = _("Air Refueling") }
n[#n + 1] = { down = 13035, up = 13035, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("AR LT SLIPWAY - step up, hold = fast"), category = _("Air Refueling") }
n[#n + 1] = { down = 13035, up = 13035, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("AR LT SLIPWAY - step down, hold = fast"), category = _("Air Refueling") }
n[#n + 1] = { down = 13035, value_down = 10, cockpit_device_id = 1, name = _("AR LT SLIPWAY - 0 %"), category = _("Air Refueling") }
n[#n + 1] = { down = 13035, value_down = 11, cockpit_device_id = 1, name = _("AR LT SLIPWAY - 25 %"), category = _("Air Refueling") }
n[#n + 1] = { down = 13035, value_down = 12, cockpit_device_id = 1, name = _("AR LT SLIPWAY - 50 %"), category = _("Air Refueling") }
n[#n + 1] = { down = 13035, value_down = 13, cockpit_device_id = 1, name = _("AR LT SLIPWAY - 75 %"), category = _("Air Refueling") }
n[#n + 1] = { down = 13035, value_down = 14, cockpit_device_id = 1, name = _("AR LT SLIPWAY - 100 %"), category = _("Air Refueling") }
n[#n + 1] = { down = 13040, value_down = 3, cockpit_device_id = 1, name = _("SLIPWAY DOOR handle - toggle"), category = _("Air Refueling") }
n[#n + 1] = { down = 13040, value_down = 10, cockpit_device_id = 1, name = _("SLIPWAY DOOR handle - STOWED"), category = _("Air Refueling") }
n[#n + 1] = { down = 13040, value_down = 11, cockpit_device_id = 1, name = _("SLIPWAY DOOR handle - PULLED"), category = _("Air Refueling") }
n[#n + 1] = { down = 13041, up = 13041, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("HYD QTY TEST"), category = _("Overhead Systems Test") }
n[#n + 1] = { down = 13050, value_down = 3, cockpit_device_id = 1, name = _("ANTI CLSN - toggle"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13050, value_down = 10, cockpit_device_id = 1, name = _("ANTI CLSN - ON"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13050, value_down = 11, cockpit_device_id = 1, name = _("ANTI CLSN - OFF"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13051, value_down = 1, cockpit_device_id = 1, name = _("POSITION - step up"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13051, value_down = 2, cockpit_device_id = 1, name = _("POSITION - step down"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13051, value_down = 10, cockpit_device_id = 1, name = _("POSITION - BRT"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13051, value_down = 11, cockpit_device_id = 1, name = _("POSITION - OFF"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13051, value_down = 12, cockpit_device_id = 1, name = _("POSITION - DIM"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13052, value_down = 3, cockpit_device_id = 1, name = _("POSITION FLASH - toggle"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13052, value_down = 10, cockpit_device_id = 1, name = _("POSITION FLASH - STDY"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13052, value_down = 11, cockpit_device_id = 1, name = _("POSITION FLASH - FLASH"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13053, up = 13053, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("CITS FAULT ISLN"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13054, value_down = 3, cockpit_device_id = 1, name = _("ANNUNCIATOR INT - toggle"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13054, value_down = 10, cockpit_device_id = 1, name = _("ANNUNCIATOR INT - BRT"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13054, value_down = 11, cockpit_device_id = 1, name = _("ANNUNCIATOR INT - DIM"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13055, up = 13055, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ANNUNCIATOR TEST, BRT/DIM - DIM (hold)"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13055, up = 13055, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("ANNUNCIATOR TEST, BRT/DIM - BRT (hold)"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13056, up = 13056, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ANNUNCIATOR TEST, OTHER/OVHD - OVHD (hold)"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13056, up = 13056, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("ANNUNCIATOR TEST, OTHER/OVHD - OTHER (hold)"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13057, up = 13057, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("FLOODS INST OVHD - step up, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13057, up = 13057, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("FLOODS INST OVHD - step down, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13057, value_down = 10, cockpit_device_id = 1, name = _("FLOODS INST OVHD - 0 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13057, value_down = 11, cockpit_device_id = 1, name = _("FLOODS INST OVHD - 25 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13057, value_down = 12, cockpit_device_id = 1, name = _("FLOODS INST OVHD - 50 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13057, value_down = 13, cockpit_device_id = 1, name = _("FLOODS INST OVHD - 75 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13057, value_down = 14, cockpit_device_id = 1, name = _("FLOODS INST OVHD - 100 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13058, up = 13058, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("FLOODS PED SIDE CSL - step up, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13058, up = 13058, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("FLOODS PED SIDE CSL - step down, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13058, value_down = 10, cockpit_device_id = 1, name = _("FLOODS PED SIDE CSL - 0 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13058, value_down = 11, cockpit_device_id = 1, name = _("FLOODS PED SIDE CSL - 25 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13058, value_down = 12, cockpit_device_id = 1, name = _("FLOODS PED SIDE CSL - 50 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13058, value_down = 13, cockpit_device_id = 1, name = _("FLOODS PED SIDE CSL - 75 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13058, value_down = 14, cockpit_device_id = 1, name = _("FLOODS PED SIDE CSL - 100 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13059, value_down = 3, cockpit_device_id = 1, name = _("AISLE - toggle"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13059, value_down = 10, cockpit_device_id = 1, name = _("AISLE - ON"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13059, value_down = 11, cockpit_device_id = 1, name = _("AISLE - OFF"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13060, value_down = 3, cockpit_device_id = 1, name = _("STBY COMP - toggle"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13060, value_down = 10, cockpit_device_id = 1, name = _("STBY COMP - ON"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13060, value_down = 11, cockpit_device_id = 1, name = _("STBY COMP - OFF"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13061, up = 13061, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("INTEGRAL LT PILOT AFCS - step up, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13061, up = 13061, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("INTEGRAL LT PILOT AFCS - step down, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13061, value_down = 10, cockpit_device_id = 1, name = _("INTEGRAL LT PILOT AFCS - 0 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13061, value_down = 11, cockpit_device_id = 1, name = _("INTEGRAL LT PILOT AFCS - 25 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13061, value_down = 12, cockpit_device_id = 1, name = _("INTEGRAL LT PILOT AFCS - 50 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13061, value_down = 13, cockpit_device_id = 1, name = _("INTEGRAL LT PILOT AFCS - 75 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13061, value_down = 14, cockpit_device_id = 1, name = _("INTEGRAL LT PILOT AFCS - 100 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13062, up = 13062, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("INTEGRAL LT OVHD - step up, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13062, up = 13062, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("INTEGRAL LT OVHD - step down, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13062, value_down = 10, cockpit_device_id = 1, name = _("INTEGRAL LT OVHD - 0 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13062, value_down = 11, cockpit_device_id = 1, name = _("INTEGRAL LT OVHD - 25 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13062, value_down = 12, cockpit_device_id = 1, name = _("INTEGRAL LT OVHD - 50 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13062, value_down = 13, cockpit_device_id = 1, name = _("INTEGRAL LT OVHD - 75 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13062, value_down = 14, cockpit_device_id = 1, name = _("INTEGRAL LT OVHD - 100 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13063, up = 13063, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("INTEGRAL LT PED - step up, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13063, up = 13063, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("INTEGRAL LT PED - step down, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13063, value_down = 10, cockpit_device_id = 1, name = _("INTEGRAL LT PED - 0 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13063, value_down = 11, cockpit_device_id = 1, name = _("INTEGRAL LT PED - 25 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13063, value_down = 12, cockpit_device_id = 1, name = _("INTEGRAL LT PED - 50 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13063, value_down = 13, cockpit_device_id = 1, name = _("INTEGRAL LT PED - 75 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13063, value_down = 14, cockpit_device_id = 1, name = _("INTEGRAL LT PED - 100 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13064, up = 13064, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("INTEGRAL LT COPILOT AFCS - step up, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13064, up = 13064, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("INTEGRAL LT COPILOT AFCS - step down, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13064, value_down = 10, cockpit_device_id = 1, name = _("INTEGRAL LT COPILOT AFCS - 0 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13064, value_down = 11, cockpit_device_id = 1, name = _("INTEGRAL LT COPILOT AFCS - 25 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13064, value_down = 12, cockpit_device_id = 1, name = _("INTEGRAL LT COPILOT AFCS - 50 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13064, value_down = 13, cockpit_device_id = 1, name = _("INTEGRAL LT COPILOT AFCS - 75 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13064, value_down = 14, cockpit_device_id = 1, name = _("INTEGRAL LT COPILOT AFCS - 100 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13065, up = 13065, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PRIMARY CSL LT left outer - step up, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13065, up = 13065, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("PRIMARY CSL LT left outer - step down, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13065, value_down = 10, cockpit_device_id = 1, name = _("PRIMARY CSL LT left outer - 0 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13065, value_down = 11, cockpit_device_id = 1, name = _("PRIMARY CSL LT left outer - 25 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13065, value_down = 12, cockpit_device_id = 1, name = _("PRIMARY CSL LT left outer - 50 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13065, value_down = 13, cockpit_device_id = 1, name = _("PRIMARY CSL LT left outer - 75 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13065, value_down = 14, cockpit_device_id = 1, name = _("PRIMARY CSL LT left outer - 100 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13066, up = 13066, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PRIMARY CSL LT left inner - step up, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13066, up = 13066, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("PRIMARY CSL LT left inner - step down, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13066, value_down = 10, cockpit_device_id = 1, name = _("PRIMARY CSL LT left inner - 0 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13066, value_down = 11, cockpit_device_id = 1, name = _("PRIMARY CSL LT left inner - 25 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13066, value_down = 12, cockpit_device_id = 1, name = _("PRIMARY CSL LT left inner - 50 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13066, value_down = 13, cockpit_device_id = 1, name = _("PRIMARY CSL LT left inner - 75 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13066, value_down = 14, cockpit_device_id = 1, name = _("PRIMARY CSL LT left inner - 100 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13067, up = 13067, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("INTEGRAL LT CENTER - step up, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13067, up = 13067, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("INTEGRAL LT CENTER - step down, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13067, value_down = 10, cockpit_device_id = 1, name = _("INTEGRAL LT CENTER - 0 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13067, value_down = 11, cockpit_device_id = 1, name = _("INTEGRAL LT CENTER - 25 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13067, value_down = 12, cockpit_device_id = 1, name = _("INTEGRAL LT CENTER - 50 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13067, value_down = 13, cockpit_device_id = 1, name = _("INTEGRAL LT CENTER - 75 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13067, value_down = 14, cockpit_device_id = 1, name = _("INTEGRAL LT CENTER - 100 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13068, up = 13068, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PRIMARY CSL LT right outer - step up, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13068, up = 13068, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("PRIMARY CSL LT right outer - step down, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13068, value_down = 10, cockpit_device_id = 1, name = _("PRIMARY CSL LT right outer - 0 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13068, value_down = 11, cockpit_device_id = 1, name = _("PRIMARY CSL LT right outer - 25 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13068, value_down = 12, cockpit_device_id = 1, name = _("PRIMARY CSL LT right outer - 50 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13068, value_down = 13, cockpit_device_id = 1, name = _("PRIMARY CSL LT right outer - 75 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13068, value_down = 14, cockpit_device_id = 1, name = _("PRIMARY CSL LT right outer - 100 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13069, up = 13069, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("PRIMARY CSL LT right inner - step up, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13069, up = 13069, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("PRIMARY CSL LT right inner - step down, hold = fast"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13069, value_down = 10, cockpit_device_id = 1, name = _("PRIMARY CSL LT right inner - 0 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13069, value_down = 11, cockpit_device_id = 1, name = _("PRIMARY CSL LT right inner - 25 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13069, value_down = 12, cockpit_device_id = 1, name = _("PRIMARY CSL LT right inner - 50 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13069, value_down = 13, cockpit_device_id = 1, name = _("PRIMARY CSL LT right inner - 75 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13069, value_down = 14, cockpit_device_id = 1, name = _("PRIMARY CSL LT right inner - 100 %"), category = _("Overhead Lights") }
n[#n + 1] = { down = 13071, value_down = 1, cockpit_device_id = 1, name = _("FIRE DETR 1 - step up"), category = _("Fire Protection") }
n[#n + 1] = { down = 13071, value_down = 2, cockpit_device_id = 1, name = _("FIRE DETR 1 - step down"), category = _("Fire Protection") }
n[#n + 1] = { down = 13071, value_down = 10, cockpit_device_id = 1, name = _("FIRE DETR 1 - LOOP B"), category = _("Fire Protection") }
n[#n + 1] = { down = 13071, value_down = 11, cockpit_device_id = 1, name = _("FIRE DETR 1 - NORM"), category = _("Fire Protection") }
n[#n + 1] = { down = 13071, value_down = 12, cockpit_device_id = 1, name = _("FIRE DETR 1 - LOOP A"), category = _("Fire Protection") }
n[#n + 1] = { down = 13072, value_down = 1, cockpit_device_id = 1, name = _("FIRE DETR 2 - step up"), category = _("Fire Protection") }
n[#n + 1] = { down = 13072, value_down = 2, cockpit_device_id = 1, name = _("FIRE DETR 2 - step down"), category = _("Fire Protection") }
n[#n + 1] = { down = 13072, value_down = 10, cockpit_device_id = 1, name = _("FIRE DETR 2 - LOOP B"), category = _("Fire Protection") }
n[#n + 1] = { down = 13072, value_down = 11, cockpit_device_id = 1, name = _("FIRE DETR 2 - NORM"), category = _("Fire Protection") }
n[#n + 1] = { down = 13072, value_down = 12, cockpit_device_id = 1, name = _("FIRE DETR 2 - LOOP A"), category = _("Fire Protection") }
n[#n + 1] = { down = 13073, value_down = 1, cockpit_device_id = 1, name = _("FIRE DETR 3 - step up"), category = _("Fire Protection") }
n[#n + 1] = { down = 13073, value_down = 2, cockpit_device_id = 1, name = _("FIRE DETR 3 - step down"), category = _("Fire Protection") }
n[#n + 1] = { down = 13073, value_down = 10, cockpit_device_id = 1, name = _("FIRE DETR 3 - LOOP B"), category = _("Fire Protection") }
n[#n + 1] = { down = 13073, value_down = 11, cockpit_device_id = 1, name = _("FIRE DETR 3 - NORM"), category = _("Fire Protection") }
n[#n + 1] = { down = 13073, value_down = 12, cockpit_device_id = 1, name = _("FIRE DETR 3 - LOOP A"), category = _("Fire Protection") }
n[#n + 1] = { down = 13074, value_down = 1, cockpit_device_id = 1, name = _("FIRE DETR 4 - step up"), category = _("Fire Protection") }
n[#n + 1] = { down = 13074, value_down = 2, cockpit_device_id = 1, name = _("FIRE DETR 4 - step down"), category = _("Fire Protection") }
n[#n + 1] = { down = 13074, value_down = 10, cockpit_device_id = 1, name = _("FIRE DETR 4 - LOOP B"), category = _("Fire Protection") }
n[#n + 1] = { down = 13074, value_down = 11, cockpit_device_id = 1, name = _("FIRE DETR 4 - NORM"), category = _("Fire Protection") }
n[#n + 1] = { down = 13074, value_down = 12, cockpit_device_id = 1, name = _("FIRE DETR 4 - LOOP A"), category = _("Fire Protection") }
n[#n + 1] = { down = 13083, value_down = 1, cockpit_device_id = 1, name = _("FIRE DETR L APU - step up"), category = _("Fire Protection") }
n[#n + 1] = { down = 13083, value_down = 2, cockpit_device_id = 1, name = _("FIRE DETR L APU - step down"), category = _("Fire Protection") }
n[#n + 1] = { down = 13083, value_down = 10, cockpit_device_id = 1, name = _("FIRE DETR L APU - LOOP B"), category = _("Fire Protection") }
n[#n + 1] = { down = 13083, value_down = 11, cockpit_device_id = 1, name = _("FIRE DETR L APU - NORM"), category = _("Fire Protection") }
n[#n + 1] = { down = 13083, value_down = 12, cockpit_device_id = 1, name = _("FIRE DETR L APU - LOOP A"), category = _("Fire Protection") }
n[#n + 1] = { down = 13084, value_down = 1, cockpit_device_id = 1, name = _("FIRE DETR R APU - step up"), category = _("Fire Protection") }
n[#n + 1] = { down = 13084, value_down = 2, cockpit_device_id = 1, name = _("FIRE DETR R APU - step down"), category = _("Fire Protection") }
n[#n + 1] = { down = 13084, value_down = 10, cockpit_device_id = 1, name = _("FIRE DETR R APU - LOOP B"), category = _("Fire Protection") }
n[#n + 1] = { down = 13084, value_down = 11, cockpit_device_id = 1, name = _("FIRE DETR R APU - NORM"), category = _("Fire Protection") }
n[#n + 1] = { down = 13084, value_down = 12, cockpit_device_id = 1, name = _("FIRE DETR R APU - LOOP A"), category = _("Fire Protection") }
n[#n + 1] = { down = 13085, up = 13085, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("FIRE DETR TEST"), category = _("Fire Protection") }
n[#n + 1] = { down = 13090, value_down = 1, cockpit_device_id = 1, name = _("OWF FIRE DETR L - step up"), category = _("Fire Protection") }
n[#n + 1] = { down = 13090, value_down = 2, cockpit_device_id = 1, name = _("OWF FIRE DETR L - step down"), category = _("Fire Protection") }
n[#n + 1] = { down = 13090, value_down = 10, cockpit_device_id = 1, name = _("OWF FIRE DETR L - LOOP B"), category = _("Fire Protection") }
n[#n + 1] = { down = 13090, value_down = 11, cockpit_device_id = 1, name = _("OWF FIRE DETR L - NORM"), category = _("Fire Protection") }
n[#n + 1] = { down = 13090, value_down = 12, cockpit_device_id = 1, name = _("OWF FIRE DETR L - LOOP A"), category = _("Fire Protection") }
n[#n + 1] = { down = 13091, value_down = 1, cockpit_device_id = 1, name = _("OWF FIRE DETR R - step up"), category = _("Fire Protection") }
n[#n + 1] = { down = 13091, value_down = 2, cockpit_device_id = 1, name = _("OWF FIRE DETR R - step down"), category = _("Fire Protection") }
n[#n + 1] = { down = 13091, value_down = 10, cockpit_device_id = 1, name = _("OWF FIRE DETR R - LOOP B"), category = _("Fire Protection") }
n[#n + 1] = { down = 13091, value_down = 11, cockpit_device_id = 1, name = _("OWF FIRE DETR R - NORM"), category = _("Fire Protection") }
n[#n + 1] = { down = 13091, value_down = 12, cockpit_device_id = 1, name = _("OWF FIRE DETR R - LOOP A"), category = _("Fire Protection") }
n[#n + 1] = { down = 13099, value_down = 3, cockpit_device_id = 1, name = _("ENG BLEED AIR 1 - toggle"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13099, value_down = 10, cockpit_device_id = 1, name = _("ENG BLEED AIR 1 - ON"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13099, value_down = 11, cockpit_device_id = 1, name = _("ENG BLEED AIR 1 - OFF"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13100, value_down = 3, cockpit_device_id = 1, name = _("ENG BLEED AIR 2 - toggle"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13100, value_down = 10, cockpit_device_id = 1, name = _("ENG BLEED AIR 2 - ON"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13100, value_down = 11, cockpit_device_id = 1, name = _("ENG BLEED AIR 2 - OFF"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13101, value_down = 3, cockpit_device_id = 1, name = _("ENG BLEED AIR 3 - toggle"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13101, value_down = 10, cockpit_device_id = 1, name = _("ENG BLEED AIR 3 - ON"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13101, value_down = 11, cockpit_device_id = 1, name = _("ENG BLEED AIR 3 - OFF"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13102, value_down = 3, cockpit_device_id = 1, name = _("ENG BLEED AIR 4 - toggle"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13102, value_down = 10, cockpit_device_id = 1, name = _("ENG BLEED AIR 4 - ON"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13102, value_down = 11, cockpit_device_id = 1, name = _("ENG BLEED AIR 4 - OFF"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13103, value_down = 3, cockpit_device_id = 1, name = _("AIR SOURCE 1 - toggle"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13103, value_down = 10, cockpit_device_id = 1, name = _("AIR SOURCE 1 - ON"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13103, value_down = 11, cockpit_device_id = 1, name = _("AIR SOURCE 1 - OFF"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13104, value_down = 3, cockpit_device_id = 1, name = _("AIR SOURCE 2 - toggle"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13104, value_down = 10, cockpit_device_id = 1, name = _("AIR SOURCE 2 - ON"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13104, value_down = 11, cockpit_device_id = 1, name = _("AIR SOURCE 2 - OFF"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13106, value_down = 3, cockpit_device_id = 1, name = _("AIR SOURCE CREW - toggle"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13106, value_down = 10, cockpit_device_id = 1, name = _("AIR SOURCE CREW - NORM"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13106, value_down = 11, cockpit_device_id = 1, name = _("AIR SOURCE CREW - ALTER"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13107, value_down = 1, cockpit_device_id = 1, name = _("AVIONICS AIR FWD - step up"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13107, value_down = 2, cockpit_device_id = 1, name = _("AVIONICS AIR FWD - step down"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13107, value_down = 10, cockpit_device_id = 1, name = _("AVIONICS AIR FWD - NORM"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13107, value_down = 11, cockpit_device_id = 1, name = _("AVIONICS AIR FWD - OFF"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13107, value_down = 12, cockpit_device_id = 1, name = _("AVIONICS AIR FWD - RAM"), category = _("Overhead Air & Anti-Ice") }
n[#n + 1] = { down = 13121, value_down = 3, cockpit_device_id = 1, name = _("APU L DRIVE - toggle"), category = _("Engines & APU") }
n[#n + 1] = { down = 13121, value_down = 10, cockpit_device_id = 1, name = _("APU L DRIVE - 2 ADS COUPLE"), category = _("Engines & APU") }
n[#n + 1] = { down = 13121, value_down = 11, cockpit_device_id = 1, name = _("APU L DRIVE - DECOUPLE"), category = _("Engines & APU") }
n[#n + 1] = { down = 13122, value_down = 3, cockpit_device_id = 1, name = _("APU CRSVR AIR - toggle"), category = _("Engines & APU") }
n[#n + 1] = { down = 13122, value_down = 10, cockpit_device_id = 1, name = _("APU CRSVR AIR - ON"), category = _("Engines & APU") }
n[#n + 1] = { down = 13122, value_down = 11, cockpit_device_id = 1, name = _("APU CRSVR AIR - OFF"), category = _("Engines & APU") }
n[#n + 1] = { down = 13123, value_down = 3, cockpit_device_id = 1, name = _("APU R DRIVE - toggle"), category = _("Engines & APU") }
n[#n + 1] = { down = 13123, value_down = 10, cockpit_device_id = 1, name = _("APU R DRIVE - 4 ADS COUPLE"), category = _("Engines & APU") }
n[#n + 1] = { down = 13123, value_down = 11, cockpit_device_id = 1, name = _("APU R DRIVE - DECOUPLE"), category = _("Engines & APU") }
n[#n + 1] = { down = 13124, value_down = 3, cockpit_device_id = 1, name = _("APU L BLEED AIR - toggle"), category = _("Engines & APU") }
n[#n + 1] = { down = 13124, value_down = 10, cockpit_device_id = 1, name = _("APU L BLEED AIR - ON"), category = _("Engines & APU") }
n[#n + 1] = { down = 13124, value_down = 11, cockpit_device_id = 1, name = _("APU L BLEED AIR - OFF"), category = _("Engines & APU") }
n[#n + 1] = { down = 13125, value_down = 3, cockpit_device_id = 1, name = _("APU R BLEED AIR - toggle"), category = _("Engines & APU") }
n[#n + 1] = { down = 13125, value_down = 10, cockpit_device_id = 1, name = _("APU R BLEED AIR - ON"), category = _("Engines & APU") }
n[#n + 1] = { down = 13125, value_down = 11, cockpit_device_id = 1, name = _("APU R BLEED AIR - OFF"), category = _("Engines & APU") }
n[#n + 1] = { down = 13126, value_down = 1, cockpit_device_id = 1, name = _("APU MODE L - step up"), category = _("Engines & APU") }
n[#n + 1] = { down = 13126, value_down = 2, cockpit_device_id = 1, name = _("APU MODE L - step down"), category = _("Engines & APU") }
n[#n + 1] = { down = 13126, value_down = 10, cockpit_device_id = 1, name = _("APU MODE L - START"), category = _("Engines & APU") }
n[#n + 1] = { down = 13126, value_down = 11, cockpit_device_id = 1, name = _("APU MODE L - RUN"), category = _("Engines & APU") }
n[#n + 1] = { down = 13126, value_down = 12, cockpit_device_id = 1, name = _("APU MODE L - OFF"), category = _("Engines & APU") }
n[#n + 1] = { down = 13127, value_down = 1, cockpit_device_id = 1, name = _("APU MODE R - step up"), category = _("Engines & APU") }
n[#n + 1] = { down = 13127, value_down = 2, cockpit_device_id = 1, name = _("APU MODE R - step down"), category = _("Engines & APU") }
n[#n + 1] = { down = 13127, value_down = 10, cockpit_device_id = 1, name = _("APU MODE R - START"), category = _("Engines & APU") }
n[#n + 1] = { down = 13127, value_down = 11, cockpit_device_id = 1, name = _("APU MODE R - RUN"), category = _("Engines & APU") }
n[#n + 1] = { down = 13127, value_down = 12, cockpit_device_id = 1, name = _("APU MODE R - OFF"), category = _("Engines & APU") }
n[#n + 1] = { down = 13244, up = 13244, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("ICS MASTER - step up, hold = fast"), category = _("Radio & ICS") }
n[#n + 1] = { down = 13244, up = 13244, value_down = 2, value_up = 0, cockpit_device_id = 1, name = _("ICS MASTER - step down, hold = fast"), category = _("Radio & ICS") }
n[#n + 1] = { down = 13244, value_down = 10, cockpit_device_id = 1, name = _("ICS MASTER - 0 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 13244, value_down = 11, cockpit_device_id = 1, name = _("ICS MASTER - 25 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 13244, value_down = 12, cockpit_device_id = 1, name = _("ICS MASTER - 50 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 13244, value_down = 13, cockpit_device_id = 1, name = _("ICS MASTER - 75 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 13244, value_down = 14, cockpit_device_id = 1, name = _("ICS MASTER - 100 %"), category = _("Radio & ICS") }
n[#n + 1] = { down = 13245, value_down = 3, cockpit_device_id = 1, name = _("HDG SEL - toggle"), category = _("Side Console") }
n[#n + 1] = { down = 13245, value_down = 10, cockpit_device_id = 1, name = _("HDG SEL - INS"), category = _("Side Console") }
n[#n + 1] = { down = 13245, value_down = 11, cockpit_device_id = 1, name = _("HDG SEL - GSS"), category = _("Side Console") }
n[#n + 1] = { down = 13246, value_down = 3, cockpit_device_id = 1, name = _("ADC SEL - toggle"), category = _("Side Console") }
n[#n + 1] = { down = 13246, value_down = 10, cockpit_device_id = 1, name = _("ADC SEL - 1"), category = _("Side Console") }
n[#n + 1] = { down = 13246, value_down = 11, cockpit_device_id = 1, name = _("ADC SEL - 2"), category = _("Side Console") }
n[#n + 1] = { down = 13247, value_down = 3, cockpit_device_id = 1, name = _("FDC - toggle"), category = _("Side Console") }
n[#n + 1] = { down = 13247, value_down = 10, cockpit_device_id = 1, name = _("FDC - OFF"), category = _("Side Console") }
n[#n + 1] = { down = 13247, value_down = 11, cockpit_device_id = 1, name = _("FDC - NORM"), category = _("Side Console") }
n[#n + 1] = { down = 13751, up = 13751, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCREEN BACK"), category = _("Center Display") }
n[#n + 1] = { down = 13752, up = 13752, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCREEN previous page"), category = _("Center Display") }
n[#n + 1] = { down = 13753, up = 13753, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCREEN next page"), category = _("Center Display") }
n[#n + 1] = { down = 13754, up = 13754, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCREEN brightness -"), category = _("Center Display") }
n[#n + 1] = { down = 13755, up = 13755, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCREEN brightness +"), category = _("Center Display") }
n[#n + 1] = { down = 13756, up = 13756, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCREEN CHKLIST tab"), category = _("Center Display") }
n[#n + 1] = { down = 13757, up = 13757, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCREEN FAULTS tab"), category = _("Center Display") }
n[#n + 1] = { down = 13758, up = 13758, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCREEN DATA tab"), category = _("Center Display") }
n[#n + 1] = { down = 13759, up = 13759, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCREEN MEMO tab"), category = _("Center Display") }
n[#n + 1] = { down = 13760, up = 13760, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCREEN AIRPORTS tab"), category = _("Center Display") }
n[#n + 1] = { down = 13761, up = 13761, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCREEN CHARTS tab"), category = _("Center Display") }
n[#n + 1] = { down = 13762, up = 13762, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCREEN MAP tab"), category = _("Center Display") }
n[#n + 1] = { down = 13763, up = 13763, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("SCREEN ROUTE tab"), category = _("Center Display") }
n[#n + 1] = { down = 13609, up = 13609, value_down = 1, value_up = 0, cockpit_device_id = 1, name = _("DASHBOARD STATUETTE, touch"), category = _("Crew") }
r.axisCommands[#r.axisCommands + 1] = { action = 10167, cockpit_device_id = 1, name = _("CURSOR horizontal axis"), category = _("MFD Cursor") }
r.axisCommands[#r.axisCommands + 1] = { action = 10168, cockpit_device_id = 1, name = _("CURSOR vertical axis"), category = _("MFD Cursor") }
r.axisCommands[#r.axisCommands + 1] = { action = 15011, cockpit_device_id = 1, name = _("WING SWEEP lever - lever"), category = _("Throttles") }
r.axisCommands[#r.axisCommands + 1] = { action = 15402, cockpit_device_id = 1, name = _("BARO - turns with the axis"), category = _("PFR Command Set") }
r.axisCommands[#r.axisCommands + 1] = { action = 15403, cockpit_device_id = 1, name = _("SELECT (what SET changes) - selects the position"), category = _("PFR Command Set") }
r.axisCommands[#r.axisCommands + 1] = { action = 15405, cockpit_device_id = 1, name = _("HEADING - turns with the axis"), category = _("PFR Command Set") }
r.axisCommands[#r.axisCommands + 1] = { action = 15406, cockpit_device_id = 1, name = _("COURSE - turns with the axis"), category = _("PFR Command Set") }
r.axisCommands[#r.axisCommands + 1] = { action = 15408, cockpit_device_id = 1, name = _("FLT DIR MODE - selects the position"), category = _("Flight Director") }
r.axisCommands[#r.axisCommands + 1] = { action = 15421, cockpit_device_id = 1, name = _("STBY ALTM setting - absolute"), category = _("Standby Instruments") }
r.axisCommands[#r.axisCommands + 1] = { action = 15422, cockpit_device_id = 1, name = _("GS TAS SEL - selects the position"), category = _("Standby Instruments") }
r.axisCommands[#r.axisCommands + 1] = { action = 15437, cockpit_device_id = 1, name = _("CG SET - absolute"), category = _("Fuel & CG") }
r.axisCommands[#r.axisCommands + 1] = { action = 15465, cockpit_device_id = 1, name = _("SEL TK - selects the position"), category = _("Fuel & CG") }
r.axisCommands[#r.axisCommands + 1] = { action = 15470, cockpit_device_id = 1, name = _("SET CLR - selects the position"), category = _("Terrain Following") }
r.axisCommands[#r.axisCommands + 1] = { action = 15472, cockpit_device_id = 1, name = _("RIDE - selects the position"), category = _("Terrain Following") }
r.axisCommands[#r.axisCommands + 1] = { action = 15476, cockpit_device_id = 1, name = _("RNG - selects the position"), category = _("Terrain Following") }
r.axisCommands[#r.axisCommands + 1] = { action = 15477, cockpit_device_id = 1, name = _("CLR PLN - selects the position"), category = _("Terrain Following") }
r.axisCommands[#r.axisCommands + 1] = { action = 15478, cockpit_device_id = 1, name = _("ILS FREQ left knob - selects the position"), category = _("TACAN & ILS") }
r.axisCommands[#r.axisCommands + 1] = { action = 15479, cockpit_device_id = 1, name = _("ILS FREQ right knob - selects the position"), category = _("TACAN & ILS") }
r.axisCommands[#r.axisCommands + 1] = { action = 15481, cockpit_device_id = 1, name = _("RAD ALT CHAN - selects the position"), category = _("Terrain Following") }
r.axisCommands[#r.axisCommands + 1] = { action = 15483, cockpit_device_id = 1, name = _("IFF CODE - selects the position"), category = _("IFF") }
r.axisCommands[#r.axisCommands + 1] = { action = 15486, cockpit_device_id = 1, name = _("IFF MASTER - selects the position"), category = _("IFF") }
r.axisCommands[#r.axisCommands + 1] = { action = 15494, cockpit_device_id = 1, name = _("MODE 1 digit 1 - selects the position"), category = _("IFF") }
r.axisCommands[#r.axisCommands + 1] = { action = 15495, cockpit_device_id = 1, name = _("MODE 1 digit 2 - selects the position"), category = _("IFF") }
r.axisCommands[#r.axisCommands + 1] = { action = 15496, cockpit_device_id = 1, name = _("MODE 3/A digit 1 - selects the position"), category = _("IFF") }
r.axisCommands[#r.axisCommands + 1] = { action = 15497, cockpit_device_id = 1, name = _("MODE 3/A digit 2 - selects the position"), category = _("IFF") }
r.axisCommands[#r.axisCommands + 1] = { action = 15498, cockpit_device_id = 1, name = _("MODE 3/A digit 3 - selects the position"), category = _("IFF") }
r.axisCommands[#r.axisCommands + 1] = { action = 15499, cockpit_device_id = 1, name = _("MODE 3/A digit 4 - selects the position"), category = _("IFF") }
r.axisCommands[#r.axisCommands + 1] = { action = 15503, cockpit_device_id = 1, name = _("TCN CHANNEL tens - selects the position"), category = _("TACAN & ILS") }
r.axisCommands[#r.axisCommands + 1] = { action = 15506, cockpit_device_id = 1, name = _("TCN CHANNEL units - selects the position"), category = _("TACAN & ILS") }
r.axisCommands[#r.axisCommands + 1] = { action = 15507, cockpit_device_id = 1, name = _("TCN MODE - selects the position"), category = _("TACAN & ILS") }
r.axisCommands[#r.axisCommands + 1] = { action = 15522, cockpit_device_id = 1, name = _("ALTER WG SWP - selects the position"), category = _("Flight Control Panel") }
r.axisCommands[#r.axisCommands + 1] = { action = 15526, cockpit_device_id = 1, name = _("UHF 1 CHAN - turns with the axis"), category = _("Radio & ICS") }
r.axisCommands[#r.axisCommands + 1] = { action = 15527, cockpit_device_id = 1, name = _("UHF 1 FUNCTION - selects the position"), category = _("Radio & ICS") }
r.axisCommands[#r.axisCommands + 1] = { action = 15528, cockpit_device_id = 1, name = _("UHF 1 MODE - selects the position"), category = _("Radio & ICS") }
r.axisCommands[#r.axisCommands + 1] = { action = 15695, cockpit_device_id = 1, name = _("ICS UHF 1 - absolute"), category = _("Radio & ICS") }
r.axisCommands[#r.axisCommands + 1] = { action = 15696, cockpit_device_id = 1, name = _("ICS UHF 2 - absolute"), category = _("Radio & ICS") }
r.axisCommands[#r.axisCommands + 1] = { action = 15698, cockpit_device_id = 1, name = _("ICS TFR/TANKER - absolute"), category = _("Radio & ICS") }
r.axisCommands[#r.axisCommands + 1] = { action = 15705, cockpit_device_id = 1, name = _("ICS XMIT - selects the position"), category = _("Radio & ICS") }
r.axisCommands[#r.axisCommands + 1] = { action = 15794, cockpit_device_id = 1, name = _("SET - spring axis"), category = _("PFR Command Set") }
r.axisCommands[#r.axisCommands + 1] = { action = 17029, cockpit_device_id = 1, name = _("VOLTAGE/FREQ - selects the position"), category = _("Overhead Electrical") }
r.axisCommands[#r.axisCommands + 1] = { action = 17033, cockpit_device_id = 1, name = _("AR LT EXT - absolute"), category = _("Air Refueling") }
r.axisCommands[#r.axisCommands + 1] = { action = 17034, cockpit_device_id = 1, name = _("AR LT ANNUNCIATOR - absolute"), category = _("Air Refueling") }
r.axisCommands[#r.axisCommands + 1] = { action = 17035, cockpit_device_id = 1, name = _("AR LT SLIPWAY - absolute"), category = _("Air Refueling") }
r.axisCommands[#r.axisCommands + 1] = { action = 17057, cockpit_device_id = 1, name = _("FLOODS INST OVHD - absolute"), category = _("Overhead Lights") }
r.axisCommands[#r.axisCommands + 1] = { action = 17058, cockpit_device_id = 1, name = _("FLOODS PED SIDE CSL - absolute"), category = _("Overhead Lights") }
r.axisCommands[#r.axisCommands + 1] = { action = 17061, cockpit_device_id = 1, name = _("INTEGRAL LT PILOT AFCS - absolute"), category = _("Overhead Lights") }
r.axisCommands[#r.axisCommands + 1] = { action = 17062, cockpit_device_id = 1, name = _("INTEGRAL LT OVHD - absolute"), category = _("Overhead Lights") }
r.axisCommands[#r.axisCommands + 1] = { action = 17063, cockpit_device_id = 1, name = _("INTEGRAL LT PED - absolute"), category = _("Overhead Lights") }
r.axisCommands[#r.axisCommands + 1] = { action = 17064, cockpit_device_id = 1, name = _("INTEGRAL LT COPILOT AFCS - absolute"), category = _("Overhead Lights") }
r.axisCommands[#r.axisCommands + 1] = { action = 17065, cockpit_device_id = 1, name = _("PRIMARY CSL LT left outer - absolute"), category = _("Overhead Lights") }
r.axisCommands[#r.axisCommands + 1] = { action = 17066, cockpit_device_id = 1, name = _("PRIMARY CSL LT left inner - absolute"), category = _("Overhead Lights") }
r.axisCommands[#r.axisCommands + 1] = { action = 17067, cockpit_device_id = 1, name = _("INTEGRAL LT CENTER - absolute"), category = _("Overhead Lights") }
r.axisCommands[#r.axisCommands + 1] = { action = 17068, cockpit_device_id = 1, name = _("PRIMARY CSL LT right outer - absolute"), category = _("Overhead Lights") }
r.axisCommands[#r.axisCommands + 1] = { action = 17069, cockpit_device_id = 1, name = _("PRIMARY CSL LT right inner - absolute"), category = _("Overhead Lights") }
r.axisCommands[#r.axisCommands + 1] = { action = 17244, cockpit_device_id = 1, name = _("ICS MASTER - absolute"), category = _("Radio & ICS") }
r.axisCommands[#r.axisCommands + 1] = { action = 18000, cockpit_device_id = 1, name = _("SPEED BRAKE"), category = _("Throttles") }
return r
