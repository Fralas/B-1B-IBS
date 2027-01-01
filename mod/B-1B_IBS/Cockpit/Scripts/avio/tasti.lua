-- Tasti e assi per ogni comando della cabina (mod/tasti_dati.py): 11000 + argomento = tasto, 15000 + argomento = asse, 18000 = asse dell'aerofreno.
-- Il tasto muove il comando vero come farebbe il mouse: e.clic esegue la funzione, sposta la leva e la ripete alle altre cabine. I gemelli pilota/copilota sono un tasto solo: vale il posto occupato.
local M = { TASTO = 11000, ASSE = 15000, FINE = 18000 }
M.ATTESA, M.RITMO, M.SVELTO, M.MASSIMO = .4, 10, 1.5, 60      -- tenendo premuto: secondi prima di ripetere, scatti al secondo, secondi prima di accelerare, scatti al secondo a pieno (scelta nostra)
M.CORSA = 2.5                                                 -- secondi da un capo all'altro di una manopola continua tenuta premuta
-- Fuori da 3000-3999 DCS consegna il valore impacchettato col numero del dispositivo (1): 1,25 + valore / 8. Misurato con tasti veri il 01/01/2027: 0 -> 1,25; 1 -> 1,375; 2 -> 1,5; 10 -> 2,5; 12 -> 2,75. Gli assi, -1..1, fanno 1,125-1,375
M.RIPOSO, M.OTTAVO = 1.25, .125
function M.vero(v) return (v - M.RIPOSO) / M.OTTAVO end
local floor, abs, min, max = math.floor, math.abs, math.min, math.max

function M.asse(v) return max(-1, min(1, v)) end

-- e = { clic = function(comando, valore), valore = function(comando), posto = function(), leggi = { baro, prua, rotta, canale }, aerofreno = function(x), tondo = { prua, rotta } = portano il valore al grado intero prima di una posizione esatta }
function M.collega(e, dati)
	local t = { tenuti = {}, coda = {}, assi = {} }
	local function mio(q) return e.posto() == 1 and q.c[2] or q.c[1] end
	local function arrotonda(x) return floor(x * 1e5 + .5) / 1e5 end
	local function manda(c, v) v = arrotonda(v); if abs((e.valore(c) or 0) - v) > 1e-6 then e.clic(c, v) end end
	local function vicina(q, c) local v, k, d = e.valore(c) or 0, 1, 1e9; for i, p in ipairs(q.p) do if abs(p - v) < d - 1e-9 then k, d = i, abs(p - v) end end; return k end
	local function passo_scatti(q, c, d) manda(c, q.p[max(1, min(#q.p, vicina(q, c) + d))]) end
	local function continua(q, c, d) manda(c, max(0, min(1, (e.valore(c) or 0) + d))) end
	local function gira(q, c, n) if n ~= 0 then local k = t.coda[c] or { n = 0, q = q }; t.coda[c] = k; k.n = k.n + n end end      -- smaltita da passo(): mai oltre mezzo giro alla volta, o la manopola tornerebbe indietro
	local function mossa(q, c, d) if q.t == "giro" then gira(q, c, d) elseif q.t == "cont" then continua(q, c, d * q.s) else passo_scatti(q, c, d) end end
	local function verso(q, c, p) if e.tondo and e.tondo[q.che] then e.tondo[q.che]() end; local ora = e.leggi[q.che](); local d = floor(p - ora + .5); if q.corsa == 360 then d = (d + 180) % 360 - 180 end; t.coda[c] = nil; gira(q, c, d) end

	local function tasto(q, k, v)
		if v < .5 then      -- rilasciato: vale per il comando premuto, anche se nel frattempo si e' cambiato posto
			local h = t.tenuti[k]; t.tenuti[k] = nil; if h and h.torna then e.clic(h.c, 0) end; return
		end
		local c, op = mio(q), floor(v + .5); local prima = t.tenuti[k]; t.tenuti[k] = nil; if prima and prima.torna then e.clic(prima.c, 0) end
		if op >= 10 then local p = q.p and q.p[op - 9]; if p then if q.t == "giro" then verso(q, c, p) else manda(c, p) end end; return end
		if op == 3 then if q.t == "giro" then t.coda[c] = nil; e.clic(c, 2) elseif q.t == "scatti" then manda(c, q.p[vicina(q, c) == 1 and #q.p or 1]) end; return end
		local d = op == 2 and -1 or 1
		if q.t == "tasto" or q.t == "molla" then t.tenuti[k] = { c = c, torna = true }; e.clic(c, d); return end
		mossa(q, c, d); if q.t ~= "scatti" or q.ripeti then t.tenuti[k] = { c = c, q = q, d = d, t = 0, r = 0 } end
	end
	local function asse(q, k, v)
		local x, c = M.asse(v), mio(q); local a = t.assi[k] or {}; t.assi[k] = a
		if q.t == "giro" then      -- gira insieme all'asse: il primo valore e' solo il punto di partenza, cosi' entrando in cabina non cambia niente
			local n = floor((x + 1) / 2 * q.corsa + .5); if a.n and a.c == c then gira(q, c, n - a.n) end; a.n, a.c = n, c
		elseif q.t == "molla" then local s = x > .5 and 1 or x < -.5 and -1 or 0; if s ~= (a.s or 0) then a.s = s; if s == 0 then e.clic(a.c or c, 0) else a.c = c; e.clic(c, s) end end
		elseif q.t == "scatti" then local i = floor((x + 1) / 2 * (#q.p - 1) + .5) + 1; if i ~= a.i or a.c ~= c then a.i, a.c = i, c; manda(c, q.p[i]) end
		elseif q.t == "cont" then local p = (x + 1) / 2; if not a.p or a.c ~= c or abs(p - a.p) > .004 or p ~= a.p and (p == 0 or p == 1) then a.p, a.c = p, c; manda(c, p) end end
	end
	function t.mio(k) return k > M.TASTO and k <= M.FINE and (k == M.FINE or dati[k > M.ASSE and k - M.ASSE or k - M.TASTO] ~= nil) end
	function t.numeri() local l = { M.FINE }; for k in pairs(dati) do l[#l + 1] = M.TASTO + k; l[#l + 1] = M.ASSE + k end; return l end
	function t.comando(k, v)      -- v come arriva da DCS
		v = M.vero(v)
		if k == M.FINE then e.aerofreno((M.asse(v) + 1) / 2) elseif k > M.ASSE then asse(dati[k - M.ASSE], k, v) else tasto(dati[k - M.TASTO], k, v) end
	end
	function t.passo(dt)
		for _, h in pairs(t.tenuti) do if h.q then h.t = h.t + dt
			if h.t > M.ATTESA then local s = h.t - M.ATTESA
				if h.q.t == "cont" and h.q.s >= .05 then continua(h.q, h.c, h.d * dt / M.CORSA)
				else local vel = h.q.t == "scatti" and 5 or M.RITMO + (M.MASSIMO - M.RITMO) * max(0, min(1, (s - M.SVELTO) / 1.5)); h.r = h.r + vel * dt; local n = floor(h.r + 1e-6); h.r = h.r - n; if n > 0 then mossa(h.q, h.c, h.d * n) end end
			end end end
		for c, k in pairs(t.coda) do
			local lim = k.q.s / 2 - 1; local n = max(-lim, min(lim, k.n)); k.n = k.n - n; if k.n == 0 then t.coda[c] = nil end
			local v = e.valore(c) or 0; if v > 1 then v = 0 end; e.clic(c, arrotonda((v + n / k.q.s) % 1))
		end
	end
	return t
end
return M
