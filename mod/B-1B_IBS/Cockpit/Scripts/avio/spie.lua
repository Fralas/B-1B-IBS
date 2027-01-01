-- Pannelli di spie dei posti posteriori (foto 12189267143): otto per l'OSO e otto per il DSO, accese solo da condizioni vere della simulazione.
-- Le scritte sono quelle del pannello; quando si accendono non e' pubblicato: il significato qui sotto e' una stima dal nome, tranne dove il nome basta (trasmissione, portelli, laser). Le spie senza dati veri dietro restano spente e rispondono solo alla prova.
local M = {}
M.OSO = { "RDR_XMIT", "BAY_DOOR_UNLOCK", "LASER_ARMED", "WPN_UNSAFE", "NAV_DEGRADE", "MASTER_CITS", "WPN_RELEASE", "LINK_MESSAGE" }      -- argomenti 1310-1317
M.DSO = { "ECM_FAULT", "EXP_LOW", "RFS_DEGRADE", "ABANDON_AIRCRAFT", "MSL_LAUNCH", "MASTER_CITS", "PREP_TO_EJECT", "DECOY_DEPLOYED" }      -- 1318-1325
M.ATTENUATA, M.LINK = .35, 8      -- luce con ANNUNCIATOR DIM; secondi di LINK MESSAGE per ogni traccia nuova
-- c = { corrente, prova_oso, prova_dso, brt_oso, brt_dso, e le condizioni col nome della spia }
function M.calcola(c)
	local r = {}; for p, l in pairs { OSO = M.OSO, DSO = M.DSO } do local k = p:lower(); for _, n in ipairs(l) do
		r[p .. "_" .. n] = not c.corrente and 0 or c["prova_" .. k] and 1 or c[n] and (c["brt_" .. k] and 1 or M.ATTENUATA) or 0 end end; return r
end
function M.collega(e, X, amb)
	local s = { t_link = 0, viste = {} }; local P, R, pst = X.oso.pod, X.oso.radar, X.posto
	function s.condizioni(corrente)
		local v = pst.v; local c = { corrente = corrente, prova_oso = v(1413) > .5, prova_dso = v(1407) > .5, brt_oso = v(1414) > .5, brt_dso = v(1408) > .5 }
		c.RDR_XMIT = R.on and not R.muto
		for _, a in ipairs(amb.portelli) do if e.est(a) > .01 then c.BAY_DOOR_UNLOCK = true end end
		c.LASER_ARMED = P.pronto and P.arm or false
		c.NAV_DEGRADE = pst.errore() > .3 or not pst.proc.GNAV or not (pst.ins["INS 1"].err or pst.ins["INS 2"].err)      -- posizione stimata peggio di 0,3 miglia, processore di navigazione spento o nessuna INS allineata (stima)
		c.MASTER_CITS = pst.proc.CITS and #X.tab.guasti > 0 or false      -- gli stessi guasti della scheda FAULTS del tablet
		c.LINK_MESSAGE = s.t_link > 0
		for _, q in ipairs(amb.emettitori()) do if q.stato >= 3 then c.MSL_LAUNCH = true end end
		local q = X.dso; if q then
			c.EXP_LOW = q.basso()
			c.DECOY_DEPLOYED = q.esca.stato ~= "STOWED"
		end
		local mi = X.minori; if mi then c.PREP_TO_EJECT = mi.prep(); c.RFS_DEGRADE = not mi.rfs(); c.ECM_FAULT = mi.ecm_guasto()
			if not mi.tws() then c.MSL_LAUNCH = nil end; if not c.MSL_LAUNCH then mi.zitto = nil elseif mi.zitto then c.MSL_LAUNCH = nil end end      -- ALARM RESET vale fino alla fine di quell'allarme
		if X.sgancio then c.WPN_UNSAFE, c.WPN_RELEASE = X.sgancio.armato(), X.sgancio.t_luce > 0 end
		return c
	end
	function s.passo(dt)
		s.t_link = math.max(0, s.t_link - dt); local ora = {}
		for _, t in ipairs(amb.tracce()) do ora[t.id] = true; if not s.viste[t.id] then s.t_link = M.LINK end end; s.viste = ora
	end
	function s.stato(corrente) return M.calcola(s.condizioni(corrente)) end
	return s
end
return M
