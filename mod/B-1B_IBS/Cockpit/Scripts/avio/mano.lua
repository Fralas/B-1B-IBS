-- Mano destra di OSO (tavolino, Cursor Controller, tastiera IKB) e DSO (tavolino e tastiera: la sua tabella mano_pose_dso.lua non ha STICK, argomenti 2400-2438). Una sola logica decide dove sta e muove gli argomenti 2369-2383 e i tasti (2923-2930, 2931-2977). Pose: mano_pose.lua, generato dal modello.
-- Non decide nulla dell'avionica: SLEW e tasti hanno gia' agito quando la mano parte. Vince l'ultima azione; i tasti in attesa si battono tutti; dopo RIPOSO secondi senza muovere lo stick ne' premere tasti la mano torna sul tavolino.
local M = { RIPOSO = 10, MORTA = .02, SUBITO = .15, CONFERMA = .10, INDUGIO = .6 }      -- sotto MORTA il comando non conta; sopra SUBITO la mano parte al primo passo; in mezzo serve CONFERMA secondi di fila; INDUGIO = quanto resta sul tasto se lo SLEW era gia' tenuto da prima
M.LENTO, M.GIU, M.SU, M.MINIMO, M.TOCCA = 1.9, .055, .06, .035, .85      -- ritorno al tavolino piu' calmo; secondi per abbassare e alzare il dito; secondi in fondo al minimo; quota della discesa a cui il polpastrello tocca il tasto
M.FRECCE, M.CODA = { [1946] = true, [1947] = true, [1948] = true, [1949] = true }, .45      -- le quattro frecce della IKB danno anch'esse lo SLEW: chi le tiene premute ha il dito sul tasto, non la mano sullo stick; CODA = rampa di rilascio di slew.lua, con margine
local G = { 30, 60, 60, 60, 90, 60, 60, 60, 90, 30, 90, 45 }      -- gradi per valore 1 (l'ultimo e' la chiusura delle altre dita): serve a dare a ogni tratto il suo tempo
local VICINI = { T = { "A" }, A = { "T", "V", "K" }, V = { "A", "W", "K" }, W = { "V", "S" }, S = { "W" }, K = { "A", "V" } }      -- strade permesse: allo stick si arriva e si esce solo dall'alto
local min, max, abs = math.min, math.max, math.abs
function M.strada(da, a)                        -- nodi da percorrere, estremi compresi
	if da == a then return { da } end; local prima, coda, i = { [da] = da }, { da }, 1
	while coda[i] do for _, v in ipairs(VICINI[coda[i]]) do if not prima[v] then prima[v] = coda[i]; coda[#coda + 1] = v end end; i = i + 1 end
	local r, n = { a }, a; while n ~= da do n = prima[n]; table.insert(r, 1, n) end; return r
end
local function quinta(p0, v0, a0, p1, v1, T)    -- da (p0, v0, a0) a (p1, v1, 0) in T secondi: posizione, velocita' e accelerazione senza salti
	local h = p1 - p0 - v0 * T - .5 * a0 * T * T; local dv = (v1 - v0 - a0 * T) * T; local da = -a0 * T * T
	return { p0, v0 * T, .5 * a0 * T * T, 10 * h - 4 * dv + .5 * da, -15 * h + 7 * dv - da, 6 * h - 3 * dv + .5 * da }
end
local function valuta(c, s, T)
	local p = c[1] + s * (c[2] + s * (c[3] + s * (c[4] + s * (c[5] + s * c[6])))); local v = c[2] + s * (2 * c[3] + s * (3 * c[4] + s * (4 * c[5] + s * 5 * c[6]))); local a = 2 * c[3] + s * (6 * c[4] + s * (12 * c[5] + s * 20 * c[6])); return p, v / T, a / T / T
end
function M.collega(metti, P)                    -- metti(nome, valore) scrive un parametro; P = mano_pose.lua
	local o = { nodo = "T", meta = "T", fermo = 0, coda = {}, presenza = 0, premi = 0, fx = 0, fy = 0, dito = 0 }
	local function posa(t, dita) local r = {}; for i = 1, 11 do r[i] = t[i] end; r[12] = dita; return r end
	local POSE = { T = posa(P.TAVOLO, 0), A = posa(P.ALZATA, .15) }; if P.STICK then POSE.V, POSE.W, POSE.S = posa(P.SOPRA, .5), posa(P.VICINA, .5), posa(P.STICK, 1) end
	local x, v, a = posa(P.TAVOLO, 0), {}, {}; for i = 1, 12 do v[i], a[i] = 0, 0 end; o.x = x
	local ultimo, piano, k, tasto = {}, {}, 0, nil      -- piano = tratti da fare; k = quanto del primo e' fatto; tasto = quello sotto il dito
	local frecce = 0; local segue, moto, da_slew, da_tasto, vx, vy, premuto, giu_tp, tp = false, 0, 99, 99, 0, 0, {}, 0, 0
	local function scrivi(n, q) q = math.floor(q * 1e5 + .5) / 1e5; metti("EQ_" .. n, q) end      -- sempre, anche se non cambia: DCS prolunga l'ultimo movimento finche' il parametro non viene riscritto (visto in DCS: -0,07 diventava -1)
	local function dove(n, t) if n == "K" then return posa(P.TASTI[t][2], -1) end; return POSE[n] end
	local function pianifica(meta, t, passo)      -- riparte sempre da posizione e velocita' di adesso
		local L, primo = nil, piano[1]; local function passa(s, n) for _, q in ipairs(s) do if q == n then return true end end end
		if primo then      -- a meta' di un tratto da -> a
			local av, ind = M.strada(primo.a, meta), M.strada(primo.da, meta); o.nodo = primo.da
			if primo.a == "K" and meta == "K" then L = { "K" }                 -- cambia tasto in volo
			elseif passa(ind, primo.a) then L = av                              -- avanti
			elseif passa(av, primo.da) then L = ind; o.nodo = primo.a           -- torna sui suoi passi
			else L = av; table.remove(L, 1) end                                 -- A, V e K si raggiungono direttamente l'uno dall'altro
		else L = M.strada(o.nodo, meta); if #L > 1 then table.remove(L, 1) end end
		piano = {}; local da, p = o.nodo, x; local passi = {}
		for i, n in ipairs(L) do local q = dove(n, t); local d = 0; for j = 1, 12 do d = max(d, abs(q[j] - p[j]) * G[j]) end; passi[i] = { da = da, a = n, q = q, T = max(.10, min(.50, .085 + .0085 * d)) * passo, p = p }; da, p = n, q end
		for i, s in ipairs(passi) do s.v = {}; local dopo = passi[i + 1]; for j = 1, 12 do local m = 0; if dopo then local s1, s2 = (s.q[j] - s.p[j]) / s.T, (dopo.q[j] - s.q[j]) / dopo.T; if s1 * s2 > 0 then m = 2 * s1 * s2 / (s1 + s2) end end; s.v[j] = m end end      -- nei passaggi non si ferma; dove cambia verso si'
		piano = passi; k = 0; for j = 1, 12 do piano[1][j] = quinta(x[j], v[j], a[j], piano[1].q[j], piano[1].v[j], piano[1].T) end; o.meta = meta
	end
	function o.tasto(arg, giu)                    -- tasto della IKB premuto o rilasciato
		if not P.TASTI[arg] then return end
		if giu then if M.FRECCE[arg] then frecce = M.CODA end; o.coda[#o.coda + 1] = { arg = arg, t = 0 }; premuto[arg] = o.coda[#o.coda]; da_tasto = 0; o.fermo = 0 elseif premuto[arg] then premuto[arg].su = true; premuto[arg] = nil end
	end
	function o.designa(giu) if not P.STICK then return end; if giu then tp = .12; o.fermo = 0 end; giu_tp = giu and 1 or 0 end      -- POINT TRACK col pod: il pollice va sul Top Push Button (Slave/Track, tesi Malycke)
	function o.passo(dt, sx, sy, nascosto)        -- sx, sy = SLEW gia' filtrato (oso.lua)
		if dt <= 0 then return end; dt = min(dt, .1); sx, sy = P.STICK and sx or 0, P.STICK and sy or 0; local n = math.sqrt(sx * sx + sy * sy)
		for f in pairs(M.FRECCE) do if premuto[f] then frecce = M.CODA end end; if frecce > 0 then frecce = frecce - dt; n, sx, sy = 0, 0, 0 end
		-- comando vero o tremolio
		if n > M.MORTA then moto = moto + dt else moto = 0 end; local prima = segue; segue = n > M.SUBITO or moto >= M.CONFERMA; if segue and not prima then da_slew = 0 end; da_slew, da_tasto = da_slew + dt, da_tasto + dt
		local vuole_tp = tp > 0 or giu_tp > 0; local c = o.coda[1]
		if segue or vuole_tp or c then o.fermo = 0 else o.fermo = o.fermo + dt end
		-- dove andare: tasti in attesa, poi stick, poi resta dov'e' fino a RIPOSO
		local meta, t = o.meta, tasto; if c then meta, t = "K", c.arg elseif (segue or vuole_tp) and (da_slew < da_tasto or da_tasto > M.INDUGIO or o.meta ~= "K") then meta = "S" elseif o.fermo >= M.RIPOSO - 1e-6 then meta = "T" end;
		if meta ~= o.meta or meta == "K" and t ~= tasto then
			if not (o.dito > .45 and tasto) then      -- prima il dito lascia il tasto
				tasto = t; local coda_ = #o.coda; pianifica(meta, t, meta == "T" and M.LENTO or coda_ > 1 and max(.35, 1 - .15 * (coda_ - 1)) or 1)
			end
		end
		-- movimento
		local r = dt
		while piano[1] and r > 0 do local s = piano[1]; local f = min(r, s.T - k); k = k + f; r = r - f; for j = 1, 12 do x[j], v[j], a[j] = valuta(s[j], k / s.T, s.T) end
			if k >= s.T - 1e-9 then o.nodo = s.a; table.remove(piano, 1); k = 0; local q = piano[1]; if q then for j = 1, 12 do q[j] = quinta(x[j], v[j], 0, q.q[j], q.v[j], q.T) end else for j = 1, 12 do x[j], v[j], a[j] = s.q[j], 0, 0 end end end end
		o.arrivata = not piano[1]; o.tratto = piano[1] and piano[1].da .. piano[1].a or o.nodo .. o.nodo
		-- dito sul tasto: scende solo quando la mano e' sopra quel tasto
		local giu = false; if c and o.arrivata and o.nodo == "K" and tasto == c.arg then giu = true; if o.dito >= 1 then c.t = c.t + dt; if c.t >= M.MINIMO and (c.su or o.coda[2] or segue or c.t > 5) then giu = false; table.remove(o.coda, 1); if premuto[c.arg] == c then premuto[c.arg] = nil end end end end
		if not c and o.dito > 0 or c and tasto ~= c.arg then giu = false end
		local lesto = max(1, min(2, .5 + .25 * #o.coda)); o.dito = giu and min(1, o.dito + dt * lesto / M.GIU) or max(0, o.dito - dt * lesto / M.SU)      -- con tanti tasti in attesa si affretta
		local e = o.dito * o.dito * (3 - 2 * o.dito); local q = tasto and P.TASTI[tasto]
		for i = 1, 8 do o[i] = x[i] end; for i = 9, 11 do o[i] = x[i] + (q and e > 0 and (q[3][i - 8] - q[2][i]) * e or 0) end
		-- il tasto scende col dito; se il corpo e' nascosto, col clic
		for arg_, w in pairs(P.TASTI) do local z = 0; if nascosto then z = premuto[arg_] and 1 or 0 elseif arg_ == tasto then z = max(0, (e - M.TOCCA) / (1 - M.TOCCA)) end; scrivi(w[1], z) end
		if not P.STICK then for i = 1, 11 do scrivi(P.PRIMO + i - 1, o[i]) end; scrivi(P.DITA, x[12]); return end
		-- forza sull'impugnatura: solo con la mano sopra, smorzata (molla critica)
		o.presenza = (o.nodo == "S" and o.arrivata and o.meta == "S") and min(1, o.presenza + dt / .12) or max(0, o.presenza - dt / .10)
		local lim = n > 1 and 1 / n or 1; local tx, ty = segue and sx * lim * o.presenza or 0, segue and sy * lim * o.presenza or 0; local m = max(1, math.ceil(dt / .01)); local h, w = dt / m, 16
		for _ = 1, m do vx = vx + (w * w * (tx - o.fx) - 2 * w * vx) * h; o.fx = o.fx + vx * h; vy = vy + (w * w * (ty - o.fy) - 2 * w * vy) * h; o.fy = o.fy + vy * h end
		if tx == 0 and abs(o.fx) < 5e-4 and abs(vx) < .01 then o.fx, vx = 0, 0 end; if ty == 0 and abs(o.fy) < 5e-4 and abs(vy) < .01 then o.fy, vy = 0, 0 end
		local fx, fy = max(-1, min(1, o.fx)), max(-1, min(1, o.fy))
		-- pollice: di norma sul Cursor Control Switch; per la designazione passa al Top Push e lo preme
		local su_ = vuole_tp and o.presenza >= 1; if su_ and o.premi >= 1 then tp = max(0, tp - dt) end; o.premi = su_ and min(1, o.premi + dt / .20) or max(0, o.premi - dt / .20)
		local w_ = min(1, o.premi / .8); w_ = w_ * w_ * (3 - 2 * w_)
		for i = 1, 11 do scrivi(P.PRIMO + i - 1, o[i] + P.DX[i] * fx + P.DY[i] * fy + P.DP[i] * w_) end; scrivi(P.DITA, x[12]); scrivi(P.FX, fx); scrivi(P.FY, fy); scrivi(P.PREMI, o.premi)
	end
	return o
end
return M
