-- Pagina FUEL degli schermi anteriori (disegno: pagina_carburante.lua): serbatoi, pompe, BINGO, autonomia, rifornimento in volo.
-- Nessuna fonte pubblica mostra una pagina cosi' sul B-1B: impostazione nostra, come ENG e SYS. I numeri vengono da combustibile.lua e dal modello di volo (fm/dcs.cpp, B1BFM_AR_...).
local M = { PASSO = .2 }
local LB, KT, NM = 2.20462, 1.94384, 1852
M.SERBATOI = { "F1", "F2", "ML", "MR", "F3", "F4", "WL", "WR" }
M.TUBI = { "AR", "D1", "D2", "C1", "C2", "RU", "RL", "WL", "WR", "HL", "HR", "E1", "E2", "E3", "E4" }      -- tratti di pagina_carburante.lua: FU_G_<tratto> = 1 nel verso in cui e' disegnato, -1 al contrario, 0 fermo
M.PERNO, M.RADICE = { 3.70 * .145, .02 + .05 * .145 }, { .62, -.246 }      -- pagina_carburante.lua: perno dell'ala e radice del serbatoio alare rispetto al perno, in pollici ad ali a 15 gradi
M.STATO = { [0] = "CLOSED", "NOT READY", "READY", "CONTACT", "DISCONNECT" }
function M.testi()
	local t = {}; local function a(s) for q in s:gmatch "%S+" do t[#t + 1] = "FU_" .. q end end
	for _, n in ipairs(M.SERBATOI) do a("Q_" .. n .. " R_" .. n) end
	a "TOT BNG FF DOOR STAT RATE ONL ONLN CDT CDL CDN TTB BAT DTB TTE RNG SR DST BRN GW CG DMP FC"; return t
end
local function hms(t) if not t or t < 0 or t >= 360000 then return "--:--:--" end; t = math.floor(t + .5); return ("%d:%02d:%02d"):format(math.floor(t / 3600), math.floor(t / 60) % 60, t % 60) end

-- L = { N, nav, C = combustibile.lua, ora(), ordina }
function M.collega(X, S, fm, D, L)
	local C, N = L.C, L.N; local m = { bingo = 0, on = false, q0 = 0, kg0 = 0, onload = 0 }      -- m passa alle altre cabine
	local s = { m = m, t = 0, rate = 0, bruciato = 0, stacchi = 0, flusso = nil }; local v = X.imp.v; local prima, dq = {}, {}; local kg_
	local function n_(p, f, x, c) D("FU_" .. p, f:format(x)); D("FU_" .. p .. "_C", c or 0) end      -- c: 0 bianco, 1 giallo, 2 rosso, 3 ciano
	local function tondo(x, u) return math.floor(x / u + .5) * u end
	function s.sotto() return m.bingo > 0 and S.carb > 0 and S.carb < m.bingo and not m.on end
	function s.tasto(i)
		if i == 21 then s.stacchi = s.stacchi + 1; L.ordina("AR_STACCA", s.stacchi) end      -- DISC
	end
	function s.bingo(lb) if lb then if lb < 0 or lb > math.floor(C.PIENO) then return false end; m.bingo = lb end; return m.bingo end      -- dalla CNI, pagina FUELS; 0 = spento
	-- conto alla rovescia: solo in contatto e solo se il BINGO era sopra il combustibile al momento dell'aggancio. Restituisce libbre mancanti, secondi (nil finche' la portata non e' nota)
	function s.conto()
		if not m.on or m.bingo <= m.q0 then return end; local manca = m.bingo - S.carb; if manca <= 0 then return 0, 0 end
		local netto = s.rate - (s.flusso or 0); return manca, netto > 5 and manca / netto or nil
	end
	-- autonomia col consumo di adesso (media di 5 s): secondi e metri fino a q libbre
	function s.fino(q) local f = s.flusso or 0; if f < .2 then return end; local t = math.max(0, S.carb - q) / f; return t, S.gs > 20 and t * S.gs or nil end
	-- stato della pompa di travaso: 0 pronta (AUTO), 1 travasa, 2 su ON ma senza dove mandare, 3 spenta, 4 guasta o senza corrente
	local vivo = {}; local function pompa(n)
		local c = X.imp.comb; local p = v(C.POMPA[n]); if (fm "ATTIVO" > .5 and fm "LIVELLO" or 4) < 3 or c.ko[n] then return 4 end
		return vivo["U" .. n] and 1 or p < -.5 and 3 or p > .5 and 2 or 0
	end
	-- valvola FILL com'e' davvero: 0 chiusa dal sistema, 1 chiusa a mano, 2 aperta senza flusso, 3 aperta e passa combustibile. In AUTO apre il sistema quando serve
	local function valvola(n) local p = v(C.RIEMPI[n]); if vivo["E" .. n] then return 3 end; if n:sub(1, 1) == "M" then return p > .5 and 2 or 1 end; return p > .5 and 2 or p < -.5 and 1 or 0 end
	-- tubi: quello che esce dalle pompe meno quello che entra dalle valvole, sommato lungo lo schema della pagina
	local fl, ult, fase, giro = {}, {}, 0, 0
	local function misura(k, tot, dt) local r = ult[k] and math.max(0, tot - ult[k]) / dt or 0; ult[k] = tot; if r > 2000 then r = 0 end; fl[k] = (fl[k] or 0) + (r - (fl[k] or 0)) * math.min(1, dt / .35); vivo[k] = fl[k] > (vivo[k] and .4 or 1.5) or nil end
	local function tubi(dt)
		local c = X.imp.comb; for _, n in ipairs(M.SERBATOI) do misura("U" .. n, c.usc[n], dt); misura("E" .. n, c.ent[n], dt) end; misura("AR", c.imb, dt)
		local function net(n) return (vivo["U" .. n] and fl["U" .. n] or 0) - (vivo["E" .. n] and fl["E" .. n] or 0) end; local ar = vivo.AR and fl.AR or 0; local g = {}
		g.AR = ar; g.D1 = (vivo.UF1 or vivo.UF2) and 9 or 0; g.D2 = (vivo.UF3 or vivo.UF4) and 9 or 0; g.C1 = net "F1" + net "F2"; g.C2 = net "F3" + net "F4"; g.RU = g.C1 + ar; g.RL = g.C2; g.WL, g.WR = net "WL", net "WR"; g.HL = g.WL + net "ML"; g.HR = -(g.WR + net "MR")
		for i = 1, 4 do local ml = c.secco[i < 3 and 1 or 2]; g["E" .. i] = not (X.imp.taglio[i] or ml) and fm("FF" .. i) > .02 and 9 or 0 end
		for _, k in ipairs(M.TUBI) do local x = g[k]; D("FU_G_" .. k, x > 1 and 1 or x < -1 and -1 or 0) end; s.tubi = g
		fase = (fase + dt * 1.6) % 1; giro = (giro + dt * 7) % (2 * math.pi); D("FU_PH", fase); D("FU_GP", -giro)
	end
	local function pagina()
		local c, tot = X.imp.comb, S.carb; local sotto = m.bingo > 0 and tot < m.bingo
		for _, n in ipairs(M.SERBATOI) do
			local q, cap, r = c.q[n], c.cap(n), (dq[n] or 0) * 60; local main = n:sub(1, 1) == "M"; local basso = main and c.tot and (q < 2000 and 2 or c.basso[n == "ML" and 1 or 2] and 1) or 0
			n_("Q_" .. n, "%.0f", tondo(q, 10), basso); D("FU_L_" .. n, math.max(0, math.min(1, q / cap))); D("FU_B_" .. n, basso > 0 and 2 or vivo["E" .. n] and 1 or 0)
			if C.POMPA[n] then D("FU_PU_" .. n, pompa(n)) end; D("FU_VA_" .. n, valvola(n)); r = tondo(r, 10); n_("R_" .. n, r == 0 and "0" or "%+.0f", r, r > 0 and 3 or 0)
		end
		local a = math.rad(fm "FRECCIA" - 15); D("FU_ALA_R", -a); D("FU_ALA_L", a); local x, y = M.RADICE[1], M.RADICE[2]; D("FU_WX", M.PERNO[1] + x * math.cos(a) + y * math.sin(a)); D("FU_WY", M.PERNO[2] + y * math.cos(a) - x * math.sin(a))
		for i = 1, 4 do local ml = c.secco[i < 3 and 1 or 2]; D("FU_E" .. i, (X.imp.taglio[i] or ml) and 2 or fm("FF" .. i) > .02 and 1 or 0) end; D("FU_XV", v(457) > .5 and 3 or 0)
		n_("TOT", "%.0f", tondo(tot, 10), sotto and 1 or tot < 25000 and 1 or 0); n_("BNG", "%s", m.bingo > 0 and ("%d"):format(m.bingo) or "OFF", sotto and 1 or 3); n_("FF", "%.0f", tondo((s.flusso or 0) * 3600, 100))
		-- rifornimento
		local st, porta = fm "AR_STATO", fm "AR_PORTA"; D("FU_RCP", st == 3 and 3 or porta > .98 and 2 or porta > .02 and 1 or 0); n_("DOOR", "%s", porta > .98 and "OPEN" or porta > .02 and "IN TRANSIT" or "CLOSED", porta > .02 and porta <= .98 and 1 or 0)
		local pieno = X.imp.ar_pieno and porta > .98 and st < 3; n_("STAT", "%s", pieno and "NO ROOM" or M.STATO[st] or "", (st == 2 or st == 3) and not pieno and 3 or (st == 0) and 0 or 1)
		n_("RATE", "%.0f", m.on and tondo(s.rate * 60, 10) or 0); D("FU_ONLN", m.on and "ONLOAD LB" or "LAST LB"); n_("ONL", "%.0f", tondo(m.onload, 10))
		local lb, t = s.conto(); D("FU_CD", lb and (lb > 0 and 1 or 2) or 0); D("FU_CDP", lb and math.max(0, math.min(1, (tot - m.q0) / math.max(1, m.bingo - m.q0))) or 0)
		D("FU_CDN", lb and lb <= 0 and "BINGO REACHED" or "TIME TO BINGO"); D("FU_CDT", lb and (lb <= 0 and "0:00" or t and t < 6000 and ("%d:%02d"):format(math.floor(math.ceil(t) / 60), math.ceil(t) % 60) or "--:--") or ""); D("FU_CDL", lb and ("%.0f LB TO GO"):format(tondo(lb, 10)) or "")
		-- autonomia
		local tb, db = s.fino(m.bingo); local te, de = s.fino(0); if m.bingo <= 0 then tb, db = nil, nil end; local rosso = sotto and 1 or tb and tb < 600 and 1 or 0
		n_("TTB", "%s", sotto and "BELOW" or m.bingo <= 0 and "OFF" or hms(tb), rosso); local o = L.ora and L.ora(); local al = tb and not sotto and o and (o + tb) % 86400; n_("BAT", "%s", al and ("%02d:%02d L"):format(math.floor(al / 3600), math.floor(al / 60) % 60) or "--:--"); n_("DTB", "%s", db and ("%.0f"):format(db / NM) or "---", rosso)
		n_("TTE", "%s", hms(te), te and te < 1800 and 1 or 0); n_("RNG", "%s", de and ("%.0f"):format(de / NM) or "---"); n_("SR", "%s", de and ("%.0f"):format(s.flusso / S.gs * NM) or "---")
		local dist = #L.nav.fp > 0 and N.totale(L.nav, S); local arr = de and dist and tot - s.flusso * dist / S.gs; n_("DST", "%s", arr and ("%.0f"):format(tondo(arr, 100)) or "---", arr and (arr < 0 and 2 or arr < m.bingo and 1) or 0)
		n_("BRN", "%.0f", tondo(s.bruciato, 10)); n_("GW", "%.0f", tondo(fm "MASSA" * LB, 100)); n_("CG", "%s", ("%.1f/%.1f"):format(c.cg, c.tgt), not S.terra and c.fuori and 2 or 0)
		n_("DMP", "%s", c.scarica and "ON" or "OFF", c.scarica and 1 or 0); n_("FC", "%s", c.attivo and "ON" or "FAIL", c.attivo and 0 or 1)
	end
	local function aperta() for _, l in ipairs { "L", "R" } do for _, q in ipairs { "PFD", "TSD" } do if X.mfd[l].eng[q] == 3 then return true end end end; return false end
	function s.passo(dt)
		local c = X.imp.comb; local f = S.flusso or 0; s.flusso = s.flusso and s.flusso + (f - s.flusso) * math.min(1, dt / 5) or f; s.bruciato = s.bruciato + f * dt
		for _, n in ipairs(M.SERBATOI) do local q = c.q[n]; local r = prima[n] and (q - prima[n]) / dt or 0; prima[n] = q; if math.abs(r) > 1000 then dq[n] = 0 else dq[n] = (dq[n] or 0) + (r - (dq[n] or 0)) * math.min(1, dt / 1.5) end end      -- oltre 1000 lb/s e' una nuova divisione, non un travaso
		local kg = fm "AR_KG" * LB; local arrivati = math.max(0, kg - (kg_ or kg)); kg_ = kg; local tocca = fm "AR_STATO" == 3
		if tocca and not m.on then m.on, m.q0, m.kg0, m.onload = true, S.carb - arrivati, kg - arrivati, 0; s.rate, s.rt = 0, 0 elseif not tocca then m.on = false; s.rate = 0 end      -- aggancio: si ricorda quanto c'era a bordo
		if m.on then m.onload = math.max(0, kg - m.kg0); s.rt = (s.rt or 0) + dt; s.rate = s.rate + (arrivati / dt - s.rate) * math.min(1, dt / math.min(3, s.rt)) end      -- media: tutto il contatto nei primi 3 s, poi 3 s
		s.t = s.t + dt; if s.t >= M.PASSO - 1e-6 then s.t = 0; if aperta() then pagina() end end; if aperta() then tubi(dt) else vivo, ult = {}, {} end
	end
	D("FU_Z", 0); D("FU_WA", 1.0); D("FU_WB", .40); for _, k in ipairs { 0, 1, 3 } do D("FU_PU_K" .. k, k) end; D("FU_VA_K0", 0); D("FU_VA_K2", 2); D("FU_PH", 0); D("FU_GP", 0); for _, k in ipairs(M.TUBI) do D("FU_G_" .. k, 0) end; pagina(); return s
end
return M
