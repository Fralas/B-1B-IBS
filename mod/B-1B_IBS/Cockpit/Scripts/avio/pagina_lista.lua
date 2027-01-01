-- Schermo grande centrale, 11 x 8,3 pollici: lista a tre colonne della foto 12189267143. Si leggono "MON LIST", "SIGNAL DESCRIPTION", "LOCKED", "DOWNLOCK", "PAGE", "OF"; prima parola del titolo, prima colonna e tasti non si leggono e restano vuoti.
dofile(LockOn_Options.script_path .. "avio/disegno.lua")
local N = dofile(LockOn_Options.script_path .. "avio/retro.lua").RIGHE; local W, H = 11, 8.3; local f = fondo(W, H); local function p(o) return opz({ p = f }, o) end
testo("MON LIST", -1.60, 3.45, .20, "bianco", "Center", p()); testo("SIGNAL DESCRIPTION", .45, 3.12, .17, "verde", "Left", p())
for _, q in ipairs { { -4.70, -3.25 }, { -3.00, .20 }, { .45, 5.1 } } do linea({ { q[1], 2.94 }, { q[2], 2.94 } }, "verde", p { sp = .03 }) end
for i = 1, N do local y = 2.70 - (i - 1) * .335; testo(nil, -3.00, y, .17, "verde", "Left", p { testo = "RZ" .. i .. "V" }); testo(nil, .45, y, .17, "verde", "Left", p { testo = "RZ" .. i .. "D" }) end
testo("PAGE 1", 3.10, -3.25, .17, "ciano", "Center", p()); testo("OF 1", 4.45, -3.25, .17, "ciano", "Center", p())
do	-- LIST o WPN sui tasti in basso a destra
	local O = dofile(LockOn_Options.script_path .. "avio/oso.lua"); local WP = dofile(LockOn_Options.script_path .. "avio/pagina_wpn.lua"); local U0 = U; local K = 11 / 7.36; U = U0 * K; local w, h = W / K, H / K
	WP.copri(w, h, f, "C_BP", 1.5, 2.5)
	local function posto(i) if i <= 18 then local k = (i - 1) % 9 + 1; return (k - 5) * 11 * .88 / 8 / K, i <= 9 and h / 2 - .13 or .13 - h / 2, "Center" end; local k = (i - 19) % 8 + 1; local y = (4.5 - k) * 8.3 * .86 / 7 / K; if i <= 26 then return -w / 2 + .08, y, "Left" end; return w / 2 - .08, y, "Right" end
	WP.pagina(gruppo(0, 0, { p = f, se = { { "C_BP", 1.5, 2.5 } } }), O.TASTI[2], posto)
	WP.tasti(f, O.PAG_CENTRO, posto); WP.riq(f, O.PAG_CENTRO, posto, "LIST", "C_BP", .5, 1.5); WP.riq(f, O.PAG_CENTRO, posto, "WPN", "C_BP", 1.5, 2.5); U = U0
end
vetro(W, H, f, .3)      -- vano posteriore: solo quattro finestrini piccoli, il riflesso pieno copriva la pagina
