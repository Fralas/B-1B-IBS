-- Alzarsi dal posto e camminare: cabina, corridoio, scaletta, piazzale. Solo la logica (niente DCS), cosi' il banco mod/prove/collaudo_cammina.lua la prova da sola.
-- Pollici di cabina: x destra, y avanti, z su; origine a meta' fra i piloti, altezza occhi. Occhi dei quattro posti: come in Views.lua.
-- MISURATO sul modello di cabina (raggi dall'alto, 31/12/2026): zone libere e quote dei pavimenti. STIMA: velocita' del passo, altezza degli occhi in piedi (1,60 m).
local M = {}
local I = .0254
M.POSTI = { { -20.5, 0 }, { 20.5, 0 }, { -22, -92 }, { 22, -92 } }
M.IN_PIEDI = { { -4, -12 }, { 4, -12 }, { -4, -86 }, { 4, -86 } }      -- dove ci si trova appena alzati
M.OCCHI = 63
M.PASSO_DENTRO, M.PASSO_FUORI, M.PASSO_SCALA = 1.1, 1.5, .5      -- m/s
-- x0, x1, y0, y1, pavimento, occhi al massimo (soffitto o architrave meno il casco). Sono i posti dove puo' stare il centro del corpo.
M.ZONE = {
	{ -7, 7, -17, -4, -46.3, 11 },        -- fra i sedili dei piloti
	{ -22, 22, -49, -17, -46.4, 16.5 },   -- dietro i piloti
	{ -7, 7, -58, -49, -54.5, 8 },        -- primo gradino, architrave
	{ -6, 7, -83, -58, -70, -33 },        -- sotto la plancia di DSO e OSO (fondo a z -26,8, chiusa fino al soffitto): si passa solo chinati
	{ -6, 7.5, -117, -83, -70, 16.5 },    -- trincea
}
M.BOTOLA = { -6, 7.5, -117, -93 }         -- con la scaletta giu' qui si scende
local CIMA, FONDO = { 0, -105 }, { 0, -98 }      -- la rampa va in basso e in avanti; in fondo si e' sul piazzale
M.RAGGIO_FUORI = 60 / I
M.DIETRO = -80      -- y: piu' indietro si vedono gli schermi di DSO e OSO, piu' avanti quelli dei piloti. Qui si e' chinati sotto la plancia, che copre gli uni e gli altri
-- ruote: x, y, raggio (pollici), riempite da chi collega il modulo
local function dentro(z, x, y) return x >= z[1] and x <= z[2] and y >= z[3] and y <= z[4] end
function M.zona(x, y) for _, z in ipairs(M.ZONE) do if dentro(z, x, y) then return z end end end
local function verso(a, b, d) return a + math.max(-d, math.min(d, b - a)) end

-- c.scala() 0-1; c.fermo() aereo parcheggiato; c.suolo() quota del terreno in pollici di cabina; c.ostacoli = { { x, y, raggio } }; c.dice(testo)
function M.nuova(c)
	local a = { stato = "seduto", dove = "dentro", x = 0, y = 0, z = 0, posto = 1, s = 0, giu = {} }
	local dice = c.dice or function() end
	local function siedi_subito() a.stato, a.dove, a.s, a.giu, a.attende = "seduto", "dentro", 0, {}, false; local p = M.POSTI[a.posto]; a.x, a.y, a.z = p[1], p[2], 0 end
	a.siedi_subito = siedi_subito
	function a.in_piedi() return a.stato ~= "seduto" end
	function a.sulla_scala() return a.dove ~= "dentro" end
	function a.tasto(n, v) a.giu[n] = v or nil end
	function a.alza(posto)      -- lo stesso tasto alza e rimette a sedere
		if a.stato == "seduto" then
			a.posto = M.POSTI[posto] and posto or 1; siedi_subito(); a.stato = "si_alza"; local q = M.IN_PIEDI[a.posto]; a.meta = { q[1], q[2] }
		elseif a.dove ~= "dentro" then dice "CLIMB BACK ABOARD BEFORE SITTING DOWN"
		else a.stato, a.giu = "si_siede", {} end
	end
	function a.passo(dt, sguardo)      -- sguardo: gradi dalla prua, positivi a destra
		if a.stato == "seduto" then return end
		if a.dove ~= "dentro" and not c.fermo() then dice "AIRCRAFT MOVING, BACK TO YOUR SEAT"; return siedi_subito() end
		if a.stato == "si_alza" or a.stato == "si_siede" then
			local su = a.stato == "si_alza"; local p = su and a.meta or M.POSTI[a.posto]; local z = su and math.min(M.zona(p[1], p[2])[5] + M.OCCHI, M.zona(p[1], p[2])[6]) or 0
			local dx, dy, dz = p[1] - a.x, p[2] - a.y, z - a.z; local L = math.sqrt(dx * dx + dy * dy + dz * dz); local d = 60 * dt      -- 1,5 m/s
			if L <= d then a.x, a.y, a.z = p[1], p[2], z; a.stato = su and "in_piedi" or "seduto" else local k = d / L; a.x, a.y, a.z = a.x + dx * k, a.y + dy * k, a.z + dz * k end
			return
		end
		local av = (a.giu.avanti and 1 or 0) - (a.giu.indietro and 1 or 0); local de = (a.giu.destra and 1 or 0) - (a.giu.sinistra and 1 or 0)
		if a.attende then if next(a.giu) then av, de = 0, 0 else a.attende = false end end      -- finita la scaletta ci si ferma finche' non si lascia il tasto: altrimenti la si riprenderebbe subito
		if a.dove == "scala" then      -- sulla scaletta conta il verso in cui ci si e' entrati: W prosegue, S torna
			local terra = c.suolo() + M.OCCHI; local alto = M.ZONE[5][5] + M.OCCHI
			a.s = a.s + av * a.senso * M.PASSO_SCALA / I * dt / math.max(1, alto - terra)
			if a.s <= 0 then a.s, a.dove = 0, "dentro"; a.x, a.y = 0, M.BOTOLA[4] + 1; a.z = alto; a.attende = true; return end
			if a.s >= 1 then a.s, a.dove = 1, "fuori"; a.x, a.y, a.z = FONDO[1], FONDO[2] + 14, terra; a.attende = true; return end
			a.x, a.y, a.z = CIMA[1] + (FONDO[1] - CIMA[1]) * a.s, CIMA[2] + (FONDO[2] - CIMA[2]) * a.s, alto + (terra - alto) * a.s
			return
		end
		local n = math.sqrt(av * av + de * de); local v = (a.dove == "fuori" and M.PASSO_FUORI or M.PASSO_DENTRO) / I * dt
		a.tetto = nil; if n > 0 then local r = math.rad(sguardo or 0); local sx = (av * math.sin(r) + de * math.cos(r)) / n * v; local sy = (av * math.cos(r) - de * math.sin(r)) / n * v; a.muovi(sx, sy) end
		if a.dove == "dentro" then local z = M.zona(a.x, a.y); if z then a.z = verso(a.z, math.min(z[5] + M.OCCHI, z[6], a.tetto or 99), 60 * dt) end
		elseif a.dove == "fuori" then a.z = verso(a.z, c.suolo() + M.OCCHI, 40 * dt) end
	end
	function a.muovi(sx, sy)
		if a.dove == "dentro" then
			local davanti = M.zona(a.x + sx, a.y + sy) or M.zona(a.x, a.y + sy); if davanti and a.z > davanti[6] + 1 then a.tetto = davanti[6]; return end      -- prima ci si china, poi si passa
			if M.zona(a.x + sx, a.y + sy) then a.x, a.y = a.x + sx, a.y + sy elseif math.abs(sx) > math.abs(sy) * .1 and M.zona(a.x + sx, a.y) then a.x = a.x + sx elseif M.zona(a.x, a.y + sy) then a.y = a.y + sy      -- contro una parete si scivola
			elseif math.abs(sy) > math.abs(sx) * .5 then      -- davanti a un passaggio piu' stretto (i tavolini di DSO e OSO) ci si sposta da soli verso l'apertura
				for _, z in ipairs(M.ZONE) do if a.y + sy >= z[3] and a.y + sy <= z[4] and a.x > z[1] - 14 and a.x < z[2] + 14 then local x = verso(a.x, math.max(z[1], math.min(z[2], a.x)), math.abs(sy)); if M.zona(x, a.y) then a.x = x; break end end end
			end
			if c.scala() >= .98 and dentro(M.BOTOLA, a.x, a.y) then a.dove, a.s, a.senso = "scala", 0, 1; a.x, a.y = CIMA[1], CIMA[2] end
			return
		end
		local x, y = a.x + sx, a.y + sy
		for _, o in ipairs(c.ostacoli or {}) do local dx, dy = x - o[1], y - o[2]; local L = math.sqrt(dx * dx + dy * dy); if L < o[3] and L > 0 then x, y = o[1] + dx / L * o[3], o[2] + dy / L * o[3] end end
		if (x - FONDO[1]) ^ 2 + (y - FONDO[2]) ^ 2 > M.RAGGIO_FUORI ^ 2 then return end
		a.x, a.y = x, y
		if c.scala() >= .98 and math.abs(x - FONDO[1]) < 12 and math.abs(y - FONDO[2]) < 6 then a.dove, a.s, a.senso = "scala", 1, -1; a.x, a.y = FONDO[1], FONDO[2] end
	end
	-- schermi da disegnare: 0 = cabina davanti (e piazzale), 1 = posti dietro, .5 = tutti, se DCS non dice il posto. i = posto da 0
	function a.vista(i)
		if a.stato ~= "seduto" then return a.dove ~= "fuori" and a.y < M.DIETRO and 1 or 0 end
		return (i == 0 or i == 1) and 0 or (i == 2 or i == 3) and 1 or .5
	end
	siedi_subito(); return a
end
return M
