-- Sei basculanti a ritorno su ognuno dei quattro schermi anteriori. Disposizione chiesta dall'utente: angoli alti BRT (sinistra) e CON (destra) = pagina superiore dello schermo,
-- angoli bassi BRT e CON = pagina inferiore, orizzontali in cima GAIN (sinistra, tutto lo schermo) e SYM (destra, sola simbologia). Sul vero si leggono solo il primo BRT e GAIN.
-- 1 = aspetto normale, passo .1; tenuto premuto continua. SYM e il CON basso si fermano a 1: sotto ci sono solo segni, gia' al massimo.
local R = {}
R.PASSO, R.MINIMO, R.ATTESA, R.RITMO = .1, .1, .4, .1      -- secondi prima della ripetizione e fra un passo e l'altro: dal normale al minimo in poco piu' di un secondo
R.GAMMA, R.VELO, R.MINIMO_LUCE, R.MINIMO_SEGNI = 2.2, .45, .012, .03      -- MINIMO_LUCE: con tutto al minimo i segni restano appena visibili, anche di notte
R.MASSIMO = { GAIN = 1.3, SYM = 1, BRT_S = 1.3, CON_S = 1.3, BRT_I = 1.3, CON_I = 1 }
R.SCHERMI = { { "L_PFD", 828, 940 }, { "L_TSD", 860, 942 }, { "R_PFD", 892, 944 }, { "R_TSD", 924, 946 } }      -- primo argomento degli angoli (alto sinistra, alto destra, basso sinistra, basso destra) e degli orizzontali
R.ANGOLI, R.ORIZZONTALI = { "BRT_S", "CON_S", "BRT_I", "CON_I" }, { "GAIN", "SYM" }
local function lim(x, a, b) return math.max(a, math.min(b, x)) end

-- DCS somma le luci in modo lineare, l'occhio no: un livello x vale x^2.2 di luce, cosi' ogni scatto si vede uguale agli altri (prima i primi scatti non si notavano e gli ultimi erano salti).
-- z = livelli -> parametri di una pagina (S o I). LUM = opacita' di segni (S) e fondi (F), GUA = copia sommata dei fondi, VEL = velo grigio, ALZ = luce sommata su tutta la pagina, BUI = velo nero sul rilievo dal vivo, NER = velo nero sopra tutta la pagina
-- BRT e GAIN: velo nero, quindi tutto scende insieme e niente diventa trasparente. CON sotto 1: i neri salgono e i bianchi scendono verso il grigio; sopra 1: i fondi scendono e i segni restano pieni.
function R.calcola(z, p)
	local b, c = z.GAIN * z["BRT_" .. p], z["CON_" .. p]; local r = {}
	local segni, fondi = math.max(R.MINIMO_SEGNI, z.SYM ^ R.GAMMA), c > 1 and (2 - c) ^ R.GAMMA or 1
	r["LUM_" .. p .. "S"], r["LUM_" .. p .. "F"], r["BUI_" .. p] = segni, fondi, 1 - fondi
	r["GUA_" .. p], r["ALZ_" .. p] = lim(b ^ R.GAMMA - 1, 0, 1) * fondi, math.max(0, z["BRT_" .. p] - 1) * .25
	r["VEL_" .. p], r["NER_" .. p] = R.VELO * math.max(0, 1 - c), 1 - lim(b ^ R.GAMMA, math.min(1, R.MINIMO_LUCE / segni), 1); return r
end

function R.collega(X, D)
	local r = { F = {}, z = {} }; local tenuti = {}
	for _, q in ipairs(R.SCHERMI) do
		local z = { GAIN = 1, SYM = 1, BRT_S = 1, CON_S = 1, BRT_I = 1, CON_I = 1 }; r.z[q[1]] = z
		local function scrivi(subito) for _, p in ipairs { "S", "I" } do for k, v in pairs(R.calcola(z, p)) do local n = k:sub(1, 4) .. q[1] .. "_" .. k:sub(5); X.lum[n] = v; if subito then D(n, v) end end end end
		scrivi(false)      -- all'avvio li manda X.avvia, dopo un'interruzione di corrente avionica.lua
		local function comando(a, k)
			local function muovi(d) z[k] = lim(math.floor((z[k] + d * R.PASSO) * 10 + .5) / 10, R.MINIMO, R.MASSIMO[k]); scrivi(true) end
			r.F[a] = function(v) if v == 0 or X.spento or X.pfr and not X.pfr.accesa("LUM_" .. q[1]) then tenuti[a] = nil; return end; local d = v > 0 and 1 or -1; muovi(d); tenuti[a] = { t = R.ATTESA, d = d, muovi = muovi } end
		end
		for i, k in ipairs(R.ANGOLI) do comando(q[2] + i - 1, k) end; for i, k in ipairs(R.ORIZZONTALI) do comando(q[3] + i - 1, k) end
	end
	function r.passo(dt) for a, t in pairs(tenuti) do if X.spento then tenuti[a] = nil else t.t = t.t - dt; if t.t <= 0 then t.t = t.t + R.RITMO; t.muovi(t.d) end end end end
	return r
end
return R
