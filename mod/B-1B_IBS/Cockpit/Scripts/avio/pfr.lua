-- PFR COMMAND SET, uno per pilota. Scritte e comandi letti nel video del 28 BW (1:14:47-1:17:14, 1:21:22, 1:57:10):
-- BARO (tirare = PULL FOR STANDARD), SELECT MACH / A/S / ALT / RDR ALT, SET INCR/DCR a molla, R/A TEST, HEADING e COURSE (tirare = PULL CURRENT), STATION POWER.
-- Stimati da noi: passi, ripetizione a levetta tenuta, e che STATION POWER spenga i due schermi di quel posto.
local M = {}
M.SCELTE = { "MACH", "A/S", "ALT", "RDR ALT" }
M.ATTESA, M.RITMO, M.SVELTO, M.TIRA = .5, .1, 2.5, 1.5      -- secondi prima della ripetizione, fra due passi, prima dei passi grandi; valore oltre il quale il clic vuol dire "tirata"
M.ARG = { L = { baro = 402, sel = 403, ra = 404, hdg = 405, crs = 406, staz = 407, set = 794 }, R = { baro = 412, sel = 413, ra = 414, hdg = 415, crs = 416, staz = 417, set = 795 } }

function M.collega(X, S, N, afcs, mfd, rimetti)      -- rimetti(argomento, valore): riporta la manopola dov'era
	local RAD = math.pi / 180
	local p = { F = {}, st = { L = { sel = 1, on = true, ra = false }, R = { sel = 1, on = true, ra = false } }, rifai = false }; X.pfr = p; local tenuti = {}
	local function scatti(a, gira, tira)      -- giro continuo 0-1: uno scatto ogni ventesimo, il resto si accumula
		local prima, fermo = 0, 0
		return function(v)
			if v > M.TIRA then rimetti(a, fermo); tira(); return end; fermo = v
			local d = (v - prima + .5) % 1 - .5; local n = d >= 0 and math.floor(d * 20 + 1e-4) or -math.floor(-d * 20 + 1e-4)
			if n ~= 0 then prima = (prima + n / 20) % 1; gira(n) end
		end
	end
	local function passo_set(s, d, t)      -- t = da quanto la levetta e' tenuta
		local k = M.SCELTE[s.sel]; local g = t > M.SVELTO and 3 or t > 0 and 2 or 1
		if k == "MACH" or k == "A/S" then afcs.gira_v(d * (g == 3 and 5 or 1), k == "MACH" and "MACH" or "KCAS")
		elseif k == "ALT" then local u = ({ 1, 10, 100 })[g]; if u > 1 then afcs.tonda_q(u) end; afcs.gira_q(d * u)
		else local u = g == 3 and 100 or 10; mfd.min_alt = N.lim((g == 3 and math.floor(mfd.min_alt / 100 + .5) * 100 or mfd.min_alt) + d * u, 0, 5000) end
	end
	for l, a in pairs(M.ARG) do local s = p.st[l]
		p.F[a.baro] = scatti(a.baro, function(n) mfd.gira_baro(n) end, function() mfd.standard() end)
		p.F[a.hdg] = scatti(a.hdg, function(n) afcs.prua = N.verso((afcs.prua or S.hdg) + n * RAD) end, function() afcs.prua = N.verso(S.hdg) end)
		p.F[a.crs] = scatti(a.crs, function(n) afcs.crs = N.verso((afcs.crs or S.trk) + n * RAD) end, function() local g = afcs.gd; afcs.crs = N.verso(g and g.brg or S.trk) end)      -- corrente: diretta alla stazione, o rotta del momento
		p.F[a.sel] = function(v) s.sel = N.lim(math.floor(v * 10 + 1.5), 1, 4); tenuti[l] = nil end
		p.F[a.ra] = function(v) s.ra = v > .5 end
		p.F[a.set] = function(v) if math.abs(v) < .5 then tenuti[l] = nil; return end; local d = v > 0 and 1 or -1; tenuti[l] = { d = d, t = 0, k = M.ATTESA }; passo_set(s, d, 0) end
		p.F[a.staz] = function(v) if v > .5 then s.on = not s.on; p.rifai = true end end
	end
	function p.prova() return p.st.L.ra or p.st.R.ra end
	function p.accesa(n) local l = n:match "^%u+_([LR])_%u+"; return not l or p.st[l].on end      -- n = nome di uno schermo o di un suo livello di luce
	function p.spenta() return not (p.st.L.on and p.st.R.on) end
	function p.passo(dt) for l, q in pairs(tenuti) do q.t = q.t + dt; if q.t >= q.k then q.k = q.k + M.RITMO; passo_set(p.st[l], q.d, q.t) end end end
	return p
end
return M
