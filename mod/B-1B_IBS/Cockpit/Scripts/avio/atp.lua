-- Pod di puntamento: linea di vista, inseguimento e laser. Nessuna dipendenza da DCS: il punto laser vero lo accende fm/laser.h, con quello che dice a.fascio().
-- L'immagine e' la ripresa vera di DCS (camera_ini.lua, fm/pod_camera.h) (RIFERIMENTI.md, "Laser vero del pod").
local A = {}
local PI, RAD = math.pi, math.pi / 180
local sin, cos, tan, sqrt, abs, max, min, floor = math.sin, math.cos, math.tan, math.sqrt, math.abs, math.max, math.min, math.floor
A.CAMPI = { { n = "WIDE", g = 4 }, { n = "NARO", g = 1 } }; A.ZMAX, A.ZPASSO, A.ZVEL = 8, 1.25, 2      -- gradi in larghezza; ingrandimento elettronico continuo: massimo, scatto di un tocco, fattore al secondo col tasto tenuto. Scelta nostra
A.PORTATA, A.MAX_MT, A.T_PERSA = 120000, 8, 5   -- metri; tracce insieme e secondi fuori vista prima di perderne una: scelta dell'utente
A.PUNTE, A.CENTRO, A.T_RIC, A.TOCCO = { .55 / 2.65, .40 / 2.65 }, .08, 1, .2      -- POINT TRACK: punte del reticolo in parti della mezza larghezza (pagina_pod.lua, dove il reticolo cresce con la ripresa), tolleranza al centro, secondi per allargarsi fino alle punte, sotto questo tempo e' una pressione singola
A.MEZZO, A.SU = 4, 2                             -- metri: mezza lunghezza tipica di un mezzo e quota del suo centro sopra le ruote (DCS da' la quota alle ruote)
A.INDIETRO, A.ALTO = 155 * RAD, 5 * RAD          -- campo d'orientamento della testa: da +5 a -155 gradi
A.ASP = 1 / 1.5                                  -- altezza / larghezza dell'immagine, come la ripresa (camera.lua)
A.VSLEW, A.TAU_D = .60, .35                      -- spostamento: campi visivi al secondo a comando pieno; secondi di media sulla distanza usata per stabilizzare

function A.nuovo(N, S, amb, monte)               -- monte = posizione del pod sull'aereo { x avanti, y alto, z destra } in metri
	local a = { presente = false, acceso = false, pronto = false, sens = "TV", pol = "WHOT", campo = 1, zoom = 1, zv = 0, modo = "SLAVE", P = nil, arm = false, lase = false, ptr = false, codice = "1688", mt = {}, i_mt = 0, maschera = false, coperto = false, msg = "", t_msg = 0, slave = nil }
	local quota, lim = amb.quota, N.lim
	local function dice(t) a.msg, a.t_msg = t, 4 end; a.dice = dice
	local function base()                         -- assi dell'aereo nel mondo (nord, est, alto)
		local h, t, f = S.hdg, S.becc, S.roll; local av = { cos(t) * cos(h), cos(t) * sin(h), sin(t) }; local d0, u0 = { -sin(h), cos(h), 0 }, { -sin(t) * cos(h), -sin(t) * sin(h), cos(t) }
		local d, u = {}, {}; for i = 1, 3 do d[i] = cos(f) * d0[i] - sin(f) * u0[i]; u[i] = cos(f) * u0[i] + sin(f) * d0[i] end; return av, d, u
	end
	local function occhio() local av, d, u = base(); return { x = S.x + monte.x * av[1] + monte.y * u[1] + monte.z * d[1], z = S.z + monte.x * av[2] + monte.y * u[2] + monte.z * d[2], alt = S.quota + monte.x * av[3] + monte.y * u[3] + monte.z * d[3] } end
	a.occhio = occhio
	-- raggio dall'occhio: primo punto del terreno, oppure nil
	function a.raggio(o, az, el)
		local ce, se = cos(el), sin(el); local d, prima = 0, 0
		for _ = 1, 260 do
			local x, z = o.x + d * ce * cos(az), o.z + d * ce * sin(az); local h = quota(x, z) or 0; local dh = o.alt + d * se - h
			if dh <= .5 then local lo, hi = prima, d; for _ = 1, 12 do local m = (lo + hi) / 2; local xm, zm = o.x + m * ce * cos(az), o.z + m * ce * sin(az); if o.alt + m * se > (quota(xm, zm) or 0) then lo = m else hi = m end end
				x, z = o.x + hi * ce * cos(az), o.z + hi * ce * sin(az); return { x = x, z = z, alt = o.alt + hi * se }, hi end      -- quota sul raggio: la direzione resta esatta
			prima = d; d = d + lim(dh * .7, 15, 1200); if d > A.PORTATA then return end
		end
	end
	local function verso(o, p) local dx, dz, dy = p.x - o.x, p.z - o.z, p.alt - o.alt; local r = sqrt(dx * dx + dz * dz); return N.verso(math.atan2(dz, dx)), math.atan2(dy, r), sqrt(r * r + dy * dy) end
	a.verso = verso
	local function libera(o, p) for i = 1, 60 do local k = i / 62; local h = quota(o.x + (p.x - o.x) * k, o.z + (p.z - o.z) * k); if h and h > o.alt + (p.alt - o.alt) * k + 3 then return false end end; return true end
	a.libera = libera
	function a.fov() return A.CAMPI[a.campo].g / a.zoom * RAD end
	-- mondo -> immagine: -1..1 in larghezza, +-ASP in altezza; nil se dietro
	function a.proietta(p)
		local o, az, el = a.o, a.az, a.el; if not o or not az then return end; local dx, dz, dy = p.x - o.x, p.z - o.z, (p.alt or 0) - o.alt
		local f = dx * cos(el) * cos(az) + dz * cos(el) * sin(az) + dy * sin(el); if f <= 1 then return end
		local r = -dx * sin(az) + dz * cos(az); local u = -dx * sin(el) * cos(az) - dz * sin(el) * sin(az) + dy * cos(el); local k = tan(a.fov() / 2) * f; return r / k, u / k
	end
	-- PROVA telecamera fissa: mondo -> ripresa, -1..1 nei due versi; nil se fuori campo
	function a.nella_camera(p, c)
		local av, d, u = base(); local dx, dz, dy = p.x - a.o.x, p.z - a.o.z, (p.alt or 0) - a.o.alt; local function pr(q) return dx * q[1] + dz * q[2] + dy * q[3] end
		local ce, se = cos(c.EL), sin(c.EL); local f, r, v = pr(av) * ce + pr(u) * se, pr(d), pr(u) * ce - pr(av) * se; if f <= 1 then return end
		local t = tan(c.CAMPO / 2); local x, y = r / f / t, v / f / t * c.ASP; if abs(x) <= 1 and abs(y) <= 1 then return x, y end
	end
	-- oggetti al suolo di DCS (solo se l'esportazione e' attiva): posizione estrapolata fra una lettura e l'altra
	local mob, ult = {}, nil
	local function oggetti(dt)
		for _, m in pairs(mob) do m.eta = m.eta + dt; m.x, m.z = m.x + m.vx * dt, m.z + m.vz * dt; m.vis = max(0, (m.vis or 0) - dt) end
		local l = amb.suolo and amb.suolo(); if l and l ~= ult then ult = l
			for _, q in ipairs(l) do local m = mob[q.id]
				if not m then mob[q.id] = { id = q.id, x = q.x, z = q.z, x0 = q.x, z0 = q.z, alt = q.alt, vx = 0, vz = 0, eta = 0 }
				else local t = max(m.eta, .2); m.vx, m.vz = (q.x - m.x0) / t, (q.z - m.z0) / t; if m.vx ^ 2 + m.vz ^ 2 > 2500 then m.vx, m.vz = 0, 0 end; m.x, m.z, m.x0, m.z0, m.alt, m.eta = q.x, q.z, q.x, q.z, q.alt, 0 end; mob[q.id].hdg = q.hdg end end
		for id, m in pairs(mob) do if m.eta > 5 then mob[id] = nil end end
	end
	a.mobili = mob
	function a.visibili()                          -- oggetti dentro l'immagine, dal piu' vicino al centro
		local r = {}; if not a.pronto or a.maschera then return r end
		for _, m in pairs(mob) do local x, y = a.proietta { x = m.x, z = m.z, alt = m.alt + A.SU }; if x and abs(x) < 1 and abs(y) < A.ASP then if m.vis == 0 then m.libero = libera(a.o, m); m.vis = 1 end; if m.libero then r[#r + 1] = { m = m, x = x, y = y, d = sqrt(x * x + y * y) } end end end
		table.sort(r, function(p, q) return p.d < q.d end); return r
	end
	local function rompi(m) a.modo, a.id = m, nil; a.slave = nil end
	-- RATE: direzione della testa tenuta negli assi dell'aereo
	local fermo
	function a.rate(az, el) az, el = az or a.az, el or a.el; local v = { cos(el) * cos(az), cos(el) * sin(az), sin(el) }; local q = { base() }; fermo = {}; for i = 1, 3 do fermo[i] = v[1] * q[i][1] + v[2] * q[i][2] + v[3] * q[i][3] end end
	local function da_rate() local q = { base() }; local v = {}; for i = 1, 3 do v[i] = fermo[1] * q[1][i] + fermo[2] * q[2][i] + fermo[3] * q[3][i] end; return math.atan2(v[2], v[1]), math.asin(lim(v[3], -1, 1)) end
	local function guarda(o, az, el) local p = a.raggio(o, az, el); if p then a.P, a.cielo = p, false else a.P, a.cielo = { x = o.x + A.PORTATA * cos(el) * cos(az), z = o.z + A.PORTATA * cos(el) * sin(az), alt = o.alt + A.PORTATA * sin(el) }, true end end
	-- ---------------------------------------------------------------- comandi
	function a.sensore() a.sens = a.sens == "TV" and "IR" or "TV" end
	function a.cambia_campo() a.campo = a.campo % #A.CAMPI + 1; a.zoom = 1 end
	function a.ingrandisci(d) a.zv = d; if d ~= 0 then a.zoom = lim(a.zoom * A.ZPASSO ^ d, 1, A.ZMAX) end end      -- d = 1/-1 tasto premuto, 0 rilasciato
	function a.area() if a.pronto and a.P then rompi "AREA" end end
	function a.raggio_img(p) local _, _, d = verso(a.o, p); return A.MEZZO / (d * tan(a.fov() / 2)) end      -- mezza lunghezza del mezzo in larghezze d'immagine: a forte ingrandimento il mezzo riempie il reticolo
	local function traccia_di(id) for i, q in ipairs(a.mt) do if q.id == id then return i end end end
	local levetta = { t = 0, forte = 0, centro = false }
	local function aggancia(m) rompi "POINT"; a.id = m.id; a.multi(); a.ric = nil; levetta = { t = 0, forte = 0, centro = false } end      -- il bersaglio agganciato entra subito fra le tracce MT
	local function al_centro() local r = a.visibili(); for _, q in ipairs(r) do if q.d <= A.CENTRO + a.raggio_img(q.m) then return q.m end end; return nil, r[1], #r end
	-- pressione singola: aggancia il bersaglio al centro del reticolo; senza, resta l'area track
	function a.punto()
		if not a.pronto or not a.P then return end; local m, q, n = al_centro()
		if m then aggancia(m) else a.ric = nil; rompi "AREA"; dice "NO POINT TRACK"; if amb.nota then amb.nota(("POINT: nessun bersaglio al centro; in vista %d, il piu' vicino a %.2f"):format(n, q and q.d or -1)) end end
	end
	-- tasto premuto (true) e rilasciato (false). Un bersaglio nuovo al centro si aggancia subito; altrimenti, tenendo premuto, il quadrato si allarga fino alle punte e prende il piu' vicino non ancora tracciato
	local giu = false
	function a.premi(v)
		if v then giu = true; if not a.pronto or not a.P then return end; local m = al_centro(); if m and not traccia_di(m.id) then aggancia(m) else a.ric = 0 end; return end
		if not giu then a.punto() elseif a.ric and a.ric < A.TOCCO then a.punto() end; giu, a.ric = false, nil      -- rilascio senza pressione: DCS ha unito i due eventi di un tocco brevissimo
	end
	function a.quadro() local k = a.ric and lim((a.ric - A.TOCCO) / (A.T_RIC - A.TOCCO), 0, 1) or 0; return k end      -- 0 = quadrato piccolo, 1 = punte del reticolo
	local function ricerca(dt)
		if not a.ric then return end; a.ric = a.ric + dt; if a.ric < A.TOCCO then return end
		local k = a.quadro(); local lx, ly = A.CENTRO + (A.PUNTE[1] - A.CENTRO) * k, A.CENTRO + (A.PUNTE[2] - A.CENTRO) * k
		for _, q in ipairs(a.visibili()) do if abs(q.x) <= lx and abs(q.y) <= ly and not traccia_di(q.m.id) and q.m.id ~= a.id then return aggancia(q.m) end end
		if a.ric >= A.T_RIC - 1e-6 then a.ric = nil; dice "NO NEW TARGET" end
	end
	function a.inr() if a.pronto and a.P then if a.modo == "INR" and a.az then a.rate(); rompi "RATE" else rompi "INR" end end end      -- premuto due volte: RATE, testa ferma rispetto all'aereo
	function a.cerca(f, nome) a.slave = f; a.slave_n = nome; a.modo, a.id = "SLAVE", nil end      -- f() -> punto da seguire
	function a.multi()                             -- aggiunge il punto inseguito all'elenco, una volta sola
		if not a.pronto or not a.P then return end
		if a.id then for i, q in ipairs(a.mt) do if q.id == a.id then a.i_mt = i; return end end end
		if #a.mt >= A.MAX_MT then return dice "MT FULL" end
		local m = a.id and mob[a.id] or a.P; local i = 1; while a.mt[i] and a.mt[i].num == i do i = i + 1 end      -- il numero resta alla traccia finche' esiste; una nuova prende il primo libero. a.mt e' in ordine di numero
		table.insert(a.mt, i, { num = i, id = a.id, x = m.x, z = m.z, alt = m.alt, via = 0, t_lib = 0, libero = true }); a.i_mt = i
	end
	local function togli_mt(i) local q = table.remove(a.mt, i); if i < a.i_mt or a.i_mt > #a.mt then a.i_mt = a.i_mt - 1 end; return q end
	-- una traccia fuori dall'immagine, coperta dal terreno o oltre i limiti della testa per A.T_PERSA secondi e' persa: il pod non la vede piu'
	local function tracce_perse(dt)
		for i = #a.mt, 1, -1 do local q = a.mt[i]; local x, y = a.proietta(q); local vista = not a.maschera and x and abs(x) < 1 and abs(y) < A.ASP and not (q.id and not mob[q.id])
			if vista then q.t_lib = q.t_lib - dt; if q.t_lib <= 0 then q.t_lib = .5; q.libero = libera(a.o, q) end; vista = q.libero else q.t_lib = 0 end
			q.via = vista and 0 or q.via + dt
			if q.via >= A.T_PERSA - 1e-6 then togli_mt(i); dice(("MT %d LOST"):format(q.num)); if a.modo == "POINT" and q.id == a.id then rompi "AREA" end end end
	end
	function a.vai(i) local q = a.mt[i]; if not q then return end; a.i_mt = i; q.via = 0; rompi(q.id and "POINT" or "AREA"); a.id = q.id; a.P = { x = q.x, z = q.z, alt = q.alt }; a.ric = nil; levetta = { t = 0, forte = 0, centro = false } end
	function a.gira(d) if #a.mt == 0 then return dice "NO TRACKS" end; a.vai((a.i_mt - 1 + d) % #a.mt + 1) end      -- 1 successiva, -1 precedente
	function a.cancella(i)                         -- toglie una traccia; se e' quella inseguita il pod resta sul punto in AREA, senza laser
		local q = a.mt[i]; if not q then return end; togli_mt(i); if a.modo == "POINT" and q.id == a.id then rompi "AREA"; a.lase, a.ptr = false, false end; dice(("MT %d DELETED"):format(q.num)); return true
	end
	function a.sotto_reticolo()                    -- numero d'ordine della traccia sotto il reticolo, la piu' vicina al centro
		if not a.pronto or a.maschera or not a.az then return end; local n, d
		for i, q in ipairs(a.mt) do local p = { x = q.x, z = q.z, alt = q.alt + (q.id and A.SU or 0) }; local x, y = a.proietta(p); if x then local r = sqrt(x * x + y * y); if r <= A.CENTRO + a.raggio_img(p) and (not d or r < d) then n, d = i, r end end end; return n
	end
	local function laser_ok() if not a.pronto then dice "POD NOT READY" elseif not a.arm then dice "LASER SAFE" elseif S.terra then dice "LASER INHIBIT" elseif a.maschera then dice "MASK" else return true end; return false end
	function a.spara() if a.lase then a.lase = false elseif laser_ok() then a.lase = true end end
	function a.puntatore() if a.ptr then a.ptr = false elseif laser_ok() then a.ptr = true end end
	-- fascio che esce davvero dal pod: 1 laser, 2 puntatore, 3 tutti e due, 0 niente; e il punto a terra. Coperto dal terreno, verso il cielo o in MASK non arriva. Sui mezzi a meta' altezza, altrove mezzo metro sopra il suolo perche' non finisca sotto il terreno (scelta nostra)
	function a.fascio()
		local p = a.P; if not a.pronto or not p or a.maschera or a.coperto or a.cielo or not a.arm or S.terra then return 0 end
		return (a.lase and 1 or 0) + (a.ptr and 2 or 0), p.x, (p.alt or 0) + (a.modo == "POINT" and A.SU or .5), p.z
	end
	function a.metti_codice(t) if t:match "^1[5-7][1-8][1-8]$" then a.codice = t; return true end; dice "CODE INVALID"; return false end
	-- multicrew: il pod lo muove un'altra cabina (collegamento.lua). Qui si raggiunge con dolcezza il punto ricevuto e si ricalcola la vista da questo aereo
	local t_segue = 0
	function a.segue(dt)
		local o = occhio(); a.o, a.cielo = o, a.cielo or false; local m = a.meta or a.P; if not m then return end; local p = a.vista or a.P or m
		if N.dist(p, m) > 3000 or not p.alt then p = m else local k = 1 - math.exp(-dt / .12); p = { x = p.x + (m.x - p.x) * k, z = p.z + (m.z - p.z) * k, alt = p.alt + ((m.alt or 0) - p.alt) * k } end
		a.vista = p; a.P = p; a.az, a.el, a.dist = verso(o, p); local av, _, u = base(); local l = { cos(a.el) * cos(a.az), cos(a.el) * sin(a.az), sin(a.el) }
		a.maschera = math.acos(lim(l[1] * av[1] + l[2] * av[2] + l[3] * av[3], -1, 1)) > A.INDIETRO or math.asin(lim(l[1] * u[1] + l[2] * u[2] + l[3] * u[3], -1, 1)) > A.ALTO
		t_segue = t_segue - dt; if t_segue <= 0 then t_segue = .5; a.coperto = not a.cielo and not libera(o, p) end
		a.dist_l = a.lase and not a.coperto and not a.cielo and a.dist or nil
	end
	-- questa cabina riprende il pod: i numeri dei mezzi sono diversi in ogni cabina, si ritrovano dalla posizione
	function a.riprendi()
		local function qui(p) local r, d = nil, 80; for id, m in pairs(mob) do local k = N.dist(p, m); if k < d then r, d = id, k end end; return r end
		if a.meta then a.P = a.meta end; a.meta, a.vista = nil, nil
		for _, q in ipairs(a.mt) do if q.id then q.id = qui(q) end; q.via, q.t_lib, q.libero = 0, 0, true end
		if a.modo == "POINT" then a.id = a.P and qui(a.P); if not a.id then rompi "AREA" end end; if a.modo == "RATE" then if a.az then a.rate() else rompi "INR" end end
	end
	-- ---------------------------------------------------------------- ciclo; sx, sy = comando di spostamento -1..1
	local t_vista = 0; local mossa                 -- mossa = spostamento in corso: ultimo occhio, direzione e distanza media
	function a.passo(dt, sx, sy)
		a.t_msg = max(0, a.t_msg - dt); if a.t_msg == 0 then a.msg = "" end
		a.pronto = a.presente and a.acceso; oggetti(dt); if a.pronto and a.altrui then return a.segue(dt) end
		if not a.pronto then a.mt, a.i_mt, a.ric = {}, 0, nil; a.lase, a.ptr, a.maschera, a.coperto, mossa = false, false, false, false, nil; return end
		local o = occhio(); a.o = o
		if a.modo == "SLAVE" then local p = a.slave and a.slave(); if p then a.P = { x = p.x, z = p.z, alt = p.alt or quota(p.x, p.z) or 0 } end end
		if not a.P then local p = a.raggio(o, S.hdg, -6 * RAD) or { x = o.x + 15000 * cos(S.hdg), z = o.z + 15000 * sin(S.hdg) }; p.alt = quota(p.x, p.z) or 0; a.P = p; if a.modo == "SLAVE" and not a.slave then a.modo = "INR" end end
		for _, q in ipairs(a.mt) do local m = q.id and mob[q.id]; if m then q.x, q.z, q.alt = m.x, m.z, m.alt end end
		if a.modo == "POINT" then local m = mob[a.id]; if m then local k = 1 - math.exp(-dt / .25); local p = a.P; local dx, dz = p.x + m.vx * dt, p.z + m.vz * dt; if N.dist(p, m) > 300 then k = 1 end      -- raggiunge l'oggetto senza scatti fra una lettura e l'altra
			a.P = { x = dx + (m.x - dx) * k, z = dz + (m.z - dz) * k, alt = p.alt + (m.alt - p.alt) * k } else dice "TRACK LOST"; rompi "AREA" end end      -- perso: resta sull'ultimo punto
		if a.zv ~= 0 then a.zoom = lim(a.zoom * A.ZVEL ^ (a.zv * dt), 1, A.ZMAX) end
		local az, el = verso(o, a.P); if a.modo == "RATE" then az, el = da_rate(); if sx == 0 and sy == 0 then guarda(o, az, el) end end
		-- in POINT la levetta non centrata al momento dell'aggancio non lo rompe: serve riportarla al centro e poi muoverla, oppure spingerla forte
		if a.modo == "POINT" then local mos = max(abs(sx), abs(sy)); levetta.centro = levetta.centro or mos == 0; levetta.t = mos > 0 and levetta.centro and levetta.t + dt or 0; levetta.forte = mos > .5 and levetta.forte + dt or 0
			if levetta.t < .25 and levetta.forte < .4 then sx, sy = 0, 0 end end
		if sx ~= 0 or sy ~= 0 then
			if a.modo == "POINT" then rompi "AREA" elseif a.modo ~= "AREA" and a.modo ~= "RATE" then rompi "INR" end
			-- il punto a terra compensa il moto dell'aereo; la distanza e' filtrata, altrimenti ogni crinale darebbe uno strappo
			if mossa and a.modo ~= "RATE" then local q = mossa.o; local r = mossa.d * cos(mossa.el); az, el = verso(o, { x = q.x + r * cos(mossa.az), z = q.z + r * sin(mossa.az), alt = q.alt + mossa.d * sin(mossa.el) }) end
			local _, _, d = verso(o, a.P); local v = a.fov() * A.VSLEW * dt; az = N.verso(az + sx * v / max(cos(el), .15)); el = lim(el + sy * v, -89 * RAD, 4 * RAD)
			mossa = { o = o, az = az, el = el, d = mossa and mossa.d + (d - mossa.d) * (1 - math.exp(-dt / A.TAU_D)) or d }
			guarda(o, az, el); if a.modo == "RATE" then a.rate(az, el) end
		else mossa = nil; if a.modo ~= "INR" and a.modo ~= "RATE" then a.cielo = false end end
		a.az, a.el, a.dist = verso(o, a.P)
		-- limiti della testa e corpo dell'aereo
		local av, _, u = base(); local l = { cos(a.el) * cos(a.az), cos(a.el) * sin(a.az), sin(a.el) }
		local ca, cu = l[1] * av[1] + l[2] * av[2] + l[3] * av[3], l[1] * u[1] + l[2] * u[2] + l[3] * u[3]
		a.maschera = math.acos(lim(ca, -1, 1)) > A.INDIETRO or math.asin(lim(cu, -1, 1)) > A.ALTO
		tracce_perse(dt); ricerca(dt)
		t_vista = t_vista - dt; if t_vista <= 0 then t_vista = .5; a.coperto = not a.cielo and not libera(o, a.P) end
		if (a.lase or a.ptr) and (a.maschera or not a.arm or S.terra) then if a.maschera then dice "MASK - LASER OFF" end; a.lase, a.ptr = false, false end
		a.dist_l = a.lase and not a.coperto and not a.cielo and a.dist or nil
	end
	return a
end
return A
