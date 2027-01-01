-- Dispositivo armi: da' il contenuto delle stive (get_station_info, letto da avionica.lua) e sgancia. I consensi sono tutti in avio/sgancio.lua; qui arriva solo l'ordine finale, col numero di stazione: 1-3 stiva intera, da 5 in su un posto solo (stive.lua). La 4 e' il pod e non si sgancia. Il numero viaggia diviso per 100: DCS non consegna i valori da 6 in su (visto nel registro il 27/12/2026).
local dev = GetSelf()
local SGANCIA = 3980      -- stesso numero in avionica.lua (AVIO_LEGAMI.sgancia)
make_default_activity(1)
if dev and dev.listen_command then dev:listen_command(SGANCIA) end
local attese = {}
local function scrivi(t) if log and log.write then log.write("B-1B IBS", log.INFO or 0, "armi: " .. t) end end
local function quante(i) local ok, r = pcall(dev.get_station_info, dev, i); return ok and type(r) == "table" and tonumber(r.count) or -1 end
function post_initialize() end
function SetCommand(c, v)
	if c ~= SGANCIA then return end; local i = math.floor((tonumber(v) or 0) * 100 + .5) - 1; if i < 0 or i == 3 or i > 87 then return end
	local prima = quante(i); local ok, m = pcall(dev.launch_station, dev, i); attese[i] = attese[i] or prima
	scrivi(("sgancio stazione %d, a bordo %d, chiamata %s"):format(i + 1, prima, ok and "riuscita" or "FALLITA " .. tostring(m)))
end
function update() for i, prima in pairs(attese) do scrivi(("stazione %d: da %d a %d"):format(i + 1, prima, quante(i))); attese[i] = nil end end      -- un secondo dopo: DCS ha davvero tolto le bombe?
need_to_be_closed = false
