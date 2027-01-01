-- Stive e armi caricabili. PROVVISORIO (a richiesta dell'utente): posizioni e carichi sono quelli del B-1B guidato da DCS, da rivedere quando si lavorera' sull'armamento.
-- Unico elenco per tutta la mod: aereo.lua ne ricava le stazioni dell'editor di missione, la CDU pesi e bracci di AUTOLOAD.
-- x, y = metri dall'origine del modello (il baricentro a vuoto), x in avanti. Pesi in kg: arma, contenitore.
local V = {}
V.STIVE = { { n = "FWD", x = 9.122, y = .359 }, { n = "INT", x = 4.134, y = .359 }, { n = "AFT", x = -6.240, y = .359 } }
local CBM10, CBM28, MPRL = 1277.3, 1435.4, 760.9
V.CARICHI = {      -- CLSID, sigla sulla CDU, quantita', kg l'una, contenitore; solo = stive ammesse
	{ id = "MK_82*28", s = "MK-82", n = 28, kg = 228, c = CBM28 }, { id = "{CBM_Mk82AIR}", s = "MK-82AIR", n = 28, kg = 242, c = CBM28 }, { id = "GBU-38*16", s = "GBU-38", n = 28, kg = 253.1, c = CBM28 },
	{ id = "{SECBM_6x_GBU38V1}", s = "GBU-38", n = 6, kg = 253.1, c = CBM10, solo = { true, true } }, { id = "{SECBM_3x_GBU38V1}", s = "GBU-38", n = 3, kg = 253.1, c = CBM10, solo = { [3] = true } },
	{ id = "{SECBM_6x_GBU54V1}", s = "GBU-54", n = 6, kg = 253.1, c = CBM10, solo = { true, true } }, { id = "{SECBM_3x_GBU54V1}", s = "GBU-54", n = 3, kg = 253.1, c = CBM10, solo = { [3] = true } },
	{ id = "CBU87*10", s = "CBU-87", n = 10, kg = 420, c = CBM10 }, { id = "CBU97*10", s = "CBU-97", n = 10, kg = 420, c = CBM10 }, { id = "{SECBM_CBU103}", s = "CBU-103", n = 10, kg = 430, c = CBM10 }, { id = "{SECBM_CBU105}", s = "CBU-105", n = 10, kg = 417, c = CBM10 },
	{ id = "B-1B_Mk-84*8", s = "MK-84", n = 8, kg = 908, c = MPRL }, { id = "{MPRL_Mk84AIR}", s = "MK-84AIR", n = 8, kg = 911.7, c = MPRL }, { id = "GBU-31*8", s = "GBU-31", n = 8, kg = 925, c = MPRL }, { id = "GBU-31V3B*8", s = "GBU-31V3", n = 8, kg = 961, c = MPRL },
	{ id = "{MPRL_4x_AGM154A}", s = "AGM-154A", n = 4, kg = 485, c = MPRL }, { id = "{AABA1A14-78A1-4E85-94DD-463CF75BD9E4}", s = "AGM-154C", n = 4, kg = 485, c = MPRL },
}
V.PER_ID = {}; for _, q in ipairs(V.CARICHI) do V.PER_ID[q.id] = q; if q.vecchio then V.PER_ID[q.vecchio] = q end end      -- vecchio = lanciatore di DCS sostituito dal nostro (telai_carico.lua): si legge ancora nelle configurazioni salvate, ma non si carica piu'
-- Pod di puntamento sul fianco destro anteriore. Pesi: 202 kg il pod (dato pubblico), 884 lb pilone e rastrelliera (notizie USAF). Posizione stimata dalle foto e appoggiata alla pelle del modello (blender/atp_2_prova.py).
V.POD = { id = "{B1B_IBS_ATP}", staz = 4, n = "TGT POD", x = 12.95, y = -.70, z = .95, kg = 603, testa = { x = 14.0, y = -1.30, z = .95 } }
-- ---------------------------------------------------------------- posto per posto (schermata di carico, cartella Carico)
-- Una stazione di DCS porta un solo tipo di carico: per mescolare c'e' una stazione per ogni posto, con l'oggetto singolo gia' presente nel gioco. Stiva tutta uguale = carico completo di DCS (V.CARICHI) sulla stazione 1-3.
-- I posti sono numerati come gli attacchi (AttachPoint) dei sistemi di DCS. Le posizioni in metri dal centro della stiva sono STIME: i file leggibili non le danno.
V.POSTI = 28                                     -- stazioni per stiva. 28 = tutti i sistemi; 10 = si mescola solo su SECBM e MPRL (se DCS non regge 88 stazioni)
V.PRIMA = 5                                      -- le stazioni 1-3 sono le stive, la 4 il pod
V.SISTEMI = { "CBM", "SECBM", "MPRL" }
V.SISTEMA = {
	CBM   = { n = 28, kg = CBM28, id = "{B1B_IBS_CBM}",   forma = "B-1B_28-store_Conventional_Bomb_Module" },
	SECBM = { n = 10, kg = CBM10, id = "{B1B_IBS_SECBM}", forma = "B-1B_10-store_Conventional_Bomb_Module" },
	MPRL  = { n = 8,  kg = MPRL,  id = "{B1B_IBS_MPRL}",  forma = "B-1B_Conventional_Rotary_Launcher" },
}
V.PER_TELAIO = {}; for n, q in pairs(V.SISTEMA) do V.PER_TELAIO[q.id] = n end
local GBU = { { 1, 2, 3, 6, 7, 8 }, { 1, 2, 3, 6, 7, 8 }, { 1, 2, 6 } }      -- posti usati dal B-1B di DCS sul SECBM, per stiva
local DISPARI = { { 1, 3, 5, 7 }, { 1, 3, 5, 7 }, { 1, 3, 5, 7 } }           -- idem per gli AGM-154 sull'MPRL
-- Tutti gli oggetti singoli (dal 27/12/2026 anche i guidati) hanno una nostra definizione (telai_carico.lua) che le spinge fuori come fanno i carichi interi del B-1B di DCS: con quelle del gioco (singolo) cadevano solo per gravita' e passavano piu' vicine all'aereo.
V.SPINTA, V.BECCHEGGIO = 5, -20                  -- m/s e gradi/s, gli stessi del B-1B di DCS; sul CBM il gioco non da' beccheggio
V.OGGETTI = {      -- sigla, sistema, CLSID singolo di DCS, kg; posti = solo questi; tutto = solo a sistema pieno (carico completo di DCS)
	{ s = "MK-82",    sis = "CBM",   id = "{B1B_IBS_MK82}", singolo = "{BCE4E030-38E9-423E-98ED-24BE3DA87C32}", tipo = "Mk_82", spolette = "MDRN_B_A_GPLD", kg = 228 },
	{ s = "MK-82AIR", sis = "CBM",   id = "{B1B_IBS_MK82AIR}", singolo = "{Mk82AIR}", tipo = "MK_82AIR", spolette = "MDRN_B_A_GPHD",      kg = 242 },
	{ s = "GBU-38",   sis = "CBM",   kg = 253.1, tutto = true },
	{ s = "GBU-38",   sis = "SECBM", id = "{B1B_IBS_GBU38}", singolo = "{GBU-38}", tipo = "GBU_38", spolette = "MDRN_B_A_PGM_TWINWELL", kg = 253.1, posti = GBU },
	{ s = "GBU-54",   sis = "SECBM", id = "{B1B_IBS_GBU54}", singolo = "{GBU_54_V_1B}", tipo = "GBU_54_V_1B", insieme = "LJDAM", kg = 253.1, posti = GBU },
	{ s = "CBU-87",   sis = "SECBM", id = "{B1B_IBS_CBU87}", singolo = "{CBU-87}", tipo = "CBU_87", insieme = "CBU_SUU65Plus", kg = 420 },
	{ s = "CBU-97",   sis = "SECBM", id = "{B1B_IBS_CBU97}", singolo = "{5335D97A-35A5-4643-9D9B-026C75961E52}", tipo = "CBU_97", spolette = "MDRN_CC_A_SUU65Plus_SFW", kg = 420 },
	{ s = "CBU-103",  sis = "SECBM", id = "{B1B_IBS_CBU103}", singolo = "{CBU_103}", tipo = "CBU_103", insieme = "CBU_SUU65Plus", kg = 430 },
	{ s = "CBU-105",  sis = "SECBM", id = "{B1B_IBS_CBU105}", singolo = "{CBU_105}", tipo = "CBU_105", spolette = "MDRN_CC_A_SUU65Plus_SFW", kg = 417 },
	{ s = "MK-84",    sis = "MPRL",  id = "{B1B_IBS_MK84}", singolo = "{AB8B8299-F1CC-4359-89B5-2172E0CF4A5A}", tipo = "Mk_84", spolette = "MDRN_B_A_GPLD", kg = 908 },
	{ s = "MK-84AIR", sis = "MPRL",  id = "{B1B_IBS_MK84AIR}", singolo = "{Mk_84AIR_GP}", tipo = "Mk_84AIR_GP", spolette = "MDRN_B_A_GPHD",  kg = 911.7 },
	{ s = "GBU-31",   sis = "MPRL",  id = "{B1B_IBS_GBU31}", singolo = "{GBU-31}", tipo = "GBU_31", spolette = "MDRN_B_A_PGM_TWINWELL", kg = 925 },
	{ s = "GBU-31V3", sis = "MPRL",  id = "{B1B_IBS_GBU31V3}", singolo = "{GBU-31V3B}", tipo = "GBU_31_V_3B", spolette = "MDRN_B_A_PGM_HTP", kg = 961 },
	{ s = "AGM-154A", sis = "MPRL",  id = "{B1B_IBS_AGM154A}", singolo = "{AGM-154A}", tipo = "AGM_154A", missile = true, kg = 485, posti = DISPARI },
	{ s = "AGM-154C", sis = "MPRL",  id = "{B1B_IBS_AGM154C}", singolo = "{9BCC2A2B-5708-4860-B1F1-053A18442067}", tipo = "AGM_154", missile = true, kg = 485, posti = DISPARI },
}
V.PER_SINGOLO = {}; for _, q in ipairs(V.OGGETTI) do if q.id then V.PER_SINGOLO[q.id] = q end; if q.singolo then V.PER_SINGOLO[q.singolo] = q end end      -- missioni e configurazioni salvate prima: si leggono ancora
for _, q in ipairs(V.CARICHI) do q.sis = q.c == CBM28 and "CBM" or q.c == CBM10 and "SECBM" or "MPRL" end
function V.stazione(i, k) return V.PRIMA + (i - 1) * V.POSTI + k - 1 end      -- stiva 1-3, posto 1-28 -> numero di stazione
function V.di_stazione(n) n = n - V.PRIMA; local i = math.floor(n / V.POSTI); if n >= 0 and i < #V.STIVE then return i + 1, n % V.POSTI + 1 end end
function V.va(q, i, k)                           -- l'oggetto q puo' stare nel posto k della stiva i?
	if k > V.SISTEMA[q.sis].n then return false end; if not q.posti then return true end
	for _, p in ipairs(q.posti[i]) do if p == k then return true end end; return false
end
function V.intero(q) return q.tutto or V.SISTEMA[q.sis].n > V.POSTI end        -- si carica solo a sistema pieno
function V.pieno(q, i)                           -- il carico completo di DCS con questo oggetto in tutti i posti ammessi
	for _, c in ipairs(V.CARICHI) do if c.s == q.s and c.sis == q.sis and (not c.solo or c.solo[i]) then return c end end
end
V.R_TAMBURO, V.R_BOMBA = .75, .23              -- distanza dal perno al centro delle bombe nel lanciatore di DCS (misurata), e mezzo corpo della MK-84: DCS aggancia l'oggetto dal dorso
function V.metri(sis, k)                         -- x avanti, y su, z a destra: STIME
	if sis == "MPRL" then local a = (k - 1) * math.pi / 4; return 0, V.R_TAMBURO * math.cos(a) + V.R_BOMBA, V.R_TAMBURO * math.sin(a) end
	local n = V.SISTEMA[sis].n / 2; local dietro = k > n; local j = dietro and k - n or k; local x = dietro and -1.15 or 1.15
	if sis == "SECBM" then if j <= 3 then return x, -.45, (j - 2) * .62 end; return x, .25, (j - 4.5) * .62 end
	local r, t = 0, j; while t > (r % 2 == 0 and 4 or 3) do t = t - (r % 2 == 0 and 4 or 3); r = r + 1 end      -- file da 4, 3, 4, 3
	return x, -.65 + r * .42, (t - (r % 2 == 0 and 2.5 or 2)) * .42
end
function V.del_posto(i, k)                       -- carichi ammessi sulla stazione del posto k, ognuno alla sua posizione. Sul lanciatore rotante l'attacco e' POSTO_<stiva>_<k> del modello esterno (blender/esterno_posti.py): dorso verso il perno, cosi' l'arma arriva in basso dritta
	local l = {}; for _, q in ipairs(V.OGGETTI) do if q.id and not V.intero(q) and V.va(q, i, k) then local x, y, z = V.metri(q.sis, k); for _, c in ipairs { q.id, q.singolo } do l[#l + 1] = { CLSID = c, attach_point_position = { x, y, z } }; if q.sis == "MPRL" then l[#l].attach_point_position = { 0, 0, 0 }; l[#l].connector = ("POSTO_%d_%d"):format(i, k) end end end end; return l
end
-- Contenuto di una stiva dalle stazioni di DCS: sigla ("MIXED" se diverse), quantita', kg, elenco { s, n }; se caricata posto per posto anche { s, staz } in ordine di aggancio. leggi(n) = { CLSID, count } o nil
function V.contenuto(i, g, leggi)
	local q = g and V.PER_ID[g.CLSID]; if q then local n = tonumber(g.count) or 0; return q.s, n, n * q.kg + q.c, { { s = q.s, n = n } }, nil, q.sis, q.n end
	local t = g and V.PER_TELAIO[g.CLSID]; if not t then return nil, g and tonumber(g.count) or 0, 0, {} end
	local n, kg, l, per, posti = 0, V.SISTEMA[t].kg, {}, {}, {}
	for k = 1, math.min(V.SISTEMA[t].n, V.POSTI) do local p = leggi(V.stazione(i, k)); local o = p and (tonumber(p.count) or 0) > 0 and V.PER_SINGOLO[p.CLSID]
		if o then n = n + 1; kg = kg + o.kg; posti[n] = { s = o.s, staz = V.stazione(i, k), k = k }; if not per[o.s] then per[o.s] = { s = o.s, n = 0 }; l[#l + 1] = per[o.s] end; per[o.s].n = per[o.s].n + 1 end end
	return #l > 1 and "MIXED" or l[1] and l[1].s, n, kg, l, posti, t
end
-- Lanciatore rotante: di quanto deve essere girato (0-1 = un giro) perche' la prossima arma sia in basso. g = stiva di amb.stive(), n = armi ancora a bordo, p = prossima arma se caricata posto per posto. nil = resta com'e'.
-- Verso e ordine misurati in DCS (27/12/2026): i lanciatori da 8 si svuotano un attacco alla volta e l'ultimo e' gia' in basso a tamburo fermo.
function V.giro(g, n, p)
	if not g or g.sis ~= "MPRL" then return 0 end
	if g.posti then return p and (5 - p.k) % 8 / 8 or nil end
	return g.pieni == 8 and n > 0 and (n - 1) / 8 or nil
end
function V.ammessi(i) local l = {}; for _, q in ipairs(V.CARICHI) do if not q.solo or q.solo[i] then l[#l + 1] = { CLSID = q.id } end end; for _, n in ipairs(V.SISTEMI) do if V.SISTEMA[n].n <= V.POSTI then l[#l + 1] = { CLSID = V.SISTEMA[n].id } end end; return l end
return V
