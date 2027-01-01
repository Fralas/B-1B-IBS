-- Scambio di testi con il collegamento di rete FACOLTATIVO (B1B_rete_hook.lua, da installare a parte): due file in Logs. Senza il collegamento il file in arrivo non c'e' o non cambia, e la cabina non scrive niente.
-- leggi() -> nil se il collegamento non e' vivo, altrimenti la lista dei testi arrivati; scrivi(posto, testo)
return function(cartella, ora)
	local ARR, PAR = cartella .. "B1B_rete_arrivo.txt", cartella .. "B1B_rete_partenza.txt"; local giro, visto, n = nil, nil, 0
	return { leggi = function()
		local f = io.open(ARR, "r"); if not f then return end; local g = f:read "*l"; local r = {}
		if g and giro == nil then giro = g elseif g and g ~= giro then giro, visto = g, ora(); for x in f:lines() do if #r < 8 then r[#r + 1] = x end end end      -- la prima lettura puo' essere di un volo precedente
		f:close(); if visto and ora() - visto <= 5 then return r end
	end, scrivi = function(posto, t) n = n + 1; local f = io.open(PAR, "w"); if f then f:write(n, "\n", posto, "\n", t, "\n"); f:close() end end }
end
