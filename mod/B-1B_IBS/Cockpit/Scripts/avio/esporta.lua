-- Gira nell'ambiente Export di DCS, richiamato da una riga di Saved Games\DCS\Scripts\Export.lua. Solo con il B-1B IBS: una volta al secondo scrive in un file l'elenco dei velivoli in volo
-- (numero, lato, posizione, quota, tipo, direzione del muso in gradi), che la cabina legge per le tracce del datalink. Se il server vieta l'esportazione degli oggetti DCS non da' nulla e il file resta vuoto. Niente rete.
local FILE = lfs.writedir() .. "Logs\\B1B_tracce.txt"
local SUOLO, RAGGIO, MAX = lfs.writedir() .. "Logs\\B1B_suolo.txt", 80000, 200      -- mezzi e navi vicini, per il pod e il GMTI dell'OSO: solo posizione e direzione, senza tipo
local prossimo, giro = 0, 0
local function scrivi()
	local io_ = LoGetSelfData and LoGetSelfData(); if not io_ or not tostring(io_.Name):match "^B%-1B_IBS" then return end
	local r, mio = {}, LoGetPlayerPlaneId and LoGetPlayerPlaneId(); giro = giro + 1
	for id, o in pairs(LoGetWorldObjects and LoGetWorldObjects("units") or {}) do local p, c = o.Position, tonumber(o.CoalitionID)
		if id ~= mio and p and o.Type and o.Type.level1 == 1 then r[#r + 1] = ("%s;%s;%.0f;%.0f;%.0f;%s;%.0f"):format(tostring(id), c == tonumber(io_.CoalitionID) and "A" or (c == 1 or c == 2) and "N" or "-", p.x, p.z, p.y or 0, tostring(o.Name), math.deg(tonumber(o.Heading) or 0) % 360) end end
	local s, q = {}, io_.Position
	for id, o in pairs(q and LoGetWorldObjects and LoGetWorldObjects("units") or {}) do local p = o.Position; local l = o.Type and o.Type.level1
		if p and (l == 2 or l == 3) then local d = (p.x - q.x) ^ 2 + (p.z - q.z) ^ 2; if d < RAGGIO * RAGGIO then s[#s + 1] = { d, ("%s;-;%.0f;%.0f;%.0f;-;%.0f"):format(tostring(id), p.x, p.z, p.y or 0, math.deg(tonumber(o.Heading) or 0) % 360) } end end end
	table.sort(s, function(a, b) return a[1] < b[1] end); local g = io.open(SUOLO, "w"); if g then g:write(giro, "\n"); for i = 1, math.min(#s, MAX) do g:write(s[i][2], "\n") end; g:close() end
	local f = io.open(FILE, "w"); if f then f:write(giro, "\n", table.concat(r, "\n"), "\n"); f:close() end
end
local prima, avvio = LuaExportAfterNextFrame, LuaExportStart
function LuaExportStart() prossimo = 0; if avvio then return avvio() end end
function LuaExportAfterNextFrame() local t = LoGetModelTime and LoGetModelTime() or 0; if t >= prossimo then prossimo = t + 1; pcall(scrivi) end; if prima then return prima() end end
