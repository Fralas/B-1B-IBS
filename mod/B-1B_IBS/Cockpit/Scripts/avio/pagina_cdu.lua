-- CDU: quattro righe dati accanto ai tasti LS (fig. C-25) e blocco note fra parentesi quadre. Un solo colore, passo fisso di 25 colonne (foto del 21/01/2014).
-- Titolo in alto, numero di pagina a destra ed etichette piccole sopra le righe: impostazione del CNI-MU del C-130J, scelta dall'utente.
dofile(LockOn_Options.script_path .. "avio/disegno.lua")
local f = fondo(3.3, 2.444); local P, H, X = .505, .132, 1.38      -- blocco di testo largo 2,76 pollici, misurato sulla foto del 2014
local Hp = .098; local GAP = (H * 1.11 - Hp * 1.11) * 128 / 170      -- corpo piccolo: stesso passo del grande
rett(0, 0, 3.3, 2.444, M_("fosforo", 2), { p = f, op = "C_BRT" })      -- lieve luce diffusa del fondo
local function t(n, x, y, al, piccolo) testo(nil, x, y, piccolo and Hp or H, "fosforo", al, { p = f, testo = n, op = "C_BRT", lar = 1.11, passo = piccolo and GAP }) end
t("C_T", 0, 1.14, "Center"); t("C_P", X, 1.14, "Right", true); t("C_I", 0, .0425, "Center")
for k = 1, 4 do local y = .80 - (k - 1) * P; t("C_H" .. k, -X, y + .155, "Left", true); t("C_L" .. k, -X, y, "Left"); t("C_S" .. k, -X, y, "Left", true); t("C_R" .. k, X, y, "Right") end
local yn = -.95; t("C_N", -1.24, yn, "Left")
for _, s in ipairs { -1, 1 } do linea({ { s * 1.29, yn + .1 }, { s * 1.38, yn + .1 }, { s * 1.38, yn - .1 }, { s * 1.29, yn - .1 } }, "fosforo", { p = f, op = "C_BRT", sp = .018 }) end
vetro(3.3, 2.444, f)
