-- Corpi dell'equipaggio (modello: blender/equipaggio_*.py, argomenti in dcs/edm_equipaggio/CONTRATTO.md): visibilita' secondo il posto occupato, respiro, sguardo autonomo dei posti vuoti, mani di DSO e OSO, mano sinistra che muove visiera e maschera.
-- La testa del giocatore non si muove per ora: da un dispositivo di cabina lo sguardo non si legge.
local M = {}
local BASE = { 2300, 2320, 2340, 2360 }      -- pilota, copilota, DSO, OSO: stesso ordine dei posti
-- Gesti della mano sinistra (blender/gesti, blender/equipaggio_16_gesti.py), argomenti 2440 + 4 (posto - 1): +0 visiera, +1 maschera, +2 dita, +3 mano sulla manetta (davanti).
-- g = 0 e 1: mano al suo posto. Visiera 0 -> 1 la abbassa, 1 -> 0 la alza; maschera 0 -> 1 la stacca, 1 -> 0 la rimette. A, B = inizio e fine del contatto: gli stessi numeri di TEMPI in blender/gesti/gesti.py
M.GESTI = { { T = 2.3, A = .37, B = .63 }, { T = 3.6, A = .30, B = .70 }, { T = 2.6, A = .38, B = .64 } }      -- 3 = visore notturno, solo davanti (blender/gesti/nvg.py)
M.SCAMBIO = 2.6      -- secondi per montare o smontare il visore notturno: la mano sale alla fronte, tiene, torna
function M.sale(s) return s < .42 and s / .42 or s > .58 and (1 - s) / .42 or 1 end
local function rampa(a, b, x) x = math.max(0, math.min(1, (x - a) / (b - a))); return x * x * x * (10 - 15 * x + 6 * x * x) end
function M.corsa(j, g) local q = M.GESTI[j]; return rampa(q.A, q.B, g) end      -- posizione di visiera (j = 1) o maschera (2)
function M.tratto(j, g) local q = M.GESTI[j]; return g < q.A and g / q.A or g > q.B and (1 - g) / (1 - q.B) or 1 end      -- 0 mano al suo posto, 1 mano in presa
function M.dita(j, g)
	local q = M.GESTI[j]; local u = M.tratto(j, g); local k = .5 * rampa(0, .40, u) + .5 * rampa(.72, 1, u); if j == 1 then return k end
	if g > q.B then return -math.min(k, .78) end; if k > .75 then k = k - .22 * rampa(.55 * q.A + .45 * q.B, q.B, g) end; return -k      -- la maschera si appende e la mano si apre
end
function M.collega(metti, indice, manetta)      -- indice() = posto del giocatore, da 0; nil se DCS non lo dice; manetta() = leva 1, 0..1
	-- visiera di ogni posto: 0 alzata (all'inizio), 1 abbassata
	local c = { visibile = true, t = 0, visiera = { 0, 0, 0, 0 }, maschera = { 0, 0, 0, 0 } }; local vis = { 0, 0, 0, 0 }; local caso = 7919
	local gesti = { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }; c.gesti = gesti      -- per posto: visiera, maschera, visore notturno
	-- visore notturno (avio/nvg.lua), argomenti 2626 + 4 (posto - 1): +0 montato, +1 cerniera (0 alzato, 1 davanti agli occhi), +2 luce degli oculari, +3 gesto della mano. m, giu = voluti; mont, sc = montato davvero, scambio in corso 0..1
	local nv = { m = { 0, 0, 0, 0 }, giu = { 0, 0, 0, 0 }, luce = { 0, 0, 0, 0 }, mont = { 0, 0, 0, 0 }, sc = { 0, 0, 0, 0 } }; c.nvg = nv
	function c.montato(i) return nv.mont[i] == 1 end
	function c.davanti(i) return nv.mont[i] == 1 and M.corsa(3, gesti[i][3]) or 0 end
	local function a_meta(g) return g > 0 and g < 1 end
	local function rnd() caso = (caso * 16807) % 2147483647; return caso / 2147483647 end      -- serie propria, uguale per tutti
	local P = {}; for i, b in ipairs(BASE) do P[i] = { b = b, y = 0, p = 0, my = 0, mp = 0, pausa = i * .7, tasto = 99, pan = 99 } end
	local function scrivi(a, v) metti("EQ_" .. a, v) end
	function c.tasto(i) if P[i] then P[i].tasto = 0 end end      -- tasto premuto alla postazione i (3 DSO, 4 OSO)
	function c.pannello(i) if P[i] then P[i].pan = 0 end end
	c.in_piedi = false      -- il giocatore si e' alzato (avio/cammina.lua): il suo sedile resta vuoto
	function c.lente(i) return vis[i] or 0 end      -- quanto e' scesa la visiera: aspetto.lua toglie gli occhiali
	function c.alterna() c.visibile = not c.visibile end
	function c.nascosto(i) return i == (indice() or 0) + 1 and not c.visibile end
	function c.muovi_visiera() local i = (indice() or 0) + 1; if c.visiera[i] and (nv.m[i] == 1 or nv.mont[i] == 1) then if c.avviso then c.avviso() end; return end; if c.visiera[i] then c.visiera[i] = 1 - c.visiera[i] end end      -- solo quella del posto occupato; col visore notturno montato la visiera non c'e'
	-- maschera dell'ossigeno di ogni posto: 0 indossata (all'inizio), 1 sganciata a destra e appesa a sinistra (argomenti 2390-2393). Solo aspetto: ossigeno e radio non cambiano. i = posto 1-4; senza, quello occupato
	local masc = { 0, 0, 0, 0 }
	function c.muovi_maschera(i) i = i or (indice() or 0) + 1; if c.maschera[i] then c.maschera[i] = 1 - c.maschera[i] end end
	function c.passo(dt)
		c.t = c.t + dt; local mio = c.tutti and 0 or (indice() or 0) + 1      -- c.tutti: anche la propria testa si vede (solo per le foto di prova)
		for i, q in ipairs(P) do
			local io_ = i == mio
			scrivi(q.b + 2, io_ and (c.in_piedi or not c.visibile) and 1 or 0); scrivi(q.b + 3, io_ and 1 or 0)      -- la propria testa non si vede mai: si vedrebbe l'interno del casco
			if nv.m[i] == 1 or nv.mont[i] == 1 then c.visiera[i] = 0 end
			local G, voglio = gesti[i], { c.visiera[i], c.maschera[i], nv.mont[i] == 1 and nv.m[i] == 1 and nv.giu[i] or 0 }; local j = nv.sc[i] > 0 and 4 or a_meta(G[1]) and 1 or a_meta(G[2]) and 2 or a_meta(G[3]) and 3 or G[1] ~= voglio[1] and 1 or G[2] ~= voglio[2] and 2 or G[3] ~= voglio[3] and 3 or nv.mont[i] ~= nv.m[i] and 4 or nil      -- un gesto alla volta: l'altro aspetta che la mano sia tornata
			if j == 4 then local s = nv.sc[i] + dt / M.SCAMBIO; if s >= .5 and nv.sc[i] < .5 then nv.mont[i] = nv.m[i] end; nv.sc[i] = s < 1 and s or 0; if s >= 1 then j = nil end end      -- a meta' strada, con la mano alla fronte, un pezzo prende il posto dell'altro
			if j and j < 4 then local d = dt / M.GESTI[j].T; G[j] = G[j] + math.max(-d, math.min(d, voglio[j] - G[j])) end
			local su = j == 4 and M.sale(nv.sc[i]) or 0; local via = j == 4 and rampa(.05, .45, su) or j and rampa(.05, .45, M.tratto(j, G[j])) or 0; local n = 2436 + 4 * i      -- via: quanto la mano ha lasciato manetta o pannello
			scrivi(n, G[1]); scrivi(n + 1, G[2]); scrivi(n + 2, j and j < 3 and M.dita(j, G[j]) or 0); if i <= 2 then local b = 2622 + 4 * i; scrivi(b, nv.mont[i]); scrivi(b + 1, c.davanti(i)); scrivi(b + 2, c.davanti(i) >= .98 and nv.luce[i] or 0); scrivi(b + 3, j == 4 and M.GESTI[3].A * su or G[3]) end; if i <= 2 then scrivi(n + 3, math.max(0, math.min(1, manetta and manetta() or 0)) * (1 - via)) end
			vis[i] = M.corsa(1, G[1]); scrivi(q.b + 5, vis[i]); if io_ then metti("VISIERA", vis[i] > 0 and 1 or 0); metti("VISIERA_SU", (1 - vis[i]) * 3) end      -- VISIERA: lente davanti agli occhi, che scende (pag_visiera.lua)
			masc[i] = M.corsa(2, G[2]); scrivi(2389 + i, masc[i])
			scrivi(q.b + 4, .5 - .5 * math.cos(2 * math.pi * (c.t / 4.3 + i * .23)))
			if io_ then q.my, q.mp = 0, 0
			else
				q.pausa = q.pausa - dt
				if q.pausa <= 0 then q.pausa = 2 + 4 * rnd(); local av = i <= 2; q.my = (rnd() * 2 - 1) * (av and .30 or .16); q.mp = av and -.18 + .24 * rnd() or -.16 + .16 * rnd() end
				if j then q.my, q.mp = 0, 0 end      -- col gesto in corso la testa guarda avanti: la mano arriva dov'e' il viso
				if masc[i] > 0 then q.my = math.max(q.my, -.05) end      -- a sinistra e in basso il tubo appeso entrerebbe nel petto
			end
			local k = math.min(1, dt * (j and not io_ and 7 or 3.5)); q.y = q.y + (q.my - q.y) * k; q.p = q.p + (q.mp - q.p) * k
			scrivi(q.b, q.y); scrivi(q.b + 1, q.p)
			if i >= 3 then
				q.tasto, q.pan = q.tasto + dt, q.pan + dt; local a = q.a or 0; a = a + math.max(-dt / .4, math.min(dt / .4, (q.tasto < 3 and 1 or 0) - a)); q.a = a
				local s = q.s or 0; s = s + math.max(-dt / .5, math.min(dt / .5, (q.pan < 2 and 1 or 0) - s)); q.s = s
				scrivi(q.b + 6, s * (1 - via))      -- le mani destre di DSO e OSO le muove mano.lua
			end
		end
	end
	return c
end
return M
