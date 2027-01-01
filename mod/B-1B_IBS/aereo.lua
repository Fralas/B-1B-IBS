-- Aereo "B-1B IBS": modello esterno proprio (Shapes/B-1B_IBS_EXT.edm), indipendente dal B-1B di DCS.
-- Pesi, dimensioni e spinta: valori pubblicati del B-1B. Il volo del giocatore usa bin/B1B_IBS_FM.dll; la tabella SFM_Data serve solo agli aerei guidati da DCS ed e' una stima.
local kN = 1000
local MIL, AB = 4 * 77.4 * kN, 4 * 136.9 * kN          -- 4 x F101-GE-102 al livello del mare

local function ugello(z)
	return { pos = { -9.9, -1.42, z }, elevation = 0, diameter = 1.25, exhaust_length_ab = 9, exhaust_length_ab_K = 0.76, smokiness_level = 0.05 }
end

-- Quattro posti, nell'ordine di Views.lua e di seat_points: pilota, copilota, DSO (guerra elettronica), OSO (armamento).
-- "role" e' una delle parole che DCS conosce; il nome mostrato e' role_display_name.
local function posto(i, x, z, ruolo, nome)
	return { ejection_seat_name = 17, drop_canopy_name = 0, pos = { x, 1.0, z }, canopy_pos = { x, 1.8, z }, canopy_arg = 38, pilot_body_arg = 50, bailout_arg = -1, ejection_added_speed = { -3, 15, 0 }, ejection_order = i, can_be_playable = true, role = ruolo, role_display_name = nome }
end

-- spinta relativa al variare del Mach (stima)
local righe = {}
for _, r in ipairs { { 0, 1, 1 }, { 0.2, 0.93, 0.98 }, { 0.4, 0.88, 0.98 }, { 0.6, 0.86, 1.02 }, { 0.7, 0.86, 1.05 }, { 0.8, 0.86, 1.09 }, { 0.9, 0.85, 1.13 }, { 1.0, 0.82, 1.16 }, { 1.1, 0.77, 1.17 }, { 1.2, 0.70, 1.16 }, { 1.3, 0.60, 1.10 }, { 1.5, 0.40, 0.90 } } do
	righe[#righe + 1] = { r[1], r[2] * MIL, r[3] * AB }
end

-- Zone di danno: indice DCS -> robustezza (stime mie; 55, la coda, e' la piu' vicina all'esca e regge tre scoppi; stessi numeri in fm/dcs.cpp). Solo quelle che hanno un volume nel modello.
local danno = {}
for zona, robustezza in pairs { [0] = 10, [9] = 14, [35] = 14, [36] = 14, [55] = 24, [83] = 6, [84] = 8, [85] = 8, [98] = 200 } do danno[zona] = { critical_damage = robustezza, args = {} } end

local guasti = {}
for i, g in ipairs { { "asc", "ASC" }, { "autopilot", "AUTOPILOT" }, { "hydro", "HYDRO" }, { "l_engine", "L-ENGINE" }, { "r_engine", "R-ENGINE" }, { "radar", "RADAR" }, { "rws", "RWS" }, { "ecm", "ECM" }, { "mfd", "MFD" }, { "scas_pitch", "SCAS PITCH" }, { "scas_roll", "SCAS ROLL" }, { "scas_yaw", "SCAS YAW" }, { "gen_1", "GENERATOR 1" }, { "gen_2", "GENERATOR 2" }, { "gen_4", "GENERATOR 4" }, { "apu_l", "APU L" }, { "apu_r", "APU R" }, { "fcgms", "FCGMS" }, { "xfer_pump", "FUEL TRANS PUMP 4" }, { "fuel_leak", "FUEL LEAK L WING" } } do
	guasti[i] = { id = g[1], label = _(g[2]), enable = false, hh = 0, mm = 0, mmint = 1, prob = 100 }
end

-- stive: elenco provvisorio in avio/stive.lua
local STIVE, stazioni = dofile(current_mod_path .. "/Cockpit/Scripts/avio/stive.lua"), {}
-- attacchi TAMBURO_1..3: girano con gli argomenti 246-248, a zero stanno nel punto x, y di stive.lua
for i, s in ipairs(STIVE.STIVE) do stazioni[i] = pylon(i, 2, s.x, s.y, 0, { connector = "TAMBURO_" .. i, use_full_connector_position = true, DisplayName = s.n }, STIVE.ammessi(i)) end

-- un posto = una stazione (5-88), per mescolare oggetti nella stessa stiva dalla schermata di carico
for i, s in ipairs(STIVE.STIVE) do for k = 1, STIVE.POSTI do local l = STIVE.del_posto(i, k); if #l > 0 then local n = STIVE.stazione(i, k); stazioni[n] = pylon(n, 2, s.x, s.y, 0, { connector = "TAMBURO_" .. i, use_full_connector_position = true, DisplayName = s.n .. " " .. k }, l) end end end

-- pod di puntamento: carico esterno, dichiarato in atp_carico.lua
local POD = STIVE.POD; stazioni[POD.staz] = pylon(POD.staz, 0, POD.x, POD.y, POD.z, { connector = "ATTACCO_ATP", use_full_connector_position = true, DisplayName = POD.n }, { { CLSID = POD.id } })

add_aircraft {
	Name             = "B-1B_IBS",
	DisplayName      = _("B-1B IBS"),
	HumanCockpit     = true,
	HumanCockpitPath = current_mod_path .. "/Cockpit/Scripts/",
	Picture          = "",
	Rate             = 70,
	Shape            = "B-1B_IBS_EXT",
	WorldID          = WSTYPE_PLACEHOLDER,

	shape_table_data = {
		{
			file = "B-1B_IBS_EXT", life = 40, vis = 3, desrt = "Fighter-2-crush", fire = { 300, 4 },
			username = "B-1B_IBS", index = WSTYPE_PLACEHOLDER, classname = "lLandPlane", positioning = "BYNORMAL",
		},
	},

	effects_presets = { { effect = "OVERWING_VAPOR", file = current_mod_path .. "/Effects/B-1B_IBS_vapore.lua", preset = "B1B_IBS" } },

	mapclasskey = "P0091000027",
	attribute   = { wsType_Air, wsType_Airplane, wsType_F_Bomber, WSTYPE_PLACEHOLDER, "Strategic bombers", "Refuelable" },
	Categories  = {},
	Countries   = { "USA" },

	M_empty = 87090, M_nominal = 148000, M_max = 216365, M_fuel_max = 92794,
	H_max = 18000, average_fuel_consumption = 0.35,
	CAS_min = 75, V_opt = 250, V_take_off = 88, V_land = 80,
	V_max_sea_level = 320, V_max_h = 369, Mach_max = 1.25, Vy_max = 40,
	AOA_take_off = 0.14, bank_angle_max = 60, Ny_min = -1, Ny_max = 3, Ny_max_e = 2.5,
	range = 9400, RCS = 10, crew_size = 4, crew_stations = "HumanOrchestra",
	has_afteburner = true, has_speedbrake = true, radar_can_see_ground = true,
	detection_range_max = 160, IR_emission_coeff = 2, IR_emission_coeff_ab = 5,
	length = 44.5, height = 10.36, wing_span = 41.7, wing_area = 181, wing_type = 1, flaps_maneuver = 0.5,
	wing_tip_pos = { -3.6, -0.8, 20.8 },
	thrust_sum_max = 31560, thrust_sum_ab = 55840, engines_count = 4,
	stores_number = 4 + 3 * STIVE.POSTI, tanker_type = 1, is_tanker = false, brakeshute_name = 0,
	air_refuel_receptacle_pos = { 20.06, 0.985, 0 },      -- centro della valvola nel modello esterno (RC in blender/esterno_presa.py)

	nose_gear_pos = { 15.99, -3.6, 0 },  nose_gear_wheel_diameter = 0.82, nose_gear_amortizer_direct_stroke = 0, nose_gear_amortizer_reversal_stroke = 0, nose_gear_amortizer_normal_weight_stroke = 0,
	main_gear_pos = { -1.9, -3.92, 2.01 }, main_gear_wheel_diameter = 1.17, main_gear_amortizer_direct_stroke = 0, main_gear_amortizer_reversal_stroke = 0, main_gear_amortizer_normal_weight_stroke = 0,
	tand_gear_max = 0.7,

	engines_nozzles = { ugello(-4.455), ugello(-2.8), ugello(2.8), ugello(4.455) },
	-- senza la sequenza "Bailout" del tettuccio DCS accetta il comando di eiezione ma non lancia nessuno
	mechanimations  = { Door0 = { { Transition = { "Close", "Open" }, Sequence = { { C = { { "Arg", 38, "to", 1, "in", 16 }, { "Arg", 249, "to", 1, "in", 16 } } } } }, { Transition = { "Open", "Close" }, Sequence = { { C = { { "Arg", 38, "to", 0, "in", 16 }, { "Arg", 249, "to", 0, "in", 16 } } } } }, { Transition = { "Any", "Bailout" }, Sequence = { { C = { { "JettisonCanopy", 0 } } } } } },
		Door1 = { DuplicateOf = "Door0" } },
	crew_members    = {
		posto(1, 17.31, -0.5207, "pilot", _("Pilot")),
		posto(2, 17.31, 0.5207, "copilot", _("Copilot")),
		posto(3, 14.97, -0.5588, "flight_officer", _("DSO")),
		posto(4, 14.97, 0.5588, "gunner", _("OSO")),
	},
	AddPropAircraft = {
		{
			id = "NetCrewControlPriority", control = "comboList", label = _("Aircraft Control Priority"), playerOnly = true,
			values = { { id = 0, dispName = _("Pilot") }, { id = 1, dispName = _("Copilot") }, { id = -1, dispName = _("Ask Always") }, { id = -2, dispName = _("Equally Responsible") } },
			defValue = 0, wCtrl = 150,
		},
	},
	fires_pos       = { { -2, 1, 0 }, { -1, -0.4, 5 }, { -1, -0.4, -5 }, { -2, -0.4, 9 }, { -2, -0.4, -9 }, { -2, -0.4, 14 }, { -2, -0.4, -14 }, { -8, -1.4, 3.6 }, { -8, -1.4, -3.6 }, { -4, 0.5, 0 }, { 4, 0.5, 0 } },

	CanopyGeometry = { azimuth = { -120, 120 }, elevation = { -20, 60 } },
	Sensors        = { RWR = "Abstract RWR" },
	-- Contromisure del DSO. Nomi veri: chaff AN/ALE-48 (cartucce RR-170/AL o RR-180/AL), flare AN/ALE-49 (MJU-23A/B), esca trainata AN/ALE-50(V)1 con 4 esche (designation-systems.net).
	-- Al massimo 528 cartucce in tutto, chaff e flare insieme (richiesta dell'utente, 31/12/2026): il totale e' quello del B-1B di DCS (480 + 48), la libera divisione fra i due tipi e' una SCELTA NOSTRA. Si regolano nella scheda EXCM PODS del carico (carico_vista.lua). Posizioni dei lanciatori: quelle del B-1B di DCS (CoreMods/tech/HeavyMetalCore/Database/Aircraft/B_1B.lua): lette, non copiate.
	passivCounterm = { CMDS_Edit = true, SingleChargeTotal = 528,
		chaff = { default = 480, increment = 1, chargeSz = 1 },
		flare = { default = 48, increment = 1, chargeSz = 1 } },
	chaff_flare_dispenser = {
		[1] = { dir = { 0, 1, 0 }, pos = { 14.10, 3.45, 0.581 } },
		[2] = { dir = { 0, 1, 0 }, pos = { 14.10, 3.45, -0.581 } },
		[3] = { dir = { 0, 1, 0 }, pos = { 13.5, 3.65, 0.574 } },
		[4] = { dir = { 0, 1, 0 }, pos = { 13.5, 3.65, -0.574 } },
	},
	Countermeasures = { ECM = "AN/ALQ-161" },      -- stesso nome usato dal B-1B di DCS: e' il disturbatore vero dell'aereo
	HumanRadio     = { frequency = 251.0, editable = true, minFrequency = 30, maxFrequency = 399.975, modulation = MODULATION_AM,
		rangeFrequency = { { min = 30, max = 87.975, modulation = MODULATION_FM }, { min = 118, max = 155.975, modulation = MODULATION_AM }, { min = 156, max = 173.975, modulation = MODULATION_FM }, { min = 225, max = 399.975, modulation = MODULATION_AM } } },
	panelRadio     = (function()      -- canali nel Mission Editor. UHF 1: 28 (tesi Gates); UHF 2: 20, come l'ARC-164
		local function canali(n, uno) local t = {}; for i = 1, n do t[i] = { name = _("Channel") .. " " .. i, default = i == 1 and uno or 225 + i, modulation = _("AM") } end; return t end
		return { { name = _("UHF 1 ARC-210"), range = { { min = 30, max = 87.975, modulation = MODULATION_FM }, { min = 118, max = 155.975, modulation = MODULATION_AM }, { min = 156, max = 173.975, modulation = MODULATION_FM }, { min = 225, max = 399.975, modulation = MODULATION_AM } }, channels = canali(28, 251) },
			{ name = _("UHF 2 ARC-164"), range = { { min = 225, max = 399.975, modulation = MODULATION_AM } }, channels = canali(20, 305) } } end)(),
	Failures       = guasti,
	Pylons         = stazioni,
	Tasks          = { aircraft_task(GroundAttack), aircraft_task(PinpointStrike), aircraft_task(RunwayAttack), aircraft_task(CAS), aircraft_task(Reconnaissance) },
	DefaultTask    = aircraft_task(GroundAttack),

	SFM_Data = {
		aerodynamics = {
			Cy0 = 0.1, Mzalfa = 5.0, Mzalfadt = 0.9, kjx = 3.2, kjz = 0.00125, Czbe = -0.014,
			cx_gear = 0.02, cx_flap = 0.05, cy_flap = 0.7, cx_brk = 0.03,
			--              M     Cx0    Cya    B      B4     Omx   Aldop  Cymax
			table_data = {
				{ 0.0, 0.0180, 0.095, 0.045, 0.010, 0.35, 14, 1.50 },
				{ 0.2, 0.0180, 0.095, 0.045, 0.010, 0.70, 14, 1.50 },
				{ 0.4, 0.0180, 0.095, 0.045, 0.010, 1.00, 14, 1.40 },
				{ 0.6, 0.0180, 0.092, 0.047, 0.012, 1.20, 13, 1.25 },
				{ 0.7, 0.0185, 0.088, 0.052, 0.015, 1.20, 12, 1.15 },
				{ 0.8, 0.0190, 0.080, 0.065, 0.020, 1.10, 12, 1.05 },
				{ 0.9, 0.0205, 0.070, 0.090, 0.040, 1.00, 12, 0.95 },
				{ 1.0, 0.0300, 0.062, 0.130, 0.080, 0.90, 12, 0.90 },
				{ 1.1, 0.0350, 0.058, 0.160, 0.120, 0.80, 11, 0.85 },
				{ 1.2, 0.0360, 0.055, 0.180, 0.150, 0.70, 11, 0.80 },
				{ 1.4, 0.0370, 0.050, 0.220, 0.200, 0.60, 10, 0.70 },
			},
		},
		engine = {
			Nmg = 65, MinRUD = 0, MaxRUD = 1, MaksRUD = 0.85, ForsRUD = 0.91, typeng = 1,
			hMaxEng = 18, dcx_eng = 0.0, cemax = 0.60, cefor = 2.30, dpdh_m = 14000, dpdh_f = 28000,
			table_data = righe,
		},
	},

	Damage      = danno,
	DamageParts = {},

	lights_data = {
		typename = "collection",
		lights = {
			-- i fasci e gli aloni sono luci del modello esterno, comandate dagli stessi argomenti (blender/esterno_luci.py): qui DCS sa solo quali argomenti accendere sugli aerei guidati dal computer
			[WOLALIGHT_SPOTS] = { typename = "collection", lights = { { typename = "argumentlight", argument = 208 }, { typename = "argumentlight", argument = 209 } } },
			[WOLALIGHT_TAXI_LIGHTS] = { typename = "collection", lights = { { typename = "argumentlight", argument = 210 } } },
			[WOLALIGHT_NAVLIGHTS] = { typename = "collection", lights = { { typename = "argumentlight", argument = 190 }, { typename = "argumentlight", argument = 191 }, { typename = "argumentlight", argument = 192 } } },
			[WOLALIGHT_STROBES] = { typename = "collection", lights = { { typename = "argnatostrobelight", argument = 193, controller = "VariablePatternStrobe", mode = "1 Flash", period = 1 } } },
			[WOLALIGHT_REFUEL_LIGHTS] = { typename = "collection", lights = { { typename = "argumentlight", argument = 200 }, { typename = "argumentlight", argument = 201 }, { typename = "argumentlight", argument = 202 } } },
		},
	},
}
