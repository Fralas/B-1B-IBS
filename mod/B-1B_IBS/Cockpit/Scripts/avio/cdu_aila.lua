-- Pagine AILA (Airborne Instrument Landing Approach) della CDU: avvicinamento autonomo a una pista o a un punto, senza impianti a terra.
-- Documentato sul B-1B [Gates 2023]: sigla (app. A); modo di avvicinamento automatico dell'AFCS, con pendenza e punto di contatto inseriti a mano dall'OSO (app. B); punto preso anche col mirino del radar (app. C).
-- Dal C-130J (DCS C-130J User Manual): quattro procedure numerate come le LZ (pag. 290), campi e avvio della pagina IPRA 1/2 (pagg. 333-334). La pagina LZ INIT il manuale la cita e basta.
-- Nostro, quindi stimato: impaginazione, valori di partenza, limiti, 1000 piedi fra soglia e punto di contatto, controllo del terreno.
-- Tutto lo stato sta in c.aila, che il collegamento fra i posti manda insieme alla CDU (gruppo NAV). Mai usare qui i nomi esclusi da quel gruppo: brg dist xtk dtk valida msg.
return function(P, c, u, amb, N, nav, S)
	local due, errore, pagine, TRATTI = u.due, u.errore, u.pagine, u.TRATTI
	local RAD, FT = math.pi / 180, .3048
	c.aila = { q = { {}, {}, {}, {} }, s = 1 }      -- q = le quattro procedure; s = quella aperta; att = copia di quella in uso: chi corregge i dati non muove la guida finche' non preme UPDATE
	local function g3(r) local a = math.floor((r - (S.decl or 0)) / RAD + .5) % 360; return ("%03d"):format(a == 0 and 360 or a) end      -- gradi bussola MAGNETICI (vero - declinazione)
	local function K(v) return ("%.0f"):format(v) end
	local function voce(d, k, hl, hr, l, lg, r, rg)      -- grande = scritto a mano, piccolo = automatico, come nelle pagine TOLD
		d.h[k] = due(" " .. hl, hr .. " "); d.l[k], d.r[k] = lg and l or "", rg and r or ""; d.s[k] = due(lg and "" or l, rg and "" or r)
	end
	local function q_() return c.aila.q[c.aila.s] end
	-- valori in uso: quelli scritti a mano, altrimenti quelli di partenza
	local function dati(q)
		if not q.n then return end
		local o = { n = q.n, crs = q.crs or q.crs_a, gs = q.gs or 3, faf = q.faf or 8, hat = q.hat or 200, off = q.off or q.pista and 1000 or 0 }
		o.x, o.z = q.x, q.z; if o.crs then local p = N.sposta(q, o.crs, o.off * FT); o.x, o.z = p.x, p.z end
		o.el = q.el or (amb.quota and amb.quota(o.x, o.z) or q.alt or 0) / FT; o.alt_faf = o.el + o.faf * N.NM / FT * math.tan(o.gs * RAD); return o
	end
	local function ostacolo(o)                    -- il terreno sotto il sentiero, dal FAF a mezzo miglio dal contatto, deve restare almeno 100 piedi piu' in basso
		for m = .5 * N.NM, o.faf * N.NM, 150 do local p = N.sposta(o, o.crs + math.pi, m); local h = amb.quota and amb.quota(p.x, p.z); if h and h / FT > o.el + m / FT * math.tan(o.gs * RAD) - 100 then return true end end; return false
	end
	local function in_uso(s) local a = c.aila.att; return a and a.s == s and a or nil end
	local function cambiato(a, o)
		if not o or not o.crs or a.n ~= o.n then return true end
		return math.abs(a.x - o.x) + math.abs(a.z - o.z) > .5 or math.abs(a.crs - o.crs) > 1e-6 or math.abs(a.el - o.el) > .5 or a.gs ~= o.gs or a.faf ~= o.faf or a.hat ~= o.hat
	end
	local function attiva(s)
		local q = c.aila.q[s]; local o = dati(q); if not o then return errore "ENTER TOUCHDOWN PT" elseif not o.crs then return errore "ENTER COURSE" end
		c.aila.att = { s = s, n = o.n, x = o.x, z = o.z, el = o.el, crs = o.crs, gs = o.gs, faf = o.faf, hat = o.hat, terr = ostacolo(o) }; return true
	end
	-- FAF1..FAF4: punti d'inizio della discesa, da usare in LEGS o DIR come ogni altro nome
	function c.punto_aila(t)
		local s = tonumber(t:match "^FAF([1-4])$"); if not s then return end; local o = dati(c.aila.q[s]); if not o or not o.crs then return end
		local p = N.sposta(o, o.crs + math.pi, o.faf * N.NM); return { n = t, x = p.x, z = p.z, alt = o.alt_faf * FT }
	end
	local function metti_punto(q, t)
		local id, r = t:match "^(%w+)/(%d%d?[LRC]?)$"; local p
		if r and N.leggi_geo(t) == nil then
			if #r:match "%d+" == 1 then r = "0" .. r end; local a = amb.cerca(id); if a and a.tipo ~= "APT" and amb.aeroporto then a = amb.aeroporto(a, 10000) end; if not a then return errore "NOT IN DATABASE" end
			for _, v in ipairs(amb.piste and amb.piste(a) or {}) do if v.n == r then p = { n = a.n .. "/" .. r, x = v.x, z = v.z, crs_a = v.hdg, pista = true } end end; if not p then return errore "RUNWAY NOT FOUND" end
		elseif t == "RDR" then local m = amb.mirino and amb.mirino(); if not m then return errore "NO RADAR DESIGNATION" end; p = { n = "RDR", x = m.x, z = m.z }
		else local ap = amb.cerca(t); if ap and ap.tipo == "APT" then return errore "ENTER APT/RWY" end; local w, e = c.punto(t); if not w then return errore(e) end; p = { n = w.n, x = w.x, z = w.z } end      -- di un waypoint non si prende la quota: e' quella di volo
		for k in pairs(q) do q[k] = nil end; for k, v in pairs(p) do q[k] = v end; return true      -- punto nuovo: gli altri valori ripartono da capo
	end
	local function corto(n) local a, r = n:match "^(.-)/(.+)$"; if #n <= 8 then return n elseif a then return a:sub(1, 7 - #r) .. "/" .. r end; return n:sub(1, 8) end
	local POSTI = { [1] = 1, [2] = 2, [5] = 3, [6] = 4 }
	P.AILA = { function(d)
		d.titolo = "AILA INDEX"; local A = c.aila
		for k, s in pairs(POSTI) do local n = corto(A.q[s].n or "-----"); local t = (in_uso(s) and "*" or "") .. s .. " " .. n; if k < 5 then d.l[k] = "<" .. t else d.r[k - 4] = t .. ">" end end
		d.h[1] = " APPROACH"; d.h[3] = " ACTIVE"; d.l[3] = A.att and A.att.n or "NONE"; d.r[3] = A.att and "CANCEL>" or ""; d.h[4] = TRATTI; d.l[4], d.r[4] = "<INDEX", "LEGS>"
	end, function(k)
		if k == 4 then c.vai "IDX"; c.p = 2 elseif k == 8 then c.vai "LEGS" elseif k == 7 then c.aila.att = nil elseif POSTI[k] then c.aila.s = POSTI[k]; c.vai "AINI" end
	end }
	local CAMPI = { [2] = "crs", [3] = "faf", [5] = "el", [6] = "gs", [9] = "hat", [10] = "off" }      -- tasto, +8 sulla seconda facciata
	local LIM = { crs = { 0, 360 }, faf = { 2, 20 }, el = { -1500, 15000 }, gs = { 2, 5 }, hat = { 200, 2000 }, off = { 0, 5000 } }
	P.AINI = { function(d)
		local s, q = c.aila.s, q_(); local o, a = dati(q), in_uso(c.aila.s); d.titolo = ("AILA %d INIT"):format(s); pagine(d, 2)
		if c.p == 1 then
			voce(d, 1, "TDP/RWY", "TDZ ELEV", q.n or "-----", true, o and K(o.el) .. "FT" or "-----FT", q.el ~= nil)
			voce(d, 2, "COURSE", "G/S ANGLE", o and o.crs and g3(o.crs) .. "*" or "---*", q.crs ~= nil, o and ("%.1f*"):format(o.gs) or "-.-*", q.gs ~= nil)
			voce(d, 3, "FAF DIST", "FAF ALT", o and ("%.1fNM"):format(o.faf) or "--.-NM", q.faf ~= nil, o and K(o.alt_faf) .. "FT" or "-----FT", false)
		else
			voce(d, 1, "MIN HAT", "TDP BRG/DIST", o and K(o.hat) .. "FT" or "---FT", q.hat ~= nil, o and ("%s*/%.1f"):format(g3(N.brg(S, o)), N.dist(S, o) / N.NM) or "---*/--", false)
			voce(d, 2, "THR TO TDP", "FAF IDENT", o and K(o.off) .. "FT" or "----FT", q.off ~= nil, o and o.crs and "FAF" .. s or "-----", true)
			local la, lo; if o then la, lo = amb.geo(o.x, o.z) end; d.h[3] = " TDP POSITION"; if la then local x, y = N.geo(la, lo); d.l[3] = x .. " " .. y end
		end
		d.h[4] = TRATTI; d.l[4] = "<AILA INDEX"; d.r[4] = a and (cambiato(a, o) and "UPDATE>" or "ACTIVE") or "ACTIVATE>"
		if a then if cambiato(a, o) then d.avviso = "CHANGES NOT ACTIVE" elseif a.terr then d.avviso = "TERRAIN ON G/S PATH" end end
	end, function(k)
		local q, t = q_(), c.scr; if k == 4 then return c.vai "AILA" elseif k == 8 then attiva(c.aila.s); return end
		if c.p == 1 and k == 1 then
			if t == "" then c.scr = q.n or ""; return elseif t == "DELETE" then for x in pairs(q) do q[x] = nil end; if in_uso(c.aila.s) then c.aila.att = nil end; c.scr = ""; return end
			if metti_punto(q, t) then c.ultimo, c.scr = t, "" end; return
		end
		if c.p == 2 and k == 6 then local o = dati(q); if o and o.crs then c.scr = "FAF" .. c.aila.s end; return end
		local campo = CAMPI[c.p == 2 and k + 8 or k]; if t == "" then return elseif not campo then return errore "NOT ALLOWED" elseif not q.n then return errore "ENTER TOUCHDOWN PT" end
		if t == "DELETE" then q[campo], c.scr = nil, ""; return end
		local v = tonumber(t); if not v then return errore "INVALID ENTRY" elseif v < LIM[campo][1] or v > LIM[campo][2] then return errore "DATA OUT OF RANGE" end
		q[campo], c.scr = campo == "crs" and N.vero(v % 360 * RAD, S.decl) or v, ""      -- COURSE digitata MAGNETICA -> vero
	end }
end
