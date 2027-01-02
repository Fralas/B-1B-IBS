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
function V.intero(q) return q.tutto or q.sis ~= "MPRL" end      -- PROVA 19 stazioni: per ora si mescola solo sul lanciatore rotante
V.MAX_TIPI = 5        -- si carica solo a sistema pieno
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
-- ---------------------------------------------------------------- PROVA 19 stazioni (02/01/2027)
-- DCS va in crash quando manda a un altro giocatore un aereo con piu' di 20 stazioni (minidump del 02/01/2027). Qui una stazione vera = tutte le armi di un tipo in una stiva: 1-3 stive, 4 pod, 5-19 gruppi (5 per stiva).
-- I numeri 5-88 di V.stazione restano, ma solo come nome del posto dentro l'avionica: DCS non li vede. Quello vero sta in "reale".
V.GRUPPI = 5; V.STAZIONI = 4 + #V.STIVE * V.GRUPPI
V.TIPI = {}; for _, q in ipairs(V.OGGETTI) do if q.sis == "MPRL" then V.TIPI[#V.TIPI + 1] = q; q.nt = #V.TIPI end end
function V.reale(i, g) return 4 + (i - 1) * V.GRUPPI + g end
function V.gruppo_id(q, posti) local m = 0; for _, k in ipairs(posti) do m = m + 2 ^ (k - 1) end; return ("%s_M%02X}"):format(q.id:sub(1, -2), m) end      -- CLSID: tipo e posti occupati (un bit per posto)
function V.gruppo(id)                            -- CLSID -> oggetto, posti nell'ordine in cui DCS li svuota (crescente: lo decide l'elenco Elements di telai_carico.lua)
	local a, m = tostring(id or ""):match "^(.*)_M(%x%x)}$"; local q = a and V.PER_SINGOLO[a .. "}"]; if not q then return end
	m = tonumber(m, 16); local l = {}; for k = 1, 8 do if math.floor(m / 2 ^ (k - 1)) % 2 == 1 then l[#l + 1] = k end end; return q, l
end
-- Sei tipi e cinque stazioni: la stazione g accetta i tipi g e g + 1, cosi' cinque tipi qualunque trovano posto. usati = { [nt] = true }; rende nt -> g, nil se sono sei
function V.assegna(usati) local r, salto = {}, 0; for n = 1, #V.TIPI do if usati[n] then r[n] = n - salto elseif salto == 0 then salto = 1 end end; for _, g in pairs(r) do if g > V.GRUPPI then return end end; return r end
function V.maschere(q, i)                        -- tutti gli insiemi di posti ammessi per un tipo
	local p, r = {}, {}; for k = 1, 8 do if V.va(q, i or 1, k) then p[#p + 1] = k end end
	for m = 1, 2 ^ #p - 1 do local l = {}; for b = 1, #p do if math.floor(m / 2 ^ (b - 1)) % 2 == 1 then l[#l + 1] = p[b] end end; r[#r + 1] = l end; return r
end
function V.ammessi_gruppo(i, g) local l = {}; for n = g, g + 1 do local q = V.TIPI[n]; for _, p in ipairs(V.maschere(q, i)) do l[#l + 1] = { CLSID = V.gruppo_id(q, p) } end end; return l end
function V.attacco(k) for a = 1, 8 do if ((9 - a) % 8 + 5) % 8 + 1 == k then return ("AttachPoint%03d"):format(a) end end end      -- stesso conto di mprl() qui sotto, alla rovescia
function V.del_posto(i, k)                       -- carichi ammessi sulla stazione del posto k, ognuno alla sua posizione. Sul lanciatore rotante l'attacco e' POSTO_<stiva>_<k> del modello esterno (blender/esterno_posti.py): dorso verso il perno, cosi' l'arma arriva in basso dritta
	local l = {}; for _, q in ipairs(V.OGGETTI) do if q.id and not V.intero(q) and V.va(q, i, k) then local x, y, z = V.metri(q.sis, k); for _, c in ipairs { q.id, q.singolo } do l[#l + 1] = { CLSID = c, attach_point_position = { x, y, z } }; if q.sis == "MPRL" then l[#l].attach_point_position = { 0, 0, 0 }; l[#l].connector = ("POSTO_%d_%d"):format(i, k) end end end end; return l
end
-- Contenuto di una stiva dalle stazioni di DCS: sigla ("MIXED" se diverse), quantita', kg, elenco { s, n }; se caricata posto per posto anche { s, staz } in ordine di aggancio. leggi(n) = { CLSID, count } o nil
function V.contenuto(i, g, leggi)
	local q = g and V.PER_ID[g.CLSID]; if q then local n = tonumber(g.count) or 0; return q.s, n, n * q.kg + q.c, { { s = q.s, n = n } }, nil, q.sis, q.n end
	local t = g and V.PER_TELAIO[g.CLSID]; if not t then return nil, g and tonumber(g.count) or 0, 0, {} end
	local n, kg, l, per, posti = 0, V.SISTEMA[t].kg, {}, {}, {}
	for g_ = 1, V.GRUPPI do local p = leggi(V.reale(i, g_)); local o, pos = V.gruppo(p and p.CLSID); local c = o and math.min(#pos, tonumber(p.count) or 0) or 0      -- restano gli ultimi c dell'elenco
		if c > 0 then l[#l + 1] = { s = o.s, n = c }; kg = kg + c * o.kg; n = n + c; for j = #pos - c + 1, #pos do posti[#posti + 1] = { s = o.s, staz = V.stazione(i, pos[j]), k = pos[j], reale = V.reale(i, g_) } end end end
	table.sort(posti, function(a, b) return a.k < b.k end)
	return #l > 1 and "MIXED" or l[1] and l[1].s, n, kg, l, posti, t
end
-- Lanciatore rotante: di quanto deve essere girato (0-1 = un giro) perche' la prossima arma sia in basso. g = stiva di amb.stive(), n = armi ancora a bordo, p = prossima arma se caricata posto per posto. nil = resta com'e'.
-- Verso e ordine misurati in DCS (27/12/2026): i lanciatori da 8 si svuotano un attacco alla volta e l'ultimo e' gia' in basso a tamburo fermo.
function V.giro(g, n, p)
	if not g or g.sis ~= "MPRL" then return 0 end
	if g.posti then return p and (5 - p.k) % 8 / 8 or nil end
	return g.pieni == 8 and n > 0 and (n - 1) / 8 or nil
end
-- Carichi interi: posti nell'ordine in cui DCS li svuota = ordine degli Elements in B_1B.lua di DCS (letto il 02/01/2027), coi numeri AttachPoint. Sull'MPRL l'attacco 001 sta al posto 6 e i numeri calano mentre i posti crescono: segue da V.giro (misurato in DCS).
-- Per MPRL l'ordine di uscita e' misurato; per CBM e SECBM e' DEDOTTO dalla stessa regola.
local function mprl(l) local r = {}; for i, a in ipairs(l) do r[i] = ((9 - a) % 8 + 5) % 8 + 1 end; return r end
V.ORDINE = {
	MPRL = { [8] = mprl { 1, 8, 7, 6, 5, 4, 3, 2 }, [4] = mprl { 1, 7, 5, 3 } },
	SECBM = { [3] = { 2, 1, 6 }, [6] = { 3, 7, 8, 2, 1, 6 }, [10] = { 5, 10, 9, 3, 7, 4, 8, 2, 1, 6 } },
	CBM = { [28] = { 12, 17, 11, 16, 10, 15, 14, 13, 9, 25, 8, 24, 7, 23, 6, 27, 5, 26, 4, 28, 3, 22, 2, 21, 1, 20, 19, 18 } },
}
function V.ordine(sis, pieni) return V.ORDINE[sis] and V.ORDINE[sis][pieni] end
function V.ammessi(i) local l = {}; for _, q in ipairs(V.CARICHI) do if not q.solo or q.solo[i] then l[#l + 1] = { CLSID = q.id } end end; for _, n in ipairs(V.SISTEMI) do if V.SISTEMA[n].n <= V.POSTI then l[#l + 1] = { CLSID = V.SISTEMA[n].id } end end; return l end
return V
