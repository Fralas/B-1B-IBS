-- Edifici, taxiway, strade e ferrovie veri della mappa di DCS, disegnati su una griglia per il radar dell'OSO. Dati di strumenti/radar_edifici.py, letti dal disco un blocco (32 km) per volta.
-- La griglia si riempie a pezzi: lavora(g, scade) torna true quando ha finito. Per punto: g.t asfalto (1 taxiway, 2 strada, 3 ferrovia), g.h altezza in metri, g.r quanta parte del punto e' coperta da edifici, per la sua luce
local floor, ceil, abs, max, min, sqrt, cos, sin, byte = math.floor, math.ceil, math.abs, math.max, math.min, math.sqrt, math.cos, math.sin, string.byte
return function(cart, nome)
	local ok, D = pcall(dofile, cart .. "radar_edifici_" .. nome .. ".lua"); if not ok or type(D) ~= "table" then return end
	local A, nr, nc, L = {}, D.nr, D.nc, D.m; local tenuti, quanti = {}, 0
	-- nella cabina di DCS i file si leggono solo per intero (seek non c'e'): un file per blocco di 16 x 16 celle, si tengono gli ultimi letti
	local function blocco(r, c) local k = r .. "_" .. c; local s = tenuti[k]; if s then return s end; local f = io.open(cart .. "radar_mappe/" .. nome .. "/" .. k .. ".bin", "rb"); s = f and f:read "*a" or ""; if f then f:close() end
		if quanti >= 9 then tenuti, quanti = {}, 0 end; tenuti[k] = s; quanti = quanti + 1; return s end
	local function u32(s, i) local a, b, c, d = byte(s, i, i + 3); return a + b * 256 + c * 65536 + d * 16777216 end
	local function pezzo(strade, r, c)              -- i dati di una cella, come stringa
		if r < 0 or c < 0 or r >= nr or c >= nc then return "" end; local s = blocco(floor(r / 16), floor(c / 16)); if #s < 2056 then return "" end
		local i = (r % 16 * 16 + c % 16) * 4 + 1; local ini, lungo = 2057, 7; if strade then ini, lungo, i = 2057 + 7 * u32(s, 1025), 9, i + 1028 end
		return s:sub(ini + u32(s, i) * lungo, ini + u32(s, i + 4) * lungo - 1)
	end
	-- x, z = centro; l = lato; m = lato di un punto; da = direzione da cui guarda il radar
	function A.nuova(x, z, l, m, da) m = max(m, 3); local n = ceil(l / m) + 2; local g = { x0 = x - n * m / 2, z0 = z - n * m / 2, m = m, n = n, da = da, t = {}, h = {}, r = {}, coda = {}, i = 1, quanti = 0 }
		local x1, z1 = g.x0 + n * m, g.z0 + n * m
		for _, a in ipairs(D.taxi) do if a[1] < x1 + 50 and a[3] > g.x0 - 50 and a[2] < z1 + 50 and a[4] > g.z0 - 50 then for k = 5, #a do g.coda[#g.coda + 1] = { "taxi", a[k] } end end end
		for r = floor((g.x0 - D.x0) / L) - 1, floor((x1 - D.x0) / L) + 1 do for c = floor((g.z0 - D.z0) / L) - 1, floor((z1 - D.z0) / L) + 1 do
			g.coda[#g.coda + 1] = { "strade", r, c } end end
		for r = floor((g.x0 - D.x0 - 100) / L), floor((x1 - D.x0 + 100) / L) do for c = floor((g.z0 - D.z0 - 100) / L), floor((z1 - D.z0 + 100) / L) do g.coda[#g.coda + 1] = { "edifici", r, c } end end
		return g end
	local function striscia(g, x1, z1, x2, z2, mezza, tipo)      -- segmento largo: i punti col centro abbastanza vicino
		local m, n, t = g.m, g.n, g.t; x1, z1, x2, z2 = (x1 - g.x0) / m, (z1 - g.z0) / m, (x2 - g.x0) / m, (z2 - g.z0) / m; local w = max(mezza / m, .5); local dx, dz = x2 - x1, z2 - z1; local q = dx * dx + dz * dz
		if abs(dx) > abs(dz) then local a, b = min(x1, x2) - w, max(x1, x2) + w; local e = w * sqrt(q) / abs(dx)
			for i = max(0, floor(a)), min(n - 1, floor(b)) do local k = (i + .5 - x1) / dx; if k > -w / abs(dx) and k < 1 + w / abs(dx) then local v = z1 + min(max(k, 0), 1) * dz; for j = max(0, ceil(v - e - .5)), min(n - 1, floor(v + e - .5)) do local o = i * n + j; if not t[o] or tipo < t[o] then t[o] = tipo end end end end
		elseif q > 0 then local a, b = min(z1, z2) - w, max(z1, z2) + w; local e = w * sqrt(q) / abs(dz)
			for j = max(0, floor(a)), min(n - 1, floor(b)) do local k = (j + .5 - z1) / dz; if k > -w / abs(dz) and k < 1 + w / abs(dz) then local v = x1 + min(max(k, 0), 1) * dx; for i = max(0, ceil(v - e - .5)), min(n - 1, floor(v + e - .5)) do local o = i * n + j; if not t[o] or tipo < t[o] then t[o] = tipo end end end end end
	end
	local PASSO = 2 * math.pi / 256
	local function edificio(g, x, z, t, y)
		local m, n = g.m, g.n; local a = y * PASSO; local c, s = cos(a), sin(a); x, z = x + c * t[4] - s * t[5], z + s * t[4] + c * t[5]; local w, l = t[1] / 2, t[2] / 2; local i, j = (x - g.x0) / m, (z - g.z0) / m
		if i < -30 or j < -30 or i > n + 30 or j > n + 30 then return end; g.quanti = g.quanti + 1
		-- luce: metallo piu' forte; una parete girata verso il radar rimbalza molto di piu' (angolo retto fra muro e suolo)
		local k = max(abs(cos(a - g.da)), abs(sin(a - g.da))); local b = (t[6] == 1 and 1.5 or 1) * (.6 + 1.1 * k ^ 16)
		if w * l * 4 < m * m * 1.5 then i, j = floor(i), floor(j); if i >= 0 and j >= 0 and i < n and j < n then local o = i * n + j; g.r[o] = min((g.r[o] or 0) + b * max(w * l * 4 / (m * m), .06), 2); if (g.h[o] or 0) < t[3] and w * l * 10 > m * m then g.h[o] = t[3] end end; return end
		local ex, ez = (abs(c) * w + abs(s) * l) / m, (abs(s) * w + abs(c) * l) / m; w, l = w / m + .25, l / m + .25
		for p = max(0, floor(i - ex)), min(n - 1, floor(i + ex)) do for q = max(0, floor(j - ez)), min(n - 1, floor(j + ez)) do local dx, dz = p + .5 - i, q + .5 - j
			if abs(dx * c + dz * s) <= w and abs(dz * c - dx * s) <= l then local o = p * n + q; g.r[o] = max(g.r[o] or 0, b); if (g.h[o] or 0) < t[3] then g.h[o] = t[3] end end end end
	end
	function A.lavora(g, scade)
		local ora = os and os.clock
		while g.i <= #g.coda do local q = g.coda[g.i]
			if q[1] == "taxi" then local v = q[2]; for k = 2, #v - 3, 2 do striscia(g, v[k], v[k + 1], v[k + 2], v[k + 3], v[1], 1) end; g.i = g.i + 1
			else local strade = q[1] == "strade"; local lungo = strade and 9 or 7; if not q.s then q.s = pezzo(strade, q[2], q[3]); q.k = 1 end
				local s, ox, oz = q.s, D.x0 + q[2] * L, D.z0 + q[3] * L; local fine = min(#s, q.k + lungo * 40 - 1)
				for k = q.k, fine, lungo do
					if strade then local a, b, c, d, e, f, h, i, t = byte(s, k, k + 8); striscia(g, ox - L + (a + b * 256) / 10, oz - L + (c + d * 256) / 10, ox - L + (e + f * 256) / 10, oz - L + (h + i * 256) / 10, t == 1 and 3 or 5, t == 1 and 3 or 2)
					else local a, b, c, d, e, f, y = byte(s, k, k + 6); edificio(g, ox + (a + b * 256) / 32, oz + (c + d * 256) / 32, D.tipi[e + f * 256 + 1], y) end end
				q.k = fine + 1; if q.k > #s then g.coda[g.i] = false; g.i = g.i + 1 end end
			if scade and ora and ora() > scade then return g.i > #g.coda end end
		return true
	end
	return A
end
