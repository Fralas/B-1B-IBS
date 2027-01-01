-- Lavagne: pennarello sui finestrini laterali dei piloti e sulle finestrelle di DSO e OSO, penna sui loro notepad. Richiesta dell'utente, 31/12/2026: funzione nostra, non esiste nell'aereo vero.
-- Clic sul vetro o sul foglio (o tasto): si apre la lavagna semitrasparente fissa sullo schermo, dal lato opposto al punto cliccato, cosi' quel punto resta libero: un altro clic li' la chiude. Il disegno compare subito anche sul vetro.
-- Il mouse lo legge fm/mouse.h. Sei superfici indipendenti; si passano alle altre cabine (collegamento.lua) a tratto finito. La lavagna aperta resta di chi la apre.
-- Ogni tratto e' una spezzata; le pagine hanno N linee da K punti per superficie, comandate da parametri. Finito lo spazio si legge FULL: niente sparisce da solo.
-- Solo logica (niente DCS): banco mod/prove/collaudo_lavagna.lua. Misure delle superfici in pollici, della lavagna in mezze altezze di schermo.
local M = { N = 56, K = 10, CLIC = 4700, ARG = 2619, BY = .07, TASTI = { 10261, 10262, 10263, 10264 } }
-- w, h = zona disegnabile; r = raggio degli angoli; oy = spostamento dal centro dei connettori; sp = larghezza del tratto; s = grandezza sulla lavagna; lato = dove si apre dal tasto (1 destra); posti; verso = -1: parete destra, DCS ne disegna le x al contrario (visto in DCS) e la pagina lo compensa
M.SUP = {
	{ nome = "LEFT WINDOW", w = 17.4, h = 11.4, r = .6, oy = 0, sp = .11, s = .0862, lato = 1, posti = { [0] = true, true }, forma = 1 },
	{ nome = "RIGHT WINDOW", verso = -1, w = 17.4, h = 11.4, r = .6, oy = 0, sp = .11, s = .0862, lato = -1, posti = { [0] = true, true }, forma = 1 },
	{ nome = "DSO WINDOW", w = 5.2, h = 7.2, r = 2.2, oy = 0, sp = .07, s = .196, lato = 1, posti = { [2] = true }, forma = 2 },
	{ nome = "DSO NOTEPAD", w = 3.344, h = 5.104, r = .1, oy = -.176, sp = .031, s = .275, lato = 1, posti = { [2] = true }, forma = 3, carta = true },
	{ nome = "OSO WINDOW", verso = -1, w = 5.2, h = 7.2, r = 2.2, oy = 0, sp = .07, s = .196, lato = -1, posti = { [3] = true }, forma = 2 },
	{ nome = "OSO NOTEPAD", w = 3.344, h = 5.104, r = .1, oy = -.176, sp = .031, s = .275, lato = -1, posti = { [3] = true }, forma = 3, carta = true },
}
M.COL = { vetro = { "nero", "rosso", "blu", "bianco" }, carta = { "p_nero", "p_rosso", "p_blu", "p_verde" } }
M.PULS = { "C1", "C2", "C3", "C4", "ERASE", "UNDO", "CLEAR", "CLOSE" }; M.BW, M.BH, M.ARIA, M.OMBRA, M.PH = .134, .97, .04, .06, .10      -- grafica B scelta dall'utente (31/12/2026): barra di icone a sinistra del foglio. Immagini: strumenti/lavagna_tex.py, stesse misure
M.GOMMA = .035
function M.scala(asp) return math.min(1, (asp - .04) / 1.72) end      -- schermi stretti: tutto piu' piccolo
function M.base(q) local h = math.max(q.h * q.s, M.BH) / 2 + .02; return (q.w * q.s + M.ARIA + M.BW) / 2 + .02, h, -h end      -- mezza larghezza, bordo alto, bordo basso
function M.x_foglio() return (M.ARIA + M.BW) / 2 end; function M.x_barra(q) return -(q.w * q.s + M.ARIA) / 2 end      -- centri, dal centro di tutto
function M.y_puls(n) return M.BH / 2 - (n < 5 and .074 + (n - 1) * .102 or .526 + (n - 5) * .114) end
function M.dentro(q, x, y) local a, b = q.w / 2 - math.abs(x), q.h / 2 - math.abs(y); if a < 0 or b < 0 then return false end; if a >= q.r or b >= q.r then return true end; return (q.r - a) ^ 2 + (q.r - b) ^ 2 <= q.r ^ 2 end
-- toglie i punti inutili: resta entro tol dalla linea disegnata. p = { x1, y1, x2, y2 ... }
function M.sfoltisci(p, tol)
	local n = #p / 2; if n < 3 then return p end; local tieni = { [1] = true, [n] = true }; local pila = { { 1, n } }
	while #pila > 0 do local q = table.remove(pila); local a, b = q[1], q[2]; local ax, ay = p[2 * a - 1], p[2 * a]; local dx, dy = p[2 * b - 1] - ax, p[2 * b] - ay; local l2, m, d = dx * dx + dy * dy, nil, tol * tol
		for i = a + 1, b - 1 do local x, y = p[2 * i - 1] - ax, p[2 * i] - ay; local t = l2 > 0 and math.max(0, math.min(1, (x * dx + y * dy) / l2)) or 0; local e = (x - t * dx) ^ 2 + (y - t * dy) ^ 2; if e > d then m, d = i, e end end
		if m then tieni[m] = true; pila[#pila + 1] = { a, m }; pila[#pila + 1] = { m, b } end end
	local r = {}; for i = 1, n do if tieni[i] then r[#r + 1] = p[2 * i - 1]; r[#r + 1] = p[2 * i] end end; return r
end
-- testo compatto per il multicrew: colore, poi due lettere per coordinata; "." fra i tratti
local ALF = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_-"; local COD, DEC = {}, {}; for i = 1, 64 do COD[i - 1] = ALF:sub(i, i); DEC[ALF:sub(i, i)] = i - 1 end
function M.scrivi(q, l) local r = {}
	local function due(v, m) local k = math.max(0, math.min(4095, math.floor((v / m + .5) * 4095 + .5))); return COD[math.floor(k / 64)] .. COD[k % 64] end
	for _, t in ipairs(l) do local s = { tostring(t.c) }; for i = 1, #t.p, 2 do s[#s + 1] = due(t.p[i], q.w); s[#s + 1] = due(t.p[i + 1], q.h) end; r[#r + 1] = table.concat(s) end; return table.concat(r, ".") end
function M.leggi(q, s) local l = {}
	for c, x in (s or ""):gmatch "([1-4])([%w_%-]+)" do local p, bene = {}, #x % 4 == 0; if bene then for i = 1, #x, 4 do for j, m in ipairs { q.w, q.h } do local k = i + (j - 1) * 2; p[#p + 1] = ((DEC[x:sub(k, k)] * 64 + DEC[x:sub(k + 1, k + 1)]) / 4095 - .5) * m end end; l[#l + 1] = { c = tonumber(c), p = p } end end; return l end
function M.linee(t) return math.max(1, math.ceil((#t.p / 2 - 1) / (M.K - 1))) end

-- e = { metti(nome, valore), mouse() -> x, y, giu, larghezza, altezza | niente, aspetto, posto() -> 0-3, copri(si) toglie gli altri comandi al mouse, tocca(gruppo), luce() -> giorno, retro (0-1) }
function M.nuova(e)
	local o = { gruppi = {}, azioni = {}, col = 1, bx = 0, e = e }; local S = {}; o.S = S; local k = M.scala(e.aspetto); o.k = k
	local detti = {}; local function metti(n, v) if detti[n] ~= v then detti[n] = v; e.metti(n, v) end end
	local function linea(pre, i, t, da, g)       -- scrive una linea: i punti che avanzano stanno in fila, vicinissimi all'ultimo
		pre = pre .. i .. "_"; if not t then return metti(pre .. "C", 0) end
		local p, n = t.p, #t.p / 2; local x, y
		for j = 1, M.K do local h = da + j - 1; if h <= n then x, y = p[2 * h - 1], p[2 * h] else x = x + .004 end; metti(pre .. "X" .. j, x * g); metti(pre .. "Y" .. j, y * g) end; metti(pre .. "C", t.c)
	end
	local function usate(s) local n = 0; for _, t in ipairs(s.l) do n = n + M.linee(t) end; return n end
	local function mostra(i)
		local s = S[i]; local n = 0; local mia = o.aperta == i;
		for _, t in ipairs(s.l) do for a = 1, M.linee(t) do n = n + 1; if n <= M.N then local da = (a - 1) * (M.K - 1) + 1; linea("LV" .. i .. "_", n, t, da, 1); if mia then linea("LV0_", n, t, da, s.q.s) end end end end
		for j = n + 1, M.N do linea("LV" .. i .. "_", j); if mia then linea("LV0_", j) end end
		if mia then metti("LV_PIENA", n >= M.N and 1 or 0) end
	end
	local function salva(i) local s = S[i]; s.t.s = M.scrivi(s.q, s.l); if e.tocca then e.tocca(s.n) end end
	for i, q in ipairs(M.SUP) do
		local s = { q = q, l = {}, t = { s = "" }, n = "LAV" .. i }; S[i] = s
		o.gruppi[i] = { n = s.n, t = s.t, fuori = "", svelto = false, dopo = function() s.l, s.tolti = M.leggi(q, s.t.s), nil; if o.aperta == i then o.tratto = nil end; mostra(i) end }
	end
	local coperto = false; local function copri(si) if si ~= coperto then coperto = si; if e.copri then e.copri(si) end end end
	local function fine() if not o.tratto then return end; local s = S[o.aperta]; o.tratto.p = M.sfoltisci(o.tratto.p, .0022 / s.q.s); o.tratto = nil; mostra(o.aperta); salva(o.aperta) end
	local function colore(c) o.col = c; metti("LV_COL", c) end
	function o.chiudi() if not o.aperta then return end; fine(); if o.cancellato then o.cancellato = nil; salva(o.aperta) end; o.aperta = nil; metti("LV_ON", 0); copri(false) end
	function o.apri(i, x)      -- x = punto cliccato, da -aspetto a +aspetto
		o.chiudi(); local q = S[i].q; local hb = M.base(q) * k; local lato = q.lato; if x then lato = x <= 0 and 1 or -1 end
		o.aperta, o.posto = i, e.posto and e.posto(); o.bx = lato * (e.aspetto - hb - .02); o.giu = true      -- il clic che apre non disegna
		metti("LV_X", o.bx); metti("LV_FORMA", q.forma); metti("LV_SUP", i); metti("LV_CARTA", q.carta and 1 or 0); metti("LV_COL", o.col); metti("LV_PX", 9); metti("LV_SOPRA", 0); metti("LV_ON", 1); mostra(i)
	end
	local function mouse() local x, y, g, w, h, vista = e.mouse(); if not x then return end; local a = w / h; return (2 * x - 1) * a, 1 - 2 * y, g, vista end
	local function sotto(x, y) local q = S[o.aperta].q; local hb, su, giu = M.base(q); local bx, by = (x - o.bx) / k, (y - M.BY) / k; return math.abs(bx) <= hb and by <= su and by >= giu, bx - M.x_foglio(), by, bx - M.x_barra(q) end      -- sul pannello?
	function o.scambia(i, clic)
		local x, y; if clic then x, y = mouse(); if x and o.aperta and sotto(x, y) then return end end      -- il clic era per la lavagna
		if o.aperta == i then o.chiudi() else o.apri(i, x) end
	end
	local PUL = { ERASE = function() colore(5) end, CLOSE = function() o.chiudi() end,
		UNDO = function() local s = S[o.aperta]; if #s.l == 0 and s.tolti then s.l, s.tolti = s.tolti, nil; mostra(o.aperta); salva(o.aperta) elseif table.remove(s.l) then mostra(o.aperta); salva(o.aperta) end end,
		CLEAR = function() local s = S[o.aperta]; if #s.l > 0 then s.tolti, s.l = s.l, {}; mostra(o.aperta); salva(o.aperta) end end }
	for c = 1, 4 do PUL["C" .. c] = function() colore(c) end end
	local function gomma(x, y)      -- toglie i punti sotto la gomma; un tratto tagliato in mezzo diventa due
		local s = S[o.aperta]; local r2, l, tocco = (M.GOMMA / s.q.s) ^ 2, {}, false; local passo = M.GOMMA / s.q.s * .6
		for _, t in ipairs(s.l) do
			local p, vicino = t.p, false
			for i = 1, #p, 2 do local x0, y0, x1, y1 = p[i], p[i + 1], p[i + 2] or p[i], p[i + 3] or p[i + 1]; local dx, dy = x1 - x0, y1 - y0; local l2 = dx * dx + dy * dy; local u = l2 > 0 and math.max(0, math.min(1, ((x - x0) * dx + (y - y0) * dy) / l2)) or 0; if (x0 + u * dx - x) ^ 2 + (y0 + u * dy - y) ^ 2 < r2 then vicino = true; break end end
			if not vicino then l[#l + 1] = t else tocco = true; local pezzo = {}
				local function chiudi() if #pezzo >= 4 then l[#l + 1] = { c = t.c, p = M.sfoltisci(pezzo, .0022 / s.q.s) } end; pezzo = {} end
				local function punto(a, b) if (a - x) ^ 2 + (b - y) ^ 2 < r2 then chiudi() else pezzo[#pezzo + 1] = a; pezzo[#pezzo + 1] = b end end
				punto(p[1], p[2]); for i = 3, #p, 2 do local x0, y0, x1, y1 = p[i - 2], p[i - 1], p[i], p[i + 1]; local n = math.max(1, math.ceil(math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) / passo)); for j = 1, n do punto(x0 + (x1 - x0) * j / n, y0 + (y1 - y0) * j / n) end end; chiudi() end
		end
		if tocco then s.l = l; if usate(s) > M.N then while usate(s) > M.N do table.remove(s.l) end end; o.cancellato = true; mostra(o.aperta) end
	end
	local function penna(x, y)
		local s = S[o.aperta]; local t = o.tratto; local min = .004 / s.q.s
		if not t then if usate(s) >= M.N then return end; s.tolti = nil; t = { c = o.col, p = { x, y } }; o.tratto, o.fermi = t, 0; s.l[#s.l + 1] = t; return mostra(o.aperta) end
		local p = t.p; if (x - p[#p - 1]) ^ 2 + (y - p[#p]) ^ 2 < min * min then return end; p[#p + 1] = x; p[#p + 1] = y
		if #p / 2 - o.fermi > 24 then      -- la parte gia' disegnata si sfoltisce a pezzi, cosi' un tratto lungo non riempie la lavagna
			local a, b = {}, {}; for i = 1, #p do if i <= o.fermi * 2 then a[#a + 1] = p[i] else b[#b + 1] = p[i] end end; for _, v in ipairs(M.sfoltisci(b, .0022 / s.q.s)) do a[#a + 1] = v end; t.p = a; o.fermi = #a / 2 end
		if usate(s) > M.N then t.p[#t.p] = nil; t.p[#t.p] = nil; o.pieno = true; return fine() end; mostra(o.aperta)
	end
	function o.passo()
		if e.luce then local g, r, f = e.luce(); f = f or r; local function l(n, v) metti("LV_" .. n, math.floor(v * 1000 + .5) / 1000) end; local g2 = g * g      -- giorno, luci dei posti dietro, luci davanti (0-1)
			-- superfici in cabina: al buio DCS schiarisce tutto circa 8 volte (ricavato dalle foto: al 10% il bianco usciva quasi pieno), quindi di notte servono valori piccolissimi. STIME: .004 al buio, piu' quanto accendono le luci
			l("LUCE_A", math.max(g2, .004 + .06 * f)); l("LUCE_V", math.max(g2, .004 + .06 * r)); l("LUCE_P", math.max(.92 * g2, .004 + .12 * r))
			local q = math.max(g, (o.aperta or 1) < 3 and f or r); l("LUCE_S", .4 + .6 * q); l("BUIO", .6 * (1 - q)) end      -- lavagna sullo schermo: li' l'esposizione non conta
		if not o.aperta then return end; if e.posto and e.posto() ~= o.posto then return o.chiudi() end
		local x, y, giu, vista = mouse(); if vista then return o.chiudi() end      -- F2-F12: si va fuori, dove la lavagna non si vede ma il mouse disegnerebbe
		if not x then fine(); copri(false); metti("LV_PX", 9); metti("LV_SOPRA", 0); o.giu = true; return end      -- DCS non e' in primo piano
		local su, bx, by, bb = sotto(x, y); copri(su or o.tratto ~= nil); local s = S[o.aperta]; local q = s.q; local sx, sy = bx / q.s, by / q.s; local area = su and M.dentro(q, sx, sy)
		metti("LV_PX", area and bx or 9); metti("LV_PY", area and by or 9); local n = 0; if su and math.abs(bb) <= M.BW / 2 then for j = 1, #M.PULS do if math.abs(by - M.y_puls(j)) <= .051 then n = j end end end; metti("LV_SOPRA", o.tratto and 0 or n)
		local premuto = giu and not o.giu; o.giu = giu; if not giu then o.lavora, o.pieno = false, nil; fine(); if o.cancellato then o.cancellato = nil; salva(o.aperta) end; return end
		if premuto then o.lavora = area; if n > 0 then PUL[M.PULS[n]]() return end end
		if not o.lavora or o.pieno then return end; if not area then return fine() end; if o.col == 5 then gomma(sx, sy) else penna(sx, sy) end
	end
	-- comandi: clic sulle superfici e tasti. I tasti "proprio finestrino" e "proprio notepad" sono di DSO e OSO
	for i = 1, #M.SUP do o.azioni[M.CLIC + i] = function(v) if v > .5 then o.scambia(i, true) end end end
	local function tasto(n, f) o.azioni[M.TASTI[n]] = function(v) if v > .5 then local i = f(e.posto and e.posto() or 0); if i then o.scambia(i) end end end end
	tasto(1, function(p) return p < 2 and 1 or nil end); tasto(2, function(p) return p < 2 and 2 or nil end); tasto(3, function(p) return ({ [0] = 1, 2, 3, 5 })[p] end); tasto(4, function(p) return ({ [2] = 4, [3] = 6 })[p] end)
	function o.avvia()      -- valori iniziali di tutti i parametri: le pagine non devono trovarne di vuoti
		detti = {}; for i = 0, #S do for n = 1, M.N do local p = "LV" .. i .. "_" .. n .. "_"; metti(p .. "C", 0); for j = 1, M.K do metti(p .. "X" .. j, 0); metti(p .. "Y" .. j, 0) end end end
		for _, n in ipairs { "ON", "X", "FORMA", "CARTA", "PIENA", "PY", "SOPRA", "BUIO" } do metti("LV_" .. n, 0) end; metti("LV_PX", 9); metti("LV_SUP", 0); metti("LV_COL", o.col); for _, n in ipairs { "A", "V", "P", "S" } do metti("LV_LUCE_" .. n, 1) end; for i = 1, #S do mostra(i) end; if o.aperta then local a = o.aperta; o.aperta = nil; o.apri(a) end
	end
	return o
end
return M
