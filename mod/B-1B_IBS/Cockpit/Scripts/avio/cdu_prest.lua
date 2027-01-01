-- Pagine WT + BAL, FUELS, PAYLOAD e TOLD della CDU, sul modello del C-130J (DCS C-130J User Manual, pagg. 321-325 e 339-352) adattate a 3 righe dati piu' quella dei comandi.
-- AUTOLOAD: sul B-1B vero il sistema del baricentro (FCGMS) riceve pesi e momenti dal sistema di gestione dei carichi [Gates, app. C]; qui la CDU legge le stive di DCS.
-- Numeri piccoli = ricavati dall'aereo o dalla mappa, grandi = scritti a mano (DELETE torna al valore automatico). Bracci in piedi dal baricentro a vuoto, positivi verso la coda.
return function(P, c, u, amb, N, nav, S)
	local PF, due, errore, pagine, TRATTI = amb.prestazioni, u.due, u.errore, u.pagine, u.TRATTI
	local T = { extra = nil, ldg = nil, to = { q = "to" }, ld = { q = "ld" }, max = true, antiskid = true, chi = "to" }; c.told = T
	local function K(v) return ("%.0f"):format(v) end
	-- riga con valori automatici (piccoli) o scritti a mano (grandi)
	local function voce(d, k, hl, hr, l, lg, r, rg)
		d.h[k] = due(hl ~= "" and " " .. hl, hr ~= "" and hr .. " "); l, r = l or "", r or ""
		d.l[k], d.r[k] = lg and l or "", rg and r or ""; d.s[k] = due(lg and "" or l, rg and "" or r)
	end
	local function comandi(d, l, r) d.h[4] = TRATTI; d.l[4], d.r[4] = l, r end
	-- ------------------------------------------------ pesi
	local function momento(l) local w, m = 0, 0; for _, q in ipairs(l) do w, m = w + q[1], m + q[1] * q[2] end; return w, m end
	function c.pesi(atterraggio)                  -- nil finche' il carico non e' stato inserito
		local a = amb.pesi(); if not a then return end
		local o = { opr = a.opr, carb = a.carb, m_carb = a.m_carb, reale = a.gw }
		if atterraggio then local f = T.ldg or a.carb; f = math.min(f, a.carb); o.m_carb = a.carb > 0 and a.m_carb * f / a.carb or 0; o.carb = f end
		local l = {}; for i = 1, 3 do local q = T.pay and T.pay[i]; if q then l[#l + 1] = { q.lb, q.arm } end end; if T.extra then l[#l + 1] = { T.extra[1], T.extra[2] } end
		o.pay, o.m_pay = momento(l); o.pronto = T.pay ~= nil; o.zfw = o.opr + o.pay; o.gw = o.zfw + o.carb
		local function cg(w, m) return a.cg0 + 100 * m / (w * a.corda) end
		o.cg_zfw, o.cg, o.tgt = cg(o.zfw, o.m_pay), cg(o.gw, o.m_pay + o.m_carb), a.tgt; return o
	end
	local function autoload()
		local v = amb.stive(); if not v then return errore "NO STORES DATA" end
		T.pay = {}; for i = 1, 3 do local q = v[i]; T.pay[i] = { s = q.s, n = q.n, lb = q.lb, arm = q.arm, auto = true } end; return true
	end
	local function diverso()                      -- il carico a bordo non e' piu' quello inserito
		local v = T.pay and amb.stive(); if not v then return end; for i = 1, 3 do if T.pay[i].auto and math.abs(T.pay[i].lb - v[i].lb) > 50 then return true end end
	end
	local function avviso(d) if not T.pay then d.avviso = "PAYLOAD NOT ENTERED" elseif diverso() then d.avviso = "PAYLOAD DISAGREE" end end
	local function leggi_peso(t, arm)              -- "17240" oppure "17240/-29.9"
		local w, a = t:match "^(%d+)/?(%-?%d*%.?%d*)$"; w = tonumber(w); if not w then return errore "INVALID ENTRY" end; a = a ~= "" and tonumber(a) or arm
		if w > 75000 or not a or math.abs(a) > 60 then return errore "DATA OUT OF RANGE" end; return w, a
	end
	P.WB = { function(d)
		local o = c.pesi(); d.titolo = "WT + BAL"; pagine(d, 2); if not o then d.s[2] = "NO WEIGHT DATA"; comandi(d, "<INDEX", ""); return end
		if c.p == 1 then
			voce(d, 1, "OPR WT", "T.O. FUEL", K(o.opr), false, K(o.carb), false)
			voce(d, 2, "PAYLOAD/ARM", "GROSS WT", o.pronto and ("%s/%.1f"):format(K(o.pay), o.pay > 0 and o.m_pay / o.pay or 0) or "------", false, o.pronto and K(o.gw) or "------", true)
			voce(d, 3, "CG", "TGT CG", o.pronto and ("%.1f%% MAC"):format(o.cg) or "--.-% MAC", true, ("%.1f%%"):format(o.tgt), false); comandi(d, "<PAYLOAD", "TOLD>")
		else
			local g = c.pesi(true); voce(d, 1, "ZFW/CG", "LDG FUEL", o.pronto and ("%s/%.1f%%"):format(K(o.zfw), o.cg_zfw) or "------", true, K(g.carb), T.ldg ~= nil)
			voce(d, 2, "LDG GWT/CG", "", o.pronto and ("%s/%.1f%%"):format(K(g.gw), g.cg) or "------", true); voce(d, 3, "EXTRA WT/ARM", "MAX GWT", T.extra and ("%s/%.1f"):format(K(T.extra[1]), T.extra[2]) or "-----/----", T.extra ~= nil, K(PF.W_MAX), false); comandi(d, "<INDEX", "FUELS>")
		end
		avviso(d); if o.pronto and o.gw > PF.W_MAX then d.avviso = "GROSS WT EXCEEDS MAX" end
	end, function(k)
		local t = c.scr
		if k == 4 then c.vai(c.p == 1 and "PAY" or "IDX") elseif k == 8 then c.vai(c.p == 1 and "TIDX" or "FUELS")
		elseif c.p == 2 and k == 5 then
			if t == "DELETE" then T.ldg, c.scr = nil, ""; return end; local v = tonumber(t); if not v or v < 0 or v > 230000 then return errore "INVALID ENTRY" end; T.ldg, c.scr = v, ""
		elseif c.p == 2 and k == 3 then if t == "DELETE" then T.extra, c.scr = nil, ""; return elseif t == "" then return end; local w, a = leggi_peso(t, 0); if w then T.extra, c.scr = { w, a }, "" end end
	end }
	local BAIE = { "FWD BAY", "INT BAY", "AFT BAY" }
	P.PAY = { function(d)
		d.titolo = "PAYLOAD"
		for i = 1, 3 do local q = T.pay and T.pay[i]
			if q then voce(d, i, BAIE[i], "WT/ARM", q.n and q.n > 0 and ("%s X%d"):format(q.s, q.n) or q.auto and "EMPTY" or "MANUAL", not q.auto, ("%s/%.1f"):format(K(q.lb), q.arm), not q.auto) else voce(d, i, BAIE[i], "WT/ARM", "--------", false, "-----/----", false) end end
		comandi(d, "<WT + BAL", "AUTOLOAD>"); avviso(d)
	end, function(k)
		if k == 4 then return c.vai "WB" elseif k == 8 then if autoload() then c.scr = "" end; return end
		local i = (k - 1) % 4 + 1; local t = c.scr; if t == "" then return end; local v = amb.bracci()
		if t == "DELETE" then if not T.pay then return errore "INVALID DELETE" end; T.pay[i] = { lb = 0, arm = v[i] }; c.scr = ""; return end
		local w, a = leggi_peso(t, v[i]); if not w then return end
		if not T.pay then T.pay = {}; for j = 1, 3 do T.pay[j] = { lb = 0, arm = v[j] } end end; T.pay[i] = { lb = w, arm = a }; c.scr = ""
	end }
	local SERB = { { "F1", "TK 1", "F2", "TK 2" }, { "F3", "TK 3", "F4", "TK 4" }, { "WL", "L WING", "WR", "R WING" }, { "ML", "L MAIN", "MR", "R MAIN" } }
	P.FUELS = { function(d)
		local a = amb.pesi(); d.titolo = "FUELS"; pagine(d, 2); if not a then return end
		-- pagina 1: prima riga il BINGO, che si scrive qui (libbre; DELETE lo spegne) e vale per la pagina FUEL e per l'avviso BINGO FUEL
		if c.p == 1 then local b = amb.bingo and amb.bingo() or 0; voce(d, 1, "BINGO FUEL", "TOTAL FUEL", b > 0 and K(b) or "------", true, K(a.carb), false) end
		for k = 1, 2 do local q = SERB[c.p == 1 and k or k + 2]; voce(d, k + (c.p == 1 and 1 or 0), q[2], q[4], K(a.q[q[1]]), false, K(a.q[q[3]]), false) end
		if c.p == 2 then voce(d, 3, "", "ARM", "", false, ("%.1f"):format(a.carb > 0 and a.m_carb / a.carb or 0), false) end; comandi(d, "<WT + BAL", "PAYLOAD>")
	end, function(k)
		if k == 4 then c.vai "WB" elseif k == 8 then c.vai "PAY"
		elseif k == 1 and c.p == 1 and amb.bingo then local t = c.scr; if t == "" then local b = amb.bingo(); if b > 0 then c.scr = K(b) end; return end
			if t == "DELETE" then amb.bingo(0); c.scr = ""; return end; local n = t:match "^%d+$" and tonumber(t); if not n then return errore "INVALID ENTRY" end; if not amb.bingo(n) then return errore "DATA OUT OF RANGE" end; c.scr = "" end
	end }

	-- ------------------------------------------------ TOLD: pista e tempo
	local function componente(r, w) if not w then return 0, 0 end; return w[2] * math.cos(w[1] - r.hdg), w[2] * math.sin(w[1] - r.hdg) end      -- vento: da dove viene (rad), nodi
	local function migliore(l, w) local m, v; for _, r in ipairs(l) do local h = componente(r, w); if not v or h > v + .1 then m, v = r, h end end; return m end
	local function pista(X)                       -- scelta a mano, altrimenti quella sotto le ruote, della procedura o piu' controvento
		if X.rwy then return X.rwy end
		local a = u.apt(X.q == "to" and 1 or 2); if not a then return end; local l = amb.piste(a); if #l == 0 then return end; local w = X.vento or amb.meteo().vento
		if X.q == "to" then
			for _, r in ipairs(l) do local lat = math.abs((S.z - r.z) * math.cos(r.hdg) - (S.x - r.x) * math.sin(r.hdg)); if S.terra and lat < 40 and math.abs(N.gira(S.hdg - r.hdg)) < .3 and N.dist(S, r) < r.m + 200 then return r end end
			local n = u.pista(); for _, r in ipairs(l) do if r.n == n then return r end end
		else local n, id = N.proc(u.E(), "APP"); local pr = n and amb.procedure { n = id }; for _, p in ipairs(pr and pr.ILS or {}) do if p.n == n then for _, r in ipairs(l) do if r.n == p.rwy then return r end end end end end
		return migliore(l, w)
	end
	local function condizioni(X)                  -- valori in uso e quali sono scritti a mano
		local r, m = pista(X), amb.meteo(); local vicino = S.terra and r and N.dist(S, r) < 8000
		local o = { r = r, lun = X.lun or r and r.lun, hdg = r and r.hdg, pend = X.pend or r and r.pend, elev = r and r.elev or m.elev, rcr = X.rcr or 23, qnh = X.qnh or m.qnh }
		o.oat = X.oat or m.t - 1.98 * (o.elev - m.elev) / 1000; o.vento = X.vento or vicino and m.vento or nil; o.pa = PF.quota_pressione(o.elev, o.qnh)
		if r then o.hw, o.xw = componente(r, o.vento) else o.hw, o.xw = 0, 0 end; return o
	end
	local memoria = {}
	function c.calcola(q)                         -- decollo "to" o atterraggio "ld"; ricalcola solo quando cambia qualcosa
		local X = T[q]; if q == "to" and (not S.terra or S.cas > 15) and memoria.to then return memoria.to.o, memoria.to.k end      -- dalla corsa in poi restano i dati di decollo
		local g = c.pesi(q == "ld"); if not g or not g.pronto or g.gw < 100000 then return end
		local k = condizioni(X); local w = math.floor(g.gw / 500 + .5) * 500
		local p = { w = w, pa = math.floor(k.pa / 50 + .5) * 50, t = math.floor(k.oat + .5), vento = math.floor(k.hw + .5), pend = math.floor((k.pend or 0) * 10 + .5) / 10, rcr = k.rcr, max = T.max, antiskid = T.antiskid }
		local lun = k.lun and math.floor(k.lun); local id = table.concat({ p.w, p.pa, p.t, p.vento, p.pend, p.rcr, tostring(p.max), tostring(p.antiskid), tostring(lun), tostring(X.g3) }, " ")
		local z = memoria[q]; if z and z.id == id then z.k = k; if q == "to" and S.terra then T.v_ok = z.o ~= nil end; return z.o, k end
		local o = q == "to" and PF.decollo(p, lun) or q == "ld" and PF.atterraggio(p) or nil
		if o then o.gw = g.gw; if lun then if q == "to" then o.wmax, o.lim = PF.max_decollo(p, lun, X.g3 or 152) else o.wmax, o.lim = PF.max_atterraggio(p, lun) end end end
		memoria[q] = { id = id, o = o, k = k }; if q == "to" and S.terra then T.v_ok = o ~= nil end; return o, k
	end
	-- V1, VR e V2 per la scala della velocita' del PFD: solo se calcolate per il carico che c'e' a bordo e solo con le ruote a terra. Dopo il volo servono dati nuovi
	local giri, volo = 0, 0
	function c.velocita()
		if not S.terra then volo = volo + 1; if volo > 60 then T.v_ok = nil end; return end
		volo = 0; if not T.v_ok then return end; giri = giri + 1
		if giri % 40 == 1 then T.v_bene = not diverso(); if S.cas <= 15 and not c.calcola "to" then T.v_ok = nil end end
		local o = memoria.to and memoria.to.o; if T.v_ok and T.v_bene and o and o.v1 and not o.impossibile then return o end
	end
	local function nome(X) local r = pista(X); return r and ("%s/%s"):format(r.ap, r.n) or "-----" end
	local function leggi_pista(X, t)
		if t == "DELETE" then X.rwy = nil; return true end
		local id, n = t:match "^(%w+)/(%d%d?[LRC]?)$"; if not n then n = t:match "^%d%d?[LRC]?$" end; if not n then return errore "INVALID ENTRY" end; if #n:match "%d+" == 1 then n = "0" .. n end
		local a = id and amb.cerca(id) or not id and u.apt(X.q == "to" and 1 or 2); if a and a.tipo ~= "APT" then a = amb.aeroporto(a, 10000) end; if not a then return errore "NOT IN DATABASE" end
		for _, r in ipairs(amb.piste(a)) do if r.n == n then X.rwy = r; X.lun, X.pend = nil, nil; return true end end; return errore "RUNWAY NOT FOUND"
	end
	P.TIDX = { function(d)
		d.titolo = "TOLD INDEX"; voce(d, 1, "T.O. RWY", "LDG RWY", nome(T.to), T.to.rwy ~= nil, nome(T.ld), T.ld.rwy ~= nil)
		d.l[2], d.r[2], d.l[3], d.r[3] = "<T.O. INIT", "LDG INIT>", "<TAKEOFF DATA", "LDG DATA>"; comandi(d, "<INDEX", "WT + BAL>"); avviso(d)
	end, function(k)
		if k == 1 or k == 5 then local X = k == 1 and T.to or T.ld; if c.scr == "" then return end; if leggi_pista(X, c.scr) then c.scr = "" end
		elseif k == 2 or k == 6 then T.chi = k == 2 and "to" or "ld"; c.vai "TINI" elseif k == 3 then c.vai "TTO" elseif k == 7 then c.vai "TLD" elseif k == 4 then c.vai "IDX" elseif k == 8 then c.vai "WB" end
	end }
	local function g3(r) local a = math.floor((r - (S.decl or 0)) * 180 / math.pi + .5) % 360; return ("%03d"):format(a == 0 and 360 or a) end      -- gradi bussola MAGNETICI (vero - declinazione)
	P.TINI = { function(d)
		local X = T[T.chi]; local k = condizioni(X); d.titolo = T.chi == "to" and "TOLD INIT T.O." or "TOLD INIT LDG"; pagine(d, 2)
		if c.p == 1 then
			voce(d, 1, "RWY LENGTH", "SFC WIND", k.lun and K(k.lun) .. "FT" or "-----FT", X.lun ~= nil, k.vento and (k.vento[2] < .5 and "CALM" or ("%s*/%s"):format(g3(k.vento[1]), K(k.vento[2]))) or "---*/--", X.vento ~= nil)
			voce(d, 2, "RWY HDG", "OAT", k.hdg and g3(k.hdg) .. "*" or "---*", false, ("%s*C"):format(K(k.oat)), X.oat ~= nil)
			voce(d, 3, "SLOPE", "ALTIMETER", k.pend and ("%+.1f%%"):format(math.abs(k.pend) < .05 and 0 or k.pend) or "-.-%", X.pend ~= nil, ("%.2f"):format(k.qnh), X.qnh ~= nil)
		else
			local g = c.pesi(T.chi == "ld"); voce(d, 1, "ELEV/PA", "GROSS WT", ("%s/%s"):format(K(k.elev), K(k.pa)), false, g and g.pronto and K(g.gw) or "------", false)
			d.h[2] = due(" RCR", T.chi == "to" and "THRUST " or ""); d.l[2] = X.rcr and K(X.rcr) or ""; d.s[2] = X.rcr and "" or K(k.rcr)
			if T.chi == "to" then local a, b = u.scelta(18, { "MIL", "MAX" }, T.max and 2 or 1); d.l[2] = d.l[2] .. a:sub(#d.l[2] + 1); d.s[2] = d.s[2] .. b:sub(#d.s[2] + 1) end
			d.h[3] = " ANTI-SKID"; d.l[3], d.s[3] = u.scelta(0, { "ON", "OFF" }, T.antiskid and 1 or 2)
		end
		comandi(d, "<TOLD INDEX", T.chi == "to" and "T.O. DATA>" or "LDG DATA>"); avviso(d); if not k.r then d.avviso = "NO RUNWAY" end
	end, function(k)
		if k == 4 then return c.vai "TIDX" elseif k == 8 then return c.vai(T.chi == "to" and "TTO" or "TLD") end; local X, t = T[T.chi], c.scr
		if c.p == 2 and k == 6 and T.chi == "to" then T.max = not T.max; return elseif c.p == 2 and k == 3 then T.antiskid = not T.antiskid; return end; if t == "" then return end
		local campo = c.p == 1 and ({ [1] = "lun", [3] = "pend", [5] = "vento", [6] = "oat", [7] = "qnh" })[k] or c.p == 2 and k == 2 and "rcr"; if not campo then return errore "NOT ALLOWED" end
		if t == "DELETE" then X[campo], c.scr = nil, ""; return end
		if campo == "vento" then local a, v = t:match "^(%d%d?%d?)/(%d%d?)$"; a, v = tonumber(a), tonumber(v); if not a or a > 360 then return errore "INVALID ENTRY" end; X.vento, c.scr = { N.vero(a % 360 * math.pi / 180, S.decl), v }, ""; return end      -- direzione vento digitata MAGNETICA -> vero
		local v = tonumber(t); if not v then return errore "INVALID ENTRY" end; if campo == "qnh" then if v > 800 then v = v / 33.8639 elseif v > 2000 / 100 and v < 40 then v = v end end
		local L = ({ lun = { 1000, 20000 }, pend = { -5, 5 }, oat = { -60, 60 }, qnh = { 27, 32 }, rcr = { 2, 23 } })[campo]; if v < L[1] or v > L[2] then return errore "DATA OUT OF RANGE" end; X[campo], c.scr = v, ""
	end }
	-- ------------------------------------------------ TOLD: risultati
	local function kt(v) return v and K(v) .. "KT" or "---KT" end; local function ft(v) return v and v < 1e6 and K(v) .. "FT" or "-----FT" end
	local function traverso(k) return k and k.vento and ("%s %s"):format(k.xw < 0 and "L" or "R", kt(math.abs(k.xw))) or "---KT" end
	P.TTO = { function(d)
		local o, k = c.calcola "to"; o = o or {}; d.titolo = "TAKEOFF DATA"; pagine(d, 3); local X = T.to
		if c.p == 1 then
			voce(d, 1, "V1", "VR", kt(o.v1), true, kt(o.vr), true); voce(d, 2, "V2", "VLOF", kt(o.v2), true, kt(o.vlof), true); voce(d, 3, "VS", "X-WIND", kt(o.vs), false, traverso(k), false)
		elseif c.p == 2 then
			voce(d, 1, "CFL", "RWY LENGTH", ft(o.cfl), true, ft(k and k.lun), false); voce(d, 2, "GROUND RUN", "DIST 50FT", ft(o.corsa), true, ft(o.d50), true)
			voce(d, 3, "MAX GWT", "T.O. GWT", o.wmax and ("%s %s"):format(K(math.floor(o.wmax / 1000) * 1000), o.lim) or "------", true, o.gw and K(o.gw) or "------", false)
		else
			voce(d, 1, "3-ENG REQ", "3-ENG GRAD", K(X.g3 or 152), X.g3 ~= nil, o.grad3 and K(o.grad3) or "----", true); voce(d, 2, "100KT CHECK", "4-ENG GRAD", o.t100 and ("%.1fSEC"):format(o.t100) or "--.-SEC", true, o.grad4 and K(o.grad4) or "----", true)
			local b = X.ost; local m; if b and o.grad3 and k then m = 35 + (b[2] * 6076.1 - o.cfl) / 6076.1 * o.grad3 - (b[1] - k.elev) end
			voce(d, 3, "OBST ALT/NM", "3-ENG CLEAR", b and ("%s/%.1f"):format(K(b[1]), b[2]) or "-----/---", b ~= nil, m and ("%+.0fFT"):format(m) or "-----FT", true)
		end
		comandi(d, "<T.O. INIT", "LDG DATA>"); avviso(d)
		if T.pay and k and not k.r and not k.lun then d.avviso = "NO RUNWAY" elseif o.vr then if o.gw > PF.W_MAX then d.avviso = "GROSS WT EXCEEDS MAX" elseif o.corta then d.avviso = "CFL EXCEEDS RUNWAY" end end
	end, function(k)
		if k == 4 then T.chi = "to"; return c.vai "TINI" elseif k == 8 then return c.vai "TLD" end; local t, X = c.scr, T.to; if c.p ~= 3 or t == "" then return end
		if k == 1 then if t == "DELETE" then X.g3, c.scr = nil, ""; return end; local v = tonumber(t); if not v or v < 0 or v > 1000 then return errore "INVALID ENTRY" end; X.g3, c.scr = v, ""
		elseif k == 3 then if t == "DELETE" then X.ost, c.scr = nil, ""; return end; local a, m = t:match "^(%d+)/(%d+%.?%d*)$"; if not a then return errore "INVALID ENTRY" end; X.ost, c.scr = { tonumber(a), tonumber(m) }, "" end
	end }
	P.TLD = { function(d)
		local o, k = c.calcola "ld"; o = o or {}; d.titolo = "LANDING DATA"; pagine(d, 2)
		if c.p == 1 then voce(d, 1, "VAPP", "TOUCHDOWN", kt(o.vapp), true, kt(o.vtd), true); voce(d, 2, "VS", "X-WIND", kt(o.vs), false, traverso(k), false); voce(d, 3, "LDG RWY", "LDG GWT", nome(T.ld), T.ld.rwy ~= nil, o.gw and K(o.gw) or "------", false)
		else voce(d, 1, "DIST 50FT", "GROUND ROLL", ft(o.d50), true, ft(o.rullo), true); voce(d, 2, "RWY LENGTH", "RCR", ft(k and k.lun), false, k and K(k.rcr) or "--", T.ld.rcr ~= nil)
			voce(d, 3, "MAX GWT", "LDG FUEL", o.wmax and ("%s %s"):format(K(math.floor(o.wmax / 1000) * 1000), o.lim) or "------", true, o.gw and K(c.pesi(true).carb) or "------", T.ldg ~= nil) end
		comandi(d, "<LDG INIT", "T.O. DATA>"); avviso(d); if T.pay and k and not k.lun then d.avviso = "NO RUNWAY" elseif o.d50 and k and k.lun and o.d50 > k.lun then d.avviso = "LDG DIST EXCEEDS RUNWAY" end
	end, function(k) if k == 4 then T.chi = "ld"; c.vai "TINI" elseif k == 8 then c.vai "TTO" end end }
end
