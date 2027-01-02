-- Schermo basso di DSO e OSO, 6,4 x 4,9 pollici. OSO: SMS, le tre stive coi lanciatori, oppure WPN. DSO: tabella scelta coi tasti della carta (formato della foto 12189267143).
-- Il testo vero di queste pagine non si legge: contenuto e colonne sono quelli gia' in uso nel TSD anteriore e nella CDU.
dofile(LockOn_Options.script_path .. "avio/disegno.lua")
local l = LATO .. "_"; local W, H = 6.4, 4.9; local f = fondo(W, H); local function p(o) return opz({ p = f }, o) end
bordo(0, 0, W - .16, H - .16, "ciano", p { sp = .022 })
local y0, passo, h = 2.05, .30, .15
if LATO == "O" then      -- SMS, O_BP == 1: le tre stive viste da dietro guardando il muso (destra dell'aereo a destra), ognuna col suo lanciatore e ogni arma al suo posto. Dati da oso.lua (pag_sms)
	-- Posizioni: le stesse di V.metri in stive.lua, cioe' quelle a cui la mod aggancia le armi (MPRL misurato, CBM e SECBM stimati). Colori e riquadri come le pagine FUEL e WPN.
	local O, STV, SAG = dofile(LockOn_Options.script_path .. "avio/oso.lua"), dofile(LockOn_Options.script_path .. "avio/stive.lua"), dofile(LockOn_Options.script_path .. "avio/sagome_armi.lua")
	local g = gruppo(0, 0, { p = f, se = { { "O_BP", .5, 1.5 } } }); local function q(o) return opz({ p = g }, o) end
	local function disco(x, y, r, c, o) local v = {}; for i = 0, 15 do local a = i / 16 * 2 * math.pi; v[i + 1] = { x + r * math.sin(a), y + r * math.cos(a) } end; poli(v, M_(c), o) end
	local function in_(par, k) return { { par, k - .5, k + .5 } } end
	-- icona dell'arma n lunga h (texture di strumenti/armi_tex.py): il colore dice lo stato; coricata = muso a sinistra
	local function sagoma(n, h, col, vuota, o, coricata) local a = h / SAG.PIENA; figura(o.px or 0, o.py or 0, coricata and a or a / 2 * (h < .31 and not coricata and 1.3 or 1), coricata and a / 2 or a, M_(col, 255, coricata and "armi_l" or "armi"), opz(o, { uv = SAG.uv(n, vuota, coricata) })) end
	local function numero(par, x, y, h, o) for st, col in ipairs { "bianco", "grigio", "ciano" } do testo(nil, x, y, h, col, "Center", opz(o, { testo = par .. "L", se = in_(par, st) })) end end      -- numero del posto: bianco carico, grigio sganciato, ciano prossima
	-- un posto: puntino = mai caricato; icona verde = carico; ciano = prossima arma; icona vuota grigia = sganciato; quadratino bianco = bersaglio assegnato. sx, nx = scarto dell'icona e del numero dal centro del posto
	local function posto(par, sis, H, h, sx, nx, o)
		local function z(t) return opz(o, t) end
		disco(0, 0, .022, "grigio", z { se = in_(par, 0) })
		for _, q_ in ipairs(STV.OGGETTI) do if q_.sis == sis then local n = SAG.N[q_.s]; local function s(st) return z { px = sx, se = in_(par .. "C", n * 4 + st) } end
			sagoma(n, H, "verde", false, s(1)); sagoma(n, H, "ciano", false, s(3)); sagoma(n, H, "grigio", true, s(2)) end end
		if nx then numero(par, nx, -H * .3, h, o) end
		rett(sx - H * .28, H * .38, .045, .045, M_ "bianco", z { se = { { par .. "G", .5, 1.5 } } })
	end
	testo("SMS", 0, 2.24, .13, "verde", "Center", q()); testo(nil, -3.02, 2.24, .10, "giallo", "Left", q { testo = "SM_CON" }); testo(nil, 3.02, 2.24, .10, "verde", "Right", q { testo = "SM_OK" }); testo(nil, 3.02, 2.24, .10, "giallo", "Right", q { testo = "SM_NO" })
	local LA, PAV, BOCCA = .96, -1.10, .34      -- mezza larghezza della colonna, pavimento della stiva, mezza apertura dei portelli
	for i, nome in ipairs { "FWD", "INTMD", "AFT" } do local cx = (i - 2) * 2.04; local b = "SM_" .. i; local c = gruppo(cx, 0, q()); local function p(o) return opz({ p = c }, o) end
		bordo(0, .01, 2 * LA + .04, 4.18, "verdino", p { sp = .016 }); bordo(0, .01, 2 * LA + .04, 4.18, "verde", p { sp = .040, se = in_("SM_SEL", i) })
		testo(nome, -LA + .06, 1.97, .12, "verde", "Left", p()); testo(nil, LA - .06, 1.97, .10, "ciano", "Right", p { testo = b .. "S" })
		testo(nil, -LA + .06, 1.77, .085, "ciano", "Left", p { testo = b .. "X" }); testo(nil, LA - .06, 1.77, .10, "bianco", "Right", p { testo = b .. "N" })
		linea({ { -LA, 1.64 }, { LA, 1.64 } }, "verdino", p()); testo(nil, 0, .25, .12, "grigio", "Center", p { testo = b .. "E" })
		-- pareti, pavimento e portelli, che si aprono verso il basso con l'angolo vero del portello
		for _, s in ipairs { -1, 1 } do linea({ { s * .88, 1.30 }, { s * .88, PAV + .12 }, { s * .80, PAV }, { s * BOCCA, PAV } }, "grigio", p { sp = .024 })
			local a = gruppo(s * BOCCA, PAV, p { rot = b .. "P", gr = s * math.pi / 2 }); for k, col in ipairs { "grigio", "giallo", "verde" } do linea({ { 0, 0 }, { -s * (BOCCA - .02), 0 } }, col, { p = a, sp = .050, se = in_(b .. "PC", k) }) end end
		for k, d in ipairs { { "CL", "grigio" }, { "MOVE", "giallo" }, { "OPEN", "verde" } } do testo("DOOR", -.65, PAV - .17, .085, d[2], "Center", p { se = in_(b .. "PC", k) }); testo(d[1], .65, PAV - .17, .085, d[2], "Center", p { se = in_(b .. "PC", k) }) end
		-- MPRL: il tamburo gira con l'angolo vero; i numeri restano dritti. In basso la posizione di sgancio
		local R, Y0 = .62, .27; local m = gruppo(0, Y0, p { se = in_(b .. "Y", 3) }); local t = gruppo(0, 0, { p = m, rot = b .. "A", gr = -2 * math.pi })
		for k = 1, 8 do local a = (k - 1) * math.pi / 4; linea({ { .35 * math.sin(a), .35 * math.cos(a) }, { .41 * math.sin(a), .41 * math.cos(a) } }, "grigio", { p = t, sp = .030 }) end
		disco(0, 0, .35, "scafo", { p = t }); cerchio(0, 0, .35, "grigio", { p = t, n = 32, sp = .024 }); cerchio(0, 0, .10, "grigio", { p = t, n = 18, sp = .020 })
		for k = 1, 8 do local a = (k - 1) * math.pi / 4; numero(b .. "_" .. k, 0, 0, .10, { p = gruppo(.25 * math.sin(a), .25 * math.cos(a), { p = t, rot = b .. "A", gr = 2 * math.pi }) }) end      -- numeri sulla faccia del tamburo, sempre dritti
		for k = 1, 8 do local a = (k - 1) * math.pi / 4; posto(b .. "_" .. k, "MPRL", .47, .10, 0, nil, { p = gruppo(R * math.sin(a), R * math.cos(a), { p = t, rot = b .. "A", gr = 2 * math.pi }) }) end
		for k, col in ipairs { "verde", "giallo", "giallo" } do local se = in_(b .. "R", k); linea({ { -.27, Y0 - R - .14 }, { -.27, Y0 - R - .29 }, { .27, Y0 - R - .29 }, { .27, Y0 - R - .14 } }, col, { p = c, sp = .034, se = se }); testo(({ "IN POSITION", "ROTATING", "NOT ALIGNED" })[k], 0, 1.47, .09, col, "Center", p { se = se }) end
		poli({ { -.07, PAV + .24 }, { .07, PAV + .24 }, { 0, PAV + .12 } }, M_ "grigio", { p = m })
		-- CBM e SECBM: due file, quella verso il muso in alto e quella verso la coda in basso
		for y, sis in ipairs { "CBM", "SECBM" } do local v = gruppo(0, 0, p { se = in_(b .. "Y", y) }); local n = STV.SISTEMA[sis].n; local ex, ey, H, h, d0, ya, sx, nx = .43 / .42, .27 / .42, .30, .066, -.65, -.89, -.05, .065; if y == 2 then ex, ey, H, h, d0, ya, sx, nx = .56 / .62, .47 / .70, .47, .10, -.45, -.80, -.05, .135 end
			for k = 1, n do local dietro = k > n / 2; local _, my, mz = STV.metri(sis, k); posto(b .. "_" .. k, sis, H, h, sx, nx, { p = gruppo(mz * ex, (dietro and ya or ya + 1.24) + (my - d0) * ey, { p = v }) }) end
			testo("FWD ROW", 0, 1.47, .08, "grigio", "Center", { p = v }); testo("AFT ROW", 0, y == 1 and .145 or .055, y == 1 and .07 or .08, "grigio", "Center", { p = v }) end
		-- inventario per tipo: rimaste / caricate
		for r = 1, O.N_TIPI do local x, y = r <= 3 and -LA + .03 or .03, -1.53 - (r - 1) % 3 * .185; for n = 1, #SAG.NOMI do sagoma(n, .23, "verde", false, p { px = x + .12, py = y, se = in_(b .. "F" .. r, n) }, true) end      -- tre righe per colonna
			testo(nil, x + .26, y, .07, "bianco", "Left", p { testo = b .. "T" .. r, lar = .9 }); testo(nil, x + .90, y, .07, "bianco", "Right", p { testo = b .. "Q" .. r, lar = .9 }) end
	end
	-- significato dei simboli
	local y = -2.24; for _, z in ipairs { { -2.90, "LOADED", "verde" }, { -2.05, "NEXT", "ciano" }, { -1.37, "RELEASED", "grigio" } } do sagoma(SAG.N["MK-84"], .25, z[3], z[3] == "grigio", q { px = z[1], py = y }, true); testo(z[2], z[1] + .15, y, .08, "verdino", "Left", q()) end
	rett(-.50, y, .055, .055, M_ "bianco", q()); testo("TGT SET", -.41, y, .08, "verdino", "Left", q()); testo("LOOKING FWD", .28, y, .08, "verdino", "Left", q())
end
if LATO ~= "O" then      -- tabella scelta (solo DSO: sull'OSO al suo posto c'e' SMS)
	local Q = dofile(LockOn_Options.script_path .. "avio/mfd.lua")
	rett(0, y0, W - .3, passo * .9, M_ "viola", p { y = l .. "SEL", gy = -passo, se = { { l .. "SEL", .5, 9 } } })
	for i = 1, Q.RIGHE do for j, x in ipairs { -2.98, .12, .95, 2.02, 2.98, -2.00 } do testo(nil, x, y0 - (i - 1) * passo, h, i == 1 and "giallo" or "verde", (j == 1 or j == 6) and "Left" or "Right", p { testo = l .. "G" .. i .. "_" .. j }) end end
	bordo(0, y0, W - .3, passo * .92, "giallo", p { y = l .. "BOX", gy = -passo, sp = .014, se = { { l .. "BOX", .5, 9 } } })
end
if LATO == "O" then      -- TABLE o WPN sui tasti in basso
	local O = dofile(LockOn_Options.script_path .. "avio/oso.lua"); local WP = dofile(LockOn_Options.script_path .. "avio/pagina_wpn.lua"); local U0 = U; local K = 6.4 / 7.36; U = U0 * K; local w, h_ = W / K, H / K
	WP.copri(w, h_, f, "O_BP", 1.5, 2.5)
	local function posto(i) if i <= 16 then local k = (i - 1) % 8 + 1; return (k - 4.5) * 6.4 * .88 / 7 / K, i <= 8 and h_ / 2 - .13 or .20 - h_ / 2, "Center" end; local k = (i - 17) % 6 + 1; local y = (3.5 - k) * 4.9 * .86 / 5 / K; if i <= 22 then return -w / 2 + .08, y, "Left" end; return w / 2 - .08, y, "Right" end
	WP.pagina(gruppo(0, 0, { p = f, se = { { "O_BP", 1.5, 2.5 } } }), O.BASSO, posto)
	WP.tasti(f, O.PAG_BASSO, posto); WP.riq(f, O.PAG_BASSO, posto, "SMS", "O_BP", .5, 1.5); WP.riq(f, O.PAG_BASSO, posto, "WPN", "O_BP", 1.5, 2.5); U = U0
end
if SCHERMO_OSO then local l = LUMINOSITA; LUMINOSITA = nil; rett(0, 0, W, H, M_ "grigio", { p = f, nome = "velo", op = "VEL_O" .. SCHERMO_OSO }); LUMINOSITA = l end      -- contrasto basso
vetro(W, H, f, .3)      -- vano posteriore: solo quattro finestrini piccoli, il riflesso pieno copriva la pagina
