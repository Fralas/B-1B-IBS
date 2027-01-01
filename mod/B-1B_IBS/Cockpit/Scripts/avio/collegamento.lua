-- Cabine d'accordo in multicrew. DCS non offre alle mod un allineamento fra le cabine dei giocatori: questo collegamento e' nostro, diretto fra i loro PC (cavo.lua). Spento finche' non lo si accende nel file B1B_CREW_LINK.txt.
-- 1. Ogni comando dato in una cabina (interruttori, manopole, tasti, leve) e' ripetuto nelle altre: si muove il comando e fa il suo effetto.
-- 2. Ogni gruppo di stato (piano di volo e CDU, autopilota, schermi, pod, radar, bersagli, radio...) ha un padrone: l'ultima cabina che lo ha toccato. Il padrone ne manda copie complete; cosi' chi entra dopo, o perde qualcosa, si rimette in pari.
-- 3. I dati di volo vengono dalla cabina di chi pilota.
-- Restano solo della propria cabina: sgancio delle armi, espulsione, nascondere il proprio corpo, volumi e XMIT personali, voce (quella e' di DCS).
local M = { FILE = "B1B_CREW_LINK.txt", PORTA = 10310, VICINI = 1500 }
M.MODELLO = [[
# B-1B CREW LINK - keeps every crew station of the same aircraft in sync (switches, knobs, screens, radios, hands).
# Direct link between the players' PCs, over UDP. Restart the mission after changing this file.
#
# HOST  one player only, best the pilot. That player must open the UDP port below on the router (or use a VPN such as a LAN over internet).
# JOIN  everybody else: write the address of the HOST in ADDRESS.
# KEY   any word, the same for the whole crew. Without a key the link stays off.

ENABLED = NO
ROLE = HOST
ADDRESS =
PORT = 10310
KEY =
]]
M.POSTI = { [0] = "PILOT", "COPILOT", "DSO", "OSO" }
function M.leggi(testo)                         -- configurazione, oppure nil e il motivo
	local c = {}; for r in (testo .. "\n"):gmatch "([^\r\n]*)\r?\n" do local k, v = r:match "^%s*(%u+)%s*=%s*(.-)%s*$"; if k then c[k] = v end end
	if (c.ENABLED or ""):upper() ~= "YES" then return nil end
	local host = (c.ROLE or ""):upper(); if host ~= "HOST" and host ~= "JOIN" then return nil, "ROLE MUST BE HOST OR JOIN" end
	local porta = tonumber(c.PORT) or M.PORTA; if porta < 1024 or porta > 65535 or porta % 1 ~= 0 then return nil, "PORT NOT VALID" end
	if (c.KEY or "") == "" or #c.KEY > 40 then return nil, "KEY MISSING OR TOO LONG" end; if host == "JOIN" and (c.ADDRESS or "") == "" then return nil, "ADDRESS MISSING" end
	return { host = host == "HOST", ip = c.ADDRESS, porta = porta, chiave = c.KEY }
end
local function insieme(s) local r = {}; for k in s:gmatch "%S+" do r[k] = true end; return r end
-- X = avionica; L = legami di avionica.lua: { stato, muovi, remoto(comando, valore, posto, solo_leva), fm_nomi(), fm_qui(nome), avviso(testo), nota, clic(comando), manuale(comando) }
function M.nuovo(X, L, conf, udp, K, SP, versione, id)
	local o = { mie = 0, viste = {}, volo = {}, t = 0, id = id, host = conf.host }
	local pod, oso, radar, mfd = X.oso.pod, X.oso, X.oso.radar, X.mfd; local N = X.N
	local cavo = K.nuovo({ udp = udp, host = conf.host, ip = conf.ip, porta = conf.porta, chiave = conf.chiave, versione = versione, id = id }, function() local p, x, z = L.posto(), L.dove(); return p, x, z, o.viva end); o.cavo = cavo
	local rosa = {}; o.rosa = rosa      -- tutte le cabine note, compresa questa: rosa[id] = { posto, viva, visto }
	-- ------------------------------------------------------------ gruppi di stato
	local G, ordine = {}, {}
	local function gruppo(n, t, fuori, svelto, prima, dopo) local g = { n = n, t = t, fuori = insieme(fuori or ""), fissi = SP.fissi(t), svelto = svelto, prima = prima, dopo = dopo, ver = conf.host and 1 or 0, chi = conf.host and id or 0, u = 0, pieno = 0 }; G[n] = g; ordine[#ordine + 1] = g; return g end
	local function vicina(p, d) local r; for _, q in ipairs(X.tracce() or {}) do local k = p and p.x and N.dist(p, q) or 1e9; if k < d then r, d = q, k end end; return r end
	gruppo("NAV", { nav = X.nav, cdu = X.cdu }, "chi bank brg dist xtk dtk valida msg pv")
	gruppo("AFCS", X.afcs, "FDN gd t")
	gruppo("PFR", X.pfr.st, "ra", false, nil, function() X.pfr.rifai = true end)
	gruppo("MFD", mfd, "L R D O nzf qnh tf_e")
	for _, l in ipairs { "L", "R", "D", "O" } do local v = mfd[l]
		gruppo("MFD_" .. l, v, "elenchi h visti griglia zprec rx ry iax iay riga ult vivo su_ giu", true, nil, function()
			local g = v.gancio; if g and g.id and not g.vivo then local q = vicina(g.p, 4000); v.gancio = q and mfd.aggancio_traccia(q) or nil end end) end      -- le tracce hanno numeri diversi in ogni cabina: si ritrovano dalla posizione
	gruppo("OSO", oso, "attacco arm pod radar K fermo frecce tocco asse rampa eta ritmo ripeti leva_toccata slew_x slew_y", true)
	gruppo("ARMI", oso.arm, "s visto")
	gruppo("POD", pod, "presente pronto o az el dist dist_l mobili slave maschera coperto altrui meta vista via t_lib", true, nil, function() pod.meta = pod.P; if pod.vista then pod.P = pod.vista end end)
	do local w = {}; gruppo("RADAR", radar, "luci tk stato eta pulisci id altrui nf ip coda fam lato_ viste fase verso t_v v_ok v_id ult t_agg mt eta_mt mt_ok", true); gruppo("RADAR_TRK", w, "", true, function() w.x, w.z = nil, nil; if radar.id then for _, q in ipairs(radar.candidati and radar.candidati() or X.tracce() or {}) do if q.id == radar.id then w.x, w.z = math.floor(q.x), math.floor(q.z) end end; w.on = true else w.on = false end end,
		function() if not w.on then radar.id = nil else local q, d = nil, 4000; for _, c in ipairs(radar.candidati and radar.candidati() or X.tracce() or {}) do local k = w.x and N.dist(w, c) or 1e9; if k < d then q, d = c, k end end; if q then radar.id = q.id end end end) end
	do local w = {}; gruppo("MANO", w, "", true, function() w.x, w.y = N.lim(math.floor((oso.slew_x or 0) * 50 + .5) / 50, -1, 1), N.lim(math.floor((oso.slew_y or 0) * 50 + .5) / 50, -1, 1) end); o.mano = w end
	do local w = { posto = X.posto }; gruppo("POSTO", w, "ESCLUSI FN", false, function() w.facciata = X.facciata end, function() X.facciata = w.facciata end) end
	gruppo("RADIO", { rad = X.rad, u2 = X.voce.u2 }, "suona")
	gruppo("IMPIANTI", { taglio = X.imp.taglio, tapu = X.imp.taglio_apu, cariche = X.imp.cariche, comb = X.imp.comb }, "mc")
	gruppo("LUCI", { z = X.regola.z, oso = X.retro.regola, lum = X.lum }, "", false, nil, function() L.luci() end)
	gruppo("SGANCIO", X.sgancio, "premuto t n t_luce corrente tipo usciti tam fermo tolte visto run auto_rilasciato mira cue")      -- lo sgancio in corso resta della cabina che lo esegue
	gruppo("VISIERE", X.corpi.visiera)
	gruppo("MASCHERE", X.corpi.maschera)
	do local tb = X.tab; local w = {}; gruppo("TABLET", w, "", false, function() w.g, w.brt, w.spunte = tb.giornale, tb.brt, tb.spunte end, function() tb.adegua(w.g or {}, w.brt, w.spunte or {}) end) end
	for _, q in ipairs(L.altri or {}) do gruppo(q.n, q.t, q.fuori, q.svelto, q.prima, q.dopo) end      -- moduli aggiunti dopo
	local FUORI_NAV = G.NAV.fuori; local USA_NAV = insieme "MFD_L MFD_R MFD_D MFD_O OSO"
	local function testo(g) if g.prima then g.prima() end; return SP.scrivi(g.t, g.fuori, USA_NAV[g.n] and SP.indice(G.NAV.t, FUORI_NAV, "NAV") or nil) end
	o.G, o.testo = G, testo
	local function vivo(chi) return chi == id or rosa[chi] ~= nil end
	local function mio(g) return g.chi == id end; o.mio = function(n) return mio(G[n]) end
	-- ------------------------------------------------------------ istantanee: "s id gruppo versione contatore parte di dati"
	local PEZZO = 900
	local function spedisci(g, x)
		local n = math.max(1, math.ceil(#x / PEZZO)); g.giro = ((g.giro or 0) + 1) % 1000
		for i = 1, n do cavo.svelto(("s %d %s %d %d %d %d %d %s"):format(id, g.n, g.ver, o.mie, g.giro, i, n, x:sub((i - 1) * PEZZO + 1, i * PEZZO))) end
		g.u, g.pieno, g.detto = o.t, o.t, x
	end
	local function prendi(g) g.ver, g.chi = g.ver + 1, id; g.ripeti = 2 end
	local function ricevi_stato(r)
		local chi, n, ver, conta, giro, i, tot, x = r:match "^s (%d+) (%S+) (%d+) (%d+) (%d+) (%d+) (%d+) ?(.*)$"; local g = G[n]; if not g then return end
		chi, ver, conta, i, tot = tonumber(chi), tonumber(ver), tonumber(conta), tonumber(i), tonumber(tot); if chi == id or tot > 200 or i < 1 or i > tot then return end
		if ver < g.ver or ver == g.ver and g.chi ~= chi and vivo(g.chi) and g.chi < chi and g.chi ~= 0 then return end      -- a pari versione vince il numero piu' basso: tutte le cabine scelgono la stessa
		local s = chi .. "/" .. ver .. "/" .. conta .. "/" .. giro; if g.s ~= s then g.s, g.pezzi, g.np = s, {}, 0 end; if not g.pezzi[i] then g.pezzi[i] = x; g.np = g.np + 1 end; if g.np < tot then return end; g.s = nil
		if (o.viste[chi] or conta) ~= conta then return end; o.viste[chi] = conta      -- e' di prima o di dopo un comando non ancora arrivato: ne verra' un'altra
		local intero = table.concat(g.pezzi); g.ver, g.chi = ver, chi
		if intero ~= g.avuto or testo(g) ~= intero then g.avuto = intero
			SP.applica(g.t, intero, g.fuori, g.fissi, function(q) return G[q] and G[q].t end); if g.dopo then g.dopo() end end
	end
	-- ------------------------------------------------------------ posizione di tutti i comandi: la custodisce l'HOST. "p id/contatore,... ; comando valore ..."
	local function posizioni()
		local r = {}; for c, v in pairs(L.stato) do if type(c) == "number" and type(v) == "number" and v ~= 0 and L.clic(c) then r[#r + 1] = ("%d=%.5g"):format(c, v) end end; table.sort(r); return table.concat(r, ";")
	end
	local function manda_posizioni()
		local viste = { id .. ":" .. o.mie }; for k, v in pairs(o.viste) do if rosa[k] then viste[#viste + 1] = k .. ":" .. v end end; viste = table.concat(viste, ","); local x = posizioni(); local n = math.max(1, math.ceil(#x / PEZZO)); o.gp = ((o.gp or 0) + 1) % 1000
		for i = 1, n do cavo.svelto(("p %s %d %d %d %s"):format(viste, o.gp, i, n, x:sub((i - 1) * PEZZO + 1, i * PEZZO))) end
	end
	local pos = {}
	local function ricevi_posizioni(r)
		local viste, giro, i, n, x = r:match "^p (%S+) (%d+) (%d+) (%d+) ?(.*)$"; if not viste or conf.host then return end; i, n = tonumber(i), tonumber(n); if n > 100 or i < 1 or i > n then return end
		local s = viste .. "/" .. giro; if pos.s ~= s then pos = { s = s, n = 0 } end; if not pos[i] then pos[i] = x; pos.n = pos.n + 1 end; if pos.n < n then return end; pos.s = nil
		local mia = false; for k, v in viste:gmatch "(%d+):(%d+)" do k, v = tonumber(k), tonumber(v); if k == id then mia = true; if v ~= o.mie then return end elseif (o.viste[k] or v) ~= v then return end end; if not mia and o.mie > 0 then return end      -- solo se HOST e questa cabina hanno visto gli stessi comandi
		local la = {}; for c, v in table.concat(pos, "", 1, n):gmatch "(%d+)=([^;]+)" do c, v = tonumber(c), tonumber(v); if c and v and L.clic(c) then la[c] = v end end
		for c, v in pairs(L.stato) do if type(c) == "number" and L.clic(c) and la[c] == nil and type(v) == "number" and v ~= 0 then la[c] = 0 end end
		for c, v in pairs(la) do local q = L.stato[c] or 0; if math.abs(q - v) > 1e-4 then o.corrette = (o.corrette or 0) + 1; L.remoto(c, v, 0, L.manuale(c) and "leva" or "ferma") end end
	end
	-- ------------------------------------------------------------ comandi: "c id posto contatore comando valore modo"
	local function comando(r, da)
		local chi, p, conta, c, v, modo = r:match "^c (%d+) (%d) (%d+) (%d+) (%S+) (%a+)$"; chi, p, conta, c, v = tonumber(chi), tonumber(p), tonumber(conta), tonumber(c), tonumber(v); if not v or v ~= v or math.abs(v) > 1000 or chi == id then return end
		o.viste[chi] = conta; if conf.host then cavo.sicuro(r, da.id) end; o.arrivati = (o.arrivati or 0) + 1
		if modo == "mano" then if X.mano and c == 10152 then X.mano.designa(v > .5) end; return end
		if L.ammesso(c) then L.remoto(c, v, p, modo) end
	end
	-- dati di volo di chi pilota: "f id nome=valore;..."
	local function voli(r)
		local chi, x = r:match "^f (%d+) (.*)$"; chi = tonumber(chi); if not chi or chi == id then return end; if conf.host and o.pilota == chi then cavo.svelto(r, chi) end
		if o.pilota ~= chi then return end; for k, v in x:gmatch "([%w_]+)=([^;]+)" do v = tonumber(v); if v and v == v and math.abs(v) < 1e12 then o.volo[k] = v end end; o.t_volo = o.t
	end
	-- Contatori dei comandi: "v id:contatore,...". Un comando perso mentre un capo era caduto non arrivera' piu': senza questo messaggio chi era fermo scarterebbe per sempre stato e posizioni in attesa di quel comando.
	-- Viaggia fra i messaggi sicuri, quindi in ordine: i comandi di prima sono gia' arrivati o persi, quelli di dopo arrivano dopo.
	local function contatori(r, da) for k, v in r:gmatch "(%d+):(%d+)" do k, v = tonumber(k), tonumber(v); if k ~= id then o.viste[k] = v end end; if conf.host then cavo.sicuro(r, da.id) end end
	function cavo.allinea(s, ripartito)            -- l'altro capo e' nuovo o e' ripartito
		if conf.host then local l = { id .. ":" .. o.mie }; for k, v in pairs(o.viste) do if k ~= s.id then l[#l + 1] = k .. ":" .. v end end; cavo.sicuro("v " .. table.concat(l, ","), nil, nil, s.id)
		elseif not o.capo or o.capo == s.id then o.capo = s.id; cavo.sicuro(("v %d:%d"):format(id, o.mie)) end      -- HOST diverso da prima: le sue posizioni sono quelle di partenza, non devono sostituire quelle dell'equipaggio
		if ripartito then L.avviso "CREW LINK: RESYNC" end
	end
	function cavo.arriva(r, da, sicuro)
		local a = r:sub(1, 2)
		if sicuro then if a == "c " then comando(r, da) elseif a == "v " then contatori(r, da) end; return end
		if a == "s " then ricevi_stato(r); if conf.host then cavo.svelto(r, da.id) end elseif a == "p " then ricevi_posizioni(r) elseif a == "f " then voli(r)
		elseif a == "r " and not conf.host then local vista = {}; for k, p, v in r:gmatch "(%d+):(%d):(%d)" do k = tonumber(k); vista[k] = true; if k ~= id then rosa[k] = { posto = tonumber(p), viva = v == "1", visto = o.t } end end end
	end
	function cavo.ammette(_, _, x, z) local mx, mz = L.dove(); if x == 0 and z == 0 or mx == 0 and mz == 0 then return true end; if (x - mx) ^ 2 + (z - mz) ^ 2 > M.VICINI ^ 2 then return false, "DIFFERENT AIRCRAFT" end; return true end
	function cavo.rifiuta(t) L.avviso("CREW LINK: " .. t) end
	function cavo.entra(s) o.appena = true end
	-- ------------------------------------------------------------ comando dato qui. fa() lo esegue; i gruppi che cambiano diventano di questa cabina
	local function collegato() return cavo.vivi() > 0 end; o.collegato = collegato
	-- Armi e contromisure: un solo PC da' l'ordine a DCS, altrimenti ne uscirebbero tante quante sono le cabine. Tocca al posto p (2 DSO, 3 OSO); se e' vuoto, a chi pilota
	function o.esegue(p) if not collegato() then return true end; local chi; for k, q in pairs(rosa) do if q.posto == p and (not chi or k < chi) then chi = k end end; return (chi or o.pilota or id) == id end
	local dentro = false
	function o.locale(c, v, modo, fa)
		if not collegato() or dentro then return fa() end
		dentro = true
		if not mio(G.POD) then pod.altrui = false; X.oso.riprendi() end
		local prima = {}; for _, g in ipairs(ordine) do prima[g] = testo(g) end
		local ok, e = pcall(fa); dentro = false
		if modo ~= "muto" then o.mie = o.mie + 1; cavo.sicuro(("c %d %d %d %d %.7g %s"):format(id, L.posto(), o.mie, c, v, modo), nil, v % 1 ~= 0 and L.manuale(c) and c .. modo or nil) end      -- muto: tasto che cambia solo lo stato dei gruppi
		for _, g in ipairs(ordine) do local x = testo(g); if x ~= prima[g] then prendi(g); spedisci(g, x) elseif mio(g) then g.presto = true end end
		pod.altrui = not mio(G.POD); if not ok then error(e, 0) end
	end
	function o.posizione(c, v) if collegato() and not dentro and L.clic(c) then o.mie = o.mie + 1; cavo.sicuro(("c %d %d %d %d %.7g ferma"):format(id, L.posto(), o.mie, c, v)) end end      -- leva mossa dall'avionica stessa
	function o.tocca(n) local g = G[n]; if collegato() and not mio(g) then if n == "POD" then pod.altrui = false; X.oso.riprendi() end; prendi(g) end end      -- movimento continuo: levetta, cursore
	-- ------------------------------------------------------------ ciclo
	local POS = insieme "X Z QUOTA HDG ROLL BECC VX VY VZ SUOLO"
	function o.fm(n)                              -- dato di volo di chi pilota, o nil se vale quello di questa cabina
		if not o.t_volo or o.pilota == id or o.t - o.t_volo > 3 then return end; local v = o.volo[n]; if v == nil or o.viva and POS[n] or n:sub(1, 4) == "POD_" then return end
		if n == "X" or n == "Z" or n == "QUOTA" then return v + (o.volo[n == "X" and "VX" or n == "Z" and "VZ" or "VY"] or 0) * math.min(1, o.t - o.t_volo) end; return v
	end
	local spia = {}
	local function vivacita()                     -- il modello di volo gira qui? Lo dicono i suoi dati, che in moto non stanno mai fermi
		local s = 0; for _, n in ipairs { "ALFA", "NZ", "VY", "ROLL", "N21", "X" } do local v = L.fm_qui(n); if v ~= spia[n] then spia[n] = v; s = 1 end end; if s == 1 then o.t_moto = o.t end
		o.viva = L.fm_qui "ATTIVO" > .5 and o.t_moto ~= nil and o.t - o.t_moto < 3
	end
	local u_volo, u_pos, u_rosa = 0, 0, 0
	function o.passo(dt)
		o.t = o.t + dt; vivacita(); cavo.passo(dt)
		-- chi c'e'
		rosa[id] = { posto = L.posto(), viva = o.viva, visto = o.t }; for k, s in pairs(cavo.soci) do rosa[k] = { posto = s.posto, viva = s.viva, visto = s.visto } end
		for k, q in pairs(rosa) do if o.t - q.visto > K.SCADE or conf.host and k ~= id and not cavo.soci[k] or not collegato() and k ~= id then rosa[k] = nil; o.viste[k] = nil end end
		local n, chi = 9, id; for g = 1, 2 do if n == 9 then for k, q in pairs(rosa) do if (g == 2 or q.viva) and (q.posto < n or q.posto == n and k < chi) then n, chi = q.posto, k end end end end; if o.pilota ~= chi then o.pilota = chi; o.t_volo = nil end
		local l = {}; for k, q in pairs(rosa) do if k ~= id then l[#l + 1] = M.POSTI[q.posto] or "CREW" end end; table.sort(l); l = table.concat(l, ", "); if l ~= (o.equipaggio or "") then o.equipaggio = l; L.avviso(l == "" and "CREW LINK: LOST" or "CREW LINK: " .. l) end
		if collegato() then
			for _, g in ipairs(ordine) do
				if not vivo(g.chi) and conf.host then prendi(g) end      -- il padrone se n'e' andato
				if mio(g) then
					local fretta = g.ripeti and g.ripeti > 0 and o.t - g.u > .15; local ora = o.t - g.u >= (g.svelto and .1 or .5)
					if g.presto or fretta or ora then local x = testo(g); if g.presto and x ~= g.detto or fretta or o.appena or x ~= g.detto or o.t - g.pieno > 3 then spedisci(g, x); if fretta then g.ripeti = g.ripeti - 1 end else g.u = o.t end; g.presto = nil end
				end
			end; o.appena = nil
			if conf.host then
				if o.t - u_pos >= 2 then u_pos = o.t; manda_posizioni() end
				if o.t - u_rosa >= .5 then u_rosa = o.t; local r = {}; for k, q in pairs(rosa) do r[#r + 1] = ("%d:%d:%d"):format(k, q.posto, q.viva and 1 or 0) end; cavo.svelto("r " .. table.concat(r, " ")) end
			end
			if o.pilota == id and o.t - u_volo >= .1 then u_volo = o.t; o.gv = (o.gv or 0) + 1; local r, lung = {}, 0      -- ogni volta cio' che cambia, ogni due secondi tutto
				for _, k in ipairs(L.fm_nomi()) do local v = ("%.7g"):format(L.fm_qui(k)); if v ~= spia["_" .. k] or o.gv % 20 == 0 then spia["_" .. k] = v; local x = k .. "=" .. v; if lung + #x > PEZZO then cavo.svelto(("f %d %s"):format(id, table.concat(r, ";"))); r, lung = {}, 0 end; r[#r + 1] = x; lung = lung + #x + 1 end end
				cavo.svelto(("f %d %s"):format(id, table.concat(r, ";"))) end
		end
		pod.altrui = collegato() and not mio(G.POD) and vivo(G.POD.chi) or false; if not pod.altrui then pod.meta = nil end
		cavo.spedisci()
	end
	function o.slew() if collegato() and not mio(G.MANO) then return o.mano.x or 0, o.mano.y or 0 end; return oso.slew_x, oso.slew_y end      -- la mano dell'OSO segue la levetta di chi la muove
	return o
end
return M
