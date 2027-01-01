-- Schermo SATCOM della colonna centrale posteriore: otto canali accanto agli otto tasti, antenna e modo scelti. Impaginazione nostra: nessuna fonte pubblica mostra quella vera. DCS non ha voce via satellite e la pagina lo dice.
dofile(LockOn_Options.script_path .. "avio/disegno.lua")
local W, H = 4.23, 3.44; local f = fondo(W, H); local B = "RS_BRT"
rett(0, 0, W, H, M_("fosforo", 2), { p = f, op = B })
local function t(n, x, y, h, al) testo(nil, x, y, h, "fosforo", al, { p = f, testo = n, op = B }) end
t("RS_T", 0, 1.50, .16, "Center")
for i = 1, 4 do t("RS_L" .. i, -2.02, 2.10 - .8 * i, .17, "Left"); t("RS_R" .. i, 2.02, 2.27 - .72 * i, .17, "Right") end      -- alla quota dei tasti L1-L4 e R1-R4
t("RS_A", 0, .52, .125, "Center"); t("RS_B", 0, .16, .125, "Center"); t("RS_N", 0, -1.52, .125, "Center")
vetro(W, H, f, .3)      -- vano posteriore: solo quattro finestrini piccoli, il riflesso pieno copriva la pagina
