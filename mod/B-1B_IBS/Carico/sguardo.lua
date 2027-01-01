-- Sguardo del giocatore per la camminata (avio/cammina.lua): dalla cabina la telecamera non si legge, dall'interfaccia si'. Manda il comando 10260: mezzi giri dalla prua, positivo a destra. Se il server vieta la lettura, W va verso il muso.
-- G = globali dell'ambiente, via = nome per il registro. Si iscrive una volta per ambiente.
return function(G, via)
	local detto = {}
	local function nota(s) if detto[s] then return end; detto[s] = true; s = "cammina: " .. via .. ": " .. s; local l = G.log or log; if l and l.write then l.write("B-1B IBS", l.INFO or 0, s) elseif print then print("B-1B IBS " .. s) end end
	local da, ult, inviato = 0, 99, 0
	local function leggi(t)
		local X = G.Export or Export; if not X or not X.LoGetSelfData then return nota "Export assente" end
		local s = X.LoGetSelfData(); if not s then return nota "nessun aereo" end; if s.Name ~= "B-1B_IBS" then return nota("altro aereo: " .. tostring(s.Name)) end
		local c = X.LoGetCameraPosition(); if not c then return nota "telecamera non leggibile" end
		local a = (math.atan2(c.x.z, c.x.x) - s.Heading) / math.pi; a = (a + 1) % 2 - 1
		if math.abs(a - ult) > .003 or t - inviato > 1 then ult, inviato = a, t; X.LoSetCommand(10260, a); nota "sguardo letto" end      -- ripetuto ogni secondo: chi si alza dopo lo trova gia'
	end
	local function passo() local t = os.clock(); if t < da then return end; da = t + .03; nota "chiamato"; local ok, e = pcall(leggi, t); if not ok then nota("errore " .. tostring(e)) end end
	if G.B1B_IBS_SGUARDO then G.B1B_IBS_SGUARDO = passo; return nota "gia' iscritto" end
	G.B1B_IBS_SGUARDO = passo; local U = G.require "dxgui"; U.AddUpdateCallback(function() G.B1B_IBS_SGUARDO() end); nota "iscritto"
end
