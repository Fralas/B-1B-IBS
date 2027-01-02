-- B-1B IBS: legge i dati di volo di DCS, muove gli strumenti e collega i comandi al nostro modello di volo (bin/B1B_IBS_FM.dll).
-- Regola: cio' che DCS non fornisce resta fermo, con la bandierina OFF in vista dove esiste. Niente valori inventati.
dofile(LockOn_Options.script_path .. "command_defs.lua")
dofile(LockOn_Options.script_path .. "devices.lua")

local dev  = GetSelf()
local dati = get_base_data()
local dc   = device_commands
local PASSO = 0.05
make_default_activity(AVIO_RITMO or PASSO)      -- AVIO_RITMO: ciclo.lua, che chiama update() a 20 al secondo e AVIO_VELOCE a ogni passo

local DEG, FT, KT, LB = 180 / math.pi, 3.28084, 1.94384, 2.20462
local function limita(x, a, b) return x < a and a or x > b and b or x end

-- Scrittura dei parametri letti da mainpanel_init.lua
local param = {}
local function metti(nome, v)
	if v ~= v then return end      -- NaN
	local h = param[nome]
	if not h then h = get_param_handle("B1B_" .. nome); param[nome] = h end
	h:set(v)
end

-- Lettura protetta: se DCS non ha un dato, lo segnala una volta nel registro e restituisce nil
local assenti = {}
local function leggi(nome)
	local f = dati[nome]
	local ok, v = false, nil
	if f then ok, v = pcall(f) end
	if ok and type(v) == "number" then return v end
	if not assenti[nome] then assenti[nome] = true; print_message_to_user_log("dato assente: " .. nome) end
end
function print_message_to_user_log(t) if log and log.write then log.write("B-1B IBS", log.INFO or 0, t) elseif print then print("B-1B IBS: " .. t) end end

-- Contatori a tamburo: solo l'ultima cifra scorre, le altre scattano
local flusso_ff = 0
local SEGMENTI = { "ABCDEF", "BC", "ABDEG", "ABCDG", "BCFG", "ACDFG", "ACDEFG", "ABC", "ABCDEFG", "ABCDFG" }      -- da 0 a 9
local function cifre(nome, n, valore)
	valore = limita(valore, 0, 10 ^ n - 1)
	for i = 1, n do
		local peso = 10 ^ (n - i)
		local c = (valore / peso) % 10
		if i < n then
			local giu = valore % peso
			c = math.floor(c) + math.max(0, giu - (peso - 1))
		end
		metti(nome .. "_CIFRA" .. i, c)
	end
end

-- Scambio col modello di volo: fm("X") legge B1BFM_X, ordina("X", v) scrive B1BCMD_X
local canali = {}
local function canale(n) local h = canali[n]; if not h then h = get_param_handle(n); canali[n] = h end; return h end
local volo_di_chi_pilota, nomi_fm, noti_fm = nil, {}, {}      -- multicrew: avio/collegamento.lua
local function fm_qui(n) if not noti_fm[n] then noti_fm[n] = true; nomi_fm[#nomi_fm + 1] = n end; return tonumber(canale("B1BFM_" .. n):get()) or 0 end
local function fm(n) local q = fm_qui(n); return volo_di_chi_pilota and volo_di_chi_pilota(n) or q end
local function ordina(n, v) canale("B1BCMD_" .. n):set(v) end

local stato = {}                -- ultimo valore di ogni comando
local sincronia = false
local luci = false
local sof, SOF      -- pannello superiore: avio/soffitto.lua
local function voh(n) return tonumber(stato[dc["B1B_OVH_" .. n]]) or 0 end
local prova_incendio = false
local SPIE_INCENDIO = {}
for _, l in ipairs { "L", "R" } do for i = 1, 4 do SPIE_INCENDIO[#SPIE_INCENDIO + 1] = "FIRE_AGENT_LT_" .. l .. "_" .. i .. "_1" end end

function premi_comando(c, v, x)      -- i comandi oltre 3999 appartengono al dispositivo INOLTRO (vedi clickabledata.lua)
	if c > 3999 then return GetDevice(devices.INOLTRO):performClickableAction(c - 999, v, x) end
	return dev:performClickableAction(c, v, x)
end

local link, da_fuori = nil, false      -- collegamento fra le cabine; vero mentre si esegue un comando arrivato da un'altra
-- DCS ripete a SetCommand, 30-70 ms dopo, il comando mosso da performClickableAction. Se il comando era arrivato da un'altra cabina la ripetizione va scartata: rifarebbe l'effetto e rimbalzerebbe da una cabina all'altra
local ECO, mosse = .25, {}
local function eco(c, v) local q = mosse[c] or {}; mosse[c] = q; q[("%.4f"):format(v)] = get_absolute_model_time() end
local function e_eco(c, v) local q = mosse[c]; if not q then return false end; local t = q[("%.4f"):format(v)]; return t ~= nil and get_absolute_model_time() - t < ECO end
-- Levette sotto guardia: a guardia chiusa restano nella posizione sicura, e chiudere la guardia ce le riporta. CONV (1634) lo fa gia' avio/sgancio.lua
local LEVE, GUARDIE = {}, {}
for _, q in ipairs { { 458, 459, 0 }, { 1424, 1425, 0 }, { 1451, 1452, 0 }, { 1522, 1523, 0 }, { 1524, 1525, 0 }, { 1526, 1527, 0 }, { 1629, 1630, 0 }, { 1631, 1632, 0 }, { 2000, 2001, 1 }, { 2002, 2003, 1 }, { 2004, 2005, 1 }, { 2010, 2011, 0 }, { 2012, 2013, 0 }, { 2014, 2015, 0 }, { 2027, 2028, 0 } } do
	local l, g = comando_di_argomento[q[1]], comando_di_argomento[q[2]]; LEVE[l] = { g, q[3] }; GUARDIE[g] = { l, q[3] }
end
local function coperta(c, v) local q = LEVE[c]; return q and math.abs(v - q[2]) > .05 and (stato[q[1]] or 0) <= .5 and q or nil end
local muovi; muovi = function(comando, v)        -- porta un comando nella posizione giusta senza rieseguirne la funzione
	if stato[comando] == v then return end
	local cop = coperta(comando, v); if cop then muovi(cop[1], 1) end      -- mossa dalla procedura automatica o da un tasto: prima si apre la guardia
	stato[comando] = v; if da_fuori then eco(comando, v) end
	sincronia = true
	premi_comando(comando, v, true)
	sincronia = false
	if link and not da_fuori then link.posizione(comando, v) end
end

local function regola_luci(x) for _, n in ipairs(SOF.MANOPOLE) do muovi(dc["B1B_OVH_" .. n], x) end end      -- tasto L: tutte le manopole insieme
local function esegui(n, v) dispatch_action(nil, n, v) end

local ala_mossa = 0      -- ultimo movimento delle leve della freccia
local azioni = {
	[dc.B1B_LDG_GR_HANDLE] = function(v) esegui(v > 0.5 and dcs.carrello_su or dcs.carrello_giu) end,
	[dc.B1B_LEVA_FLAP_SLAT] = function(v, prima)
		local giu = v > 0.5
		if giu ~= (prima > 0.5) then esegui(dcs.flap, giu and 3 or 0) end
	end,
	[dc.B1B_TO_LDG_02_PARKING_BRAKE] = function(v) if v > 0.5 then ordina("PARCHEGGIO", fm("PARK") > 0.5 and 0 or 1) end end,
	[dc.B1B_TO_LDG_05_NWS] = function(v) ordina("STERZO_TAXI", v < 0.5 and 1 or 0) end,
	[dc.B1B_FRECCIA_ALARE_SX] = function(v) ala_mossa = get_absolute_model_time(); ordina("FRECCIA", 15 + 52.5 * v) end,
	[dc.B1B_FRECCIA_ALARE_DX] = function(v) ala_mossa = get_absolute_model_time(); ordina("FRECCIA", 15 + 52.5 * v) end,
	[dc.B1B_FIRE_WARN_EXTGH_10_PUSH_TO_TEST] = function(v) prova_incendio = v > 0.5 end,
}
local tocchi_statuetta = 0
azioni[4900] = function(v) if v > .5 then tocchi_statuetta = tocchi_statuetta + 1; ordina("STAT_01_TOCCO", tocchi_statuetta) end end
for i = 1, 4 do
	azioni[dc["B1B_ENG_START_0" .. i]] = function(v) ordina("AVVIO" .. i, v > 0.5 and 1 or 0) end
	for _, l in ipairs { "ALTER_THROT_0", "SIDE_L_ALTER_THROT_0" } do azioni[dc["B1B_" .. l .. i .. "_ALTER_THROT_" .. i]] = function(v) ordina("MANETTA" .. i, v) end end
end
-- DCS fonde i comandi uguali dati nello stesso istante: i tre dell'eiezione partono a mezzo secondo l'uno dall'altro.
local lanci, t_lancio = 0, 0
-- Eiezione: servono entrambe le maniglie dello stesso sedile, per non lanciarsi con un clic sbagliato
for _, c in ipairs { { 25, 26 }, { 41, 42 }, { 2240, 2241 }, { 2242, 2243 } } do for _, a in ipairs(c) do azioni[comando_di_argomento[a]] = function(v) if v > .5 and (stato[comando_di_argomento[c[1]]] or 0) > .5 and (stato[comando_di_argomento[c[2]]] or 0) > .5 then lanci, t_lancio = 3, 0 end end end end
-- Trim: barra avanti/indietro e lati; levette di riserva UP/DN e L/R
for _, l in ipairs { "SX", "DX" } do
	azioni[dc["B1B_BARRA_" .. l .. "_TRIM_BECCHEGGIO"]] = function(v) ordina("TRIM_B", v) end
	azioni[dc["B1B_BARRA_" .. l .. "_TRIM_ROLLIO"]] = function(v) ordina("TRIM_R", v) end
end
for _, n in ipairs { "FLT_CONTR_AUX_01_STBY_PITCH_TRIM", "SIDE_L_TRIM_01_STBY_PITCH_TRIM" } do azioni[dc["B1B_" .. n]] = function(v) ordina("TRIM_BS", -v) end end
for _, n in ipairs { "FLT_CONTR_AUX_02_YAW_TRIM", "SIDE_L_TRIM_02_YAW_TRIM" } do azioni[dc["B1B_" .. n]] = function(v) ordina("TRIM_I", v) end end

dev:listen_command(dcs.luce_cabina)

local avio
-- come passa alle altre cabine un comando dato qui: "fa" si ripete per intero; "ferma" si muove soltanto (espulsione: ognuno decide per se'); "mano" lo vede solo la mano dell'OSO; nil resta qui
local SOLO_LEVA, CLIC, posto_di = {}, {}, nil; for _, a in ipairs { 25, 26, 41, 42, 2240, 2241, 2242, 2243 } do SOLO_LEVA[comando_di_argomento[a]] = true end; for _, c in pairs(device_commands) do CLIC[c] = true end; for _, c in pairs(comando_di_argomento) do CLIC[c] = true end
local TASTI_COMUNI = { { 10120, 10133 }, { 10175, 10175 }, { 10192, 10200 }, { 10203, 10203 }, { 10210, 10211 }, { 10215, 10221 }, { 10224, 10227 }, { 10236, 10240 } }      -- gli altri tasti agiscono sullo stato dei gruppi, che passa per conto suo; 10187, 350 e 351 (sgancio) restano qui
local function modo_di(c) if SOLO_LEVA[c] then return "ferma" elseif CLIC[c] or c > 4800 and c < 5000 then return "fa" elseif c == 10152 then return "mano" end; for _, q in ipairs(TASTI_COMUNI) do if c >= q[1] and c <= q[2] then return "fa" end end; if c >= 10228 and c <= 10230 or c >= 10204 and c <= 10209 or c >= 10231 and c <= 10235 or c >= 10241 and c <= 10254 then return "muto" end; if c >= 10140 and c <= 10202 and c ~= 10162 and c ~= 10187 and not (c >= 10140 and c <= 10145) and not (c >= 10163 and c <= 10168) then return "muto" end end
local function chiusa(comando, v)      -- la guardia che si chiude spinge la levetta nella posizione sicura
	local q = v <= .5 and GUARDIE[comando]; if not q or math.abs((stato[q[1]] or q[2]) - q[2]) < .05 then return end
	local prima = stato[q[1]]; muovi(q[1], q[2]); local f = azioni[q[1]]; if f then f(q[2], prima) else avio.comando(q[1], q[2]) end
end
local dai_tasti, TASTI_CAB = false, nil      -- vero mentre un tasto o un asse muove un comando della cabina: avio/tasti.lua
local SPIA = nil      -- spia dei comandi generali di DCS: acceso in fondo al file, solo col file B1B_SPIA_COMANDI.txt
function SetCommand(comando, v)
	if SPIA and SPIA[comando] then print_message_to_user_log(("B1B spia: comando DCS %d valore %s"):format(comando, tostring(v))); return end
	if TASTI_CAB and TASTI_CAB.mio(comando) then return TASTI_CAB.comando(comando, v) end
	if sincronia or not da_fuori and not dai_tasti and e_eco(comando, v) then return end
	local cop = coperta(comando, v); if cop then stato[comando] = v; muovi(comando, cop[2]); return end      -- guardia chiusa: la levetta non si muove
	if comando == dcs.luce_cabina then luci = not luci; regola_luci(luci and 1 or 0); return end      -- le manopole mosse passano da muovi, che le ripete alle altre cabine
	local prima = stato[comando] or 0
	local function fa() stato[comando] = v; local f = azioni[comando]; if f then f(v, prima) else avio.comando(comando, v) end end
	local modo = link and not da_fuori and modo_di(comando); if modo then link.locale(comando, v, modo, fa) else fa() end
	chiusa(comando, v)
end
-- Un tasto muove il comando come il mouse: prima la funzione (guardie, altre cabine), poi la leva nella posizione rimasta. La ripetizione che DCS rimanda dopo si scarta
local function clic_da_tasto(c, v)
	local era = dai_tasti; dai_tasti = true; local ok, e = pcall(SetCommand, c, v); dai_tasti = era
	if not ok then print_message_to_user_log("tasti: comando " .. c .. ": " .. tostring(e)); return end
	if not CLIC[c] then return end; local x = stato[c] or v; eco(c, x); local s = sincronia; sincronia = true; pcall(premi_comando, c, x, true); sincronia = s
end
-- ---------------------------------------------------------------- multicrew: comando arrivato da un'altra cabina. modo: "fa" muove il comando ed esegue, "ferma" muove soltanto, "leva" muove ed esegue solo la parte dell'avionica
local function remoto(comando, v, p, modo)
	local prima = stato[comando] or 0; da_fuori, posto_di = true, p
	local ok, e = pcall(function()
		if CLIC[comando] then muovi(comando, v) end; if modo == "ferma" then return end; stato[comando] = v; local f = azioni[comando]
		if f then if modo == "fa" then f(v, prima) end else avio.comando(comando, v) end; chiusa(comando, v) end)
	da_fuori, posto_di = false, nil; if not ok and not assenti["remoto" .. comando] then assenti["remoto" .. comando] = true; print_message_to_user_log("collegamento: comando " .. comando .. ": " .. tostring(e)) end
end

-- Navigazione, CDU, autopilota e schermi: cartella avio
local contatti_radar = {}
local function contatto(i)
	local c = contatti_radar[i]
	if not c then local p = ("RADAR_CONTACT_%02d_"):format(i); c = {}; for _, k in ipairs { "TIME", "RANGE", "AZIMUTH", "ELEVATION", "FRIENDLY" } do c[k] = get_param_handle(p .. k) end; contatti_radar[i] = c end
	if (tonumber(c.TIME:get()) or 0) <= 0 then return end
	return tonumber(c.RANGE:get()) or 0, tonumber(c.AZIMUTH:get()) or 0, tonumber(c.ELEVATION:get()) or 0, (tonumber(c.FRIENDLY:get()) or 0) > 0, tonumber(c.TIME:get()) or 0      -- TIME: secondi dall'ultima misura; DCS tiene in lista anche le vecchie
end
-- Emettitore radar ricevuto: azimut dal muso (rad) e stato (1 ricerca, 2 aggancio, 3 lancio)
local contatti_rwr = {}
local function emettitore(i)
	local c = contatti_rwr[i]
	if not c then local p = ("RWR_CONTACT_%02d_"):format(i); c = {}; for _, k in ipairs { "TIME", "AZIMUTH", "SIGNAL", "POWER", "UNIT_TYPE", "GENERAL_TYPE", "SOURCE" } do c[k] = get_param_handle(p .. k) end; contatti_rwr[i] = c end
	if (tonumber(c.POWER:get()) or 0) <= 0 or (tonumber(c.TIME:get()) or 99) > 7 then return end
	return tonumber(c.AZIMUTH:get()) or 0, tonumber(c.SIGNAL:get()) or 1, tonumber(c.POWER:get()) or 0, c.UNIT_TYPE:get(), tonumber(c.GENERAL_TYPE:get()), tonumber(c.SOURCE:get())      -- POWER: intensita' ricevuta, l'unica misura vicina a una distanza; UNIT_TYPE: nome dell'unita' (avio/tipi_radar.lua); SOURCE: numero dell'emettitore
end
-- Radio UHF di DCS e avvisi acustici. Ogni chiamata e' protetta: se DCS non la conosce lo scrive una volta nel registro.
local AP, ics, t_radio, voluta = {}, nil, 0, nil      -- apparati di DCS: la UHF 1 ne usa tre, uno per banda (UHF, VHF, FM); la UHF 2 il suo
local function prova(chi, d, f, ...) if not d or not d[f] then if not assenti[chi .. f] then assenti[chi .. f] = true; print_message_to_user_log(chi .. ": manca " .. f) end; return end
	local ok, r = pcall(d[f], d, ...); if ok then return r elseif not assenti[chi .. f] then assenti[chi .. f] = true; print_message_to_user_log(chi .. ": " .. f .. ": " .. tostring(r)) end end
-- un apparato di DCS: si manda solo cio' che cambia. q = { hz, mod, on, vol, sq, guardia } da avio/apparati.lua
local function regola(n, q, on)
	local a = AP[n]; if not a or not a.d then return end
	local function di(k, x, f, ...) if a[k] ~= x then a[k] = x; prova(n, a.d, f, ...) end end
	if on then di("mod", q.mod, "set_modulation", q.mod); di("hz", q.hz, "set_frequency", q.hz) end      -- a radio spenta DCS resta sull'ultima frequenza
	di("on", on, "set_on_off", on); if not on then return end
	di("vol", q.vol, "set_volume", q.vol); di("sq", q.sq, "set_squelch_on_off", q.sq)
	if q.guardia then di("gf", q.guardia, "set_guard_frequency", q.guardia); di("gm", 0, "set_guard_modulation", 0) end
	di("g", q.guardia and true or false, "set_guard_on_off", q.guardia and true or false)
end
local trasmette
-- indirizzo dell'apparato (dev.link, 64 bit) come numero: serve alla DLL per renderlo il comunicatore in uso di DCS (segui_radio in fm/dcs.cpp)
local function indirizzo(d) local s = d and tostring(d.link):match "(%x+)%s*$"; if not s then return 0 end; local n = 0; for c in s:gmatch "%x" do n = n * 16 + tonumber(c, 16) end; return n end
local function sintonia(q) voluta = q; if not AP.UHF then return end
	local u, w = q[1], q[2]; if u.hz then AP.banda = u.hz < 88e6 and "FM" or u.hz < 225e6 and "VHF" or "UHF" end; local b = AP.banda or "UHF"
	for _, n in ipairs { "UHF", "VHF", "FM" } do regola(n, u, u.on and n == b) end; regola("UHF2", w, w.on)
	local n = q.tx == 2 and AP.UHF2.d and "UHF2" or b; if n ~= trasmette then trasmette = n; if ics then prova("interfono", ics, "set_communicator", devices[n]) end end
	do local s = AP[n]; if (s.ptr or 0) == 0 then s.ptr = indirizzo(s.d) end; ordina("RADIO_PTR", s.ptr); ordina("RADIO_ON", s.on and q.tx ~= 0 and 1 or 0) end
	for _, k in ipairs { "UHF", "VHF", "FM", "UHF2" } do local a, p = AP[k], q.tx == 0 and 0 or 10; if (a.pot or 10) ~= p then a.pot = p; prova(k, a.d, "set_transmitter_power", p) end end end      -- XMIT su OFF: si riceve ma non si trasmette
local suoni, in_corso = {}, nil
local function suono(n) if in_corso and suoni[in_corso] then prova("suono", suoni[in_corso], "stop") end; in_corso = n; if n and suoni[n] then prova("suono", suoni[n], "play_continue"); local F_ = type(avio) == "table" and avio.fianco; local g = F_ and n:sub(1, 3) == "tf_" and F_.volume_tf() or 1; if g < .99 then prova("suono", suoni[n], "update", nil, g, nil) end end end      -- toni del TER FLW: manopola TFR/TANKER dell'intercom
local function avvia_audio()
	if create_sound_host then local ok, h = pcall(create_sound_host, "COCKPIT_B1B", "HEADPHONES", 0, 0, 0); if ok and h then for _, n in ipairs { "incendio", "terreno", "stallo", "tf_su", "tf_giu", "campana" } do suoni[n] = prova("suono", h, "create_sound", "B1B/" .. n) end end end
end
AVIO_CARTELLA = LockOn_Options.script_path .. "avio/"
local puntatori = {}
local function nascondi(a, si)      -- toglie un comando al mouse, o glielo rida'
	local n = ("pnt_%03d"):format(a); local r = puntatori[n]
	if r == nil then local ok, x = pcall(function() return get_clickable_element_reference(n) end); r = ok and x or false; puntatori[n] = r end
	if r then return (pcall(function() r:hide(si) end)) end
end
local mira_n, MIRA_CODA = 0, 32      -- numero d'ordine del bersaglio passato al modello di volo (bin/B1B_IBS_FM.dll) per la guida JDAM/JSOW; coda circolare di MIRA_CODA slot, cosi' ogni bomba legge il suo punto anche in un salvo rapido o uscendo dall'active pause (vedi dcs.cpp assegna_nostro). MIRA_CODA deve combaciare con RINGE nel C++
AVIO_LEGAMI = { nascondi = nascondi, posto = function() if posto_di then return posto_di end; if get_player_crew_index then local ok, i = pcall(get_player_crew_index); if ok and type(i) == "number" then return i end end end, fm = fm, ordina = ordina, soffitto = function() return sof end, cabina = function(a) if get_cockpit_draw_argument_value then local ok, x = pcall(get_cockpit_draw_argument_value, a); return ok and x or nil end end, note = lfs and lfs.writedir and lfs.writedir() .. "B1B_note.txt" or nil, rete_radio = lfs and lfs.writedir and io and dofile(AVIO_CARTELLA .. "rete_radio.lua")(lfs.writedir() .. "Logs\\", function() return get_absolute_model_time and get_absolute_model_time() or 0 end) or nil, cifre = cifre, stato = stato, arg = comando_di_argomento, schermo = metti, contatto = contatto, oggetti = lfs and lfs.writedir and dofile(AVIO_CARTELLA .. "oggetti.lua")(lfs.writedir() .. "Logs\\B1B_tracce.txt", function() return get_absolute_model_time and get_absolute_model_time() or 0 end) or nil, suolo = lfs and lfs.writedir and dofile(AVIO_CARTELLA .. "oggetti.lua")(lfs.writedir() .. "Logs\\B1B_suolo.txt", function() return get_absolute_model_time and get_absolute_model_time() or 0 end) or nil, emettitore = emettitore, radio = sintonia, suono = suono, esegui = esegui, muovi = muovi, est = function(a) return get_aircraft_draw_argument_value(a) or 0 end, est_metti = function(a, x) if set_aircraft_draw_argument_value then pcall(set_aircraft_draw_argument_value, a, x) end end, dcs = dcs, nota = print_message_to_user_log,
	numerico = function() local h = get_param_handle("B1B_AV_PROVA"); h:set("321"); local t = type(h:get()); print_message_to_user_log("stringa di cifre letta come " .. t); return t ~= "string" end,
	butta = function(che, da)      -- da = lanciatore di aereo.lua contato da 0 (0 e 2 a destra, 1 e 3 a sinistra), stessa forma drop_flare(quante, lanciatore) usata da altre mod. Lancio vero di chaff e flare: drop_chaff/drop_flare del dispositivo armi (avSimpleWeaponSystem). I comandi 358 e 357 di DCS arrivano all'aereo ma non lanciano niente (misurato in DCS il 30/12/2026 con LoGetSnares: conteggi fermi).
		local d = GetDevice and GetDevice(devices.ARMI); local f = d and d["drop_" .. che]; if not f then return false end; local ok; if da then ok = pcall(f, d, 1, da) else ok = pcall(f, d) end; return ok and true or false end,
	conta_cm = function(che)      -- cartucce rimaste secondo DCS: get_chaff_count / get_flare_count
		local d = GetDevice and GetDevice(devices.ARMI); local f = d and d["get_" .. che .. "_count"]; if not f then return nil end; local ok, n = pcall(f, d); return ok and tonumber(n) or nil end,
	stazione = function(i) local d = GetDevice and GetDevice(devices.ARMI); if not d or not d.get_station_info then return end; local ok, r = pcall(d.get_station_info, d, i - 1); return ok and type(r) == "table" and r or nil end,
	sgancia = function(i, q)      -- avio/armi.lua; q = bersaglio guidato (x, quota, z), facoltativo
		if q and type(q.x) == "number" and type(q.z) == "number" then
			mira_n = mira_n + 1; local j = (mira_n - 1) % MIRA_CODA      -- accoda il bersaglio nello slot j; il C++ consuma gli slot in ordine
			canale("B1BCMD_ARM_X" .. j):set(q.x); canale("B1BCMD_ARM_Y" .. j):set(type(q.alt) == "number" and q.alt or 0); canale("B1BCMD_ARM_Z" .. j):set(q.z)
			canale("B1BCMD_ARM_N"):set(mira_n); canale("B1BCMD_ARM_PRONTO"):set(1)
		end
		dispatch_action(devices.ARMI, 3980, i / 100)
	end,
	carburante = function() return (leggi "getTotalFuelWeight" or 0) * LB end }
avio = dofile(AVIO_CARTELLA .. "sistema.lua")
SOF = dofile(AVIO_CARTELLA .. "soffitto.lua"); sof = SOF.nuovo(voh, { custodia = function() return avio.minori.custodia() end, fm = fm, metti = metti, ordina = ordina, taglio_apu = function() return avio.imp.taglio_apu end, accesa = function(n) return avio.ind.accesa(n) end, decl = function() return avio.S and avio.S.decl or 0 end }, SPIE_SOFFITTO)
for _, c in ipairs(avio.tasti) do dev:listen_command(c) end
do local G, D_ = 180 / math.pi, function() return avio.S.decl or 0 end; local function tondo(k, ora) return function() avio.afcs[k] = math.floor(((avio.afcs[k] or ora()) - D_()) * G + .5) / G + D_() end end; TASTI_CAB = dofile(AVIO_CARTELLA .. "tasti.lua").collega({ clic = clic_da_tasto, valore = function(c) return tonumber(stato[c]) or 0 end, posto = function() return AVIO_LEGAMI.posto() or 0 end, aerofreno = function(x) esegui(10109, x) end,
	leggi = { baro = function() return math.floor((avio.mfd.baro or avio.mfd.qnh or 29.92) * 100 + .5) end, prua = function() return ((avio.afcs.prua or avio.S.hdg) - D_()) * G end, rotta = function() return ((avio.afcs.crs or avio.S.trk) - D_()) * G end, canale = function() return avio.rad.ch end },
	tondo = { prua = tondo("prua", function() return avio.S.hdg end), rotta = tondo("crs", function() return avio.S.trk end) } }, dofile(AVIO_CARTELLA .. "tasti_dati.lua")); avio.tasti_cabina = TASTI_CAB
	-- DCS consegna da solo alla cabina i comandi 3000-3999 (iCommandCockpitDeviceCommandsStart/End in Input.dll): i nostri, piu' alti, arrivano da tastiera e joystick solo se li si ascolta uno per uno
	for _, c in ipairs(TASTI_CAB.numeri()) do dev:listen_command(c) end end
do      -- lavagne sui finestrini e sui notepad: avio/lavagna.lua. Il mouse lo legge la nostra DLL (fm/mouse.h); senza, restano chiuse e il registro lo dice
	local bene, leggi_mouse = pcall(function() package.cpath = package.cpath .. ";" .. LockOn_Options.script_path .. "../../bin/?.dll"; return require "B1B_IBS_FM" end); if not bene or type(leggi_mouse) ~= "function" then print_message_to_user_log("lavagne: mouse non leggibile: " .. tostring(leggi_mouse)); leggi_mouse = function() end end
	-- sopra la lavagna gli altri comandi della cabina non devono sentire il mouse; chi nel frattempo ne nasconde o mostra uno (tablet.lua) viene ascoltato dopo
	local voluti, sotto, tutti = {}, false, {}; for a in pairs(comando_di_argomento) do tutti[#tutti + 1] = a end; for a = 2428, 2547 do if comando_di_argomento[a - 1600] then tutti[#tutti + 1] = a end end; for a = 1982, 1985 do tutti[#tutti + 1] = a end; tutti[#tutti + 1] = 2609; for a = 2751, 2805 do if a ~= 2802 and a ~= 2803 then tutti[#tutti + 1] = a end end; for a = 2620, 2625 do tutti[#tutti + 1] = a end
	-- DCS non segue da solo i comandi che si spostano, nemmeno con updatable: ricalcola la zona del mouse solo dopo un clic riuscito o quando glielo si chiede (update del riferimento, che vuole updatable). Serve quando la cabina si sposta con l'esca: origine_passo()
	local zona_n = 0
	function avio.zone_mouse(quante)      -- quante zone rifare a questo passo; senza numero tutte
		for _ = 1, math.min(quante or #tutti, #tutti) do zona_n = zona_n % #tutti + 1; local k = ("pnt_%03d"):format(tutti[zona_n]); local r = puntatori[k]; if not r then local ok, x = pcall(get_clickable_element_reference, k); r = ok and x or false; puntatori[k] = r end; if r then pcall(r.update, r) end end      -- non trovato: si riprova al giro dopo
	end
	AVIO_LEGAMI.nascondi = function(a, si) voluti[a] = si; if sotto then return puntatori[("pnt_%03d"):format(a)] ~= false end; return nascondi(a, si) end
	local function luce_giorno() local h = (get_absolute_model_time and get_absolute_model_time() or 0) % 86400 / 3600; return limita(math.min(h - 5.5, 19.5 - h) / 1.5, 0, 1) end      -- alba e tramonto indicativi
	local sc = LockOn_Options.screen; avio.lavagna = dofile(AVIO_CARTELLA .. "lavagna.lua").nuova { metti = function(n, v) metti("AV_" .. n, v) end, mouse = function() return leggi_mouse() end, aspetto = sc and sc.aspect or 16 / 9, posto = function() return AVIO_LEGAMI.posto() or 0 end,
		copri = function(si) sotto = si; for _, a in ipairs(tutti) do nascondi(a, si or voluti[a] or false) end end, luce = function() return luce_giorno(), limita(sof.luci and sof.luci.RETRO or 0, 0, 1), limita(sof.luci and sof.luci.CRUSCOTTO or 0, 0, 1) end, tocca = function(n) if avio.link then avio.link.tocca(n) end end }
	avio.altri_gruppi = avio.altri_gruppi or {}; for _, g in ipairs(avio.lavagna.gruppi) do table.insert(avio.altri_gruppi, g) end
	for c, f in pairs(avio.lavagna.azioni) do azioni[c] = f; if c > 10000 then avio.tasti[#avio.tasti + 1] = c; dev:listen_command(c) end end
	-- personalizzazione dell'equipaggio: avio/aspetto.lua. Un pannello alla volta: aprire questo chiude la lavagna e viceversa. Le scelte stanno in Saved Games\DCS\B1B_CREW_LOOK.txt
	local AS = dofile(AVIO_CARTELLA .. "aspetto.lua"); local ha_file = lfs and lfs.writedir and io and true; local function percorso() return lfs.writedir() .. AS.FILE end
	avio.aspetto = AS.nuovo(dofile(AVIO_CARTELLA .. "aspetto_dati.lua"), { ora = get_absolute_model_time, metti = function(a, v) metti("EQ_" .. a, v) end, par = function(n, v) metti("AV_" .. n, v) end, mouse = function() return leggi_mouse() end, aspetto = sc and sc.aspect or 16 / 9, posto = function() return AVIO_LEGAMI.posto() or 0 end,
		copri = avio.lavagna.e.copri, prima = function() avio.lavagna.chiudi() end, tocca = function(n) if avio.link then avio.link.tocca(n) end end, ospite = function() return avio.link and not avio.link.host or false end, visiera = function(i) return avio.corpi.lente and avio.corpi.lente(i) or 0 end, montato = function(i) return avio.corpi.montato and avio.corpi.montato(i) or false end,
		leggi = function() if not ha_file then return end; local f = io.open(percorso(), "r"); if not f then return end; local t = f:read "*a"; f:close(); return t end,
		scrivi = function(t) if not ha_file then return end; local f = io.open(percorso(), "w"); if f then f:write(t); f:close() else print_message_to_user_log("aspetto: file non scrivibile") end end }, dofile(AVIO_CARTELLA .. "aspetto_img.lua"))
	do local apri = avio.lavagna.apri; avio.lavagna.apri = function(...) avio.aspetto.chiudi(); return apri(...) end end
	for _, g in ipairs(avio.aspetto.gruppi) do table.insert(avio.altri_gruppi, g) end; for c, f in pairs(avio.aspetto.azioni) do azioni[c] = f; avio.tasti[#avio.tasti + 1] = c; dev:listen_command(c) end
	-- visore notturno di pilota e copilota: avio/nvg.lua
	local function scrive(t) print_message_to_user_log(t) end; local disp_nvg      -- solo nel registro: niente scritte sullo schermo (richiesta dell'utente, 02/01/2027)
	avio.nvg = dofile(AVIO_CARTELLA .. "nvg.lua").nuovo { posto = function() return AVIO_LEGAMI.posto() or 0 end, corpi = avio.corpi, par = function(n, v) metti(n, v) end, ordina = ordina, dice = scrive, tocca = function(n) if avio.link then avio.link.tocca(n) end end,
		disp = function(c, v) if disp_nvg == nil then local ok, d = pcall(GetDevice, 13); disp_nvg = ok and type(d) == "table" and d.performClickableAction and d or false; if not disp_nvg then print_message_to_user_log "NVG: dispositivo non trovato" end end; if disp_nvg then pcall(disp_nvg.performClickableAction, disp_nvg, c, v, true) end end }      -- 13 = NVG in devices.lua
	avio.corpi.avviso = function() if not da_fuori then scrive "VISOR NOT FITTED - RADIO MENU: CHANGE HELMET-MOUNTED DEVICE" end end
	for _, g in ipairs(avio.nvg.gruppi) do table.insert(avio.altri_gruppi, g) end; for c, f in pairs(avio.nvg.azioni) do azioni[c] = f; avio.tasti[#avio.tasti + 1] = c; dev:listen_command(c) end
	do local passo = avio.aspetto.passo; avio.aspetto.passo = function() passo(); metti("VISIERA_TIPO", avio.aspetto.visiera((AVIO_LEGAMI.posto() or 0) + 1)) end end
end
-- Spia dei comandi generali di DCS (contromisure, disturbatore): DCS non ne scrive il numero in nessun file di testo, quindi va misurato una volta in gioco.
-- Si accende creando il file Saved Games\DCS\B1B_SPIA_COMANDI.txt; senza quel file non cambia niente. Premuto il tasto, il numero finisce in dcs.log e poi in comandi_dcs.lua.
if lfs and lfs.writedir and io then local f = io.open(lfs.writedir() .. "B1B_SPIA_COMANDI.txt", "r"); if f then f:close()
	local noti = {}; for _, c in ipairs(avio.tasti) do noti[c] = true end; for c in pairs(azioni) do noti[c] = true end; noti[dcs.luce_cabina] = true
	SPIA = {}; for c = 1, 1000 do if not noti[c] then SPIA[c] = true; pcall(dev.listen_command, dev, c) end end
	print_message_to_user_log "B1B: spia dei comandi di DCS accesa (1-1000)"
end end
-- accensione: avio/avviamento.lua
local avv; do local arg = comando_di_argomento; local function ovh(n) return dc["B1B_OVH_" .. n] end
	avv = dofile(AVIO_CARTELLA .. "avviamento.lua").collega { e = AVIO_LEGAMI, avio = avio, v = voh, va = function(n) return tonumber(stato[arg[n]]) or 0 end, premi = function(n, x) premi_comando(ovh(n), x) end, premi_a = function(n, x) premi_comando(arg[n], x) end,
		muovi = function(n, x) muovi(ovh(n), x) end, muovi_a = function(n, x) muovi(arg[n], x) end, aria = function() return sof.aria end, velocita = function() return math.sqrt(fm "VX" ^ 2 + fm "VZ" ^ 2) end,
		dice = function(t) if print_message_to_user then pcall(print_message_to_user, t, 8) end end }
	avio.avviamento = avv; avio.altri_gruppi = avio.altri_gruppi or {}; table.insert(avio.altri_gruppi, { n = "AVVIAMENTO", t = avv.servizi }); for c, f in pairs(avv.azioni) do azioni[c] = f; avio.tasti[#avio.tasti + 1] = c; dev:listen_command(c) end
	for _, n in ipairs { "GroundPowerOn", "GroundPowerOff", "GroundAirOn", "GroundAirOff" } do if dev.listen_event then pcall(dev.listen_event, dev, n) end end end      -- servizi del personale di terra: nomi usati da altre mod, da provare in DCS
function CockpitEvent(n) avv.evento(n) end

-- ---------------------------------------------------------------- collegamento fra le cabine: spento finche' non lo si accende in Saved Games\DCS\B1B_CREW_LINK.txt
local function avviso(t) print_message_to_user_log("multicrew: " .. t); if print_message_to_user then pcall(print_message_to_user, t, 10) end end
local function apri_link()
	if not (lfs and lfs.writedir and io) and not LINK_PROVA then return end
	local LK, testo = dofile(AVIO_CARTELLA .. "collegamento.lua"), LINK_PROVA
	if not testo then local nome = lfs.writedir() .. LK.FILE; local f = io.open(nome, "r"); if not f then f = io.open(nome, "w"); if f then f:write(LK.MODELLO); f:close() end; return end; testo = f:read "*a"; f:close() end
	local conf, perche = LK.leggi(testo); if not conf then if perche then avviso("CREW LINK OFF: " .. perche) end; return end
	local ok, so = pcall(require, "socket.core"); if not ok or type(so) ~= "table" then print_message_to_user_log("multicrew: socket: " .. tostring(so)); return avviso "CREW LINK OFF: NO NETWORK LIBRARY" end
	if not conf.host then local ip = so.dns and so.dns.toip(conf.ip); if not ip then return avviso "CREW LINK OFF: ADDRESS NOT FOUND" end; conf.ip = ip end
	local udp = so.udp(); udp:settimeout(0); local a, e = udp:setsockname("*", conf.host and conf.porta or 0); if not a then print_message_to_user_log("multicrew: porta: " .. tostring(e)); return avviso "CREW LINK OFF: PORT IN USE" end
	local id = 7; do local _, p = udp:getsockname(); local ok_, pc = pcall(function() return so.dns.gethostname() end)      -- numero della cabina: math.random qui da' sempre lo stesso valore, quindi si mescolano ora, PC, porta, posto e indirizzi di memoria
		for c in (("%.6f"):format(so.gettime()) .. tostring(ok_ and pc) .. tostring(p) .. tostring(AVIO_LEGAMI.posto()) .. tostring({}) .. tostring(udp)):gmatch "." do id = (id * 31 + c:byte()) % 999999937 end; id = id + 1 end; local versione = dofile(AVIO_CARTELLA .. "versione.lua"); local pos0
	link = LK.nuovo(avio, { stato = stato, remoto = remoto, posto = function() local i = AVIO_LEGAMI.posto(); return i and i >= 0 and i <= 3 and i or 0 end, clic = function(c) return CLIC[c] or false end, manuale = function(c) return CLIC[c] and not SOLO_LEVA[c] or false end,
		ammesso = function(c) return c ~= 10187 and c ~= 350 and c ~= 351 and modo_di(c) ~= nil end, fm_nomi = function() return nomi_fm end, fm_qui = fm_qui, avviso = avviso, altri = avio.altri_gruppi,
		luci = function() if not avio.spento and not avio.spento_in_parte then for n, l in pairs(avio.lum) do metti("AV_" .. n, l) end end; if sof then sof.prima = nil end end,
		dove = function() local f = dati.getSelfCoordinates; local ok_, x, _, z = pcall(f); if ok_ and type(x) == "number" and type(z) == "number" then return x, z end; return 0, 0 end }, conf, udp, dofile(AVIO_CARTELLA .. "cavo.lua"), dofile(AVIO_CARTELLA .. "specchio.lua"), versione, id)
	avio.link = link; volo_di_chi_pilota = link.fm; avio.oso.moto = function() link.tocca "MANO"; if avio.oso.ctrl == "TGP" then link.tocca "POD" else link.tocca "RADAR" end end
	avviso(conf.host and "CREW LINK: HOST, WAITING ON PORT " .. conf.porta or "CREW LINK: CALLING HOST")
end
if LINK_BANCO then LINK_BANCO.link = function() return link, avio, stato end end

local function ora() return (get_absolute_model_time and get_absolute_model_time() or 0) % 86400 end

function post_initialize()
	local h = ora() / 3600
	luci = h < 6 or h > 19
	for n, x in pairs(SOF.INIZIO) do muovi(dc["B1B_OVH_" .. n], x) end
	regola_luci(luci and 1 or 0)
	stato[dc.B1B_LEVA_FLAP_SLAT] = 0
	muovi(dc.B1B_TO_LDG_05_NWS, 1)                  -- TO/LDG
	muovi(dc.B1B_GS_TAS_01_GS_TAS_SEL, 0.1)         -- TAS
	muovi(dc.B1B_FLT_CONTR_PWR_04_FLAP_SLAT, 0)     -- ON
	muovi(comando_di_argomento[481], 0.2)           -- radaraltimetro AUTO
	muovi(comando_di_argomento[503], 4 / 9); muovi(comando_di_argomento[506], 7 / 9)      -- TACAN 47, ILS 109.50 come nelle foto
	muovi(comando_di_argomento[507], 0.2)           -- TACAN T/R
	muovi(comando_di_argomento[478], 1 / 9); muovi(comando_di_argomento[479], 10 / 19)
	for _, a in ipairs { 514, 515, 516 } do muovi(comando_di_argomento[a], 1) end      -- trim NORM
	muovi(comando_di_argomento[614], 1); muovi(comando_di_argomento[449], 1); muovi(comando_di_argomento[450], 1)      -- SEF, riempimento dei principali aperto
	muovi(comando_di_argomento[472], 0.1); muovi(comando_di_argomento[476], 0.2); muovi(comando_di_argomento[465], 0.5)      -- RIDE M, RNG 10, SEL TK MAIN
	muovi(comando_di_argomento[527], .3); muovi(comando_di_argomento[528], .4)      -- radio TR+G, MAN
	muovi(comando_di_argomento[486], 0.3); muovi(comando_di_argomento[617], 1); muovi(comando_di_argomento[463], 1); muovi(comando_di_argomento[421], 1.92 / 3)      -- IFF NORM, AFCS PITCH GAIN NORM, CLG SCOOP AUTO, 29.92
	muovi(comando_di_argomento[1402], 1); muovi(comando_di_argomento[1403], .8)      -- schermo radar OSO: X HAIR/RNG MK e DIS BRT
	muovi(comando_di_argomento[1612], .5); muovi(comando_di_argomento[1613], .5); muovi(comando_di_argomento[1614], 1)      -- radar OSO: FADE e TILT a meta', EXP 4:1
	for a, x in pairs(dofile(AVIO_CARTELLA .. "fianco.lua").INIZIO) do if comando_di_argomento[a] then muovi(comando_di_argomento[a], x) end end      -- console laterali dei piloti
	for a, x in pairs(dofile(AVIO_CARTELLA .. "minori.lua").INIZIO) do if comando_di_argomento[a] then muovi(comando_di_argomento[a], x) end end
	for a, x in pairs(dofile(AVIO_CARTELLA .. "posto.lua").INIZIO) do if comando_di_argomento[a] then muovi(comando_di_argomento[a], x) end end      -- postazione OSO e colonna centrale
	avvia_audio(); avio.avvia(); avio.lavagna.avvia(); avio.aspetto.avvia(); do local ic = LockOn_Options.init_conditions; avv.inizio(ic and ic.birth_place); if ic and ic.birth_place == "AIR_HOT" then muovi(comando_di_argomento[440], 1) end end; apri_link()
end

local function est(arg) return get_aircraft_draw_argument_value(arg) or 0 end

local carrello_prima, flap_prima, ala_prima
-- Scaletta d'ingresso: botola e tre rampe del modello esterno, argomento 249. Corsa stimata: 12 s.
-- L'argomento 38 per DCS e' il tettuccio: la squadra di terra sente l'equipaggio solo con questo a 1 (provato in DCS). Non muove piu' niente e sta a 1 da fermi a terra (si parla con il capo velivolo via interfono) o con la scaletta giu'.
local CORSA_SCALA, scala, scala_messa, udito = 12, nil, nil, nil
local function scaletta()
	if not set_aircraft_draw_argument_value then return end; local giu = avio.avviamento.servizi.scala and 1 or 0
	if not scala then scala = giu else scala = scala + math.max(-PASSO / CORSA_SCALA, math.min(PASSO / CORSA_SCALA, giu - scala)) end
	if scala ~= scala_messa then scala_messa = scala; set_aircraft_draw_argument_value(249, scala) end
	local v = math.sqrt(fm "VX" ^ 2 + fm "VZ" ^ 2); local o = fm "TERRA" > .5 and (v < (udito == 1 and 1.5 or 1) or scala == 1) and 1 or 0; if o ~= udito then udito = o; set_aircraft_draw_argument_value(38, o) end
	metti("BOTOLA_INTERNA", scala)      -- pannello interno della botola sotto la grata del corridoio: segue quello esterno (blender/cabina_corridoio.py)
end
-- Lanciatori rotanti delle stive: attacchi TAMBURO_1..3 del modello esterno (blender/esterno_tamburi.py), argomenti 246-248, 0-1 = un giro
local tamburi_messi = {}
local function tamburi()
	if not set_aircraft_draw_argument_value or not avio.sgancio then return end
	for i = 1, 3 do local a = avio.sgancio.tam[i]; if a ~= tamburi_messi[i] then tamburi_messi[i] = a; set_aircraft_draw_argument_value(245 + i, a) end end
end
-- Alzarsi e camminare (avio/cammina.lua). Comandi: 10255 in piedi / a sedere, 10256-10259 W S A D tenuti, 10260 sguardo in mezzi giri dalla prua (lo manda Carico/sguardo.lua: da qui la telecamera non si legge).
-- set_crew_member_seat_adjustment(posto da 0, dietro, giu', sinistra) in metri dagli occhi del posto: segni e limiti (limits_6DOF di Views.lua) misurati in DCS il 31/12/2026.
local CAMMINA = dofile(AVIO_CARTELLA .. "cammina.lua"); local cammino, posto_mosso, sguardo = nil, nil, 0
do
	local vista, vista_n = nil, 0; local I_, OX, OY = .0254, 17.31, 1.69      -- pollici; origine della cabina nel modello esterno (X, Y di genera_mod.py)
	local function dice(t) if print_message_to_user then pcall(print_message_to_user, t, 5) end end
	local function suolo()      -- terreno sotto i piedi, in pollici di cabina: conta anche l'assetto dell'aereo fermo
		local h, p = avio.S.hdg or 0, fm "BECC"; local x, z = OX + cammino.y * I_, cammino.x * I_
		local q = avio.amb.quota(fm "X" + x * math.cos(h) - z * math.sin(h), fm "Z" + x * math.sin(h) + z * math.cos(h)); if not q then return -170 end
		return ((q - fm "QUOTA" - x * math.sin(p)) / math.cos(p) - OY) / I_
	end
	local function pollici(x, z, r) return { z / I_, (x - OX) / I_, r / I_ } end
	cammino = CAMMINA.nuova { scala = function() return scala or 0 end, fermo = function() return fm "TERRA" > .5 and math.sqrt(fm "VX" ^ 2 + fm "VZ" ^ 2) < 1.5 end, suolo = suolo, dice = dice,
		ostacoli = { pollici(15.99, 0, .8), pollici(-1.9, 2.01, 1.5), pollici(-1.9, -2.01, 1.5) } }      -- carrello: posizioni di aereo.lua, raggi stimati
	avio.cammino = cammino; cammino.suolo_prova = suolo
	-- ORIGINE SULL'ESCA. I missili di DCS puntano l'origine dell'aereo: con l'esca fuori (avio.dso.protegge) modello esterno (argomento 512), urto (67, lo scrive fm/dcs.cpp), cabina (B1B_ORIGINE, argomento 2990 della cabina), teste dei quattro posti e baricentro (fm/dcs.cpp) vanno 46 m avanti
	-- tutti nello stesso passo: da dentro non si vede niente e l'origine resta dov'e' l'esca. Gli argomenti li mette mod/genera_mod.py nella radice dei modelli. Con lo sportello del rifornimento aperto si torna subito a posto: la bocca di DCS e' fissa rispetto all'origine.
	local ORIGINE, avanti, ripeti = 46, 0, 0; local zone = 0
	local function metti_testa(p, x, y, z) if set_crew_member_seat_adjustment then pcall(set_crew_member_seat_adjustment, p - 1, x - avanti, y, z) end end
	function avio.origine_passo()
		local v = set_crew_member_seat_adjustment and avio.dso.protegge and fm "TERRA" < .5 and (tonumber(canale("B1BCMD_PRESA"):get()) or 0) < .5 and ORIGINE or 0; ripeti = ripeti - 1; if zone > 0 and avio.zone_mouse then if avanti == 0 then zone = zone - 1 end; avio.zone_mouse((zone == 198 or zone == 192) and 1e4 or 60) end      -- la cabina si sposta qualche fotogramma dopo l'ordine, e se DCS si impunta anche molto dopo: a esca fuori e per 10 s dopo il rientro si continua, un giro al secondo
		if v == avanti and (v == 0 or ripeti > 0) then return end
		ripeti = 20; if v ~= avanti then zone = 200; if avio.zone_mouse then avio.zone_mouse() end end; avanti = v; local k = v > 0 and 1 or 0; ordina("ORIGINE", k); metti("ORIGINE", k); AVIO_LEGAMI.est_metti(512, k)
		for p = 1, 4 do if p ~= posto_mosso then metti_testa(p, 0, 0, 0) end end      -- chi e' in piedi lo sposta cammino.ciclo
	end
	azioni[10255] = function(v) if v > .5 then if not set_crew_member_seat_adjustment then return dice "WALKING NOT AVAILABLE IN THIS DCS VERSION" end; cammino.alza((AVIO_LEGAMI.posto() or 0) + 1) end end
	for i, n in ipairs { "avanti", "indietro", "sinistra", "destra" } do azioni[10255 + i] = function(v) if cammino.in_piedi() then cammino.tasto(n, v > .5) end end end
	azioni[10260] = function(v) sguardo = v * 180 end
	for c = 10255, 10260 do avio.tasti[#avio.tasti + 1] = c; dev:listen_command(c) end
	local scaletta_ = azioni[10230]; azioni[10230] = function(v, prima) if v > .5 and cammino.dove == "scala" then return dice "CREW LADDER: YOU ARE ON IT" end; return scaletta_(v, prima) end
	function cammino.ciclo()
		if cammino.in_piedi() and (AVIO_LEGAMI.posto() or 0) + 1 ~= cammino.posto then cammino.siedi_subito() end      -- cambio di posto: il vecchio torna com'era
		cammino.passo(PASSO, sguardo); avio.corpi.in_piedi = cammino.in_piedi()
		if cammino.in_piedi() then local p = CAMMINA.POSTI[cammino.posto]; posto_mosso = cammino.posto; metti_testa(posto_mosso, -(cammino.y - p[2]) * I_, -cammino.z * I_, -(cammino.x - p[1]) * I_)
		elseif posto_mosso then metti_testa(posto_mosso, 0, 0, 0); posto_mosso = nil end
		local v = cammino.vista(AVIO_LEGAMI.posto()); vista_n = vista_n + 1; if v ~= vista or vista_n > 20 then vista, vista_n = v, 0; metti("AV_VISTA", v) end      -- schermi accesi solo dove si vedono (disegno.lua, GRUPPO); riscritto perche' DCS perde i primi valori
	end
end
local posizioni = dofile(AVIO_CARTELLA .. "posizioni.lua") { fm = fm, est = est, metti = metti, v = function(a) return tonumber(stato[comando_di_argomento[a]]) or 0 end, stato = function() return avio.soffitto and avio.soffitto() or {} end }
local accese, accese_n = {}, 0      -- ogni 50 passi si riscrive tutto: DCS perde i valori scritti nel primo istante della missione
local function luce_carrello(x) local q = avio.soffitto and avio.soffitto() or {}; if q.corrente == false then return 0 end; return x > .98 and (q.dim and .35 or 1) or q.prova_altre or 0 end
function update()
	TASTI_CAB.passo(PASSO); avio.nvg.passo(PASSO); scaletta(); tamburi(); avio.origine_passo(); cammino.ciclo(); if not AVIO_RITMO then avio.lavagna.passo(); avio.aspetto.passo() end
	if lanci > 0 then t_lancio = t_lancio - PASSO; if t_lancio <= 0 then lanci, t_lancio = lanci - 1, .15; esegui(dcs.eiezione, 1) end end
	-- La radio di DCS si collega dopo l'avvio di tutti i dispositivi
	if t_radio then t_radio = t_radio + PASSO; if t_radio > 1 then t_radio = nil; if GetDevice then
		for _, n in ipairs { "UHF", "VHF", "FM", "UHF2" } do AP[n] = { d = GetDevice(devices[n]) } end; trasmette = "UHF"; ics = GetDevice(devices.INTERFONO); if ics then prova("interfono", ics, "set_communicator", devices.UHF); prova("interfono", ics, "make_setup_for_communicator") end
		if get_aircraft_mission_data then local ok, r = pcall(get_aircraft_mission_data, "Radio"); if ok then avio.voce.missione(r) end end      -- canali scritti nella missione
		local sonda = GetDevice(devices.FREQ_MISSIONE); local f = sonda and prova("frequenza della missione", sonda, "get_frequency"); if sonda then prova("frequenza della missione", sonda, "set_frequency", 399987500); prova("frequenza della missione", sonda, "set_transmitter_power", 0); print_message_to_user_log("radio: lettore spostato su " .. tostring(prova("frequenza della missione", sonda, "get_frequency"))) end;      -- non si puo' spegnere: lo si toglie dall'ascolto, fuori dai canali da 25 kHz
		 print_message_to_user_log("radio: frequenza iniziale di DCS " .. tostring(f)); if type(f) == "number" and f > 3e7 then avio.rad.parti(math.floor(f / 25e3 + .5) * .025) end
		avio.voce.semina(); if voluta then sintonia(avio.voce.voluto()) end end end end
	-- Assetto e aria
	local becc, roll = leggi "getPitch", leggi "getRoll"
	local gabbia = (stato[comando_di_argomento[420]] or 0) > .5      -- manopola della gabbia: orizzonte bloccato, bandierina in vista
	if becc then metti("ADI_STBY_PITCH", gabbia and 0 or becc * DEG) end
	if roll then metti("ADI_STBY_ROLL", gabbia and 0 or roll * DEG) end
	metti("ADI_STBY_OFF", gabbia and 0 or 1)
	local ve = math.max(fm "CAS_MS", 60); metti("ADI_STBY_VIRATA", limita(9.80665 * math.tan(limita(fm "ROLL", -1.2, 1.2)) / ve * DEG / 3, -1, 1)); metti("ADI_STBY_SBANDAMENTO", limita(fm "BETA" / 10, -1, 1))      -- fondo scala stimati: 3 gradi/s, 10 gradi
	local ias, quota = leggi "getIndicatedAirSpeed", leggi "getBarometricAltitude"
	if ias then metti("AIRSPEED_STBY", ias * KT) end
	if quota then
		local inhg = 28 + 3 * (stato[comando_di_argomento[421]] or .64); cifre("ALT_STBY_REGOLAZIONE", 4, math.floor(inhg * 100 + .5))
		local ft = math.max(0, quota * FT + (inhg - 29.92) * 925)      -- circa 925 ft per pollice di mercurio
		metti("ALT_STBY_100FT", ft % 1000)
		cifre("ALT_STBY_ALTITUDINE", 2, ft / 1000)
	end
	-- GS/TAS secondo il selettore: OFF, TAS, GS
	local sel, kt = stato[dc.B1B_GS_TAS_01_GS_TAS_SEL] or 0, 0
	if sel > 0.15 then
		local x, _, z = dati.getSelfVelocity()
		if x and z then kt = math.sqrt(x * x + z * z) * KT end
	elseif sel > 0.05 then kt = (leggi "getTrueAirSpeed" or 0) * KT end
	cifre("GS_TAS_VALORE", 3, kt)
	-- Orologi
	local t = ora()
	for _, l in ipairs { "L", "R" } do
		metti("CLOCK_" .. l .. "_ORE", t / 3600 % 12)
		metti("CLOCK_" .. l .. "_MINUTI", t / 60 % 60)
	end
	-- Motori, dal nostro modello (sorgenti/fm/motore.h): giri, temperatura, olio e ugelli sono quelli del motore. PWR LEVEL invece e' la posizione della manetta.
	local flusso, acceso = 0, false
	for i = 1, 4 do
		local n2, ff, m = fm("N2" .. i), fm("FF" .. i) * LB * 3.6, limita(fm("MANETTA" .. i), 0, 1)
		flusso = flusso + ff; acceso = acceso or n2 > 0.05
		metti("ENG" .. i .. "_CORE_RPM", n2 * 10); metti("ENG" .. i .. "_FAN_RPM", math.min(fm("N1" .. i) * 10, 11))
		metti("ENG" .. i .. "_ENG_TEMP", fm("EGT" .. i) / 100); metti("ENG" .. i .. "_FF", ff)
		metti("ENG" .. i .. "_OIL_PRESS", limita(fm("OLIO" .. i) / 10, 0, 10)); metti("ENG" .. i .. "_OIL_QTY", fm("OLIOQ" .. i) * 10)
		metti("ENG" .. i .. "_NOZ_POS", fm("UG" .. i) * 10)
		metti("MANETTA_CENTRALE_" .. i, m); metti("MANETTA_SINISTRA_" .. i, m)
	end
	for _, s in ipairs { "CORE_RPM", "FAN_RPM", "ENG_TEMP", "FF", "NOZ_POS", "OIL_PRESS", "OIL_QTY" } do metti(s .. "_OFF", acceso and sof.corrente and 1 or 0) end
	flusso_ff = flusso
	local dec = limita(flusso * 10, 0, 9999)   -- migliaia di libbre l'ora con un decimale, come nella foto
	cifre("FUEL_FLOW_TOTAL_FUEL_FLOW", 3, dec % 1000); metti("FUEL_FLOW_TOTAL_FUEL_FLOW_CENTINAIA", math.floor(dec / 1000))
	cifre("CG_GW_TOTAL_FUEL", 4, (leggi "getTotalFuelWeight" or 0) * LB / 100)
	-- Comandi di volo
	for _, l in ipairs { "SX", "DX" } do
		local sua = avio.minori.barra(l) and 1 or 0; metti("BARRA_" .. l .. "_BECCHEGGIO", sua * limita(fm "BARRA_B", -1, 1)); metti("BARRA_" .. l .. "_ROLLIO", sua * limita(fm "BARRA_R", -1, 1));      -- STICK DISCONNECT ferma la barra dell'altro
		 metti("PEDALI_" .. l, limita(fm "PEDALI", -1, 1))
	end
	-- Superfici
	local freccia, flap = limita(fm "FRECCIA", 15, 67.5), limita(fm "FLAP", 0, 1)
	metti("WING_SWEEP", freccia); metti("FLAPS", flap); posizioni.passo(PASSO); metti("SPEED_BRAKE", 30 * limita(fm "AEROFRENO", 0, 1))
	metti("STAB", limita(fm "STAB", -10, 20)); metti("RUDDER", limita(fm "TIMONE", -25, 25))
	local tr = fm "TRIM_ROLL" * 40
	metti("SPOILER_TRIM_R", limita(tr, 0, 10)); metti("SPOILER_TRIM_L", limita(-tr, 0, 10))
	metti("SPI_UPPER_OFF", 1)
	-- Peso; serbatoi e baricentro sono in avio/impianti.lua
	cifre("CG_GW_GROSS_WT", 4, fm "MASSA" * LB / 100)
	-- Le leve della freccia seguono il comando, anche da tastiera
	local fc = fm "FRECCIA_CMD"
	local p_ = (fc - 15) / 52.5; if fc >= 15 and (fc ~= ala_prima or get_absolute_model_time() - ala_mossa > .5 and (math.abs((stato[dc.B1B_FRECCIA_ALARE_SX] or p_) - p_) > .004 or math.abs((stato[dc.B1B_FRECCIA_ALARE_DX] or p_) - p_) > .004)) then ala_prima = fc;      -- un blocco (flap fuori, carrello giu') ferma la leva dove puo' stare
	 for _, l in ipairs { "SX", "DX" } do muovi(dc["B1B_FRECCIA_ALARE_" .. l], (fc - 15) / 52.5) end end
	-- Carrello: spie verdi solo a corsa finita
	local muso, dx, sx = est(0), est(3), est(5)
	metti("LDG_GR_LUCE_N", luce_carrello(muso))
	metti("LDG_GR_LUCE_DX", luce_carrello(dx))
	metti("LDG_GR_LUCE_SX", luce_carrello(sx))
	-- Le leve seguono anche i comandi dati da tastiera
	if fm "ATTIVO" > 0.5 then
		local cc, cf = fm "CARRELLO_CMD", fm "FLAP_CMD"
		if cc ~= carrello_prima then carrello_prima = cc; muovi(dc.B1B_LDG_GR_HANDLE, cc > 0.5 and 0 or 1) end
		if cf ~= flap_prima then flap_prima = cf; muovi(dc.B1B_LEVA_FLAP_SLAT, cf > 0 and 1 or 0) end
	end
	if link then local ok, e = pcall(link.passo, PASSO); if not ok then print_message_to_user_log("collegamento spento: " .. tostring(e)); avviso "CREW LINK: STOPPED, SEE DCS.LOG"; link.cavo.chiudi(); link, avio.link, volo_di_chi_pilota, avio.oso.pod.altrui = nil, nil, nil, false end end
	avio.passo(PASSO); sof.passo(PASSO); avv.passo(PASSO, sof.livello)
	-- schermi secondo la corrente: 4 tutti, 3 e 2 solo i quattro anteriori, 1 (batteria) solo quello primario di sinistra, 0 nessuno. Le utenze scelte per ogni livello sono una stima
	if sof.livello ~= (sof.prima or 4) or sof.livello < 4 or avv.rifai or avio.pfr.rifai or avio.pfr.spenta() then avio.pfr.rifai = false; sof.prima = sof.livello; avio.spento = sof.livello < 1
		for n, l in pairs(avio.lum) do local q = n:match "^%u+_([LR]_%u+)_%u+$"; local on = avv.schermo(n, sof.livello) and avio.pfr.accesa(n); metti("AV_" .. n, on and l or n:sub(1, 4) == "BUI_" and 1 or 0) end end
	-- Tasti AFCS: scritta e barra verdi quando il modo e' inserito; attenuate con ANNUNCIATOR DIM, accese nella prova spie
	do local a, st = avio.afcs, stato; local disc = (st[comando_di_argomento[735]] or 0) > .5 or (st[comando_di_argomento[743]] or 0) > .5
		for i, on in ipairs { a.eng, a.eng and a.b == "ALT", a.eng and a.b == "MACH", a.eng and a.b == "IAS", a.eng and (a.fd or a.appr ~= nil), a.at ~= nil, a.eng and a.b == "TF", disc } do metti("AFCS_LUCE_" .. i, not sof.corrente and 0 or on and (sof.dim and .35 or 1) or sof.prova_altre or 0) end end
	metti("FF_ACCESO", sof.corrente and (sof.dim and .35 or 1) or 0)      -- scritta verde sopra l'indicatore del flusso
	do	-- flusso totale sopra FF, migliaia di libbre l'ora con un decimale; zeri iniziali spenti, tutto spento senza corrente
		local l, d = sof.corrente and (sof.dim and .35 or 1) or 0, math.floor(math.min(flusso_ff * 10, 9999) + .5)
		for i = 1, 4 do
			local peso = 10 ^ (4 - i); local s = (i >= 3 or d >= peso) and SEGMENTI[math.floor(d / peso) % 10 + 1] or ""
			for g in ("ABCDEFG"):gmatch "." do metti("FF_CIFRA" .. i .. "_" .. g, s:find(g, 1, true) and l or 0) end
		end
		metti("FF_PUNTO", l)
	end
	-- Spie e luci
	for k, s in ipairs(SPIE_INCENDIO) do metti(s, (prova_incendio or avio.imp.fuoco and avio.imp.fuoco[(k - 1) % 4 + 1]) and (((stato[comando_di_argomento[433]] or 0) > .5 or sof.dim) and .35 or 1) or sof.prova_altre) end      -- ANN DIM: spie attenuate
	for l, x in pairs(sof.luci) do metti("LUCE_" .. l, limita(x, 0, 1)) end
	for l, x in pairs(avio.posto.luci(sof.corrente)) do metti("LUCE_" .. l, x) end      -- vano posteriore, comandi delle due postazioni: avio/posto.lua
	for _, q in ipairs { avio.ind.tasti(sof), avio.ind.spie(sof) } do for n, x in pairs(q) do if accese[n] ~= x then accese[n] = x; metti(n, x) end end end; accese_n = accese_n + 1; if accese_n > 50 then accese_n, accese = 0, {} end      -- ON/SEL nei tasti, spie con scritta: avio/indicatori.lua
	for n, x in pairs(avio.spie.stato(sof.corrente)) do metti("SPIA_" .. n, x) end      -- pannelli di spie OSO e DSO: avio/spie.lua
end

need_to_be_closed = false
if AVIO_RITMO then avio.rapido = true end; AVIO_VELOCE = function(dt) avio.veloce(dt); avio.lavagna.passo(); avio.aspetto.passo() end
