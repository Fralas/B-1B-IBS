-- Console laterali dei piloti: FLT INST TEST & MODES, EJCN MODE e intercom. Scritte e comandi letti nel video del 28 BW (1:06:06-1:10:00); per il copilota la stessa serie e' dedotta (nel video si dice che ognuno ha il suo ADC SEL).
-- HDG SEL: la prua viene dagli INS o dal giroscopio di riserva GSS. ADC SEL: quale dei due computer dei dati aria. FDC: barre del direttore di volo. VSI: strumento verticale tolto con l'IBS, la levetta non fa piu' nulla.
-- ADC TEST HIGH/LOW, solo a terra: mette valori finti di velocita', quota, Mach e incidenza. Il video non dice quali: i numeri sono scelti da noi.
local M = {}
M.ARG = { L = { hdg = 2245, adc = 2246, fdc = 2247, vsi = 2248, test = 706, u1 = 695, u2 = 696, tfr = 698, master = 2244, xmit = 705 }, R = { hdg = 707, adc = 709, fdc = 711, vsi = 712, test = 713, u1 = 715, u2 = 716, tfr = 718, master = 725, xmit = 724 } }
M.PROVA = { HIGH = { cas = 500, quota = 40000, mach = .95, alfa = 15 }, LOW = { cas = 100, quota = 1000, mach = .2, alfa = 2 } }      -- nodi, piedi, Mach, gradi: stime nostre
M.XMIT = { "ICS", "UHF 1", "UHF 2", "HF", "COMM 3" }
M.ICS = { "ICS", "UHF 1", "UHF 2", "HF", "TFR/TANKER", "TACAN", "ILS/TERM THREAT", "IFF", "EMITTER", "COMM 3" }
M.INIZIO = { [687] = .1, [704] = .1, [2244] = 1, [725] = 1, [705] = .1, [724] = .1, [2245] = 0, [707] = 0, [2246] = 0, [709] = .1, [2247] = 1, [711] = 1, [706] = 0, [713] = 0 }; for i = 0, 9 do M.INIZIO[694 + i], M.INIZIO[714 + i] = .8, .8 end

function M.collega(e, X, S, F)      -- X.posto.ins: stato dei due INS (posto.lua)
	local arg, stato = e.arg, e.stato
	local function v(a, manca) local c = arg[a]; local x = c and stato[c]; return tonumber(x) or manca or 0 end
	local function io() local i = e.posto and e.posto(); return i ~= -1 and i or nil end
	local f = { v = v }; X.fianco = f; local function dice(t) X.afcs.msg, X.afcs.t_msg = t, 4 end
	function f.lato() return io() == 1 and "R" or "L" end
	local function A() return M.ARG[f.lato()] end
	local function ins() local p = X.posto and X.posto.ins; if not p then return true end; for _, q in pairs(p) do if q.on and q.t <= 0 then return true end end; return false end
	function f.gss() return v(A().hdg) > .05 end
	function f.prua_ok() return f.gss() or ins() end
	function f.fdc() return v(A().fdc, 1) > .5 end
	function f.adc() return v(A().adc) > .05 and 2 or 1 end
	function f.prova() local x = v(A().test); return S.terra and (x > .5 and M.PROVA.HIGH or x < -.5 and M.PROVA.LOW) or nil end
	-- intercom: solo quello che DCS sa fare. nil = questo posto non ha il pannello
	function f.volume(r) local i = io(); if i ~= 0 and i ~= 1 then return end; local a = A(); return v(r == 1 and a.u1 or a.u2, .8) * v(a.master, 1) end
	function f.volume_tf() local i = io(); if i ~= nil and i > 1 then return 1 end; local a = A(); return v(a.tfr, .8) * v(a.master, 1) / .8 end
	function f.xmit() local i = io(); if i ~= 0 and i ~= 1 then return end; local n = math.floor(v(A().xmit, .1) * 10 + .5); return n == 1 and 1 or n == 2 and 2 or 0 end
	function f.cambia_xmit() return A().xmit, f.xmit() == 1 and .2 or .1 end
	function f.arg_volume(r) local a = A(); return r == 1 and a.u1 or a.u2 end
	-- ------------------------------------------------------------ messaggi
	for l, a in pairs(M.ARG) do
		F[a.hdg] = function(x) dice("HDG SEL " .. (x > .05 and "GSS" or "INS")) end; F[a.adc] = function(x) dice("ADC SEL " .. (x > .05 and 2 or 1)) end
		F[a.fdc] = function(x) dice("FDC " .. (x > .5 and "NORM" or "OFF")) end; F[a.vsi] = function() dice "VSI NOT INSTALLED" end
		F[a.test] = function(x) if math.abs(x) > .5 and not S.terra then dice "ADC TEST: GROUND ONLY" end end
		F[a.xmit] = function(x) local n = math.floor(x * 10 + 1.5); dice("XMIT " .. (M.XMIT[n] or "") .. ((n == 1 or n > 3) and " - NO VOICE" or "")) end
		F[a.master] = function(x) dice(("ICS MASTER %.0f%%"):format(x * 100)) end
	end
	for i, n in ipairs(M.ICS) do local g = function(x) dice(x < .02 and n .. " MUTE" or ("%s %.0f%%"):format(n, x * 100)) end; F[693 + i], F[713 + i] = g, g end
	F[687] = function(x) dice("EJCN MODE " .. (x > .05 and "AUTO" or "MAN")) end      -- solo indicazione: in DCS l'eiezione parte per tutto l'aereo
	local t_call; F[704] = function(x) local n = math.floor(x * 10 + .5); t_call = n == 2 and 1 or nil; dice(n == 0 and "HOT MIC - USE INTERCOM PTT" or n == 1 and "MIC NORM" or "CALL") end      -- CALL e' a molla
	function f.passo(dt) if t_call then t_call = t_call - dt; if t_call <= 0 then t_call = nil; e.muovi(arg[704], .1) end end end
	return f
end
return M
