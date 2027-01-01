-- Guida da ILS e TACAN: scarti dal fascio e comandi per le barre del direttore di volo. Nessuna dipendenza da DCS.
-- Portata e aperture: valori normali degli impianti civili. La pendenza non e' nei dati di DCS: si assumono 3 gradi.
local R = {}
local PI, RAD, NM = math.pi, math.pi / 180, 1852
R.PENDENZA = 3 * RAD
-- loc, gs = { x, z, alt, dir }; dir = direzione del fascio in radianti, dal localizzatore verso chi arriva
function R.ils(N, S, loc, gs, bc)
	local g = { ok = false, gs_ok = false }
	if not loc then return g end
	local fuori = N.verso(bc and loc.dir + PI or loc.dir); local d = N.dist(S, loc)
	local a = N.gira(N.brg(loc, S) - fuori)                     -- angolo dal centro del fascio visto dall'antenna
	if d > 25 * NM or math.abs(a) > (d < 10 * NM and 35 or 10) * RAD then return g end
	g.ok, g.dtk, g.dist = true, N.verso(fuori + PI), d
	g.xtk = -d * math.sin(a)                                    -- >0 a destra della rotta, per chi arriva
	g.cdi = N.lim(a / (2.5 * RAD), -1, 1)                       -- ago verso il centro: >0 = il fascio e' a destra
	g.bank = N.a_rotta(S, N.cattura(S, g.dtk, g.xtk))      -- cattura a frenata (niente scavalco del fascio ne' oscillazione)
	if gs and not bc then
		local lungo = N.dist(S, gs) * math.cos(N.gira(N.brg(gs, S) - fuori)); local su = S.quota - (gs.alt or 0)
		if lungo > 300 and lungo < 15 * NM and math.abs(a) < 10 * RAD then
			local ang = math.atan2(su, lungo)
			if ang > 0.3 * R.PENDENZA and ang < 1.9 * R.PENDENZA then
				g.gs_ok = true; g.gsi = N.lim((R.PENDENZA - ang) / (0.7 * RAD), -1, 1)      -- >0 = il sentiero e' sopra
				local e = lungo * math.tan(R.PENDENZA) - su; g.gamma = N.lim(-R.PENDENZA + N.lim(e / (math.max(S.gs, 60) * 10), -4 * RAD, 4 * RAD), -7 * RAD, 2 * RAD)
			end
		end
	end
	return g
end
-- AILA: sentiero calcolato a bordo verso il punto di contatto t = { x, z, el piedi, crs radianti, gs gradi, faf miglia, hat piedi, n } (cdu_aila.lua). Gli aghi hanno la stessa scala dell'ILS:
-- laterale visto da un'antenna finta 2800 m oltre il contatto, verticale 0,7 gradi. Portate, intercettazione a 45 gradi e niente salita da sotto il sentiero: scelte nostre
R.ANTENNA, R.AILA_MAX, R.AILA_GS = 2800, 40 * NM, 25 * NM
function R.aila(N, S, t)
	local g = { ok = false, gs_ok = false, aila = true }; if not t then return g end
	local d = N.dist(S, t); local dx, dz = S.x - t.x, S.z - t.z
	local lungo, xtk = -(dx * math.cos(t.crs) + dz * math.sin(t.crs)), -dx * math.sin(t.crs) + dz * math.cos(t.crs)      -- lungo > 0 prima del contatto; xtk > 0 a destra della rotta
	g.nome = t.n; if d > R.AILA_MAX or lungo < -R.ANTENNA / 2 then return g end      -- dietro la pista non c'e' guida
	local a = math.atan2(xtk, lungo + R.ANTENNA)
	g.ok, g.dtk, g.dist, g.xtk, g.el, g.hat = true, t.crs, d, xtk, t.el * .3048, t.hat * .3048
	g.cdi = N.lim(-a / (2.5 * RAD), -1, 1)
	g.bank = N.a_rotta(S, N.cattura(S, t.crs, xtk))      -- cattura a frenata (niente scavalco del fascio ne' oscillazione)
	if lungo > 150 and lungo < R.AILA_GS and math.abs(a) < 35 * RAD then
		local p, su = t.gs * RAD, S.quota - g.el; local e = lungo * math.tan(p) - su      -- >0 = il sentiero e' sopra
		g.gs_ok, g.gsi = true, N.lim((p - math.atan2(su, lungo)) / (.7 * RAD), -1, 1)
		g.gamma = N.lim(-p + N.lim(e / (math.max(S.gs, 60) * 10), -4 * RAD, 4 * RAD), -p - 4 * RAD, 0)
	end
	return g
end
function R.tacan(N, S, p, crs)
	local g = { ok = false }; if not p then return g end
	local d = N.dist(S, p); if d > 200 * NM then return g end
	local xtk = -(S.x - p.x) * math.sin(crs) + (S.z - p.z) * math.cos(crs)
	g.ok, g.dtk, g.dist, g.xtk, g.brg = true, crs, d, xtk, N.brg(S, p)
	local a = math.atan2(xtk, math.max(d, 500)); g.cdi = N.lim(-a / (10 * RAD), -1, 1)
	g.bank = d < 1500 and N.a_rotta(S, crs) or N.a_rotta(S, N.cattura(S, crs, xtk))      -- sopra la stazione si tiene la rotta; prima cattura a frenata (niente scavalco/oscillazione)
	return g
end
return R
