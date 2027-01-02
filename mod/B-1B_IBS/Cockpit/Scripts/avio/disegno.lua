-- Elementi grafici comuni agli schermi. Misure in pollici dal centro dello schermo; parametri con prefisso B1B_AV_.
dofile(LockOn_Options.common_script_path .. "elements_defs.lua")
SetScale(METERS)
U, LIV = 0.0254, 5
local COL = { bianco = { 238, 243, 240 }, verde = { 70, 255, 105 }, ciano = { 70, 225, 255 }, magenta = { 255, 95, 255 }, giallo = { 255, 228, 50 }, rosso = { 255, 60, 50 }, blu = { 16, 84, 220 }, marrone = { 92, 54, 38 }, nero = { 2, 4, 5 },
	grigio = { 120, 130, 134 }, viola = { 96, 52, 150 }, mare = { 6, 16, 34 }, terra = { 128, 126, 84 }, arancio = { 255, 150, 40 }, scuro = { 14, 24, 30 }, scafo = { 38, 43, 46 }, pienoverde = { 26, 92, 52 }, pienociano = { 16, 84, 128 }, pienogiallo = { 118, 78, 0 }, verdino = { 60, 150, 90 }, fosforo = { 96, 255, 60 }, pieno = { 255, 255, 255 }, giorno = { 172, 170, 162 }, penombra = { 108, 106, 98 }, carta = { 232, 228, 205 }, p_nero = { 22, 24, 28 }, p_rosso = { 196, 26, 26 }, p_blu = { 24, 58, 156 }, p_verde = { 22, 122, 52 }, scelta = { 255, 194, 61 } }
for _, n in ipairs { "nero", "rosso", "blu", "bianco", "p_nero", "p_rosso", "p_blu", "p_verde" } do local q = COL[n]; local s = {}; for i = 1, 3 do s[i] = 255 * (q[i] / 255) ^ (1 / 2.2) end; COL["s_" .. n] = s end      -- inchiostri della lavagna fissa sullo schermo: li' DCS non converte i colori (visto in DCS: uscivano piu' scuri), quindi si annulla la conversione della riga sotto
for _, q in pairs(COL) do for i = 1, 3 do q[i] = math.floor(255 * (q[i] / 255) ^ 2.2 + .5) end end      -- DCS lavora in spazio lineare
-- Texture nostre (strumenti/schermi_tex.py): carattere a tratto 128x256 per lettera con una cella vuota fra l'una e l'altra (altrimenti da lontano si vedono i bordi vicini), linea dal bordo morbido, macchia per il rilievo, riflessi
local IMG = LockOn_Options.script_path .. "avio/scr_"
local mat, fnt = {}, {}
local NERI, FONDI = { nero = true, blu = true, marrone = true, mare = true, terra = true, viola = true, scuro = true }, {}; local BUIO = {}      -- colori dei fondi pieni: il basculante SYM non li tocca
function M_(c, a, img) local k = c .. (a or 255) .. (img or ""); if not mat[k] then local q = COL[c]; mat[k] = MakeMaterial(img and IMG .. img .. ".dds" or nil, { q[1], q[2], q[3], a or 255 }); if NERI[c] then FONDI[mat[k] or 0] = true end; if c == "nero" then BUIO[mat[k] or 0] = true end end; return mat[k] end
local LET = {}; for i = 1, 192 do LET[i] = { i % 2 == 1 and 32 + (i - 1) / 2 or 0, 128, 256 } end; LET[189] = { 126, 1, 256 }      -- la tilde non ha larghezza: serve solo a tenere come testo le cifre
function F_(c, alone) local k = c .. (alone or ""); if not fnt[k] then local q = COL[c]; fnt[k] = MakeFont({ texture = IMG .. (alone or "font") .. ".dds", size = { 16, 16 }, resolution = { 2048, 4096 }, default = { 128, 256 }, chars = LET }, { q[1], q[2], q[3], 255 }) end; return fnt[k] end
function FOGLIO(c, f) local k = c .. f; if not mat[k] then local q = COL[c]; mat[k] = MakeMaterial(LockOn_Options.script_path .. "avio/mappe/" .. f .. ".dds", { q[1], q[2], q[3], 255 }) end; return mat[k] end      -- foglio di mappa (mappe.lua)
-- Condizioni e movimenti: o.se = {{param, da, a}}, o.x/o.y = param spostamento (gx, gy pollici per unita'), o.rot = param (gr guadagno), o.op = param opacita'
local function agg(e, o, liv)
	e.name = o.nome or create_guid_string(); e.parent_element = o.p
	e.level, e.h_clip_relation = liv or o.liv or LIV, o.taglio or h_clip_relations.COMPARE; e.use_mipfilter = true
	local P, C = {}, {}
	local function par(n) for i, q in ipairs(P) do if q == "B1B_AV_" .. n then return i - 1 end end; P[#P + 1] = "B1B_AV_" .. n; return #P - 1 end
	-- SCHERMI SPENTI DOVE NON SI VEDONO (VR): DCS mette gli elementi di tutti gli schermi, per tutti gli occhi, in un blocco da 2 MB (10.082 elementi) e oltre si chiude: crash del 01/01/2027 in VR.
	-- GRUPPO = 0 cabina davanti, 1 posti dietro (pag_*.lua, da genera_mod.py); VISTA = 0, 1 o .5 = tutti (avionica.lua). Basta sugli elementi senza genitore: i figli li seguono
	if GRUPPO and not o.p then C[#C + 1] = { "parameter_in_range", par "VISTA", GRUPPO - .75, GRUPPO + .75 } end
	for _, c in ipairs(o.se or {}) do C[#C + 1] = { "parameter_in_range", par(c[1]), c[2], c[3] } end
	if o.testo then C[#C + 1] = { "text_using_parameter", par(o.testo), 0 } end
	-- luminosita' dello schermo. Schermi anteriori (avio/regola.lua): ZONA = pagina superiore "S" o inferiore "I", poi S = simbologia o F = fondi pieni e immagini
	local op = o.op or LUMINOSITA and not o.buio and not o.invisibile and o.nome ~= "fondo" and (ZONA and LUMINOSITA .. "_" .. ZONA .. (o.fondo and "F" or "S") or LUMINOSITA)
	if op then C[#C + 1] = { "opacity_using_parameter", par(op) } end
	if o.x then C[#C + 1] = { "move_left_right_using_parameter", par(o.x), (o.gx or 1) * U } end
	if o.y then C[#C + 1] = { "move_up_down_using_parameter", par(o.y), (o.gy or 1) * U } end
	if o.rot then C[#C + 1] = { "rotate_using_parameter", par(o.rot), o.gr or 1 } end
	if o.punti then for i, q in ipairs(o.punti) do C[#C + 1] = { "line_object_set_point_using_parameters", i - 1, par(q[1]), par(q[2]), (q[3] or 1) * U, (q[4] or 1) * U } end end
	if o.extra then C[#C + 1] = o.extra end
	if #P > 0 then e.element_params, e.controllers = P, C end
	if o.invisibile then e.isvisible = false end
	Add(e); return e.name
end
aggiungi = agg
function opz(o, t) local r = {}; for k, v in pairs(o or {}) do r[k] = v end; for k, v in pairs(t or {}) do r[k] = v end; return r end
function poli(v, m, o)                         -- poligono convesso, vertici in senso orario; o.simbolo = parte di un simbolo anche se nero
	if ZONA and FONDI[m] and not (o and o.simbolo) then o = opz(o, { fondo = true, buio = BUIO[m] }) end      -- buio: i riquadri neri coprono sempre, altrimenti col CON alto si vede attraverso
	local e = CreateElement "ceMeshPoly"; local V, I = {}, {}; for i, q in ipairs(v) do V[i] = { q[1] * U, q[2] * U }; if i > 2 then I[#I + 1] = 0; I[#I + 1] = i - 2; I[#I + 1] = i - 1 end end
	e.primitivetype, e.vertices, e.indices, e.material = "triangles", V, I, m; o = o or {}; e.init_pos = { (o.px or 0) * U, (o.py or 0) * U, 0 }; return agg(e, o)
end
function rett(x, y, w, h, m, o) return poli({ { x - w / 2, y + h / 2 }, { x + w / 2, y + h / 2 }, { x + w / 2, y - h / 2 }, { x - w / 2, y - h / 2 } }, m, o) end
-- linea: m = nome del colore. Lo spessore chiesto e' il tratto pieno, il bordo sfuma nel 40% esterno della texture
-- Tratti fini (richiesta dell'utente, 28/12/2026): ogni spessore chiesto e' ridotto al 60%, mai sotto .012 pollici (circa un pixel in cabina). Restano com'erano i tratti da .06 in su, che sono piste e barre, e quelli con o.vero (misura reale sul terreno)
-- o.alone = colore del contorno disegnato sotto, per staccare linee e scritte dalla mappa; CONTORNO = quanto allarga in tutto (prima .026)
local FINE, MINIMO, CONTORNO = .6, .012, .010
local function tratto(sp, vero) sp = sp or .013; return (vero or sp >= .06) and sp or math.max(MINIMO, sp * FINE) end
function linea(v, m, o)
	if o and o.alone then linea(v, o.alone, opz(o, { sp = tratto(o.sp, o.vero) + CONTORNO, vero = true, alone = false })) end
	local e = CreateElement "ceSimpleLineObject"; o = o or {}; local V = {}; for i, q in ipairs(v) do V[i] = { q[1] * U, q[2] * U } end
	local w = tratto(o.sp, o.vero) * 1.35 / 2 * U;      -- DCS intende meta' larghezza
	if o.pieno then w = o.sp / 2 * U end      -- campitura: larga quanto chiesto, senza bordo sfumato (livelli dei serbatoi)
	 e.material, e.width, e.vertices, e.init_pos = M_(m, o.a, "linea"), w, V, { (o.px or 0) * U, (o.py or 0) * U, 0 }
	e.tex_params = { { 0, .5 }, { 1, .5 }, { 1, o.pieno and 1e-6 or 1 / (2 * w) } }; return agg(e, o)
end
-- riquadro con una texture stesa sopra
function figura(x, y, w, h, m, o)
	if ZONA then o = opz(o, { fondo = true }) end; local e = CreateElement "ceTexPoly"; o = o or {}; local a, b = w / 2 * U, h / 2 * U
	e.vertices, e.indices, e.material, e.init_pos = { { -a, b }, { a, b }, { a, -b }, { -a, -b } }, { 0, 1, 2, 0, 2, 3 }, m, { x * U, y * U, (o.z or 0) * U }
	e.tex_coords = o.uv or { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 } }; if o.somma then e.additive_alpha = true end; return agg(e, o)
end
function luce(x, y, w, h, c, o) local z = { .5, .5 }; return figura(x, y, w, h, M_(c, 255, "linea"), opz(o, { somma = true, uv = { z, z, z, z } })) end      -- rettangolo pieno di luce sommata (il centro della texture della linea e' pieno)
function cerchio(x, y, r, m, o) local v = {}; local n = o and o.n or 48; for i = 0, n do local a = i / n * 2 * math.pi; v[i + 1] = { x + r * math.sin(a), y + r * math.cos(a) } end; return linea(v, m, o) end
function bordo(x, y, w, h, m, o) local a, b = w / 2, h / 2; return linea({ { x - a, y + b }, { x + a, y + b }, { x + a, y - b }, { x - a, y - b }, { x - a, y + b } }, m, o) end
-- t = scritta fissa, oppure nil con o.testo = parametro. h = altezza delle maiuscole; passo fra le lettere = .753 h (o.lar lo cambia)
function testo(t, x, y, h, c, al, o)
	if o and o.alone then testo(t, x, y, h, o.alone, al, opz(o, { alone = false, orlo = true })) end
	local e = CreateElement "ceStringPoly"; o = o or {}; e.material, e.alignment, e.init_pos = F_(c, o.orlo and "font_orlo"), (al or "Center") .. "Center", { x * U, y * U, 0 }
	e.stringdefs = { h * 256 / 170 * U, h * 128 / 170 * (o.lar or 1) * U, (o.passo or 0) * U, 0 }      -- altezza e larghezza della cella
	if o.testo then e.formats = { "%s" } else e.value = t end; return agg(e, o)
end
function verticale(t, x, y, h, c, o) local n = #t; for i = 1, n do testo(t:sub(i, i), x, y + ((n + 1) / 2 - i) * h * 1.32, h, c, "Center", o) end end      -- scritte dei tasti laterali: lettere impilate, come nella foto e nella fig. C-31
function freccia(x, y, s, c, o) poli(s > 0 and { { x, y + .065 }, { x + .055, y - .045 }, { x - .055, y - .045 } } or { { x - .055, y + .045 }, { x + .055, y + .045 }, { x, y - .065 } }, M_(c), o) end
-- Sagoma piena del B-1B vista dall'alto, centrata su 0,0 e col muso in su. s = lunghezza in pollici, c = colore, o.alone = colore del contorno. Pezzi convessi accostati, vertici in senso orario
local SAG = { { { 0, .5 }, { .028, .43 }, { .05, .27 }, { .05, -.24 }, { .022, -.5 }, { -.022, -.5 }, { -.05, -.24 }, { -.05, .27 }, { -.028, .43 } } }
for _, q in ipairs { { { .05, .22 }, { .12, .05 }, { .05, .05 } }, { { .05, .05 }, { .12, .05 }, { .40, -.12 }, { .40, -.18 }, { .05, -.11 } }, { { .035, -.35 }, { .17, -.45 }, { .17, -.50 }, { .026, -.46 } } } do
	local s = {}; for i = #q, 1, -1 do s[#s + 1] = { -q[i][1], q[i][2] } end; SAG[#SAG + 1] = q; SAG[#SAG + 1] = s end
function sagoma_aereo(s, c, o)
	local alone = o.alone; o = opz(o, { alone = false, simbolo = true })
	for giro = alone and 1 or 2, 2 do for _, q in ipairs(SAG) do local v = {}; for i, z in ipairs(q) do v[i] = { z[1] * s, z[2] * s } end
		if giro == 1 then v[#v + 1] = v[1]; linea(v, alone, opz(o, { sp = CONTORNO * 1.6, vero = true })) else poli(v, M_(c), o) end end end
end
function gruppo(x, y, o) local e = CreateElement "ceSimple"; e.init_pos = { x * U, y * U, 0 }; return agg(e, o or {}) end
function fondo(w, h) return rett(0, 0, w, h, M_ "nero", { nome = "fondo", taglio = h_clip_relations.REWRITE_LEVEL }) end
function maschera(x, y, w, h, o) return rett(x, y, w, h, M_ "nero", opz(o, { taglio = h_clip_relations.INCREASE_IF_LEVEL, invisibile = true })) end      -- dentro la maschera il livello e' LIV+1, e conta il livello esatto
function fine_maschera(x, y, w, h, o) return rett(x, y, w, h, M_ "nero", opz(o, { taglio = h_clip_relations.DECREASE_IF_LEVEL, liv = LIV + 1, invisibile = true })) end

-- Veli di BRT e CON degli schermi anteriori, sopra tutta la pagina: grigio = contrasto sotto il normale, luce sommata = luminosita' sopra il normale, nero (per ultimo) = luminosita' sotto il normale. zone = { S = { {x1, y1, x2, y2}, ... }, I = ... }
function veli(f, zone)
	local s = LUMINOSITA:sub(5) .. "_"
	for _, z in ipairs { "S", "I" } do for _, q in ipairs(zone[z]) do local x, y, w, h = (q[1] + q[3]) / 2, (q[2] + q[4]) / 2, q[3] - q[1], q[4] - q[2]
		rett(x, y, w, h, M_ "grigio", { p = f, op = "VEL_" .. s .. z }); luce(x, y, w, h, "grigio", { p = f, op = "ALZ_" .. s .. z }); rett(x, y, w, h, M_ "nero", { p = f, op = "NER_" .. s .. z }) end end
end
-- Vetro dello schermo: velo fermo sui bordi, sagoma dei vetri della cabina che scorre con l'assetto, bagliore del sole. Sta sopra a tutto e non segue il BRT
function vetro(w, h, f, q)      -- q = quota del riflesso, 1 se manca
	q = q or 1
	maschera(0, 0, w, h, { p = f }); local I = LIV + 1; local function o(t) t.p, t.liv = f, I; return t end
	figura(0, 0, w * 1.55, h * 1.3, M_("bianco", 255 * q, "riflesso"), o { nome = "riflesso", x = "RIF_X", gx = w * .30, y = "RIF_Y", gy = h * .22, op = "RIF" })
	figura(0, 0, w * 1.3, w * 1.3, M_("bianco", 60 * q, "sole"), o { nome = "sole", x = "SOL_X", gx = w * .5, y = "SOL_Y", gy = h * .5, op = "SOL" })
	figura(0, 0, w, h, M_("bianco", math.floor(255 * math.sqrt(q)), "vetro"), o { nome = "vetro", op = "RIF" })
	fine_maschera(0, 0, w, h, { p = f })
end
