-- Accensione e spegnimento: posizioni a freddo, utenze che dipendono dalle barre (schermi, INS, radar, CDU), raffreddamento dell'avionica,
-- servizi a terra (corrente e aria esterne), avvio e spegnimento automatici che muovono gli interruttori veri.
-- La fisica (barre, APU, avviatori) sta in sorgenti/fm/impianti.h. Fonti e stime: avviamento_lavoro/FONTI.md. "(s)" = stima nostra.
local M = {}
M.COMANDI = { AVVIO = 10222, SPEGNI = 10223, FERMA = 10224, CORRENTE = 10228, ARIA = 10229, SCALA = 10230 }      -- FERMA: 10224-10227, motori 1-4
-- posizioni diverse da soffitto.lua quando l'aereo e' freddo in parcheggio (nomi del pannello superiore, poi argomenti)
M.FREDDO = { BATT = 1, EMERG_GEN = 1, EXT_PWR = 1 }
M.FREDDO_ARG = { [481] = 0 }                                      -- RAD ALT OFF
M.BUIO = 60                                                       -- secondi senza corrente oltre i quali un apparato riparte da freddo (s)
M.AVVIO = { L_PFD = 6, DAVANTI = 12, DIETRO = 25, CDU = 10 }      -- secondi fra la corrente e l'immagine, partendo da freddo (s)
M.INS = { TERRA = 240, VOLO = 60 }                                -- come posto.lua (s)
M.CALDO, M.LIMITE, M.TAU = 71, 85, 900                            -- gradi C dell'avionica: avviso, spegnimento del radar, costante di tempo (s)

local function lim(x, a, b) return x < a and a or x > b and b or x end

-- c: e (AVIO_LEGAMI), avio, v(nome) e premi(nome, x) per il pannello superiore, va(arg) e premi_a(arg, x), muovi(nome, x), muovi_a(arg, x), dice(testo)
function M.collega(c)
	local e, avio, v, va = c.e, c.avio, c.v, c.va; local fm, ordina = e.fm, e.ordina; local S = c.S or {}
	local a = { freddo = false, servizi = { gpu = false, gca = false, scala = false }, temp = 20, ferma = 0 }      -- servizi: corrente e aria esterne, allineati fra le cabine (gruppo AVVIAMENTO)
	local R, P = avio.oso.radar, avio.posto
	local function terra() return fm "TERRA" > .5 end
	local function dice(t) a.testo = t; if c.dice then c.dice(t) end end

	-- ---------------------------------------------------------------- partenza
	function a.a_freddo()
		a.freddo = true; for n, x in pairs(M.FREDDO) do c.muovi(n, x) end; for n, x in pairs(M.FREDDO_ARG) do c.muovi_a(n, x) end
		for _, q in pairs(P.ins) do q.on, q.t, q.err = false, 0, nil end; P.modo, P.vel = "GPS", "GPS"; R.on = false
		for _, g in pairs(a.gruppi) do g.freddo, g.su, g.giu = true, 0, M.BUIO end
	end
	local deciso = false
	-- DCS dichiara il tipo di partenza; se la cabina non lo riceve decide lo stato dei motori al primo scambio col modello di volo
	function a.inizio(tipo) if tipo then deciso = true; if tipo == "GROUND_COLD" then a.a_freddo() end end end
	local function decidi() if deciso or fm "ATTIVO" < .5 then return end; deciso = true; local m = 0; for i = 1, 4 do m = math.max(m, fm("N2" .. i)) end; if terra() and m < .05 and fm "APU1" + fm "APU2" == 0 then a.a_freddo() end end

	-- ---------------------------------------------------------------- utenze per livello: tempo di accensione solo dopo un buio lungo
	a.gruppi = { L_PFD = { min = 1 }, DAVANTI = { min = 2 }, DIETRO = { min = 4 }, CDU = { min = 2 } }; for _, g in pairs(a.gruppi) do g.freddo, g.su, g.giu = false, 0, 0 end
	function a.gruppo(n) local q = n:match "^%u+_([LR]_%u+)_%u+$"; return q == "L_PFD" and "L_PFD" or q and "DAVANTI" or "DIETRO" end
	function a.pronto(k) local g = a.gruppi[k]; return g.si and (not g.freddo or g.su >= M.AVVIO[k]) or false end
	function a.schermo(n, liv) if n == "LUM_TAB" then return liv >= 2 end; return a.pronto(a.gruppo(n)) end      -- lo schermo centrale ha gia' la sua sequenza (tablet.lua)
	local function utenze(dt, liv)
		local era = a.in_corso; a.in_corso = false
		for k, g in pairs(a.gruppi) do g.si = liv >= g.min
			if g.si then g.su = g.su + dt; g.giu = 0; if g.freddo and g.su >= M.AVVIO[k] then g.freddo = false end; a.in_corso = a.in_corso or g.freddo else g.su = 0; g.giu = g.giu + dt; if g.giu >= M.BUIO then g.freddo = true end end end
		a.rifai = era or a.in_corso
		-- CDU
		local b = a.pronto "CDU"; if b ~= a.cdu then a.cdu = b; avio.cdu_spento = not b; e.schermo("AV_C_BRT", b and (avio.cdu_lum or 1) or 0) end
		-- INS sulla barra essenziale (s): si ferma l'allineamento senza corrente o in movimento; dopo un buio lungo ricomincia
		local corrente, mosso = liv >= 2, terra() and (c.velocita and c.velocita() or 0) > 1.5
		a.ins_giu = corrente and 0 or (a.ins_giu or 0) + dt
		for n, q in pairs(P.ins) do q.fermo = not corrente or mosso
			if q.on and a.ins_giu >= M.BUIO and (q.err or q.t > 0) then q.t, q.err = terra() and M.INS.TERRA or M.INS.VOLO, nil; if P.modo == n then P.modo = "GPS" end; if P.vel == n then P.vel = "GPS" end end end
		-- radar sulle barre primarie: senza rete si spegne; se il buio e' breve riprende da solo
		if liv < 4 then a.r_giu = (a.r_giu or 0) + dt; if R.on then a.r_era = true; R.on = false; R.dice "RADAR NO POWER" end
		else if a.r_era and (a.r_giu or 0) < M.BUIO then R.on = true end; a.r_era, a.r_giu = nil, 0 end
		-- raffreddamento: aria condizionata, presa dinamica o aria esterna (s)
		local pos, est = v "AVIONICS_AIR_FWD", fm "TEMP"; local ram = pos > .5 and fm "CAS_MS" > 50; a.raffredda = a.vivo "gca" or ram or pos < -.5 and c.aria() or false
		local meta = est + (liv >= 4 and 95 or liv >= 2 and 45 or 0) * (a.raffredda and .12 or 1); if a.raffredda and liv >= 2 then meta = lim(meta, -40, 45) end
		a.temp = a.temp + (meta - a.temp) * (1 - math.exp(-dt / (a.raffredda and M.TAU / 5 or M.TAU)))
		if a.temp > M.LIMITE and R.on then R.on = false; R.dice "RADAR OVERHEAT" end
	end
	function a.caldo() return a.temp > M.CALDO end

	-- ---------------------------------------------------------------- servizi a terra
	function a.evento(n) if n == "GroundPowerOn" then a.servizi.gpu = true elseif n == "GroundPowerOff" then a.servizi.gpu = false elseif n == "GroundAirOn" then a.servizi.gca = true elseif n == "GroundAirOff" then a.servizi.gca = false end end
	local function fermo() return terra() and (c.velocita and c.velocita() or 0) < 1 end
	-- La squadra di terra (fm/terra.h) ci mette il suo tempo: a.servizi e' la richiesta, a.vivo(k) dice se corrente o aria ci sono davvero. Senza la squadra (SQUADRA 0: modello di volo assente) vale la richiesta.
	local NOME, prima = { gpu = "GROUND POWER", gca = "GROUND COOLING AIR" }, {}
	local function squadra() return fm "SQUADRA" > .5 end
	function a.vivo(k) if squadra() then return fm(k == "gpu" and "GPU_OK" or "GCA_OK") > .5 end; return a.servizi[k] end
	local function servizio(k) local n = NOME[k]; if not a.servizi[k] and not fermo() then return dice(n .. ": AIRCRAFT MUST BE PARKED") end; a.servizi[k] = not a.servizi[k]
		dice(n .. (squadra() and (a.servizi[k] and ": CREW CONNECTING" or ": CREW DISCONNECTING") or a.servizi[k] and " CONNECTED" or " DISCONNECTED")) end
	local function segui_squadra()
		ordina("GPU", a.servizi.gpu and 1 or 0); ordina("GCA", a.servizi.gca and 1 or 0); ordina("SQUADRA", a.freddo and 1 or 0)      -- partendo a freddo la squadra e' gia' al suo posto
		if not squadra() then prima = {}; return end
		for k, n in pairs(NOME) do local x = a.vivo(k); if prima[k] ~= nil and x ~= prima[k] then dice(n .. (x and " CONNECTED" or " DISCONNECTED")) end; prima[k] = x end
		if fm "SQUADRA" > 1.5 then for k in pairs(NOME) do a.servizi[k] = false end end      -- l'aereo si e' mosso: la squadra se n'e' andata
	end

	-- ---------------------------------------------------------------- sequenze automatiche: ogni passo muove comandi e aspetta l'effetto vero
	local sq
	local function n2(i) return fm("N2" .. i) end
	local function girano(...) for _, i in ipairs { ... } do if n2(i) < .6 then return false end end; return true end
	local function metti(n, x) if math.abs(v(n) - x) > .01 then c.premi(n, x) end end
	local function metti_a(n, x) if math.abs(va(n) - x) > .01 then c.premi_a(n, x) end end
	local function tasto(n) c.premi_a(n, 1); c.premi_a(n, 0) end
	local function avviatore(l, x) for _, i in ipairs(l) do if x == 0 or n2(i) < .58 then metti_a(598 + i, x) end end end
	local function coppia(l) return { ("ENGINES %d AND %d"):format(l[1], l[2]), fai = function() avviatore(l, 1) end, finche = function() return girano(l[1], l[2]) end, dopo = function() avviatore(l, 0) end, max = 110,
		guasto = function() for _, i in ipairs(l) do if n2(i) < .6 and fm("EGT" .. i) > 725 then return "ENGINE " .. i .. " HOT START" end end end } end
	local function apu_su() return fm "APU1" > .95 and fm "APU2" > .95 and fm "PSI2" > 3500 and fm "PSI4" > 3500 and fm "LIVELLO" >= 3 end
	local function via()
		return {
			{ "BATTERY", fai = function() if fm "PARK" < .5 then tasto(509) end; metti("BATT", -1) end, finche = function() return fm "LIVELLO" >= 1 end, max = 5 },
			{ "PANEL SETUP", fai = function() for _, i in ipairs { 1, 2, 4 } do metti("GEN_" .. i, -1); metti("CSD_DECOUPLE_" .. i, 0) end; metti("EMERG_GEN", 0); metti_a(603, 0); for i = 1, 4 do metti("ENG_BLEED_AIR_" .. i, 0) end; metti("AIR_SOURCE_1", 0); metti("AIR_SOURCE_2", 0); metti("AVIONICS_AIR_FWD", -1)
				metti("APU_L_DRIVE", 0); metti("APU_R_DRIVE", 0); metti("APU_CRSVR_AIR", 1); metti("APU_L_BLEED_AIR", 0); metti("APU_R_BLEED_AIR", 0) end, attesa = 1 },
			{ "APU L AND R", fai = function() for _, l in ipairs { "L", "R" } do metti("APU_MODE_" .. l, 1); if fm(l == "L" and "APU1" or "APU2") < .95 then metti("APU_MODE_" .. l, -1) else metti("APU_MODE_" .. l, 0) end end end, attesa = 1, dopo = function() metti("APU_MODE_L", 0); metti("APU_MODE_R", 0) end },
			{ "APU RUN UP", finche = apu_su, max = 60 },
			{ "INS ALIGN", fai = function() for i = 1, 2 do if not P.ins["INS " .. i].on then tasto(1484 + i) end end; metti_a(481, .2) end, attesa = 1 },
			coppia { 2, 4 }, coppia { 1, 3 },
			{ "GENERATORS", finche = function() return fm "LIVELLO" >= 4 end, max = 15 },
			{ "APU SHUTDOWN", fai = function() for _, l in ipairs { "L", "R" } do metti("APU_MODE_" .. l, 1); metti("APU_" .. l .. "_BLEED_AIR", 1) end; if not R.on then tasto(1484) end end, attesa = 2 } }, "AUTO START", "COMPLETE. WAIT FOR INS ALIGN BEFORE TAXI"
	end
	local function giu()
		return {
			{ "PARKING BRAKE", fai = function() if fm "PARK" < .5 then tasto(509) end end, finche = function() return fm "PARK" > .5 end, max = 3 },
			{ "AVIONICS OFF", fai = function() if R.on then tasto(1484) end; for i = 1, 2 do if P.ins["INS " .. i].on then tasto(1484 + i) end end; metti_a(481, 0); metti("EMERG_GEN", 1) end, attesa = 1 },
			{ "ENGINES", fai = function() a.ferma = 15 end, finche = function() for i = 1, 4 do if n2(i) > .2 then return false end end; return true end, max = 60, dopo = function() a.ferma = 0 end },
			{ "APU OFF", fai = function() for _, l in ipairs { "L", "R" } do metti("APU_MODE_" .. l, 1); metti("APU_" .. l .. "_BLEED_AIR", 1) end; metti("EXT_PWR", 1) end, finche = function() return fm "APU1" < .3 and fm "APU2" < .3 end, max = 30 },
			{ "BATTERY OFF", fai = function() metti("BATT", 1) end, finche = function() return fm "LIVELLO" < 1 end, max = 5 } }, "AUTO SHUTDOWN", "COMPLETE"
	end
	local function parti(f) local l, n, fine = f(); sq = { l = l, n = n, fine = fine, i = 0 }; dice(n .. " STARTED") end
	local function chiudi(t) for i = 1, 4 do if va(598 + i) ~= 0 then c.premi_a(598 + i, 0) end end; a.ferma = 0; dice(sq.n .. " " .. t); sq = nil end
	function a.sequenza() return sq and sq.n, sq and sq.l[sq.i] and sq.l[sq.i][1] end
	local function pilota() local l = avio.link; return not l or l.pilota == nil or l.pilota == l.id end      -- multicrew: la sequenza la esegue solo la cabina che ha il modello di volo; gli interruttori mossi passano alle altre come ogni comando
	function a.avvia() if not pilota() then return dice "AUTO START: PILOT STATION ONLY" end; if sq then return chiudi "CANCELLED" end; if not terra() then return dice "AUTO START: ON GROUND ONLY" end; parti(via) end
	function a.spegni() if not pilota() then return dice "AUTO SHUTDOWN: PILOT STATION ONLY" end; if sq then return chiudi "CANCELLED" end; if not fermo() then return dice "AUTO SHUTDOWN: AIRCRAFT MUST BE PARKED" end; parti(giu) end
	local function guida(dt)
		if not sq then return end; local q = sq.l[sq.i]
		if q then sq.t = sq.t + dt; local g = q.guasto and q.guasto(); if g then return chiudi("STOPPED: " .. g) end
			local ok; if q.finche then ok = sq.t > .2 and q.finche() else ok = sq.t >= q.attesa end
			if not ok then if q.max and sq.t > q.max then chiudi("STOPPED AT " .. q[1]) end; return end; if q.dopo then q.dopo() end end
		sq.i, sq.t = sq.i + 1, 0; q = sq.l[sq.i]; if not q then return chiudi(sq.fine) end; dice(sq.n .. ": " .. q[1]); if q.fai then q.fai() end
	end

	-- ---------------------------------------------------------------- comandi e ciclo
	a.azioni = { [M.COMANDI.AVVIO] = function(x) if x > .5 then a.avvia() end end, [M.COMANDI.SPEGNI] = function(x) if x > .5 then a.spegni() end end,
		[M.COMANDI.CORRENTE] = function(x) if x > .5 then servizio "gpu" end end, [M.COMANDI.ARIA] = function(x) if x > .5 then servizio "gca" end end,
		-- scaletta d'ingresso sotto la fusoliera: si abbassa solo da fermi a terra, si ritira quando si vuole
		[M.COMANDI.SCALA] = function(x) if x <= .5 then return end; local s = a.servizi; if not s.scala and not fermo() then return dice "CREW LADDER: AIRCRAFT MUST BE PARKED" end; s.scala = not s.scala; dice(s.scala and "CREW LADDER LOWERING" or "CREW LADDER RAISING") end }
	local tenuti = { 0, 0, 0, 0 }; for i = 1, 4 do a.azioni[M.COMANDI.FERMA + i - 1] = function(x) if x > .5 then tenuti[i] = .5 end end end      -- taglio del combustibile di un motore: mezzo secondo
	local auto0, mossa
	function a.passo(dt, liv)
		decidi(); if fm "ATTIVO" < .5 then return end
		ordina("AUTO_SI", 1); local k = fm "AUTO"; if auto0 and k ~= auto0 and pilota() then if k % 2 == 1 then a.avvia() else a.spegni() end end; auto0 = k      -- tasti Engines Start e Stop di DCS, inoltrati dal modello di volo
		if a.servizi.gpu and (c.velocita and c.velocita() or 0) > 1.5 then a.servizi.gpu = false; dice "GROUND POWER DISCONNECTED" end; if a.servizi.gca and (c.velocita and c.velocita() or 0) > 1.5 then a.servizi.gca = false end
		if a.servizi.scala then local g = terra(); if not g then a.servizi.scala = false; dice "CREW LADDER RAISING" elseif not mossa and (c.velocita and c.velocita() or 0) > 1.5 then dice "CREW LADDER IS DOWN" end; mossa = g and (c.velocita and c.velocita() or 0) > 1.5 end      -- in rullaggio resta com'e' e lo si dice una volta; staccate le ruote si ritira da sola
		segui_squadra(); guida(dt); utenze(dt, liv)
		local f = a.ferma; if f == 0 then for i = 1, 4 do if tenuti[i] > 0 then tenuti[i] = tenuti[i] - dt; f = f + 2 ^ (i - 1) end end end; ordina("FERMA", f)
		local x = v "EXT_PWR"; local b = (a.vivo "gpu" and 1 or 0) + (math.abs(x) < .5 and 2 or 0) + (x < -.5 and 4 or 0); for i, g in ipairs { "GEN_1", "GEN_2", "GEN_4" } do if v(g) > .5 then b = b + 4 * 2 ^ i end end; ordina("EST", b)
	end
	return a
end
return M
