-- Prestazioni di decollo e atterraggio (TOLD). Stesse formule e tabelle di spinta e aerodinamica di fm/modello.h, ali a 20 gradi, slat e flap estesi:
-- cosi' i numeri sulla CDU sono quelli che l'aereo ottiene nel gioco. Se cambia modello.h va cambiato anche qui (collaudo_nav.lua confronta i due).
-- Documentato: rotazione a 8 gradi di incidenza [Gates tab. 9]; barra indietro circa 13 kt prima del distacco [Malycke]. Il resto dei margini e' scritto accanto.
local F = {}
local G, LB, FT, KT, RAD = 9.80665, .45359237, .3048, .5144444, math.pi / 180
local SUP, LBF = 1950 * FT * FT, 4.4482216
F.W_MAX = 477000                                -- peso massimo pubblicato, libbre
F.REAZIONE, F.ROTAZIONE = 2, 2.7                -- secondi: riconoscere l'avaria e frenare (stima); dalla barra indietro al distacco (da 155 a 168 kt)
F.ABBRIVO = 2      -- m/s guadagnati fra avaria e freni, prima che la spinta cada (misurati nel gioco)
F.MU, F.MU_ROT, F.RCR = .216, .018, 23           -- frenata sull'asciutto (tarata sul gioco), rotolamento, RCR della pista asciutta
F.ANTISKID = .6                                 -- frenata rimasta senza antiskid (stima)
F.IMBARDATA = .004                              -- resistenza in piu' con un motore spento (stima)
local function lim(x, a, b) return x < a and a or x > b and b or x end
local function tab(X, Y, x) if x <= X[1] then return Y[1] end; for i = 2, #X do if x <= X[i] then return Y[i - 1] + (Y[i] - Y[i - 1]) * (x - X[i - 1]) / (X[i] - X[i - 1]) end end; return Y[#Y] end
local XS, LS, HS = { 0, .2, .4, .6, .76, .9, 1.05, 1.2 }, { 66000, 61000, 58500, 59000, 61500, 65500, 67000, 66000 }, { 40500, 40500, 41000, 42000, 43300, 45500, 46500, 47000 }
local XA, LA, HA = { 0, .25, .4, .56, .66, .76, .9, 1.2 }, { 113000, 106000, 109000, 116000, 121000, 129000, 141000, 150000 }, { 82000, 82000, 83000, 86500, 93500, 103000, 116000, 122000 }
function F.spinta(M, d, max)                    -- totale di quattro motori, newton (sotto i 15.000 ft)
	local X, L, H = XS, LS, HS; if max then X, L, H = XA, LA, HA end
	local t0, t15 = tab(X, L, M), tab(X, H, M) / .5643; return (t0 + (t15 - t0) * lim((1 - d) / (1 - .5643), -.2, 1)) * d * LBF
end
local X25, B25 = { 0, .5, .7, .885, 1, 1.1, 1.25 }, { 1, 1.05, 1.12, 1.15, 1.05, .98, .90 }
local XO, DO = { 0, .66, .72, .80, .85, .92, 1 }, { 0, 0, .005, .015, .033, .060, .085 }
local APERTURA = 2 * (6.2 + 15.2 * math.cos(20 * RAD))
F.STALLO = 13.75 + 4                            -- gradi, con gli slat
function F.aero(alfa, M, h, slat, flap, carr, freni)
	local s = 1; if h < APERTURA then local x = 16 * h / APERTURA; s = x * x / (1 + x * x) end
	local dcl, base = .75 * flap, 5.25 * tab(X25, B25, M) * (1 + .04 * slat) * (1 + .13 * (1 - s)); local cl = base * (alfa + RAD) + dcl * (1 + .13 * (1 - s))
	local alto = math.max(0, math.abs(cl) - .75 - .95 * flap - .25 * slat); local onda = tab(XO, DO, M + .14 * lim(cl - .5, 0, .6))
	local cd = .02175 + onda + SUP / (math.pi * APERTURA * APERTURA * .8) * (.35 + .65 * s) * (cl - .35 * dcl) ^ 2 + .2 * alto * alto + .020 * carr + .008 * slat + .032 * flap
	if freni then cd = cd + .085; cl = cl - .55 * (.6 + .4 * flap) end
	return cl, cd
end
function F.aria(pa, t)                          -- quota di pressione in piedi, gradi C
	local d = (1 - .0065 * pa * FT / 288.15) ^ 5.25588; local T = t + 273.15; local rho = d * 101325 / (287.05 * T); return { d = d, rho = rho, a = math.sqrt(1.4 * 287.05 * T), eas = math.sqrt(rho / 1.225) }
end
function F.quota_pressione(elev, qnh) return elev + (1 - (qnh / 29.92126) ^ (1 / 5.25588)) * 145366.45 end
-- p = { w libbre, pa piedi, t gradi C, vento kt in prua, pend % in salita, rcr, max, antiskid }
local function nuovo(p)
	local s = { A = F.aria(p.pa, p.t), m = p.w * LB }; local A = s.A
	function s.kt(v) return v * A.eas / KT end      -- m/s veri -> nodi calibrati
	function s.ms(k) return k * KT / A.eas end
	function s.acc(v, n, alfa, frena)               -- accelerazione a terra con n motori; frena: minimo, aerofreni e freni
		local M = v / A.a; local q = .5 * A.rho * v * v * SUP; local cl, cd = F.aero(alfa, M, 4.5, 1, 1, 1, frena)
		local T = F.spinta(M, A.d, p.max and not frena) * (frena and .04 or n / 4); if n < 4 and not frena then cd = cd + F.IMBARDATA end
		local N = math.max(0, s.m * G - q * cl - T * math.sin(alfa)); local mu = frena and v > 1 and F.MU * lim(p.rcr / F.RCR, .1, 1) * (p.antiskid and 1 or F.ANTISKID) or 0
		return (T * math.cos(alfa) - q * cd - (F.MU_ROT + mu) * N) / s.m - G * p.pend / 100
	end
	function s.corri(v0, v1, n, alfa, frena)        -- spazio al suolo e tempo fra due velocita' all'aria
		if (v1 - v0) * (frena and -1 or 1) <= 0 then return 0, 0 end
		local k = math.max(2, math.ceil(math.abs(v1 - v0) / 3)); local dv, d, t = (v1 - v0) / k, 0, 0
		for i = 1, k do local v = v0 + (i - .5) * dv; local a = s.acc(v, n, alfa, frena); if a * dv <= 0 then return 1e9, 1e9 end; local dt = dv / a; t = t + dt; d = d + math.max(0, v - p.vento * KT) * dt end
		return d, t
	end
	function s.stallo(slat, flap) local v = s.ms(130); for _ = 1, 12 do local cl = F.aero(F.STALLO * RAD, v / A.a, 999, slat, flap, 1); v = math.sqrt(2 * s.m * G / (A.rho * SUP * cl)) end; return v end
	function s.aria_(v, n, meta)                    -- dal distacco all'altezza voluta: assetto di 8 gradi, poi 1 grado al secondo fino a 12
		local h, d, g, th, t = 0, 0, 0, 8 * RAD, 0
		while h < meta and t < 40 do
			local al = th - g; local M, q = v / A.a, .5 * A.rho * v * v * SUP; local cl, cd = F.aero(al, M, 4.5 + h, 1, 1, 1); if n < 4 then cd = cd + F.IMBARDATA end; local T = F.spinta(M, A.d, p.max) * n / 4
			local a, dg = (T * math.cos(al) - q * cd) / s.m - G * math.sin(g), (q * cl + T * math.sin(al) - s.m * G * math.cos(g)) / (s.m * v)
			v, g = v + a * .1, math.max(0, g + dg * .1); h = h + v * math.sin(g) * .1; d = d + (v * math.cos(g) - p.vento * KT) * .1; t = t + .1; th = math.min(12 * RAD, th + RAD * .1)
		end
		return h >= meta and d or 1e9, v
	end
	function s.pendenza(v, n, slat, flap, carr, max)      -- pendenza di salita a velocita' costante
		local M, q, al = v / A.a, .5 * A.rho * v * v * SUP, .1; local T = F.spinta(M, A.d, max) * n / 4; local cl, cd
		for _ = 1, 15 do cl, cd = F.aero(al, M, 999, slat, flap, carr); al = al + .6 * ((s.m * G - T * math.sin(al)) / q - cl) / 5.4 end; if al > F.STALLO * RAD then return -1 end
		return (T * math.cos(al) - q * (cd + (n < 4 and F.IMBARDATA or 0))) / (s.m * G)
	end
	return s
end
-- velocita' in nodi calibrati, distanze in piedi, pendenze in piedi per miglio
function F.decollo(p, pista, corto)
	local s = nuovo(p); local o = { p = p }; local ma = 8 * RAD
	local vl = s.ms(165); for _ = 1, 15 do local M = vl / s.A.a; local cl = F.aero(ma, M, 4.5, 1, 1, 1); vl = math.sqrt(2 * math.max(1, s.m * G - F.spinta(M, s.A.d, p.max) * math.sin(ma)) / (s.A.rho * SUP * cl)) end
	local vs = s.stallo(1, 1); local acc = s.acc(vl, 4, 4 * RAD); if acc <= .2 then return nil end
	local vr = math.max(vl - acc * F.ROTAZIONE, 1.05 * vs)      -- mai sotto 1,05 volte lo stallo
	local d1 = s.corri(0, vr, 4, 0); local d2 = s.corri(vr, vl, 4, 4 * RAD); o.corsa = (d1 + d2) / FT
	local da, v50 = s.aria_(vl, 4, 50 * FT); o.d50 = o.corsa + da / FT
	-- avaria di un motore: proseguire (35 ft) o fermarsi. Tabelle per velocita'
	local d3 = s.corri(vr, vl, 3, 4 * RAD); local a3, v35 = s.aria_(vl, 3, 35 * FT); local N = 24; local V, VA, FE = {}, {}, {}
	for i = 0, N do local v = vr * (.35 + .65 * i / N); local da_ = s.corri(0, v, 4, 0); V[i] = v; VA[i] = da_ + s.corri(v, vr, 3, 0) + d3 + a3; FE[i] = da_ + math.max(0, v - p.vento * KT) * F.REAZIONE + s.corri(v + F.ABBRIVO, 0, 0, 0, true) end
	local function incrocio(f) for i = 1, N do local a, b = f(i - 1), f(i); if a <= 0 and b > 0 then return i - 1 + a / (a - b) end end; return f(0) > 0 and 0 or N end      -- dove f passa da negativa a positiva
	local function a(T_, x) local i = math.min(N - 1, math.floor(x)); return T_[i] + (T_[i + 1] - T_[i]) * (x - i) end
	local xb = incrocio(function(i) return FE[i] - VA[i] end); o.cfl = math.max(a(FE, xb), xb < N and 0 or a(VA, xb)) / FT      -- pista bilanciata
	o.grad3 = s.pendenza(math.max(1.2 * vs, vl), 3, 1, 1, 0, p.max) * 6076.1; if corto then return o end
	o.grad4 = s.pendenza(math.max(1.2 * vs, vl), 4, 1, 1, 0, p.max) * 6076.1
	if pista then local x = incrocio(function(i) return FE[i] / FT - pista end); o.v1 = s.kt(math.min(vr, a(V, x))); o.fermata = a(FE, x) / FT; o.prosegue = a(VA, x) / FT; o.corta = o.cfl > pista; o.impossibile = FE[0] / FT > pista end
	o.vr, o.vlof, o.vs = s.kt(vr), s.kt(vl), s.kt(vs); o.v2 = math.max(1.2 * o.vs, s.kt(v35))      -- a 35 ft con un motore spento, almeno 1,2 volte lo stallo
	; o.v50 = s.kt(v50); o.vb = s.kt(a(V, xb))
	local _, tc = s.corri(0, s.ms(100), 4, 0); o.t100 = tc
	local mg = -1; for k = 180, 400, 10 do local g = s.pendenza(s.ms(k), 4, 0, 0, 0, p.max); if g > mg then mg, o.vsal = g, k end end
	return o
end
function F.atterraggio(p)
	local s = nuovo(p); local vs = s.stallo(1, 1); local o = { p = p, vs = s.kt(vs) }; o.vapp = 1.3 * o.vs; o.vtd = o.vapp - 10      -- 1,3 volte lo stallo; circa 10 kt persi nella richiamata (stima)
	local v = s.ms(o.vtd); local g = p.vento * KT; o.rullo = (math.max(0, v - g) * F.REAZIONE + s.corri(v, 0, 0, 0, true)) / FT
	o.d50 = o.rullo + 50 / math.tan(3 * RAD) * math.max(.3, 1 - g / v) + 500; return o      -- 3 gradi da 50 ft, piu' 500 ft di richiamata (stima)
end
local function massimo(f) if f(F.W_MAX) then return F.W_MAX, "STR" end; if not f(200000) then return nil end; local a, b = 200000, F.W_MAX; for _ = 1, 10 do local m = (a + b) / 2; if f(m) then a = m else b = m end end; return a end
local function con(p, w) local q = {}; for k, v in pairs(p) do q[k] = v end; q.w = w; return q end
-- peso massimo e fattore che lo limita: STR struttura, CFL pista, 3EN pendenza con tre motori
function F.max_decollo(p, pista, grad)
	local a, l = massimo(function(w) local o = F.decollo(con(p, w), nil, true); return o and o.grad3 >= grad and o.cfl <= pista or false end)
	if a and l ~= "STR" then local o = F.decollo(con(p, a + 1500), nil, true); l = o and o.cfl > pista and "CFL" or "3EN" end; return a, l
end
function F.max_atterraggio(p, pista) local a, l = massimo(function(w) return F.atterraggio(con(p, w)).d50 <= pista end); return a, l or "L50" end
return F
