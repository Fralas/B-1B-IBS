-- Unisce navigazione, CDU, AFCS e schermi ai dati di DCS. Usato da avionica.lua: e = { fm, ordina, cifre, stato, dati, carburante }
local Q, e = AVIO_CARTELLA, AVIO_LEGAMI      -- passati da avionica.lua
local N, C, A, M, T = dofile(Q .. "nav.lua"), dofile(Q .. "cdu.lua"), dofile(Q .. "afcs.lua"), dofile(Q .. "mfd.lua"), dofile(Q .. "tracce.lua")
local PR, CB = dofile(Q .. "procedure.lua"), dofile(Q .. "combustibile.lua")
local R, I, K_ = dofile(Q .. "radioguida.lua"), dofile(Q .. "impianti.lua"), dofile(Q .. "comunicazioni.lua")
local X = { N = N }
local nav, S = N.nuova(), { x = 0, z = 0, alt = 0, quota = 0, gs = 0, trk = 0, hdg = 0, roll = 0, becc = 0, gamma = 0, cas = 0, mach = 0, vz = 0, nz = 1, alfa = 0, carb = 0, flusso = 0, barra_b = 0, barra_r = 0, terra = true, decl = 0 }      -- decl = declinazione magnetica (variazione) in radianti, est positivo: tutti i dati di direzione mostrati al pilota e quelli che lui inserisce sono MAGNETICI (vero = magnetico + decl); la matematica di navigazione resta in nord vero
X.nav, X.S = nav, S
local fm, arg, com = e.fm, e.arg, e.comando

-- ---------------------------------------------------------------- terreno e basi dati
local ok, terreno = pcall(require, "terrain"); if not ok then terreno = nil end
local function ter(n, ...) local f = terreno and terreno[n]; if not f then return end; local r, a, b, c = pcall(f, ...); if r then return a, b, c end end
local function quota(x, z) local h = ter("GetHeight", x, z); if type(h) ~= "number" then return end; local s = ter("GetSurfaceType", x, z); return h, s == "sea" or s == "lake" or s == "river" end
-- Declinazione magnetica (variazione) dal modello magnetico mondiale di DCS (modulo "magvar", lo stesso dell'editor missioni e del DTC). get_mag_decl(lat, lon) la da' in radianti, est positivo. La data (stagione) incide pochissimo: se non l'abbiamo si usa inizio 2025 (stima). Se il modulo non c'e' (es. banchi di prova fuori da DCS) la declinazione resta 0, cioe' tutto coincide col vero.
local okmv, mv = pcall(require, "magvar"); if not okmv then mv = nil end
if mv and mv.init then pcall(mv.init, 1, 2025) end
local getmv = type(getMagVar) == "function" and getMagVar or nil      -- fonte alternativa (globale, come nel DTC)
if e.nota then pcall(e.nota, "B1B IBS magvar: " .. (mv and mv.get_mag_decl and "modulo OK" or getmv and "getMagVar OK" or "ASSENTE -> dati in nord vero")) end
local function declina(x, z)
	local la, lo = ter("convertMetersToLatLon", x, z); if type(la) ~= "number" or type(lo) ~= "number" then return 0 end
	local r
	if mv and mv.get_mag_decl then r = select(2, pcall(mv.get_mag_decl, la, lo))
	elseif getmv then r = select(2, pcall(getmv, la, lo)) end
	return type(r) == "number" and r or 0
end
local DB, IDX, ILS = {}, {}, {}; X.ILS = ILS
local function registra(p) if type(p.n) == "string" and p.n ~= "" and type(p.x) == "number" and type(p.z) == "number" then p.n = p.n:upper():gsub("[^%w]", ""):sub(1, 8); DB[#DB + 1] = p; if not IDX[p.n] then IDX[p.n] = p end end end
local function carica()
	local ap = ter("GetTerrainConfig", "Airdromes")
	if type(ap) == "table" then for _, a in pairs(ap) do
		local r = type(a) == "table" and a.reference_point; if r and not a.abandoned then
			local nome = a.display_name or a.names and a.names.en; local id = type(a.code) == "string" and #a.code >= 3 and a.code or nome
			registra { n = id, nome = type(nome) == "string" and nome:upper():sub(1, 24) or nil, x = r.x, z = r.y, tipo = "APT", rete = a.roadnet, alt = ter("GetHeight", r.x, r.y) }
		end end end
	local bn = type(get_terrain_related_data) == "function" and select(2, pcall(get_terrain_related_data, "beacons")) or nil
	if type(bn) ~= "table" then
		local f = type(get_terrain_related_data) == "function" and select(2, pcall(get_terrain_related_data, "beaconsFile")); local c = type(f) == "string" and loadfile(f)
		if c then local amb = setmetatable({}, { __index = _G }); setfenv(c, amb); if pcall(c) then bn = amb.beacons end end
	end
	local TIPI = { [1] = "VOR", [3] = "VDM", [4] = "TCN", [5] = "VTC" }
	if type(bn) == "table" then for _, b in pairs(bn) do
		local p = type(b) == "table" and b.position; if p and TIPI[b.type] then
			local x, y, z = p.x or p[1], p.y or p[2], p.z or p[3]; registra { n = b.callsign, x = x, z = z, alt = y, tipo = TIPI[b.type], canale = tonumber(b.channel), f = b.type ~= 4 and tonumber(b.frequency) and math.floor(b.frequency / 1e4 + .5) or nil }
		elseif p and (b.type == 16640 or b.type == 16896) and tonumber(b.frequency) and tonumber(b.direction) then      -- localizzatori e sentieri di discesa
			local x, y, z = p.x or p[1], p.y or p[2], p.z or p[3]; ILS[#ILS + 1] = { n = tostring(b.callsign or ""), x = x, z = z, alt = y, dir = b.direction * math.pi / 180, f = math.floor(b.frequency / 1e4 + .5), gs = b.type == 16896 }
		end end end
	X.n_db = #DB
end
local vic, t_vic = {}, -99; local tempo = 0
local function vicini(n, scelta)      -- scelta: "APT" solo aeroporti, "NAV" solo radioassistenze, nil tutto
	if tempo - t_vic > 2 or #vic == 0 and #DB > 0 then t_vic = tempo; vic = {}; for i, p in ipairs(DB) do vic[i] = { p, N.dist(S, p) } end; table.sort(vic, function(a, b) return a[2] < b[2] end) end
	local r = {}; for _, q in ipairs(vic) do if #r >= n then break end; if not scelta or (q[1].tipo == "APT") == (scelta == "APT") then r[#r + 1] = q[1] end end; return r
end
local function missione()
	local r, l = type(get_mission_route) == "function" and select(2, pcall(get_mission_route)) or nil, {}
	if type(r) == "table" then for i, p in ipairs(r) do if type(p) == "table" and type(p.x) == "number" and type(p.y) == "number" then
		local n = type(p.name) == "string" and p.name:upper():gsub("[^%w]", ""):sub(1, 8) or ""; l[#l + 1] = { n = n ~= "" and n or "WP" .. (i - 1), x = p.x, z = p.y, alt = tonumber(p.alt) } end end end
	return l
end
-- aeroporto piu' vicino a un punto entro d metri; procedure per sigla ICAO o, se la mappa non la da', per nome
local function aeroporto(p, d) local r; for _, q in ipairs(DB) do if q.tipo == "APT" then local x = N.dist(p, q); if x < d then r, d = q, x end end end; return r end
local NOMI = { BATUMI = "UGSB", KUTAISI = "UGKO", TBILISI = "UGTB" }
local function procedure(a) local r = PR.AP[a.n]; if not r then for n, id in pairs(NOMI) do if a.n:sub(1, #n) == n then r = PR.AP[id] end end end; return r end
local function radio_di(p)                     -- riga della pagina DATA BASE: frequenza o canale da mettere sulle manopole
	if p.f then return ("%s %.2f"):format(p.tipo, p.f / 100) .. (p.tipo == "VTC" and p.canale and (" CH %dX"):format(p.canale) or "") elseif p.tipo == "TCN" then return p.canale and ("TACAN CH %dX"):format(p.canale) or "TACAN" end
	if p.tipo ~= "APT" then return p.nome or p.tipo or "" end
	local l, v = {}, {}; for _, b in ipairs(ILS) do if not b.gs and not v[b.f] and N.dist(b, p) < 5000 then v[b.f] = true; l[#l + 1] = ("%.2f"):format(b.f / 100) end end; table.sort(l)
	local t = #l > 0 and "ILS " .. table.concat(l, "/", 1, math.min(#l, 2)) or ""; return (p.nome or "APT"):sub(1, math.max(0, 24 - #t)) .. (t ~= "" and " " .. t or "")
end
local rete = T.nuovo(N)
-- DCS tiene in lista anche le misure vecchie, con l'angolo rispetto al muso di allora: vanno riportate alla prua e alla posizione di quell'istante, altrimenti in virata nascono tracce false (quadrati gialli)
local storia, t_storia = {}, 0
local function allora(eta)
	local t = t_storia - eta; for i = #storia, 1, -1 do local a = storia[i]; if a.t <= t then local b = storia[i + 1]; if not b then return a end
		local k = (t - a.t) / math.max(b.t - a.t, 1e-6); return { x = a.x + k * (b.x - a.x), z = a.z + k * (b.z - a.z), alt = a.alt + k * (b.alt - a.alt), hdg = a.hdg + k * N.gira(b.hdg - a.hdg) } end end
	return storia[1] or S
end
local function ricorda(dt) t_storia = t_storia + dt; storia[#storia + 1] = { t = t_storia, x = S.x, z = S.z, alt = S.alt, hdg = S.hdg }; while storia[2] and storia[2].t < t_storia - 40 do table.remove(storia, 1) end end
local function contatti()
	local l = {}; if not e.contatto then return l end
	for i = 1, 20 do local r, az, el, fr, eta = e.contatto(i); if r and r > 100 then local q = allora(eta or 0); local b, o = q.hdg + az, r * math.cos(el); l[#l + 1] = { x = q.x + o * math.cos(b), z = q.z + o * math.sin(b), alt = q.alt + r * math.sin(el), amico = fr, vecchio = eta or 0 } end end
	table.sort(l, function(a, b) return a.vecchio < b.vecchio end)
	return l
end
local rad = K_.collega(e, S); X.rad = rad
local MAPPE = dofile(AVIO_CARTELLA .. "teatro.lua")
local function emettitori() local l = {}; if e.emettitore then for i = 1, 16 do local a, s, pt, u, g, id = e.emettitore(i); if a then l[#l + 1] = { az = a, stato = s, pot = pt, tipo = u, gen = g, id = id and id > 0 and id or nil } end end end; return l end
-- ---------------------------------------------------------------- pesi, stive, piste e aria per le pagine WT + BAL e TOLD
local STV, KG = dofile(Q .. "stive.lua"), 2.20462; local bracci = {}; for i, q in ipairs(STV.STIVE) do bracci[i] = -q.x * 3.28084 end      -- piedi verso la coda
local function stive()                          -- contenuto letto da DCS: sigla, quantita', libbre e braccio di ogni stiva
	local r = {}; for i = 1, #STV.STIVE do local g = e.stazione and e.stazione(i); if e.stazione and g == nil then return end
		local s, n, kg, l, p, sis, pieni = STV.contenuto(i, g, e.stazione); r[i] = { arm = bracci[i], s = s or n > 0 and kg == 0 and "UNKNOWN" or nil, n = kg > 0 and n or 0, lb = kg * KG, lista = l, posti = p, sis = sis, pieni = pieni } end      -- anche posto per posto: "MIXED" se gli oggetti sono diversi
	return r
end
local PRF = dofile(Q .. "prestazioni.lua")
local function piste(a)                         -- le due direzioni di ogni pista, soglie e pendenza dalla mappa
	if a.piste then return a.piste end; local l = {}; local ok_, v = pcall(function() return terreno.getRunwayList(a.rete) end)
	if a.rete and ok_ and type(v) == "table" then for _, p in pairs(v) do local x1, z1, x2, z2 = p.edge1x, p.edge1y, p.edge2x, p.edge2y; if x1 and x2 then
		local m = math.sqrt((x2 - x1) ^ 2 + (z2 - z1) ^ 2); local h1, h2 = ter("GetHeight", x1, z1) or 0, ter("GetHeight", x2, z2) or 0
		l[#l + 1] = { ap = a.n, n = tostring(p.edge1name), x = x1, z = z1, hdg = N.verso(math.atan2(z2 - z1, x2 - x1)), m = m, lun = m * 3.28084, elev = h1 * 3.28084, pend = (h2 - h1) / m * 100 }
		l[#l + 1] = { ap = a.n, n = tostring(p.edge2name), x = x2, z = z2, hdg = N.verso(math.atan2(z1 - z2, x1 - x2)), m = m, lun = m * 3.28084, elev = h2 * 3.28084, pend = (h1 - h2) / m * 100 } end end end
	for _, r in ipairs(l) do if #(r.n:match "^%d+" or "00") == 1 then r.n = "0" .. r.n end end; a.piste = l; return l
end
local function meteo()                          -- aria misurata dall'aereo; il QNH si ricava da pressione e quota
	local h, p = S.quota, fm "PRESS"; if p < 1000 then p = 101325 * (1 - .0065 * h / 288.15) ^ 5.25588 end
	local wx, wz = fm "VENTO_X", fm "VENTO_Z"; return { t = fm "TEMP", elev = h * 3.28084, qnh = p / (1 - .0065 * h / 288.15) ^ 5.25588 / 3386.39, vento = { N.verso(math.atan2(-wz, -wx)), math.sqrt(wx * wx + wz * wz) * 1.94384 } }
end
local function pesi()
	local s = X.imp.comb; local gw = fm "MASSA" * KG; if gw < 100000 then return end; local v, pay = stive(), 0; for _, q in ipairs(v or {}) do pay = pay + q.lb end
	local tot, m = 0, 0; for n, q in pairs(s.q) do tot = tot + q; m = m + q * s.br[n] end
	return { gw = gw, carb = S.carb, m_carb = tot > 0 and m * S.carb / tot or 0, opr = gw - S.carb - pay, q = s.q, cg0 = CB.CG0, corda = CB.CORDA, tgt = s.tgt }
end
local amb = { S = S, stive = stive, bracci = function() return bracci end, piste = piste, meteo = meteo, pesi = pesi, prestazioni = PRF, inviluppo = dofile(Q .. "inviluppo.lua"), pagine_prestazioni = dofile(Q .. "cdu_prest.lua"), pagine_aila = dofile(Q .. "cdu_aila.lua"), mirino = function() local r = X.oso and X.oso.radar; return r and r.des or nil end, aeroporto = aeroporto, procedure = procedure, radio = radio_di, sorgente = function() return X.afcs.sorgente() end, ora = function() return type(get_absolute_model_time) == "function" and get_absolute_model_time() or nil end, emettitori = emettitori, mappe = MAPPE, quota = quota, vicini = vicini, missione = missione, tracce = rete.lista,
	geo = function(x, z) return ter("convertMetersToLatLon", x, z) end, metri = function(a, b) return ter("convertLatLonToMeters", a, b) end, cerca = function(t) return IDX[t] end,
	com = rad,
	stato = function() return { { "INS/GPS", "NAV" }, { "TERRAIN DB", terreno and "OK" or "FAIL" }, { "NAV DB", #DB .. " IDENT" }, { "FPLN", #nav.fp .. "/250" } } end,
	sistemi = function()
		local t = { { "ENG", "N2", "N1", "EGT", "KPPH" } }
		for i = 1, 4 do t[i + 1] = { tostring(i), ("%.0f%%"):format(fm("N2" .. i) * 100), ("%.0f%%"):format(fm("N1" .. i) * 100), ("%.0f"):format(fm("EGT" .. i)), ("%.1f"):format(fm("FF" .. i) * 7.93664) } end
		t[6] = { "FUEL KLB", ("%.1f"):format(S.carb / 1000), "GW", ("%.1f"):format(fm "MASSA" * 2.20462 / 1000) }; t[7] = { "SWEEP", ("%.0f"):format(fm "FRECCIA"), "FLAP", fm "FLAP_CMD" >= 2 and fm "FRECCIA" > 20.5 and "LOCK" or ("%.0f%%"):format(fm "FLAP" * 100) }      -- LOCK (scritta nostra): flap bloccati con le ali oltre 20 gradi [Gates, app. B]
		return t
	end }
local afcs = A.nuovo(N, nav, S); X.afcs = afcs; X.amb = amb
local RT, OS, TB = dofile(Q .. "retro.lua"), dofile(Q .. "oso.lua"), dofile(Q .. "tablet.lua")
local DS = dofile(Q .. "dso.lua")      -- postazione DSO: contromisure, disturbatore, esca trainata, pagina difensiva
-- terreno per il radar dell'OSO: abitato (0-3) e verde (0-3) dalla griglia di strumenti/radar_suolo.py
do local ok_, m = pcall(dofile, Q .. "radar_suolo.lua"); local g = ok_ and MAPPE and m[MAPPE.nome]; local f = g and io.open(Q .. "radar_suolo_" .. MAPPE.nome .. ".bin", "rb"); local dati_ = f and f:read "*a"; if f then f:close() end
	if dati_ and #dati_ >= g.nr * g.nc / 2 then local x0, z0, m_, nr, nc, byte, giu = g.x0, g.z0, g.m, g.nr, g.nc, string.byte, math.floor
		function amb.suolo_radar(x, z) local r, c = giu((x - x0) / m_), giu((z - z0) / m_); if r < 0 or c < 0 or r >= nr or c >= nc then return 0, 0 end; local b = byte(dati_, giu((r * nc + c) / 2) + 1); b = c % 2 == 0 and b % 16 or giu(b / 16); return b % 4, giu(b / 4) end end end
-- edifici, taxiway, strade e ferrovie veri della mappa (strumenti/radar_edifici.py)
amb.mappa_radar = MAPPE and dofile(Q .. "radar_mappa.lua")(Q, MAPPE.nome) or nil
function amb.aria() return X.aria end; amb.tipo = T.tipo
amb.portelli, amb.monte_pod, amb.suolo = RT.PORTELLI, STV.POD.testa, e.suolo
function amb.pod() local g = e.stazione and e.stazione(STV.POD.staz); return g ~= nil and g.CLSID == STV.POD.id and (tonumber(g.count) or 1) > 0 end
local imp = I.collega(e, S, afcs, e.esegui, e.dcs, CB); X.imp = imp
local cdu = C.nuova(N, nav, amb); X.cdu = cdu; amb.velocita = cdu.velocita; function amb.blocco(t) cdu.scr, cdu.err = t, nil end
local ultimo = {}
local TESTO = {}
local function D(n, v)
	if ultimo[n] == v or v ~= v then return end
	if TESTO[n] ~= (type(v) == "string") then if not X.avviso then X.avviso = n; e.nota("tipo sbagliato per " .. n) end; return end      -- mai un numero in un testo, ne' il contrario
	ultimo[n] = v; if X.numerico and tonumber(v) and TESTO[n] then v = v .. "~" end; e.schermo("AV_" .. n, v)
end
setmetatable(TESTO, { __index = function() return false end })
for _, n in ipairs(M.testi()) do TESTO[n] = true end; for _, n in ipairs(RT.testi()) do TESTO[n] = true end; for _, n in ipairs(OS.testi()) do TESTO[n] = true end; for _, n in ipairs(TB.testi()) do TESTO[n] = true end; for _, n in ipairs(DS.testi()) do TESTO[n] = true end
local MO = dofile(Q .. "motori.lua"); for _, n in ipairs(MO.testi()) do TESTO[n] = true end      -- pagina ENG
local CF = dofile(Q .. "carburante.lua"); for _, n in ipairs(CF.testi()) do TESTO[n] = true end      -- pagina FUEL
-- se DCS trasforma in numero una stringa di sole cifre, le si aggiunge una tilde, che nel nostro carattere non ha larghezza ne' segno
X.numerico = e.numerico(); for n in pairs(TESTO) do e.schermo("AV_" .. n, " ") end
local mfd = M.nuovo(N, nav, afcs, S, amb, D); X.mfd = mfd
local TF = dofile(AVIO_CARTELLA .. "tfr.lua"); S.tfr = TF.nuovo(S, quota); S.tf_map, S.pioggia = false, false

-- ---------------------------------------------------------------- comandi, per numero di argomento
local F = {}
for i, k in ipairs(C.TASTI) do F[539 + i] = function(v) if v > 0.5 then cdu.tasto(k) end end end
for i = 1, 8 do F[531 + i] = function(v) if v > 0.5 then cdu.tasto(i) end end end
local brt = 3; F[531] = function(v) if v > 0.5 then brt = brt % 3 + 1; X.cdu_lum = ({ .3, .6, 1 })[brt]; if not X.cdu_spento then D("C_BRT", X.cdu_lum) end end end
for i, q in ipairs { { 799, "L", "PFD" }, { 831, "L", "TSD" }, { 863, "R", "PFD" }, { 895, "R", "TSD" } } do for k = 1, 28 do F[q[1] + k] = function(v) if v > 0.5 then mfd.osb(q[2], q[3], k) end end end end
X.lum = {}; local regola = dofile(Q .. "regola.lua").collega(X, D); X.regola = regola; for a, f in pairs(regola.F) do F[a] = f end      -- basculanti BRT, CON, GAIN e SYM dei quattro schermi
local retro = RT.collega(e, S, mfd, stive, D, X); X.retro = retro; for a, f in pairs(retro.F) do F[a] = f end
local oso = OS.collega(e, N, nav, S, amb, mfd, D, dofile(Q .. "bersagli.lua"), dofile(Q .. "atp.lua"), dofile(Q .. "radar.lua"), X, F, dofile(Q .. "coord.lua")); X.oso = oso
local posto = dofile(Q .. "posto.lua").collega(e, N, nav, S, X, F, { oso = oso, radar = oso.radar, pod = oso.pod, rad = rad }); X.posto = posto
X.tracce = amb.tracce; local function mano_x() if X.link then return (X.link.slew()) end; return oso.slew_x end; local function mano_y() if X.link then local _, y = X.link.slew(); return y end; return oso.slew_y end      -- in multicrew la mano segue la levetta di chi la muove
local corpi = dofile(Q .. "corpi.lua").collega(e.schermo, e.posto, function() return e.fm("MANETTA1") end); X.corpi = corpi; local mano = dofile(Q .. "mano.lua").collega(e.schermo, dofile(Q .. "mano_pose.lua")); X.mano = mano; local mano_d = dofile(Q .. "mano.lua").collega(e.schermo, dofile(Q .. "mano_pose_dso.lua")); X.mano_dso = mano_d; X.soffitto = e.soffitto; local tab = TB.collega(e, N, nav, S, X, D); X.tab = tab; X.sgancio = dofile(Q .. "sgancio.lua").collega(e, S, F, posto.v, amb, oso.arm, STV); oso.attacco = X.sgancio; function X.esegue(p) return not X.link or X.link.esegue(p) end; X.sgancio.esegue = function() return X.esegue(3) end; local function rilascio() return { modo = X.sgancio.modo, sol = X.sgancio.soluzione() } end; afcs.rilascio = rilascio; mfd.programmati = function() return oso.arm.programmati(X.sgancio.modo) end; mfd.carpet = function() if X.sgancio.modo ~= "CARPET" then return nil end; local q = oso.arm.carpet; if not q then return nil end; local c = X.sgancio.carpet; return { p = q, az = c.az, lung = c.lung / 3.28084, intervallo = c.intervallo / 3.28084, qty = c.qty } end; mfd.bersagli = function() return oso.arm.tutti(X.sgancio.modo) end; mfd.attacco = function() return X.sgancio.indicazione() end; mfd.avviso = function() return X.sgancio.avviso() end; mfd.rilascio = rilascio; X.spie = dofile(Q .. "spie.lua").collega(e, X, amb); X.mot = MO.collega(X, S, fm, D); X.fuel = CF.collega(X, S, fm, D, { N = N, nav = nav, C = CB, ora = amb.ora, ordina = e.ordina }); mfd.carburante = X.fuel.tasto; amb.bingo = X.fuel.bingo; X.altri_gruppi = X.altri_gruppi or {}; table.insert(X.altri_gruppi, { n = "FUEL", t = X.fuel.m })      -- corpi dell'equipaggio
-- pulsanti AFCS: nelle foto non hanno scritte leggibili, l'assegnazione e' nostra
local AF = { "ENG", "ALT", "MACH", "IAS", "FD", "AT", "TF" }; X.AF = AF
for _, b in ipairs { 727, 735 } do for i, k in ipairs(AF) do F[b + i] = function(v) if v > 0.5 then afcs.premi(k) end end end; F[b + 8] = function(v) if v > 0.5 then afcs.stacca(); afcs.at = nil end end end
local pfr = dofile(Q .. "pfr.lua").collega(X, S, N, afcs, mfd, function(a, v) e.muovi(arg[a], v) end); for a, f in pairs(pfr.F) do F[a] = f end
local fianco = dofile(Q .. "fianco.lua").collega(e, X, S, F); amb.fianco = fianco
local t_gr = -9
local function grilletto(v) if v > 0.5 then if tempo - t_gr < 0.6 then afcs.stacca(); afcs.at = nil end; t_gr = tempo end; afcs.inter = v > 0.5 and afcs.eng end      -- tenuto = PITCH INTERRUPT, due colpi = stacco completo
F[18], F[34] = grilletto, grilletto
for _, a in ipairs { 408, 418 } do F[a] = function(v) afcs.sel = math.floor(v * 10 + 0.5); e.muovi(arg[a == 408 and 418 or 408], v); if afcs.sel == 5 then afcs.crs = X.tacan and N.brg(S, X.tacan) or S.trk end; X.stazione = nil; afcs.gd = nil; X.radioguida() end end      -- TACAN: rotta iniziale diretta alla stazione
for _, a in ipairs { 409, 419 } do F[a] = function(v) afcs.steer(v) end end
F[472] = function(v) afcs.corsa = ({ "S", "M", "H" })[math.floor(v * 10 + 1.5)] or "M" end
F[473] = function(v) S.prova_tf = v > .5 end
F[471] = function(v) S.tf_map = v < .5 end                 -- PRTY: MAP / TER FLW
F[474] = function(v) S.pioggia = v > .5 end               -- RAIN REJ: polarizzazione circolare, solo indicata (DCS non da' la pioggia alla cabina)
F[476] = function(v) mfd.rng = ({ 2.5, 5, 10 })[math.floor(v * 10 + 1.5)] or 10 end
F[482] = function(v) afcs.ltdn = v > .5 end
for a, f in pairs(imp.F) do F[a] = f end
for a, f in pairs(rad.F) do F[a] = f end
for _, a in ipairs { 44, 45 } do F[a] = function(v) if v > .5 then afcs.at = nil end end end      -- AUTO THROT DISC
F[469] = function(v) afcs.tf_on = v > 0.5; if not afcs.tf_on and afcs.b == "TF" then afcs.premi "TF" end end
S.ter_avd, S.clr_pln = false, 0
F[475] = function(v) S.ter_avd = v > .5 end
local PIANI = { 0, 100, 200, 250, 300, 400, 500, 600, 700, 800, 1000 }
F[477] = function(v) S.clr_pln = PIANI[N.lim(math.floor(v * 10 + .5) + 1, 1, 11)] / 3.28084 end
F[470] = function(v) afcs.franco = M.FRANCHI[N.lim(math.floor(v * 10 + 0.5) + 1, 1, 11)] / 3.28084 end
local cur, lato = { L = { 0, 0 }, R = { 0, 0 } }, { L = "L", R = "R" }
for l, a in pairs { L = 746, R = 760 } do F[a] = function(v) cur[lato[l]][1] = v end; F[a + 1] = function(v) cur[lato[l]][2] = v end; F[a + 2] = function(v) if v > 0.5 then mfd.aggancia(lato[l]) end end
	-- levetta Castle: sposta il cursore sull'altro schermo (tesi Gates, app. C)
	F[a - 2] = function(v) if v ~= 0 then for _, q in pairs(cur) do q[1], q[2] = 0, 0 end; lato[l] = v < 0 and "L" or "R" end end end
-- comandi del cursore da tastiera e joystick (genera_mod.py): valgono per chi siede davanti, sullo schermo scelto col castle. Frecce (rampa) e assi (zona morta, curva) di slew.lua si sommano alla levetta della cabina
local SLW = dofile(Q .. "slew.lua"); local CUR = { V = 1.6, MAX = 1.5, frecce = {}, tocco = {}, asse = { 0, 0 }, rampa = { L = SLW.nuova(), R = SLW.nuova() }, dso = SLW.nuova() }; X.cursore = CUR      -- V = pollici al secondo a velocita' piena dei tasti, MAX = limite della somma
local function mio() local i = e.posto and e.posto() or 0; local l = i == 0 and "L" or i == 1 and "R"; return l and lato[l] end
local MFD_C = { [10169] = "aggancia", [10170] = "gela", [10171] = "portata", [10172] = "ingrandisci", [10173] = "ins" }
local function comando_mfd(c, v)
	local f = ({ [10163] = "SU", [10164] = "GIU", [10165] = "SX", [10166] = "DX" })[c]; if f then CUR.frecce[f] = v > .5 and 1 or 0; if v > .5 then CUR.tocco[f] = 1 end; return true end      -- un tocco piu' corto di un passo conta lo stesso
	if c == 10167 or c == 10168 then CUR.fermo[c - 10166].grezzo(v); return true end
	if c == 10174 then local i = e.posto and e.posto() or 0; local l = i == 0 and "L" or i == 1 and "R"; if l then lato[l] = lato[l] == "L" and "R" or "L" end; return true end
	if c == 10169 and e.posto and e.posto() == 2 then X.dso.punta(); return true end      -- DSO: il cursore e' quello del TEWS
	if MFD_C[c] then local l = mio(); if l then mfd[MFD_C[c]](l) end; return true end
end
CUR.fermo = {}; for i, n in ipairs { "X", "Y" } do CUR.fermo[i] = SLW.riposo(function(s) if e.nota then e.nota("cursore, asse " .. n .. ": " .. s) end end) end
function CUR.passo(dt)
	for i, o in ipairs(CUR.fermo) do o.passo(dt); CUR.asse[i] = SLW.asse(i == 2 and -o.v or o.v) end
	local f, t = CUR.frecce, CUR.tocco; local function k(n) local r = math.max(f[n] or 0, t[n] or 0); t[n] = nil; return r end; local x, y, l = k "DX" - k "SX", k "SU" - k "GIU", mio()
	do local io = e.posto and e.posto() == 2; local sx, sy = CUR.dso.passo(dt, io and x or 0, io and y or 0, io and CUR.asse[1] or 0, io and CUR.asse[2] or 0); if io then X.dso.muovi_cursore(sx * CUR.V * dt, sy * CUR.V * dt) end end      -- posto DSO: stessi tasti e assi, schermo TEWS
	for q, r in pairs(CUR.rampa) do local io = q == l; local sx, sy = r.passo(dt, N.lim(cur[q][1] + (io and x or 0), -1, 1), N.lim(cur[q][2] + (io and y or 0), -1, 1), io and CUR.asse[1] or 0, io and CUR.asse[2] or 0)
		local n = math.sqrt(sx * sx + sy * sy); if n > CUR.MAX then sx, sy = sx * CUR.MAX / n, sy * CUR.MAX / n end; if n > 0 then if X.link then X.link.tocca("MFD_" .. q) end; mfd.muovi(q, sx * CUR.V * dt, sy * CUR.V * dt) end end
end
-- tasti da tastiera/HOTAS (genera_mod.py)
local K = { [10120] = "ENG", [10121] = "ALT", [10122] = "FD", [10123] = "AT", [10125] = "MACH", [10126] = "TF", [10133] = "APPR" }; X.tasti = { 10120, 10121, 10122, 10123, 10124, 10125, 10126, 10127, 10128, 10129, 10130, 10131, 10132, 10133 }
for c = 10140, 10209 do X.tasti[#X.tasti + 1] = c end; X.tasti[#X.tasti + 1] = 350; X.tasti[#X.tasti + 1] = 351      -- 350, 351 = Weapon Release di DCS, premuto e rilasciato
local voce; do local AP_ = dofile(Q .. "apparati.lua"); for _, n in ipairs(AP_.testi()) do TESTO[n] = true; e.schermo("AV_" .. n, " ") end      -- radio, finestre e accordo fra i posti: per ultima, perche' sostituisce funzioni di posto.lua
	voce = AP_.collega(e, S, { rad = rad, K = K_, posto = posto, dice = oso.radar.dice, fianco = fianco, accordo = dofile(Q .. "accordo.lua") }, D, F); X.voce = voce end
local minori = dofile(Q .. "minori.lua").collega(e, X, S, F); amb.consenso = minori.consenso; do local em = amb.emettitori; amb.emettitori = function() return minori.rfs() and em() or {} end end; imp.owf = function() return minori.owf end
local dso = DS.collega(e, X, S, F, amb, D); X.altri_gruppi = X.altri_gruppi or {}; table.insert(X.altri_gruppi, { n = "DSO", t = dso, fuori = "v dice K comando passo disegna leggi lancio agganciati lancia getta stendi rientra manda_esca eco protegge configurato taglia exp_on armato decoy_on ecm_on basso minacce msg t_msg detto detto_j coda t_coda dt_coda trasmette piste modifica cur scorri punta muovi_cursore lato_on scritto t_scr t_conta scrivi conferma" })      -- pagina, campo e prog_cfg SI sincronizzano (dati); piste e modifica no (locali/funzioni)
for c = 10210, 10221 do X.tasti[#X.tasti + 1] = c end; for c = 10236, 10242 do X.tasti[#X.tasti + 1] = c end; for c = 10231, 10235 do X.tasti[#X.tasti + 1] = c end; for c = 10243, 10254 do X.tasti[#X.tasti + 1] = c end      -- 10231-10233: pagina PROGRAMS del DSO (voce successiva, valore +/-); 10234: pagina successiva del MFD difensivo (10201 e' gia' lo SLAVE del TGP dell'OSO)
for k = 1, 34 do F[1719 + k] = function(v) if v > .5 then dso.osb(k) end end end      -- OSB fisici dello schermo R_DSO_MFD_1 (base 1720 in blender/pannelli.py): finora non collegati, ora pilotano il MFD difensivo
X.ind = dofile(Q .. "indicatori.lua").collega(e, X, S, F, amb, dofile(Q .. "spie_dati.lua")); X.altri_gruppi = X.altri_gruppi or {}; table.insert(X.altri_gruppi, { n = "INDICATORI", t = { scelte = X.ind.scelte, banda = X.ind.banda } })      -- luci ON/SEL nei tasti e spie con scritta: dopo tutte le altre funzioni dei tasti
local per_comando = {}; for a, f in pairs(F) do if arg[a] then per_comando[arg[a]] = f end end; X.F = F
-- tasti del DSO: la sua carta (stessi tasti del TSD anteriore, retro.lua) e le sue luci
local DSO_K = { [10193] = 21, [10194] = 23, [10195] = 2, [10196] = 4, [10197] = 3, [10199] = 5 }
local function leva_(a, v) if arg[a] then e.muovi(arg[a], v); if F[a] then F[a](v) end end end
local ikb_ = {}; for a in pairs(dofile(Q .. "mano_pose.lua").TASTI) do if arg[a] then ikb_[arg[a]] = a end end; local ikd_ = {}; for a in pairs(dofile(Q .. "mano_pose_dso.lua").TASTI) do if arg[a] then ikd_[arg[a]] = a end end      -- comando -> argomento del tasto: la mano dell'OSO (ikb_) o del DSO (ikd_) va su quello
function X.comando(c, v)
	if c > 4800 and c < 4854 or c > TB.COM and c <= TB.COM + TB.ZONE then      -- schermo centrale: 4801-4849 zone ferme, 4850-4853 sbarramenti, 4911-4959 zone mobili (blender/cabina_tocchi.py)
		if v > .5 and e.nota then e.nota(("schermo centrale: clic %d, %s"):format(c, c > TB.COM and "zona mobile" or c > 4849 and "sbarramento" or "zona ferma")) end
		if c > 4849 and c < 4854 then return true end; if c < 4850 then c = c + TB.COM - 4800 end
	end
	if c > TB.COM and c <= TB.COM + TB.ZONE then if v > .5 then tab.tocco(c - TB.COM) end; return true end
	if c == 10162 then corpi.alterna(); return true end; if c == 10175 then corpi.muovi_visiera(); if e.nota then e.nota("visiera: comando ricevuto") end; return true end; if c >= 10236 and c <= 10240 then corpi.muovi_maschera(c > 10236 and c - 10236 or nil); return true end; if ikb_[c] then mano.tasto(ikb_[c], v > .5) end; if ikd_[c] then mano_d.tasto(ikd_[c], v > .5) end; if c == 10152 and oso.ctrl == "TGP" then mano.designa(v > .5) end; if c == 10187 or c == 350 then X.sgancio.pulsante(v); return true elseif c == 351 then X.sgancio.pulsante(0); return true elseif X.sgancio.K[c] then X.sgancio.K[c](); return true end
	if DSO_K[c] then mfd.osb("D", "TSD", DSO_K[c]); return true elseif c == 10192 then leva_(1413, v > .5 and 1 or 0); return true elseif c == 10198 then leva_(1407, v > .5 and 1 or 0); return true elseif c == 10200 then leva_(1408, posto.v(1408) > .5 and 0 or 1); return true end
	if dso.comando(c, v) then return true end; if voce.comando(c, v) then return true end; if per_comando[c] then per_comando[c](v); return true end; if comando_mfd(c, v) or oso.comando(c, v) then return true end
	local g = ({ [10129] = { "gira_v", 1 }, [10130] = { "gira_v", -1 }, [10131] = { "gira_q", 1 }, [10132] = { "gira_q", -1 } })[c]; if g then afcs[g[1]](g[2]); return true end
	if K[c] then afcs.premi(K[c]); return true elseif c == 10124 then grilletto(v); return true elseif c == 10127 then cdu.tasto "MARK"; return true elseif c == 10128 then afcs.stacca(); afcs.at = nil; return true end
end

-- ---------------------------------------------------------------- riflessi sul vetro degli schermi: finti, ma legati a ora, prua e assetto
function X.riflessi()
	local t = type(get_absolute_model_time) == "function" and get_absolute_model_time() or 43200; local la = X.lat or ter("convertMetersToLatLon", S.x, S.z) or 40; X.lat = la; la = la * math.pi / 180
	local H = (t % 86400 / 3600 - 12) * math.pi / 12; local n_, e_, su = -math.sin(la) * math.cos(H), -math.sin(H), math.cos(la) * math.cos(H)      -- sole all'equinozio: basta per un riflesso
	local lato_ = -n_ * math.sin(S.hdg) + e_ * math.cos(S.hdg); local giorno = N.lim((su + .06) / .3, 0, 1); local a = S.roll + S.hdg * .6
	D("RIF", .10 + .90 * giorno); D("RIF_X", N.lim(.55 * math.sin(a) - .35 * lato_, -1, 1)); D("RIF_Y", N.lim(S.becc * 1.6 + .25 * math.cos(a) - .1, -1, 1))
	D("SOL", giorno * N.lim((math.abs(lato_) - .2) * 1.4, 0, 1) * (1 - .5 * su)); D("SOL_X", N.lim(lato_ * .8 + math.sin(S.roll) * .6, -1, 1)); D("SOL_Y", N.lim(.75 - su * .7 + S.becc * 1.5, -1, 1))
end

-- ---------------------------------------------------------------- ciclo
function X.avvia() carica(); if #nav.fp == 0 then for _, p in ipairs(missione()) do N.inserisci(nav, #nav.fp + 1, p) end; nav.att = math.min(2, #nav.fp) end; D("C_BRT", 1); for q, l in pairs(X.lum) do D(q, l) end end
local n, t_tr, vento = 0, 0, nil
-- sorgente scelta col selettore FLT DIR: ILS, ILS BC o TACAN. Su ILS decide la frequenza: VOR e localizzatore usano lo stesso ricevitore (108,00-117,95 MHz)
function X.radioguida()
	local g; afcs.vor = false
	if afcs.sel == 4 or afcs.sel == 7 then
		local l, dl; for _, b in ipairs(ILS) do if not b.gs and b.f == X.f_ils then local d = N.dist(S, b); if not dl or d < dl then l, dl = b, d end end end
		local gs; if l then for _, b in ipairs(ILS) do if b.gs and b.f == l.f and math.abs(N.gira(b.dir - l.dir)) < .05 and N.dist(b, l) < 8000 then gs = b end end end
		-- due piste con la stessa frequenza: si tiene quella il cui fascio copre l'aereo
		if l and not R.ils(N, S, l, gs, afcs.sel == 7).ok then for _, b in ipairs(ILS) do if not b.gs and b.f == l.f and R.ils(N, S, b, nil, afcs.sel == 7).ok then l, gs = b, nil; for _, c in ipairs(ILS) do if c.gs and c.f == b.f and math.abs(N.gira(c.dir - b.dir)) < .05 and N.dist(b, c) < 8000 then gs = c end end; break end end end
		local vo, dv; if afcs.sel == 4 then for _, p in ipairs(DB) do if p.f and p.f == X.f_ils then local d = N.dist(S, p); if not dv or d < dv then vo, dv = p, d end end end end
		if vo and (not dl or dv < dl) then
			if X.stazione ~= vo then X.stazione = vo; afcs.crs = N.brg(S, vo) end      -- stazione nuova: rotta iniziale diretta, poi CRS
			afcs.vor = true; g = R.tacan(N, S, vo, afcs.crs); g.nome = vo.n; g.senza_dme = vo.tipo == "VOR" and not vo.canale
		else X.stazione = nil; g = R.ils(N, S, l, gs, afcs.sel == 7); g.nome = l and l.n end
	elseif afcs.sel == 5 then g = R.tacan(N, S, X.tacan, afcs.crs or S.trk); g.nome = X.tacan and X.tacan.n
	elseif afcs.sel == 6 then g = R.aila(N, S, cdu.aila.att)      -- AILA: avvicinamento scritto nella CDU, nessuna stazione a terra
	elseif afcs.sel == 3 then g = oso.radar.guida() end      -- TKR RNDVS
	afcs.gd = g
end
-- passo veloce (ciclo.lua): solo cio' che la mano muove e l'occhio segue, cioe' cursori, mira del pod e suoi segni
function X.veloce(dt)
	if n < 2 or fm "ATTIVO" < 0.5 then return end
	S.x, S.z, S.alt, S.quota = fm "X", fm "Z", fm "QUOTA", fm "QUOTA"; S.hdg = N.verso(fm "HDG"); S.roll, S.becc = fm "ROLL", fm "BECC"
	CUR.passo(dt); X.mot.veloce(); oso.veloce(dt); mfd.veloce(oso.pag == 1); mano.passo(dt, mano_x(), mano_y(), corpi.nascosto(4)); mano_d.passo(dt, 0, 0, corpi.nascosto(3))
end
function X.passo(dt)
	tempo = tempo + dt; n = n + 1
	if fm "ATTIVO" < 0.5 then return end
	S.x, S.z, S.alt, S.quota = fm "X", fm "Z", fm "QUOTA", fm "QUOTA"
	local vx, vz = fm "VX", fm "VZ"; S.gs = math.sqrt(vx * vx + vz * vz); S.hdg = N.verso(fm "HDG"); S.trk = S.gs > 5 and N.verso(math.atan2(vz, vx)) or S.hdg
	if n % 50 == 1 then S.decl = declina(S.x, S.z) end      -- declinazione magnetica del punto dell'aereo, rinfrescata ogni ~secondo
	S.roll, S.becc, S.gamma, S.vz = fm "ROLL", fm "BECC", fm "GAMMA", fm "VY"; S.deriva = N.gira(S.trk - S.hdg); S.cas, S.mach, S.alfa, S.nz = fm "CAS_MS", fm "MACH", fm "ALFA", fm "NZ"; S.alfa_lim, S.vmin = fm "ALFA_LIM", fm "VMIN"; S.freccia, S.carrello_pos, S.slat, S.flap = fm "FRECCIA", fm "CARRELLO", fm "SLAT", fm "FLAP"; if fm "TERRA" > .5 then S.nz = 1 end      -- a terra NZ del modello e' la sola portanza, l'accelerometro segna 1

	local wx, wz = fm "VENTO_X", fm "VENTO_Z"; S.vento = S.gs > 40 and { N.verso(math.atan2(-wz, -wx)), math.sqrt(wx * wx + wz * wz) } or nil
	S.terra, S.stallo, S.carrello = fm "TERRA" > .5, fm "STALLO" > .5, fm "CARRELLO_CMD" > .5; S.barra_b, S.barra_r = fm "BARRA_B", fm "BARRA_R"
	S.carb = e.carburante(); S.flusso = 0; for i = 1, 4 do S.flusso = S.flusso + fm("FF" .. i) * 2.20462 end
	local h = S.quota - fm "SUOLO"; S.agl = h; S.prova_ra = (e.stato[arg[480]] or 0) > .5 or pfr.prova(); S.trim_norm = (e.stato[arg[514]] or 0) > .5
	S.ra_ok = (e.stato[arg[481]] or 0) > 0.05 and not S.prova_ra and math.abs(S.roll) < 0.8 and math.abs(S.becc) < 0.8; S.ralt = S.ra_ok and h < 1524 and math.max(0, h) or nil      -- radaraltimetro: fino a 5000 ft
	N.aggiorna(nav, S, dt)
	S.tfr.passo(dt, { on = afcs.tf_on, franco = afcs.franco, corsa = afcs.corsa, mappa = S.tf_map, prova = S.prova_tf, ra = S.ra_ok })
	if n % 20 == 1 then local m = 0; for _, q in ipairs(stive() or {}) do m = m + q.lb * q.arm end; if amb.pod() then m = m - STV.POD.kg * KG * STV.POD.x * 3.28084 end; if tempo < 6 and math.abs(m - imp.comb.mc) > 1000 then imp.comb.tot = nil end; imp.comb.mc = m end      -- a inizio missione il combustibile e' gia' distribuito per il carico a bordo
	      -- il travaso tiene conto delle armi [Gates, app. C]
	imp.passo(dt, S.carb); rad.passo(dt); voce.passo(dt)
	-- toni solo quando l'aereo e' fuori traiettoria e sta correggendo [Flight International 2000]; soglie nostre
	local tf, tono = S.tfr, nil; if afcs.tf_on and afcs.ps == "TER FLW" and tf.err and not tf.causa and S.ralt and S.ralt < 2.5 * afcs.franco and not S.terra then if tf.err < -.10 * afcs.franco and tf.dn > .05 then tono = "tf_su" elseif tf.err > .30 * afcs.franco and tf.dn < -.05 then tono = "tf_giu" end end; X.tono = tono
	local fu_ = afcs.tf_on and afcs.ps == "TER FLW" and tf.causa ~= nil
	local fu = imp.fuoco or {}; rad.avvisi { { "incendio", fu[1] or fu[2] or fu[3] or fu[4] }, { "campana", minori.prep() }, { "terreno", fu_ }, { "stallo", S.stallo }, { "tf_su", tono == "tf_su" }, { "tf_giu", tono == "tf_giu" } }
	if n % 4 == 1 or not afcs.gd then X.radioguida() end
	local a, b, c, d, f, g = afcs.passo(dt)
	e.ordina("AP_B_RIF", b); e.ordina("AP_R_RIF", d); e.ordina("AP_AT_RIF", g); e.ordina("AP_B", a); e.ordina("AP_R", c); e.ordina("AP_AT", f)
	ricorda(dt); t_tr = t_tr + dt; if t_tr >= T.PASSO then X.aria = e.oggetti and e.oggetti() or nil; rete.passo(t_tr, contatti(), X.aria, S); t_tr = 0 end
	if not X.rapido then CUR.passo(dt) end
	regola.passo(dt); pfr.passo(dt); fianco.passo(dt); minori.passo(dt); dso.passo(dt); mfd.aggiorna(); X.mot.passo(dt); X.fuel.passo(dt); retro.passo(dt); oso.passo(dt); posto.passo(dt); X.sgancio.passo(dt, e.soffitto().corrente); X.spie.passo(dt); X.ind.passo(dt); corpi.passo(dt); if not X.rapido then mano.passo(dt, mano_x(), mano_y(), corpi.nascosto(4)); mano_d.passo(dt, 0, 0, corpi.nascosto(3)) end; tab.passo(dt); X.riflessi()
	if not X.detto and tempo > 5 then X.detto = true; local h, m = quota(S.x, S.z); local h2, m2 = quota(S.x, S.z + 40000); local t = 0; for i = 1, 20 do if e.contatto and e.contatto(i) then t = t + 1 end end
		e.nota(("avio: suolo %s %s, 40 km a est %s %s, geo %s, database %d, piano %d, contatti %d, carta %s"):format(tostring(h), tostring(ter("GetSurfaceType", S.x, S.z)), tostring(h2), tostring(ter("GetSurfaceType", S.x, S.z + 40000)), tostring(ter("convertMetersToLatLon", S.x, S.z)), #DB, #nav.fp, t, tostring(ultimo.L_M160))) end
	if n % 2 == 0 then
		local s = cdu.schermo(); local function g(t) return t end
		for i = 1, 4 do D("C_L" .. i, g(s.l[i] or "")); D("C_R" .. i, g(s.r[i] or "")); D("C_H" .. i, s.h[i] or ""); D("C_S" .. i, s.s[i] or "") end; D("C_T", s.titolo); D("C_I", s.info); D("C_P", s.pg); D("C_N", s.note)
	end
	-- finestrelle TACAN e ILS: seguono le manopole
	local v = function(q) return N.lim(e.stato[arg[q]] or 0, 0, 1) end
	-- quattro manopole: 790 centinaia, 503 decine, 506 unita', 791 banda. Fuori da 1-126 non c'e' canale
	local ch, by = math.floor(v(790) + .5) * 100 + math.floor(v(503) * 9 + .5) * 10 + math.floor(v(506) * 9 + .5), v(791) > .5; S.tcn = ch; e.schermo("TACAN_VALORE_XY", by and 1 or 0)
	e.cifre("TACAN_VALORE", 3, ch); local il = 10800 + math.floor(v(478) * 9 + .5) * 100 + math.floor(v(479) * 19 + .5) * 5; e.cifre("ILS_VALORE", 5, il); X.f_ils = il
	local t; if v(507) > .05 then for _, p in ipairs(vicini(200)) do if p.canale == ch and (p.banda == "Y") == by then t = p; break end end end; X.tacan = t
	local di = t and N.dist(S, t); local function tc(s) D("P_TCN", s); local a, b, c = s:match "^(%S*) ?(%S*) ?(.*)$"; D("P_TC1", a); D("P_TC2", b); D("P_TC3", c) end; tc( rad.tcn_prova() or t and di < 200 * 1852 and ("TCN %s %03.0f/%.1f"):format(t.n, N.mag(N.brg(S, t), S.decl) * 180 / math.pi, di / 1852) or v(507) > .05 and ("TCN %d%s"):format(ch, by and "Y" or "X") or "")
end
return X
