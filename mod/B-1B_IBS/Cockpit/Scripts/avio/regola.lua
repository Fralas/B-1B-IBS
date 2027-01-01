-- Sei basculanti a ritorno su ognuno dei quattro schermi anteriori. Disposizione chiesta dall'utente: angoli alti BRT (sinistra) e CON (destra) = pagina superiore dello schermo,
-- angoli bassi BRT e CON = pagina inferiore, orizzontali in cima GAIN (sinistra, tutto lo schermo) e SYM (destra, sola simbologia). Sul vero si leggono solo il primo BRT e GAIN.
-- 1 = aspetto normale, passo .1; tenuto premuto continua. SYM e il CON basso si fermano a 1: sotto ci sono solo segni, gia' al massimo.
local R = {}
R.PASSO, R.MINIMO, R.MINIMO_LUCE, R.ATTESA, R.RITMO = .1, .1, .08, .5, .15      -- MINIMO_LUCE: con tutto al minimo i segni restano visibili; secondi prima della ripetizione e fra un passo e l'altro
R.MASSIMO = { GAIN = 1.3, SYM = 1, BRT_S = 1.3, CON_S = 1.3, BRT_I = 1.3, CON_I = 1 }
R.SCHERMI = { { "L_PFD", 828, 940 }, { "L_TSD", 860, 942 }, { "R_PFD", 892, 944 }, { "R_TSD", 924, 946 } }      -- primo argomento degli angoli (alto sinistra, alto destra, basso sinistra, basso destra) e degli orizzontali
R.ANGOLI, R.ORIZZONTALI = { "BRT_S", "CON_S", "BRT_I", "CON_I" }, { "GAIN", "SYM" }
local function lim(x, a, b) return math.max(a, math.min(b, x)) end

-- z = livelli -> parametri di una pagina (S o I). LUM = opacita' di segni (S) e fondi (F), GUA = copia sommata dei fondi, VEL = velo grigio, ALZ = luce sommata su tutta la pagina, BUI = velo nero sul rilievo dal vivo
function R.calcola(z, p)
	local b, c = z.GAIN * z["BRT_" .. p], z["CON_" .. p]; local f = b * (c < 1 and 1 - (1 - c) * .35 or c); local r = {}
	r["LUM_" .. p .. "S"], r["LUM_" .. p .. "F"] = lim(f * z.SYM, R.MINIMO_LUCE, 1), lim(f, R.MINIMO_LUCE, 1)
	r["GUA_" .. p], r["VEL_" .. p] = lim((f - 1) * 2, 0, 1), .30 * math.min(1, b) * math.max(0, 1 - c)
	r["ALZ_" .. p], r["BUI_" .. p] = math.max(0, z["BRT_" .. p] - 1) * .5, 1 - r["LUM_" .. p .. "F"]; return r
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
