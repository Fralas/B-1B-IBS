-- Riceve i clic sui comandi oltre 3999, che DCS non accetta dal mouse, e li passa all'avionica con il numero vero. Il primo e' 3001: il 3000 non arriva (era il tasto 1 della IKB dell'OSO)
dofile(LockOn_Options.script_path .. "devices.lua")
local dev = GetSelf()
function SetCommand(c, v) if c > 3000 and c < 4000 then GetDevice(devices.COCKPIT):SetCommand(c + 999, v) end end
function post_initialize() end
function update() end
need_to_be_closed = false
