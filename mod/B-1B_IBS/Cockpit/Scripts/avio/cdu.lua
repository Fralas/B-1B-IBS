-- CDU-900 del CNMS. Tasti e disposizione dello schermo: tesi Gates 2023, fig. C-25 (4 righe dati, titolo, informazioni, annunci, blocco note; tasti LS1-LS8).
-- Il contenuto delle singole pagine non e' pubblico. Le pagine di rotta, waypoint, SID e STAR seguono il CNI-MU del C-130J (DCS C-130J User Manual, pagg. 256-279 e 317), a richiesta dell'utente,
-- adattate a 4 righe e 8 tasti: 3 righe dati piu' quella dei comandi. La CDU non ha il tasto EXEC: EXEC sta su LS8, ERASE su LS4.
-- Schermo: d.titolo, d.pg (pagina n/m), per ogni riga k d.h[k] etichetta piccola, d.l[k] e d.r[k] dati, d.s[k] testo piccolo sulla riga dati; d.info per le pagine senza etichette; d.note blocco note.
local C = {}
local DEG = 180 / math.pi
local TASTI = { "COM", "NAV", "IFF", "M3", "STR", "FPLN", "PSN", "DIR", "1", "2", "3", "A", "B", "C", "D", "E", "F", "4", "5", "6", "G", "H", "I", "J", "K", "L",
	"7", "8", "9", "M", "N", "O", "P", "Q", "R", ".", "0", "SU", "S", "T", "U", "V", "W", "X", "-", "SX", "DX", "/", "EDIT", "IDX", "Y", "Z", "CLR", "GIU", "MSN", "DATA", "INAV", "STAT", "MARK" }
C.TASTI = TASTI      -- nell'ordine dei 59 tasti del modello
local PAGINE = { COM = 1, NAV = 1, IFF = 1, M3 = 1, STR = 1, FPLN = 1, PSN = 1, DIR = 1, IDX = 1, MSN = 1, DATA = 1, INAV = 1, STAT = 1, MARK = 1 }

function C.nuova(N, nav, amb)
	-- amb: S (stato aereo), geo(x,z)->lat,lon, metri(lat,lon)->x,z, cerca(id)->punto, vicini(n)->lista, suolo(x,z), missione()->lista, codici, stato()->righe
	local c = { pag = "IDX", scr = "", err = nil, p = 1, mod = nil, rotte = {} }
	local S = amb.S
	local function deg(a) local g = math.floor((a - (S.decl or 0)) * DEG + 0.5) % 360; return ("%03d"):format(g == 0 and 360 or g) end      -- gradi bussola MAGNETICI (vero - declinazione)
	local function nm(d) d = d / N.NM; return d < 100 and ("%.1f"):format(d) or ("%.0f"):format(d) end
	local function errore(t) c.err = t; return false end
	local function piedi(m) return m and ("%d"):format(math.floor(m * 3.28084 + 0.5)) or "-----" end

	local function punto(t)                       -- blocco note -> punto: coordinate, marca, punto del piano, aeroporto o radioassistenza
		local la, lo = N.leggi_geo(t)
		if la then
			local x, z = amb.metri(la, lo); if not x then return nil, "POSITION INVALID" end
			c.n_pos = (c.n_pos or 0) + 1; return { n = "POS" .. c.n_pos, x = x, z = z }
		end
		if t == "PPOS" then return { n = "PPOS", x = S.x, z = S.z } end
		if c.punto_aila then local p = c.punto_aila(t); if p then return p end end      -- FAF1..FAF4 dell'AILA, prima di una copia vecchia rimasta nella rotta
		for _, l in ipairs { nav.marche, c.mod and c.mod.fp or {}, nav.fp } do for _, p in ipairs(l) do if p.n == t then return p end end end
		local n, r, d = t:match "^(.-)/(%d%d?%d?)/(%d+%.?%d*)$"       -- PUNTO/RILEVAMENTO/DISTANZA
		if n then local p, e = punto(n); if not p then return nil, e end; local q = N.sposta(p, tonumber(r) / DEG, tonumber(d) * N.NM); q.n = n:sub(1, 5) .. "A"; return q end
		local p = amb.cerca(t); if p then return p end
		return nil, "NOT IN DATABASE"
	end
	c.punto = punto
	-- ------------------------------------------------ impaginazione
	local TRATTI = ("-"):rep(25)
	local function due(a, b) a, b = a or "", b or ""; return a .. (" "):rep(math.max(0, 25 - #a - #b)) .. b end
	local function pagine(d, np) c.p = N.lim(c.p, 1, np); d.pg = np > 1 and ("%d/%d"):format(c.p, np) or "" end
	local function ora(t)                         -- secondi -> HHMM:SS, come nel C-130J
		if not t or t ~= t or t < 0 then return "----:--" end
		t = math.floor(t + .5) % 86400; return ("%02d%02d:%02d"):format(math.floor(t / 3600), math.floor(t / 60) % 60, t % 60)
	end
	local function arrivo(m)                      -- distanza -> ora di arrivo (a terra la durata, se l'aereo si muove)
		if S.gs <= 20 then return ora(nil) end
		local t = m / S.gs; if t > 86399 then return ora(nil) end; return ora(t + (amb.ora and not S.terra and amb.ora() or 0))
	end
	local function vincolo(w) return ("%s/%s"):format(w.vmax and ("%3d"):format(w.vmax) or "---", w.alt and ("%05d"):format(math.max(0, math.floor(w.alt * 3.28084 + .5))) or "-----") end
	local function leggi_vincolo(w, t)
		if t == "DELETE" then w.vmax, w.alt = nil, nil; return true end
		local v, a = t:match "^(%d*)/(%d*)$"; if not v then v, a = "", t:match "^%d+$" end
		if not a or v == "" and a == "" then return false, "INVALID ENTRY" end
		v, a = tonumber(v), tonumber(a); if v and (v < 100 or v > 700) or a and a > 60000 then return false, "DATA OUT OF RANGE" end
		if v then w.vmax = v end; if a then w.alt = a / 3.28084 end; return true
	end
	local function scelta(col, voci, i, j)        -- "MAN/AUTO": la voce scelta in grande, le altre in piccolo (j: anche questa in grande)
		local g, q = (" "):rep(col), (" "):rep(col)
		for k, v in ipairs(voci) do if k > 1 then g, q = g .. " ", q .. "/" end; local si = k == i or k == j; g, q = g .. (si and v or (" "):rep(#v)), q .. (si and (" "):rep(#v) or v) end
		return g, q
	end

	-- ------------------------------------------------ rotta provvisoria
	-- Ogni modifica va su una copia (MOD): l'aereo continua sulla rotta attiva finche' non si preme EXEC. Senza rotta attiva la copia e' la rotta da attivare.
	local function E() return c.mod or nav end
	local function attiva() return #nav.fp > 0 end
	local function pref() return c.mod and attiva() and "MOD " or attiva() and "ACT " or "" end
	local CAMPI = { "n", "x", "z", "alt", "fo", "vmax", "proc", "nome", "ap", "tr" }
	local function copia_wp(w) local q = {}; for _, k in ipairs(CAMPI) do q[k] = w[k] end; return q end
	local function clona()
		local m = { fp = {}, att = nav.att, auto = nav.auto, pp = nav.pp, marche = nav.marche, base = {}, att0 = nav.fp[nav.att], da = nav.da and { x = nav.da.x, z = nav.da.z } }; m.da0 = m.da
		for i, w in ipairs(nav.fp) do m.base[i] = w; m.fp[i] = copia_wp(w); m.fp[i].orig = w end
		local h = nav.attesa; if h then for _, q in ipairs(m.fp) do if q.orig == h.wp then m.attesa = { wp = q, inb = h.inb, dx = h.dx, lato = h.lato, tempo = h.tempo, fase = h.fase }; m.at0 = m.attesa end end end
		return m
	end
	local function prova(f)                       -- f(rotta) -> esito, errore. Se non riesce non resta traccia
		local prima = c.mod; local m = clona(); if prima then m = prima end
		local ok, e = f(m); if not ok then return errore(e or "NOT ALLOWED") end
		c.mod = m; if #m.fp == 0 and not attiva() then c.mod = nil end; return true
	end
	local function superata()                     -- la rotta attiva e' stata cambiata da altrove (cursore del TSD): la copia non vale piu'
		local m = c.mod; if not m then return end
		local uguale = #m.base == #nav.fp; for i, w in ipairs(m.base) do if nav.fp[i] ~= w then uguale = false end end
		if not uguale then c.mod = nil; c.err = "MOD ERASED" end
	end
	local function esegui()
		local m = c.mod; if not m then return end; local ora_ = nav.fp[nav.att]
		if #m.base == 0 then                          -- attivazione: dal secondo punto se si parte dall'aeroporto d'origine, altrimenti diretti al primo
			if m.fp[2] and not m.fp[1].proc and N.dist(S, m.fp[1]) < 10000 then N.tratta(m, 2) elseif m.fp[1] then N.vai(m, 1, S) end
		else
			local w = m.fp[m.att]
			if m.da and m.da ~= m.da0 then m.da = { x = S.x, z = S.z }      -- diretto: conta la posizione al momento di EXEC
			elseif m.da then m.da = nav.da end
			if w and w.orig and w.orig == m.att0 and ora_ ~= m.att0 then for i, q in ipairs(m.fp) do if q.orig == ora_ then m.att, m.da = i, nav.da end end end      -- nel frattempo e' passato un punto
			if m.attesa and m.attesa == m.at0 then
				local h = nav.attesa; m.attesa = nil
				if h then for _, q in ipairs(m.fp) do if q.orig == h.wp then h.wp = q; m.attesa = h end end end
			end
		end
		for _, q in ipairs(m.fp) do q.orig = nil end
		nav.fp, nav.att, nav.da, nav.attesa, nav.auto, nav.pp = m.fp, m.att, m.da, m.attesa, m.auto, m.pp; c.mod = nil; c.hb = nil
	end
	c.esegui = esegui
	local function fondo(d, l, r)                 -- riga dei comandi
		d.h[4] = TRATTI; d.l[4], d.r[4] = l, r
		if c.mod and attiva() then d.l[4], d.r[4] = "<ERASE", "EXEC>" elseif c.mod then d.r[4] = "ACTIVATE>" end
	end
	local function fondo_tasto(k, l, r)
		if c.mod and attiva() and k == 4 then c.mod = nil; c.hb = nil elseif c.mod and k == 8 then esegui(); if c.pag ~= "HOLD" and c.pag ~= "WPT" then c.vai "LEGS"; c.p = 1 end
		elseif k == 4 and l then c.vai(l) elseif k == 8 and r then c.vai(r) end
	end
	local function trova(s, n) for i = math.max(s.att, 1), #s.fp do if s.fp[i].n == n then return i end end; for i, w in ipairs(s.fp) do if w.n == n then return i end end end
	local function dritto(p)                      -- diretto a un punto, della rotta o nuovo
		return prova(function(s)
			local i = trova(s, p.n); if i and N.dist(s.fp[i], p) < 50 then return N.vai(s, i, S) end
			i = math.max(s.att, 1); local ok, e = N.inserisci(s, i, p); if not ok then return ok, e end; return N.vai(s, i, S)
		end)
	end

	local P = {}      -- ogni pagina: disegna(d) e, se serve, tasto(k) con k = 1..8
	local MENU = { "LEGS", "MARKS", "DATA", "STAT", "FPLN", "RTL", "DAI", "PROG" }
	P.IDX = { function(d) d.titolo = "INDEX"; pagine(d, amb.prestazioni and 2 or 1); if c.p == 2 then d.l, d.r = { "<WT + BAL", "<PAYLOAD", "<FUELS", amb.pagine_aila and "<AILA" or "" }, { "TOLD>", "TAKEOFF DATA>", "LANDING DATA>", "" }; return end; d.l = { "<LEGS", "<MARK LIST", "<DATA BASE", "<STATUS" }; d.r = { "ROUTE>", "RT LIST>", "DEP/ARR>", "PROGRESS>" } end, function(k) local m = c.p == 2 and ({ "WB", "PAY", "FUELS", amb.pagine_aila and "AILA", "TIDX", "TTO", "TLD" })[k] or c.p ~= 2 and MENU[k]; if m then c.vai(m) end end }

	-- ------------------------------------------------ RTE
	local function apt(v)                         -- aeroporto agli estremi della rotta: 1 partenza, 2 arrivo
		local fp = E().fp; local p = fp[v == 1 and 1 or #fp]; if v == 2 and #fp < 2 then p = nil end
		return p and amb.aeroporto(p, 10000) or v == 1 and amb.aeroporto(S, 10000) or nil
	end
	local function pista()                        -- pista della SID inserita, oppure quella scelta a mano
		local n, a = N.proc(E(), "DEP"); local pr = n and amb.procedure { n = a }
		if pr then for _, q in ipairs(pr.SID or {}) do if q.n == n then return q.rwy ~= "" and q.rwy or nil, true end end end
		return c.rwy
	end
	local function ha_pista(q, r) for x in q.rwy:gmatch "%d+[LRC]?" do if x == r then return true end end end
	P.FPLN = { function(d)
		local s = E(); local fp = s.fp; d.titolo = pref() .. "RTE"; pagine(d, 2)
		if c.p == 1 then
			d.h[1] = due(" ORIGIN", "DEST "); d.l[1] = fp[1] and fp[1].n or "-----"; d.r[1] = fp[2] and fp[#fp].n or fp[1] and "-----" or ""
			d.h[2] = due(" RWY", "WPT SEQ "); d.r[2] = ""; local g, q = scelta(17, { "MAN", "AUTO" }, s.auto and 2 or 1); local r = pista() or "-----"; d.l[2] = r .. g:sub(#r + 1); d.s[2] = q
			d.h[3] = due("", "WP TRANS "); g, q = scelta(19, { "CP", "P-P" }, s.pp and 2 or 1); d.l[3] = "<DEP/ARR" .. g:sub(9); d.s[3] = q
			fondo(d, "<LEGS", "PROGRESS>")
		else
			d.h[1] = " RETRIEVE RTE"; d.l[1] = "----------"; d.h[2] = " STORE RTE"; d.l[2] = "----------"; d.l[3], d.r[3] = "<RT LIST", "REVERSE>"; fondo(d, "<LEGS", "PROGRESS>")
		end
	end, function(k)
		local t = c.scr
		if k == 4 or k == 8 then return fondo_tasto(k, "LEGS", "PROG") end
		if c.p == 2 then
			if k == 1 then
				if t == "" then return end; local r = c.rotta(t); if not r then return errore "NOT IN DATABASE" end
				if #r.fp == 0 then return errore "NO MISSION DATA" end
				if prova(function(s) s.fp = {}; for i, w in ipairs(r.fp) do s.fp[i] = copia_wp(w) end; s.att, s.da, s.attesa = math.min(2, #s.fp), nil, nil; if r.auto ~= nil then s.auto, s.pp = r.auto, r.pp end; return true end) then c.scr, c.p = "", 1 end
			elseif k == 2 then
				if t == "" then return elseif #t > 10 or t == "DELETE" then return errore "INVALID ENTRY" elseif c.rotta(t) then return errore "ROUTE ALREADY EXISTS" end
				local s = E(); if #s.fp == 0 then return errore "NO ACTIVE ROUTE" elseif #c.rotte >= 23 then return errore "ROUTE LIST FULL" end
				local r = { n = t, fp = {}, auto = s.auto, pp = s.pp }; for i, w in ipairs(s.fp) do r.fp[i] = copia_wp(w) end; c.rotte[#c.rotte + 1] = r; c.scr = ""
			elseif k == 3 then c.vai "RTL" elseif k == 7 then if #E().fp == 0 then return errore "NO ACTIVE ROUTE" end; prova(function(s) N.inverti(s, S); return true end) end
			return
		end
		if k == 1 or k == 5 then
			local fp = E().fp
			if t == "" then local w = fp[k == 1 and 1 or 2] and fp[k == 1 and 1 or #fp]; if w then c.scr = w.n end; return end
			if k == 5 and #fp == 0 then return errore "ENTER ORIGIN" end
			if t == "DELETE" then
				if k == 1 and S.terra == false then return errore "NOT ALLOWED" end; if k == 5 and #fp < 2 then return errore "INVALID DELETE" end
				if prova(function(s) if k == 1 then s.fp, s.att, s.da, s.attesa = {}, 0, nil, nil else N.togli_proc(s, "APP", S); local u = s.fp[#s.fp].proc; N.togli_proc(s, "ARR", S); if not u and #s.fp > 1 then return N.cancella(s, #s.fp) end end; return true end) then c.scr = "" end; return
			end
			local p, e = punto(t); if not p then return errore(e) end
			if prova(function(s)
				if k == 1 then if #s.fp == 0 then return N.inserisci(s, 1, p) end; N.togli_proc(s, "DEP", S); c.rwy = nil
					local w = s.fp[1]; if not w or w.proc then return N.inserisci(s, 1, p) end
					w.n, w.x, w.z, w.alt, w.vmax, w.fo = p.n, p.x, p.z, p.alt, nil, nil; return true end
				N.togli_proc(s, "APP", S); local u = s.fp[#s.fp] and s.fp[#s.fp].proc; N.togli_proc(s, "ARR", S)      -- una destinazione nuova toglie STAR e avvicinamento
				if u or #s.fp < 2 then return N.inserisci(s, #s.fp + 1, p) end
				local w = s.fp[#s.fp]; w.n, w.x, w.z, w.alt, w.vmax, w.fo = p.n, p.x, p.z, p.alt, nil, nil; return true
			end) then c.ultimo, c.scr = t, "" end
		elseif k == 2 then
			if t == "" then local r = pista(); if r then c.scr = r end; return elseif t == "DELETE" then c.rwy, c.scr = nil, ""; return end
			local _, sid = pista(); local a = apt(1); local pr = a and amb.procedure(a); local si, no
			for _, q in ipairs(pr and pr.SID or {}) do if ha_pista(q, t) then si = true; if sid and q.n == N.proc(E(), "DEP") then no = true end end end
			if not si then return errore "RUNWAY NOT FOUND" elseif sid and not no then return errore "RUNWAY N/A FOR SID" end; c.rwy, c.scr = t, ""
		elseif k == 6 then prova(function(s) s.auto = not s.auto; return true end)
		elseif k == 7 then prova(function(s) s.pp = not s.pp; return true end)
		elseif k == 3 then c.vai "DAI" end
	end }
	function c.rotta(n)
		if n == "MISSION" then return { n = n, fp = amb.missione() } end
		for _, r in ipairs(c.rotte) do if r.n == n then return r end end
	end
	P.RTL = { function(d)
		d.titolo = "STORED ROUTE LIST"; pagine(d, math.max(1, math.ceil((#c.rotte + 1) / 6)))
		for k = 1, 6 do local i = (c.p - 1) * 6 + k - 1; local n = i == 0 and "MISSION" or c.rotte[i] and c.rotte[i].n; if n then if k <= 3 then d.l[k] = n else d.r[k - 3] = n end end end
		d.h[4] = TRATTI; d.l[4], d.r[4] = "<INDEX", "ROUTE>"
	end, function(k)
		if k == 4 then return c.vai "IDX" elseif k == 8 then c.vai "FPLN"; c.p = 2; return end
		local i = (c.p - 1) * 6 + (k > 4 and k - 2 or k) - 1; local r = c.rotte[i]
		if c.scr == "DELETE" then if not r then return errore "INVALID DELETE" end; table.remove(c.rotte, i); c.scr = "" elseif i == 0 then c.scr = "MISSION" elseif r then c.scr = r.n end
	end }
	P.MSN = P.RTL

	-- ------------------------------------------------ LEGS
	local GRUPPO = { DEP = "DEP", ARR = "ARR", APP = "APPR" }
	local function inizio() local s = E(); return attiva() and math.max(s.att, 1) or 1 end      -- la lista comincia dal punto attivo; quelli passati stanno nelle pagine HIST
	local function riga(k)                        -- indice del punto sulla riga k della pagina c.p (c.p <= 0: storia, il piu' recente in basso)
		local a = inizio(); if c.p >= 1 then return a + (c.p - 1) * 3 + k - 1 end; return a - 1 + c.p * 3 - (3 - k)
	end
	local function legs(d)
		local s = E(); local a, n = inizio(), #s.fp; local st, np = math.ceil((a - 1) / 3), math.max(1, math.ceil((n - a + 2) / 3)); c.p = N.lim(c.p, 1 - st, np)
		d.titolo = pref() .. (c.p < 1 and "LEGS HIST" or "LEGS"); d.pg = ("%d/%d"):format(st + c.p, st + np)
		for k = 1, 3 do
			local i = riga(k); local w = s.fp[i]
			if w then
				local da = i == a and attiva() and S or s.fp[i - 1] or S; local m = 0
				if i >= a then m = N.dist(S, s.fp[a]); for j = a + 1, i do m = m + N.dist(s.fp[j - 1], s.fp[j]) end end
				local dir = s.attesa and s.attesa.wp == w and "HOLD" or GRUPPO[w.proc] or "DIR"
				d.h[k] = ("%-6s%s* %4sNM %7s"):format(dir, deg(N.brg(da, w)), nm(N.dist(da, w)):sub(1, 4), i >= a and arrivo(m) or w.ata and ora(w.ata) or "----:--")
				d.l[k] = w.n; if w.proc then d.s[k] = due("", vincolo(w)) else d.r[k] = vincolo(w) end
			elseif i == n + 1 and c.p >= 1 then d.l[k] = "-----" end
		end
	end
	local function legs_tasto(k)
		local i = riga((k - 1) % 4 + 1); local s, t = E(), c.scr; local w = s.fp[i]
		if k > 4 then
			if not w then return end; if t == "" then c.sel = i; return c.vai "WPT" end
			if prova(function(m) return leggi_vincolo(m.fp[i], t) end) then c.scr = "" end; return
		end
		if t == "" then if w then c.scr = w.n end; return end
		if c.p < 1 then return errore "NOT ALLOWED" end
		if t == "DELETE" then if not w then return errore "INVALID DELETE" end; if prova(function(m) return N.cancella(m, i) end) then c.scr = "" end; return end
		if i > #s.fp + 1 then i = #s.fp + 1 end
		local p, e = punto(t); if not p then return errore(e) end
		if prova(function(m)
			local prima = attiva() and i == m.att and m.fp[i]; local ok, e2 = N.inserisci(m, i, p); if not ok then return ok, e2 end
			if prima then if S.terra then N.tratta(m, i) else N.vai(m, i, S) end end; return true      -- davanti al punto attivo: diventa lui quello attivo
		end) then c.ultimo, c.scr = t, "" end
	end
	P.LEGS = { function(d) legs(d); local h = nav.attesa; fondo(d, h and h.fase and "<EXIT HOLD" or "<PROGRESS", "ROUTE>") end, function(k)
		if k == 4 and not (c.mod and attiva()) and nav.attesa and nav.attesa.fase then return c.esci_attesa() end
		if k == 4 or k == 8 then return fondo_tasto(k, "PROG", "FPLN") end; return legs_tasto(k)
	end }
	P.DIR = { function(d) legs(d); d.titolo = d.titolo; d.h[4] = "DIRECT TO-----INTC LEG TO"; d.l[4], d.r[4] = "-----", "-----" end, function(k)
		if k ~= 4 and k ~= 8 then local w = E().fp[riga((k - 1) % 4 + 1)]; if w then c.scr = w.n end; return end
		if c.scr == "" or c.scr == "DELETE" then return errore "SELECT OR ENTER WPT" end
		local i = trova(E(), c.scr); local ok
		if k == 8 then if not i then return errore "WAYPOINT NOT FOUND" end; ok = prova(function(s) return N.tratta(s, i) end)
		else local p, e = i and E().fp[i]; if not p then p, e = punto(c.scr) end; if not p then return errore(e) end; ok = dritto(p) end
		if ok then c.ultimo, c.scr = c.scr, ""; c.vai "LEGS"; c.p = 1 end
	end }

	-- ------------------------------------------------ WAYPOINT DATA
	P.WPT = { function(d)
		local s = E(); local i = c.sel or 0; local w = s.fp[i]; d.titolo = ((i == s.att and attiva()) and "ACT " or "") .. "WAYPOINT DATA"; pagine(d, 2)
		if not w then d.l[1] = "NO WAYPOINT"; fondo(d, "<LEGS", ""); return end
		local a = inizio(); local da = i == a and attiva() and S or s.fp[i - 1] or S; local m; if i >= a then m = N.dist(S, s.fp[a]); for j = a + 1, i do m = m + N.dist(s.fp[j - 1], s.fp[j]) end end
		d.l[1] = w.n
		if c.p == 1 then
			d.h[1] = due(" IDENT     TYPE", "TOA "); d.s[1] = (" "):rep(11) .. (s.attesa and s.attesa.wp == w and "HOLD" or "WPT"); d.r[1] = arrivo(m or -1)
			local la, lo = amb.geo(w.x, w.z); d.h[2] = " POSITION"; if la then local x, y = N.geo(la, lo); d.l[2] = x .. " " .. y end
			d.h[3] = due("", "SPD/ALT "); d.l[3], d.r[3] = "<HOLD", vincolo(w)
		else
			d.h[1] = due(" IDENT", "ETE "); d.r[1] = m and S.gs > 20 and m / S.gs < 86400 and ora(m / S.gs) or "----:--"
			d.h[2] = due(" WP TRANS", "LEG/DTG "); local eff = N.sorvola(s, w) and 3 or 2; local g, q = scelta(0, { "DEF", "CP", "P-P" }, w.tr == "CP" and 2 or w.tr == "P-P" and 3 or 1, eff); d.l[2], d.s[2] = g, q; d.r[2] = ("%s/%s"):format(nm(N.dist(da, w)), m and nm(m) or "---")
			d.h[3] = due(" PROCEDURE", "ELEV "); d.l[3] = w.proc and w.nome or "-----"; d.r[3] = piedi(amb.quota and amb.quota(w.x, w.z)) .. "FT"
		end
		fondo(d, "<LEGS", "")
	end, function(k)
		if k == 4 or k == 8 then return fondo_tasto(k, "LEGS") end
		local i = c.sel or 0; local w = E().fp[i]; if not w then return end; local t = c.scr
		if k == 1 then
			if t == "" then c.scr = w.n; return elseif t == "DELETE" or #t > 8 or w.proc then return errore(w.proc and "NOT ALLOWED" or "INVALID ENTRY") end
			if prova(function(s) s.fp[i].n = t; return true end) then c.scr = "" end
		elseif c.p == 1 and k == 3 then c.vai "HOLD"
		elseif c.p == 1 and k == 7 and t ~= "" then if prova(function(s) return leggi_vincolo(s.fp[i], t) end) then c.scr = "" end
		elseif c.p == 2 and k == 2 then prova(function(s) local q = s.fp[i]; q.tr = not q.tr and "CP" or q.tr == "CP" and "P-P" or nil; return true end) end
	end }

	-- ------------------------------------------------ RTE HOLD
	local function bozza()
		local s = E(); local i = c.sel and s.fp[c.sel] and c.sel or s.att; local h, w = s.attesa, s.fp[i]
		if h and h.wp == w then c.hb = { i = i, inb = h.inb, dx = h.dx, lato = h.lato, tempo = h.tempo }
		elseif not c.hb or c.hb.i ~= i then c.hb = { i = i, inb = w and N.brg(i > 1 and s.fp[i - 1] or S, w) or 0, dx = true, lato = 10 * N.NM, tempo = false } end
		return c.hb, w
	end
	local QUAD = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
	function c.esci_attesa()
		return prova(function(s) local h = s.attesa; if not h then return false, "NO HOLD" end; local i = trova(s, h.wp.n); for j, w in ipairs(s.fp) do if w == h.wp then i = j end end; s.attesa = nil
			if h.fase then if s.fp[i + 1] then return N.tratta(s, i + 1) else return N.vai(s, i, S) end end; return true end)
	end
	P.HOLD = { function(d)
		local b, w = bozza(); d.titolo = pref() .. "RTE HOLD"; if not w then d.l[1] = "NO WAYPOINT"; fondo(d, "<LEGS", ""); return end
		local s = E(); local mio = s.attesa and s.attesa.wp == w; local rad_ = (b.inb * DEG + 180) % 360; local v = S.gs > 60 and S.gs or 200
		d.h[1] = due(" FIX", "FIX ETA "); d.l[1] = w.n; local a = inizio(); local m; if b.i >= a then m = N.dist(S, s.fp[a]); for j = a + 1, b.i do m = m + N.dist(s.fp[j - 1], s.fp[j]) end end; d.r[1] = arrivo(m or -1)
		d.h[2] = due(" QUAD/RADIAL", "LEG TIME "); d.l[2] = ("%-2s/%s*"):format(QUAD[math.floor(((rad_ - (S.decl or 0) * DEG) % 360 + 22.5) / 45) % 8 + 1], deg(rad_ / DEG))      -- quadrante e radiale MAGNETICI
		local t = b.tempo and b.lato or b.lato / v; d.r[2] = ("%02d:%02d"):format(math.floor(t / 60), math.floor(t % 60))
		d.h[3] = due(" INBD CRS/DIR", "LEG DIST "); d.l[3] = ("%s*/%s TURN"):format(deg(b.inb), b.dx and "R" or "L"); d.r[3] = nm(b.tempo and b.lato * v or b.lato) .. "NM"
		fondo(d, "<LEGS", mio and "DELETE HOLD>" or "HOLD ARM>")
		if not mio then d.r[4] = "HOLD ARM>" elseif not c.mod and nav.attesa.fase then d.l[4] = "<EXIT NOW" end
	end, function(k)
		local b, w = bozza(); local t = c.scr; local s = E(); local mio = w and s.attesa and s.attesa.wp == w
		if k == 4 then if mio and not c.mod and nav.attesa.fase then return c.esci_attesa() end; return fondo_tasto(4, "LEGS") end
		if not w then return errore "NO WAYPOINT" end
		local function metti() if mio then return prova(function(m) return N.attesa(m, b.i, b.inb, b.dx, b.lato, b.tempo) end) end; c.hb = b end
		if k == 8 then
			if not mio then return prova(function(m) return N.attesa(m, b.i, b.inb, b.dx, b.lato, b.tempo) end) elseif c.mod then return esegui() end; return c.esci_attesa()
		elseif k == 1 then if t == "" then c.scr = w.n; return end; local i = trova(s, t); if not i then return errore "WAYPOINT NOT FOUND" end; c.sel, c.hb, c.scr = i, nil, ""
		elseif k == 2 then
			local r; for i, q in ipairs(QUAD) do if q == t then r = (i - 1) * 45 end end; r = r or tonumber(t); if not r or r < 0 or r > 360 then return errore "INVALID ENTRY" end; b.inb, c.scr = N.vero((r + 180) % 360 / DEG, S.decl), ""; metti()      -- radiale digitata MAGNETICA -> inbound vero
		elseif k == 3 then
			local g, v = t:match "^(%d*)/?([LR]?)$"; if t == "" then v = b.dx and "L" or "R"; g = "" end; if not g or g == "" and v == "" or g ~= "" and tonumber(g) > 360 then return errore "INVALID ENTRY" end
			if g ~= "" then b.inb = N.vero(tonumber(g) % 360 / DEG, S.decl) end; if v ~= "" then b.dx = v == "R" end; c.scr = ""; metti()      -- INBD CRS digitata MAGNETICA -> vero
		elseif k == 6 or k == 7 then
			local v = tonumber(t); if not v or v <= 0 or v > (k == 6 and 15 or 60) then return errore "DATA OUT OF RANGE" end; b.tempo = k == 6; b.lato, c.scr = v * (k == 6 and 60 or N.NM), ""; metti()
		end
	end }

	-- ------------------------------------------------ PROGRESS
	P.PROG = { function(d)
		d.titolo = "PROGRESS"; pagine(d, 2); local F = "%-7s%5s %7s%5s"
		if c.p == 1 then
			local w, w2, u = nav.fp[nav.att], nav.fp[nav.att + 1], nav.fp[#nav.fp]; local v, ff = S.gs > 20 and S.gs or nil, S.flusso or 0
			local function voce(k, t, q, m) d.h[k] = F:format(t, k == 1 and "ALT" or "DTG", k == 1 and "ATA" or "ETA", "FUEL"); if q then d.l[k] = q.n:sub(1, 7); d.s[k] = F:format("", nm(m), arrivo(m), v and ff > 0 and ("%.0f"):format(math.max(0, (S.carb or 0) - m / v * ff) / 1000) or "---") else d.l[k] = "-----" end end
			voce(1, " LAST"); local l = c.passato; if l then d.l[1] = l.n:sub(1, 7); d.s[1] = F:format("", piedi(l.alt), ora(l.t), ("%.0f"):format(l.carb / 1000)) end
			voce(2, " TO", w, nav.dist); voce(3, " NEXT", w2, w2 and nav.dist + N.dist(w, w2)); voce(4, " DEST", u, N.totale(nav, S))
		else
			local ve, vv = S.vento, 0; local h, x, tas = 0, 0, S.gs
			if ve then vv = ve[2]; h, x = vv * math.cos(ve[1] - S.hdg), vv * math.sin(ve[1] - S.hdg); local ax, az = S.gs * math.cos(S.trk) + vv * math.cos(ve[1]), S.gs * math.sin(S.trk) + vv * math.sin(ve[1]); tas = math.sqrt(ax * ax + az * az) end
			local K, w = 1.94384, nav.fp[nav.att]
			d.h[1] = due(h < 0 and " T/WIND    WIND" or " H/WIND    WIND", "X/WIND "); d.l[1] = ve and ("%.0fKT"):format(math.abs(h) * K) or "---KT"; d.s[1] = (" "):rep(9) .. (ve and ("%s*/%.0f"):format(deg(ve[1]), vv * K) or "---*/--"); d.r[1] = ve and ("%s %.0fKT"):format(x < 0 and "L" or "R", math.abs(x) * K) or "---KT"
			d.h[2] = due(" XTK ERROR", "VTK ERROR "); d.l[2] = w and ("%s %sNM"):format(nav.xtk >= 0 and "R" or "L", nm(math.abs(nav.xtk))) or "-----"; d.r[2] = w and w.alt and S.alt and ("%+.0fFT"):format((S.alt - w.alt) * 3.28084) or "-----"
			d.h[3] = due(" TAS", "GS "); d.l[3], d.r[3] = ("%.0fKT"):format(tas * K), ("%.0fKT"):format(S.gs * K); d.h[4] = TRATTI; d.l[4], d.r[4] = "<LEGS", "LEG STEER>"
		end
	end, function(k) if c.p == 2 and k == 4 then c.vai "LEGS" elseif c.p == 2 and k == 8 then c.vai "STR" end end }
	P.STR = { function(d)
		local w = nav.fp[nav.att]; d.titolo = "LEG STEER"
		if not w then d.l[1] = "NO ACTIVE WAYPOINT"; return end
		d.h[1] = due(" TO", "BRG/DIST "); d.l[1] = w.n; d.r[1] = ("%s*/%s"):format(deg(nav.brg), nm(nav.dist))
		d.h[2] = due(" DTK", "XTK "); d.l[2] = deg(nav.dtk) .. "*"; d.r[2] = ("%s %s"):format(nav.xtk >= 0 and "R" or "L", nm(math.abs(nav.xtk)))
		d.h[3] = due(" ETE", "WPT SEQ "); local g, q = scelta(17, { "MAN", "AUTO" }, nav.auto and 2 or 1); d.l[3] = N.hms(S.gs > 20 and nav.dist / S.gs or nil) .. g:sub(9); d.s[3] = q
		d.h[4] = TRATTI; d.l[4], d.r[4] = "<HOLD", "NEXT LEG>"
	end, function(k)
		if k == 7 then nav.auto = not nav.auto; if c.mod then c.mod.auto = nav.auto end elseif k == 4 then c.vai "HOLD"
		elseif k == 8 then local ok = N.tratta(nav, nav.att + 1); if not ok then return errore "END OF FLIGHT PLAN" end end
	end }
	P.PSN = { function(d)
		d.titolo = "POSITION"; local la, lo = amb.geo(S.x, S.z); d.h[1] = due(" INS/GPS POS"); if la then local x, y = N.geo(la, lo); d.l[1] = x .. " " .. y end
		d.h[2] = due(" ALT", "GS "); d.l[2] = piedi(S.alt); d.r[2] = ("%.0f"):format(S.gs * 1.94384); d.h[3] = due(" TRK", "HDG "); d.l[3] = deg(S.trk) .. "*"; d.r[3] = deg(S.hdg) .. "*"
		d.h[4] = " WIND"; d.l[4] = S.vento and ("%s*/%.0f"):format(deg(S.vento[1]), S.vento[2] * 1.94384) or "---*/--"; d.r[4] = "MARK>"
	end, function(k) if k == 8 then N.marca(nav, S, S.alt); c.vai "MARKS" end end }
	P.INAV = P.PSN
	P.NAV = { function(d)
		d.titolo = "NAVIGATION"; d.h[1] = " SOURCE " .. amb.sorgente(); d.l = { "<LEG STEER", "<POSITION", "<HOLD", "<PROGRESS" }; d.r = { "ROUTE>", "DIRECT TO>", "NEAREST>", "MARK LIST>" }
	end, function(k) c.vai(({ "STR", "PSN", "HOLD", "PROG", "FPLN", "DIR", "NEAR", "MARKS" })[k]) end }

	-- ------------------------------------------------ DEP/ARR: SID, STAR, transizioni ILS e punti visuali (procedure.lua), solo quelli con una fonte vera
	-- Il manuale del C-130J cita DEP/ARR INDEX, SID REVIEW e STAR REVIEW ma non le mostra: la disposizione e' nostra.
	local GR = { SID = "DEP", EXIT = "DEP", STAR = "ARR", ENTRY = "ARR", ILS = "APP" }
	local ETI = { SID = "SID", EXIT = "VIS EXIT", STAR = "STAR", ENTRY = "VIS ENTRY", ILS = "APPR" }
	P.DAI = { function(d)
		d.titolo = pref() .. "DEP/ARR INDEX"; for v = 1, 2 do local a = apt(v); if a then d.l[v], d.r[v] = ("<DEP      %s"):format(a.n), "ARR>" end end
		d.h[3] = "          OTHER"; d.l[3], d.r[3] = "<DEP      -----", "ARR>"; fondo(d, "<LEGS", "ROUTE>")
	end, function(k)
		if k == 4 or k == 8 then return fondo_tasto(k, "LEGS", "FPLN") end
		local v = (k - 1) % 4 + 1; local a
		if v < 3 then a = apt(v); if not a then return errore "NO AIRPORT" end
		else local t = c.scr; if t == "" or t == "DELETE" then return errore "ENTER AIRPORT" end; a = amb.cerca(t); a = a and (a.tipo == "APT" and a or amb.aeroporto(a, 10000)); if not a then return errore "NOT IN DATABASE" end; c.scr = "" end
		c.ps = { ap = a, dep = k <= 4 }; c.vai "PSEL"
	end }
	local function liste()                        -- a sinistra SID o STAR, a destra uscite visuali o avvicinamenti; gli ingressi visuali dopo le STAR
		local q = c.ps; local pr = amb.procedure(q.ap) or {}; local s, r = {}, {}
		if q.dep then for _, p in ipairs(pr.SID or {}) do if not c.rwy or ha_pista(p, c.rwy) then s[#s + 1] = { "SID", p } end end; for _, p in ipairs(pr.EXIT or {}) do r[#r + 1] = { "EXIT", p } end
		else for _, t in ipairs { "STAR", "ENTRY" } do for _, p in ipairs(pr[t] or {}) do s[#s + 1] = { t, p } end end; for _, p in ipairs(pr.ILS or {}) do r[#r + 1] = { "ILS", p } end end
		return s, r, pr.max
	end
	P.PSEL = { function(d)
		local q = c.ps; if not q then d.titolo = "DEP/ARR"; return end
		local s, r = liste(); d.titolo = pref() .. q.ap.n .. (q.dep and " DEPARTURES" or " ARRIVALS"); pagine(d, math.max(1, math.ceil(math.max(#s, #r) / 3)))
		if #s + #r == 0 then d.s[2] = "NO PROCEDURES IN DATABASE" end
		for k = 1, 3 do
			local i = (c.p - 1) * 3 + k; local a, b = s[i], r[i]; local function eti(x) return x and ETI[x[1]] .. (x[2].rwy ~= "" and " " .. x[2].rwy or "") or "" end
			local function sel(x) local n, o = N.proc(E(), GR[x[1]]); return n == x[2].n and o == q.ap.n end
			d.h[k] = due(a and " " .. eti(a), b and eti(b) .. " "); d.l[k] = a and "<" .. a[2].n or ""; d.r[k] = b and b[2].n .. ">" or ""; local sa, sb = a and sel(a), b and sel(b)
			if sa or sb then d.s[k] = due(sa and (" "):rep(#d.l[k]) .. "*SEL*" or "", sb and "*SEL*" .. (" "):rep(#d.r[k]) or "") end
		end
		d.h[4] = TRATTI; d.l[4], d.r[4] = "<INDEX", "ROUTE>"
	end, function(k)
		if k == 4 then return c.vai "DAI" elseif k == 8 then return c.vai "FPLN" end; local q = c.ps; if not q then return end
		local s, r, max_ = liste(); local x = (k < 4 and s or r)[(c.p - 1) * 3 + (k - 1) % 4 + 1]
		if c.scr == "DELETE" then
			local g = x and GR[x[1]] or q.dep and "DEP" or k < 4 and "ARR" or "APP"; if not N.proc(E(), g) then return errore "INVALID DELETE" end
			if prova(function(m) return N.togli_proc(m, g, S) end) then c.scr = "" end; return
		end
		if not x then return errore(("NO %s DATA %s"):format(q.dep and (k < 4 and "SID" or "VIS") or k < 4 and "STAR" or "APPR", q.ap.n)) end
		q.tipo, q.scelta, q.max = x[1], x[2], max_; c.vai "PVED"
	end }
	P.PVED = { function(d)
		local q = c.ps; local p = q and q.scelta; if not p then d.titolo = "DEP/ARR"; return end
		d.titolo = ("%s %s%s"):format(({ SID = "SID", STAR = "STAR", ILS = "APPR" })[q.tipo] or "VIS", p.n, p.rwy ~= "" and " RWY " .. p.rwy or ""); if #d.titolo > 19 then d.titolo = p.n .. (p.rwy ~= "" and " RWY " .. p.rwy or "") end; pagine(d, math.ceil(#p / 3))
		for k = 1, 3 do local w = p[(c.p - 1) * 3 + k]; if w then
			local pr = p[(c.p - 1) * 3 + k - 1]; local x1, z1 = amb.metri(w.la, w.lo); local x0, z0; if pr then x0, z0 = amb.metri(pr.la, pr.lo) end
			d.h[k] = x0 and x1 and ("%-7s%s* %4sNM"):format(w.fo and "FLYOVER" or "DIR", deg(N.brg({ x = x0, z = z0 }, { x = x1, z = z1 })), nm(N.dist({ x = x0, z = z0 }, { x = x1, z = z1 })):sub(1, 4)) or w.fo and "FLYOVER" or "DIR"
			d.l[k] = w.n; d.r[k] = vincolo(w) end end
		d.h[4] = TRATTI; d.l[4], d.r[4] = q.dep and "<DEP" or "<ARR", "SELECT>"
		d.avviso = (q.tipo == "EXIT" or q.tipo == "ENTRY") and ("VISUAL ONLY,MAX %d FT"):format(q.max or 0) or nil
	end, function(k)
		local q = c.ps; local p = q and q.scelta; if not p then return c.vai "DAI" end
		if k == 4 then c.vai "PSEL" elseif k == 8 then
			local l = {}; for i, w in ipairs(p) do local x, z = amb.metri(w.la, w.lo); if not x then return errore "POSITION INVALID" end; l[i] = { n = w.n, x = x, z = z, alt = w.alt, fo = w.fo, vmax = w.vmax } end
			local dove; if prova(function(s) local ok, i = N.metti_proc(s, GR[q.tipo], p.n, q.ap, l, S); dove = i; return ok, i end) then c.vai "LEGS"; c.p = math.floor((dove - inizio()) / 3) + 1 end
		end
	end }

	-- ------------------------------------------------ liste
	P.MARKS = { function(d)
		d.titolo = "MARK LIST"; pagine(d, math.max(1, math.ceil(#nav.marche / 4))); if #nav.marche == 0 then d.l[1] = "NO MARKS" end
		for k = 1, 4 do local m = nav.marche[#nav.marche + 1 - ((c.p - 1) * 4 + k)]; if m then
			local la, lo = amb.geo(m.x, m.z); if la then local x, y = N.geo(la, lo); d.h[k] = due("", x .. " " .. y) end; d.l[k] = m.n; d.r[k] = ("%s*/%s DIR>"):format(deg(N.brg(S, m)), nm(N.dist(S, m))) end end
	end, function(k)
		local j = #nav.marche + 1 - ((c.p - 1) * 4 + (k - 1) % 4 + 1); local m = nav.marche[j]; if not m then return end
		if c.scr == "DELETE" then table.remove(nav.marche, j); c.scr = ""
		elseif k <= 4 then c.scr = m.n elseif dritto(m) then c.vai "LEGS"; c.p = 1 end
	end }
	P.NEAR = { function(d)
		local l = amb.vicini(20); d.titolo = "NEAREST"; pagine(d, math.max(1, math.ceil(#l / 4)))
		for k = 1, 4 do local m = l[(c.p - 1) * 4 + k]; if m then d.h[k] = " " .. (m.tipo or ""); d.l[k] = m.n; d.r[k] = ("%s*/%s"):format(deg(N.brg(S, m)), nm(N.dist(S, m))) end end
	end, function(k) local m = amb.vicini(20)[(c.p - 1) * 4 + (k - 1) % 4 + 1]; if m then c.scr = m.n end end }
	P.DATA = { function(d)
		d.titolo = "NAV DATA"; local b = c.db; d.h[1] = due(" IDENT", b and b.tipo and b.tipo .. " "); d.l[1] = b and b.n or "-----"; d.r[4] = "NEAREST>"
		if b then
			d.s[1] = due("", amb.radio(b):sub(1, 25 - #b.n - 1)); local la, lo = amb.geo(b.x, b.z); d.h[2] = " POSITION"; if la then local x, y = N.geo(la, lo); d.l[2] = x .. " " .. y end
			d.h[3] = due(" ELEV", "BRG/DIST "); d.l[3] = piedi(b.alt); d.r[3] = ("%s*/%s"):format(deg(N.brg(S, b)), nm(N.dist(S, b))); d.l[4] = "<COPY IDENT"
		end
	end, function(k)
		if k == 1 and c.scr ~= "" then local p, e = punto(c.scr); if not p then return errore(e) end; c.db, c.scr = p, "" elseif k == 4 and c.db then c.scr = c.db.n elseif k == 8 then c.vai "NEAR" end
	end }
	P.STAT = { function(d) d.titolo = "SYSTEM STATUS"; d.l, d.r = {}, {}; for i, t in ipairs(amb.stato()) do if i <= 4 then d.l[i] = t[1]; d.r[i] = t[2] end end; d.info = "CNMS" end }
	P.IFF = { function(d) amb.com.iff(d) end }
	P.M3 = P.IFF
	P.COM = { function(d) pagine(d, amb.com.com2 and 2 or 1); if c.p == 2 then return amb.com.com2(d) end; amb.com.com(d) end, function(k)          -- LS1 frequenza manuale, LS2 canale, LS6 frequenza del canale
		if c.p == 2 then local ok, m = amb.com.com2_tasto(k, c.scr); if ok == nil then return errore(m) end; if ok and k ~= 3 then c.scr = "" end; return end      -- seconda facciata: UHF 2 (apparati.lua), LS3 cambia il modo
		if k ~= 1 and k ~= 2 and k ~= 6 or c.scr == "" then return end
		local ok, m = amb.com.com_tasto(k, c.scr); if not ok then return errore(m) end; c.scr = ""
	end }

	if amb.prestazioni then amb.pagine_prestazioni(P, c, { due = due, errore = errore, pagine = pagine, TRATTI = TRATTI, scelta = scelta, apt = apt, pista = pista, E = E }, amb, N, nav, S) end      -- WT + BAL e TOLD: cdu_prest.lua
	if amb.pagine_aila then amb.pagine_aila(P, c, { due = due, errore = errore, pagine = pagine, TRATTI = TRATTI }, amb, N, nav, S) end      -- AILA: cdu_aila.lua
	function c.vai(p) if p ~= c.pag then c.p = 1; if p == "HOLD" and c.pag ~= "WPT" then c.sel = nil end; c.hb = nil end; c.pag = p end
	function c.tasto(t)
		superata()
		if c.err then c.err = nil; if t == "CLR" then return end end
		if t == "MARK" then local m = N.marca(nav, S, S.alt); c.vai "MARKS"; c.p = 1; c.nota = m.n
		elseif t == "FPLN" then if c.pag == "FPLN" then c.vai "LEGS" else c.vai "FPLN" end; c.p = 1      -- una volta RTE, due volte LEGS
		elseif t == "DIR" then if #E().fp == 0 then return errore "NO ACTIVE ROUTE" end; c.vai "DIR"; c.p = 1
		elseif PAGINE[t] then if t == "IDX" then c.p = 1 end; c.vai(t)
		elseif t == "CLR" then if c.scr == "" then c.scr = "DELETE" elseif c.scr == "DELETE" then c.scr = "" else c.scr = c.scr:sub(1, -2) end
		elseif t == "SU" then c.p = c.p - 1 elseif t == "GIU" then c.p = c.p + 1
		elseif t == "SX" then if c.scr ~= "DELETE" then c.scr = c.scr:sub(1, -2) end elseif t == "DX" then
		elseif t == "EDIT" then if c.scr == "" then c.scr = c.ultimo or "" end
		elseif type(t) == "number" then local f = P[c.pag][2]; if f then f(t) end
		else if c.scr == "DELETE" then c.scr = "" end; if #c.scr < 20 then c.scr = c.scr .. t end end
	end
	function c.schermo()
		superata()
		if nav.passato then c.passato = { n = nav.passato, alt = S.alt, t = amb.ora and amb.ora(), carb = S.carb or 0 }; local w = nav.fp[nav.att - 1]; if w then w.ata = c.passato.t end; nav.passato = nil end
		local d = { l = {}, r = {}, h = {}, s = {}, titolo = "", info = "", pg = "" }
		P[c.pag][1](d); d.note = c.err or c.scr ~= "" and c.scr or c.pag ~= "COM" and c.pag ~= "IFF" and nav.msg ~= "" and nav.msg or d.avviso or ""
		return d
	end
	return c
end
return C
