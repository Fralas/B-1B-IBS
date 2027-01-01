-- Dati della pagina ENG degli schermi anteriori (disegno: pagina_motori.lua). Impostazione dal C-130J (DCS C-130J User Manual, pagg. 215-222: Engine Display e System Status); valori dal nostro modello di volo.
-- Limiti: fasce gialle e rosse degli strumenti veri del B-1B, misurate sulle foto (blender/spec.py, TAPE). Idraulica, combustibile, batterie: le stesse soglie degli avvisi (tablet.lua).
local M = { AVVISI = 16, NUOVO = 10, ROSSO = 4 }           -- caselle degli avvisi; secondi in cui un avviso nuovo resta a colori invertiti
local FT, LB = 3.28084, 2.20462
-- quadranti: fondo scala, inizio del giallo e del rosso
-- giri: 100% a militare, 110% al massimo postbruciatore (scelta dell'utente, motore.h); giallo e rosso spostati sopra il 110 (scelta nostra: sui nastri veri 104 e 110-112)
M.QUADRANTI = { { "FAN", 120, 111, 114 }, { "TEMP", 1100, 945, 972 }, { "CORE", 120, 111, 114 } }
M.GIRO = 270                                    -- gradi di corsa della lancetta, dall'alto in senso orario
M.GEN = { 1, 2, 4 }; M.SERBATOI = { "F1", "F2", "F3", "F4", "WL", "ML", "MR", "WR" }

function M.testi()
	local t = {}; local function a(s) for q in s:gmatch "%S+" do t[#t + 1] = "EN_" .. q end end
	for i = 1, 4 do for _, n in ipairs { "FAN", "TEMP", "CORE", "FF", "NOZ", "OP", "OQ", "HP", "HQ", "M" } do a(n .. i) end end
	for i = 1, 3 do a("GV" .. i .. " GH" .. i .. " GS" .. i) end; for i = 1, 2 do a("AN" .. i .. " AT" .. i .. " AC" .. i .. " DV" .. i .. " BT" .. i) end
	for _, n in ipairs(M.SERBATOI) do a("Q_" .. n) end; a "EV KW TOT GW CG CGT FFT SW FL SL SB CAB ALTRI"; for i = 1, M.AVVISI do a("V" .. i) end; return t
end

-- X = avionica: fm(nome), X.imp (combustibile, pulsanti FIRE), X.tab (avvisi), X.soffitto (quota di cabina); D scrive un parametro
function M.collega(X, S, fm, D)
	local s = { t = 0, avvio = {}, visti = {} }; local prima, fermo = {}, {}
	local function ton(n, v, u) local q = fermo[n]; if q and math.abs(v - q) < .65 * u then return q end; q = math.floor(v / u + .5) * u; fermo[n] = q; return q end      -- arrotonda a passi di u; cambia solo a poco piu' di mezzo passo, cosi' l'ultima cifra non trema
	local function n_(p, f, v, c) D("EN_" .. p, f:format(v)); D("EN_" .. p .. "_C", c or 0) end      -- c: 0 bianco, 1 giallo, 2 rosso
	local function alto(v, g, r) return v >= r and 2 or v >= g and 1 or 0 end
	local function basso(v, g, r) return v < r and 2 or v < g and 1 or 0 end
	local function tempo(t) return ("%d:%02d"):format(math.floor(t / 60), math.floor(t % 60)) end
	local function avvisi(dt)
		local l, ora = X.tab and X.tab.guasti or {}, {}
		for _, g in ipairs(l) do ora[g.n] = (s.visti[g.n] or 0) + dt end; s.visti = ora
		local n = #l > M.AVVISI and M.AVVISI - 1 or #l
		for i = 1, M.AVVISI do local g = i <= n and l[i]; D("EN_V" .. i, g and g.n:sub(1, 27) or ""); D("EN_V" .. i .. "_C", g and (g.liv == M.ROSSO and 2 or 1) + (ora[g.n] <= M.NUOVO and 2 or 0) or 0) end      -- 3 e 4: appena comparso
		D("EN_ALTRI", #l > n and ("+%d MORE"):format(#l - n) or "")
	end
	local function motori(dt)
		local g = {}; for _, q in ipairs(X.tab and X.tab.guasti or {}) do g[q.n] = true end
		for i = 1, 4 do
			local n2 = fm("N2" .. i); local gira = n2 > .55; local val = { FAN = fm("N1" .. i) * 100, TEMP = fm("EGT" .. i), CORE = n2 * 100 }
			for _, q in ipairs(M.QUADRANTI) do local v = val[q[1]]; n_(q[1] .. i, "%.0f", ton(q[1] .. i, v, 1), alto(v, q[3], q[4])) end
			n_("FF" .. i, "%.0f", ton("FF" .. i, fm("FF" .. i) * LB * 3600, 10)); n_("NOZ" .. i, "%.0f", ton("NOZ" .. i, fm("UG" .. i) * 100, 1))
			local p, q = fm("OLIO" .. i), fm("OLIOQ" .. i) * 100; n_("OP" .. i, "%.0f", ton("OP" .. i, p, 1), gira and basso(p, 20, 9.5) or 0); n_("OQ" .. i, "%.0f", ton("OQ" .. i, q, 1), basso(q, 39, 11))
			-- avviamento: i giri salgono sotto il minimo; il tempo parte dal primo movimento
			local a = s.avvio[i]; local d = n2 - (prima[i] or n2); prima[i] = n2
			if gira or n2 < .01 or d < -1e-4 then a = nil elseif d > 1e-4 and not a then a = { t = 0 } end; if a then a.t = a.t + dt end; s.avvio[i] = a
			local m, c = "", 0
			if fm("FUOCO" .. i) > .5 then m, c = "FIRE", 2 elseif X.imp.taglio[i] then m, c = "FUEL OFF", 1 elseif a then m = "START " .. tempo(a.t) elseif g["ENG " .. i .. " FLAMEOUT"] then m, c = "FAIL", 2 elseif gira and fm("PB" .. i) > .01 then m = "A/B" end
			D("EN_M" .. i, m); D("EN_M" .. i .. "_C", c); D("EN_BOX" .. i, (a or m == "FAIL") and 1 or 0)      -- riquadro attorno al motore, come sul C-130J: avviamento in corso o motore perso
		end
	end
	local function impianti()
		local b = fm "BARRE"; local function si(k) return math.floor(b / k) % 2 == 1 end
		for k, i in ipairs(M.GEN) do local on, v = si(256 * 2 ^ k), fm("GV" .. k); local c = fm("N2" .. i) > .55 and v < 200 and 1 or 0; n_("GV" .. k, "%.0f", ton("GV" .. k, v, 1), c); n_("GH" .. k, "%.0f", ton("GH" .. k, fm("GH" .. k), 1), c); n_("GS" .. k, "%s", on and "ON" or "OFF", not on and fm("N2" .. i) > .55 and 1 or 0) end
		n_("EV", "%s", si(256) and ("%.0f"):format(ton("EV", fm "EMERV", 1)) or "OFF", si(256) and 1 or 0); n_("KW", "%.0f", ton("KW", fm "KW", 1))
		for k, q in ipairs { { "DCV", "BATF" }, { "DCV2", "BATA" } } do local v, c = fm(q[1]), fm(q[2]) * 100; n_("DV" .. k, "%.0f", ton("DV" .. k, v, 1), basso(v, 24, 20)); n_("BT" .. k, "%.0f", ton("BT" .. k, c, 1), basso(c, 50, 25)) end
		for i = 1, 4 do local p, q = fm("PSI" .. i), fm("HQTY" .. i); n_("HP" .. i, "%.0f", ton("HP" .. i, p, 10), fm("N2" .. i) > .55 and p < 2500 and 1 or 0); n_("HQ" .. i, "%.1f", ton("HQ" .. i, q, .1), q < ((i == 1 or i == 4) and 3 or 5) and 1 or 0) end
		for k = 1, 2 do local c = fm("APUB" .. k) > 0 and 1 or 0; n_("AN" .. k, "%.0f", ton("AN" .. k, fm("APU" .. k) * 100, 1), c); n_("AT" .. k, "%.0f", ton("AT" .. k, fm("APUT" .. k), 1), c); n_("AC" .. k, "%.0f", ton("AC" .. k, fm("APUC" .. k) * 100, 1)) end
		local k = X.imp.comb; for _, n in ipairs(M.SERBATOI) do n_("Q_" .. n, "%.0f", ton(n, k.q[n], 10), k.tot and n:sub(1, 1) == "M" and (k.q[n] < 2000 and 2 or k.basso[n == "ML" and 1 or 2] and 1) or 0) end
		local tot = S.carb or 0; n_("TOT", "%.0f", ton("TOT", tot, 10), tot > 0 and tot < 25000 and 1 or 0); n_("GW", "%.0f", ton("GW", fm "MASSA" * LB, 10)); n_("CG", "%.1f", ton("CG", k.cg, .1), not S.terra and k.fuori and 2 or 0); n_("CGT", "%.1f", k.tgt)
		n_("FFT", "%.0f", ton("FFT", (S.flusso or 0) * 3600, 10)); n_("SW", "%.0f", ton("SW", fm "FRECCIA", 1)); n_("FL", "%.0f", ton("FL", fm "FLAP" * 100, 1)); n_("SL", "%s", fm "SLAT" > .95 and "OUT" or fm "SLAT" < .05 and "IN" or "TRANS"); n_("SB", "%.0f", ton("SB", fm "AEROFRENO" * 100, 1))
		local c = X.soffitto and X.soffitto(); c = c and c.cab or 0; n_("CAB", "%.0f", ton("CAB", c, 10), not S.terra and c > 12000 and 2 or 0)
	end
	local function aperte() local a, b = false, false; for _, l in ipairs { "L", "R" } do for _, q in ipairs { "PFD", "TSD" } do local e = X.mfd[l].eng[q]; a, b = a or e == 1, b or e == 2 end end; return a, b end
	-- lancette: a ogni fotogramma dell'avionica (fino a 60 al secondo, ciclo.lua), solo a pagina aperta
	function s.veloce(sempre) if not (sempre or aperte()) then return end
		for i = 1, 4 do for k, q in ipairs(M.QUADRANTI) do local v = k == 1 and fm("N1" .. i) * 100 or k == 2 and fm("EGT" .. i) or fm("N2" .. i) * 100; D("EN_" .. q[1] .. i .. "_A", -math.max(0, math.min(1, v / q[2])) * M.GIRO * math.pi / 180) end end end
	-- numeri della facciata aperta: a ogni passo pieno (20 al secondo). Avvisi, e avviamenti a pagina chiusa: cinque al secondo
	s.d = 0
	function s.passo(dt)
		local a, b = aperte(); s.t, s.d = s.t + dt, s.d + dt; local giro = s.t >= .2 - 1e-6
		if a or giro then motori(s.d); s.d = 0 end; if giro then avvisi(s.t); s.t = 0 end; if b then impianti() end; if a and not X.rapido then s.veloce() end
	end
	impianti(); motori(0); avvisi(0); s.veloce(true); return s
end
return M
