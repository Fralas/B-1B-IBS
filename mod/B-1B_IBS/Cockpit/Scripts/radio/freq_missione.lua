-- Apparato muto: legge la frequenza della missione all'avvio. Senza GUI, cosi' non compare fra le radio della chat vocale
dofile(LockOn_Options.common_script_path .. "Radio.lua")
dofile(LockOn_Options.common_script_path .. "mission_prepare.lua")
dofile(LockOn_Options.script_path .. "devices.lua")
local gettext = require("i_18n"); _ = gettext.translate
innerNoise_108_116_MHz_coeff = 1.2
device_timer_dt = 0.2
innerNoise = getInnerNoise(3E-6, 10)
frequency_accuracy, band_width, power = 0, 19E3, 0
agr = { input_signal_deviation = rangeUtoDb(4E-6, 0.5), output_signal_deviation = 9, input_signal_linear_zone = 10, regulation_time = 0.25 }
need_to_be_closed = false
