-- Pagina di avanzamento del carico a terra: finestra piccola a destra, resta aperta mentre la squadra di DCS lavora.
-- Tutto quello che mostra e' letto dall'aereo (carburante e armi a bordo): nessuna stima e nessuna barra a tempo. Non sa niente di DCS: si prova al banco.
-- leggi() rende { kg = carburante, armi = { { s, n } }, volo = in volo } oppure nil; iniziale e finale sono configurazioni di carico_dati.lua
return function(D, iniziale, finale, leggi, ora)
	local V = { L = 460, A = 448, stato = "WAIT" }; local KG, PASSO, FERMO = 2.20462, .5, 4
	local FONDO, PAN, LINEA, TESTO, SPENTO, CIANO, VERDE, AMBRA, NERO = "0x0e1318ff", "0x171f28ff", "0x3a4957ff", "0xe3eaf0ff", "0x8d9dabff", "0x58c4eaff", "0x72cf8eff", "0xf0b648ff", "0x0a0e12ff"
	local meta, cambia = 0, false; for i, s in ipairs(finale.stive) do local _, n = D.riassunto(finale, i); meta = meta + n; local v = iniziale.stive[i]; if s.sis ~= v.sis or s.ignoto ~= v.ignoto then cambia = true end; for k = 1, 28 do if s.posti[k] ~= v.posti[k] then cambia = true end end end
	local inizio, kg0, firma0, mosso, firma, dal, fine, ultimo = ora(), nil, nil, false, nil, 0, nil, -1
	local ignoto = false; for _, s in ipairs(finale.stive) do if s.ignoto then ignoto = true end end
	local function mille(v) local s = ("%d"):format(math.floor(v + .5)); while true do local n; s, n = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2"); if n == 0 then return s end end end
	-- rende "via" quando la finestra va chiusa, true se c'e' qualcosa di nuovo da disegnare
	function V.passo()
		local t = ora(); if t - ultimo < PASSO then return false end; ultimo = t
		local q = leggi(); if not q or q.volo then return "via" end; V.q = q; q.tot = 0; local f = {}; for _, a in ipairs(q.armi) do q.tot = q.tot + a.n; f[#f + 1] = a.s .. a.n end; table.sort(f); f = table.concat(f, "|") .. (q.cm and "|cm" .. q.cm.chaff .. "+" .. q.cm.flare or "") .. "|" .. math.floor(q.kg / 50)      -- a motori accesi il consumo muove il carburante di continuo: conta solo il rifornimento, circa 40 kg/s
		local arm = f:gsub("|cm[^|]*", ""):match "^(.*)|[^|]*$"; if not kg0 then kg0, firma0 = q.kg, arm end; if arm ~= firma0 then mosso = true end
		if f ~= firma then if firma then V.visto = true end; firma, dal = f, t end
		local carb = math.abs(q.kg - finale.carb) < .01 * D.PIENO_KG; local armi = not cambia or mosso and (ignoto or q.tot == meta)
		local cm = not q.cm or q.cm.chaff == finale.chaff and q.cm.flare == finale.flare
		if carb and armi and cm and t - dal >= FERMO then V.stato = "COMPLETE"; fine = fine or t else V.stato, fine = V.visto and t - dal < 30 and "SERVICING" or "WAIT", nil end
		V.t = (fine or t) - inizio; if fine and t - fine > 12 or t - dal > 600 then return "via" end; return true
	end
	function V.disegna()
		local fig = {}; local function r(x, y, w, h, f, b) fig[#fig + 1] = { k = "r", x = x, y = y, w = w, h = h, f = f, b = b } end
		local function t(x, y, w, h, s, g, col, al) fig[#fig + 1] = { k = "t", x = x, y = y, w = w, h = h, s = tostring(s), g = g or 14, col = col or TESTO, al = al or "min" } end
		local function barra(y, f, da) r(20, y, 420, 16, NERO, LINEA); f = math.max(0, math.min(1, f)); if f > .004 then r(21, y + 1, math.max(1, math.floor(418 * f)), 14, "0x3f9463ff") end; if da then r(20 + math.floor(418 * math.max(0, math.min(1, da))), y - 4, 2, 24, CIANO) end end
		r(0, 0, 460, 448, FONDO, LINEA); r(0, 0, 460, 44, PAN, LINEA); t(20, 0, 250, 44, "GROUND SERVICE", 18)
		local q = V.q; local col = V.stato == "COMPLETE" and VERDE or V.stato == "SERVICING" and CIANO or AMBRA; t(230, 0, 210, 44, V.stato == "WAIT" and "WAITING FOR CREW" or V.stato, 14, col, "max")
		t(20, 56, 200, 20, "FUEL", 13, SPENTO); if q then t(120, 56, 320, 20, mille(q.kg * KG) .. " / " .. mille(finale.carb * KG) .. " LB", 15, TESTO, "max"); barra(82, q.kg / D.PIENO_KG, finale.carb / D.PIENO_KG) end
		t(20, 118, 200, 20, "STORES", 13, SPENTO); if q then t(120, 118, 320, 20, ignoto and tostring(q.tot) or q.tot .. " / " .. meta, 15, TESTO, "max"); barra(144, ignoto and 0 or meta > 0 and q.tot / meta or 0) end
		t(20, 178, 200, 20, "ON BOARD NOW", 13, SPENTO)
		if q then if #q.armi == 0 then t(20, 200, 420, 22, "NO STORES", 14, SPENTO) end; for k, a in ipairs(q.armi) do if k > 7 then break end; local y = 178 + k * 24; if k == 7 and #q.armi > 7 then t(20, y, 420, 22, "+ " .. #q.armi - 6 .. " MORE TYPES", 13, SPENTO) else t(20, y, 340, 22, a.s, 14); t(360, y, 80, 22, a.n, 14, TESTO, "max") end end end
		local s = math.floor(V.t or 0); if q and q.cm then t(20, 380, 420, 22, ("CHAFF  %d / %d     FLARE  %d / %d"):format(q.cm.chaff, finale.chaff, q.cm.flare, finale.flare), 14) end; t(20, 412, 220, 24, ("ELAPSED %02d:%02d"):format(math.floor(s / 60), s % 60), 13, SPENTO); t(200, 412, 240, 24, "CTRL+C  LOADOUT", 13, SPENTO, "max"); return fig
	end
	function V.premi() return false end; function V.trascina() return false end; function V.rilascia() return false end
	return V
end
