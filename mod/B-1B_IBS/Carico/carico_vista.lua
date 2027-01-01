-- Schermata di carico, disegno e clic. Rende un elenco di figure in uno spazio di 1600 x 900: r = rettangolo, t = testo, i = immagine, e = casella di testo.
-- Non sa niente di DCS: carico_dcs.lua trasforma le figure in oggetti dxgui, prove/disegna.py in un'immagine. Testi in inglese.
return function(D, H)      -- D = carico_dati, H = chi ospita: modo, nomi(), carica(n), salva(n, c), cancella(n), cambiato(c), chiudi(conferma), originale(), ammesso(i, k, q)
	local STV = D.STV
	local V = { L = 1600, A = 900, c = D.nuovo(), sel = 1, q = nil, pag = 0, scelta = nil, nome = "", msg = nil }
	local FONDO, PAN, PAN2, LINEA, TESTO, SPENTO, CIANO, VERDE, AMBRA, ROSSO, NERO = "0x0e1318ff", "0x171f28ff", "0x202b36ff", "0x3a4957ff", "0xe3eaf0ff", "0x8d9dabff", "0x58c4eaff", "0x72cf8eff", "0xf0b648ff", "0xe8655cff", "0x0a0e12ff"
	local TINTE = { "0x4d8fd6ff", "0x47b39cff", "0xc58be0ff", "0xe0a04aff", "0xd9728aff", "0x9dbb55ff", "0x7f8fe8ff" }
	local fig, clic
	local function r(x, y, w, h, f, b) fig[#fig + 1] = { k = "r", x = x, y = y, w = w, h = h, f = f, b = b } end
	local function t(x, y, w, h, s, g, col, al) fig[#fig + 1] = { k = "t", x = x, y = y, w = w, h = h, s = tostring(s), g = g or 14, col = col or TESTO, al = al or "min" } end
	local function tocca(x, y, w, h, f, tasto) clic[#clic + 1] = { x = x, y = y, w = w, h = h, f = f, tasto = tasto } end
	local function mille(v) local s = ("%d"):format(math.floor(v + .5)); while true do local n; s, n = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2"); if n == 0 then return s end end end
	local function bottone(x, y, w, h, s, f, o) o = o or {}
		r(x, y, w, h, o.on and "0x1f4f63ff" or PAN2, o.on and CIANO or LINEA); t(x + 4, y, w - 8, h, s, o.g or 14, o.spento and "0x566470ff" or o.col or (o.on and "0xffffffff" or TESTO), "mid"); if f and not o.spento then tocca(x, y, w, h, f) end end
	local function dopo(ok, m) V.msg = not ok and m and { s = m, col = AMBRA } or nil; if ok then H.cambiato(V.c) end end
	local function dillo(s, col) V.msg = { s = s, col = col or VERDE } end
	function V.tinta(q) local n = 0; for _, o in ipairs(STV.OGGETTI) do if o.sis == q.sis then n = n + 1; if o == q then return TINTE[n] end end end end

	local C_CH, C_FL = "0x6fa9dcff", "0xe0a04aff"      -- chaff e flare
	local EXCM = 4                               -- V.sel: 1-3 le stive, 4 le contromisure
	-- aereo dall'alto: immagine 1024 x 1024 = 46 m, centro a x = 1,75 m (strumenti/vista_alto.py)
	local AX, AY, AL = 20, 64, 620; local PM = AL / 46
	local function su(x, z) return AX + AL / 2 + z * PM, AY + AL / 2 - (x - 1.75) * PM end
	local TANK = { F1 = { 13.2, 0, 44, 30 }, F2 = { .4, 0, 44, 30 }, F3 = { -2.2, 0, 44, 30 }, F4 = { -10.9, 0, 44, 30 }, ML = { -.9, -3.35, 40, 34 }, MR = { -.9, 3.35, 40, 34 }, WL = { -1.4, -10, 92, 26 }, WR = { -1.4, 10, 92, 26 } }      -- posizioni schematiche
	local CARTE = { { 452, 176, 1 }, { 34, 262, -1 }, { 452, 540, 1 } }
	local function aereo(n)
		r(AX, AY, AL, AL, PAN, LINEA); fig[#fig + 1] = { k = "i", x = AX, y = AY, w = AL, h = AL, file = "b1b_carico_alto.png" }
		t(AX + 14, AY + 10, 300, 20, "SELECT A BAY", 13, SPENTO)
		for _, k in ipairs { "F1", "F2", "F3", "F4", "ML", "MR", "WL", "WR" } do local p = TANK[k]; local x, y = su(p[1], p[2]); x, y = math.floor(x - p[3] / 2), math.floor(y - p[4] / 2); local f = n.cap[k] > 0 and math.min(1, n.q[k] / n.cap[k]) or 0
			r(x, y, p[3], p[4], NERO, LINEA); local h = math.floor((p[4] - 2) * f + .5); if h > 0 then r(x + 1, y + p[4] - 1 - h, p[3] - 2, h, "0x2f6b4aff") end
			t(x, y, p[3], p[4] / 2, k, 10, "0xb5e6c6ff", "mid"); t(x, y + p[4] / 2 - 1, p[3], p[4] / 2, ("%.1f"):format(n.q[k] / 1000), 11, "0xffffffff", "mid") end
		for i, s in ipairs(STV.STIVE) do local x, y = su(s.x, 0); local w, h = 60, 62; x, y = math.floor(x - w / 2), math.floor(y - h / 2); local on = V.sel == i; local c = V.c.stive[i]; local l, q = D.riassunto(V.c, i)
			local z = CARTE[i]; local cx, cy = z[1], z[2]; local cw, ch = 174, 64; local my = y + h / 2; local dx = z[3] > 0 and x + w or cx + cw; local col = on and CIANO or LINEA
			local gomito = z[3] > 0 and cx + 20 or cx + cw - 20; local ya = math.floor(math.min(my, cy + (my > cy and ch or 0))); local yb = math.floor(math.max(my, cy + (my > cy and ch or 0)))
			r(math.min(x + (z[3] > 0 and w or 0), gomito), math.floor(my), math.abs(gomito - (x + (z[3] > 0 and w or 0))), 1, col); r(gomito, ya, 1, yb - ya, col)
			r(x, y, w, h, on and "0x1f4f63ff" or "0x141b22ff", on and CIANO or "0x9fb0bfff"); t(x, y + 4, w, 16, D.NOMI[i], 12, on and "0xffffffff" or TESTO, "mid"); t(x, y + 18, w, 26, c.ignoto and "?" or q, 20, q > 0 and "0xffffffff" or SPENTO, "mid"); t(x, y + 43, w, 14, c.sis or "EMPTY", 10, SPENTO, "mid")
			r(cx, cy, cw, ch, PAN2, col); local r1, r2 = l[1], l[2]
			t(cx + 8, cy + 5, 100, 16, D.NOMI[i] .. " BAY", 12, on and CIANO or SPENTO); t(cx + 74, cy + 5, cw - 82, 16, mille(n.stiva[i]) .. " LB", 12, SPENTO, "max")
			t(cx + 8, cy + 23, cw - 16, 18, r1 and ("%d X %s"):format(r1.n, r1.s) or c.sis and c.sis .. ", NO STORES" or "EMPTY", 13, r1 and TESTO or SPENTO)
			t(cx + 8, cy + 41, cw - 16, 18, r2 and (#l > 2 and ("%d X %s  + %d MORE"):format(r2.n, r2.s, #l - 2) or ("%d X %s"):format(r2.n, r2.s)) or "", 13)
			local f = function() V.sel, V.q, V.msg = i, nil, nil end; tocca(x, y, w, h, f); tocca(cx, cy, cw, ch, f) end
		-- lanciatori di chaff e flare, dietro la cabina (posizioni di aereo.lua)
		do local on = V.sel == EXCM; local col = on and CIANO or LINEA; local cx, cy, cw, ch = 34, 104, 174, 48; local _, y = su(13.8, 0); y = math.floor(y)
			r(cx + cw, cy + 24, 86, 1, col); r(cx + cw + 86, cy + 24, 1, y - cy - 24, col); r(cx + cw + 86, y, 8, 1, col)
			for _, x in ipairs { 302, 353 } do r(x, y - 8, 5, 16, on and CIANO or "0x9fb0bfff") end
			r(cx, cy, cw, ch, PAN2, col); t(cx + 8, cy + 5, 100, 16, "EXCM PODS", 12, on and CIANO or SPENTO); t(cx + 74, cy + 5, cw - 82, 16, ("%d / %d"):format(V.c.chaff + V.c.flare, D.CM_MAX), 12, SPENTO, "max")
			t(cx + 8, cy + 24, cw - 16, 18, ("%d CHAFF  %d FLARE"):format(V.c.chaff, V.c.flare), 13); tocca(cx, cy, cw, ch, function() V.sel, V.q, V.msg = EXCM, nil, nil end) end
	end

	-- carburante: solo il totale si sceglie; DCS non accetta altro
	local BX, BY, BL = 36, 736, 588
	local function metti_carb(f) V.c.carb = math.max(0, math.min(1, f)) * D.PIENO_KG; V.msg = nil end
	local function carburante(n)
		r(20, 694, 620, 86, PAN, LINEA); local f = V.c.carb / D.PIENO_KG
		t(36, 700, 120, 26, "FUEL", 14, SPENTO); t(90, 700, 330, 26, ("%s LB   %s KG   %d%%"):format(mille(n.carb), mille(V.c.carb), math.floor(f * 100 + .5)), 16)
		r(BX, BY, BL, 12, NERO, LINEA); if f > .004 then r(BX + 1, BY + 1, math.floor((BL - 2) * f), 10, "0x3f9463ff") end; r(math.floor(BX + BL * f) - 4, BY - 4, 8, 20, TESTO)
		tocca(BX - 6, BY - 8, BL + 12, 28, function(x) V.tira = function(x_) metti_carb((x_ - BX) / BL) end; V.tira(x); H.cambiato(V.c) end)
		for k, p in ipairs { 25, 50, 75, 100 } do bottone(424 + (k - 1) * 51, 700, 47, 24, p .. "%", function() metti_carb(p / 100); H.cambiato(V.c) end, { g = 12, on = math.abs(f * 100 - p) < .5 }) end
		t(36, 757, 590, 18, "Tank split is computed by the aircraft from the total. Values in thousands of LB; capacities are estimates.", 11, SPENTO)
	end
	local function pesi(n)
		r(20, 790, 620, 90, PAN, LINEA)
		for k, q in ipairs { { "EMPTY", n.vuoto }, { "STORES", n.carico }, { "FUEL", n.carb }, { "GROSS WEIGHT", n.lordo, n.troppo and ROSSO or VERDE }, { "MAXIMUM", n.max } } do local x = 36 + (k - 1) * 120; t(x, 796, 116, 16, q[1], 12, SPENTO); t(x, 812, 116, 24, mille(q[2]), 18, q[3] or TESTO) end
		t(36, 846, 66, 26, "CG", 14, SPENTO); t(66, 846, 110, 26, ("%.1f%% MAC"):format(n.cg), 16); t(190, 846, 130, 26, ("TARGET %d%%"):format(n.mira), 14, SPENTO)
		for k, q in ipairs(D.CG_MIRE) do bottone(286 + (k - 1) * 92, 847, 86, 24, q.n, function() V.c.mira = k end, { g = 12, on = V.c.mira == k }) end
		t(476, 846, 152, 26, n.troppo and "OVERWEIGHT" or "ESTIMATED", 12, n.troppo and ROSSO or SPENTO, "max")
	end

	-- posti della stiva scelta
	local SX, SY, SW, SA = 660, 178, 530, 462
	local function posto(i, k, x, y, w, h)
		local s = V.c.stive[i]; local q = s.posti[k]; local no = V.q and not (STV.va(V.q, i, k) and H.ammesso(i, k, V.q))
		r(x, y, w, h, q and V.tinta(q) or no and "0x12181eff" or PAN2, q and "0xffffff88" or no and "0x222c36ff" or LINEA)
		t(x + 4, y + 2, w - 8, 14, k, 10, q and "0x0a0e12ff" or no and "0x3f4c58ff" or SPENTO); t(x + 1, y + 10, w - 2, h - 12, q and q.s or no and "-" or "", w < 66 and 11 or 14, "0x0a0e12ff", "mid")
		tocca(x, y, w, h, function(_, _, tasto)
			if tasto == 3 then return dopo(D.metti(V.c, i, k, nil)) end
			if not V.q then if q then V.q = q; V.msg = nil else dopo(false, "SELECT A STORE FROM THE LIST") end; return end
			if not H.ammesso(i, k, V.q) then return dopo(false, V.q.s .. " IS RESTRICTED BY THE MISSION") end
			dopo(D.metti(V.c, i, k, V.q)) end)
	end
	local function posti()
		local i = V.sel; local s = V.c.stive[i]; r(SX, SY, SW, SA, PAN, LINEA); local cx = SX + SW / 2
		if s.ignoto or not s.sis then t(SX + 20, SY + 170, SW - 40, 30, s.ignoto and "UNKNOWN STORE IN THIS BAY" or "BAY EMPTY", 20, SPENTO, "mid"); t(SX + 20, SY + 200, SW - 40, 24, s.ignoto and "It is kept as it is until you select a launcher." or "Select a launcher above.", 14, SPENTO, "mid"); return end
		if s.sis == "MPRL" then local cy = SY + 206; r(cx - 62, cy - 34, 124, 68, NERO, LINEA); t(cx - 60, cy - 24, 120, 24, "MPRL", 18, TESTO, "mid"); t(cx - 60, cy, 120, 20, "ROTARY, 8 STATIONS", 11, SPENTO, "mid")
			for k = 1, 8 do local a = (k - 1) * math.pi / 4; posto(i, k, math.floor(cx + math.sin(a) * 186 - 52), math.floor(cy - math.cos(a) * 152 - 31), 104, 62) end
		else local m = STV.SISTEMA[s.sis].n / 2
			for g = 0, 1 do local x0 = SX + 14 + g * 255; t(x0, SY + 10, 246, 20, g == 0 and "FORWARD ROW" or "AFT ROW", 12, SPENTO, "mid"); r(x0, SY + 32, 246, 366, "0x11171dff", LINEA)
				for j = 1, m do local x, y, w, h
					if s.sis == "SECBM" then w, h = 76, 120; if j > 3 then x, y = x0 + 46 + (j - 4) * 80, SY + 78 else x, y = x0 + 5 + (j - 1) * 80, SY + 214 end
					else w, h = 58, 78; local f, c = 0, j; while c > (f % 2 == 0 and 4 or 3) do c = c - (f % 2 == 0 and 4 or 3); f = f + 1 end; x, y = x0 + 4 + (c - 1) * 60 + (f % 2) * 30, SY + 306 - f * 86 end
					posto(i, g * m + j, math.floor(x), math.floor(y), w, h) end end
		end
		local y, x = SY + SA - 46, SX + 14
		bottone(x, y, 104, 32, "FILL ALL", function() if not V.q then return dopo(false, "SELECT A STORE FROM THE LIST") end; for k = 1, STV.SISTEMA[s.sis].n do if STV.va(V.q, i, k) and not H.ammesso(i, k, V.q) then return dopo(false, V.q.s .. " IS RESTRICTED BY THE MISSION") end end; D.riempi(V.c, i, V.q); dopo(true) end, { spento = not V.q })
		bottone(x + 112, y, 104, 32, "CLEAR ALL", function() s.posti = {}; dopo(true) end)
		t(x + 232, y, 80, 32, "COPY TO", 12, SPENTO, "max"); local n = 0
		for a = 1, #STV.STIVE do if a ~= i then bottone(x + 322 + n * 92, y, 86, 32, D.NOMI[a], function() local f = D.copia_stiva(V.c, i, a); H.cambiato(V.c); dillo(f > 0 and ("COPIED TO %s, %d STORES NOT ALLOWED THERE"):format(D.NOMI[a], f) or "COPIED TO " .. D.NOMI[a], f > 0 and AMBRA) end); n = n + 1 end end
	end
	local function elenco()
		local i = V.sel; local s = V.c.stive[i]; local x, y, w = 1206, SY, 374; r(x, y, w, SA, PAN, LINEA); t(x + 16, y + 10, 340, 20, "STORES", 13, SPENTO)
		if not s.sis then return end
		for n, q in ipairs(D.oggetti(s.sis, i)) do local yy = y + 36 + (n - 1) * 46; local on = V.q == q; local tot = 0; for k = 1, STV.SISTEMA[s.sis].n do if STV.va(q, i, k) then tot = tot + 1 end end
			r(x + 12, yy, w - 24, 40, on and "0x1f4f63ff" or PAN2, on and CIANO or LINEA); r(x + 13, yy + 1, 8, 38, V.tinta(q)); t(x + 32, yy, 130, 40, q.s, 16)
			t(x + 150, yy, 90, 40, mille(q.kg * 2.20462) .. " LB", 13, SPENTO, "max"); t(x + 246, yy, 104, 40, STV.intero(q) and "FULL SET ONLY" or "MAX " .. tot, 12, SPENTO, "max")
			tocca(x + 12, yy, w - 24, 40, function() V.q = V.q ~= q and q or nil; V.msg = nil end) end
		t(x + 16, y + SA - 88, w - 32, 18, "Left click loads the selected store.", 12, SPENTO); t(x + 16, y + SA - 70, w - 32, 18, "Right click removes it.", 12, SPENTO)
		t(x + 16, y + SA - 44, w - 32, 30, V.msg and V.msg.s or "", 13, V.msg and V.msg.col)
	end
	-- contromisure: quanti contenitori montare per tipo e quante cartucce in tutto
	local function contromisure()
		local c = V.c; local x0, y0 = 660, 126; r(x0, y0, 920, 514, PAN, LINEA); local tot = c.chaff + c.flare
		t(x0 + 20, y0 + 14, 420, 24, "COUNTERMEASURES PODS", 16); t(x0 + 500, y0 + 10, 400, 32, ("%d / %d"):format(tot, D.CM_MAX), 24, tot >= D.CM_MAX and VERDE or TESTO, "max")
		for k, p in ipairs(D.contenitori(c)) do local x, y, w, h = x0 + 20 + (k - 1) * 80, y0 + 56, 74, 150; local n = p.chaff + p.flare; r(x, y, w, h, NERO, LINEA)      -- pieni dal basso
			local hc, hf = math.floor((h - 2) * p.chaff / D.CM_POD + .5), math.floor((h - 2) * p.flare / D.CM_POD + .5); if hc > 0 then r(x + 1, y + h - 1 - hc, w - 2, hc, C_CH) end; if hf > 0 then r(x + 1, y + h - 1 - hc - hf, w - 2, hf, C_FL) end
			local pieno = n >= D.CM_POD * .6; t(x, y + 52, w, 24, n == 0 and "EMPTY" or p.flare == 0 and "CHAFF" or p.chaff == 0 and "FLARE" or "MIXED", 15, pieno and NERO or TESTO, "mid"); if n > 0 then t(x, y + 76, w, 26, n, 20, pieno and NERO or TESTO, "mid") end
			t(x, y + h + 4, w, 16, "POD " .. k, 11, SPENTO, "mid") end
		for i, q in ipairs { { "CHAFF", "chaff", C_CH }, { "FLARE", "flare", C_FL } } do local y = y0 + 246 + (i - 1) * 82; local n, k = c[q[2]], q[2]; local P = D.CM_POD
			local function metti(v) if D.metti_cm(c, k, v) then V.msg = nil; return true end end
			r(x0 + 20, y + 6, 8, 40, q[3]); t(x0 + 40, y + 6, 90, 40, q[1], 18)
			bottone(x0 + 134, y + 6, 44, 40, "-", function() metti((math.ceil(n / P) - 1) * P); H.cambiato(c) end, { g = 22, spento = n <= 0 })
			t(x0 + 178, y + 4, 92, 26, ("%d"):format(math.ceil(n / P)), 20, TESTO, "mid"); t(x0 + 178, y + 30, 92, 16, "PODS", 11, SPENTO, "mid")
			bottone(x0 + 270, y + 6, 44, 40, "+", function() metti((math.floor(n / P) + 1) * P); H.cambiato(c) end, { g = 22, spento = n >= D.CM_MAX })
			local bx, bl = x0 + 344, 440; r(bx, y + 20, bl, 12, NERO, LINEA); local f = n / D.CM_MAX; if n > 0 then r(bx + 1, y + 21, math.max(1, math.floor((bl - 2) * f)), 10, q[3]) end; r(math.floor(bx + bl * f) - 4, y + 16, 8, 20, TESTO)
			tocca(bx - 6, y + 8, bl + 12, 36, function(x) V.tira = function(x_) metti(math.floor(math.max(0, math.min(1, (x_ - bx) / bl)) * D.CM_MAX / 12 + .5) * 12) end; V.tira(x); H.cambiato(c) end)
			t(x0 + 800, y + 6, 100, 40, n, 24, TESTO, "max") end
		t(x0 + 20, y0 + 418, 110, 34, "CHAFF / FLARE", 12, SPENTO)
		for k, q in ipairs { { 528, 0 }, { 480, 48 }, { 288, 240 }, { 144, 384 }, { 0, 528 }, { 0, 0 } } do bottone(x0 + 134 + (k - 1) * 128, y0 + 418, 118, 34, q[1] + q[2] == 0 and "EMPTY" or q[1] .. " / " .. q[2], function() c.chaff, c.flare = q[1], q[2]; dopo(true) end, { on = c.chaff == q[1] and c.flare == q[2] }) end
		t(x0 + 20, y0 + 466, 880, 18, "- and + mount whole pods, 48 cartridges each. Drag the bars for smaller changes, in steps of 12.", 12, SPENTO)
		t(x0 + 20, y0 + 484, 880, 18, "When the 528 limit is reached, adding one type removes the other.", 12, SPENTO)
	end
	local function stiva(n)
		do local x = 660 + 3 * 232; local on = V.sel == EXCM; r(x, 64, 224, 50, on and "0x1f4f63ff" or PAN, on and CIANO or LINEA); t(x + 14, 64, 110, 50, "EXCM PODS", 16, on and "0xffffffff" or TESTO); t(x + 124, 64, 88, 50, ("%d/%d"):format(V.c.chaff + V.c.flare, D.CM_MAX), 13, on and TESTO or SPENTO, "max"); tocca(x, 64, 224, 50, function() V.sel, V.q, V.msg = EXCM, nil, nil end) end
		for i = 1, 3 do local x = 660 + (i - 1) * 232; local on = V.sel == i; r(x, 64, 224, 50, on and "0x1f4f63ff" or PAN, on and CIANO or LINEA); local _, q = D.riassunto(V.c, i)
			t(x + 14, 64, 110, 50, D.NOMI[i] .. " BAY", 16, on and "0xffffffff" or TESTO); t(x + 118, 64, 96, 50, V.c.stive[i].ignoto and "UNKNOWN" or V.c.stive[i].sis and ("%s  %d/%d"):format(V.c.stive[i].sis, q, STV.SISTEMA[V.c.stive[i].sis].n) or "EMPTY", 13, on and TESTO or SPENTO, "max"); tocca(x, 64, 224, 50, function() V.sel, V.q, V.msg = i, nil, nil end) end
		if V.sel == EXCM then return contromisure() end
		t(660, 126, 90, 40, "LAUNCHER", 13, SPENTO); local s = V.c.stive[V.sel]
		for k, q in ipairs { { nil, "EMPTY" }, { "CBM", "CBM  28" }, { "SECBM", "SECBM  10" }, { "MPRL", "MPRL  8" } } do bottone(752 + (k - 1) * 112, 128, 106, 36, q[2], function() if s.sis ~= q[1] or s.ignoto then D.sistema(V.c, V.sel, q[1]); V.q = nil; dopo(true) end end, { on = s.sis == q[1] and not s.ignoto }) end
		bottone(1406, 128, 174, 36, V.c.pod and "TGT POD  ON" or "TGT POD  OFF", function() V.c.pod = not V.c.pod; dopo(true) end, { on = V.c.pod })
		posti(); elenco()
	end

	-- configurazioni salvate
	local function salvate()
		local x, y = 660, 652; r(x, y, 920, 228, PAN, LINEA); t(x + 16, y + 8, 400, 20, "SAVED CONFIGURATIONS", 13, SPENTO); local l = H.nomi(); local PP = 8; local pagine = math.max(1, math.ceil(#l / PP)); V.pag = math.max(0, math.min(V.pag, pagine - 1))
		if #l == 0 then t(x + 16, y + 90, 500, 24, "None yet. Type a name and press SAVE.", 14, SPENTO, "mid") end
		for n = 1, PP do local q = l[V.pag * PP + n]; if q then local cx, cy = x + 14 + math.floor((n - 1) / 4) * 254, y + 34 + (n - 1) % 4 * 38; local on = V.scelta == q; r(cx, cy, 248, 34, on and "0x1f4f63ff" or PAN2, on and CIANO or LINEA); t(cx + 10, cy, 228, 34, #q > 28 and q:sub(1, 26) .. ".." or q, 14); tocca(cx, cy, 248, 34, function() V.scelta, V.nome, V.msg, V.conferma = q, q, nil, nil end) end end
		if pagine > 1 then bottone(x + 14, y + 192, 60, 26, "<", function() V.pag = V.pag - 1 end, { spento = V.pag == 0 }); t(x + 80, y + 192, 90, 26, ("%d / %d"):format(V.pag + 1, pagine), 13, SPENTO, "mid"); bottone(x + 176, y + 192, 60, 26, ">", function() V.pag = V.pag + 1 end, { spento = V.pag >= pagine - 1 }) end
		x = 1206; t(x, y + 8, 200, 20, "NAME", 13, SPENTO); fig[#fig + 1] = { k = "e", x = x, y = y + 34, w = 358, h = 34, s = V.nome }
		local esiste = false; for _, q in ipairs(l) do if q == V.scelta then esiste = true end end
		bottone(x, y + 78, 174, 40, "LOAD", function() local c, m = H.carica(V.scelta); if c then V.c = c; V.q = nil; H.cambiato(c); dillo("LOADED " .. V.scelta) else dillo(m or "CANNOT LOAD", ROSSO) end end, { spento = not esiste, col = VERDE, g = 16 })
		bottone(x + 184, y + 78, 174, 40, "SAVE", function() local n = V.nome:gsub("^%s+", ""):gsub("%s+$", ""):gsub('[%c"\\\']', ""); if n == "" then return dillo("TYPE A NAME FIRST", AMBRA) end
			local c = false; for _, q in ipairs(l) do if q == n then c = true end end; if c and V.conferma ~= "S" .. n then V.conferma = "S" .. n; return dillo("NAME IN USE: PRESS SAVE AGAIN TO REPLACE", AMBRA) end
			V.conferma = nil; local ok, m = H.salva(n, V.c); if ok then V.scelta, V.nome = n, n; dillo("SAVED " .. n) else dillo(m or "CANNOT SAVE", ROSSO) end end, { g = 16 })
		bottone(x, y + 126, 174, 32, "DELETE", function() if V.conferma ~= "D" .. V.scelta then V.conferma = "D" .. V.scelta; return dillo("PRESS DELETE AGAIN TO CONFIRM", AMBRA) end; V.conferma = nil; H.cancella(V.scelta); dillo("DELETED " .. V.scelta); V.scelta = nil end, { spento = not esiste })
		bottone(x + 184, y + 126, 174, 32, "NEW", function() V.c = D.nuovo(); V.q, V.scelta, V.nome = nil, nil, ""; dopo(true) end)
		t(x, y + 170, 358, 44, "Also listed in the DCS payload lists.", 12, SPENTO)
	end

	function V.disegna()
		fig, clic = {}, {}; local n = D.conti(V.c); r(0, 0, V.L, V.A, FONDO); r(0, 0, V.L, 52, PAN); t(20, 0, 500, 52, "B-1B LOADOUT", 22)
		local no = H.ostacolo and H.ostacolo(); t(230, 0, 900, 52, no or H.titolo or "", 14, no and AMBRA or SPENTO)
		if H.modo == "RIARMO" then bottone(1446, 10, 134, 32, "REARM", function() if not (H.ostacolo and H.ostacolo()) then H.chiudi(true) end end, { spento = no ~= nil, col = n.troppo and ROSSO or VERDE }); bottone(1302, 10, 134, 32, "CANCEL", function() H.chiudi(false) end); bottone(1158, 10, 134, 32, "DCS SCREEN", function() H.originale() end)
		else bottone(1446, 10, 134, 32, "CLOSE", function() H.chiudi(true) end); bottone(1302, 10, 134, 32, "DCS SCREEN", function() H.originale() end) end
		aereo(n); carburante(n); pesi(n); stiva(n); salvate(); V.fig, V.clic, V.n = fig, clic, n; return fig
	end
	-- x, y gia' nello spazio 1600 x 900; tasto 1 = sinistro, 3 = destro. Vero se c'e' da ridisegnare
	function V.premi(x, y, tasto) for i = #V.clic, 1, -1 do local q = V.clic[i]; if x >= q.x and x < q.x + q.w and y >= q.y and y < q.y + q.h then q.f(x, y, tasto or 1); return true end end end
	function V.trascina(x) if V.tira then V.tira(x); return true end end
	function V.rilascia() if V.tira then V.tira = nil; H.cambiato(V.c); return true end end
	return V
end
