-- Origine del modello di cabina = punto a meta' fra i due piloti, ad altezza occhi.
-- K = scala della cabina (1 con il nostro modello esterno). Distanze in metri.
-- Quattro posti: 1 pilota, 2 copilota, 3 DSO, 4 OSO. Niente seat_points: come nel C-130J, la posizione del posto sta nelle viste
-- (x_trans, z_trans) e nei limiti, tutti misurati dall'origine della cabina. s = verso il centro (1 = destra, -1 = sinistra).
local K = 1
-- px, pz = occhi del posto
local function posto(s, px, pz, dietro, avanti)
	local f = 0.24   -- verso il finestrino: oltre, la testa uscirebbe dalla cabina e si vedrebbe la giunta con il muso
	local z = s > 0 and { (pz - f) * K, (pz + 1.1) * K } or { (pz - 1.1) * K, (pz + f) * K }
	local x0, x1 = px - dietro, px + avanti
	return {
		CockpitLocalPoint      = { 17.31, 1.69, 0 },
		CameraViewAngleLimits  = { 20, 120 },
		CameraAngleRestriction = { false, 90, 0.5 },
		CameraAngleLimits      = { 360, -90, 90 },      -- 360: in piedi ci si deve poter girare del tutto
		EyePoint               = { 0.05 * K, 0, 0 },
		ShoulderSize           = 0,      -- era 0,2: guardando indietro DCS spostava la testa di lato di 20 cm, e in piedi si entrava nelle pareti
		Allow360rotation       = true,
		limits_6DOF            = { x = { -65 * K, 65 * K }, y = { -9 * K, 0.7 * K }, z = { -65 * K, 65 * K }, roll = 90 },      -- larghi: fermano anche chi cammina (avio/cammina.lua), che si ferma da solo contro pareti e ruote
	}
end

local POSTI = { { 1, 0, -0.5207 }, { -1, 0, 0.5207 }, { 1, -2.337, -0.5588 }, { -1, -2.337, 0.5588 } }

ViewSettings = {
	Cockpit = {},
	Chase   = { LocalPoint = { -30, 8, 0 }, AnglesDefault = { 0, -8 } },
	Arcade  = { LocalPoint = { -55, 14, 0 }, AnglesDefault = { 0, -8 } },
}
for i, p in ipairs(POSTI) do ViewSettings.Cockpit[i] = posto(p[1], p[2], p[3], i < 3 and 0.7 or 0.5, i < 3 and 0.4 or 0.55) end

local function vista(fov, h, v, x, z, y)
	return { viewAngle = fov, hAngle = h, vAngle = v, x_trans = (x or 0) * K, y_trans = (y or 0) * K, z_trans = (z or 0) * K, rollAngle = 0 }
end

-- hAngle positivo = sinistra
local function pilota(s)
	local t = {}
	for i = 1, 14 do t[i] = vista(85, 0, -15) end
	t[1] = vista(60, 0, -30)                        -- cruscotto
	t[2] = vista(70, -40 * s, -55)                  -- piedistallo
	t[3] = vista(75, -60 * s, 45)                         -- pannello superiore
	t[4] = vista(75, 60 * s, -45)                   -- console laterale
	t[5] = vista(70, 140 * s, -6, 0.35, -0.22 * s)   -- ala, sporgendosi oltre lo schienale
	return t
end
local function operatore(s)
	local t = {}
	for i = 1, 14 do t[i] = vista(80, 0, -18) end
	t[1] = vista(55, 0, -12, 0.12)                  -- schermi
	t[2] = vista(60, 0, -42, 0.12)                  -- console inclinata e tastiera
	t[3] = vista(60, -38 * s, -10, 0.12)            -- colonna centrale
	t[4] = vista(70, 75 * s, -20)                   -- fianco
	t[5] = vista(80, 0, 55)                         -- portello
	t[6] = vista(80, -150 * s, -15, 0.2, 0.25 * s)  -- fondo del vano
	return t
end
SnapViews = { pilota(1), pilota(-1), operatore(1), operatore(-1) }
for i, p in ipairs(POSTI) do
	for _, v in ipairs(SnapViews[i]) do v.x_trans, v.z_trans = v.x_trans + p[2] * K, v.z_trans + p[3] * K end
end
