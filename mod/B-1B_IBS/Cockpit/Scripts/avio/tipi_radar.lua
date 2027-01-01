-- Riconoscimento dei radar ricevuti: nome dell'unita' dato da DCS (RWR_CONTACT_nn_UNIT_TYPE) -> { codice, nome, categoria }.
-- Fonti: nomi delle unita' e nomi NATO da Scripts/Aircrafts/_Common/Cockpit/HelperAI_reporting_names.lua e AN_ALR_SymbolsBase.lua di DCS; nomi NATO di aerei e navi: quelli pubblici.
-- Categorie: SCELTA NOSTRA, come i simboli (pagina_righe.lua). I missili IR (SA-9, SA-13, spalleggiabili) non hanno radar e non compaiono.
local M = {}
M.CAT = { "AIR", "SAM", "AAA", "RADAR", "SHIP", "MISSILE", "UNKNOWN" }      -- 1 aereo, 2 missili da terra, 3 contraerea a cannoni, 4 radar di scoperta a terra, 5 nave, 6 missile con radar attivo, 7 ignoto
local T = {}; M.T = T
local function m(cat, cod, nome, ...) for _, u in ipairs { ... } do T[u] = { cod, nome, cat } end end
-- ---- missili da terra
m(2, "SA-2", "FAN SONG", "SNR_75V"); m(2, "SA-2", "RANGEFINDER", "RD_75")
m(2, "SA-3", "LOW BLOW", "snr s-125 tr"); m(2, "SA-2/3", "FLAT FACE", "p-19 s-125 sr")
m(2, "SA-5", "SQUARE PAIR", "RPC_5N62V"); m(2, "SA-5", "TIN SHIELD", "RLS_19J6"); m(4, "P-14", "TALL KING", "P14_SR")
m(2, "SA-6", "STRAIGHT FLUSH", "Kub 1S91 str"); m(2, "SA-8", "LAND ROLL", "Osa 9A33 ln")
m(2, "SA-10", "FLAP LID", "S-300PS 40B6M tr", "S-300PS 5H63C 30H6_tr"); m(2, "SA-10", "BIG BIRD", "S-300PS 64H6E sr"); m(2, "SA-10", "CLAM SHELL", "S-300PS 40B6MD sr"); m(2, "SA-10", "TIN SHIELD", "S-300PS 40B6MD sr_19J6")
m(2, "SA-11", "FIRE DOME", "SA-11 Buk LN 9A310M1"); m(2, "SA-11", "SNOW DRIFT", "SA-11 Buk SR 9S18M1")
m(2, "SA-15", "GAUNTLET", "Tor 9A331", "CHAP_TorM2"); m(2, "SA-19", "HOT SHOT", "2S6 Tunguska"); m(2, "SA-22", "GREYHOUND", "CHAP_PantsirS1")
m(2, "PATRIOT", "AN/MPQ-53", "Patriot str"); m(2, "HAWK", "AN/MPQ-46", "Hawk tr"); m(2, "HAWK", "AN/MPQ-50", "Hawk sr"); m(2, "HAWK", "AN/MPQ-55", "Hawk cwar"); m(2, "NASAMS", "AN/MPQ-64", "NASAMS_Radar_MPQ64F1")
m(2, "ROLAND", "TRACK RADAR", "Roland ADS"); m(2, "ROLAND", "SEARCH RADAR", "Roland Radar"); m(2, "RAPIER", "BLINDFIRE", "rapier_fsa_blindfire_radar"); m(2, "RAPIER", "LAUNCHER", "rapier_fsa_launcher")
m(2, "HQ-7", "TRACK RADAR", "HQ-7_LN_SP", "HQ-7_LN_P"); m(2, "HQ-7", "SEARCH RADAR", "HQ-7_STR_SP"); m(2, "IRIS-T", "SLM RADAR", "CHAP_IRISTSLM_STR"); m(2, "SSC-3", "SILKWORM RADAR", "Silkworm_SR")
-- ---- contraerea a cannoni
m(3, "ZSU-23-4", "GUN DISH", "ZSU-23-4 Shilka"); m(3, "SON-9", "FIRE CAN", "SON_9"); m(3, "GEPARD", "AAA", "Gepard"); m(3, "M163", "VULCAN", "Vulcan"); m(3, "PGZ-09", "AAA", "CHAP_PGZ09"); m(3, "C-RAM", "PHALANX", "HEMTT_C-RAM_Phalanx")
-- ---- radar di scoperta a terra
m(4, "1L13", "BOX SPRING", "1L13 EWR"); m(4, "55G6", "TALL RACK", "55G6 EWR"); m(4, "9S80", "DOG EAR", "Dog Ear radar"); m(4, "FPS-117", "EARLY WARNING", "FPS-117", "FPS-117 Dome")
-- ---- navi: nome della classe
m(5, "KUZNETSOV", "CARRIER", "KUZNECOW", "CV_1143_5"); m(5, "KIROV", "CRUISER", "PIOTR"); m(5, "SLAVA", "CRUISER", "MOSCOW"); m(5, "NEUSTRASH", "FRIGATE", "NEUSTRASH"); m(5, "KRIVAK", "FRIGATE", "REZKY"); m(5, "GRISHA", "CORVETTE", "ALBATROS"); m(5, "TARANTUL", "CORVETTE", "MOLNIYA"); m(5, "ROPUCHA", "LANDING SHIP", "BDK-775"); m(5, "BYKOV", "PATROL SHIP", "CHAP_Project22160"); m(5, "BYKOV", "PATROL SHIP SA-15", "CHAP_Project22160_TorM2KM")
m(5, "NIMITZ", "CARRIER", "VINSON", "Stennis", "CVN_71", "CVN_72", "CVN_73", "CVN_75"); m(5, "FORRESTAL", "CARRIER", "Forrestal"); m(5, "TARAWA", "ASSAULT SHIP", "LHA_Tarawa"); m(5, "TICONDER", "CRUISER", "TICONDEROG"); m(5, "BURKE", "DESTROYER", "USS_Arleigh_Burke_IIa"); m(5, "PERRY", "FRIGATE", "PERRY")
m(5, "INVINCIBL", "CARRIER", "hms_invincible"); m(5, "V DE MAYO", "CARRIER", "ara_vdm"); m(5, "LEANDER", "FRIGATE", "leander-gun-achilles", "leander-gun-andromeda", "leander-gun-ariadne"); m(5, "CONDELL", "FRIGATE", "leander-gun-condell", "leander-gun-lynch"); m(5, "COMBATT", "PATROL BOAT", "La_Combattante_II")
m(5, "LUYANG I", "DESTROYER", "Type_052B"); m(5, "LUYANG II", "DESTROYER", "Type_052C"); m(5, "JIANGKAI", "FRIGATE", "Type_054A"); m(5, "YUZHAO", "LANDING SHIP", "Type_071"); m(5, "HUANGFENG", "MISSILE BOAT", "Type_021_1")
-- ---- aerei
m(1, "MIG-19", "FARMER", "MiG-19P"); m(1, "MIG-21", "FISHBED", "MiG-21Bis"); m(1, "MIG-23", "FLOGGER", "MiG-23MLD"); m(1, "MIG-25", "FOXBAT", "MiG-25PD", "MiG-25RBT"); m(1, "MIG-29", "FULCRUM", "MiG-29A", "MiG-29S", "MiG-29G", "MiG-29K", "MiG-29 Fulcrum"); m(1, "MIG-31", "FOXHOUND", "MiG-31")
m(1, "SU-24", "FENCER", "Su-24M", "Su-24MR"); m(1, "SU-27", "FLANKER", "Su-27"); m(1, "SU-30", "FLANKER", "Su-30"); m(1, "SU-33", "FLANKER", "Su-33"); m(1, "J-11", "FLANKER", "J-11A"); m(1, "SU-34", "FULLBACK", "Su-34"); m(1, "SU-25T", "FROGFOOT", "Su-25TM")
m(1, "TU-22M", "BACKFIRE", "Tu-22M3"); m(1, "TU-95", "BEAR", "Tu-95MS", "Tu-95MS_CHAP"); m(1, "TU-142", "BEAR", "Tu-142"); m(1, "TU-160", "BLACKJACK", "Tu-160"); m(1, "A-50", "MAINSTAY", "A-50"); m(1, "KJ-2000", "MAINRING", "KJ-2000"); m(1, "JF-17", "THUNDER", "JF-17"); m(1, "H-6", "BADGER", "H-6J")
m(1, "F-14", "TOMCAT", "F-14A", "F-14B", "F-14BU", "F-14D", "F-14A-135-GR", "F-14A-135-GR-Early", "F-14A-95-GR"); m(1, "F-15", "EAGLE", "F-15C"); m(1, "F-15E", "STRIKE EAGLE", "F-15E", "F-15ESE"); m(1, "F-16", "FALCON", "F-16A", "F-16A MLU", "F-16C_50", "F-16C bl.50", "F-16C bl.52d"); m(1, "F/A-18", "HORNET", "F/A-18A", "F/A-18C", "FA-18C_hornet")
m(1, "F-4", "PHANTOM", "F-4E", "F-4E-45MC", "QF-4E"); m(1, "F-5", "TIGER", "F-5E", "F-5E-3", "F-5E-3_FC"); m(1, "F-104", "STARFIGHTER", "F-104G"); m(1, "AV-8B", "HARRIER", "AV8BNA"); m(1, "A-6", "INTRUDER", "A6E"); m(1, "AJS37", "VIGGEN", "AJS37"); m(1, "TORNADO", "TORNADO", "Tornado GR4", "Tornado IDS"); m(1, "M-2000", "MIRAGE", "M-2000C", "Mirage 2000-5")
m(1, "E-2", "HAWKEYE", "E-2C"); m(1, "E-3", "SENTRY", "E-3A"); m(1, "S-3", "VIKING", "S-3B", "S-3B Tanker"); m(1, "B-1", "LANCER", "B-1B"); m(1, "B-52", "STRATOFORTRESS", "B-52H"); m(1, "AH-64", "APACHE", "AH-64D", "AH-64D_BLK_II"); m(1, "SH-60", "SEAHAWK", "SH-60B")
-- ---- missili con radar attivo
m(6, "AIM-54", "PHOENIX", "AIM_54A_Mk47", "AIM_54A_Mk60", "AIM_54C_Mk47", "AIM_54C_Mk60"); m(6, "AIM-120", "AMRAAM", "AIM_120", "AIM_120C"); m(6, "AA-12", "ADDER", "P_77"); m(6, "PL-12", "ACTIVE RADAR", "PL-12", "SD-10")
-- famiglie con molte varianti
local FAM = { { "^Mirage%-F1", { "F-1", "MIRAGE", 1 } }, { "^leander", { "LEANDER", "FRIGATE", 5 } }, { "^AIM_54", { "AIM-54", "PHOENIX", 6 } }, { "^AIM_120", { "AIM-120", "AMRAAM", 6 } }, { "^CVN_", { "NIMITZ", "CARRIER", 5 } } }
-- tipo generale di DCS, per le unita' che non sono in tabella: 0 allarme lontano, 1 aereo, 2 radar a terra, 3 nave (letto in un'altra mod, non documentato da DCS)
local GEN = { [0] = 4, [1] = 1, [2] = 4, [3] = 5 }
-- sigla da 1 o 2 lettere scritta DENTRO il simbolo: il numero del codice (SA-10 -> 10, SU-27 -> 27), altrimenti due lettere SCELTE DA NOI
local SIGLA = { ["SA-2/3"] = "FF", PATRIOT = "P", HAWK = "HK", NASAMS = "NS", ROLAND = "RO", RAPIER = "RP", ["HQ-7"] = "7", ["IRIS-T"] = "IT", ["SSC-3"] = "SR", ["P-14"] = "TK",
	["ZSU-23-4"] = "23", ["SON-9"] = "FC", GEPARD = "GE", M163 = "VU", ["PGZ-09"] = "09", ["C-RAM"] = "CR", ["1L13"] = "BS", ["55G6"] = "TR", ["9S80"] = "DE", ["FPS-117"] = "FP",
	KUZNETSOV = "KZ", KIROV = "KV", SLAVA = "SL", NEUSTRASH = "NE", KRIVAK = "KR", GRISHA = "GR", TARANTUL = "TA", ROPUCHA = "RP", BYKOV = "BY", NIMITZ = "NI", FORRESTAL = "FO", TARAWA = "TW", TICONDER = "TI", BURKE = "BU", PERRY = "PE", INVINCIBL = "IN", ["V DE MAYO"] = "VM", LEANDER = "LE", CONDELL = "CO", COMBATT = "LC", ["LUYANG I"] = "L1", ["LUYANG II"] = "L2", JIANGKAI = "JK", YUZHAO = "YZ", HUANGFENG = "HF",
	["F-1"] = "F1", ["F-4"] = "F4", ["F-5"] = "F5", ["F-104"] = "SF", ["A-6"] = "A6", ["AV-8B"] = "AV", AJS37 = "37", TORNADO = "TO", ["M-2000"] = "M2", ["E-2"] = "E2", ["E-3"] = "E3", ["S-3"] = "S3", ["B-1"] = "B1", ["H-6"] = "H6", ["TU-142"] = "TU", ["TU-160"] = "BJ", ["KJ-2000"] = "KJ", ["JF-17"] = "JF", UNK = "U" }
M.SIGLA = SIGLA
function M.sigla(q) return q[3] == 6 and "M" or SIGLA[q[1]] or q[1]:match "%-(%d%d?)%a?$" or "U" end
M.DY = { -.03, 0, .06, -.01, -.02, -.03, 0 }      -- altezza della sigla nel simbolo, per categoria: con le forme di pagina_righe.lua
M.LUNGO = 9      -- lettere del codice che stanno nella colonna
function M.trova(tipo, gen)
	if type(tipo) ~= "string" or tipo == "" then return { "UNK", "UNKNOWN TYPE", 7 } end
	if T[tipo] then return T[tipo] end
	for _, f in ipairs(FAM) do if tipo:match(f[1]) then return f[2] end end
	return { "UNK", tipo:upper():gsub("[^%w%-/ ]", " "):sub(1, 16), GEN[tonumber(gen) or -1] or 7 }      -- mai un codice inventato: UNK e il nome che da' DCS
end
-- Bande ECM (numeri di dso.lua, M.BANDE) su cui lavora ogni radar: DCS non le da', vengono da dso_lavoro/RICERCA_BANDE.md, dove ogni voce e' DOC (fonte pubblica) o STIMA. Chi non e' in quella tabella resta senza banda: la pagina scrive NO DATA, mai una banda inventata
local BANDA = { ["FAN SONG"] = { 4 }, ["LOW BLOW"] = { 6 }, ["FLAT FACE"] = { 2 }, ["SQUARE PAIR"] = { 5 }, ["TIN SHIELD"] = { 3 }, ["TALL KING"] = { 1 }, ["STRAIGHT FLUSH"] = { 4, 5 }, ["LAND ROLL"] = { 5, 7 }, ["FLAP LID"] = { 6, 7 }, ["BIG BIRD"] = { 3 }, ["CLAM SHELL"] = { 6, 7 },
	["FIRE DOME"] = { 6, 7 }, ["SNOW DRIFT"] = { 3 }, ["GAUNTLET"] = { 3, 8 }, ["HOT SHOT"] = { 7 }, ["AN/MPQ-53"] = { 4 }, ["AN/MPQ-46"] = { 6, 7 }, ["AN/MPQ-50"] = { 4 }, ["AN/MPQ-55"] = { 4 }, ["AN/MPQ-64"] = { 6 }, ["BLINDFIRE"] = { 8 }, ["GUN DISH"] = { 7 }, ["BOX SPRING"] = { 1 }, ["TALL RACK"] = { 1 }, ["DOG EAR"] = { 6 } }
local BANDA_COD = { ROLAND = { 8 }, GEPARD = { 3, 8 }, ["E-2"] = { 3 }, ["E-3"] = { 3 }, ["A-50"] = { 3 }, ["KJ-2000"] = { 3 } }
for _, k in ipairs { "TU-22M", "TU-95", "TU-142", "TU-160", "H-6", "S-3", "B-1", "B-52", "AH-64", "SH-60", "SU-25T" } do BANDA_COD[k] = false end      -- aerei che non sono caccia: la ricerca non li copre
function M.bande(chi)      -- elenco di bande, o nil se non si sa
	if chi[1] == "UNK" then return nil end; local b = BANDA_COD[chi[1]]; if b == nil then b = BANDA[chi[2]] end; if b == nil then b = chi[3] == 1 and { 6, 7 } or chi[3] == 5 and { 3 } or nil end      -- caccia I/J, navi E/F: STIMA della stessa tabella
	return b or nil
end
return M
