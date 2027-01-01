-- Radio e interfono per i quattro posti: decide che cosa fanno le radio di DCS (frequenza, accensione, volume, silenziamento, guardia, radio su cui si trasmette), scrive le tre finestre radio e tiene d'accordo le cabine.
-- UHF 1 = ARC-210 (pannello davanti, comunicazioni.lua): in DCS sono tre apparati, uno per banda. UHF 2 = ARC-164 (Wikipedia elenca il B-1B fra gli utilizzatori; che sia proprio la UHF 2 e' una deduzione): solo 225-399.975 MHz AM.
-- La voce e' quella di DCS: ogni giocatore trasmette con le radio della propria cabina. Microfono, VOX e volume dell'interfono non sono comandabili da una mod: si usano i tasti PTT di DCS.
-- HF, LINK e SATCOM non hanno voce in DCS e restano dichiarati tali. Le manopole senza scritta non hanno funzione.
local M = { N_CH2 = 20 }
local function t3(f) return f and ("%.3f"):format(f) or "---.---" end
function M.testi() local r = { "RF_CH", "RF_FR", "RO_CH", "RO_MO", "RO_FR", "RS_T", "RS_N", "RS_A", "RS_B" }; for i = 1, 4 do r[#r + 1] = "RS_L" .. i; r[#r + 1] = "RS_R" .. i end; return r end
M.CIFRE = { 100, 10, 1, .1, .025 }      -- passo di ogni posizione del cursore del pannello davanti

function M.collega(e, S, C, D, F)      -- C = { rad, K, posto, dice, accordo }
	local rad, K, p, dice, arg = C.rad, C.K, C.posto, C.dice, e.arg; local v = p.v
	local V = { u2 = { man = 305, ch = 1, pre = {}, modo = "MAN" }, xmit = 1, vol = { .8, .8 }, cur = 1, t = 0 }; local u2 = V.u2; local FI = C.fianco      -- FI = intercom dei piloti (fianco.lua)
	local rimetti = {}      -- comandi da riportare dov'erano al passo dopo
	local function io() local i = e.posto and e.posto(); return i ~= -1 and i or nil end
	function V.oso() return v(1430) > .5 end
	-- chi comanda la UHF 1: davanti pilota e copilota, l'OSO solo con TAKE CMD su ON. Posto ignoto (DCS non lo dice): nessun divieto
	function V.puo() local i = io(); if i == nil then return true end; if V.oso() then return i == 3 end; return i < 2 end
	local function vietato() local t = V.oso() and "OSO HAS UHF 1" or "UHF 1: TAKE CMD OFF"; dice(t); return nil, t end
	function V.corrente() return e.fm "ATTIVO" < .5 or e.fm "LIVELLO" >= 1 end
	function V.tx() if io() == 3 or io() == nil then local x = v(1638); return x < .33 and 1 or x < .67 and 0 or 2 end; return FI and FI.xmit() or V.xmit end      -- selettore XMIT: manopola dell'OSO, per gli altri il comando assegnabile
	function V.f2() return u2.modo == "243" and 243 or u2.modo == "PRST" and u2.pre[u2.ch] or u2.modo == "MAN" and u2.man or nil end
	function V.leggi2(t) local f = K.leggi(t); if f and f >= 225 then return f end end
	local function volume(r) local i = io(); if i == 3 then return r == 1 and v(1426) * v(1644) or r == 2 and v(1645) or 0 end; return FI and FI.volume(r) or V.vol[r] end
	-- ------------------------------------------------------------ che cosa chiedere a DCS
	function V.voluto()
		local si, tx = V.corrente(), V.tx(); local f = si and rad.accesa() and rad.freq() or nil; local g = si and V.f2() or nil; local uhf = f and f >= 225
		return { { hz = f and f * 1e6, mod = f and K.banda(f) or 0, on = f ~= nil, vol = volume(1), sq = not (v(525) > .05 or io() == 3 and v(1427) < .05), guardia = f and rad.funz() == "TR+G" and (uhf and 243e6 or f >= 118 and 121.5e6) or false },
			{ hz = g and g * 1e6, mod = 0, on = g ~= nil, vol = volume(2), sq = true, guardia = g and 243e6 or false }, tx = tx }
	end
	-- ------------------------------------------------------------ manopole e tasti
	local fermo = {}; for _, a in ipairs { 527, 528 } do F[a] = function(x) if V.puo() then fermo[a] = x else rimetti[a] = fermo[a] or v(a); vietato() end end end      -- fermo = ultima posizione valida, aggiornata a ogni passo
	local function canale1(n) rad.ch = math.max(1, math.min(K.N_CH, rad.ch + n)) end
	do local prima = 0; F[526] = function(x) local d = (x - prima + .5) % 1 - .5; local n = d >= 0 and math.floor(d * 10 + 1e-4) or -math.floor(-d * 10 + 1e-4); if n == 0 then return end; prima = (prima + n / 10) % 1; if V.puo() then canale1(n) else vietato() end end end
	F[529] = function(x) if x > .5 then V.cur = V.cur % #M.CIFRE + 1; V.t_cur = 6 end end
	-- "-" abbassa la cifra sotto il cursore e da zero torna a nove; se la frequenza cade fuori banda la cifra scende ancora
	function V.cala(f, i)
		local q, k = M.CIFRE[i], math.floor(f * 1000 + .5); local s = math.floor(q * 1000 + .5); local giri = i == 5 and 4 or 10; local base = s * giri; local c = math.floor(k % base / s)
		for _ = 1, giri do local n = (c - 1) % giri; k = k + (n - c) * s; c = n; if K.banda(k / 1000) then return k / 1000 end end; return f
	end
	F[530] = function(x) if x > .5 then if not V.puo() then return vietato() end; V.t_cur = 6; if rad.modo() ~= "MAN" then return end; rad.man = V.cala(rad.man, V.cur) end end
	F[1428] = function(x) V.lampada = x > .5; if x > .5 then dice(rad.accesa() and V.corrente() and "UHF TEST OK" or "UHF OFF") end end
	F[1429] = function(x) if x > .5 then if not V.puo() then return vietato() end; rad.pre[rad.ch] = rad.man; dice(("CH %d = %.3f"):format(rad.ch, rad.man)) end end
	F[1654] = function(x) dice(x < .33 and "MIC COLD" or x < .67 and "MIC CALL" or "MIC HOT N/A") end      -- il microfono sempre aperto non e' comandabile da una mod
	local com = rad.com_tasto; function rad.com_tasto(k, t) if not V.puo() then return vietato() end; return com(k, t) end
	-- ------------------------------------------------------------ CDU, seconda facciata della pagina COM
	function rad.com2(d)
		local f = V.f2(); d.titolo = "COMM UHF 2"; d.l = { "MAN " .. t3(u2.man), ("CH %d"):format(u2.ch), "<MODE " .. u2.modo, f and V.corrente() and "ACT " .. t3(f) or "ACT -------" }
		d.r = { "AM", u2.pre[u2.ch] and "PRST " .. t3(u2.pre[u2.ch]) or "PRST -------", "", ({ [0] = "XMIT OFF", "XMIT UHF 1", "XMIT UHF 2" })[V.tx()] }; d.info = not V.corrente() and "RADIO OFF" or not f and "NO PRESET" or "T/R+G"
	end
	function rad.com2_tasto(k, t)
		if k == 3 then u2.modo = u2.modo == "MAN" and "PRST" or u2.modo == "PRST" and "243" or "MAN"; return true end; if t == "" then return false end
		if k == 1 then local f = V.leggi2(t); if not f then return nil, "FREQ INVALID" end; u2.man = f; return true
		elseif k == 2 then local n = tonumber(t); if not n or n < 1 or n > M.N_CH2 or n % 1 ~= 0 then return nil, "CHANNEL INVALID" end; u2.ch = n; return true
		elseif k == 6 then if t == "DELETE" then u2.pre[u2.ch] = nil; return true end; local f = V.leggi2(t); if not f then return nil, "FREQ INVALID" end; u2.pre[u2.ch] = f; return true end
		return false
	end
	-- canali scritti nella missione (Mission Editor, scheda RADIO): tabella di DCS { canali in MHz }, se c'e'
	function V.missione(t)
		if type(t) ~= "table" then return end; local a = type(t[1]) == "table" and t[1].channels; local b = type(t[2]) == "table" and t[2].channels
		if type(a) == "table" then for i = 1, K.N_CH do local f = tonumber(a[i]); if f and K.banda(f) then rad.pre[i] = f end end; if rad.pre[1] then rad.man = rad.pre[1] end end
		if type(b) == "table" then for i = 1, M.N_CH2 do local f = tonumber(b[i]); if f and f >= 225 and K.banda(f) then u2.pre[i] = f end end; if u2.pre[1] then u2.man = u2.pre[1] end end
	end
	-- ------------------------------------------------------------ comandi assegnabili: 10210-10221. Canale, frequenza e volume agiscono sulla radio scelta con XMIT
	local function sposta(df) local r = V.tx() == 2 and 2 or 1; if r == 1 and not V.puo() then return vietato() end
		local f0 = r == 2 and u2.man or rad.man; local k = math.floor(f0 * 1000 + .5); for _ = 1, 400 do k = k + df; if k > 399975 then k = r == 2 and 225000 or 30000 + k % 1000 elseif k < (r == 2 and 225000 or 30000) then k = df == -25 and 399975 or 399000 + k % 1000 end; if K.banda(k / 1000) then break end end
		if r == 2 then u2.man = k / 1000 else rad.man = k / 1000 end end
	local function canale(n) if V.tx() == 2 then u2.ch = math.max(1, math.min(M.N_CH2, u2.ch + n)) elseif V.puo() then canale1(n) else vietato() end end
	local function leva(a, x) if arg[a] then e.muovi(arg[a], x); if F[a] then F[a](x) end end end
	local function modo(m) if V.tx() == 2 then u2.modo = u2.modo == m and "MAN" or m elseif V.puo() then leva(528, rad.modo() == m and .4 or m == "PRST" and .3 or .5) else vietato() end end
	local function vol(d) local r = V.tx() == 2 and 2 or 1; if io() == 3 then local a = r == 1 and 1644 or 1645; leva(a, math.max(0, math.min(1, v(a) + d))) elseif FI and FI.volume(r) then local a = FI.arg_volume(r); leva(a, math.max(0, math.min(1, FI.v(a, .8) + d))) else V.vol[r] = math.max(0, math.min(1, V.vol[r] + d)) end end
	M.COM = { [10210] = function() canale(1) end, [10211] = function() canale(-1) end, [10212] = function() if io() == 3 or io() == nil then leva(1638, V.tx() == 1 and 1 or 0) elseif FI and FI.xmit() then leva(FI.cambia_xmit()) else V.xmit = V.xmit == 1 and 2 or 1; dice("XMIT UHF " .. V.xmit) end end, [10213] = function() vol(.1) end, [10214] = function() vol(-.1) end,
		[10215] = function() modo "PRST" end, [10216] = function() modo "243" end, [10217] = function() sposta(1000) end, [10218] = function() sposta(-1000) end, [10219] = function() sposta(25) end, [10220] = function() sposta(-25) end,
		[10221] = function() local i = io(); if i and i ~= 3 then return dice "TAKE CMD: OSO ONLY" end; leva(1430, V.oso() and 0 or 1) end }
	function V.comando(c, x) local f = M.COM[c]; if not f then return false end; if x > .5 then f() end; return true end
	-- ------------------------------------------------------------ accordo fra i posti
	local function freq(t) local f = tonumber(t); return f and K.banda(f) and f or nil end; local function freq2(t) return V.leggi2(t) end
	local function intero(a, b) return function(t) local n = tonumber(t); return n and n % 1 == 0 and n >= a and n <= b and n or nil end end
	local L = { u1f = { freq, function() return rad.man end, function(x) rad.man = x end }, u1c = { intero(1, K.N_CH), function() return rad.ch end, function(x) rad.ch = x end },
		u1k = { intero(0, 5), function() return math.floor(v(527) * 10 + .5) end, function(x) e.muovi(arg[527], x / 10) end }, u1m = { intero(0, 6), function() return math.floor(v(528) * 10 + .5) end, function(x) e.muovi(arg[528], x / 10) end },
		cmd = { intero(0, 1), function() return V.oso() and 1 or 0 end, function(x) e.muovi(arg[1430], x) end },
		u2f = { freq2, function() return u2.man end, function(x) u2.man = x end }, u2c = { intero(1, M.N_CH2), function() return u2.ch end, function(x) u2.ch = x end }, u2m = { function(t) return ({ MAN = t, PRST = t, ["243"] = t })[t] end, function() return u2.modo end, function(x) u2.modo = x end } }
	local function memoria(n, pre, max, val) for i = 1, max do L[n .. i] = { function(t) return t == "-" and "-" or val(t) end, function() return pre()[i] or "-" end, function(x) pre()[i] = x ~= "-" and x or nil end } end end
	memoria("p", function() return rad.pre end, K.N_CH, freq); memoria("q", function() return u2.pre end, M.N_CH2, freq2)
	local valide = {}; for n, q in pairs(L) do valide[n] = q[1] end; local acc = C.accordo.nuovo(valide); V.acc = acc
	function V.semina() for n, q in pairs(L) do acc.semina(n, q[2]()) end; V.pronto = true end
	function V.locali() local r = false; for n, q in pairs(L) do if acc.metti(n, q[2](), io() or 0) then r = true end end; return r end      -- cio' che e' cambiato in questa cabina
	function V.ricevi(t) if not V.pronto then return end; V.locali(); for n, x in pairs(acc.leggi(t)) do L[n][3](x) end end
	-- ------------------------------------------------------------ finestre
	local s = p.sat; local function terzi(a) local x = v(a); return x < .25 and "OFF" or x < .75 and "STBY" or "ON" end
	function V.finestre()
		local si, fu, m, f = V.corrente(), rad.funz(), rad.modo(), rad.freq(); local prova = si and fu == "TEST"
		local ac = si and (rad.accesa() or prova); D("RF_ON", ac and 1 or 0); D("RF_CH", prova and "88" or ac and m == "PRST" and ("%02d"):format(rad.ch) or ""); D("RF_FR", prova and "888.888" or ac and (f and t3(f) or m == "PRST" and "---.---" or "") or "")
		for i = 1, #M.CIFRE do D("RF_C" .. i, ac and m == "MAN" and (V.t_cur or 0) > 0 and V.cur == i and 1 or 0) end
		local la = si and V.lampada; D("RO_ON", (ac or la) and 1 or 0); D("RO_CH", la and "88" or ac and (m == "PRST" and ("%02d"):format(rad.ch) or "--") or ""); D("RO_MO", la and "8888" or ac and (prova and "TEST" or m) or ""); D("RO_FR", la and "888.888" or ac and (prova and "888.888" or t3(f)) or "")
		local z = si and terzi(1455) or "OFF"; local on = z ~= "OFF"; D("RS_BRT", on and s.brt / 10 or 0); D("RS_T", on and "SATCOM " .. z or "")
		for i = 1, 4 do D("RS_L" .. i, on and (s.ch == i and ">" or " ") .. "CH " .. i or ""); D("RS_R" .. i, on and "CH " .. i + 4 .. (s.ch == i + 4 and "<" or " ") or "") end
		D("RS_A", on and "SYS " .. s.ant .. "  MODE " .. s.modo or ""); D("RS_B", on and (v(1454) > .5 and "ANT DEPLOYED" or "ANT SEVERED") or ""); D("RS_N", on and "SIMULATED - NO VOICE" or "")
	end
	-- ------------------------------------------------------------ ciclo
	function V.passo(dt)
		for a, x in pairs(rimetti) do rimetti[a] = nil; e.muovi(arg[a], x) end; fermo[527], fermo[528] = v(527), v(528)
		V.t_cur = math.max(0, (V.t_cur or 0) - dt); V.t = V.t + dt
		if V.t >= .5 then V.t = 0; if V.pronto then local cambiato = V.locali(); local r = e.rete_radio; if r then local t = r.leggi(); if t then for _, x in ipairs(t) do V.ricevi(x) end; if cambiato or acc.testo() ~= V.detto then V.detto = acc.testo(); r.scrivi(io() or 0, V.detto) end end end end end
		if e.radio then e.radio(V.voluto()) end; V.finestre()
	end
	return V
end
return M
