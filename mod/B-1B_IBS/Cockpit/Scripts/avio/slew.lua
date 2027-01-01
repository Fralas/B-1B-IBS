-- Comando di spostamento (HOTAS SLEW) di pod e cursore: rampa per i tasti, zona morta e curva per gli assi. Nessuna dipendenza da DCS. Valori: scelta nostra.
local L = { MORTA = .10, LINEARE = .30, PIENO = 1.4 }      -- a fondo corsa l'asse va piu' veloce dei tasti
L.PARTENZA, L.SALITA, L.DISCESA, L.TAU = .12, 1 / .8, 1 / .15, .06      -- quota di velocita' al primo istante, al secondo; TAU = ritardo dell'asse, leviga i gradini del convertitore
function L.asse(v)                              -- -1..1 del dispositivo -> velocita'
	local a = math.min(math.abs(v), 1); if a <= L.MORTA then return 0 end; a = (a - L.MORTA) / (1 - L.MORTA); a = (L.LINEARE * a + (1 - L.LINEARE) * a ^ 3) * L.PIENO; return v < 0 and -a or a
end
function L.nuova()
	local r = { x = 0, y = 0 }; local k, dx, dy, ax, ay = 0, 0, 0, 0, 0      -- k = velocita' dei tasti 0..1, dx dy = direzione tenuta
	function r.passo(dt, tx, ty, vx, vy)          -- tasti -1/0/1, assi gia' passati da L.asse; restituisce la velocita' nei due versi
		if tx ~= 0 or ty ~= 0 then local n = math.sqrt(tx * tx + ty * ty); tx, ty = tx / n, ty / n
			if k > 0 and tx * dx + ty * dy < -.5 then k = 0 end      -- inversione: riparte piano
			local c = k > 0 and 1 - math.exp(-dt / .08) or 1; dx, dy = dx + (tx - dx) * c, dy + (ty - dy) * c; k = k == 0 and L.PARTENZA or math.min(1, k + L.SALITA * dt)
		else k = math.max(0, k - L.DISCESA * dt); if k < 1e-6 then k = 0 end end
		local c = 1 - math.exp(-dt / L.TAU); ax, ay = ax + (vx - ax) * c, ay + (vy - ay) * c; if vx == 0 and math.abs(ax) < .004 then ax = 0 end; if vy == 0 and math.abs(ay) < .004 then ay = 0 end
		r.x, r.y = k * dx + ax, k * dy + ay; return r.x, r.y
	end
	return r
end
-- Assi legati a un dispositivo della cabina: DCS non dice dove sta il riposo, e il valore non e' quello atteso. Letture vere a levetta appena sfiorata (TWCS, 25/12): 1.250, 1.250, 1.256 su tutti e due gli assi.
-- Quindi il riposo si IMPARA: e' il primo valore che arriva (DCS manda l'asse solo quando cambia, cioe' appena lo si tocca) e si corregge ogni volta che l'asse resta immobile. Una mano che spinge non sta immobile; il fondo corsa si', e ha un'attesa piu' lunga.
L.FERMO = { QUIETE = .012, VICINO = .7, MEZZA = 2, FONDO = 6, SICURO = 60, TORNATO = .3 }      -- variazione che conta ancora come immobile; secondi: vicino al centro, a mezza corsa, oltre il 60 %; SICURO = lontano da un riposo confermato, cioe' dove l'asse e' gia' tornato da solo ed e' rimasto TORNATO secondi
-- Scala vera, letta il 25/12/2026 muovendo la levetta a fondo corsa nei due versi: da 1.125 a 1.375, centro 1.25 (rumore a riposo 1.242-1.256). Riconosciuta la scala, il centro non si sposta piu': il rumore sta nella zona morta.
L.NOTA = { DA = 1.10, A = 1.40, RIPOSO = 1.25, MEZZA = .125 }
function L.riposo(nota)
	local o = { v = 0 }; local g, rip, mezza, ancora, t, mn, mx, detto, muta, via, certo, noto = nil, nil, 1, nil, 0, nil, nil, 0, 0, false, false, false
	local function dice(s) if nota then nota(s) end end
	local function centro(v) rip = v; mezza = v > .4 and v < .6 and .5 or 1 end      -- mezza corsa: 1 finche' il registro non dice altro
	local function calcola() o.v = math.max(-1, math.min(1, (g - rip) / mezza)) end
	function o.grezzo(v)                          -- valore arrivato da DCS; restituisce -1..1
		if not rip then noto = v > L.NOTA.DA and v < L.NOTA.A; if noto then rip, mezza = L.NOTA.RIPOSO, L.NOTA.MEZZA else centro(v) end; ancora, mn, mx = v, v, v; dice(("primo valore %.3f, riposo %.3f, mezza corsa %.3f"):format(v, rip, mezza)) end
		if math.abs(v - ancora) > L.FERMO.QUIETE * mezza then ancora, t = v, 0 end
		g = v; if v < mn or v > mx then mn, mx = math.min(mn, v), math.max(mx, v); muta = 0; detto = 1 end; calcola(); if math.abs(o.v) > .25 then via = true end; return o.v
	end
	function o.passo(dt)
		if not g then return end; t = t + dt; muta = muta + dt
		if detto == 1 and muta > 2 then detto = 0; dice(("corsa vista da %.3f a %.3f, riposo %.3f"):format(mn, mx, rip)) end      -- serve a conoscere la scala vera
		local d = math.abs(o.v); if d < .05 and via and t > L.FERMO.TORNATO then certo = true end
		if noto then return end
		if d > 1e-4 and t > (d < .25 and L.FERMO.VICINO or certo and L.FERMO.SICURO or d < .6 and L.FERMO.MEZZA or L.FERMO.FONDO) then
			if d > .02 then dice(("riposo spostato da %.3f a %.3f"):format(rip, g)) end; if d >= .25 then certo, via = false, false end; centro(g); calcola() end
	end
	return o
end
return L
