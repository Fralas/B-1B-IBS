-- Ritmo dell'avionica. Il passo completo (avionica.lua) resta a 20 al secondo; cursori e mira del pod si muovono a ogni chiamata, fino a 60 al secondo.
-- File separato: i banchi di prova e le autoprove caricano avionica.lua da sola, che senza questo file fa tutto nel passo completo.
AVIO_RITMO = 1 / 60
dofile(LockOn_Options.script_path .. "avionica.lua")
local lento, veloce, orologio = update, AVIO_VELOCE, get_absolute_model_time
local PIENO, prima, somma = .05, nil, .05
function update()
	local t = orologio(); local dt = prima and t - prima or AVIO_RITMO; prima = t; if dt < 0 or dt > .25 then dt = AVIO_RITMO end      -- tempo vero trascorso: le chiamate cadono sui fotogrammi, quindi a intervalli irregolari
	somma = somma + dt; if somma >= PIENO - 1e-4 then somma = math.min(somma - PIENO, PIENO); lento() end
	if dt > 0 then veloce(dt) end
end
