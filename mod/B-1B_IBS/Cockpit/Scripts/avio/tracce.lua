-- Tracce del datalink: raccoglie i contatti di un sensore di DCS e da' a ciascuno un numero stabile, una sola traccia per aereo.
-- Con l'elenco degli oggetti di DCS (se disponibile): gli alleati comunicano il proprio tipo; gli altri restano UNKNOWN e diventano HOSTILE, con il tipo, solo se un AWACS alleato in volo
-- puo' averli identificati (semplificazione scelta con l'utente, non una regola dell'aereo vero). Con l'elenco gli alleati entro portata radio e gli altri visti dall'AWACS arrivano anche se il nostro sensore non li vede. Senza elenco: nessun tipo, amico o sconosciuto secondo il sensore.
local T = {}
T.VITA, T.MAX, T.PASSO = 25, 16, 1
T.AWACS = { ["E-3A"] = true, ["E-2C"] = true, ["E-2D"] = true, ["A-50"] = true, ["KJ-2000"] = true }
T.PORTATA, T.ABBINA, T.DOPPIO = 370000, 2500, 400      -- portata dell'AWACS (200 NM), distanza massima contatto-oggetto, contatti ripetuti dello stesso aereo (m)
local sqrt, max = math.sqrt, math.max
local NOMI = { KC135MPRS = "KC-135", ["KC-135MPRS"] = "KC-135" }
function T.tipo(n) n = tostring(n or ""); n = NOMI[n] or n; n = n:gsub("_.*$", ""):gsub("%s*[Bb][Ll]%.?%s*%d+$", ""); return n:upper():sub(1, 10) end
function T.nuovo(N)
	local s, l, prossimo = {}, {}, 1
	local function vede(awacs, o)                    -- entro la portata e sopra l'orizzonte radar (4/3 di raggio terrestre)
		for _, a in ipairs(awacs) do local d = N.dist(a, o); if d < T.PORTATA and d < 4120 * (sqrt(max(a.alt or 0, 0)) + sqrt(max(o.alt or 0, 0))) then return true end end
	end
	local function unici(contatti, oggetti, awacs, io_)          -- toglie le ripetizioni; con l'elenco, un contatto per oggetto
		local r, presi = {}, {}
		for _, c in ipairs(contatti) do
			if oggetti then
				local best, d0, vicino; local tol = T.ABBINA + (io_ and .05 * N.dist(io_, c) or 0) + 350 * (c.vecchio or 0)      -- l'errore d'angolo del sensore cresce con la distanza
				for _, o in ipairs(oggetti) do local d = N.dist(o, c); if d < tol then vicino = true; if not presi[o.id] and (not d0 or d < d0) then best, d0 = o, d end end end
				if best then presi[best.id] = true; r[#r + 1] = { x = best.x, z = best.z, alt = best.alt or c.alt, o = best } end
				if vicino then c = nil end
			end
			if c then local ripete; for _, q in ipairs(r) do if not q.o and N.dist(q, c) < T.DOPPIO + 350 * (c.vecchio or 0) and math.abs((q.alt or 0) - (c.alt or 0)) < 150 then ripete = true end end; if not ripete then r[#r + 1] = c end end
		end
		for _, o in ipairs(oggetti or {}) do if not presi[o.id] and (o.alt or 0) > 0 and (o.lato == "A" and io_ and vede({ io_ }, o) or o.lato == "N" and vede(awacs, o)) then r[#r + 1] = { x = o.x, z = o.z, alt = o.alt, o = o } end end
		return r
	end
	function s.passo(dt, contatti, oggetti, io_)          -- contatti = { {x,z,alt,amico}, ... }; oggetti = { {id,tipo,lato,x,z,alt}, ... } o nil; lato: "A" alleato, "N" nemico; io_ = il nostro aereo {x,z,alt}
		local awacs = {}; for _, o in ipairs(oggetti or {}) do if o.lato == "A" and T.AWACS[T.tipo(o.tipo)] and (o.alt or 0) > 1000 then awacs[#awacs + 1] = o end end
		for _, t in ipairs(l) do t.eta = t.eta + dt; t.x, t.z = t.x + t.vx * dt, t.z + t.vz * dt; t.preso = false end
		contatti = unici(contatti, oggetti, awacs, io_); local scelte, usate = {}, {}
		for i, c in ipairs(contatti) do if c.o then for _, t in ipairs(l) do if t.ogg == c.o.id then scelte[i] = t; usate[t] = true end end end end      -- prima chi e' gia' riconosciuto
		for i, c in ipairs(contatti) do
			local best, d0 = scelte[i], nil
			if not best then for _, t in ipairs(l) do local d = N.dist(t, c); if not usate[t] and not (t.ogg and c.o) and d < 2500 + 350 * t.eta and (not d0 or d < d0) then best, d0 = t, d end end end
			if best then
				local tm = best.eta + best.base; if tm > 0.5 then local k = 0.5; best.vx = best.vx + k * ((c.x - best.x0) / tm - best.vx); best.vz = best.vz + k * ((c.z - best.z0) / tm - best.vz); best.x0, best.z0, best.base = c.x, c.z, 0 else best.base = tm end
				best.x, best.z, best.alt, best.eta, best.preso = c.x, c.z, c.alt, 0, true
			elseif #l < T.MAX then best = { id = prossimo, x = c.x, z = c.z, x0 = c.x, z0 = c.z, vx = 0, vz = 0, base = 0, alt = c.alt, eta = 0, preso = true }; l[#l + 1] = best; prossimo = prossimo % 99999 + 1 end
			if best then usate[best] = true
				if c.o then local o = c.o; best.ogg = o.id; best.amico = o.lato == "A"
					if best.amico then best.tipo, best.ostile = T.tipo(o.tipo), nil elseif o.lato == "N" and (best.ostile or vede(awacs, o)) then best.tipo, best.ostile = T.tipo(o.tipo), true else best.tipo, best.ostile = nil, nil end
				elseif not best.ogg then best.amico = c.amico end end
		end
		for i = #l, 1, -1 do if l[i].eta > T.VITA then table.remove(l, i) end end
	end
	function s.lista() return l end
	return s
end
return T
