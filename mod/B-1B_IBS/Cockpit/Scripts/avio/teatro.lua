-- Mappe del TSD disponibili per il teatro in corso, o false. Vale sia per gli strumenti sia per le pagine.
-- Il nome non arriva allo stesso modo in tutti i teatri (in Siria "name" manca): si prova per nome, identificativo del terreno, cartella dei radiofari.
local ok, t = pcall(dofile, LockOn_Options.script_path .. "avio/mappe.lua"); if not ok or type(t) ~= "table" then return false end
local function dato(k) local f = get_terrain_related_data; if type(f) ~= "function" then return end; local r, v = pcall(f, k); return r and v or nil end
local function da_terreno() local r, m = pcall(require, "terrain"); if not r or type(m) ~= "table" or not m.GetTerrainConfig then return end; local q, v = pcall(m.GetTerrainConfig, "id"); return q and v or nil end
local n, da = dato "name", "name"; if type(n) ~= "string" or n == "" then n, da = da_terreno(), "id" end
if type(n) ~= "string" then n, da = nil, "cartella"; for _, k in ipairs { "beaconsFile", "beacons", "radio", "airfieldsFile" } do local v = dato(k); n = n or type(v) == "string" and v:match "[Tt]errains[/\\]+([%w_]+)" or nil end end
if log and log.write then log.write("B-1B IBS", log.INFO or 0, ("teatro %s (da %s)"):format(tostring(n), da)) end
for k, m in pairs(t) do if type(m) == "table" and n and k:lower() == n:lower() then m.BO, m.nome = t.BO, k; return m end end
return false
