-- Pannello superiore: generatori, volt e frequenza, idraulica, quota di cabina, luci, prova delle spie.
-- Idraulica, generatori, batteria e APU li calcola il modello di volo (sorgenti/fm/impianti.h): qui si mandano gli interruttori e si leggono i valori.
-- Noti: idraulica 4000 psi, rete 230 V 400 Hz (fondo scala e archi verdi della foto). Stime nostre:
-- cabina a 8000 ft con al massimo 55 kPa di differenza (come il modello di volo), effetto dei pulsanti di prova.
-- Gli altri comandi si muovono ma non hanno effetto: elenco in RIFERIMENTI.md.
local M = {}
local function lim(x, a, b) return x < a and a or x > b and b or x end
local function verso(x, y, d) return x < y and math.min(y, x + d) or math.max(y, x - d) end
-- posizioni iniziali diverse da zero (dal basso: -1/0/1 oppure 0/1)
M.INIZIO = { GEN_1 = -1, GEN_2 = -1, GEN_4 = -1, BATT = -1, JETT_AIR_1 = 1, JETT_AIR_2 = 1, JETT_GND = 1, EXT_FUEL_TK_JETT_FWD = 1, EXT_FUEL_TK_JETT_INTMD = 1, EXT_FUEL_TK_JETT_AFT = 1, ANTI_CLSN = 1, AR_LT_ANNUNCIATOR = 1, AISLE = 1, STBY_COMP = 1,
	APU_CRSVR_AIR = 1, APU_L_BLEED_AIR = 1, APU_R_BLEED_AIR = 1, APU_MODE_L = 1, APU_MODE_R = 1, AVIONICS_AIR_FWD = -1, WASH_RSVR_HTR = 1, UHF_BKUP_MODE = 1, CREW_TEMP_REG = .5 }
M.MANOPOLE = { "FLOODS_INST_OVHD", "FLOODS_PED_SIDE_CSL", "INTEGRAL_PILOT_AFCS", "INTEGRAL_OVHD", "INTEGRAL_PED", "INTEGRAL_COPILOT_AFCS", "PRIMARY_CSL_SX_ESTERNA", "PRIMARY_CSL_SX_INTERNA", "PRIMARY_CSL_DX_ESTERNA", "PRIMARY_CSL_DX_INTERNA", "INTEGRAL_CENTRALE" }
function M.pressione(h) return h < 11000 and 101325 * (1 - 2.25577e-5 * h) ^ 5.25588 or 22632 * math.exp((11000 - h) / 6341.6) end
function M.quota(p) return p > 22632 and (1 - (p / 101325) ^ (1 / 5.25588)) / 2.25577e-5 or 11000 - 6341.6 * math.log(p / 22632) end

-- v(nome) = posizione del comando; e = legami della cabina; spie = nomi delle spie del pannello
function M.nuovo(v, e, spie)
	local s = { volt = 195, hz = 345, t = 0, corrente = true }; local fm, metti = e.fm, e.metti; local decl = e.decl or function() return 0 end
	local function giri(i) return fm("N2" .. i) end
	function s.passo(dt)
		s.t = s.t + dt
		-- interruttori verso il modello di volo: zero = condizione normale
		local function bit(c, n) return c and n or 0 end; local eg = v "EMERG_GEN"; local function apu(l) local m = v("APU_MODE_" .. l); return m < -.5 and 2 or m < .5 and 1 or 0 end; local tg = e.taglio_apu and e.taglio_apu() or {}
		e.ordina("EL_OFF", bit(v "GEN_1" >= -.5, 1) + bit(v "GEN_2" >= -.5, 2) + bit(v "GEN_4" >= -.5, 4) + bit(v "CSD_DECOUPLE_1" > .5, 8) + bit(v "CSD_DECOUPLE_2" > .5, 16) + bit(v "CSD_DECOUPLE_4" > .5, 32) + bit(v "BATT" > -.5, 64) + bit(eg > .5, 128) + bit(eg < -.5, 256))
		e.ordina("APU", apu "L" + 4 * apu "R")
		local ar = bit(v "APU_L_BLEED_AIR" < .5, 16) + bit(v "APU_R_BLEED_AIR" < .5, 32) + bit(v "APU_CRSVR_AIR" < .5, 64) + bit(v "APU_L_DRIVE" > .5, 128) + bit(v "APU_R_DRIVE" > .5, 256) + bit(tg.L, 512) + bit(tg.R, 1024)
		for i = 1, 4 do ar = ar + bit(v("ENG_BLEED_AIR_" .. i) > .5, 2 ^ (i - 1)) end; e.ordina("ARIA", ar)
		for i = 1, 4 do metti("HYD_PSI_" .. i, fm("PSI" .. i)); metti("HYD_QTY_" .. i, v "HYD_QTY_TEST" > .5 and 0 or fm("HQTY" .. i)) end
		-- rete elettrica. Livello: 0 niente, 1 batteria, 2 generatore d'emergenza, 3 un solo generatore (postazioni posteriori staccate), 4 tutto. Senza modello di volo si suppone tutto acceso.
		local liv = fm "ATTIVO" > .5 and fm "LIVELLO" or 4; s.livello, s.rete, s.emerg, s.corrente = liv, liv >= 3, liv == 2, liv >= 1
		local gv, gh = { fm "GV1", fm "GV2", fm "GV3" }, { fm "GH1", fm "GH2", fm "GH3" }; local bv, bh = 0, 0; if s.rete then for i = 1, 3 do if gv[i] > bv then bv, bh = gv[i], gh[i] end end end
		local ev = fm "EMERV"; local eh = ev * 400 / 229.5; local k = math.floor(v "VOLTAGE_FREQ" * 10 + .5); local V, H = 0, 0
		if k < 3 then V, H = gv[k + 1], gh[k + 1] elseif k == 3 then V, H = ev, eh elseif k <= 5 then V, H = bv, bh elseif k == 6 then if s.rete then V, H = bv, bh else V, H = ev, eh end
		else local dc = fm "DCV"; if dc > 0 then V = 230 + (dc - 25) * 2.5 end end      -- la scala DC sta sullo stesso arco di quella AC
		s.volt_, s.hz_ = s.volt, s.hz; s.volt, s.hz = verso(s.volt, lim(V, 195, 260), 240 * dt), verso(s.hz, lim(H, 345, 455), 360 * dt); metti("OVH_VOLT", s.volt); metti("OVH_FREQ", s.hz)
		-- con lo stato vero delle barre (impianti.h): 1-4 primarie, 16 essenziale, 32 e 64 continua, 128 presa esterna
		local ba = fm "BARRE"; if ba > 0 and k > 3 then local function b(n) return math.floor(ba / n) % 2 == 1 end; local pv, ph = 0, 0; if b(1) then if b(128) and bv == 0 then pv, ph = 230, 400 else pv, ph = bv, bh end end
			if k <= 5 then V, H = pv, ph elseif k == 6 then if pv > 0 then V, H = pv, ph else V, H = ev, eh end else local d = k == 7 and fm "DCV" or fm "DCV2"; V, H = d > 0 and 230 + (d - 25) * 2.5 or 0, 0 end; s.volt, s.hz = s.volt_, s.hz_
			s.volt, s.hz = verso(s.volt, lim(V, 195, 260), 240 * dt), verso(s.hz, lim(H, 345, 455), 360 * dt); metti("OVH_VOLT", s.volt); metti("OVH_FREQ", s.hz) end
		-- quota di cabina
		local spillo = false; for i = 1, 4 do spillo = spillo or v("ENG_BLEED_AIR_" .. i) < .5 and giri(i) > .5 end; spillo = spillo or v "APU_L_BLEED_AIR" < .5 and fm "APU1" > .95 or v "APU_R_BLEED_AIR" < .5 and fm "APU2" > .95
		local aria = spillo and (v "AIR_SOURCE_1" < .5 or v "AIR_SOURCE_2" < .5 or v "AIR_SOURCE_CREW" > .5); local p = M.pressione(math.max(0, fm "QUOTA")); s.aria = aria
		local q = M.quota(aria and p + lim(75000 - p, 0, 55000) or p) * 3.28084; s.cab = s.cab and verso(s.cab, q, (aria and 50 or 150) * dt) or q; metti("CABIN_PRESS_ALT", lim(s.cab, 0, 50000))
		-- spie: le scritte delle lenti nella foto sono spente e illeggibili; testi stimati e condizioni in indicatori.lua
		local pr, liv = v "ANNUNCIATOR_TEST_ORIZ", v "ANNUNCIATOR_TEST_VERT"; s.dim = v "ANNUNCIATOR_INT" > .5
		local tutte = liv > .5 and .35 or liv < -.5 and 1 or 0; local forza = s.dim and .35 or 1
		s.prova_altre = pr < -.5 and forza or tutte
		for _, n in ipairs(spie) do local fuoco = n:find "OVH_FIRE_" or n:find "OVH_MOT_" or n:find "OVH_OWF_"; local k = n:find "OVH_AR_" and lim(v "AR_LT_ANNUNCIATOR", 0, 1) or 1; local forza, tutte = forza * k, tutte * k; metti(n, not s.corrente and 0 or pr > .5 and forza or (fuoco and v "FIRE_DETR_TEST" > .5 or e.accesa and e.accesa(n)) and forza or tutte) end
		-- luci interne, una zona del modello per ogni manopola del pannello LT (blender/cabina_luci.py). INTEGRAL_CENTRALE ha la scritta C (video 1:58:44): pannelli centrali della plancia.
		local c = s.corrente and 1 or 0; local psx, pdx = v "PRIMARY_CSL_SX_ESTERNA", v "PRIMARY_CSL_DX_ESTERNA"
		s.luci = { CRUSCOTTO = c * v "FLOODS_INST_OVHD", PIEDISTALLO = c * math.min(1, v "FLOODS_PED_SIDE_CSL" + (e.custodia and e.custodia() and .15 or 0)), SOFFITTO = c * v "INTEGRAL_OVHD", PIANTANA = c * v "INTEGRAL_PED", AFCS_SX = c * v "INTEGRAL_PILOT_AFCS", AFCS_DX = c * v "INTEGRAL_COPILOT_AFCS",
			PRIMARI_SX = c * psx, PRIMARI_DX = c * pdx, CONSOLE_SX = c * v "PRIMARY_CSL_SX_INTERNA", CONSOLE_DX = c * v "PRIMARY_CSL_DX_INTERNA", PANNELLI = c * v "INTEGRAL_CENTRALE",
			BUSSOLA = c * (v "STBY_COMP" < .5 and 1 or 0), CORRIDOIO = c * (v "AISLE" < .5 and 1 or 0) }
		-- luci di posizione: OFF al centro, FLASH circa 70 lampi al minuto (stima)
		local po = v "POSITION"; local l = po > .5 and .4 or po < -.5 and 1 or 0; if v "POSITION_FLASH" > .5 and s.t % .86 > .5 then l = 0 end; s.pos = c * l; e.ordina("LUCI", s.pos)
		-- ANTI CLSN: verso OFF spenta, dall'altra parte accesa (il lampo lo fa il modello di volo). AR LT: EXT regola le ambra sul dorso e le bianche sopra le gondole
		-- (legame dedotto dalle foto di rifornimento notturno), SLIPWAY la lampada dello scivolo, che si vede solo a scivolo aperto
		e.ordina("ANTICOLL", c * (v "ANTI_CLSN" < .5 and 1 or 0)); e.ordina("LUCI_AR", c * lim(v "AR_LT_EXT", 0, 1)); e.ordina("LUCE_SCIVOLO", c * lim(v "AR_LT_SLIPWAY", 0, 1))
		e.ordina("PRESA", v "SLIPWAY_DOOR" > .5 and s.corrente and 1 or 0)      -- SLIPWAY DOOR tirata = scivolo abbassato (serve corrente: stima)
		metti("BUSSOLA_ROSA", (math.deg(fm "HDG") - math.deg(decl())) % 360)      -- bussola magnetica di standby: prua MAGNETICA (vero - declinazione)
	end
	return s
end
return M
