-- Combustibile (collegamento: la logica e' in combustibile.lua), antincendio, comandi di volo, freni: interruttori anteriori con scritta leggibile.
local I = {}
local function lim(x, a, b) return x < a and a or x > b and b or x end
I.SPIA = { F1 = "FUEL_FUS_1", F2 = "FUEL_FUS_2", F3 = "FUEL_FUS_3", F4 = "FUEL_FUS_4", WL = "FUEL_WG_L", WR = "FUEL_WG_R", ML = "FUEL_MAIN_L", MR = "FUEL_MAIN_R" }

-- ---------------------------------------------------------------- collegamento con la cabina e col modello di volo
function I.collega(e, S, afcs, esegui, dcs, C)      -- C = combustibile.lua
	local arg = e.arg; local function v(a) return tonumber(e.stato[arg[a]]) or 0 end
	local s = C.nuovo(v); local X = { comb = s, v = v }; local metti, fm, ordina = e.schermo, e.fm, e.ordina
	local taglio, F = {}, {}; X.taglio = taglio
	for i = 1, 4 do F[425 + i] = function(x) if x > .5 then taglio[i] = not taglio[i] end end end      -- pulsante FIRE del motore: chiude il combustibile, ripremuto lo riapre
	local tapu = { L = false, R = false }; X.taglio_apu = tapu; F[425] = function(x) if x > .5 then tapu.L = not tapu.L end end; F[430] = function(x) if x > .5 then tapu.R = not tapu.R end end      -- FIRE L APU / R APU: ferma l'APU
	F[439] = function(x) ordina("VANI_CHIUDI", x > .5 and 1 or 0) end                                    -- PSP, DOORS CLOSE: chiude i portelli dei vani
	F[438] = function(x) ordina("CARR_ALT", x < -.5 and 1 or 0); if x < -.5 then esegui(dcs.carrello_giu) end end                               -- LDG GR ALTER: estensione alternativa
	-- estintori: MAIN e RESERVE per lato, una carica ciascuno; il lato sinistro serve i motori 1-2, il destro 3-4 (attribuzione nostra)
	local cariche, scarica = { L = { true, true }, R = { true, true } }, 0; X.cariche = cariche
	for a, l in pairs { [431] = "L", [432] = "R" } do F[a] = function(x)
		local k = x > .5 and 1 or x < -.5 and 2; if not k or not cariche[l][k] then return end
		local da = l == "L" and 1 or 3; local armato = 0; for i = da, da + 1 do if taglio[i] then armato = armato + 2 ^ (i - 1) end end
		if armato > 0 or X.owf and X.owf()[l] then cariche[l][k] = false; scarica = armato; X.t_scarica = 0 end end end      -- parte solo col pulsante FIRE del motore premuto
	X.F = F
	local em, em_n = false, 7                                                                        -- freno di emergenza: almeno sette frenate
	F[510] = function(x) local su = math.abs(x) > .5; if su and not em and em_n > 0 then em_n = em_n - 1; em = true elseif not su then em = false end; X.frenate = em_n end
	local N3 = { "CORE_RPM", "FAN_RPM", "ENG_TEMP", "FF", "NOZ_POS", "PWR_LEVEL" }; local FS = { CORE_RPM = 12, FAN_RPM = 11, ENG_TEMP = 10, FF = 15, NOZ_POS = 10, PWR_LEVEL = 11 }
	function X.passo(dt, carb)
		local fl = {}; for i = 1, 4 do fl[i] = fm("FF" .. i) * 2.20462 end
		local gw = fm "MASSA" * 2.20462; if gw < 1000 then return end
		local lv = fm "ATTIVO" > .5 and fm "LIVELLO" or 4; local ko = math.floor(fm "COMB_KO"); local function guasto(b) return math.floor(ko / b) % 2 == 1 end      -- 1, 2 canali FCGMS, 4 pompa del serbatoio 4, 8 perdita dall'ala sinistra
		s.canali[1], s.canali[2] = not guasto(1), not guasto(2); s.ko.F4 = guasto(4) or nil
		s.passo(dt, carb, gw, fl, fm "SLAT", { ac = lv >= 3, freccia = fm "FRECCIA", perdita = guasto(8) and C.PERDITA or 0 })      -- pompe e FCGMS vogliono la rete alternata, non basta il generatore d'emergenza (s)
		for n in pairs(I.SPIA) do ordina("SERB_" .. n, s.q[n]) end                                   -- il modello di volo mette ogni serbatoio al suo posto
		local prova = v(460)
		if lv >= 1 then for n, p in pairs(I.SPIA) do metti(p, prova > .5 and C.CAP[n] or prova < -.5 and 0 or s.q[n]) end      -- senza corrente gli strumenti restano fermi dov'erano (s)
		metti("CG_ACT", prova > .5 and 70 or prova < -.5 and 0 or lim(s.cg, 0, 70)); metti("CG_TGT", s.tgt)
		local a, b = s.scelta(); e.cifre("FUEL_LOWER_QTY_L", 3, a / 100); e.cifre("FUEL_LOWER_QTY_R", 3, b / 100) end
		for i = 1, 4 do ordina("SENZA" .. i, (taglio[i] or s.secco[i < 3 and 1 or 2]) and 1 or 0); metti("ENG" .. i .. "_PWR_LEVEL", lim(fm("MANETTA" .. i) < .8 and fm("MANETTA" .. i) * 12.5 or 10 + (fm("MANETTA" .. i) - .8) * 5, 0, 11)) end
		metti("PWR_LEVEL_OFF", 1); ordina("SCARICO", s.scarica and 1 or 0); do local p = s.posto(); if p < 100 then X.ar_pieno = true elseif p > 2000 then X.ar_pieno = false end; ordina("AR_NO", X.ar_pieno and 1 or 0) end;      -- niente posto dietro le valvole aperte: la presa non accetta; riaccetta con 2000 lb libere (s)
		 ordina("CG_ERR", lim(s.cg - s.rif, -15, 15))
		local pr = v(607); if math.abs(pr) > .5 then for _, n in ipairs(N3) do for i = 1, 4 do metti("ENG" .. i .. "_" .. n, pr > 0 and FS[n] or 0) end end end
		-- antincendio: spie accese finche' il motore brucia; le quattro spie per lato non hanno scritta, una per motore e' scelta nostra
		if scarica > 0 then X.t_scarica = X.t_scarica + dt; if X.t_scarica > .5 then scarica = 0 end end; ordina("ESTINGUI", scarica)
		X.fuoco = X.fuoco or {}; for i = 1, 4 do X.fuoco[i] = fm("FUOCO" .. i) > .5 end
		-- fari (sul carrello) e antighiaccio: AUTO lavora sotto 5 gradi, senza misurare l'umidita' (stima)
		local lt = v(513); ordina("FARI", lt > .5 and 2 or lt < -.5 and 1 or 0); local ag = v(605); ordina("ANTIGHIACCIO", (ag > .5 or math.abs(ag) <= .5 and fm "TEMP" < 5) and 1 or 0)
		-- interruttori minori: ROLL AUG LIMITING e' documentato [M]; gli altri tre sono dedotti dal nome, con effetti stimati
		ordina("ROLL_LIM", v(615) > .5 and 1 or 0); ordina("GUAD_FISSO", v(617) < .5 and 1 or 0); ordina("LOCKUP", v(604) > .5 and 1 or 0); ordina("MARGINE", v(606) > .5 and 1 or 0)
		-- comandi di volo
		local b_, r_, y_, sp = v(518) < -.5, v(519) < -.5, v(520) < -.5, v(521) < -.5; local si = v(614)
		ordina("AUG_OFF", (b_ and 1 or 0) + (r_ and 2 or 0) + (y_ and 4 or 0) + (sp and 8 or 0) + (v(524) < -.5 and 16 or 0)); ordina("SIS_OFF", si > .5 and 0 or si < -.5 and 2 or 1)
		local tp = v(514); X.trim_norm = tp > .5; local nostro = fm "ATTIVO" > .5; local sb, sr = not b_ and (not nostro or fm "SCAS_B" > .5), not r_ and (not nostro or fm "SCAS_R" > .5); S.scas = sb and sr and (not nostro or fm "LIVELLO" > 1.5)      -- l'autopilota vuole la corrente alternata
		ordina("TRIM_NO", ((tp > .5 and sb or tp < -.5 and (S.terra or si < -.5 or not sb)) and 0 or 1) + (math.abs(v(515)) < .5 and 2 or 0) + (math.abs(v(516)) < .5 and 4 or 0) + (math.abs(tp) < .5 and 0 or 8))      -- 8 = levetta STBY esclusa
		local wa = v(522); ordina("ALA_ALT", wa > .25 and 2 or wa > .15 and 1 or 0)
		ordina("TTO", v(616) > .5 and 1 or 0); ordina("ANTISKID_OFF", v(508) < -.5 and 1 or 0); ordina("FRENO_EM", em and 1 or 0)
		ordina("FLAP_NO", v(517) < -.5 and 1 or 0); ordina("AF_RIENTRA", v(523) < -.5 and 1 or 0); ordina("IGN_OFF", v(603) < -.5 and 1 or 0)
		for _, l in ipairs { "SX", "DX" } do metti("FRENO_" .. l .. "_SX", lim(fm "FRENO_SX", 0, 1)); metti("FRENO_" .. l .. "_DX", lim(fm "FRENO_DX", 0, 1)) end
		-- radaraltimetro: bandierine OFF: LOW ALT FLY UP senza quota valida, RAD ALT a canale spento
		local on = v(481) > .05 and 1 or 0; metti("RAD_ALT_FLAG_1", on > 0 and S.ralt and 1 or 0); metti("RAD_ALT_FLAG_2", on)
	end
	return X
end
return I
