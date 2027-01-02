-- Schermata di carico, aggancio a DCS. Nessun file del gioco e' modificato: Options/optionsDb.lua chiama init quando DCS prepara l'interfaccia; da li' si sostituisce in memoria l'apertura della schermata di carico, solo per il nostro aereo.
-- Regola: ogni passo e' protetto. Se qualcosa manca o va in errore si scrive in dcs.log ("B-1B IBS") e resta la schermata di DCS.
local M = { TIPO = "B-1B_IBS", RISERVA = 420 }      -- RISERVA: figure disegnabili (la scena piu' piena al banco ne usa 265)
local G                                          -- ambiente globale dell'interfaccia di DCS
local rete                                       -- net di DCS, passato a init: il suo log funziona anche dove "log" non si vede
local function nota(s) s = "carico: " .. tostring(s); local l = G and G.log or log; if l and l.write then l.write("B-1B IBS", l.INFO or 0, s) elseif rete and rete.log then rete.log("B-1B IBS " .. s) elseif print then print("B-1B IBS " .. s) end end
local function prova(nome, f, ...) local r = { pcall(f, ...) }; if not r[1] then nota("ERRORE in " .. nome .. ": " .. tostring(r[2])); return nil, r[2] end; return r[2] == nil and true or r[2], r[3] end

-- L'ambiente dell'interfaccia: lo passa optionsDb.lua (quello di entry.lua non vede require); il resto serve al banco
local function mondo(api)
	if api and api.ambiente then return api.ambiente end
	local f, gf = api and api.SkinUtils and api.SkinUtils.setStaticPicture, getfenv or debug and debug.getfenv
	local g = f and gf and gf(f); if g and g.require and g.package then return g end
	if require and package then return _G end
	if _G and _G.require and _G.package then return _G end
end
local function vede()                            -- per dcs.log: che cosa si vede da qui
	local l = {}; for n, v in pairs { getfenv = getfenv or false, debug = debug or false, require = require or false, package = package or false, log = log or false, pcall = pcall or false, io = io or false, lfs = lfs or false, loadfile = loadfile or false, _G = _G or false } do l[#l + 1] = n .. (v and "=si" or "=NO") end; table.sort(l); return table.concat(l, " ")
end

-- ---------------------------------------------------------------- finestra: figure di carico_vista.lua -> oggetti dxgui
local FONT = "DejaVuLGCSansCondensed-Bold.ttf"
local aperta                                     -- finestra in costruzione
local function costruisci(V, modo)
	local rq = G.require; local Window, Static, EditBox, Skin = rq "Window", rq "Static", rq "EditBox", rq "Skin"
	local F = { fig = {}, segno = {}, V = V }; local X, Y, L, A = modo.x, modo.y, modo.w, modo.h; local sc = math.min(L / V.L, A / V.A); local ox, oy = math.floor((L - V.L * sc) / 2), math.floor((A - V.A * sc) / 2)
	local w = Window.new(X, Y, L, A, ""); aperta = w; if Skin.windowSkinTransparent then local s = Skin.windowSkinTransparent(); s.skinData.params.headerHeight = 0; w:setSkin(s) end
	w:setTitleHeight(0); w:setBounds(X, Y, L, A); w:setDraggable(false); w:setResizable(false); w:setZOrder(modo.z or 100); F.w = w
	local function stile(f)
		local s = {}; if f.f or f.b then local b = f.b or f.f; s.bkg = { center_center = f.f, insets = { left = 1, top = 1, right = 1, bottom = 1 }, left_top = b, center_top = b, right_top = b, left_center = b, right_center = b, left_bottom = b, center_bottom = b, right_bottom = b } end
		if f.k == "t" then s.text = { font = FONT, fontSize = math.max(8, math.floor(f.g * sc + .5)), color = f.col, blur = 0, horzAlign = { type = f.al == "mid" and "middle" or f.al }, vertAlign = { type = "middle", offset = 0 }, shadowOffset = { horz = 0, vert = 0 } } end
		if f.k == "i" then s.picture = { file = modo.immagini .. f.file, color = "0xffffffff", horzAlign = { type = "min" }, vertAlign = { type = "min" }, size = { horz = f.pw, vert = f.ph }, userTexSampler = 0, resizeToFill = true } end
		return { version = 1, skinData = { type = "Static", params = { textWrapping = false, textLineHeight = 0 }, states = { released = { s }, disabled = { s } } } }
	end
	local fondo = Static.new(""); fondo:setBounds(0, 0, L, A); fondo:setSkin(stile { k = "r", f = "0x0e1318ff" }); w:insertWidget(fondo)
	for i = 1, modo.riserva or M.RISERVA do local o = Static.new(""); w:insertWidget(o); o:setVisible(false); F.fig[i], F.segno[i] = o, {} end      -- tutte prima del vetro: l'ordine di inserimento decide chi sta sopra
	local vetro = Static.new(""); vetro:setBounds(0, 0, L, A); vetro:setSkin(stile { k = "r", f = "0x00000001" }); w:insertWidget(vetro)      -- sopra a tutto: raccoglie il mouse
	local campo = EditBox.new(""); w:insertWidget(campo); F.campo = campo; if modo.riserva then campo:setBounds(0, 0, 1, 1); campo:setVisible(false) end
	local zitto = false; function campo:onChange() if not zitto then V.nome = self:getText() or ""; V.conferma = nil end end
	function F.disegna()
		local l, n = V.disegna(), 0
		for _, f in ipairs(l) do local x, y = ox + math.floor(f.x * sc + .5), oy + math.floor(f.y * sc + .5); local q, h = ox + math.floor((f.x + f.w) * sc + .5) - x, oy + math.floor((f.y + f.h) * sc + .5) - y; q, h = math.max(1, q), math.max(1, h)
			if f.k == "e" then campo:setBounds(x, y, q, h); if campo:getText() ~= f.s then zitto = true; campo:setText(f.s); zitto = false end
			elseif n < #F.fig then n = n + 1; f.pw, f.ph = q, h; local o = F.fig[n]
				local g = F.segno[n]; local st = table.concat({ f.k, f.f or "", f.b or "", f.g or "", f.col or "", f.al or "", f.file or "", f.k == "i" and q or "" }, "|"); local po = x .. "," .. y .. "," .. q .. "," .. h
				if g.st ~= st then o:setSkin(stile(f)); g.st = st end; if g.po ~= po then o:setBounds(x, y, q, h); g.po = po end; local s = f.k == "t" and f.s or ""; if g.s ~= s then o:setText(s); g.s = s end
				if not g.v then o:setVisible(true); g.v = true end end end
		for i = n + 1, #F.fig do if F.segno[i].v then F.fig[i]:setVisible(false); F.segno[i].v = false end end
	end
	local function qui(x, y) x, y = vetro:windowToWidget(x, y); return (x - ox) / sc, (y - oy) / sc end
	vetro:addMouseDownCallback(function(_, x, y, tasto) x, y = qui(x, y); prova("clic", function() if V.premi(x, y, tasto) and F.w then F.disegna() end end) end)
	vetro:addMouseMoveCallback(function(_, x, y) if V.tira then x, y = qui(x, y); prova("trascina", function() if V.trascina(x) and F.w then F.disegna() end end) end end)
	vetro:addMouseUpCallback(function() prova("rilascio", function() if V.rilascia() and F.w then F.disegna() end end) end)
	if modo.esc then w:addHotKeyCallback("escape", function() prova("esc", modo.esc) end) end
	-- in cabina una finestra senza hasCursor non riceve ne' mouse ne' tasti (le finestre di DCS lo dichiarano nel .dlg); l'avanzamento invece deve lasciarli all'aereo
	w:setHasCursor(not modo.riserva); w:setTransparentForUserInput(modo.riserva and true or false)
	local bloccata = false; local function tastiera(b) if modo.cabina and b ~= bloccata then bloccata = b; local C = rq "DCS"; if b then C.lockAllKeyboardInput() else C.unlockKeyboardInput(true) end end end
	campo:addFocusCallback(function(_, dentro) prova("tastiera", tastiera, dentro and true or false) end)      -- mentre si scrive il nome i tasti non arrivano all'aereo
	function F.via() prova("tastiera", tastiera, false); if F.w then F.w:setVisible(false); F.w:kill(); F.w = nil end end
	F.disegna(); w:setVisible(true); return F
end
function M.finestra(V, modo)                     -- se si ferma a meta' non resta una finestra morta sullo schermo
	aperta = nil; local ok, r = pcall(costruisci, V, modo); if ok then return r end
	if aperta then pcall(aperta.setVisible, aperta, false); pcall(aperta.kill, aperta) end; error(r, 0)
end

-- ---------------------------------------------------------------- parti comuni a editor e riarmo
local function copia(t) if type(t) ~= "table" then return t end; local r = {}; for k, v in pairs(t) do r[k] = copia(v) end; return setmetatable(r, getmetatable(t)) end
local function file_carb() return G.require("lfs").writedir() .. "MissionEditor/B-1B_IBS_fuel.lua" end      -- il formato dei carichi di DCS non contiene il carburante ne' le contromisure. Voci vecchie: solo il numero dei kg
local function leggi_carb() local f = G.loadfile(file_carb()); if not f then return {} end; if G.setfenv then G.setfenv(f, {}) end; local ok, t = pcall(f); return ok and type(t) == "table" and t or {} end
local function scrivi_carb(t) local f, m = G.io.open(file_carb(), "w"); if not f then return nota("carburante non salvato: " .. tostring(m)) end; f:write("-- B-1B IBS: fuel (kg) and countermeasures of the saved configurations\nreturn {\n"); local n = {}; for k in pairs(t) do n[#n + 1] = k end; table.sort(n); for _, k in ipairs(n) do local q = t[k]; f:write(type(q) == "table" and ("\t[%q] = { fuel = %.0f, chaff = %d, flare = %d },\n"):format(k, q.fuel or 0, q.chaff or 0, q.flare or 0) or ("\t[%q] = %.0f,\n"):format(k, tonumber(q) or 0)) end; f:write "}\n"; f:close() end
local function memoria(T)                        -- impostazioni di ogni oggetto (spolette, codici): si conservano finche' nella stazione resta lo stesso oggetto
	local I = { t = {} }
	function I.prendi(n, id, s) if id and id ~= "" then I.t[n] = { id = id, s = copia(s) } end end
	local function base(id) return type(id) == "string" and id:match "^(.*)_M%x%x}$" end      -- PROVA 19 stazioni: aggiungere o togliere un'arma cambia il CLSID del gruppo, non le sue spolette
	function I.dai(n, id) local q = I.t[n]; local b = base(id); if b and not (q and base(q.id) == b) then local i = math.floor((n - 5) / 5); q = nil; for m = 5 + i * 5, 9 + i * 5 do if I.t[m] and base(I.t[m].id) == b then q = I.t[m] end end end; if b and q and q.s then return copia(q.s) end
		if q and q.id == id and q.s then return copia(q.s) end; return copia(T.getLauncherSettingsDefaultValues(id)) end
	return I
end
local function ospite(modo, T, I)                -- la parte di H uguale per tutti: configurazioni salvate = normali carichi di DCS
	local D = modo.D; local H = { modo = modo.nome, titolo = modo.titolo }
	function H.nomi() local l = {}; for _, p in ipairs(T.getUnitPayloads(M.TIPO)) do l[#l + 1] = p.name end; table.sort(l); return l end
	function H.carica(n) local p = T.findPayloadByName(T.getUnitPayloads(M.TIPO), n); if not p then return nil, "NOT FOUND" end
		local t = {}; for _, q in pairs(p.pylons) do if q.num then if modo.vietato and modo.vietato(q.num, q.CLSID) then return nil, "CONTAINS RESTRICTED STORES" end; t[q.num] = q.CLSID end end
		for _, q in pairs(p.pylons) do if q.num then I.prendi(q.num, q.CLSID, q.settings) end end
		local c = D.da_stazioni(t, H.adesso and H.adesso()); local q = leggi_carb()[n]; local kg = type(q) == "table" and tonumber(q.fuel) or tonumber(q); if type(q) == "table" then c.chaff, c.flare = D.limita_cm(q.chaff, q.flare) end; if kg then c.carb = math.max(0, math.min(D.PIENO_KG, kg)) end; return c end
	function H.salva(n, c) if not T.isPayloadNameValid(n) then return false, "NAME NOT VALID" end
		local t, vuoto = D.a_stazioni(c), true; if T.findPayloadByName(T.getUnitPayloads(M.TIPO), n) then T.deletePayload(M.TIPO, n) end
		T.addPayload(M.TIPO, n); T.addTaskToPayload(M.TIPO, n, -1)      -- -1 = visibile con ogni compito
		for s, id in pairs(t) do T.setPylonLauncher(M.TIPO, n, s, id, I.dai(s, id)) end; local f = leggi_carb(); f[n] = { fuel = c.carb, chaff = c.chaff, flare = c.flare }; scrivi_carb(f); return true end
	function H.cancella(n) T.deletePayload(M.TIPO, n); local f = leggi_carb(); f[n] = nil; scrivi_carb(f) end
	function H.ammesso(i, k, q) return not modo.vietato or not modo.vietato(D.STV.intero(q) and i or D.STV.reale(i, math.min(q.nt, D.STV.GRUPPI)), D.STV.intero(q) and (D.STV.pieno(q, i) or {}).id or D.STV.gruppo_id(q, { k })) end
	return H
end
local function dati(unita) local S = M.MOD .. "/Cockpit/Scripts/avio/"; local D = G.dofile(M.CARTELLA .. "carico_dati.lua")(G.dofile(S .. "stive.lua"), G.dofile(S .. "combustibile.lua"), nil); if unita then D.VUOTO_KG = tonumber(unita.EmptyWeight) or D.VUOTO_KG; D.PIENO_KG = tonumber(unita.MaxFuelWeight) or D.PIENO_KG; local m = tonumber(unita.MaxTakeOffWeight); if m then D.MAX_LB = m * 2.20462 end end; return D end
local function vista(D, H) return G.dofile(M.CARTELLA .. "carico_vista.lua")(D, H) end
local function unita_db() local d = G.require "me_db_api"; return d.unit_by_type and d.unit_by_type[M.TIPO] end

-- ---------------------------------------------------------------- Mission Editor: me_loadout.show
function M.editor(L)
	local T, vecchie = G.require "me_loadoututils", { show = L.show, update = L.update, getVisible = L.getVisible, uninitialize = L.uninitialize, selectPayload = L.selectPayload }; local E = {}; M.E = E
	local function unita() local u = G.panel_route and G.panel_route.vdata and G.panel_route.vdata.unit; return u and u.type == M.TIPO and u or nil end
	local function mappa(b) local m = G.require "me_map_window"; if m.showMap then m.showMap(b) end end
	local function leggi() local u = E.u; local t = {}; for n, p in pairs(u.payload and u.payload.pylons or {}) do t[n] = p.CLSID; E.I.prendi(n, p.CLSID, p.settings) end
		E.V.c = E.D.da_stazioni(t, E.V.c); E.V.c.carb = tonumber(u.payload and u.payload.fuel) or 0; local P = u.payload or {}; E.V.c.chaff, E.V.c.flare = E.D.limita_cm(P.chaff, P.flare); E.carb, E.tab, E.ch, E.fl = E.V.c.carb, u.payload and u.payload.pylons, tonumber(P.chaff) or 0, tonumber(P.flare) or 0 end
	local function scrivi_cm(c) local P = E.u.payload; P.chaff, P.flare = c.chaff, c.flare; E.ch, E.fl = c.chaff, c.flare      -- anche nelle due caselle del pannello di destra di DCS
		pcall(function() local q = G.require "me_payload"; q.sp_flare:setValue(c.flare); q.sp_chaff:setValue(c.chaff) end) end
	local applica; local function rinnova()      -- missioni fatte prima: gli oggetti singoli di DCS, senza spinta di espulsione, diventano i nostri (stive.lua) e tengono le loro impostazioni
		local si, singoli = false, {}; for n, p in pairs(E.u.payload and E.u.payload.pylons or {}) do local q = E.D.STV.PER_SINGOLO[p.CLSID]; if q and n > 4 and n <= 88 then si = true; singoli[#singoli + 1] = n end end      -- PROVA 19 stazioni: le stive miste di prima diventano gruppi; ogni gruppo prende le spolette della sua prima arma
		table.sort(singoli, function(a, b) return a > b end); local S_ = E.D.STV; for _, n in ipairs(singoli) do local p = E.u.payload.pylons[n]; local i, q = S_.di_stazione(n), S_.PER_SINGOLO[p.CLSID]; for g = 1, S_.GRUPPI do local r = S_.reale(i, g); local id = E.D.a_stazioni(E.V.c)[r]; if id and S_.gruppo(id) == q then E.I.prendi(r, id, p.settings) end end end
		if si then applica(E.V.c); nota "oggetti singoli aggiornati: ora escono con la spinta della rastrelliera" end end
	function applica(c)
		local u = E.u; local p = {}; for n, id in pairs(E.D.a_stazioni(c)) do p[n] = { CLSID = id, settings = E.I.dai(n, id) } end
		G.panel_aircraft.setUnitPayload(p); u.payload.fuel = c.carb; scrivi_cm(c); E.carb, E.tab = c.carb, u.payload.pylons; L.updatePayloadWeight(p, M.TIPO) end      -- aggiorna anche il pannello di destra di DCS
	function E.chiudi() if not E.F then return end; E.F.via(); E.F, E.u = nil, nil; mappa(true); if G.panel_aircraft.setDraggable then G.panel_aircraft.setDraggable(true) end end
	function E.apri(u)
		local x, y, w, h = L.window:getBounds(); E.u, E.D, E.I = u, dati(unita_db()), memoria(T)
		local H = ospite({ D = E.D, nome = "ME", titolo = "Mission editor   |   " .. tostring(u.name or "") }, T, E.I); H.adesso = function() return E.V.c end; H.cambiato = applica
		H.chiudi = function() L.show(false) end; H.originale = function() E.scelta = E.u; E.chiudi(); vecchie.show(true); vecchie.update() end
		E.V = vista(E.D, H); leggi(); rinnova(); if E.ch ~= E.V.c.chaff or E.fl ~= E.V.c.flare then nota(("contromisure della missione riportate nel limite: %d + %d -> %d + %d"):format(E.ch, E.fl, E.V.c.chaff, E.V.c.flare)); scrivi_cm(E.V.c) end; if G.panel_aircraft.setDefaultPosition then G.panel_aircraft.setDefaultPosition(); G.panel_aircraft.setDraggable(false) end
		E.F = M.finestra(E.V, { x = x, y = y, w = w, h = h, z = L.window:getZOrder(), immagini = M.IMMAGINI }); mappa(false)
		G.require("UpdateManager").add(function() if not E.F then return true end; if E.u.payload and E.u.payload.pylons ~= E.tab then prova("carico cambiato", function() E.I.t = {}; leggi(); E.F.disegna() end) end; local k = E.u.payload and tonumber(E.u.payload.fuel); if k and math.abs(k - E.carb) > 1 and not E.V.tira then E.V.c.carb, E.carb = k, k; prova("carburante", E.F.disegna) end
			local P = E.u.payload; if P and not E.V.tira and ((tonumber(P.chaff) or 0) ~= E.ch or (tonumber(P.flare) or 0) ~= E.fl) then E.ch, E.fl = tonumber(P.chaff) or 0, tonumber(P.flare) or 0; E.V.c.chaff, E.V.c.flare = E.D.limita_cm(E.ch, E.fl); prova("contromisure", E.F.disegna) end end)      -- cursore del pannello di DCS
	end
	L.show = function(b)
		local u = unita(); if not b or E.scelta ~= u then E.scelta = nil end; if b and u and not E.scelta then if E.F and E.u == u then return end; E.chiudi(); vecchie.show(false); if prova("apertura", E.apri, u) then return end; prova("chiusura", E.chiudi); E.F, E.scelta = nil, u; return vecchie.show(true) end      -- guasto: per questo aereo si resta su quella di DCS, senza riprovare a ogni aggiornamento
		if E.F then prova("chiusura", E.chiudi) end; return vecchie.show(b)
	end
	L.getVisible = function() return E.F ~= nil or vecchie.getVisible() end
	L.update = function() if not E.F then local u = unita(); if u and E.scelta ~= u and vecchie.getVisible() then return L.show(true) end; return vecchie.update() end      -- da un altro aereo al nostro con la schermata gia' aperta
		local u = unita(); if not u then prova("chiusura", E.chiudi); if G.panel_route.vdata.unit then return vecchie.show(true) end; return end
		prova("aggiornamento", function() E.u = u; E.I.t = {}; leggi(); E.F.disegna() end) end
	if L.selectPayload then L.selectPayload = function(riga) if not E.F then return vecchie.selectPayload(riga) end; if riga == 0 then prova("svuota", function() local c = E.D.nuovo(); c.carb, c.chaff, c.flare = E.V.c.carb, E.V.c.chaff, E.V.c.flare; E.V.c = c; applica(c); E.F.disegna() end) end end end      -- "aereo civile" del pannello di DCS
	L.uninitialize = function(...) if E.F then prova("chiusura", E.chiudi) end; if vecchie.uninitialize then return vecchie.uninitialize(...) end end
	nota "agganciata al Mission Editor"
end

-- ---------------------------------------------------------------- a terra: finestra "Rearm & Refuel" (MissionResourcesDialog)
function M.riarmo(R)
	-- il menu radio si ricarica a ogni ingresso in cabina, la finestra di DCS no: ci si riaggancia sempre dalle funzioni originali, cosi' vale il codice nuovo
	if R.b1b_via then prova("riaggancio", R.b1b_via) end; R.b1b_orig = R.b1b_orig or { show = R.show, update = R.update }
	local T, vecchie = G.require "me_loadoututils", R.b1b_orig; local E = {}; M.R = E
	local function chiudi() if E.F then E.F.via(); E.F = nil end end
	-- avanzamento: si legge l'aereo vero (Unit di DCS), due volte al secondo
	local function aereo()                          -- l'aereo del giocatore: dal menu radio, altrimenti da world.getPlayer
		for _, f in ipairs { M.unita or false, G.B1B_IBS_UNITA or false, G.world and G.world.getPlayer or false } do if f then local ok, u = pcall(f); if ok and u then return u end end end end
	-- la finestra gira nell'interfaccia, dove gli oggetti di missione non ci sono: li' si legge con le funzioni Export di DCS (un server puo' vietarle)
	local function esporta() local X = G.Export; if not (X and X.LoGetEngineInfo and X.LoGetPayloadInfo) then return nil end
		local ok, e, p, h = pcall(function() return X.LoGetEngineInfo(), X.LoGetPayloadInfo(), X.LoGetAltitudeAboveGroundLevel and X.LoGetAltitudeAboveGroundLevel() end); if not ok or not e or not tonumber(e.fuel_internal) or not p then return nil end
		local l, per = {}, {}; for _, x in pairs(p.Stations or {}) do local k = tonumber(x.count) or 0; if k > 0 and x.CLSID and x.CLSID ~= "" then local s = E.D.nome(x.CLSID)
			if s then if not per[s] then per[s] = { s = s, n = 0 }; l[#l + 1] = per[s] end; per[s].n = per[s].n + k end end end; table.sort(l, function(a, b) return a.s < b.s end)
		local kg = tonumber(e.fuel_internal); return { kg = kg <= 1.5 and kg * E.D.PIENO_KG or kg, armi = l, volo = (tonumber(h) or 0) > 30 } end      -- per i nostri aerei DCS da' la frazione di pieno
	local function cartucce() local X = G.Export; if not (X and X.LoGetSnares) then return nil end; local ok, s = pcall(X.LoGetSnares); if ok and type(s) == "table" and tonumber(s.chaff) and tonumber(s.flare) then return { chaff = tonumber(s.chaff), flare = tonumber(s.flare) } end end
	local function leggi_() local u = aereo(); if not u then return esporta() end; if not u:isExist() then return nil end
		local l, per = {}, {}; for _, a in ipairs(u:getAmmo() or {}) do local d = a.desc or {}; if d.category ~= 0 then local s = d.displayName or d.typeName or "?"; if not per[s] then per[s] = { s = s, n = 0 }; l[#l + 1] = per[s] end; per[s].n = per[s].n + (a.count or 0) end end      -- 0 = colpi di cannone
		return { kg = u:getFuel() * E.D.PIENO_KG, armi = l, volo = u:inAir() } end
	local function leggi() local q = leggi_(); if q then q.cm = cartucce() end; return q end      -- senza permesso di lettura la riga delle contromisure non si mostra
	local function togli() if E.P then E.P.via(); E.P = nil end end
	R.b1b_via = function() E.A = nil; togli(); chiudi() end
	-- registro: che cosa si e' ordinato, se il tempo di gioco scorre, che cosa risponde la squadra di terra
	local function chiedi(f, ...) if type(f) ~= "function" then return "?" end; local ok, r = pcall(f, ...); return ok and tostring(r) or "?" end
	local function stato() local C = G.DCS or {}; return "tempo=" .. chiedi(R.getModelTime) .. " pausa=" .. chiedi(C.getPause) .. " aereo=" .. (aereo() and "si" or "NO") end
	local function ordine() local n, k = 0, 0; for _, p in pairs(R.currentPayload.pylons or {}) do k = k + 1; if (p.count or 0) > 0 then n = n + 1 end end
		nota("ordine: stazioni " .. n .. "/" .. k .. ", carburante " .. chiedi(function() return R.sldrFuel:getValue() end) .. "%, contromisure " .. chiedi(function() return R.sldrChaff:getValue() .. "+" .. R.sldrFlare:getValue() end) .. ", on_ok=" .. type(R.on_ok) .. ", " .. stato())
		local t0 = G.os.clock(); G.require("UpdateManager").add(function() if G.os.clock() - t0 < 5 then return end; nota("ordine: dopo 5 s " .. stato()); return true end) end
	local Q = G.RadioCommandDialogsPanel
	if Q and Q.onMsgStart and not Q.b1b_msg then local f = Q.onMsgStart; Q.b1b_msg = true
		Q.onMsgStart = function(m, a, testo, ...) pcall(function() local e, B = m:getEvent(), G.Message; if (e > B.wMsgGroundCrewNull and e < B.wMsgGroundCrewMaximum) or (e > B.wMsgLeaderToGroundCrewNull and e < B.wMsgLeaderToGroundCrewMaximum) then nota("squadra di terra: " .. tostring(e) .. " " .. tostring(testo)) end end); return f(m, a, testo, ...) end end
	local function mostra() if E.A and not E.P then local w = G.require("dxgui").GetWindowSize(); local s = math.min(1, w / 1920); E.P = M.finestra(E.A, { x = math.floor(w - 480 * s), y = math.floor(90 * s), w = math.floor(460 * s), h = math.floor(E.A.A * s), z = 150, riserva = 40, immagini = M.IMMAGINI }) end end
	local function avanza(da, a)
		if not leggi() then return nota("avanzamento: aereo non leggibile, Export=" .. type(G.Export)) end; nota "avanzamento: aereo letto"
		local V = G.dofile(M.CARTELLA .. "carico_avanza.lua")(E.D, da, a, leggi, G.os.clock); togli(); E.A = V; V.passo(); mostra()
		G.require("UpdateManager").add(function() if E.A ~= V then return true end; local ok, r = pcall(V.passo); if not ok then nota("ERRORE nell'avanzamento: " .. tostring(r)) end
			if not ok or r == "via" then E.A = nil; togli(); return true end; if r and E.P then E.P.disegna() end end)
	end
	local function vietato(n, id) local P = R.currentPayload; local p = P.pylons[n] or {}; if T.passCivilFilter and not T.passCivilFilter(P.isCivil, id) then return true end; for _, q in ipairs(p.restricted or {}) do if q == id then return true end end; return false end
	local function apri()
		E.D, E.I = dati(R.currentUnit), memoria(T); local P = R.currentPayload; local t = {}
		for n, p in pairs(P.pylons) do if (p.count or 0) > 0 and p.clsid and p.clsid ~= "" then t[n] = p.clsid; E.I.prendi(n, p.clsid, p.settings) end end
		local H = ospite({ D = E.D, nome = "RIARMO", titolo = "Rearm and refuel", vietato = vietato }, T, E.I); H.adesso = function() return E.V.c end; H.cambiato = function() end
		-- in movimento (argomento 38 a 0, vedi scaletta() in avionica.lua) la squadra di terra non sente e l'ordine andrebbe perso: si dice prima. Se DCS non lascia leggere l'aereo si ordina lo stesso
		H.ostacolo = function() local f = (G.Export or {}).LoGetAircraftDrawArgumentValue; if not f then return end; local ok, v = pcall(f, 38); if ok and type(v) == "number" and v < .99 then return "PARK THE AIRCRAFT TO REACH THE GROUND CREW" end end
		E.annulla = function() H.chiudi(false) end
		local function porta() local P = R.currentPayload; local s = E.D.a_stazioni(E.V.c)      -- nella finestra di DCS, che resta quella che parla col gioco
			for n in pairs(s) do P.pylons[n] = P.pylons[n] or { clsid = "", count = 0 } end
			for n, p in pairs(P.pylons) do local id = s[n]; if id ~= (p.clsid ~= "" and (p.count or 0) > 0 and p.clsid or nil) then p.clsid, p.count, p.settings = id or "", id and 1 or 0, id and E.I.dai(n, id) or nil end end
			R.sldrFuel:setValue(math.floor(E.V.c.carb / E.D.PIENO_KG * 100 + .5))
			if R.sldrChaff and R.sldrFlare then R.sldrChaff:setValue(0); R.sldrFlare:setValue(E.V.c.flare); R.sldrChaff:setValue(E.V.c.chaff) end end      -- prima zero: cosi' la somma non passa mai il limite
		H.chiudi = function(ok) if ok then porta() end; chiudi(); if ok then local a = E.D.copia(E.V.c); if not E.D.uguali(E.prima, a) then prova("avanzamento", avanza, E.prima, a) end; prova("registro ordine", ordine); R.onButtonOk(R.btnOk) else R.onButtonCancel(R.btnCancel) end; if E.A then prova("avanzamento", mostra) end end
		H.originale = function() porta(); chiudi(); R.window:setVisible(true); R.updateGrid(); R.updateWeight() end
		E.V = vista(E.D, H); E.V.c = E.D.da_stazioni(t); E.V.c.carb = tonumber(P.numFuel) or 0; E.V.c.chaff, E.V.c.flare = E.D.limita_cm(P.numChaff, P.numFlare); E.prima = E.D.copia(E.V.c); togli()
		local w, h = G.require("dxgui").GetWindowSize(); local s = math.min(1, (w - 40) / 1600, (h - 40) / 900); local a, b = math.floor(1600 * s), math.floor(900 * s)
		E.F = M.finestra(E.V, { x = math.floor((w - a) / 2), y = math.floor((h - b) / 2), w = a, h = b, z = 200, cabina = true, immagini = M.IMMAGINI, esc = function() H.chiudi(false) end }); R.window:setVisible(false)
		local V, prima = E.V, H.ostacolo(); G.require("UpdateManager").add(function() if E.V ~= V or not E.F then return true end; local s = H.ostacolo(); if s ~= prima then prima = s; prova("scaletta", E.F.disegna) end end)
	end
	-- CTRL+C con la schermata aperta la chiude, come CANCEL
	R.isVisible = function() return E.F ~= nil or R.window:isVisible() end
	R.update = function(p) if E.F and p and p.unitType == M.TIPO then return vecchie.update(p) end; chiudi(); E.nostro = p and p.unitType == M.TIPO; return vecchie.update(p) end
	R.show = function(b) if b and E.F then return prova("chiusura", E.annulla) end; chiudi(); local r = vecchie.show(b); if b and E.nostro and not prova("apertura del riarmo", apri) then chiudi(); R.window:setVisible(true) end; return r end
	nota "agganciata al riarmo"
end

function M.a_terra(g, R, mod, unita)
	g.B1B_IBS_UNITA = unita      -- DCS ricrea menu e finestra piu' volte: vale sempre l'ultimo menu, non quello di quando ci si e' agganciati (chiamata da comm.lua)
	G = g; M.CARTELLA, M.MOD, M.IMMAGINI = mod .. "/Carico/", mod, mod .. "/ImagesGui/"; prova("aggancio al riarmo", M.riarmo, R)
end
function M.init(api, cartella, mod)
	if M.fatto then return end; M.fatto = true; rete = api and api.net; nota("avvio; " .. vede()); G = mondo(api); if not G then return nota "ambiente dell'interfaccia non trovato: resta la schermata di DCS" end
	M.CARTELLA, M.MOD, M.IMMAGINI = cartella, mod, mod .. "/ImagesGui/"
	local ed, ri = false, false; local U = api and api.UpdateManager or G.require "UpdateManager"
	nota "in attesa delle schermate di DCS"
	U.add(function()      -- le due schermate vengono create piu' tardi: si aspettano, un controllo per fotogramma
		if not ed then local L = G.package.loaded.me_loadout; if type(L) == "table" and L.show and L.window then ed = true; prova("aggancio all'editor", M.editor, L) end end
		if not ri then local R = G.package.loaded.MissionResourcesDialog; if type(R) == "table" and R.show and R.window then ri = true; prova("aggancio al riarmo", M.riarmo, R) end end
		return ed and ri end)
end
return M
