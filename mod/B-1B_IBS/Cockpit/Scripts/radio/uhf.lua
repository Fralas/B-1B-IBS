-- Meta' UHF della radio: l'apparato di DCS accetta solo 225-400 MHz, sotto lavora radio/vhf.lua. Sensibilita' e potenza: valori generici di una radio di bordo, non dati dell'ARC-210.
dofile(LockOn_Options.common_script_path .. "Radio.lua")
dofile(LockOn_Options.common_script_path .. "mission_prepare.lua")
dofile(LockOn_Options.script_path .. "devices.lua")
local gettext = require("i_18n"); _ = gettext.translate
radio_type = 0      -- AM: con avDefaultLuaRadio serve, altrimenti l'apparato resta a 0 Hz
frequency_dialer = { { 1990, 20 }, { 1991, 10 }, { 1992, 10 }, { 1993, 100 } }      -- tamburi che non abbiamo: argomenti liberi
innerNoise_108_116_MHz_coeff = 1.2
device_timer_dt = 0.2
innerNoise = getInnerNoise(3E-6, 10)
frequency_accuracy, band_width, power = 0, 19E3, 10
agr = { input_signal_deviation = rangeUtoDb(4E-6, 0.5), output_signal_deviation = 9, input_signal_linear_zone = 10, regulation_time = 0.25 }
GUI = { range = { min = 225E6, max = 399.975E6, step = 25E3 }, displayName = _("UHF ARC-210"), AM = true, FM = true }
need_to_be_closed = false
