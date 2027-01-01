-- Sensore generico di DCS (avSimpleRadar) usato solo come fonte di tracce per la pagina LINK: la mod non riceve il vero Link 16.
local dev = GetSelf()
make_default_activity(1)
perfomance = {
	roll_compensation_limits = { math.rad(-180), math.rad(180) }, pitch_compensation_limits = { math.rad(-60), math.rad(60) },
	tracking_azimuth = { -math.rad(180), math.rad(180) }, tracking_elevation = { -math.rad(60), math.rad(60) },
	scan_volume_azimuth = math.rad(360), scan_volume_elevation = math.rad(120), scan_beam = math.rad(120), scan_speed = math.rad(360),
	max_available_distance = 250000, dead_zone = 500,
	ground_clutter = { sea = { 0, 0, 0 }, land = { 0, 0, 0 }, artificial = { 0, 0, 0 }, rays_density = 0.02, max_distance = 1000 },
}
function post_initialize() for n, v in pairs { RADAR_MODE = 1, RADAR_SCAN_ZONE_ORIGIN_AZIMUTH = 0, RADAR_SCAN_ZONE_ORIGIN_ELEVATION = 0 } do get_param_handle(n):set(v) end end
function update() end
function SetCommand() end
need_to_be_closed = false
