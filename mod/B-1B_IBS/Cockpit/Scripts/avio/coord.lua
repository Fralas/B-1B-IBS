-- Coordinate della postazione OSO in due formati: LL = gradi, primi, secondi e centesimi (Lat Long Precise della mappa di DCS), MGRS = zona, fascia, quadrato di 100 km, cinque cifre + cinque. WGS84, serie di Kruger al terzo ordine.
-- Nel nostro carattere l'asterisco e' il segno di grado.
local C = {}
local sin, cos, tan, sqrt, floor, rad = math.sin, math.cos, math.tan, math.sqrt, math.floor, math.pi / 180
local A, F = 6378137, 1 / 298.257223563; local E2 = F * (2 - F); local E = sqrt(E2); local K0 = .9996
local n = F / (2 - F); local R1 = A / (1 + n) * (1 + n * n / 4 + n ^ 4 / 64)
local AL = { n / 2 - 2 * n ^ 2 / 3 + 5 * n ^ 3 / 16, 13 * n ^ 2 / 48 - 3 * n ^ 3 / 5, 61 * n ^ 3 / 240 }
local BE = { n / 2 - 2 * n ^ 2 / 3 + 37 * n ^ 3 / 96, n ^ 2 / 48 + n ^ 3 / 15, 17 * n ^ 3 / 480 }
local DE = { 2 * n - 2 * n ^ 2 / 3 - 2 * n ^ 3, 7 * n ^ 2 / 3 - 8 * n ^ 3 / 5, 56 * n ^ 3 / 15 }
local function sinh(x) return (math.exp(x) - math.exp(-x)) / 2 end; local function cosh(x) return (math.exp(x) + math.exp(-x)) / 2 end
local function asinh(x) if x < 0 then return -math.log(-x + sqrt(x * x + 1)) end; return math.log(x + sqrt(x * x + 1)) end; local function atanh(x) return .5 * math.log((1 + x) / (1 - x)) end
local FASCE, COL, RIG = "CDEFGHJKLMNPQRSTUVWX", { "ABCDEFGH", "JKLMNPQR", "STUVWXYZ" }, { "ABCDEFGHJKLMNPQRSTUV", "FGHJKLMNPQRSTUVABCDE" }

function C.zona(la, lo)                         -- con le eccezioni di Norvegia e Svalbard
	local z = floor((lo + 180) / 6) % 60 + 1
	if la >= 56 and la < 64 and lo >= 3 and lo < 12 then z = 32 elseif la >= 72 and la < 84 and lo >= 0 and lo < 42 then z = lo < 9 and 31 or lo < 21 and 33 or lo < 33 and 35 or 37 end; return z
end
function C.utm(la, lo, z)
	z = z or C.zona(la, lo); local f, l = la * rad, (lo - (z * 6 - 183)) * rad; if l > math.pi then l = l - 2 * math.pi elseif l < -math.pi then l = l + 2 * math.pi end
	local t = sinh(atanh(sin(f)) - E * atanh(E * sin(f))); local x, y = math.atan2(t, cos(l)), atanh(sin(l) / sqrt(1 + t * t)); local e, q = y, x
	for j = 1, 3 do e = e + AL[j] * cos(2 * j * x) * sinh(2 * j * y); q = q + AL[j] * sin(2 * j * x) * cosh(2 * j * y) end
	return z, 500000 + K0 * R1 * e, K0 * R1 * q + (la < 0 and 1e7 or 0)
end
function C.da_utm(z, est, nord, sud)
	local x, y = (nord - (sud and 1e7 or 0)) / (K0 * R1), (est - 500000) / (K0 * R1); local a, b = x, y
	for j = 1, 3 do a = a - BE[j] * sin(2 * j * x) * cosh(2 * j * y); b = b - BE[j] * cos(2 * j * x) * sinh(2 * j * y) end
	local c = math.asin(sin(a) / cosh(b)); local f = c; for j = 1, 3 do f = f + DE[j] * sin(2 * j * c) end
	return f / rad, z * 6 - 183 + math.atan2(sinh(b), cos(a)) / rad
end
function C.fascia(la) if la < -80 or la > 84 then return end; local i = math.min(20, floor((la + 80) / 8) + 1); return FASCE:sub(i, i) end
function C.mgrs(la, lo)                         -- "38T", "KM", "57958", "77672": le cifre si troncano, non si arrotondano
	local b = C.fascia(la); if not b then return end; local z, e, q = C.utm(la, lo); e, q = floor(e + 1e-4), floor(q + 1e-4); local c = floor(e / 1e5); local r = floor(q / 1e5) % 20 + 1
	return ("%02d%s"):format(z, b), COL[(z - 1) % 3 + 1]:sub(c, c) .. RIG[(z - 1) % 2 + 1]:sub(r, r), ("%05d"):format(e % 1e5), ("%05d"):format(q % 1e5)
end
function C.da_mgrs(t)                           -- "38TKM5795877672", anche con spazi e con 2, 3, 4 o 5 cifre per parte; punto = angolo sud-ovest del quadretto, piu' mezzo metro perche' riscrivendolo tornino le stesse cifre
	local z, b, q, r, d = t:upper():gsub("%s", ""):match "^(%d%d?)([C-HJ-NP-X])([A-HJ-NP-Z])([A-HJ-NP-V])(%d*)$"; if not z then return end; z = tonumber(z); if z < 1 or z > 60 or #d % 2 == 1 or #d > 10 then return end
	local c, i = COL[(z - 1) % 3 + 1]:find(q, 1, true), RIG[(z - 1) % 2 + 1]:find(r, 1, true); if not c or not i then return end
	local m = #d / 2; local p = 10 ^ (5 - m); local e = c * 1e5 + (tonumber(d:sub(1, m)) or 0) * p + .5; local y = (i - 1) * 1e5 + (tonumber(d:sub(m + 1)) or 0) * p + .5
	local fb = FASCE:find(b, 1, true); local sud = fb <= 10; local la0 = -80 + (fb - 1) * 8
	for k = 0, 4 do local la, lo = C.da_utm(z, e, y + k * 2e6, sud); if la > la0 - 1 and la < la0 + (fb == 20 and 13 or 9) then local g = C.fascia(la); if g == b or math.abs(la - la0) < .01 or math.abs(la - la0 - 8) < .01 then return la, lo end; if la >= la0 - 1 and la <= la0 + 9 then return la, lo end end end      -- vicino al bordo della fascia si accetta la lettera della fascia accanto
end
-- gradi, primi, secondi, centesimi: tutto in centesimi di secondo per non scrivere mai 60.00
local function spezza(a) local c = floor(math.abs(a) * 360000 + .5); return floor(c / 360000), floor(c / 6000) % 60, floor(c / 100) % 60, c % 100 end
function C.lat(la, s) local g, p, q, c = spezza(la); return ("%s%s%02d*%02d'%02d.%02d\""):format(la < 0 and "S" or "N", s and "" or " ", g, p, q, c) end
function C.lon(lo, s) local g, p, q, c = spezza(lo); return ("%s%s%02d*%02d'%02d.%02d\""):format(lo < 0 and "W" or "E", s and "" or " ", g, p, q, c) end
function C.coppia(la, lo, tipo)                 -- due pezzi, per chi scrive su due righe
	if tipo == "MGRS" then local g, q, e, m = C.mgrs(la, lo); if not g then return "", "" end; return g:sub(1, 2) .. " " .. g:sub(3) .. " " .. q, e .. " " .. m end; return C.lat(la), C.lon(lo)
end
function C.riga(la, lo, tipo, stretta) if tipo ~= "MGRS" and stretta then return C.lat(la, true) .. " " .. C.lon(lo, true) end; local a, b = C.coppia(la, lo, tipo); return a .. (tipo == "MGRS" and " " or "   ") .. b end
-- cifre battute -> gradi: DDMMSS e centesimi facoltativi. Longitudine: due cifre di gradi se la prima e' 2-9, tre se e' 0 o 1
function C.gradi_lon(t) return t:match "^[2-9]" and 2 or 3 end
function C.da_cifre(t, g, max)
	if #t < g + 4 then return end; local d, m, s, c = tonumber(t:sub(1, g)), tonumber(t:sub(g + 1, g + 2)), tonumber(t:sub(g + 3, g + 4)), tonumber((t:sub(g + 5) .. "00"):sub(1, 2)); if m > 59 or s > 59 then return end
	local a = d + m / 60 + (s + c / 100) / 3600; if a <= max then return a end
end
function C.cifre(a, g) local d, m, s, c = spezza(a); return ("%0" .. g .. "d%02d%02d%02d"):format(d, m, s, c) end
function C.maschera(t, g) local r = t:sub(1, g); if #t >= g then r = r .. "*" .. t:sub(g + 1, g + 2) end; if #t >= g + 2 then r = r .. "'" .. t:sub(g + 3, g + 4) end; if #t >= g + 4 then r = r .. "." .. t:sub(g + 5, g + 6) end; if #t >= g + 6 then r = r .. '"' end; return r end
return C
