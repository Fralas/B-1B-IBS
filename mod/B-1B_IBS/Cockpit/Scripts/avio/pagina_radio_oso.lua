-- Finestra della radio UHF nella colonna centrale posteriore: CHAN, MODE e FREQ stanno sotto le scritte del pannello (dcs/CONTRATTO_OSO.md)
dofile(LockOn_Options.script_path .. "avio/disegno.lua")
local W, H = 5.64, .619; local f = fondo(W, H); local h = .30
rett(0, 0, W, H, M_("arancio", 3), { p = f, se = { { "RO_ON", .5, 1.5 } } })
for _, q in ipairs { { -2.40, "RO_CH" }, { -1.24, "RO_MO" }, { 1.0, "RO_FR" } } do testo(nil, q[1], 0, h, "arancio", "Center", { p = f, testo = q[2] }) end
vetro(W, H, f, .5)
