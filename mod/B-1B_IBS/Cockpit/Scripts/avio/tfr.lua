-- Terrain following: sottomodo del radar offensivo. Il radar misura il profilo del terreno lungo la rotta, poi si calcola la traiettoria piu' bassa che lo scavalca.
-- Fonti: [F] Flight International 19/12/2000 (volo sul B-1B): profilo lineare fino a 20 km, franchi A-K 60-600 m, RIDE S/M/H = 1 g +/- 0,25/0,5/0,7, inserimento a 10 gradi in basso, raccordo da circa 300 m sopra il franco,
--        tempo diviso fra TF e mappa con precedenza al TF, toni solo fuori traiettoria. [M] Malycke 2022 app. D: priorita' TF o MAP, al massimo 10 s fra due scansioni TF, FLY UP sotto l'83% del franco o senza radaraltimetro.
-- Nostri (non pubblicati): passo delle celle, durata della scansione, larghezza del fascio, guadagni, soglia d'ostacolo, legge di calcolo.
local T = {}
local G, RAD = 9.80665, math.pi / 180
local max, min, abs, floor, sqrt, tan = math.max, math.min, math.abs, math.floor, math.sqrt, math.tan
local function lim(x, a, b) return x < a and a or x > b and b or x end
T.PASSO, T.N, T.DIETRO, T.SCANSIONE = 200, 100, 6000, 0.8      -- 100 celle da 200 m = 20 km
T.RIDE = { S = .25, M = .5, H = .7 }
T.KP, T.KD, T.ANT, T.KU = .17, 1.0, .4, .7      -- guadagni della guida, anticipo (s), quota dei g della RIDE usata nel calcolo
T.PICCHIATA, T.SALITA, T.FLYUP = 10 * RAD, 15 * RAD, 16 * RAD       -- FLY UP: circa 20 gradi di assetto [M]

function T.nuovo(S, quota)
	local t = { celle = {}, s = 0, eta = 99, on = false, att = nil }
	local PA, NC = T.PASSO, T.N
	local storia, scan, attesa = {}, nil, 0
	function t.azzera() t.celle, t.s0, t.dfp, t.x, scan, storia, t.crit, t.g, t.causa, t.ult = {}, nil, nil, nil, nil, {}, nil, nil, nil, nil; attesa, t.eta = 0, 99 end
	-- cella della scansione precedente nello stesso punto del mondo
	local function vecchia(s, x, z) if not t.s0 then return end; local c = t.celle[floor((s - t.s0) / PA + .5)]; if c and c.h and (c.x - x) ^ 2 + (c.z - z) ^ 2 < 90000 then return c end end
	local function inizia()
		local om = S.gs > 60 and lim(G * tan(lim(S.roll, -1, 1)) / S.gs, -.1, .1) or 0
		scan = { k = 0, s0 = t.s, x = S.x, z = S.z, q = S.quota, tr = S.trk, om = om / max(S.gs, 60), vis = -9, celle = {}, prima = t.celle }
	end
	local function cella()
		local c = scan; c.k = c.k + 1; local d = c.k * PA; local a = c.tr + lim(c.om * (d - PA / 2), -.8, .8)      -- in virata il fascio segue la traiettoria prevista
		local cs, sn = math.cos(a), math.sin(a); c.x, c.z = c.x + PA * cs, c.z + PA * sn
		local l = min(40 + .01 * d, 200); local h, acqua = -1e9, true
		for i = 0, 1 do local bx, bz = c.x - i * PA / 2 * cs, c.z - i * PA / 2 * sn; for j = -1, 1 do local q, m = quota(bx - j * l * sn, bz + j * l * cs); if q then h = max(h, q); acqua = acqua and m end end end
		local r = { x = c.x, z = c.z }
		local e = (h - c.q) / d
		if h > -1e8 and not acqua and e >= c.vis then r.h, r.stato, c.vis = h, 1, e                       -- eco
		else
			if h > -1e8 and acqua then c.vis = max(c.vis, e) end                                         -- l'acqua calma riflette in avanti: nessun ritorno
			r.acqua = acqua and h > -1e8; local v = vecchia(c.s0 + d, c.x, c.z); if v and not acqua then r.h, r.stato = v.h, 2 end           -- in ombra: resta la misura precedente
		end
		c.celle[c.k] = r
	end
	-- quota del suolo sotto l'aereo secondo il radar, per il confronto col radaraltimetro [M]; sull'acqua non c'e' eco: nil
	function t.sotto() if not t.s0 then return end; local i = max(1, floor((t.s - t.s0) / PA + .5)); for j = i, i + 1 do local c = t.celle[j]; if c and c.acqua then return end; if c and c.h then t.ult = c.h; break end end; return t.ult end
	-- ------------------------------------------------------------ traiettoria: la piu' bassa sopra terreno + franco con i g della RIDE
	local function profilo(franco, dn)
		local V = max(S.gs, 80); local k = T.KU * dn * G / (V * V); local suolo = S.ralt and S.quota - S.ralt
		if not suolo then suolo = t.sotto() or 0 end
		local X, Z, n = {}, {}, 0
		for i = -T.DIETRO / PA, -1 do n = n + 1; X[n] = i * PA; Z[n] = suolo end
		for _, q in ipairs(storia) do local i = floor((q[1] - t.s0 + T.DIETRO) / PA + 1.5); if i >= 1 and i <= n then Z[i] = q[2] end end
		n = n + 1; X[n] = 0; Z[n] = suolo
		for i = 1, NC do n = n + 1; X[n] = i * PA; local c = t.celle[i]; Z[n] = c and c.h or suolo end      -- dove non c'e' eco vale il suolo del radaraltimetro
		-- 1) scavalcamento: parabole di picchiata tangenti a ogni cima, con pendenza limitata
		local tg, ts = tan(T.PICCHIATA), tan(T.SALITA); local dg, ds = tg / k, ts / k; local giu, su = {}, {}
		for i = 0, n do local d = i * PA; giu[i] = d < dg and .5 * k * d * d or tg * d - .5 * tg * dg; su[i] = d < ds and .5 * k * d * d or ts * d - .5 * ts * ds end
		local F, C = {}, {}
		for i = 1, n do local b, q = -1e9, i; for j = 1, n do local v = Z[j] - (j < i and giu[i - j] or su[j - i]); if v > b then b, q = v, j end end; F[i], C[i] = b + franco, q end
		-- 2) richiamata: curvatura verso l'alto non oltre k (inviluppo concavo di F - k x^2 / 2)
		local I = {}; for i = 1, n do F[i] = F[i] - .5 * k * X[i] * X[i]; while #I > 1 do local a, b = I[#I - 1], I[#I]; if (F[b] - F[a]) * (X[i] - X[a]) <= (F[i] - F[a]) * (X[b] - X[a]) then I[#I] = nil else break end end; I[#I + 1] = i end
		local D = {}; for q = 1, #I - 1 do local a, b = I[q], I[q + 1]; for i = a, b do D[i] = F[a] + (F[b] - F[a]) * (i - a) / (b - a) + .5 * k * X[i] * X[i] end end
		t.x, t.dfp, t.nd, t.cima = X, D, n, C; t.k = k
	end
	local function su_dfp(s)      -- quota, pendenza e curvatura della traiettoria alla progressiva s
		local D = t.dfp; local u = lim((s - t.s0 + T.DIETRO) / PA + 1, 2, t.nd - 2); local i = floor(u); local f = u - i
		local p0, p1 = (D[i + 1] - D[i - 1]) / (2 * PA), (D[i + 2] - D[i]) / (2 * PA)
		return D[i] + (D[i + 1] - D[i]) * f, p0 + (p1 - p0) * f, lim((D[i + 1] - 2 * D[i] + D[i - 1]) / (PA * PA), -t.k, t.k)
	end
	function t.quota_dfp(d) if t.dfp then return (su_dfp(t.s + d)) end end
	function t.cella_a(d)         -- per il display: la cella a d metri davanti, dalla scansione in corso se il fascio l'ha gia' passata
		if scan then local c = scan.celle[floor((t.s + d - scan.s0) / PA + .5)]; if c then return c end end
		return t.s0 and t.celle[floor((t.s + d - t.s0) / PA + .5)]
	end
	-- o = { on, franco (m), corsa "S/M/H", mappa (priorita' MAP), prova, ra = radaraltimetro acceso e in assetto valido }. Lascia in t.g la pendenza da comandare e in t.causa il motivo del FLY UP
	function t.passo(dt, o)
		if not o.on or S.terra then if t.on then t.azzera(); t.on = false end; return end
		t.on = true; t.s = t.s + S.gs * dt; t.eta = t.eta + dt; attesa = attesa - dt; local V = max(S.gs, 80); local dn = T.RIDE[o.corsa] or .5
		if S.ralt and (#storia == 0 or t.s - storia[#storia][1] >= PA) then storia[#storia + 1] = { t.s, S.quota - S.ralt }; if #storia > T.DIETRO / PA + 5 then table.remove(storia, 1) end end
		if not scan and attesa <= 0 then inizia() end
		if scan then
			for _ = 1, math.ceil(NC * dt / T.SCANSIONE) do if scan.k < NC then cella() end end
			if scan.k >= NC then
				t.celle, t.s0 = scan.celle, scan.s0; scan = nil; t.eta = 0; profilo(o.franco, dn); t.dati = o.franco .. (o.corsa or "")
				-- MAP: la scansione TF aspetta finche' l'ostacolo che comanda e' lontano, mai oltre 10 s
				attesa = .2; if o.mappa then local d = t.crit and t.crit.d or 20000; attesa = lim(.3 * d / V, 1, 10 - T.SCANSIONE) end
			end
		end
		if not t.dfp then t.g, t.causa = nil, nil; return end
		if t.dati ~= o.franco .. (o.corsa or "") then profilo(o.franco, dn); t.dati = o.franco .. (o.corsa or "") end      -- cambio di SET CLR o RIDE: subito
		-- guida: segue la traiettoria con anticipo per il ritardo dell'aereo
		local f, p, c = su_dfp(t.s + T.ANT * V); local g = S.gamma; local q = S.quota + T.ANT * V * math.sin(g); t.err = S.quota - (su_dfp(t.s))
		local gv = lim(math.atan(p) + T.KP * (f - q) / V, -T.PICCHIATA, T.SALITA); local a = lim((c * V * V + T.KD * V * (gv - g)) / G, -dn, dn * 1.15); t.gv, t.dn = gv, a
		t.g = g + a * G / V
		local i = lim(floor((t.s + 2 * V - t.s0 + T.DIETRO) / PA + 1.5), 1, t.nd); local k = t.cima[i]; local d = t.x[k] + t.s0 - t.s; t.crit = d > 0 and t.celle[floor(t.x[k] / PA + .5)] and { d = d, h = t.celle[floor(t.x[k] / PA + .5)].h } or nil
		-- ostacolo che la RIDE scelta non basta a scavalcare: si pretende meta' franco
		local ost = false; for i = 1, NC do local c = t.celle[i]; local d = i * PA + t.s0 - t.s; if c and c.h and d > 1.5 * V and d < 25 * V and 2 * (c.h + .5 * o.franco - S.quota - d * math.sin(g)) / (d * d) * V * V > G * max(dn * 1.5, .6) then ost = true; break end end
		-- FLY UP
		local m; if o.prova then m = "TEST" elseif not S.ralt then local h = t.sotto(); if h and S.quota - h < 762 or not h and not o.ra then m = "RALT" end      -- sopra i 5000 ft il radaraltimetro e' solo fuori portata: allarme sotto i 2500 ft [M]. Senza eco (mare) e a canale sano l'aereo e' per forza sopra i 5000 ft: si scende
		elseif S.ralt < .83 * o.franco then m = "LOW" elseif ost then m = "OBST" end
		if m then t.causa = m elseif t.causa and (t.causa == "TEST" or t.causa == "RALT" and (S.ralt or o.ra and (not t.sotto() or S.quota - t.sotto() > 1000)) or S.ralt and S.ralt > .95 * o.franco and g > -.01) then t.causa = nil end      -- dopo la quota bassa si torna a seguire solo oltre il 95%
	end
	return t
end
return T
