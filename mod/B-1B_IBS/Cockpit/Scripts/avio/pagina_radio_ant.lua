-- Finestrella della radio UHF davanti (foto MacDill 14719530593: scritte CHAN e FREQ/NET/TIME sul bordo). Colore e forma delle cifre: scelta nostra, nelle foto lo schermo e' spento.
dofile(LockOn_Options.script_path .. "avio/disegno.lua")
local W, H = 2.24, .572; local f = fondo(W, H); local h, X0 = .27, -.20; local on = { "RF_ON", .5, 1.5 }
rett(0, 0, W, H, M_("arancio", 3), { p = f, se = { on } })
testo(nil, -.98, 0, h, "arancio", "Left", { p = f, testo = "RF_CH" }); testo(nil, X0 - .16, 0, h, "arancio", "Left", { p = f, testo = "RF_FR" })
for i, k in ipairs { 0, 1, 2, 4, 5.5 } do local w = i == 5 and .36 or .16; rett(X0 - .16 + (k + .5) * h * .753, -.205, w, .022, M_ "arancio", { p = f, se = { { "RF_C" .. i, .5, 1.5 } } }) end      -- cifra scelta col tasto >
vetro(W, H, f, .5)
