-- Postazioni posteriori: tasti delle carte, comandi BAY DOORS e pagine a tabella di DSO e OSO.
-- Delle pagine vere le fonti pubbliche mostrano solo il formato: qui dentro vanno soltanto dati gia' presenti nell'avionica. Cio' che non si legge resta vuoto (RIFERIMENTI.md).
local R = {}
R.STIVE, R.RIGHE = { "FWD", "INTMD", "AFT" }, 17        -- nomi dal pannello BAY DOORS; righe della lista come nel video a 111-168 s
R.PORTELLI = { 26, 130, 131 }                           -- argomenti del modello esterno
-- tasto della carta posteriore (1-9 sopra, 10-18 sotto, 19-26 sinistra, 27-34 destra) -> tasto equivalente del TSD anteriore
R.TASTI = { [1] = 2, [2] = 1, [3] = 4, [4] = 5, [5] = 3, [6] = 6 }      -- da 31 in su solo dietro: WPT, MKPT, TGT, LINK, SYS, ENTITY
for i = 0, 5 do R.TASTI[10 + i] = 31 + i end; for i = 0, 4 do R.TASTI[19 + i] = 13 + i end; for i = 0, 5 do R.TASTI[27 + i] = 21 + i end

function R.testi()
	local t = {}; for i = 1, 3 do for _, k in ipairs { "S", "Q", "P" } do t[#t + 1] = "RB" .. i .. k end end
	for i = 1, R.RIGHE do t[#t + 1] = "RZ" .. i .. "V"; t[#t + 1] = "RZ" .. i .. "D" end
	return t
end

function R.collega(e, S, mfd, stive, D, X)
	local r, F, fm, arg = {}, {}, e.fm, e.arg; r.F = F
	X.lum.LUM_RETRO, X.lum.LUM_RADAR = 1, .8
	-- schermi OSO: BRT e CONT. LUM = opacita' dei segni e del video, VEL = velo grigio sotto il contrasto normale, GUA = copia sommata del video sopra il normale
	r.regola = {}; for i = 1, 2 do local z = { .8, .7 }; r.regola[i] = z
		local function calcola(scrivi) local b, c = z[1], z[2]; local v = { LUM = math.min(1, b * (1 + (c - .7) * .35)), VID = math.min(1, .8 * (b / .8) ^ 3 * (1 + (c - .7) * .35)), VEL = .30 * b * math.max(0, (.7 - c) / .7), GUA = .8 * b * math.max(0, (c - .7) / .3) }
			for k, q in pairs(v) do local n = k .. "_O" .. i; X.lum[n] = q; if scrivi and not X.spento then D(n, q) end end end
		calcola(false); for k = 1, 2 do F[1975 + 2 * i + k] = function(v) if v ~= 0 then z[k] = math.max(k == 1 and .1 or 0, math.min(1, math.floor((z[k] + (v > 0 and .1 or -.1)) * 10 + .5) / 10)); calcola(true) end end end end
	for b, l in pairs { [1753] = "D", [1821] = "O" } do for k, q in pairs(R.TASTI) do F[b + k] = function(v) if v > .5 then mfd.osb(l, "TSD", q) end end end end
	-- BAY DOORS: 1 = OPEN, 0 = CL. Il modello di volo ha un comando che inverte, quindi si manda solo se lo stato e' diverso
	local attesa, aperto = { 0, 0, 0 }, { false, false, false }
	for i = 1, 3 do F[1640 + i] = function(v) local su = v > .5; if su ~= aperto[i] then aperto[i] = su; attesa[i] = 5; e.esegui(10133 + i, 1) end end end
	r.aperto = aperto
	local pieno, t = {}, 9
	local function lista()                          -- valori veri della simulazione; le descrizioni oltre a DOWNLOCK sono parole nostre
		local z = {}; local function a(v, d) z[#z + 1] = { v, d } end
		for _, q in ipairs { { 0, "NLG" }, { 5, "LMG" }, { 3, "RMG" } } do a(e.est(q[1]) > .98 and "LOCKED" or "", q[2] .. " DOWNLOCK") end
		for i = 1, 4 do a(("%.0f %%"):format(fm("N2" .. i) * 100), "ENG " .. i .. " CORE RPM") end
		for i = 1, 4 do a(("%.0f C"):format(fm("EGT" .. i)), "ENG " .. i .. " ENG TEMP") end
		for i = 1, 4 do a(("%.1f KPPH"):format(fm("FF" .. i) * 7.93664), "ENG " .. i .. " FF") end
		a(("%.1f KLB"):format((S.carb or 0) / 1000), "TOTAL FUEL"); a(("%.1f KLB"):format(fm "MASSA" * 2.20462 / 1000), "GROSS WT"); return z
	end
	function r.passo(dt)
		-- schermo radar: X HAIR/RNG MK regola i segni, DIS BRT tutto lo schermo; qui ci sono solo i segni
		local function v(a) return arg[a] and e.stato[arg[a]] end; local b = math.max(0, math.min(1, (v(1402) or 0) * (v(1403) or 0) * (.25 + .75 * (v(1400) or 1))))      -- SYM BRT: segni, senza spegnerli del tutto
		if X.lum.LUM_RADAR ~= b then X.lum.LUM_RADAR = b; if not X.spento then D("LUM_RADAR", b) end end
		X.lum.LUM_DIS = (v(1401) or 0) > .5 and 0 or v(1403) or 0      -- SOURCE fuori da NORM: nessun altro video
		-- gli interruttori seguono i portelli mossi da tastiera, dal PSP o chiusi per velocita'
		for i = 1, 3 do
			attesa[i] = math.max(0, attesa[i] - dt); local p = e.est(R.PORTELLI[i])
			if attesa[i] == 0 and (p <= .01 or p >= .99) and (p > .5) ~= aperto[i] then aperto[i] = p > .5; e.muovi(arg[1640 + i], aperto[i] and 1 or 0) end
			D("RP" .. i, p >= .99 and 2 or p > .01 and 1 or 0)
		end
		t = t + dt; if t < .5 then return end; t = 0
		local s = stive()
		for i = 1, 3 do
			local q = s and s[i]; local p = "RB" .. i; if q and q.s and (not pieno[i] or pieno[i].s ~= q.s or q.n > pieno[i].n) then pieno[i] = { s = q.s, n = q.n } end
			D(p .. "S", q and q.s or ""); D(p .. "Q", q and q.s and ("%d"):format(q.n) or ""); D(p .. "P", q and q.lb > 0 and ("%.0f LB"):format(q.lb) or "")
			D(p .. "X", q and q.s and pieno[i].n > 0 and q.n / pieno[i].n or 0)
		end
		local z = X.facciata == 2 and X.posto and X.posto.righe() or lista(); for i = 1, R.RIGHE do D("RZ" .. i .. "V", z[i] and z[i][1] or ""); D("RZ" .. i .. "D", z[i] and z[i][2] or "") end
	end
	return r
end
return R
