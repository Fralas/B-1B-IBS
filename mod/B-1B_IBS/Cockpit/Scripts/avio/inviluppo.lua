-- DCS AWP LaunchDistData / MinLaunchDistData, sampled at practical knots.
-- Inputs: height above target (m) and aircraft ground speed (m/s). Results: min/max range (m).
local ALT, SPD = { 500, 1000, 3000, 5000, 10000, 15000 }, { 100, 200, 300, 400, 500, 550 }
local DB = {
	GBU31 = {
		min = { { 830, 1410, 2040, 3110, 3780, 4090 }, { 1400, 1750, 2450, 3725, 4825, 5350 }, { 1350, 2300, 3400, 4650, 6550, 7500 }, { 2400, 2000, 3400, 4600, 8600, 8400 }, { 2000, 4000, 5250, 6750, 8250, 11750 }, { 2500, 5000, 6500, 9000, 14000, 17000 } },
		max = { { 1150, 3160, 8150, 15710, 17020, 17040 }, { 1700, 3350, 8400, 17175, 21800, 23875 }, { 2800, 7000, 15150, 22550, 27450, 29850 }, { 5800, 9100, 18700, 27100, 32900, 35700 }, { 10000, 13250, 23250, 35000, 45000, 49250 }, { 19000, 19000, 27000, 37000, 53000, 60000 } },
	},
	GBU38 = {
		min = { { 880, 1320, 2010, 2590, 3110, 13930 }, { 925, 1575, 2700, 3850, 4825, 5375 }, { 1700, 1650, 2900, 5050, 6650, 7450 }, { 2100, 2400, 3700, 4300, 7300, 8400 }, { 2000, 3750, 5000, 6750, 3750, 5000 }, { 2000, 6000, 6500, 8500, 5000, 15500 } },
		max = { { 930, 4000, 7900, 7940, 7970, 15590 }, { 1525, 4600, 13800, 19325, 24050, 26700 }, { 4700, 11200, 22100, 28050, 32400, 34250 }, { 6200, 12500, 27200, 35000, 39500, 41500 }, { 22250, 25250, 35250, 50250, 57500, 60500 }, { 30000, 38000, 45000, 55500, 71000, 76500 } },
	},
	GBU54 = {
		min = { { 1180, 1400, 1970, 2400, 2750, 2900 }, { 1040, 1760, 2420, 3680, 4420, 5000 }, { 2550, 2150, 2850, 4700, 5950, 6700 }, { 1400, 1500, 2900, 4000, 6400, 7500 }, { 1800, 2000, 2400, 3000, 3000, 7600 }, { 2000, 2500, 3000, 3500, 4000, 10500 } },
		max = { { 1240, 3830, 8520, 13990, 22740, 22790 }, { 1860, 4380, 10020, 20560, 21920, 26160 }, { 4550, 8550, 12200, 26650, 26750, 26750 }, { 7300, 11900, 18800, 30200, 30300, 30400 }, { 15600, 23200, 32800, 42800, 42800, 59000 }, { 23000, 39000, 42000, 53000, 69500, 77000 } },
	},
	JSOW = {
		min = { { 0, 7900, 9100, 9600, 13800, 16700 }, { 0, 8200, 9400, 11600, 12800, 13200 }, { 8400, 9400, 10600, 10800, 11600, 11400 }, { 10000, 11000, 12000, 12000, 12500, 15000 }, { 12750, 12750, 14250, 14250, 15000, 15000 }, { 15000, 15000, 16000, 17000, 20000, 21000 } },
		max = { { 0, 12600, 29800, 36700, 41300, 43100 }, { 0, 16400, 34400, 40600, 45200, 47000 }, { 21400, 34200, 51400, 55800, 61000, 63200 }, { 38500, 52500, 65500, 70000, 76000, 79000 }, { 73500, 83250, 98250, 100500, 108750, 113250 }, { 111000, 121000, 128000, 130000, 132000, 133000 } },
	},
}
local KIND = { ["GBU-31"] = "GBU31", ["GBU-31V3"] = "GBU31", ["GBU-38"] = "GBU38", ["GBU-54"] = "GBU54", ["AGM-154A"] = "JSOW", ["AGM-154C"] = "JSOW" }
-- CBU-103 / CBU-105 (WCMD): DCS non ha per loro una LaunchDistData. Non planano: la coda corregge solo vento ed errori attorno alla caduta balistica.
-- Centro = gittata balistica con K 0,86, misurato in DCS sulla CBU-87 (stesso contenitore SUU-65, vedi M.DRAG in sgancio.lua).
-- STIMA NOSTRA, non dati pubblicati: margine lungo +5% della quota sul bersaglio, corto -10%, di lato 8%. Tenuta stretta apposta: BOMB AUTO sgancia al bordo lontano.
local WCMD = { ["CBU-103"] = true, ["CBU-105"] = true }; local WK, LUNGO, CORTO, LATO = .86, .05, .10, .08
local function wcmd(h, v)
	if h < ALT[1] or h > ALT[#ALT] or v < SPD[1] or v > SPD[#SPD] then return end
	local r = v * math.sqrt(2 * h / 9.80665) * WK
	return r - CORTO * h, r + LUNGO * h, math.deg(math.atan(LATO * h / r))
end
local function bracket(a, v)
	if v < a[1] or v > a[#a] then return end
	for i = 1, #a - 1 do if v <= a[i + 1] then return i, (v - a[i]) / (a[i + 1] - a[i]) end end
	return #a - 1, 1
end
local function leggi(t, h, v)
	local ai, ah = bracket(ALT, h); local vi, vh = bracket(SPD, v); if not ai or not vi then return end
	local function r(i) local a, b = t[i][vi], t[i][vi + 1]; return a + (b - a) * vh end
	local x, y = r(ai), r(ai + 1); return x + (y - x) * ah
end
return function(tipo, quota, velocita)
	if WCMD[tipo] then return wcmd(quota, velocita) end
	local d = DB[KIND[tipo]]; if not d then return end
	local minimo, massimo = leggi(d.min, quota, velocita), leggi(d.max, quota, velocita)
	if not minimo or not massimo or minimo <= 0 or massimo <= minimo then return end
	return minimo, massimo, 45      -- DCS AspectDistData reaches 45 deg; JSOW has no aspect table in its Lua definition.
end
