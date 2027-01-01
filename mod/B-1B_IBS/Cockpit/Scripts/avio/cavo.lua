-- Cavo fra le cabine: UDP a stella. Una cabina e' HOST (serve una sola porta aperta), le altre si collegano a lei; l'HOST ripete a tutte cio' che riceve.
-- Due servizi: messaggi sicuri (in ordine, ripetuti finche' l'altro non conferma) e istantanee (senza conferma: ne arriva presto un'altra). Solo testo, mai eseguito. Chi non ha la stessa chiave e la stessa versione viene ignorato.
local K = { SIGLA = "B1CL1", MAX = 1150, SCADE = 6, RIPETE = .2, BATTITO = .25, CODA = 3000 }
local function esc(s) return (tostring(s):gsub("[^%w_%-%.]", function(c) return ("%%%02X"):format(c:byte()) end)) end
K.esc, K.unesc = esc, function(s) return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)) end
-- q = { udp, host = vero se HOST, ip, porta, chiave, versione, id }; stato() -> posto, x, z, viva
function K.nuovo(q, stato)
	local c = { t = 0, soci = {}, id = q.id, persi = 0, rifiuti = {} }; local fuori = {}      -- soci[id] = { ip, porta, id, posto, x, z, viva, visto, ... }
	local chiave = esc(q.chiave)
	local function epoca() c.n_ep = (c.n_ep or 0) + 1; return c.n_ep end
	local function socio(id, ip, porta) local s = { id = id, ip = ip, porta = porta, visto = c.t, out = 0, coda = {}, ricevuto = nil, ep = epoca(), ep_suo = nil, da_dire = true, t_inv = -9 }; c.soci[id] = s; if c.entra then c.entra(s) end; return s end
	local function manda(s, righe)
		local p, x, z, v = stato(); s.t_inv = c.t; s.da_dire = false
		local testa = ("%s %s %s %d %d %.0f %.0f %d %d %d %d %d"):format(K.SIGLA, q.versione, chiave, q.id, p, x, z, v and 1 or 0, s.ep or 0, s.ep_suo or 0, s.ricevuto or 0, s.coda[1] and s.coda[1].n or (s.out or 0) + 1)
		q.udp:sendto(testa .. "\n" .. table.concat(righe, "\n"), s.ip, s.porta)
	end
	-- messaggio sicuro a tutti i collegati tranne "salvo"
	function c.sicuro(testo, salvo, unisci, solo)       -- solo = a uno soltanto; unisci = etichetta: se l'ultimo non ancora partito ha la stessa, lo sostituisce (manopole girate in fretta)
		for id, s in pairs(c.soci) do if id ~= salvo and (not solo or id == solo) then local u = s.coda[#s.coda]
			if unisci and u and not u.t and u.u == unisci then u.x = testo else s.out = s.out + 1; s.coda[#s.coda + 1] = { n = s.out, x = testo, u = unisci } end
			if #s.coda > K.CODA then c.soci[id] = nil; if c.esce then c.esce(s) end end end end
	end
	function c.svelto(testo, salvo) for id, s in pairs(c.soci) do if id ~= salvo then s.svelti = s.svelti or {}; if #s.svelti < 200 then s.svelti[#s.svelti + 1] = testo end end end end
	function c.vivi() local n = 0; for _ in pairs(c.soci) do n = n + 1 end; return n end
	local function leggi(d, ip, porta)
		local testa, resto = d:match "^([^\n]*)\n(.*)$"; if not testa then return end
		local sg, ver, ch, id, p, x, z, v, ep, eco, ack, primo = testa:match "^(%S+) (%S+) (%S+) (%d+) (%-?%d+) (%-?%d+) (%-?%d+) (%d) (%d+) (%d+) (%d+) (%d+)$"
		if sg ~= K.SIGLA or ch ~= chiave then return end; id, p, ep, eco, ack, primo = tonumber(id), tonumber(p), tonumber(ep), tonumber(eco), tonumber(ack), tonumber(primo); if id == q.id or p < 0 or p > 3 then return end
		if ver ~= q.versione then if c.rifiuta and not c.rifiuti[id] then c.rifiuti[id] = true; c.rifiuta "DIFFERENT MOD VERSION" end; return end
		if c.ammette then local si, perche = c.ammette(id, p, tonumber(x), tonumber(z)); if not si then if c.rifiuta and not c.rifiuti[id] then c.rifiuti[id] = true; c.rifiuta(perche) end; return end end
		c.rifiuti[id] = nil
		local s = c.soci[id]; if not s then local n = c.vivi(); if n >= (q.host and 3 or 1) then return end; s = socio(id, ip, porta) end
		s.ip, s.porta, s.visto, s.posto, s.x, s.z, s.viva = ip, porta, c.t, p, tonumber(x), tonumber(z), v == "1"
		if s.ep_suo ~= ep then local era = (s.ep_suo or 0) > 0; s.ep_suo, s.ricevuto = ep, primo - 1; if c.allinea then c.allinea(s, era) end end      -- l'altro capo e' ripartito: si riprende dal suo primo messaggio in coda
		if eco == s.ep and ack <= s.out then while s.coda[1] and s.coda[1].n <= ack do table.remove(s.coda, 1) end end
		for r in resto:gmatch "[^\n]+" do
			local n, t = r:match "^!(%d+) (.*)$"
			if n then n = tonumber(n); s.da_dire = true; if n == s.ricevuto + 1 then s.ricevuto = n; c.arriva(t, s, true) end
			else c.arriva(r, s, false) end
		end
	end
	function c.passo(dt)
		c.t = c.t + dt
		for _ = 1, 200 do local d, ip, porta = q.udp:receivefrom(); if not d then break end; if #d < 4000 then leggi(d, ip, porta) end end
		for id, s in pairs(c.soci) do if c.t - s.visto > K.SCADE then c.soci[id] = nil; if c.esce then c.esce(s) end end end
		if not q.host and c.vivi() == 0 then if c.t - (c.t_chiama or -9) >= 1 then c.t_chiama = c.t; manda({ ip = q.ip, porta = q.porta, coda = {}, out = 0 }, {}) end end      -- si presenta all'HOST finche' non risponde
	end
	function c.spedisci()                         -- a fine passo: cosi' un comando e lo stato che ne nasce partono insieme
		for _, s in pairs(c.soci) do
			local r, l, n = {}, 0, 0
			local function metti(x) if l + #x + 1 > K.MAX then manda(s, r); r, l, n = {}, 0, n + 1 end; r[#r + 1] = x; l = l + #x + 1 end
			for i = 1, math.min(#s.coda, 60) do local m = s.coda[i]; if n < 4 and (not m.t or c.t - m.t >= K.RIPETE) then m.t = c.t; metti("!" .. m.n .. " " .. m.x) end end
			for _, x in ipairs(s.svelti or {}) do metti(x) end; s.svelti = nil
			if #r > 0 or s.da_dire or c.t - s.t_inv >= K.BATTITO then manda(s, r) end
		end
	end
	function c.chiudi() pcall(function() q.udp:close() end) end
	return c
end
return K
