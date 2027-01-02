-- Personalizzazione dell'equipaggio: volto, baffi e barba, casco, visiera, occhiali, tuta, guanti, toppe, sciarpa, orologio di ognuno dei quattro posti. Richiesta dell'utente, 31/12/2026: funzione nostra, non esiste nell'aereo vero.
-- Si apre col tasto (COMANDO in aspetto_dati.lua) da qualunque posto. Le scelte muovono gli argomenti BASE + 12 (posto - 1) + voce del modello, valore = indice / PASSO (blender/cabina_aspetto.py), e si salvano in Saved Games\DCS\B1B_CREW_LOOK.txt.
-- Il mouse lo legge fm/mouse.h, come per la lavagna. Nelle altre cabine (collegamento.lua) ogni posto e' un gruppo LOOK1-4; chi entra tiene il proprio aspetto per il posto che occupa.
-- Solo logica (niente DCS): banco mod/prove/collaudo_aspetto.lua. Misure in mezze altezze di schermo, dal centro del pannello; immagini, punti e nomi da aspetto_img.lua (I), che scrive strumenti/aspetto_ui_tex.py.
local M = { FILE = "B1B_CREW_LOOK.txt", POSTI = { "PILOT", "COPILOT", "DSO", "OSO" }, NG = 4 }
-- Vista intera: personaggio al centro, un punto e una linea per oggetto, nomi ai lati. Clic su nome, punto od oggetto: primo piano, con due frecce per scorrere. Richiesta dell'utente (31/12/2026): moderno, minimale, senza elenco.
M.ALTO, M.TP = .90, .36                 -- schede dei posti: altezza, passo
M.XCH, M.XTO = 1.58, -1.52              -- chiudi (X), torna
M.BY_, M.BOT = -.90, { { "RANDOM", -.44 }, { "COPY", 0 }, { "RESET", .44 } }
M.FR, M.FRY = 1.00, .05                 -- frecce del primo piano
M.NY = { titolo = -.735, nome = -.815, pagina = -.90 }; M.PP = .034      -- scritte del primo piano; passo dei puntini
M.SY, M.SX = .775, .13                  -- MALE, FEMALE
M.T1, M.T2 = .13, .20                   -- cambio di vista: secondi per sparire e per arrivare
function M.scala(asp) return math.min(1, (asp - .04) / 1.72) end
-- D = aspetto_dati.lua; e = { metti(arg, valore), par(nome, valore), mouse(), aspetto, posto() -> 0-3, copri(si), tocca(gruppo), ospite() -> collegato alla cabina di un altro, leggi() -> testo salvato, scrivi(testo), caso(n) -> 1..n, ora() -> secondi, visiera(i) -> 0 alzata, 1 abbassata, prima() = chiude gli altri pannelli }
function M.nuovo(D, e, I)
	local o = { gruppi = {}, S = {}, azioni = {}, sel = 1, fuoco = 0, vista = 1, e = e }; local V = D.VOCI; local iv = {}; for i, v in ipairs(V) do iv[v.k] = i end
	local k = M.scala(e.aspetto); o.k = k
	M.NV = 0; for n = 0, #V[iv.volto] - 1 do if not D.DONNE[n] then M.NV = M.NV + 1 end end; o.iv = iv; local ora = e.ora or os.clock
	local detti = {}; local function par(n, v) if detti[n] ~= v then detti[n] = v; e.par(n, v) end end
	local function donna(s) return D.DONNE[s.volto] or false end; o.donna = donna
	-- c'e' qualcosa da scegliere? petto: sotto il giubbotto salvagente di COPILOTA e DSO non si vede; baffi solo sui volti maschili
	local function vale(i, q) if q == "petto" then return not D.SENZA_PETTO[i - 1] end; if q == "barba" then return not donna(o.S[i]) end; return true end; o.vale = vale
	local giu = {}      -- visiera abbassata: gli occhiali spariscono, la lente li attraverserebbe. Col visore notturno montato la visiera non c'e': argomento a 1, fuori da tutte le varianti
	local function effetto(i, q) if q == "visiera" and e.montato and e.montato(i) then return D.PASSO end; return vale(i, q) and not (q == "occhiali" and giu[i]) and o.S[i][q] or 0 end
	local function inizio(i) local s = {}; for _, v in ipairs(V) do s[v.k] = (D.INIZIO[i] or {})[v.k] or 0 end; return s end
	local function scrivi(s) local r = {}; for j, v in ipairs(V) do r[j] = s[v.k] end; return table.concat(r, ".") end      -- per le altre cabine: indici in fila
	local function leggi(t, i) local s, j = inizio(i), 0; for n in (t or ""):gmatch "%d+" do j = j + 1; n = tonumber(n); if V[j] and n < #V[j] then s[V[j].k] = n end end; return s end
	o.scrivi, o.leggi = scrivi, leggi
	-- file: nomi e non numeri, cosi' le scelte restano giuste se il catalogo cambia. "PILOT FACE=HAYES"
	function o.testo() local r = { "B-1B CREW LOOK - written by the crew customization menu. Delete this file to go back to the default crew." }
		for i, p in ipairs(M.POSTI) do for _, v in ipairs(V) do r[#r + 1] = ("%s %s=%s"):format(p, v.t, v[(o.mie[i][v.k] or 0) + 1]) end end; return table.concat(r, "\n") .. "\n" end
	function o.carica(t) for i, p in ipairs(M.POSTI) do local s = inizio(i); for q, n, x in (t or ""):gmatch "(%u+) ([%u ]+)=([^\r\n]+)" do if q == p then for _, v in ipairs(V) do if v.t == n then for j = 1, #v do if v[j] == x then s[v.k] = j - 1 end end end end end end; o.S[i] = s end end
	-- modello
	local function applica(i) for j, v in ipairs(V) do e.metti(D.BASE + 12 * (i - 1) + j - 1, effetto(i, v.k) / D.PASSO) end end; o.applica = applica
	local function mostra()
		local i, s = o.sel, o.S[o.sel]; par("LK_POSTO", i); par("LK_sesso", donna(s) and 1 or 0)
		for _, v in ipairs(V) do local si = vale(i, v.k); par("LK_" .. v.k, si and s[v.k] or 0); par("LK_N_" .. v.k, si and s[v.k] or -1) end      -- N: nome scritto; -1 = la voce non c'e' (niente nome, niente punto)
		local f = V[o.fuoco]; par("LK_VISTA", o.vista); par("LK_FUO", o.fuoco); par("LK_CALOTTA", f and f.k == "casco" and 0 or 1)      -- scegliendo il casco la foto toglie la visiera, che coprirebbe la livrea
		local n, x = 0, 0; if f then n = f.k == "volto" and M.NV or #f; x = s[f.k]; if f.k == "volto" then x = 0; for g = 0, s.volto - 1 do if (D.DONNE[g] or false) == donna(s) then x = x + 1 end end end end; par("LK_PN", n); par("LK_PX", (x - (n - 1) / 2) * M.PP)
	end
	local function salva() if o.sporco and e.scrivi then o.sporco = false; e.scrivi(o.testo()) end end
	local function cambiato(i) o.mie[i] = o.leggi(scrivi(o.S[i]), i); o.gruppi[i].t.s = scrivi(o.S[i]); applica(i); mostra(); o.sporco = true; if e.tocca then e.tocca(o.gruppi[i].n) end end
	function o.visiera(i) return effetto(i, "visiera") end      -- tinta davanti agli occhi: pag_visiera.lua
	-- scelta: voce j, verso d (+1, -1). Il volto gira solo fra quelli dello stesso sesso
	function o.scegli(j, d)
		local q, i = V[j].k, o.sel; local s = o.S[i]; if not vale(i, q) then return end
		local n = #V[j]; local x = s[q]; repeat x = (x + d) % n until q ~= "volto" or (D.DONNE[x] or false) == donna(s); s[q] = x; cambiato(i)
	end
	function o.sesso(f) local s = o.S[o.sel]; if donna(s) == f then return end; for n = 0, #V[iv.volto] - 1 do if (D.DONNE[n] or false) == f then s.volto = n; break end end; cambiato(o.sel) end
	-- primo piano della voce j (0 = vista intera). La foto scivola verso il punto scelto e svanisce, la nuova arriva dalla stessa parte
	function o.guarda(j)
		if j == o.fuoco or o.cambio then return end; if j > 0 and not vale(o.sel, V[j].k) then return end
		local a = I.viste[o.vista]; local v = j > 0 and I.vista_di[V[j].k] or 1; local p = j > 0 and a.punti[V[j].k] or { 0, 0 }; local dx, dy = p[1] - a.foto[3], p[2] - a.foto[4]
		if v == o.vista then o.fuoco = j; return mostra() end; o.cambio = { t = ora(), v = v, j = j, dx = dx, dy = dy }; par("LK_FUO", -1)
	end
	local function anima()
		local c = o.cambio; if not c then return end; local t = ora() - c.t; local function dolce(x) x = math.max(0, math.min(1, x)); return x * x * (3 - 2 * x) end
		if t < M.T1 then local k_ = dolce(t / M.T1); par("LK_VELO", k_); par("LK_DX", -.22 * c.dx * k_); par("LK_DY", -.22 * c.dy * k_); return end
		if not c.fatto then c.fatto = true; o.vista, o.fuoco = c.v, c.j; mostra() end
		local k_ = 1 - dolce((t - M.T1) / M.T2); par("LK_VELO", k_); par("LK_DX", .10 * c.dx * k_); par("LK_DY", .10 * c.dy * k_); if t >= M.T1 + M.T2 then o.cambio = nil end
	end
	local caso = e.caso or math.random
	o.fai = {
		RANDOM = function() local s = o.S[o.sel]; for _, v in ipairs(V) do local x = caso(#v) - 1; if (v.k == "sciarpa" or v.k == "occhiali" or v.k == "petto") and caso(2) == 1 then x = 0 end; s[v.k] = x end; cambiato(o.sel) end,
		COPY = function() local da = o.S[o.sel]; for i = 1, 4 do if i ~= o.sel then for _, v in ipairs(V) do if v.k ~= "volto" and v.k ~= "barba" then o.S[i][v.k] = da[v.k] end end; cambiato(i) end end end,      -- divisa uguale per tutti; ognuno tiene il suo volto
		RESET = function() o.S[o.sel] = inizio(o.sel); cambiato(o.sel) end,
		CLOSE = function() o.chiudi() end }
	function o.scheda(i) if o.cambio then return end; o.sel = i; if o.fuoco > 0 and not vale(i, V[o.fuoco].k) then o.guarda(0) end; mostra() end
	-- pannello
	local coperto = false; local function copri(si) if si ~= coperto then coperto = si; if e.copri then e.copri(si) end end end
	function o.apri() if o.aperto then return end; if e.prima then e.prima() end; o.aperto = true; o.posto = e.posto() or 0; o.sel = o.posto + 1; o.giu = true; if not M.POSTI[o.sel] then o.sel = 1 end; o.fuoco, o.vista, o.cambio = 0, 1, nil; par("LK_VELO", 0); par("LK_DX", 0); par("LK_DY", 0); mostra(); par("LK_SU", 0); par("LK_ON", 1) end
	function o.chiudi() if not o.aperto then return end; o.aperto = false; par("LK_ON", 0); copri(false); salva() end
	-- che cosa c'e' sotto il mouse: { azione, valore } e numero da illuminare: 1-4 posti, 5 chiudi, 6 torna, 7-9 bottoni, 10-11 frecce, 12-13 sesso, 20 + voce
	local function vicino(x, y, a, b, rx, ry) return math.abs(x - a) <= rx and math.abs(y - b) <= ry end
	function o.sotto(x, y)
		for i = 1, 4 do if vicino(x, y, (i - 2.5) * M.TP, M.ALTO, M.TP / 2 - .01, .06) then return { "posto", i }, i end end
		if vicino(x, y, M.XCH, M.ALTO, .08, .08) then return { "fai", "CLOSE" }, 5 end
		local a = I.viste[o.vista]
		if o.fuoco > 0 then
			if vicino(x, y, M.XTO, M.ALTO, .16, .07) then return { "guarda", 0 }, 6 end
			for i, d in ipairs { -1, 1 } do if vicino(x, y, d * M.FR, M.FRY, .17, .32) then return { "gira", d }, 9 + i end end
			if V[o.fuoco].k == "volto" then for i, d in ipairs { -1, 1 } do if vicino(x, y, d * M.SX, M.SY, .12, .05) then return { "sesso", d > 0 }, 11 + i end end end
			local m, r = nil, .05; for j, v in ipairs(V) do local p = a.punti[v.k]; if p and j ~= o.fuoco and vale(o.sel, v.k) then local d = math.sqrt((x - p[1]) ^ 2 + (y - p[2]) ^ 2); if d < r then m, r = j, d end end end; if m then return { "guarda", m }, 20 + m end
			return
		end
		for i, b in ipairs(M.BOT) do if vicino(x, y, b[2], M.BY_, .20, .055) then return { "fai", b[1] }, 6 + i end end
		for j, v in ipairs(V) do local n = I.nomi[v.k]; if vale(o.sel, v.k) then
			if n[1] * x >= I.XN - .03 and n[1] * x <= I.XN + .56 and math.abs(y - n[2]) <= .085 then return { "guarda", j }, 20 + j end; local p = a.punti[v.k]; if (x - p[1]) ^ 2 + (y - p[2]) ^ 2 < .035 ^ 2 then return { "guarda", j }, 20 + j end end end
		local f, G = a.foto, I.griglia; local c, r = math.floor((x - f[3]) / f[1] * #G[1] + #G[1] / 2) + 1, math.floor((f[4] - y) / f[2] * #G + #G / 2) + 1; local l = G[r]; if not l or c < 1 or c > #l then return end
		local j = l:byte(c) - 96; if j < 1 then return end; if not vale(o.sel, V[j].k) then j = V[j].k == "barba" and iv.volto or iv.tuta end; return { "guarda", j }, 20 + j
	end
	local FA = { posto = function(v) o.scheda(v) end, fai = function(v) o.fai[v]() end, guarda = function(v) o.guarda(v) end, gira = function(v) o.scegli(o.fuoco, v) end, sesso = function(v) o.sesso(v) end }
	function o.passo()
		if e.visiera then for i = 1, 4 do local g = e.visiera(i) > .3; if g ~= (giu[i] or false) then giu[i] = g; applica(i) end end end
		for i = 1, 4 do applica(i) end      -- sempre, anche se non cambia niente: DCS prolunga l'ultimo movimento di un argomento finche' non viene riscritto (come in mano.lua). Visto in DCS il 31/12/2026: caschi e baffi scivolavano alla variante dopo
		if not o.aperto then return end; if (e.posto() or 0) ~= o.posto then return o.chiudi() end
		local x, y, giu, w, h, vista = e.mouse(); if vista then return o.chiudi() end      -- F2-F12: viste esterne
		anima(); if not x then copri(false); par("LK_SU", 0); o.giu = true; return end; copri(true)      -- il menu' occupa tutto lo schermo
		local a = w / h; local q, n; if not o.cambio then q, n = o.sotto((2 * x - 1) * a / k, (1 - 2 * y) / k) end; par("LK_SU", n or 0); local premuto = giu and not o.giu; o.giu = giu; if premuto and q then FA[q[1]](q[2]) end
	end
	-- partenza e collegamento
	o.carica(e.leggi and e.leggi()); o.mie = {}; for i = 1, 4 do o.mie[i] = leggi(scrivi(o.S[i]), i) end
	for i = 1, 4 do local g = { n = "LOOK" .. i, t = { s = scrivi(o.S[i]) }, fuori = "", svelto = false }; o.gruppi[i] = g
		g.dopo = function()
			if e.ospite and e.ospite() and i == (e.posto() or 0) + 1 and not o.presentato then o.presentato = true; o.S[i] = leggi(scrivi(o.mie[i]), i); g.t.s = scrivi(o.S[i]); applica(i); if o.aperto then mostra() end; if e.tocca then e.tocca(g.n) end; return end      -- appena entrato: al mio posto resta il mio aspetto
			o.S[i] = leggi(g.t.s, i); applica(i); if o.aperto then mostra() end end end
	o.azioni[D.COMANDO] = function(v) if v > .5 then if o.aperto then o.chiudi() else o.apri() end end end
	function o.avvia() detti = {}; for i = 1, 4 do applica(i) end; par("LK_ON", 0); par("LK_SU", 0); par("LK_VELO", 0); par("LK_DX", 0); par("LK_DY", 0); mostra() end
	return o
end
return M
