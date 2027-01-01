-- AFCS: logica dei modi. APPR (avvicinamento ILS accoppiato) e' un'aggiunta chiesta dall'utente: sull'aereo vero la posizione ILS non va accoppiata.
-- Modi, precedenze e limiti dalle tesi Gates 2023 (app. B) e Malycke 2022 (app. D). La legge di controllo e' in fm/modello.h.
local A = {}
local PI, RAD = math.pi, math.pi / 180
local function lim(x, a, b) return x < a and a or x > b and b or x end
local COD = { FPA = 1, GS = 1, ALT = 2, MACH = 3, IAS = 4, TF = 5 }
A.FD = { [0] = "OFF", "MAN HDG", "NAV", "TKR RNDVS", "ILS", "TACAN", "AILA", "ILS BC" }

function A.nuovo(N, nav, S)
	local a = { FDN = A.FD, eng = false, b = nil, fd = false, at = nil, rif = 0, r_rif = 0, at_rif = 0, sel = 0, prua = nil, franco = 1000 * 0.3048, msg = "", t_msg = 0, inter = false, css_b = false, css_r = false, tf_on = false, ps = "OFF", corsa = "M", ltdn = false, crs = nil, t_fd = 0, gd = nil, qsel = nil, vsel = nil, t = 0, t_q = -9, t_v = -9 }
	function a.sorgente(fd)                       -- nome della sorgente mostrata; fd: nome del modo del direttore
		if a.sel == 4 and a.vor then return "VOR" elseif a.sel == 3 or a.sel == 4 or a.sel == 5 or a.sel == 6 or a.sel == 7 or fd then return A.FD[a.sel] end; return "INS/GPS"
	end
	function a.avv() return a.sel == 4 and not a.vor or a.sel == 6 end      -- posizioni che si accoppiano con APPR: ILS (aggiunta nostra) e AILA (documentata: "Automatic Approach Mode - AILA", Gates app. B)
	local function dice(t) a.msg, a.t_msg = t, 4 end
	local function prendi(b)                      -- riferimento = valore del momento
		a.b = b
		a.rif = b == "FPA" and lim(S.gamma, -15 * RAD, 15 * RAD) or b == "ALT" and S.quota or b == "MACH" and S.mach or b == "IAS" and S.cas or 0
	end
	local function rollio() a.r_rif = math.abs(S.roll) < 7 * RAD and 0 or lim(S.roll, -60 * RAD, 60 * RAD) end      -- mantiene fra 7 e 60 gradi
	-- valori scelti dal pannello PFR COMMAND SET (avio/pfr.lua) o dai tasti. qsel e vsel: valori preparati e non ancora usati; con il modo inserito si muove direttamente il riferimento
	local KT, FT = 0.514444, 0.3048
	function a.gira_v(d, voluta)                  -- voluta: unita' scelta con SELECT, altrimenti Mach, o nodi col carrello giu'
		local u = voluta or S.carrello and "KCAS" or "MACH"; local b = not a.at and a.eng and (a.b == "MACH" or a.b == "IAS") and a.b; if b then u = b == "MACH" and "MACH" or "KCAS" end
		local altra = a.at and a.at ~= u      -- A/T tiene un'unita' e SELECT e' sull'altra: si regola in quella scelta e si riconverte
		local k = altra and S.mach > .1 and S.cas > 30 and S.mach / S.cas; if altra and not k then return end
		local v = altra and (u == "MACH" and a.at_rif * k or a.at_rif / k) or a.at and a.at_rif or b and a.rif or a.vsel and a.vsel.u == u and a.vsel.v or u == "MACH" and S.mach or S.cas
		if u == "MACH" then v = lim((math.floor(v * 100 + .5) + d) / 100, .30, 1.25) else v = lim(math.floor(v / KT + .5) + d, 120, 550) * KT end
		if altra then v = u == "MACH" and lim(v / k, 120 * KT, 550 * KT) or lim(v * k, .30, 1.25) end
		if a.at then a.at_rif = v elseif b then a.rif = v else a.vsel = { u = u, v = v, scelta = voluta ~= nil } end
	end
	function a.tonda_q(u) local k = u * 10 * FT; if a.eng and a.b == "ALT" then a.rif = math.floor(a.rif / k + .5) * k else a.qsel = math.floor((a.qsel or S.quota) / k + .5) * k end end      -- passi grandi: prima al centinaio o migliaio tondo
	function a.gira_q(d)
		local alt = a.eng and a.b == "ALT"; local v = alt and a.rif or a.qsel or S.quota
		a.t_q = a.t; v = lim((math.floor(v / FT / 10 + .5) + d) * 10, 0, 60000) * FT      -- uno scatto = 10 ft
		if alt then a.rif, a.v0 = v, S.cas else a.qsel = v end
		if a.ps == "PRES ALT" then a.pa = v end
	end
	function a.stacca(t) if a.eng then dice(t or "AFCS OFF") end; a.eng, a.fd, a.b, a.appr = false, false, nil, nil end
	local function serve() if not a.eng then dice "AFCS NOT ENGAGED" end; return a.eng end
	-- APPR: armato si continua con la guida di prima, poi LOC (rollio) e infine G/S (beccheggio)
	local function arma(lat)
		if a.b == "TF" then return dice "TER FLW ENGAGED" end
		if a.sel == 6 and not (a.gd and a.gd.nome) then a.fd = false; rollio(); return dice "AILA NOT ACTIVE" end      -- prima va attivato un avvicinamento sulla CDU
		if a.sel == 6 and a.fd and (a.nav_r or 0) > 0 and nav.valida then lat = 2 end      -- il rotativo e' passato in fretta da un'altra posizione: la guida di prima resta NAV
		a.ap_s, a.ritorno = a.sel, a.fd and 2.5 or 0
		a.fd = false; a.appr = "ARM"; a.t_ko = 0; a.min = false; a.arm = lat == 2 and nav.valida and 2 or 1; a.arm_p = lat == 1 and a.prua or S.hdg; dice "APPR ARM"
	end
	function a.lascia(t) if not a.appr then return end; a.appr = nil; if a.b == "GS" then prendi "FPA"; a.rif = math.max(a.rif, -3 * RAD) end; rollio(); if t then dice(t) end end
	local function avvicina(dt)
		local g = a.gd or {}
		if not a.avv() or a.sel ~= a.ap_s then
			if a.appr == "ARM" and a.ritorno > 0 then a.appr = nil; a.fd, a.fds, a.t_fd = true, a.arm == 2 and 2 or a.sel, 0; return end      -- ILS solo attraversato girando verso TACAN o AILA: si torna al F/D
			return a.lascia "APPR OFF"
		end
		a.ritorno = math.max(0, a.ritorno - dt)
		if a.appr == "ARM" then
			if a.sel == 6 and not g.nome then return a.lascia "AILA NOT ACTIVE" end
			if not g.ok then return end
			local e = N.gira(S.trk - g.dtk); if math.abs(e) > 100 * RAD then return end      -- mai catturare in allontanamento
			local chiude = g.xtk * math.sin(e) < 0; local R = S.gs * S.gs / (9.80665 * math.tan(25 * RAD))
			if math.abs(g.cdi) < .4 or chiude and math.abs(g.xtk) < R * (1 - math.cos(e)) + S.gs * math.abs(math.sin(e)) * 4 then a.appr = "LOC"; dice(a.sel == 6 and "AILA CRS CAPTURE" or "LOC CAPTURE") end
			return
		end
		if not g.ok or a.appr == "GS" and not g.gs_ok then a.t_ko = a.t_ko + dt; if a.t_ko > 2 then return a.lascia "APPR OFF - NO SIG" end; return end
		a.t_ko = 0
		if a.appr == "LOC" then
			if g.gs_ok and math.abs(g.gsi) < .25 and math.abs(g.cdi) < .8 then a.appr, a.b, a.qsel, a.g_q = "GS", "GS", nil, nil; dice "G/S CAPTURE" end
		elseif S.agl and (g.dist < 8000 or g.hat) then      -- nessun atterraggio automatico: ultimi 100 piedi al pilota (scelta nostra)
			local h = g.el and math.min(S.agl, S.quota - g.el) or S.agl      -- AILA: conta anche l'altezza sul punto di contatto, e i minimi sono quelli scritti sulla CDU
			if h < 30.5 and g.dist < 8000 then return a.stacca "AFCS OFF - LAND" elseif (g.hat and S.quota - g.el < g.hat or not g.hat and h < 61) and not a.min then a.min = true; dice "MINIMUMS" end
		end
	end
	local function guida_ok()
		if a.sel == 1 then return true elseif a.sel == 2 then if nav.valida then return true end; dice "NO NAV STEERING"
		elseif a.sel == 5 or a.sel == 4 and a.vor then if a.gd and a.gd.ok then return true end; dice(a.vor and "NO VOR" or "NO TACAN")
		elseif a.sel == 3 then if a.gd and a.gd.ok then return true end; dice "NO TKR TRACK"      -- cisterna agganciata dal radar dell'OSO (radar.lua)
		elseif a.sel == 7 then dice "ILS BC NOT COUPLED"          -- barre soltanto: "Not to be selected" (Gates, app. B)
		else dice "FD MODE NOT AVAIL" end
	end
	function a.premi(k)
		if k == "ENG" then
			if a.eng then return a.stacca() end
			if S.terra or S.stallo or S.scas == false then return dice "AFCS INHIBIT" end
			a.eng = true; prendi "FPA"; rollio()
		elseif k == "AT" then
			if a.at then a.at = nil; return end
			if S.terra then return dice "AFCS INHIBIT" end
			if a.b == "MACH" or a.b == "IAS" then prendi "FPA" end
			a.at = S.carrello and "KCAS" or "MACH"; if a.vsel and a.vsel.u ~= a.at and S.mach > .1 then a.vsel = { u = a.at, v = a.at == "MACH" and a.vsel.v / S.cas * S.mach or a.vsel.v / S.mach * S.cas } end; a.at_rif = a.vsel and a.vsel.u == a.at and a.vsel.v or S.carrello and S.cas or S.mach; a.vsel = nil
		elseif not serve() then return
		elseif a.appr and (k == "FD" or k == "APPR") then a.lascia "APPR OFF"
		elseif k == "APPR" or k == "FD" and a.avv() and not a.fd then
			if not a.avv() then return dice(a.vor and "VOR FREQ - NO APPR" or "FLT DIR NOT ON ILS") end
			arma(a.fd and a.fds or 0)
		elseif k == "FD" then
			if a.fd then a.fd = false; rollio() elseif guida_ok() then a.fd, a.fds, a.t_fd = true, a.sel, 0; if a.sel == 1 then a.prua = a.prua or S.hdg end end
		elseif k == "TF" then
			if a.b == "TF" then return prendi "FPA" end
			if not a.tf_on then return dice "TER FLW SW OFF" end
			if a.ps ~= "TER FLW" then return dice "PITCH STEER SW" end      -- condizioni pubblicate da Malycke: PITCH STEER, trim NORM
			if S.trim_norm == false then return dice "PITCH TRIM NOT NORM" end
			if not (S.tfr and S.tfr.dfp) then return dice "TF NOT READY" end
			if not S.ralt and not a.ltdn then return dice "RADALT INVALID" end
			a.lascia(); a.b, a.su, a.agg = "TF", false, S.ralt ~= nil; a.qsel = nil
		elseif a.b == k then prendi "FPA"
		else if a.appr == "GS" then a.lascia "APPR OFF" end; if k == "MACH" or k == "IAS" then a.at = nil end; prendi(k); if k == "ALT" then a.rif, a.qsel, a.v0 = a.qsel or a.rif, nil, S.cas end end      -- senza quota scelta: quella del momento, come nell'aereo
	end
	function a.regola_crs() return a.sel == 5 or a.sel == 4 and a.vor or false end      -- tasti CRS dell'HSI: solo TACAN e VOR
	function a.regola(d)                          -- correzioni della rotta dai tasti dell'HSI; la prua ha solo la manopola HDG
		if a.regola_crs() then a.crs = N.verso((a.crs or S.trk) + d * RAD) end
	end
	-- Prua CCRP e CARPET condivisa con il Flight Director: quando il cue non e' valido resta MAN HDG.
	function a.prua_cue()
		if a.sel ~= 1 or not a.rilascio then return end
		local r = a.rilascio(); local sol = r and (r.modo == "CCRP" or r.modo == "CARPET") and r.sol
		if sol and not S.terra then return sol.hdg end
	end
	-- terrain following: la pendenza viene dal radar (tfr.lua). Discesa automatica a 8 gradi finche' il radaraltimetro non aggancia, poi 10; FLY UP se non aggancia entro 2500 ft (Malycke, app. D)
	function a.terreno()
		local t = S.tfr; if S.ralt then a.agg = true end
		if S.prova_tf then a.msg, a.t_msg = "FLY UP TEST", 1; return 16 * RAD end
		if t and t.causa then a.msg, a.t_msg = "FLY UP", 1; return 16 * RAD end
		if not S.ralt and a.ltdn and not a.agg then a.msg, a.t_msg = "AUTO LTDN", 1; return S.gamma + lim(-8 * RAD - S.gamma, -.5 * 9.8 / math.max(S.gs, 80), .5 * 9.8 / math.max(S.gs, 80)) end
		return t and t.g or S.gamma
	end
	-- comando di beccheggio per la barra orizzontale: pendenza voluta, oppure nil
	function a.barra()
		if S.terra then return end
		if a.avv() and a.gd and a.gd.gs_ok then return a.gd.gamma end
		if a.sel == 3 and a.gd and a.gd.ok and a.gd.gamma then return a.incontro() end      -- TKR RNDVS: verso la quota dell'incontro (scelta nostra)
		if a.ps == "TER FLW" and a.tf_on and S.tfr and S.tfr.gv then return S.tfr.causa and 16 * RAD or S.tfr.gv end
		if a.ps == "PRES ALT" and a.pa then return lim(0.12 * (a.pa - S.quota) / math.max(S.gs, 60), -0.10, 0.10) end
	end
	function a.steer(v) local p = v < -.5 and "TER FLW" or v > .5 and "PRES ALT" or "OFF"; if p == "PRES ALT" and a.ps ~= p then a.pa = a.qsel or a.eng and a.b == "ALT" and a.rif or S.quota end; a.ps = p end      -- PRES ALT: quota del momento
	-- salita o discesa verso la quota scelta: stessa pendenza della cattura del modello di volo (al massimo 0,1 rad), ridotta se la velocita' cala
	function a.verso_quota(dt)
		local dh = a.rif - S.quota; if math.abs(dh) < 120 then a.g_q = nil; return COD.ALT, a.rif end
		local g = lim(.12 * dh / math.max(S.gs, 60), -.10, .10)
		if g > 0 then local r = S.cas / math.max(a.v0 or S.cas, 60); if a.at then r = math.max(r, (a.at == "MACH" and S.mach or S.cas) / a.at_rif) end; g = g * lim((r - .90) / .06, 0, 1) end
		a.g_q = a.g_q or S.gamma; a.g_q = a.g_q + lim(g - a.g_q, -1.2 * RAD * dt, 1.2 * RAD * dt); return COD.FPA, a.g_q
	end
	-- TKR RNDVS: pendenza verso mille piedi sotto il bersaglio, mai sotto i 1500 piedi sul terreno; in salita cede se la velocita' scende verso la minima
	function a.incontro()
		local q = math.max(a.gd.quota, S.agl and S.quota - S.agl + 457 or a.gd.quota); local g = lim(.12 * (q - S.quota) / math.max(S.gs, 60), -.10, .10)
		if g > 0 and S.vmin and S.vmin > 0 and S.cas then g = g * lim((S.cas * 1.94384 / S.vmin - 1.10) / .10, 0, 1) end
		-- con la manetta automatica (al massimo spinta militare) prima la velocita' di inseguimento, poi la quota: si sale solo con la spinta che avanza
		if g > 0 and a.at then if a.gd.vel then g = g * lim((S.gs - a.gd.vel + 20) / 15, 0, 1) else g = g * lim(((a.at == "MACH" and S.mach or S.cas) / a.at_rif - .94) / .05, 0, 1) end end
		return g      -- S.vmin e' in nodi
	end
	-- a ogni passo: restituisce b, b_rif, r, r_rif, at, at_rif per il modello di volo
	function a.passo(dt)
		a.t = a.t + dt; if a.vsel and not a.vsel.scelta and (a.vsel.u == "KCAS") ~= S.carrello then a.vsel = nil end
		a.t_msg = math.max(0, a.t_msg - dt); if a.t_msg == 0 then a.msg = "" end
		if a.eng and (S.terra or math.abs(S.roll) > 75 * RAD) then a.stacca() end
		if a.eng and S.scas == false then a.stacca "AFCS OFF - SCAS" end
		if S.stallo then a.t_st = (a.t_st or 0) + dt; if a.eng and a.t_st > 1 then a.stacca "AFCS OFF - AOA" end else a.t_st = 0 end
		if a.at and S.terra then a.at = nil end
		if a.at and (a.at == "KCAS") ~= S.carrello then a.at = S.carrello and "KCAS" or "MACH"; a.at_rif = S.carrello and S.cas or S.mach end
		local b, br, r, rr = 0, 0, 0, 0
		if a.eng then
			if a.fd and a.sel == 2 and nav.valida then a.nav_r = 4 else a.nav_r = math.max(0, (a.nav_r or 0) - dt) end
			if a.fd and a.avv() and a.gd then arma(a.fds) end      -- F/D gia' inserito e rotativo portato su ILS o AILA: APPR si arma e la rotta prosegue
			if a.appr then avvicina(dt) end
		end
		if a.eng then
			-- quota scelta: quando ci si arriva con un altro modo la si aggancia da soli
			if a.qsel and a.b ~= "ALT" and a.b ~= "TF" and a.b ~= "GS" and a.t - a.t_q > 1.5 then
				local dh, vz = a.qsel - S.quota, S.gs * math.sin(S.gamma)
				if math.abs(dh) < 15 or dh * vz > 0 and math.abs(dh) < math.min(300, math.abs(vz) * 8) then a.b, a.rif, a.qsel, a.v0 = "ALT", a.qsel, nil, S.cas; dice "ALT CAPTURE" end
			end
			-- primo scatto del grilletto (PITCH INTERRUPT): libera il beccheggio, al rilascio prende il nuovo riferimento
			local css = a.b == "FPA" and math.abs(S.barra_b) > 0.06
			if a.inter or css then a.css_b = true else if a.css_b then a.css_b = false; if a.b ~= "TF" and a.b ~= "GS" then prendi(a.b) end end; b = COD[a.b]; br = a.rif end
			if a.b == "GS" then if a.gd and a.gd.gamma then a.rif = a.gd.gamma end; if b ~= 0 then br = a.rif end end
			if a.b == "ALT" and b == COD.ALT then b, br = a.verso_quota(dt) else a.g_q = nil end
			if a.b == "FPA" and b == COD.FPA and a.fd and a.sel == 3 and a.gd and a.gd.ok and a.gd.gamma then      -- direttore di volo inserito in TKR RNDVS: anche la quota e la manetta automatica portano dietro il bersaglio
				a.g_i = a.g_i or S.gamma; a.g_i = a.g_i + lim(a.incontro() - a.g_i, -1.2 * RAD * dt, 1.2 * RAD * dt); a.rif = a.g_i; br = a.g_i
				if a.at and a.gd.vel and S.gs > 60 then local k = (a.at == "MACH" and S.mach or S.cas) / S.gs; local v = a.gd.vel * k; if S.vmin and S.vmin > 0 and S.cas > 0 then local u = (a.at == "MACH" and S.mach / S.cas or 1) / 1.94384; v = math.max(math.min(v, .96 * N.velocita_max(S.freccia, S.quota, S.carrello_pos, S.slat, S.flap) * u), 1.2 * S.vmin * u) end; a.at_rif = a.at_rif + lim(v - a.at_rif, -1.5 * k * dt, 1.5 * k * dt) end
			else a.g_i = nil end
			if a.b == "TF" then
				br = a.terreno()
				if a.ps ~= "TER FLW" or S.trim_norm == false then prendi "FPA"; b, br = COD.FPA, a.rif; dice "TER FLW OFF" end
			end
			if a.fd then
				if a.sel == 1 then r, rr = 2, N.prua(S, a.prua_cue() or a.prua or S.hdg)
				elseif a.sel == 2 and nav.valida then r, rr = 2, nav.bank
				elseif (a.sel == 3 or a.sel == 5 or a.sel == 4 and a.vor) and a.gd and a.gd.ok then r, rr = 2, a.gd.bank
				elseif a.fds and a.sel ~= a.fds and a.t_fd < 1.5 then a.t_fd = a.t_fd + dt; r, rr = 2, a.fds == 2 and nav.valida and nav.bank or 0      -- il rotativo sta passando da una posizione all'altra
				else a.fd = false; rollio(); dice "FD OFF" end
				if r == 2 and (a.sel == 1 or a.sel == 2 or (a.sel == 3 or a.sel == 5 or a.sel == 4) and a.gd and a.gd.ok) then a.fds, a.t_fd = a.sel, 0 end
			elseif a.appr == "LOC" or a.appr == "GS" then r, rr = 2, a.gd and a.gd.bank or 0
			elseif a.appr then
				if a.arm == 2 and nav.valida then r, rr = 2, nav.bank
				elseif math.abs(S.barra_r) > .1 then a.css_r = true
				else if a.css_r then a.css_r = false; a.arm_p = S.hdg end; r, rr = 2, N.prua(S, a.arm_p) end
			end
			if not a.fd and not a.appr then
				if math.abs(S.barra_r) > 0.1 then a.css_r = true else if a.css_r then a.css_r = false; rollio() end; r, rr = 1, a.r_rif end
			end
		end
		return b, br, r, rr, a.at and (a.at == "MACH" and 1 or 2) or 0, a.at_rif
	end
	return a
end
return A
