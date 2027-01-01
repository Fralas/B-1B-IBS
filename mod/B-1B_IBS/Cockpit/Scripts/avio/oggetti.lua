-- Legge il file scritto da esporta.lua. Restituisce nil se manca o non si aggiorna da piu' di 5 s (esportazione assente, vietata o volo precedente).
return function(percorso, ora)
	local giro, visto, lista
	return function()
		local f = io.open(percorso, "r"); if not f then return end
		local g = f:read "*l"; if not g then f:close(); return end
		if giro == nil then giro = g; f:close(); return end      -- la prima lettura puo' essere di un volo precedente
		if g ~= giro then giro, visto, lista = g, ora(), {}
			for r in f:lines() do local id, l, x, z, a, n = r:match "^(%-?%d+);(.);(%-?%d+);(%-?%d+);(%-?%d+);(.+)$"; if id then local n_, h = n:match "^(.-);(%-?%d+)$"; n = n_ or n; lista[#lista + 1] = { id = tonumber(id), lato = l ~= "-" and l or nil, x = tonumber(x), z = tonumber(z), alt = tonumber(a), tipo = n, hdg = h and math.rad(tonumber(h)) or nil } end end end
		f:close(); if visto and ora() - visto <= 5 then return lista end
	end
end
