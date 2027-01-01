-- Schermo basso di DSO e OSO, 6,4 x 4,9 pollici. OSO: tre righe con barra e riquadro a destra (formato del video a 111 s), una per stiva. DSO e OSO: tabella scelta coi tasti della carta (formato della foto 12189267143).
-- Il testo vero di queste pagine non si legge: contenuto e colonne sono quelli gia' in uso nel TSD anteriore e nella CDU.
dofile(LockOn_Options.script_path .. "avio/disegno.lua")
local l = LATO .. "_"; local W, H = 6.4, 4.9; local f = fondo(W, H); local function p(o) return opz({ p = f }, o) end
bordo(0, 0, W - .16, H - .16, "ciano", p { sp = .022 })
local y0, passo, h = 2.05, .30, .15
if LATO == "O" then
	y0, passo, h = -.55, .235, .125
	linea({ { -3.05, 2.12 }, { 3.05, 2.12 } }, "verdino", p()); linea({ { -1.55, 2.12 }, { -1.55, -.22 } }, "verdino", p()); linea({ { 1.95, 2.12 }, { 1.95, -.22 } }, "verdino", p())
	for i, n in ipairs { "FWD", "INTMD", "AFT" } do local y = 1.72 - (i - 1) * .76; local b = "RB" .. i
		testo(n, -2.98, y + .14, .15, "verde", "Left", p()); testo(nil, -2.98, y - .12, .13, "verde", "Left", p { testo = b .. "S" })
		-- barra: scorre dentro la maschera, piena quando c'e' tutto il carico di partenza
		maschera(.20, y + .08, 3.2, .16, { p = f }); rett(-3.2, 0, 3.2, .16, M_ "verdino", { p = gruppo(.20, y + .08, { p = f, liv = LIV + 1, x = b .. "X", gx = 3.2 }), liv = LIV + 1 }); fine_maschera(.20, y + .08, 3.2, .16, { p = f })
		bordo(.20, y + .08, 3.2, .16, "verde", p()); testo(nil, -1.38, y - .16, .13, "verde", "Left", p { testo = b .. "Q" }); testo(nil, 1.80, y - .16, .13, "verde", "Right", p { testo = b .. "P" })
		bordo(2.50, y, .95, .30, "verde", p()); rett(2.50, y, .95, .30, M_ "verde", p { se = { { "RP" .. i, 1.5, 2.5 } } })
		testo("OPEN", 2.50, y, .14, "nero", "Center", p { se = { { "RP" .. i, 1.5, 2.5 } } }); testo("CL", 2.50, y, .14, "verde", "Center", p { se = { { "RP" .. i, -.5, .5 } } }) end
	linea({ { -3.05, -.22 }, { 3.05, -.22 } }, "verdino", p())
end
local Q = dofile(LockOn_Options.script_path .. "avio/mfd.lua")
rett(0, y0, W - .3, passo * .9, M_ "viola", p { y = l .. "SEL", gy = -passo, se = { { l .. "SEL", .5, 9 } } })
for i = 1, Q.RIGHE do for j, x in ipairs { -2.98, .12, .95, 2.02, 2.98, -2.00 } do testo(nil, x, y0 - (i - 1) * passo, h, i == 1 and "giallo" or "verde", (j == 1 or j == 6) and "Left" or "Right", p { testo = l .. "G" .. i .. "_" .. j }) end end
bordo(0, y0, W - .3, passo * .92, "giallo", p { y = l .. "BOX", gy = -passo, sp = .014, se = { { l .. "BOX", .5, 9 } } })
if LATO == "O" then      -- TABLE o WPN sui tasti in basso
	local O = dofile(LockOn_Options.script_path .. "avio/oso.lua"); local WP = dofile(LockOn_Options.script_path .. "avio/pagina_wpn.lua"); local U0 = U; local K = 6.4 / 7.36; U = U0 * K; local w, h_ = W / K, H / K
	WP.copri(w, h_, f, "O_BP", 1.5, 2.5)
	local function posto(i) if i <= 16 then local k = (i - 1) % 8 + 1; return (k - 4.5) * 6.4 * .88 / 7 / K, i <= 8 and h_ / 2 - .13 or .20 - h_ / 2, "Center" end; local k = (i - 17) % 6 + 1; local y = (3.5 - k) * 4.9 * .86 / 5 / K; if i <= 22 then return -w / 2 + .08, y, "Left" end; return w / 2 - .08, y, "Right" end
	WP.pagina(gruppo(0, 0, { p = f, se = { { "O_BP", 1.5, 2.5 } } }), O.BASSO, posto)
	WP.tasti(f, O.PAG_BASSO, posto); WP.riq(f, O.PAG_BASSO, posto, "TABLE", "O_BP", .5, 1.5); WP.riq(f, O.PAG_BASSO, posto, "WPN", "O_BP", 1.5, 2.5); U = U0
end
if SCHERMO_OSO then local l = LUMINOSITA; LUMINOSITA = nil; rett(0, 0, W, H, M_ "grigio", { p = f, nome = "velo", op = "VEL_O" .. SCHERMO_OSO }); LUMINOSITA = l end      -- contrasto basso
vetro(W, H, f, .3)      -- vano posteriore: solo quattro finestrini piccoli, il riflesso pieno copriva la pagina
