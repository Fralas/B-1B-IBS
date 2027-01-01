-- Carrello per il modello di volo esterno. Ordine: muso, principale sinistro, principale destro.
-- Le rigidezze non sono pubbliche: scelte perche' l'aereo appoggi correttamente (provato in DCS a 137 t). Freno: tarato su circa 0,25 g, dalla corsa di atterraggio pubblicata.
-- Smorzamento: scelto perche' un contatto a 3 m/s (600 ft/min) stia dentro la corsa anche a 137 t e non rimbalzi. Formula di DCS: forza = (precarico + molla * x^2) * x / corsa + smorza * v; da fermo da' 597 kN a x = 0,719 della corsa, come misurato.
local function gamba(t)
	return {
		anti_skid_installed = t.freno > 0, mass = t.massa, damage_element = t.zona, moment_of_inertia = { t.massa, t.massa / 10, t.massa },
		wheel_axle_offset = 0, self_attitude = false, yaw_limit = math.rad(t.sterzo),
		amortizer_min_length = 0, amortizer_max_length = t.corsa, amortizer_basic_length = t.corsa, amortizer_reduce_length = t.corsa,
		amortizer_spring_force_factor = t.molla, amortizer_spring_force_factor_rate = 2,
		amortizer_static_force = t.precarico, amortizer_direct_damper_force_factor = t.smorza, amortizer_back_damper_force_factor = t.smorza * 0.62,
		allowable_hard_contact_length = t.margine,      -- m oltre il fondo corsa prima che DCS danneggi la gamba. Largo apposta: la rottura la decide fm/carrello.h
		wheel_radius = t.raggio, wheel_static_friction_factor = 0.75, wheel_side_friction_factor = 0.65, wheel_roll_friction_factor = 0.018, wheel_glide_friction_factor = 0.45,
		wheel_damage_force_factor = 1500, wheel_damage_speed = 130, wheel_damage_speedX = 130, wheel_damage_delta_speedX = 15, wheel_brake_moment_max = t.freno, wheel_moment_of_inertia = t.inerzia, wheel_kz_factor = 0.52, noise_k = 0.4,
		damper_coeff = 300, arg_amortizer = -1, arg_wheel_rotation = -1, arg_wheel_yaw = -1, collision_shell_name = t.guscio,
	}
end
local M = { massa = 1500, corsa = 0.45, molla = 6.5e6, precarico = 1.5e5, smorza = 2.4e5, margine = 1, raggio = 0.585, freno = 1.0e5, inerzia = 180, sterzo = 0 }
local function con(b, t) for k, v in pairs(b) do if t[k] == nil then t[k] = v end end return t end
sospensioni = {
	gamba { massa = 700, zona = 83, corsa = 0.40, molla = 2.2e6, precarico = 4e4, smorza = 8e4, margine = 1, raggio = 0.41, freno = 0, inerzia = 25, sterzo = 75, guscio = "WHEEL_F" },
	gamba(con(M, { zona = 84, guscio = "WHEEL_L" })),
	gamba(con(M, { zona = 85, guscio = "WHEEL_R" })),
}
