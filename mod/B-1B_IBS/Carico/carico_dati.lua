-- Schermata di carico, dati: che cosa c'e' in ogni posto, pesi, baricentro, conversione da e verso le stazioni di DCS. Nessuna dipendenza da DCS: si prova al banco (prove/collaudo_carico.lua).
-- STV = avio/stive.lua, IMP = avio/combustibile.lua: gli stessi file usati dalla cabina, quindi gli stessi numeri.
return function(STV, IMP, W_MAX)
	local D, KG = { STV = STV }, 2.20462
	local POD = STV.POD
	D.NOMI = { "FWD", "INTMD", "AFT" }           -- come sul pannello BAY DOORS
	D.VUOTO_KG, D.PIENO_KG = 87090, 92794        -- M_empty e M_fuel_max di aereo.lua; DCS li conferma con usa_dcs
	D.MAX_LB = W_MAX or 477000
	D.CG_MIRE = { { n = "TAKEOFF", v = 14 }, { n = "CRUISE", v = 28 } }      -- obiettivi gia' usati dalla mod (combustibile.lua)

	-- contromisure: DCS conosce solo i due totali. I contenitori (11 da 48 cartucce) sono una divisione nostra per regolarli: il chaff riempie dal primo, i flare dall'ultimo
	D.CM_MAX, D.CM_POD, D.CM_NPOD = 528, 48, 11
	function D.limita_cm(ch, fl) fl = math.max(0, math.min(D.CM_MAX, math.floor((tonumber(fl) or 0) + .5))); ch = math.max(0, math.min(D.CM_MAX - fl, math.floor((tonumber(ch) or 0) + .5))); return ch, fl end      -- somma oltre il limite: restano i flare, il chaff prende il posto che avanza
	function D.metti_cm(c, che, n)               -- come DCS: se lo spazio non basta, scende l'altro tipo
		local altro = che == "chaff" and "flare" or "chaff"; n = math.max(0, math.min(D.CM_MAX, math.floor(n + .5))); local a, b = c[che], c[altro]; c[che] = n; c[altro] = math.min(b, D.CM_MAX - n); return a ~= n or b ~= c[altro] end
	function D.contenitori(c) local l = {}; for k = 1, D.CM_NPOD do l[k] = { chaff = math.max(0, math.min(D.CM_POD, c.chaff - (k - 1) * D.CM_POD)), flare = math.max(0, math.min(D.CM_POD, c.flare - (D.CM_NPOD - k) * D.CM_POD)) } end; return l end
	function D.nuovo() local c = { stive = {}, pod = false, chaff = 480, flare = 48, carb = D.PIENO_KG * .5, mira = 2 }; for i = 1, #STV.STIVE do c.stive[i] = { posti = {} } end; return c end
	function D.copia(c) local r = D.nuovo(); r.pod, r.carb, r.mira, r.chaff, r.flare = c.pod, c.carb, c.mira, c.chaff, c.flare; for i, s in ipairs(c.stive) do r.stive[i].sis = s.sis; r.stive[i].ignoto = s.ignoto; for k, q in pairs(s.posti) do r.stive[i].posti[k] = q end end; return r end
	function D.uguali(a, b) if a.pod ~= b.pod or a.chaff ~= b.chaff or a.flare ~= b.flare or math.abs(a.carb - b.carb) > 1 then return false end
		for i, s in ipairs(a.stive) do local t = b.stive[i]; if s.sis ~= t.sis or s.ignoto ~= t.ignoto then return false end; for k = 1, 28 do if s.posti[k] ~= t.posti[k] then return false end end end; return true end

	-- modifiche
	function D.sistema(c, i, sis) local s = c.stive[i]; if s.sis ~= sis or s.ignoto then s.sis, s.posti, s.ignoto = sis, {}, nil end end
	function D.oggetti(sis, i) local l = {}; for _, q in ipairs(STV.OGGETTI) do if q.sis == sis then l[#l + 1] = q end end; return l end
	function D.riempi(c, i, q) local s = c.stive[i]; if q.sis ~= s.sis then return end; s.posti = {}; for k = 1, STV.SISTEMA[q.sis].n do if STV.va(q, i, k) then s.posti[k] = q end end end
	function D.tipi(s, k, q) local u = {}; for j, p in pairs(s.posti) do if j ~= k and p.nt then u[p.nt] = true end end; if q and q.nt then u[q.nt] = true end; return u end
	function D.metti(c, i, k, q)                 -- q = nil svuota il posto. Rende vero se qualcosa e' cambiato, altrimenti il motivo
		local s = c.stive[i]; if not s.sis then return false, "SELECT A LAUNCHER FIRST" end
		if not q then local p = s.posti[k]; if not p then return false end; if STV.intero(p) then s.posti = {} else s.posti[k] = nil end; return true end
		if q.sis ~= s.sis then return false, q.s .. " DOES NOT FIT ON " .. s.sis end
		if not STV.va(q, i, k) then return false, q.s .. " NOT ALLOWED ON STATION " .. k end
		if s.posti[k] == q then return false end
		if STV.intero(q) then D.riempi(c, i, q); return true end
		for _, p in pairs(s.posti) do if STV.intero(p) then s.posti = {}; break end end      -- il carico "solo intero" lascia il posto a quelli singoli
		if not STV.assegna(D.tipi(s, k, q)) then return false, "MAX " .. STV.MAX_TIPI .. " WEAPON TYPES PER BAY" end      -- PROVA 19 stazioni
		s.posti[k] = q; return true
	end
	function D.copia_stiva(c, da, a)             -- quello che non e' ammesso nella stiva di arrivo resta fuori; rende quanti
		local s, t, fuori = c.stive[da], c.stive[a], 0; t.sis, t.posti, t.ignoto = s.sis, {}, s.ignoto
		for k, q in pairs(s.posti) do if STV.va(q, a, k) then t.posti[k] = q else fuori = fuori + 1 end end; return fuori
	end

	-- conti
	function D.riassunto(c, i)                   -- elenco { s, n } in ordine di tabella, numero, kg
		local s, l, n, per = c.stive[i], {}, 0, {}; if s.ignoto then return { { s = "UNKNOWN STORE", n = 1 } }, 0, 0 end; if not s.sis then return l, 0, 0 end; local kg = STV.SISTEMA[s.sis].kg
		for k = 1, STV.SISTEMA[s.sis].n do local q = s.posti[k]; if q then per[q] = (per[q] or 0) + 1; n = n + 1; kg = kg + q.kg end end
		for _, q in ipairs(STV.OGGETTI) do if per[q] then l[#l + 1] = { s = q.s, n = per[q], q = q } end end; return l, n, kg
	end
	function D.conti(c)
		local r = { stiva = {}, carico = 0, m = 0 }
		for i, q in ipairs(STV.STIVE) do local _, _, kg = D.riassunto(c, i); r.stiva[i] = kg * KG; r.carico = r.carico + kg * KG; r.m = r.m - kg * KG * q.x * 3.28084 end
		if c.pod then r.carico = r.carico + POD.kg * KG; r.m = r.m - POD.kg * KG * POD.x * 3.28084 end
		r.vuoto, r.carb = D.VUOTO_KG * KG, c.carb * KG; r.lordo = r.vuoto + r.carico + r.carb; r.max = D.MAX_LB; r.troppo = r.lordo > r.max
		local s = IMP.nuovo(function() return 0 end); s.mc = r.m; s.tgt = D.CG_MIRE[c.mira].v; s.riparti(r.carb, r.lordo)      -- la stessa distribuzione che la mod fa a inizio missione
		local m = s.mc; for n, b in pairs(IMP.BRACCIO) do m = m + s.q[n] * b end
		r.q, r.mira = s.q, s.tgt; r.cg = IMP.CG0 + 100 * m / (math.max(r.lordo, 150000) * IMP.CORDA); r.cap = {}; for n in pairs(s.q) do r.cap[n] = s.cap(n) end; return r
	end

	-- nome dell'arma di una stazione; nil per telai vuoti e pod, che non sono armi
	function D.nome(id) local p = STV.PER_ID[id] or STV.PER_SINGOLO[id] or STV.gruppo(id); if p then return p.s end; if id ~= POD.id and not STV.PER_TELAIO[id] then return "UNKNOWN STORE" end end
	-- stazioni di DCS: { [numero] = CLSID }
	function D.a_stazioni(c)
		local t = {}
		for i, s in ipairs(c.stive) do
			if s.ignoto then t[i] = s.ignoto elseif s.sis then
				local l, n = D.riassunto(c, i); local q = #l == 1 and l[1].q; local pieno = q and STV.pieno(q, i)
				if pieno and pieno.n == n then t[i] = pieno.id else
					t[i] = STV.SISTEMA[s.sis].id; local per, g = {}, STV.assegna(D.tipi(s)) or {}
					for k = 1, 8 do local p = s.posti[k]; if p and p.nt then per[p.nt] = per[p.nt] or {}; table.insert(per[p.nt], k) end end
					for nt, l_ in pairs(per) do if g[nt] then t[STV.reale(i, g[nt])] = STV.gruppo_id(STV.TIPI[nt], l_) end end end
			end
		end
		if c.pod then t[POD.staz] = POD.id end; return t
	end
	function D.vecchie(t) for n, id in pairs(t) do if n > 4 and STV.PER_SINGOLO[id] then return true end end; return false end      -- missione fatta con le 88 stazioni
	function D.da_stazioni(t, c)                 -- c: da dove prendere carburante e mira
		local r = D.nuovo(); if c then r.carb, r.mira, r.chaff, r.flare = c.carb, c.mira, c.chaff, c.flare end; r.pod = t[POD.staz] == POD.id
		for i in ipairs(STV.STIVE) do local s, id = r.stive[i], t[i]; local p = id and STV.PER_ID[id]
			if p then s.sis = p.sis; for _, q in ipairs(STV.OGGETTI) do if q.s == p.s and q.sis == p.sis then D.riempi(r, i, q) end end
			elseif id and STV.PER_TELAIO[id] then s.sis = STV.PER_TELAIO[id]
				for g = 1, STV.GRUPPI do local q, l = STV.gruppo(t[STV.reale(i, g)]); if q and q.sis == s.sis then for _, k in ipairs(l) do s.posti[k] = q end end end
				if D.vecchie(t) then for k = 1, math.min(STV.SISTEMA[s.sis].n, STV.POSTI) do local q = STV.PER_SINGOLO[t[STV.stazione(i, k)] or ""]; if q and q.sis == s.sis and STV.va(q, i, k) and not STV.intero(q) then s.posti[k] = q end end end
			elseif id and id ~= "" then s.ignoto = id end      -- carico che non conosciamo: si lascia com'e'
		end
		return r
	end
	return D
end
