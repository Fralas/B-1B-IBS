-- Visore notturno di pilota e copilota, tipo AN/AVS-9 sul casco: montarlo al posto della visiera (menu radio o tasto), abbassarlo, accenderlo, guadagno, fosforo verde o bianco. Richiesta dell'utente, 02/01/2027.
-- L'immagine e' quella di DCS (dispositivo avNightVisionGoggles): segue la testa e in VR si disegna per ogni occhio. Il fosforo bianco non c'e' in DCS: il colore lo cambia la nostra DLL in memoria (fm/nvg.h); se non ci riesce resta verde.
-- L'immagine c'e' solo col visore montato, del tutto abbassato e acceso: alzandolo si spegne da se', come quello vero. Modello e mano: avio/corpi.lua. Solo logica, niente DCS: banco mod/prove/collaudo_nvg.lua.
local M = { ACCESO = 10266, PIU = 10267, MENO = 10268, FOSFORO = 10269, SCAMBIA = 10270, GIU = 10271, PASSO = .1, MIN = .1, INIZIO = .5, CAMPO = 1.25 }      -- guadagno della manopola; CAMPO: quanto salgono gli oculari alzandosi (tangente), stima
function M.luminosita(k) return .06 + .94 * k ^ 2 end      -- dalla manopola alla luminosita' di DCS (0-1): curva nostra. In DCS, di notte in cabina, .2 e' leggibile, .5 gia' sbiancava gli schermi, .8 tutto: il 50% della manopola da' .30
M.LUCE = { [0] = .5, 1 }      -- argomento della luce degli oculari: verde, bianca
-- e = { posto() -> 0-3, corpi, disp(comando, valore) al dispositivo di DCS, par(nome, valore), ordina(nome, valore) alla DLL, dice(testo), tocca(gruppo) }
function M.nuovo(e)
	local o = { S = {}, gruppi = {}, azioni = {} }; local nv = e.corpi.nvg
	for i = 1, 2 do local s = { m = 0, g = 0, a = 0, k = M.INIZIO, f = 0 }; o.S[i] = s; o.gruppi[i] = { n = "NVG" .. i, t = s, fuori = "", svelto = false } end      -- m montato, g giu', a acceso, k guadagno, f fosforo (1 bianco). Un gruppo per posto: nelle altre cabine lo muove solo chi lo porta
	local function comando(f) return function(v) v = tonumber(v) or 0; if v <= .5 then return end; local i = (e.posto() or 0) + 1; local s = o.S[i]; if not s then return e.dice "NVG: PILOT AND COPILOT ONLY" end
		local t = f(s, v, i); if t then e.dice(t) end; if e.tocca then e.tocca("NVG" .. i) end end end
	local function montato(f) return comando(function(s, v, i) if s.m ~= 1 then return "NVG NOT FITTED - RADIO MENU: CHANGE HELMET-MOUNTED DEVICE" end; return f(s, v, i) end) end
	local function perc(s) return ("NVG GAIN %d%%"):format(math.floor(s.k * 100 + .5)) end
	local function guadagno(d) return montato(function(s) s.k = math.max(M.MIN, math.min(1, math.floor((s.k + d) * 10 + .5) / 10)); return perc(s) end) end
	o.azioni[M.ACCESO] = montato(function(s) if s.a == 1 and s.g == 1 then s.a, s.g = 0, 0; return "NVG OFF" end; s.a, s.g = 1, 1; return "NVG ON - " .. perc(s) end)      -- accende e abbassa; spegne e alza
	o.azioni[M.PIU], o.azioni[M.MENO] = guadagno(M.PASSO), guadagno(-M.PASSO)
	o.azioni[M.GIU] = montato(function(s) s.g = 1 - s.g; return s.g == 1 and "NVG DOWN" or "NVG UP" end)
	o.azioni[M.FOSFORO] = comando(function(s, v) v = math.floor(v + .5); if v == 1 then s.f = 1 - s.f else s.f = v == 3 and 1 or 0 end; return s.f == 1 and "NVG WHITE PHOSPHOR" or "NVG GREEN PHOSPHOR" end)      -- 1 cambia, 2 verde, 3 bianco (menu radio)
	o.azioni[M.SCAMBIA] = comando(function(s, v) v = math.floor(v + .5); local m = v == 1 and 1 - s.m or v == 2 and 1 or 0; if m == s.m then return m == 1 and "NVG ALREADY FITTED" or "VISOR ALREADY FITTED" end; s.m = m; s.g, s.a = 0, 0; return m == 1 and "FITTING NVG" or "FITTING VISOR" end)      -- 1 scambia, 2 visore notturno, 3 visiera (menu radio)
	local detti, conta, era = {}, 0, nil; local function par(n, v) if detti[n] ~= v then detti[n] = v; e.par(n, v) end end
	function o.acceso(i) local s = o.S[i]; return s ~= nil and s.m == 1 and s.a == 1 and e.corpi.davanti(i) >= .98 end
	function o.passo(dt)
		for i, s in ipairs(o.S) do nv.m[i], nv.giu[i] = s.m, s.g; nv.luce[i] = o.acceso(i) and M.LUCE[s.f] or 0 end
		local i = (e.posto() or 0) + 1; local s, si = o.S[i], o.acceso(i); local d = s and e.corpi.davanti(i) or 0
		conta = conta + dt; local chi = si and s.k or -1      -- al cambio, e ogni secondo: un comando generale di DCS non lo lascia nello stato sbagliato
		if chi ~= era or conta >= 1 then era, conta = chi, 0; if si then e.disp(3001, M.luminosita(s.k)) end; e.disp(3002, si and 1 or 0) end
		local b = si and s.f or 0; if detti.bianco ~= b then detti.bianco = b; e.ordina("NVG_BIANCO", b) end
		par("NVG_SU", (1 - d) * M.CAMPO); par("NVG_VELO", d > .02 and not si and 1 or 0)
	end
	return o
end
return M
