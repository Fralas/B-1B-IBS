-- Radio UHF (pannello ARC-210), IFF, prova TACAN e avvisi acustici. Scritte e posizioni: foto dei pannelli. Capienza dei canali: tesi Gates (28 su UHF-1).
-- DCS non ha un trasponditore per i velivoli delle mod: l'IFF tiene i propri codici e il proprio stato, ma nessuno lo interroga davvero.
local K = {}
-- angoli delle scritte attorno alle due manopole, in gradi dall'alto in senso orario (misurati sulla foto); valore del comando = scatto/10
K.FUNZ = { { "ZRO", -112 }, { "OFF", -83 }, { "TEST", -58 }, { "TR+G", -29 }, { "ADF", 87 }, { "CHNG PRST", 119 } }
K.MODO = { { "AJ/M", -111 }, { "AJ", -87 }, { "MAR", -59 }, { "PRST", 2 }, { "MAN", 68 }, { "243", 93 }, { "121", 115 } }
K.N_CH = 28
-- frequenza in MHz -> valida, modulazione (0 AM, 1 FM); passo 25 kHz
function K.banda(f)
	if not f or math.abs(f * 40 - math.floor(f * 40 + .5)) > 1e-6 then return end
	if f >= 30 and f <= 87.975 then return 1 elseif f >= 118 and f <= 155.975 then return 0 elseif f >= 156 and f <= 173.975 then return 1 elseif f >= 225 and f <= 399.975 then return 0 end
end
function K.leggi(t)                             -- "251", "251.5", "251500": MHz, oppure nil
	local f = tonumber(t); if not f then return end; if f >= 1000 and not t:find "%." then f = f / 10 ^ (#t - 3) end
	if K.banda(f) then return f end
end

function K.collega(e, S)
	local arg = e.arg; local function v(a) return tonumber(e.stato[arg[a]]) or 0 end
	local X, F = { man = 251, ch = 1, pre = { [1] = 251 }, t_ident = 0, t_tcn = nil, t_prova = 0 }, {}; X.F = F
	-- ------------------------------------------------------------ radio
	function X.funz() return (K.FUNZ[math.floor(v(527) * 10 + .5) + 1] or K.FUNZ[2])[1] end
	function X.modo() return (K.MODO[math.floor(v(528) * 10 + .5) + 1] or K.MODO[1])[1] end
	function X.freq() local m = X.modo(); return ({ MAN = X.man, PRST = X.pre[X.ch] or false, ["243"] = 243, ["121"] = 121.5 })[m] or nil end
	function X.accesa() local f = X.funz(); return f == "TR+G" or f == "ADF" or f == "CHNG PRST" end
	local function radio() if X.funz() == "ZRO" then X.pre = {} end end      -- azzera i canali memorizzati. Alle radio di DCS parla apparati.lua
	function X.com(d)
		local f, m, a = X.funz(), X.modo(), X.freq(); d.titolo = "COMM UHF"
		d.l = { ("MAN %.3f"):format(X.man), ("CH %d"):format(X.ch), "FUNC " .. f, a and X.accesa() and ("ACT %.3f"):format(a) or "ACT -------" }
		d.r = { a and K.banda(a) == 1 and "FM" or "AM", X.pre[X.ch] and ("PRST %.3f"):format(X.pre[X.ch]) or "PRST -------", "MODE " .. m, v(525) > .05 and "SQ OFF" or "SQ ON" }
		d.info = f == "OFF" and "RADIO OFF" or f == "ZRO" and "PRESETS ZEROIZED" or f == "TEST" and "TEST OK" or not a and (m == "PRST" and "NO PRESET" or "MODE NOT AVAILABLE") or f == "ADF" and "ADF: NO BEARING" or "TR+G"
	end
	function X.com_tasto(k, t)                                             -- restituisce vero se accettato, altrimenti il messaggio
		if k == 1 then local f = K.leggi(t); if not f then return nil, "FREQ INVALID" end; X.man = f; return true
		elseif k == 2 then local n = tonumber(t); if not n or n < 1 or n > K.N_CH or n % 1 ~= 0 then return nil, "CHANNEL INVALID" end; X.ch = n; return true
		elseif k == 6 then if t == "DELETE" then X.pre[X.ch] = nil; return true end; local f = K.leggi(t); if not f then return nil, "FREQ INVALID" end; X.pre[X.ch] = f; return true end
	end
	function X.parti(f) if f and K.banda(f) then X.man, X.pre[1] = f, f end end      -- frequenza assegnata dalla missione
	-- ------------------------------------------------------------ IFF
	local function rot(a) return math.floor(v(a) * 10 + .5) % 8 end
	function X.master() return ({ [0] = "OFF", "STBY", "LOW", "NORM", "EMER" })[math.floor(v(486) * 10 + .5)] or "OFF" end
	function X.codici() local m = X.master() == "EMER"; return { rot(494) .. rot(495), m and "7700" or rot(496) .. rot(497) .. rot(498) .. rot(499) } end
	local function ident() if S.terra then return end; X.t_ident = 20 end
	F[493] = function(x) if x > .5 then X.t_ident = 20 end end; F[31] = function(x) if x > .5 then ident() end end; F[15] = F[31]      -- sulle due barre; in volo il tasto sulla barra e' IDENT; a terra NWS
	F[485] = function(x) if x > .5 then X.t_prova = 3 end end
	function X.attivo(a) local m = X.master(); return (m == "LOW" or m == "NORM" or m == "EMER") and (math.abs(v(a)) < .5 or m == "EMER") end
	function X.iff(d)
		local m, c = X.master(), X.codici(); local function st(a) return m == "OFF" and "OFF" or v(a) > .5 and "TEST OK" or m == "STBY" and "STBY" or X.attivo(a) and "ON" or "OUT" end
		d.titolo = "IFF"; d.l = { "MODE 1   " .. c[1], "MODE 2", "MODE 3/A " .. c[2], ("MODE C   %03d"):format(math.max(0, math.floor(S.quota * 3.28084 / 100 + .5))) }; d.r = { st(488), st(489), st(490), st(491) }
		d.info = "MASTER " .. m .. (X.t_prova > 0 and "  TEST OK" or X.t_ident > 0 and m ~= "OFF" and m ~= "STBY" and "  IDENT" or "")
	end
	-- ------------------------------------------------------------ prova TACAN: sequenza dell'ARN-118, 7 s a 270 gradi senza segnale poi 15 s a 180 gradi e distanza zero
	F[504] = function(x) if x > .5 and v(507) > .05 then X.t_tcn = 0 end end
	function X.tcn_prova() if X.t_tcn then return X.t_tcn < 7 and "TCN TEST 270/---" or "TCN TEST 180/0.0" end end
	-- ------------------------------------------------------------ avvisi acustici: toni nostri, quelli veri non sono pubblici
	local zitto = {}; X.suona = nil
	F[410] = function(x) if x > .5 and X.suona then zitto[X.suona] = true end end      -- MSTR AUDIO CUTOUT: tace l'avviso in corso, non i successivi
	function X.avvisi(t) local s; for _, q in ipairs(t) do if not q[2] then zitto[q[1]] = nil elseif not s and not zitto[q[1]] then s = q[1] end end
		if s ~= X.suona then X.suona = s; if e.suono then e.suono(s) end end end
	function X.passo(dt)
		radio(); X.t_ident, X.t_prova = math.max(0, X.t_ident - dt), math.max(0, X.t_prova - dt)
		if X.t_tcn then X.t_tcn = X.t_tcn + dt; if X.t_tcn > 22 or v(507) <= .05 then X.t_tcn = nil end end
	end
	return X
end
return K
