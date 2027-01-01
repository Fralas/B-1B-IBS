-- Finestrella SLATS, freccetta gialla di WING SWEEP e lampada rossa nel pomello del carrello (blender/cabina_indicatori.py).
-- Chiesti dall'utente il 28/12/2026. Ritardi e "senza corrente = strisce, freccetta ferma" sono scelte nostre: nessuna fonte li descrive.
local STRISCE, SU, GIU = 0, .5, 1
return function(e)      -- e.fm, e.est (argomenti del modello esterno), e.metti, e.v (posizione di un comando), e.stato() = corrente, dim, prova_altre
	local p = { fermo = 0, flap = nil, cmd = nil, rotto = false, bloccato = false }
	function p.slat(dt)
		local x, fl, giu = e.fm "SLAT", e.fm "FLAP", e.fm "FLAP_CMD" > 0
		p.fermo = p.flap and math.abs(fl - p.flap) < 1e-6 and p.fermo + dt or 0; p.flap = fl
		if e.stato().corrente == false or e.v(517) < -.5 then return STRISCE end      -- FLAP/SLAT spento
		if x > .02 and x < .98 then return STRISCE end
		if x >= .98 then      -- richiamati, gli slat aspettano fuori che rientrino i flap: se i flap si muovono il sistema lavora, altrimenti e' in avaria
			return (giu or p.fermo < 1.5 and fl > .001) and GIU or STRISCE
		end
		return giu and STRISCE or SU      -- giu' comandato e slat ancora su: partono subito, altrimenti sono bloccati
	end
	function p.carrello()      -- 1 = in movimento, o non dove dice la leva, o gamba rotta
		local giu, a, b = e.fm "CARRELLO_CMD" > .5, 1, 0
		for _, i in ipairs { 0, 3, 5 } do local x = e.est(i); a, b = math.min(a, x), math.max(b, x) end
		local pos = e.fm "CARRELLO"      -- posizione per l'interezza delle gambe: scende se una si rompe
		if giu then if pos > .98 then p.bloccato, p.rotto = true, false elseif p.bloccato then p.rotto = true end else p.bloccato = false end
		if giu then return (a < .98 or pos < .98) and 1 or 0 end
		return (b > .02 or p.rotto) and 1 or 0
	end
	function p.passo(dt)
		if e.fm "ATTIVO" < .5 then return end
		local q = e.stato(); e.metti("SLATS", p.slat(dt))
		local c = e.fm "FRECCIA_CMD"; if c >= 15 and (q.corrente ~= false or not p.cmd) then p.cmd = c end      -- senza corrente la freccetta resta dov'era
		if p.cmd then e.metti("WING_SWEEP_CMD", math.min(67.5, p.cmd)) end
		e.metti("LDG_GR_LEVA_LUCE", q.corrente == false and 0 or p.carrello() == 1 and (q.dim and .35 or 1) or q.prova_altre or 0)
	end
	return p
end
