-- Pagina armi dell'OSO. MAN e CCRP: un bersaglio per ogni arma caricata, preso da waypoint, markpoint, coordinate battute, pod o cursore radar.
-- CARPET: una sola mira per la passata e un numero di bombe da rilasciare (QTY) del tipo scelto, prese FWD->AFT su tutte le stive; nessun bersaglio per singola bomba.
-- Nessuna dipendenza da DCS e nessuno sgancio: i dati restano nell'avionica (RIFERIMENTI.md, "Postazione OSO").
local B = {}
B.RIGHE = 8                                     -- righe visibili delle due liste
B.GUIDATE = { ["GBU-31"] = true, ["GBU-31V3"] = true, ["GBU-38"] = true, ["GBU-54"] = true, ["CBU-103"] = true, ["CBU-105"] = true, ["AGM-154A"] = true, ["AGM-154C"] = true }

-- Inserimento coordinate dalla IKB, nel formato in uso (coord.lua). LL: LAT DDMMSS.ss, LON DDDMMSS.ss (il punto si puo' saltare), emisfero con le frecce o con N S E W.
-- MGRS: zona, fascia e quadrato (gia' scritti quelli dell'aereo; con le lettere si cambiano), poi est e nord di seguito. ELEV in piedi, vuota = quota del terreno.
function B.editor(N, amb, S, C, formato)
	local e = { attivo = false, campo = 1, t = { "", "", "" }, h = { "N", "E" }, err = "", tipo = "LL" }
	local function vuoto()
		local la, lo = amb.geo(S.x, S.z); e.campo, e.t, e.err, e.pronto = 1, { "", "", "" }, "", false; e.h = { (la or 1) < 0 and "S" or "N", (lo or 1) < 0 and "W" or "E" }
		if e.tipo == "MGRS" and la then local g, q = C.mgrs(la, lo); e.t[1] = g and g .. q or ""; e.pronto = true end
	end
	function e.apri() e.tipo = formato(); e.attivo = true; vuoto() end
	function e.chiudi() e.attivo, e.err = false, "" end
	local function lat() return C.da_cifre(e.t[1], 2, 90) end
	local function lon() return C.da_cifre(e.t[2], C.gradi_lon(e.t[2]), 180) end
	local function punto()                        -- latitudine e longitudine dei primi due campi, nil se non validi
		if e.tipo == "MGRS" then if #e.t[2] == 0 then return end; return C.da_mgrs(e.t[1] .. e.t[2]) end
		local a, b = lat(), lon(); if a and b then return e.h[1] == "S" and -a or a, e.h[2] == "W" and -b or b end
	end
	function e.converti()                         -- il formato e' cambiato mentre si scrive: quello che c'e' si riscrive nel nuovo
		if not e.attivo or e.tipo == formato() then return end; local la, lo = punto(); local el, c = e.t[3], e.campo; e.tipo = formato(); vuoto(); e.t[3] = el; if not la then return end
		e.campo, e.pronto = c, false; if e.tipo == "MGRS" then local g, q, x, y = C.mgrs(la, lo); if g then e.t[1], e.t[2] = g .. q, x .. y end else e.t[1], e.t[2], e.h = C.cifre(la, 2), C.cifre(lo, 3), { la < 0 and "S" or "N", lo < 0 and "W" or "E" } end
	end
	function e.tasto(k)                           -- restituisce il punto quando l'ultimo campo e' confermato
		if not e.attivo then return end; local c, t, mg = e.campo, e.t[e.campo], e.tipo == "MGRS"; e.err = ""
		if k:match "^%d$" or mg and c == 1 and k:match "^%u$" then
			if mg and c == 1 then if e.pronto then t, e.pronto = "", false end; if #t < 5 then e.t[1] = t .. k end
			elseif #t < (c == 3 and 5 or mg and 10 or c == 1 and 8 or C.gradi_lon(t == "" and k or t) + 6) then e.t[c] = t .. k end
		elseif not mg and c < 3 and k:match "^[NSEW]$" then if k == "N" or k == "S" then e.h[1] = k else e.h[2] = k end
		elseif k == "BKSP" then e.pronto = false; if t == "" and c > 1 then e.campo = c - 1 else e.t[c] = t:sub(1, -2) end
		elseif k == "CLR" then e.pronto = false; if t == "" then e.chiudi() else e.t[c] = "" end
		elseif k == "SU" or k == "GIU" then if not mg and c == 1 then e.h[1] = k == "SU" and "N" or "S" elseif c ~= 1 or mg then e.campo = N.lim(c + (k == "SU" and -1 or 1), 1, 3) end
		elseif k == "SX" or k == "DX" then if not mg and c == 2 then e.h[2] = k == "DX" and "E" or "W" end
		elseif k == "ENTR" then
			if mg and c == 1 then if not C.da_mgrs(t) or #t ~= 5 then e.err = "GRID INVALID" else e.campo, e.pronto = 2, false end; return end
			if not mg and c == 1 then if not lat() then e.err = "LAT DDMMSS.SS" else e.campo = 2 end; return end
			local la, lo = punto(); if c == 2 then if mg and (#t < 6 or #t % 2 == 1) then e.err = "6, 8 OR 10 DIGITS" elseif not la then e.err = mg and "GRID INVALID" or "LON DDDMMSS.SS" else e.campo = 3 end; return end
			if not la then e.err, e.campo = "INVALID", 1; return end
			local x, z = amb.metri(la, lo); if not x then e.err, e.campo = "INVALID", 1; return end
			local h = e.t[3] ~= "" and tonumber(e.t[3]) / 3.28084 or amb.quota(x, z) or 0; e.chiudi(); return { n = "COORD", x = x, z = z, alt = h, la = la, lo = lo }
		end
	end
	function e.nome(c) return (e.tipo == "MGRS" and { "GRID", "E  N", "ELEV FT" } or { "LAT", "LON", "ELEV FT" })[c] end
	function e.testo(c)
		local t, u = e.t[c], e.attivo and e.campo == c and "_" or ""; if c == 3 then return t .. u end
		if e.tipo == "MGRS" then if c == 2 then return t:sub(1, 5) .. (#t >= 5 and " " or "") .. t:sub(6) .. u end; return t:sub(1, 2) .. (#t > 2 and " " or "") .. t:sub(3, 3) .. (#t > 3 and " " or "") .. t:sub(4) .. u end
		return e.h[c] .. " " .. C.maschera(t, c == 1 and 2 or C.gradi_lon(t)) .. u
	end
	return e
end

function B.nuovo(N, nav, S, amb, C, formato)
	local b = { stiva = 1, sel = { 1, 1, 1 }, tutte = false, fonte = "WPT", riga = { WPT = 1, MARK = 1 }, bers = { {}, {}, {} }, visto = { {}, {}, {} }, carpet = nil, msg = "", t_msg = 0 }
	b.ed = B.editor(N, amb, S, C, formato)
	function b.dice(t) b.msg, b.t_msg = t, 4 end
	function b.passo(dt, s)                       -- s = contenuto delle stive (amb.stive). Arma diversa: i bersagli si azzerano; quantita' minore: escono i primi della lista (scelta nostra)
		b.t_msg = math.max(0, b.t_msg - dt); if b.t_msg == 0 then b.msg = "" end
		if not s then return end; b.s = s
		for i, q in ipairs(s) do local v, n = b.visto[i], q.s and q.n or 0
			if q.posti and v.posti then      -- posto per posto: chi parte puo' stare in mezzo alla lista, i bersagli degli altri restano ai loro posti
				local dove, r, tipo = {}, {}, v.posti[b.sel[i]]; for k, p in ipairs(v.posti) do dove[p.staz .. p.s] = b.bers[i][k] or nil end; for k, p in ipairs(q.posti) do r[k] = dove[p.staz .. p.s] end; b.bers[i] = r
				local nuovo; for k, p in ipairs(q.posti) do if tipo and p.s == tipo.s and (p.staz == tipo.staz or not nuovo or p.staz > tipo.staz and q.posti[nuovo].staz < tipo.staz) and not (nuovo and q.posti[nuovo].staz == tipo.staz) then nuovo = k end end; if nuovo then b.sel[i] = nuovo end      -- la stessa arma, se no la seguente uguale
				v.s, v.n = q.s, n
			end
			v.posti = q.posti
			if v.s and v.s ~= q.s and n > 0 then b.bers[i] = {} end
			if v.s == q.s and v.n and n < v.n then local r, d = {}, v.n - n; for k = 1, n do r[k] = b.bers[i][k + d] end; b.bers[i] = r; b.sel[i] = b.sel[i] - d end
			if n > 0 or v.s == q.s then v.s, v.n = q.s, n end
			b.sel[i] = N.lim(b.sel[i], 1, math.max(1, n))
		end
	end
	local function quante(i) local q = b.s and b.s[i]; return q and q.s and q.n or 0 end; b.quante = quante
	function b.cambia(i) b.stiva = i end
	function b.posto(i) local q = b.s and b.s[i]; return q and q.posti and q.posti[b.sel[i]] end      -- arma scelta in una stiva caricata posto per posto: { s, staz }
	function b.sigla(i) local p, q = b.posto(i), b.s and b.s[i]; return p and p.s or q and q.s or "" end
	function b.arma(d) b.sel[b.stiva] = N.lim(b.sel[b.stiva] + d, 1, math.max(1, quante(b.stiva))) end
	function b.elenco()                           -- { t = scritta, p = punto }, markpoint dal piu' recente
		local l = {}
		if b.fonte == "WPT" then for i, p in ipairs(nav.fp) do l[i] = { t = i .. " " .. p.n, p = p } end else for i = #nav.marche, 1, -1 do l[#l + 1] = { t = nav.marche[i].n, p = nav.marche[i] } end end
		return l
	end
	function b.lista(f) b.fonte = f; b.ed.chiudi() end
	function b.scorri(d) b.riga[b.fonte] = N.lim(b.riga[b.fonte] + d, 1, math.max(1, #b.elenco())) end
	function b.carpet_tipo()                     -- CARPET: tipo di bomba della passata = tipo dell'arma scelta sulla pagina WPN
		local p = b.posto(b.stiva); if p then return p.s end
		local q = b.s and b.s[b.stiva]; return q and q.s or nil
	end
	function b.carpet_disponibili(tipo)          -- bombe del tipo scelto sganciabili in sequenza, in ordine FWD->AFT: { i, k, staz, tipo, kfis }
		tipo = tipo or b.carpet_tipo(); local l = {}; if not tipo then return l end
		for i = 1, 3 do local q = b.s and b.s[i]; local n = q and q.s and q.n or 0
			if n > 0 then
				if q.posti then local rot = q.sis == "MPRL"; local stop = false      -- MPRL ruota: prende anche quelle dietro un altro tipo; CBM/SECBM no, solo la serie iniziale dello stesso tipo
					for k = 1, n do local p = q.posti[k]; if p then if p.s == tipo then if not stop then l[#l + 1] = { i = i, k = k, staz = p.staz, tipo = p.s, kfis = p.k } end elseif not rot then stop = true end end end
				elseif q.s == tipo then for k = 1, n do l[#l + 1] = { i = i, k = k, staz = i, tipo = q.s, kfis = k } end end      -- stiva intera monotipo: DCS sceglie la prossima, contano tutte
			end
		end
		return l
	end
	function b.carpet_quante(tipo) return #b.carpet_disponibili(tipo) end
	function b.assegna(p, nome, fonte, modo)      -- copia del punto (di un waypoint si prende il terreno: la sua quota e' quella di volo); se poi il waypoint cambia, il bersaglio gia' dato resta
		if modo == "CARPET" then                 -- CARPET: una sola mira, uguale per tutte le bombe dello stick; non tocca i bersagli di MAN/CCRP
			local caricato = false; for i = 1, 3 do if quante(i) > 0 then caricato = true end end; if not caricato then b.dice "NO WEAPON"; return false end; if not p then b.dice "NO POINT"; return false end
			local q = { n = nome or p.n, x = p.x, z = p.z, alt = fonte == "WPT" and amb.quota(p.x, p.z) or p.alt or 0, fonte = fonte, la = p.la, lo = p.lo }
			b.carpet = q; b.dice("AIM " .. q.n); return true
		end
		local i, n = b.stiva, quante(b.stiva); if n == 0 then b.dice "NO WEAPON"; return false end; if not p then b.dice "NO POINT"; return false end
		local q = { n = nome or p.n, x = p.x, z = p.z, alt = fonte == "WPT" and amb.quota(p.x, p.z) or p.alt or 0, fonte = fonte, la = p.la, lo = p.lo }
		for k = b.tutte and 1 or b.sel[i], b.tutte and n or b.sel[i] do b.bers[i][k] = q end; b.dice("TGT " .. q.n); return true
	end
	function b.togli(modo)
		if modo == "CARPET" then if b.carpet then b.carpet = nil; b.dice "AIM CLEAR" else b.dice "NO AIM" end; return end
		local i = b.stiva; for k = b.tutte and 1 or b.sel[i], b.tutte and quante(i) or b.sel[i] do b.bers[i][k] = nil end
	end
	function b.scelto(modo) if modo == "CARPET" then return b.carpet end; return b.bers[b.stiva][b.sel[b.stiva]] end
	function b.bersaglio(i, staz)         -- bersaglio dell'arma che sta alla stazione staz, anche subito dopo uno sgancio: la lista b.bers si riordina solo a ogni lettura di DCS
		local q = b.s and b.s[i]; local posti = q and q.posti; if not posti then return end
		for k, p in ipairs(posti) do if p.staz == staz then return b.bers[i][k] end end
	end
	-- PROVA 19 stazioni: l'arma scelta e' p, ma DCS lascia la prima dello stesso tipo (h). Le armi sono uguali: parte h col bersaglio di p, e quelle in mezzo prendono il bersaglio della precedente, cosi' la lista resta quella di prima senza p.
	function b.scala(i, h, p)
		local q = b.s and b.s[i]; local l, a, z = {}, nil, nil; for k, x in ipairs(q and q.posti or {}) do if x.s == p.s then l[#l + 1] = k; if x.staz == h.staz then a = #l end; if x.staz == p.staz then z = #l end end end
		if not a or not z or a >= z then return end
		local t = b.bers[i]; for j = z, a + 1, -1 do t[l[j]] = t[l[j - 1]] end; t[l[a]] = nil
		if b.sel[i] == l[z] then b.sel[i] = l[z + 1] or l[a + 1] end
	end
	function b.tutti(modo)                -- bersagli dati alle armi a bordo (e la mira CARPET), ognuno una volta sola (tabella TGT degli schermi anteriori); in CARPET solo la mira
		local l, visti = {}, {}; if modo == "CARPET" then if b.carpet and b.carpet.x then l[1] = b.carpet end; return l end
		if b.carpet and b.carpet.x then visti[b.carpet] = true; l[1] = b.carpet end; for i = 1, 3 do for j = 1, quante(i) do local q = b.bers[i][j]; if q and q.x and not visti[q] then visti[q] = true; l[#l + 1] = q end end end; return l
	end
	function b.programmati(modo)          -- un inviluppo per ogni bersaglio programmato su JDAM/JSOW, fino alla capacita' reale delle stive; in CARPET nessuno
		local r = {}; if modo == "CARPET" then return r end; for i = 1, 3 do local st = b.s and b.s[i]; local n = st and st.s and st.n or 0
			for k = 1, n do local p = b.bers[i][k]; local tipo = st and st.posti and st.posti[k] and st.posti[k].s or st and st.s
				if p and p.x and B.GUIDATE[tipo] then r[#r + 1] = { p = p, tipo = tipo, n = p.n } end
			end
		end; return r
	end
	function b.conferma(modo) local q = b.elenco()[b.riga[b.fonte]]; if not q then b.dice "LIST EMPTY"; return false end; return b.assegna(q.p, q.t, b.fonte, modo) end
	return b
end
return B
