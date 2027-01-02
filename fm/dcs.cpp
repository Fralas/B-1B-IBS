// Collegamento del modello di volo con DCS (interfaccia ufficiale ED: API/include/FM). La fisica sta in modello.h.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#define EXPORT_ED_FM_PHYSICS_IMP extern "C" __declspec(dllexport)
#include <cstdarg>
#include <cstdio>
#include <cstring>
#include <string>
#include "FM/wHumanCustomPhysicsAPI_ImplementationDeclare.h"
#include "Cockpit/ccParametersAPI.h"
#include "modello.h"
#include "fili.h"
#include "danza.h"
#include <atomic>
#include <cstring>
#include "esca.h"
#include "terra.h"
#include "effetti.h"
#include "carrello.h"
#include "pod_camera.h"
#include "mouse.h"
#include "laser.h"
#include "nvg.h"
using namespace b1;

static Aereo A; static Ingresso I; static Vec vento;
static double spinta_su[3], contro[3], contatto[3], suolo = 0, quota_y = 0, barra_b_tasti = 0, barra_r_tasti = 0, pedali_tasti = 0, passo_manetta[2], motore_avvio[4], freno_tasti = 0, asse_freno = 0, asse_freno_sx = 0, asse_freno_dx = 0;
static bool aria_iniziale = false, tasti_b = false, tasti_r = false, tasti_p = false, manetta_toccata = false, valido = false;
static double comando_freccia_prima = -1;
static void giudica_danni(); static void danni_nulli();

#ifdef PROVA
static void nota(const char* f, ...) { static FILE* o = nullptr; if (!o) { char p[512]; std::snprintf(p, 512, "%s\\Saved Games\\DCS\\Logs\\B1B_FM.log", std::getenv("USERPROFILE")); o = std::fopen(p, "w"); } if (!o) return; va_list l; va_start(l, f); std::vfprintf(o, f, l); va_end(l); std::fputc('\n', o); std::fflush(o); }
#else
#define nota(...) ((void)0)
#endif

// ---------------- scambio con la cabina (parametri condivisi con avionica.lua)
struct Cabina {
	cockpit_param_api api{}; bool pronta = false;
	void apri() { if (pronta || !GetModuleHandleA("CockpitBase.dll")) return; api = ed_get_cockpit_param_api(); pronta = api.pfn_ed_cockpit_get_parameter_handle && api.pfn_ed_cockpit_update_parameter_with_number && api.pfn_ed_cockpit_parameter_value_to_number; }
	void* h(const char* n) { return pronta ? api.pfn_ed_cockpit_get_parameter_handle(n) : nullptr; }
	void metti(void*& p, const char* n, double v) { if (!p) p = h(n); if (p) api.pfn_ed_cockpit_update_parameter_with_number(p, v); }
	double leggi(void*& p, const char* n, double se_manca) { if (!p) p = h(n); double v = se_manca; if (p && api.pfn_ed_cockpit_parameter_value_to_number(p, v, false)) return v; return se_manca; }
} cab;
struct Voce { const char* nome; void* p; };
static Voce DATI[] = { {"B1BFM_FRECCIA",0},{"B1BFM_SLAT",0},{"B1BFM_FLAP",0},{"B1BFM_AEROFRENO",0},{"B1BFM_STAB",0},{"B1BFM_TIMONE",0},{"B1BFM_TRIM_ROLL",0},{"B1BFM_CARRELLO",0},{"B1BFM_BARRA_B",0},{"B1BFM_BARRA_R",0},
	{"B1BFM_PEDALI",0},{"B1BFM_MASSA",0},{"B1BFM_STALLO",0},{"B1BFM_FRECCIA_CMD",0},{"B1BFM_FLAP_CMD",0},{"B1BFM_CARRELLO_CMD",0},{"B1BFM_ALFA",0},{"B1BFM_KCAS",0},{"B1BFM_ATTIVO",0},{"B1BFM_TERRA",0},{"B1BFM_NZ",0},{"B1BFM_PARK",0},{"B1BFM_GAMMA",0},{"B1BFM_QUOTA",0},{"B1BFM_MACH",0},{"B1BFM_SUOLO",0},{"B1BFM_CAS_MS",0},{"B1BFM_BETA",0},{"B1BFM_ROLL",0},{"B1BFM_BECC",0},{"B1BFM_HDG",0},{"B1BFM_X",0},{"B1BFM_Z",0},{"B1BFM_VX",0},{"B1BFM_VY",0},{"B1BFM_VZ",0},{"B1BFM_VENTO_X",0},{"B1BFM_VENTO_Z",0},{"B1BFM_FRENO_SX",0},{"B1BFM_FRENO_DX",0},{"B1BFM_FUOCO1",0},{"B1BFM_FUOCO2",0},{"B1BFM_FUOCO3",0},{"B1BFM_FUOCO4",0},{"B1BFM_TEMP",0},{"B1BFM_PRESS",0},{"B1BFM_ALFA_LIM",0},{"B1BFM_VMIN",0},{"B1BFM_GND_SPLR",0} };
static Voce MOT[4][9]; static char NOMI[4][9][28];
// impianti (impianti.h): pressioni psi, galloni letti, tensioni e frequenze, livello 0 niente 1 batteria 2 emergenza 3 rete ridotta 4 tutto
static Voce IMPF[] = { {"B1BFM_PSI1",0},{"B1BFM_PSI2",0},{"B1BFM_PSI3",0},{"B1BFM_PSI4",0},{"B1BFM_HQTY1",0},{"B1BFM_HQTY2",0},{"B1BFM_HQTY3",0},{"B1BFM_HQTY4",0},{"B1BFM_GV1",0},{"B1BFM_GV2",0},{"B1BFM_GV3",0},{"B1BFM_GH1",0},{"B1BFM_GH2",0},{"B1BFM_GH3",0},{"B1BFM_EMERV",0},{"B1BFM_DCV",0},{"B1BFM_LIVELLO",0},{"B1BFM_APU1",0},{"B1BFM_APU2",0},
	{"B1BFM_BARRE",0},{"B1BFM_APUT1",0},{"B1BFM_APUT2",0},{"B1BFM_APUC1",0},{"B1BFM_APUC2",0},{"B1BFM_APUB1",0},{"B1BFM_APUB2",0},{"B1BFM_KW",0},{"B1BFM_MODO",0},{"B1BFM_BATF",0},{"B1BFM_BATA",0},{"B1BFM_DCV2",0},{"B1BFM_GKO",0},{"B1BFM_AUTO",0} };      // rete, APU, batterie; AUTO conta le richieste di avvio (dispari) e spegnimento (pari)
static int auto_n = 0; static bool auto_si = false;
static Voce ORI[] = { {"B1BCMD_EL_OFF",0},{"B1BCMD_APU",0},{"B1BCMD_ARIA",0},{"B1BCMD_CARR_ALT",0},{"B1BCMD_EST",0},{"B1BCMD_FERMA",0},{"B1BCMD_AUTO_SI",0} };
static Voce ORD[] = { {"B1BCMD_FRECCIA",0},{"B1BCMD_PARCHEGGIO",0},{"B1BCMD_AVVIO1",0},{"B1BCMD_AVVIO2",0},{"B1BCMD_AVVIO3",0},{"B1BCMD_AVVIO4",0},{"B1BCMD_TRIM_B",0},{"B1BCMD_TRIM_R",0},{"B1BCMD_TRIM_I",0},{"B1BCMD_STERZO_TAXI",0},{"B1BCMD_MANETTA1",0},{"B1BCMD_MANETTA2",0},{"B1BCMD_MANETTA3",0},{"B1BCMD_MANETTA4",0} };

// Interruttori di impianti.lua. Senza cabina valgono tutti 0 = condizione normale.
static Voce IMP[31] = { {"B1BCMD_SENZA1",0},{"B1BCMD_SENZA2",0},{"B1BCMD_SENZA3",0},{"B1BCMD_SENZA4",0},{"B1BCMD_SCARICO",0},{"B1BCMD_AUG_OFF",0},{"B1BCMD_SIS_OFF",0},{"B1BCMD_TRIM_NO",0},{"B1BCMD_TRIM_BS",0},{"B1BCMD_ALA_ALT",0},{"B1BCMD_CG_ERR",0},{"B1BCMD_TTO",0},{"B1BCMD_ANTISKID_OFF",0},{"B1BCMD_FRENO_EM",0},{"B1BCMD_FLAP_NO",0},{"B1BCMD_AF_RIENTRA",0},{"B1BCMD_IGN_OFF",0},{"B1BCMD_FARI",0},{"B1BCMD_ANTIGHIACCIO",0},{"B1BCMD_ESTINGUI",0},{"B1BCMD_VANI",0},{"B1BCMD_ROLL_LIM",0},{"B1BCMD_GUAD_FISSO",0},{"B1BCMD_LOCKUP",0},{"B1BCMD_MARGINE",0},{"B1BCMD_LUCI",0},{"B1BCMD_PRESA",0},{"B1BCMD_VANI_CHIUDI",0},{"B1BCMD_ANTICOLL",0},{"B1BCMD_LUCI_AR",0},{"B1BCMD_LUCE_SCIVOLO",0} };
// parti mobili che non toccano il volo, salvo la resistenza dei vani: portelli (corsa 4 s), presa per il rifornimento (3 s) - tempi stimati
static bool vano_aperto[3], presa_aperta = false; static double vano[3], presa = 0, presa_prima = 0, compressione[3], ugello[4], aletta[2];
static b1::Ruote ruote;      // carrello.h
static esca::Filo esca_; static int esca_tagli = 0;      // esca trainata: esca.h, comandi da avio/dso.lua
// Gli argomenti dell'esca passano dal thread della fisica a quello che disegna, e uscite() azzera l'array prima di riempirlo: chi disegna poteva copiarlo a meta'.
// Tre copie a rotazione, cosi' chi disegna prende sempre l'ultima finita. NOTA: non e' questo che faceva lampeggiare l'esca (provato: il lampeggio resta uguale); e' comunque giusto cosi'.
enum { ESCA_N = esca::ARG_FINE - esca::ARG };
static float esca_pub[3][ESCA_N] = {}; static std::atomic<unsigned> esca_giro{ 0 };
static void esca_pubblica() { unsigned g = (esca_giro.load(std::memory_order_relaxed) + 1) % 3; std::memcpy(esca_pub[g], esca_.arg, sizeof esca_pub[g]); esca_giro.store(g, std::memory_order_release); }
// Rifornimento in volo. DCS chiede ED_FM_CAN_ACCEPT_FUEL_FROM_TANKER prima di agganciare il boom, poi consegna i chili con ed_fm_refueling_add_fuel. Contatto = chili arrivati nell'ultimo secondo.
static const double PIENO_KG = 92794;      // M_fuel_max di aereo.lua
static std::atomic<double> ar_kg{ 0 }, ar_eta{ 99 }; static double ar_stacco = 0, ar_stacchi = 0; static bool ar_no = false; static std::atomic<long> ar_chiesto{ 0 }, ar_interrotto{ 0 };
static bool ar_pronto() { return presa > .98 && presa_aperta && ar_stacco <= 0 && !ar_no && A.carburante < PIENO_KG - 20; }
static void muovi_rifornimento(double dt) {
	static Voce no = { "B1BCMD_AR_NO", 0 }, st = { "B1BCMD_AR_STACCA", 0 }, m[] = { {"B1BFM_AR_STATO",0},{"B1BFM_AR_KG",0},{"B1BFM_AR_PORTA",0} }; ar_eta = std::min(99., ar_eta + dt); ar_stacco = std::max(0., ar_stacco - dt); if (!cab.pronta) return;
	ar_no = cab.leggi(no.p, no.nome, 0) > .5; double k = cab.leggi(st.p, st.nome, 0); if (k > ar_stacchi) ar_stacco = 5; ar_stacchi = k;      // AR_NO: nessun serbatoio aperto con posto. AR_STACCA conta i DISC: per 5 s (s) la presa rifiuta il boom
	cab.metti(m[0].p, m[0].nome, ar_eta < 1 ? 3 : ar_pronto() ? 2 : ar_stacco > 0 ? 4 : presa > .01 ? 1 : 0); cab.metti(m[1].p, m[1].nome, ar_kg); cab.metti(m[2].p, m[2].nome, presa);      // stato: 0 chiusa, 1 non pronta, 2 pronta, 3 contatto, 4 sgancio
#ifdef PROVA
	static double t = 0; if ((t += dt) >= 1) { t = 0; nota("rifornimento: presa %.2f pronto %d eta %.1f kg %.1f richieste %ld interruzioni %ld carb %.0f", presa, ar_pronto(), ar_eta.load(), ar_kg.load(), ar_chiesto.exchange(0), ar_interrotto.exchange(0), A.carburante); }
#endif
}
static int fari = 0; static float luci_pos = 0; static bool luci_nostre = false, anticoll = false; static float luci_ar = 0, luce_scivolo = 0; static double tempo_luci = 0;
static bool scarico = false, antiskid = true, freno_em = false; static int trim_no = 0, trim_bs = 0;
static bool origine = false, spostato = false; static double in0[3];      // origine che arretra sull'esca: muovi_origine
static double gamma_dcs = 0, prua = 0, pos_x = 0, pos_z = 0; static Vec vel, vento_mondo;      // assi del mondo: x nord, y su, z est
static int guasto_scas = 0;      // centraline SCAS guaste: bit 1,2 beccheggio, 4,8 rollio, 16,32 imbardata
// Coda circolare dei bersagli delle armi guidate GPS (JDAM, JSOW). avSimpleWeaponSystem passa a DCS un punto fisso a 10 km davanti all'aereo
// (visto nel registro il 27/12/2026: 10000 * direzione + quota + 7,77 m); con quel punto la bomba non sa dove sia il bersaglio. Scelta nostra:
// si aggancia la funzione esportata wAmmunitionGuided::assignTargetPoint di Weapons.dll e, per ogni bomba decisa dalla nostra avionica, si sostituisce
// quel punto con le coordinate del bersaglio programmato (assi del mondo di DCS: x nord, y quota, z est). L'avionica accoda un punto per ogni sgancio nei
// parametri ARM_X/Y/Z<j> (j = (N-1) % RINGE), con N = numero totale di ordini; qui se ne consuma UNO per ogni chiamata, in ordine (mira_consumato). Cosi'
// ogni bomba prende il proprio bersaglio anche quando DCS assegna i punti in blocco: salvo rapido in AUTO, o tutte insieme all'uscita dall'active pause.
// Prima un unico slot tenuto 150 ms faceva finire piu' bombe sullo stesso bersaglio (12 su 3, segnalato il 01/01/2027). Tutto vive nei parametri cockpit:
// non dipende dal passo del modello di volo, che in active pause e' fermo, e non scade nel tempo (regge una pausa di qualsiasi durata prima del rilascio).
// DCS chiama assignTargetPoint una volta per ogni arma guidata lanciata, percio' mira_consumato raggiunge sempre N. RINGE (32) >= carico massimo di armi
// guidate (24 JDAM), con margine. Se DCS cambia la funzione, l'aggancio non riesce e resta il comportamento precedente, senza danni.
typedef void (*P_ASSEGNA)(void*, const float*);
static P_ASSEGNA assegna_originale = nullptr;
static const int RINGE = 32;
static double mira_consumato = 0, mira_ultimo_n = 0;
static void assegna_nostro(void* arma, const float* punto) {
	if (cab.pronta) {
		static Voce vn = { "B1BCMD_ARM_N", 0 };
		static Voce vx[RINGE] = {}, vy[RINGE] = {}, vz[RINGE] = {}; static char nx[RINGE][16], ny[RINGE][16], nz[RINGE][16]; static bool pronti = false;
		if (!pronti) { pronti = true; for (int k = 0; k < RINGE; k++) { std::snprintf(nx[k], 16, "B1BCMD_ARM_X%d", k); std::snprintf(ny[k], 16, "B1BCMD_ARM_Y%d", k); std::snprintf(nz[k], 16, "B1BCMD_ARM_Z%d", k); vx[k].nome = nx[k]; vy[k].nome = ny[k]; vz[k].nome = nz[k]; } }
		double n = cab.leggi(vn.p, vn.nome, 0);
		if (n < mira_ultimo_n - .5) mira_consumato = 0;      // l'avionica e' ripartita (ricarica missione): N e' tornato indietro, si riparte dalla prima
		mira_ultimo_n = n;
		if (mira_consumato < n - .5) {      // c'e' un bersaglio in coda non ancora consumato: lo prende questa bomba, in ordine di sgancio
			int j = (int)(mira_consumato + .5) % RINGE;
			double x = cab.leggi(vx[j].p, vx[j].nome, 0), y = cab.leggi(vy[j].p, vy[j].nome, 0), z = cab.leggi(vz[j].p, vz[j].nome, 0);
			mira_consumato += 1;
			float nostro[3] = { (float)x, (float)y, (float)z };
			nota("mira: consumato %.0f di %.0f, DCS %.1f %.1f %.1f -> nostro %.1f %.1f %.1f", mira_consumato, n, punto[0], punto[1], punto[2], nostro[0], nostro[1], nostro[2]);
			assegna_originale(arma, nostro); return;
		}
	}
	assegna_originale(arma, punto);
}
static void aggancia_mira() {
	static bool fatto = false; if (fatto) return; HMODULE w = GetModuleHandleA("Weapons.dll"); if (!w) return; fatto = true;
	FARPROC f = GetProcAddress(w, "?assignTargetPoint@wAmmunitionGuided@@UEAAXAEBVVec3f@osg@@@Z"); if (!f) { nota("mira: assignTargetPoint non trovato"); return; }
	const int N = 15; unsigned char* t = (unsigned char*)VirtualAlloc(nullptr, 64, MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE); if (!t) return;
	std::memcpy(t, (const void*)f, N); t[N] = 0xFF; t[N + 1] = 0x25; std::memset(t + N + 2, 0, 4); *(void**)(t + N + 6) = (char*)f + N;
	DWORD vecchio; if (!VirtualProtect((void*)f, 32, PAGE_EXECUTE_READWRITE, &vecchio)) return;
	unsigned char* q = (unsigned char*)f; q[0] = 0xFF; q[1] = 0x25; std::memset(q + 2, 0, 4); *(void**)(q + 6) = (void*)&assegna_nostro; q[14] = 0x90;
	VirtualProtect((void*)f, 32, vecchio, &vecchio); FlushInstructionCache(GetCurrentProcess(), (void*)f, 32); assegna_originale = (P_ASSEGNA)t;
	nota("mira: aggancio assignTargetPoint %p", (void*)f);
}
static void fosforo() {      // visore notturno bianco o verde: avio/nvg.lua, nvg.h. Si aggancia solo la prima volta che qualcuno sceglie il bianco
	static Voce v = { "B1BCMD_NVG_BIANCO", 0 }; static bool provato = false; if (!cab.pronta) return; bool si = cab.leggi(v.p, v.nome, 0) > .5;
	if (si && !nvg::voce && !provato) { provato = true; const char* e = nvg::aggancia(GetModuleHandleA("PostEffects.dll")); nota("fosforo bianco: %s", e ? e : "agganciato"); }
	nvg::bianco = si && nvg::voce;
}
static void scambia_cabina(double dt) {
	cab.apri(); if (!cab.pronta) return; Comandi& c = A.c;
	// barra della velocita' minima del PFD: volo livellato all'incidenza limite (1,0 alfa_s, tesi Gates tab. 1), con ali, flap e slat del momento
	double alfa_max = A.limite_alfa() * RAD; Assetto minima = A.conf; minima.terra = false; double cl_max = std::max(.2, Aero::calcola(alfa_max, A.mach, minima, 999).cl), vmin = std::sqrt(2 * I.massa * G / (1.225 * S * cl_max));
	double v[] = { A.conf.freccia, A.conf.slat, A.conf.flap, A.conf.aerofreno, A.stab / RAD, A.timone, A.trim_r, A.conf.carrello * ruote.sana(), c.barra_b, c.barra_r, c.pedali, I.massa, A.stallo_avviso ? 1. : 0., c.freccia, (double)c.flap, c.carrello_giu ? 1. : 0., A.alfa / RAD, A.ias / KT, 1, I.terra ? 1. : 0., A.nz, c.parcheggio ? 1. : 0., gamma_dcs, I.quota, A.mach, suolo, A.ias, A.beta / RAD, I.roll, I.becc, prua, pos_x, pos_z, vel.x, vel.y, vel.z, vento_mondo.x, vento_mondo.z, c.freno_sx, c.freno_dx, A.m[0].incendio ? 1. : 0., A.m[1].incendio ? 1. : 0., A.m[2].incendio ? 1. : 0., A.m[3].incendio ? 1. : 0., I.T - 273.15, I.p, alfa_max / RAD, vmin / KT, A.a_terra_auto && c.aerofreno < .02 ? 1. : 0. };      // GND_SPLR: aperti dall'automatismo, non dalla leva
	for (int i = 0; i < (int)(sizeof v / sizeof *v); i++) cab.metti(DATI[i].p, DATI[i].nome, v[i]);
	static const char* K[9] = { "N1","N2","EGT","FF","PB","MANETTA","OLIO","OLIOQ","UG" };
	for (int e = 0; e < 4; e++) { Motore& m = A.m[e]; double w[9] = { m.n1_letto(), m.n2_letto(), m.egt_letta(), m.flusso, m.pb, m.manetta, m.olio, m.olio_quantita(), m.ugello }; for (int k = 0; k < 9; k++) { if (!MOT[e][k].nome) { std::snprintf(NOMI[e][k], 28, "B1BFM_%s%d", K[k], e + 1); MOT[e][k].nome = NOMI[e][k]; } cab.metti(MOT[e][k].p, MOT[e][k].nome, w[k]); } }
	{ Impianti& p = A.imp; double g = A.conf.carrello, u[] = { p.psi[0], p.psi[1], p.psi[2], p.psi[3], p.quantita(0, g), p.quantita(1, g), p.quantita(2, g), p.quantita(3, g), p.volt[0], p.volt[1], p.volt[2], p.hz[0], p.hz[1], p.hz[2], p.em_v, p.dc(), (double)p.livello, p.apu[0].n, p.apu[1].n,
		(double)p.barre(), p.apu[0].egt, p.apu[1].egt, p.apu[0].carica, p.apu[1].carica, (double)p.apu[0].blocco, (double)p.apu[1].blocco, p.kw, (double)p.modo, p.batteria, p.batteria_post, p.dc2(), (p.guasto_gen[0] ? 1. : 0.) + (p.guasto_gen[1] ? 2. : 0.) + (p.guasto_gen[2] ? 4. : 0.), (double)auto_n };
	  for (int i = 0; i < (int)(sizeof u / sizeof *u); i++) cab.metti(IMPF[i].p, IMPF[i].nome, u[i]); }
	{ double u[7]; for (int i = 0; i < 7; i++) { u[i] = cab.leggi(ORI[i].p, ORI[i].nome, 0); if (!std::isfinite(u[i])) u[i] = 0; } ComandiImp& k = A.ci; k.el_off = (int)u[0]; int ap = (int)u[1]; k.apu[0] = ap & 3; k.apu[1] = ap >> 2 & 3; k.aria = (int)u[2]; k.carrello_alt = u[3] > .5; k.est = (int)u[4]; int fe = (int)u[5]; for (int e = 0; e < 4; e++) if (fe >> e & 1) { A.m[e].acceso = A.m[e].avvio = false; A.imp.apu[e / 2].automatica = false; } auto_si = u[6] > .5; }
	double f = cab.leggi(ORD[0].p, ORD[0].nome, 0); if (f >= 15 && f != comando_freccia_prima) { comando_freccia_prima = f; c.freccia = lim(f, 15, 67.5); }
	static double parc = 0; double pk = cab.leggi(ORD[1].p, ORD[1].nome, 0); if (pk != parc) { parc = pk; c.parcheggio = pk > .5; }
	for (int e = 0; e < 4; e++) { double a = cab.leggi(ORD[2 + e].p, ORD[2 + e].nome, 0); if (a > .5 && motore_avvio[e] < .5 && !A.m[e].acceso) A.m[e].avvio = true; if (a < .5 && motore_avvio[e] > .5 && !A.m[e].luce && !A.imp.apu[e / 2].automatica) A.m[e].avvio = false; motore_avvio[e] = a; }      // interruttore tolto prima della fiamma: avviamento annullato
	for (int e = 0; e < 4; e++) { double k = cab.leggi(ORD[10 + e].p, ORD[10 + e].nome, 0); if (k) c.manetta[e] = lim(c.manetta[e] + k * dt * .15, 0, 1); }
	double w[31]; for (int i = 0; i < 31; i++) { w[i] = cab.leggi(IMP[i].p, IMP[i].nome, 0); if (!std::isfinite(w[i])) w[i] = 0; }
	for (int e = 0; e < 4; e++) c.senza[e] = w[e] > .5; scarico = w[4] > .5;
	int g = (int)w[5]; c.aug_b = !(g & 1); c.aug_r = !(g & 2); c.aug_y = !(g & 4); c.aug_sp = !(g & 8); c.smcs = !(g & 16); c.sis = (int)lim(w[6], 0, 2); trim_no = (int)w[7]; trim_bs = (int)lim(w[8], -1, 1);
	c.ala_alt = (int)lim(w[9], 0, 2); c.cg_err = lim(w[10], -15, 15); c.tto = w[11] > .5; antiskid = w[12] < .5; freno_em = w[13] > .5; c.flap_fermi = w[14] > .5; c.af_chiusi = w[15] > .5; if (c.af_chiusi) c.aerofreno = 0; c.accensione = w[16] < .5; fari = (int)lim(w[17], 0, 2); c.antighiaccio = w[18] > .5;
	int es = (int)w[19]; for (int e = 0; e < 4; e++) if ((es >> e & 1) && c.senza[e]) A.m[e].incendio = false;      // la scarica spegne solo a combustibile chiuso
	if (w[26] != presa_prima) { presa_prima = w[26]; presa_aperta = w[26] > .5; } if (w[27] > .5) vano_aperto[0] = vano_aperto[1] = vano_aperto[2] = false; c.roll_lim = w[21] > .5; c.guad_fisso = w[22] > .5; c.lockup = w[23] > .5; c.margine = w[24] > .5; luci_pos = (float)lim(w[25], 0, 1); luci_nostre |= luci_pos > 0;
	anticoll = w[28] > .5; luci_ar = (float)lim(w[29], 0, 1); luce_scivolo = (float)lim(w[30], 0, 1);
	{ static Voce ks = { "B1BCMD_SCAS_KO", 0 }, cs[3] = { {"B1BFM_SCAS_B",0},{"B1BFM_SCAS_R",0},{"B1BFM_SCAS_Y",0} }, sm = { "B1BFM_SMCS", 0 }; double k = cab.leggi(ks.p, ks.nome, 0); c.scas_ko = guasto_scas | (std::isfinite(k) ? (int)lim(k, 0, 63) : 0);      // centraline in linea per asse: 2, 1, 0
	  bool a[3] = { A.aug_b(), A.aug_r(), A.aug_y() }; for (int i = 0; i < 3; i++) cab.metti(cs[i].p, cs[i].nome, a[i] ? A.centraline(i) : 0); cab.metti(sm.p, sm.nome, A.smcs_attivo() ? 1. : 0.); }
	c.sterzo_taxi = cab.leggi(ORD[9].p, ORD[9].nome, 0) > .5;
}
// Cavetti sulla palpebra: accelerazione nel posto di pilotaggio (velocita' del mondo derivata, piu' la rotazione) e vibrazioni stimate da pressione dinamica, postbruciatore, stallo e rullaggio.
static fili::Fili cavi; static Voce CAVI[6] = { {"B1B_CORDA_SX_OSCILLA",0},{"B1B_CORDA_SX_MOLLEGGIO",0},{"B1B_CORDA_SX_TREMOLIO",0},{"B1B_CORDA_DX_OSCILLA",0},{"B1B_CORDA_DX_MOLLEGGIO",0},{"B1B_CORDA_DX_TREMOLIO",0} };
// Statuetta da cruscotto (danza.h): argomenti 2600-2608, tocco dal comando 4900 (avionica.lua conta i clic)
static danza::Statuetta ratto; static Voce STAT[danza::N] = { {"B1B_STAT_01_BACINO_LATO",0},{"B1B_STAT_01_BACINO_AVANTI",0},{"B1B_STAT_01_BACINO_GIRO",0},{"B1B_STAT_01_GONNA",0},{"B1B_STAT_01_TESTA_LATO",0},{"B1B_STAT_01_TESTA_AVANTI",0},{"B1B_STAT_01_POMPON",0},{"B1B_STAT_01_BRACCIO",0},{"B1B_STAT_01_CODA",0} };
static Voce STAT_TOCCO = { "B1BCMD_STAT_01_TOCCO", 0 }, STAT_LUCE = { "B1B_AV_RIF", 0 };
static double giro[4] = { 0, 0, 0, 1 };      // assetto: x y z w
// Effetti (effetti.h): tremori e oggetti liberi della cabina, argomenti 2640-2699; vapore, scie, fumo delle gomme
static eff::Effetti effetti; static Voce EFF[eff::NARG]; static float nuvola = -1, pioggia = -1; static double ruota_dcs[3];
static void muovi_effetti(double dt, double fx, double fy, double fz, double vt, double n, double pb, double guasto) {
	static Voce pr = { "B1BCMD_EFF_PROVA", 0 }; eff::Stato s; s.f = { fx, fy, fz }; s.V = std::sqrt(I.v.x * I.v.x + I.v.y * I.v.y + I.v.z * I.v.z); s.mach = A.mach; s.q = A.q; s.cl = A.cl; s.alfa = A.alfa; s.alfa_lim = A.alfa_lim; s.nz = A.nz; s.T = I.T; s.p = I.p;
	s.freccia = A.conf.freccia; s.slat = A.conf.slat; s.flap = A.conf.flap; s.carrello = A.conf.carrello; s.aerofreno = A.conf.aerofreno; s.vani = A.vani / 3; s.n1 = n; s.pb = pb; s.guasto = guasto; s.terra = I.terra; s.antiskid = antiskid && !freno_em; s.vt = vt;
	s.freno[1] = A.c.freno_sx; s.freno[2] = A.c.freno_dx; for (int k = 0; k < 3; k++) s.contatto[k] = contatto[k]; s.nuvola = nuvola; s.pioggia = pioggia; if (cab.pronta) effetti.prova = (int)lim(cab.leggi(pr.p, pr.nome, 0), 0, 6);
	eff::Posa a; a.p = { pos_x, quota_y, pos_z }; for (int i = 0; i < 4; i++) a.q[i] = giro[i]; effetti.passo(dt, s, a, { vento_mondo.x, vento_mondo.y, vento_mondo.z });
	if (cab.pronta) for (int i = 0; i < eff::NARG; i++) cab.metti(EFF[i].p, EFF[i].nome = eff::ARG[i].nome, effetti.uscita(i));
#ifdef PROVA
	static double t = 0; static int toccava = 0; for (int k = 0; k < 3; k++) if (effetti.scie.emette[k] > .05 && !(toccava >> k & 1)) { toccava |= 1 << k; nota("effetti: gomma %d fumo %.2f vt=%.1f N=%.0f ruota nostra %.1f DCS %.2f bagnato %.2f", k, effetti.scie.emette[k], vt, contatto[k], effetti.scie.giri[k], ruota_dcs[k], effetti.scie.bagnato); } else if (contatto[k] < 100) toccava &= ~(1 << k);
	if ((t -= dt) <= 0) { t = 1; auto& l = effetti.scie.lisce; nota("effetti: vib %.2f UR %.2f nuvola %.2f pioggia %.2f | ala %.2f cono %.2f radice %.2f punta %.2f flap %.2f | bagnato %.2f ruote DCS %.2f %.2f %.2f prova %d", effetti.vib.tutto, effetti.ur, nuvola, pioggia, l.ala, l.cono, l.radice, l.punta, l.bordo_flap, effetti.scie.bagnato, ruota_dcs[0], ruota_dcs[1], ruota_dcs[2], effetti.prova); }
#endif
}
void ed_fm_set_clouds_density(const atmo_clouds_and_precipation& i) { nuvola = i.density; pioggia = i.precipation; }
// Scie disegnate da DCS come "vortici LERX". L'interfaccia garantisce solo 0 e 1 (sinistra, destra): gli altri numeri sono da provare in gioco. Se DCS ne accetta solo due, mettere QUANTE = 2.
bool ed_fm_LERX_vortex_update(unsigned idx, LERX_vortex& out) {
	const unsigned QUANTE = eff::NS; if (idx >= QUANTE) return false; static LERX_vortex_spline_point P[eff::NS][eff::Scia::N]; const eff::Scia& s = effetti.scie.s[idx]; out.version = 1; out.spline_point_size_in_bytes = sizeof(LERX_vortex_spline_point);
	if (s.n < 2) { out.spline = nullptr; out.spline_points_count = 0; out.opacity = 0; return true; } double L = 0;
	for (int i = 0; i < s.n; i++) { const eff::Punto& k = s.k[i]; P[idx][i] = { { (float)k.p.x, (float)k.p.y, (float)k.p.z }, { (float)k.v.x, (float)k.v.y, (float)k.v.z }, (float)k.r, (float)lim(k.o, 0, 1) }; if (i) L += std::fabs(k.p.x - s.k[i - 1].p.x); }
	out.spline = P[idx]; out.spline_points_count = s.n; out.opacity = (float)lim(s.opacita, 0, 1); out.explosion_start = (float)(L * .7); return true;
}
static double momento = 0; static double scarto_cg() { return I.massa > 1000 ? momento / I.massa : 0; }      // momento: kg m aggiunti con la coppia di masse
static void muovi_cavi(double dt) {
	static Vec v0, w0; static bool prima = true; if (!valido) return; if (prima) { v0 = vel; w0 = I.w; prima = false; }
	double a[3] = { (vel.x - v0.x) / dt, (vel.y - v0.y) / dt + 9.80665, (vel.z - v0.z) / dt }; Vec dw = { (I.w.x - w0.x) / dt, (I.w.y - w0.y) / dt, (I.w.z - w0.z) / dt }; v0 = vel; w0 = I.w;
	double x = giro[0], y = giro[1], z = giro[2], w = giro[3];      // dal mondo al velivolo: trasposta della rotazione
	double fx = (1 - 2 * (y * y + z * z)) * a[0] + 2 * (x * y + w * z) * a[1] + 2 * (x * z - w * y) * a[2], fy = 2 * (x * y - w * z) * a[0] + (1 - 2 * (x * x + z * z)) * a[1] + 2 * (y * z + w * x) * a[2], fz = 2 * (x * z + w * y) * a[0] + 2 * (y * z - w * x) * a[1] + (1 - 2 * (x * x + y * y)) * a[2];
	double r = 18 - (I.cg.x - scarto_cg()); fx -= (I.w.y * I.w.y + I.w.z * I.w.z) * r; fy += (dw.z + I.w.x * I.w.y) * r; fz += (-dw.y + I.w.x * I.w.z) * r;      // cabina circa 18 m davanti all'origine
	double vt = std::sqrt(vel.x * vel.x + vel.z * vel.z), n = 0, pb = 0; for (auto& m : A.m) { n = std::max(n, m.n1); pb = std::max(pb, m.pb); }
	double guasto = 0; for (auto& m : A.m) guasto = std::max(guasto, m.vibra * (m.usura > .15)); double vib = 1.5 * guasto + .12 * n + .25 * pb + .9 * lim(A.q / 60000, 0, 1.2) + (I.terra ? 1.6 * lim(vt / 70, 0, 1) : 0) + (A.stallo_avviso && !I.terra ? 2.2 : 0) + (I.terra ? 0 : .8 * A.conf.aerofreno + .5 * A.conf.carrello);
	cavi.passo(dt, { fx, fy, fz }, vib); if (cab.pronta) for (int i = 0; i < 6; i++) cab.metti(CAVI[i].p, CAVI[i].nome, cavi.uscita(i));
	static double clic0 = 0; danza::Spinta u; u.x = fx; u.y = fy; u.z = fz; u.vib = vib; u.rullo = I.terra ? vt : 0;
	if (cab.pronta) { double c = cab.leggi(STAT_TOCCO.p, STAT_TOCCO.nome, 0); if (c > clic0) ratto.tocca(c - clic0); clic0 = c; u.luce = lim((cab.leggi(STAT_LUCE.p, STAT_LUCE.nome, .1) - .1) / .9, 0, 1); }
	ratto.passo(dt, u); if (cab.pronta) for (int i = 0; i < danza::N; i++) cab.metti(STAT[i].p, STAT[i].nome, ratto.uscita(i));
	muovi_effetti(dt, fx, fy, fz, vt, n, pb, guasto);
}
// Raccoglitori di comandi separati per posto: "B-1B_IBS" (pilota e copilota), "B-1B_IBS_DSO", "B-1B_IBS_OSO" (entry.lua). DCS carica da solo il primo; al cambio di posto si usano le funzioni pubbliche di WorldGeneral.dll.
// Il profilo del posto lasciato si toglie, altrimenti i suoi tasti potrebbero restare attivi sotto quello nuovo. Solo dal filo principale: dietro c'e' il Lua dell'interfaccia.
#pragma comment(lib, "user32.lib")
static int profilo = 0; static bool profili_guasti = false;      // 0 davanti, 1 DSO, 2 OSO
static const char* const PROFILI[3] = { "B-1B_IBS", "B-1B_IBS_DSO", "B-1B_IBS_OSO" };
static DWORD filo_finestra() { static DWORD id = 0; if (!id) EnumWindows([](HWND h, LPARAM p) -> BOOL { DWORD q; DWORD t = GetWindowThreadProcessId(h, &q); char c[32]; if (q == GetCurrentProcessId() && IsWindowVisible(h) && GetClassNameA(h, c, 32) && !std::strcmp(c, "DCS")) { *(DWORD*)p = t; return FALSE; } return TRUE; }, (LPARAM)&id); return id; }
static void cambia_profilo(int nuovo) {
	struct Testo_ { char c[16]; size_t n, cap; }; typedef void*(*Prendi)(); typedef bool(*Crea)(void*, const Testo_&, const char*); typedef void(*Togli)(void*, const Testo_&); static Prendi prendi; static Crea crea; static Togli togli; static char cart[600];
	if (profili_guasti || nuovo == profilo) return;
	if (!prendi) { HMODULE w = GetModuleHandleA("WorldGeneral.dll"); if (w) { prendi = (Prendi)GetProcAddress(w, "?get@InputLuaBinder@@SAPEAV1@XZ"); crea = (Crea)GetProcAddress(w, "?createUnitLayerAndSetOnTop@InputLuaBinder@@QEAA_NAEBV?$basic_string@D@ed@@PEBD@Z"); togli = (Togli)GetProcAddress(w, "?removeUnitLayer@InputLuaBinder@@QEAAXAEBV?$basic_string@D@ed@@@Z"); }
		HMODULE io; GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, (LPCSTR)&cambia_profilo, &io); DWORD n = GetModuleFileNameA(io, cart, 500); for (int k = 0; k < 2 && n; k++) { while (n && cart[n] != '\\' && cart[n] != '/') n--; cart[n] = 0; }      // ...\B-1B_IBS\bin\x.dll -> ...\B-1B_IBS
		if (!prendi || !crea || !togli || !cart[0]) { profili_guasti = true; nota("profili: funzioni non trovate"); return; } }
	auto testo = [](const char* s) { Testo_ t{}; t.n = std::strlen(s); t.cap = 15; std::memcpy(t.c, s, t.n); return t; };      // tutti i nomi hanno al piu' 12 lettere
	char p[640]; std::snprintf(p, sizeof p, "%s/Input%s", cart, nuovo == 1 ? "/DSO" : nuovo == 2 ? "/OSO" : ""); Testo_ a = testo(PROFILI[nuovo]), b = testo(PROFILI[profilo]); bool ok = false;
	__try { void* o = prendi(); if (o && (ok = crea(o, a, p))) togli(o, b); } __except (EXCEPTION_EXECUTE_HANDLER) { profili_guasti = true; }
	nota("profili: da %s a %s, riuscito=%d guasto=%d", PROFILI[profilo], PROFILI[nuovo], ok, profili_guasti); if (ok) profilo = nuovo; else profili_guasti = true;
}
static void segui_posto(double dt) {
	typedef unsigned(*F)(); static F f = nullptr; static double t = 0; if ((t -= dt) > 0 || profili_guasti || !cab.pronta) return; t = .1;
	if (!f) f = (F)GetProcAddress(GetModuleHandleA("CockpitBase.dll"), "?c_get_player_crew_index@cockpit@@YAIXZ"); if (!f) { profili_guasti = true; return; }
	unsigned i = f(); if (i > 3) return; int v = i == 2 ? 1 : i == 3 ? 2 : 0; if (v == profilo) return;
	if (GetCurrentThreadId() != filo_finestra()) { nota("profili: filo diverso da quello della finestra"); profili_guasti = true; return; } cambia_profilo(v);
}
// Radio e intelligenza artificiale. Gli apparati creati dal solo Lua non diventano mai "il comunicatore in uso" di DCS: le chiamate del menu radio partono a schermo ma nessuno le sente (provato il 31/12/2026: muti tanker e AWACS).
// Le mod con la radio funzionante (A-4E, UH-60L, AH-6J) lo fanno da una DLL con le funzioni pubbliche di CockpitBase.dll: qui le stesse, cercate per nome. avionica.lua passa l'indirizzo della radio con cui si trasmette (dev.link).
// L'indirizzo si usa solo se li' c'e' la tabella di avDefaultLuaRadio, cioe' se e' una radio viva; se manca una funzione non si fa nulla.
static bool radio_guasta = false; static double radio_fatta = 0;
static void segui_radio(double dt) {
	typedef void*(*Com)(void*); typedef void(*Uso)(void*); typedef void(*Acc)(void*, bool); typedef bool(*Si)(const void*); static Com com; static Uso uso; static Acc corrente, acceso, tx, rx; static Si si, si_tx, si_rx, ha; static char *b0, *b1, *ve, *vc, *vl; static void *p1, *p2; static double t = 0;
	if (radio_guasta || !cab.pronta || (t -= dt) > 0) return; t = .25;
	double a = cab.leggi(p1, "B1BCMD_RADIO_PTR", 0), on = cab.leggi(p2, "B1BCMD_RADIO_ON", 0); double chi = on > .5 ? a : 0; if (chi == radio_fatta || a < 65536) return;
	if (GetCurrentThreadId() != filo_finestra()) { nota("radio: filo diverso da quello della finestra"); radio_guasta = true; return; }
	if (!com) { HMODULE m = GetModuleHandleA("CockpitBase.dll"); if (!m) return; auto f = [&](const char* n) { return GetProcAddress(m, n); }; b0 = (char*)m; b1 = b0 + ((IMAGE_NT_HEADERS*)(b0 + ((IMAGE_DOS_HEADER*)b0)->e_lfanew))->OptionalHeader.SizeOfImage;
		com = (Com)f("?getCommunicator@avBaseRadio@cockpit@@QEAAAEAVavCommunicator@2@XZ"); uso = (Uso)f("?setAsCurrent@avCommunicator@cockpit@@QEAAXXZ"); corrente = (Acc)f("?setElecPower@avBaseRadio@cockpit@@UEAAX_N@Z"); acceso = (Acc)f("?setOnOff@avCommunicator@cockpit@@QEAAX_N@Z");
		tx = (Acc)f("?setTransmitterOnOff@avCommunicator@cockpit@@QEAAX_N@Z"); rx = (Acc)f("?setReceiverOnOff@avCommunicator@cockpit@@QEAAX_N@Z"); si = (Si)f("?isOn@avCommunicator@cockpit@@QEBA_NXZ"); si_tx = (Si)f("?isTransmitterOn@avCommunicator@cockpit@@QEBA_NXZ"); si_rx = (Si)f("?isReceiverOn@avCommunicator@cockpit@@QEBA_NXZ"); ha = (Si)f("?getElecPower@avBaseRadio@cockpit@@UEBA_NXZ");
		ve = (char*)f("??_7avDefaultLuaRadio@cockpit@@6BavBasicElectric@1@@"); vc = (char*)f("??_7avDefaultLuaRadio@cockpit@@6BccContextRelatedObject@1@@");      vl = (char*)f("??_7avDefaultLuaRadio@cockpit@@6BavLuaRegistrable@1@@");      // tabelle delle parti dell'oggetto: inizio, parte elettrica, parte Lua (quella di dev.link)
		if (!ve || !vc || !vl || !com || !uso || !corrente || !acceso || !tx || !rx || !si || !si_tx || !si_rx || !ha) { radio_guasta = true; nota("radio: funzioni di CockpitBase non trovate"); return; } }
	void *a_ = (void*)(uintptr_t)a, *r = a_; int v[8]{}, passo = 0;
	__try { char* vt = *(char**)r; if (vt != vl) { nota("radio: %p non e' una avDefaultLuaRadio (tabella CockpitBase+%llx)", r, (unsigned long long)(vt - b0)); radio_fatta = chi; return; }
		for (int k = 1; k < 32 && vt != vc; k++) if (((char**)a_)[-k] == vc) { r = (char*)a_ - 8 * k; vt = vc; } if (vt != vc) { nota("radio: inizio dell'oggetto non trovato"); radio_fatta = chi; return; }
		char* e = nullptr; for (int k = 1; k < 256 && !e; k++) if (((char**)r)[k] == ve) e = (char*)r + 8 * k; if (!e) { nota("radio: parte elettrica non trovata"); radio_fatta = chi; return; }
		void* c = com(r); passo = 1; v[0] = ha(e); passo = 2; v[1] = si(c); v[2] = si_tx(c); v[3] = si_rx(c); passo = 3;
		if (chi) { corrente(e, true); passo = 4; acceso(c, true); passo = 5; tx(c, true); rx(c, true); passo = 6; uso(c); passo = 7; } else acceso(c, false);
		v[4] = ha(e); v[5] = si(c); v[6] = si_tx(c); v[7] = si_rx(c); passo = 9; } __except (EXCEPTION_EXECUTE_HANDLER) { radio_guasta = true; }
	radio_fatta = chi; nota("radio: %p accesa=%d | prima corrente=%d on=%d tx=%d rx=%d | dopo %d %d %d %d | passo=%d guasto=%d", r, chi != 0, v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7], passo, radio_guasta);
}
static void lascia_profilo() {      // fine missione: DCS toglie da solo il profilo del pilota, il nostro no
	if (profilo && !profili_guasti && GetCurrentThreadId() == filo_finestra()) cambia_profilo(0); profilo = 0; profili_guasti = false; radio_guasta = false; radio_fatta = 0;
}
// PROVA telecamera del pod: ccGunCamera riprende per circa 10 s dopo l'evento gun_cam_start. Lo si manda con la funzione pubblica di CockpitBase.dll, cercata per nome; se manca non si fa nulla.
// Il testo di ED ha la forma di std::string (16 byte interni, lunghezza, capienza); la lista di parametri e' vuota.
struct Testo { char c[16]; size_t n, cap; }; static bool camera_guasta = false;
static void evento(const char* s) {
	typedef void(*F)(const Testo&, const void*); static F f = nullptr; if (camera_guasta) return;
	if (!f) { HMODULE m = GetModuleHandleA("CockpitBase.dll"); f = m ? (F)GetProcAddress(m, "?distribute_global_event@cockpit@@YAXAEBV?$basic_string@D@ed@@AEBV?$HeapVector@UDynamicParam@Graphics@@@@@Z") : nullptr; if (!f) { camera_guasta = true; return; } }
	Testo t{}; t.n = std::strlen(s); t.cap = 15; if (t.n > 15) return; std::memcpy(t.c, s, t.n); alignas(16) char vuota[64]{};
	__try { f(t, vuota); } __except (EXCEPTION_EXECUTE_HANDLER) { camera_guasta = true; }
}
#ifdef PROVA
// Solo diagnosi e solo in sola lettura, con posizioni valide per questa versione di DCS: stato di chi ascolta gun_cam_start.
static void guarda_camera() {
	char* b = (char*)GetModuleHandleA("CockpitBase.dll"); if (!b) return; int n = 0;
	__try {
		char* fine = *(char**)(b + 0x65c378); int giri = 0;
		for (char* q = *(char**)fine; q != fine && giri++ < 5000; q = *(char**)q) {
			if (*(size_t*)(q + 0x20) != 13 || std::memcmp(q + 0x10, "gun_cam_start", 13)) continue;
			for (char** e = *(char***)(q + 0x48); e != *(char***)(q + 0x50) && n < 8; e++, n++) { char* o = *e; if (!o) continue; bool lei = *(char**)o == b + 0x561380 || *(void***)o == pod::copia + 1;
				if (!lei) { nota("camera: ascolta altro %p", (void*)(*(char**)o - b)); continue; }
				nota("camera: attiva=%d inizio=%.1f passo=%.3f durata=%.1f ultimo=%d indice=%d base=%d limite=%d fps=%d modo=%d stato=%d prop=%.2f campo=%.3f", *(unsigned char*)(o + 0x660), *(double*)(o + 0x668), *(double*)(o + 0x670), *(double*)(o + 0x6b0), *(int*)(o + 0x6b8), *(int*)(o + 0x6bc), *(int*)(o + 0x6c0), *(int*)(o + 0x6c4), *(int*)(o + 0x678), *(int*)(o + 0x6d8), *(int*)(o + 0x3a0), *(float*)(o + 0x690), *(float*)(o + 0x68c)); }
		}
		if (!n) nota("camera: nessuno ascolta gun_cam_start (voci %d)", giri);
	} __except (EXCEPTION_EXECUTE_HANDLER) { nota("camera: lettura fallita"); }
}
#endif
// Puntamento: il punto guardato arriva dall'avionica; ORIENTA = 0 (opzione del modulo) toglie l'aggancio e lascia la telecamera fissa
static double passo_mira = 0;
static void mira_pod(double dt) {
	static Voce v[] = { {"B1BCMD_POD_ORIENTA",0},{"B1BCMD_POD_X",0},{"B1BCMD_POD_Y",0},{"B1BCMD_POD_Z",0},{"B1BCMD_POD_CAMPO",0}, {"B1BCMD_POD_SENSORE",0}, {"B1BCMD_POD_PROVA",0}, {"B1BCMD_POD_N",0}, {"B1BCMD_POD_RITMO",0} }, s = { "B1BFM_POD_ORIENTA", 0 }; static double t = 0, eta = 9; static pod::Filo filo; if (!cab.pronta) return; passo_mira = filo.T;
	double w[9]; for (int i = 0; i < 9; i++) { w[i] = cab.leggi(v[i].p, v[i].nome, 0); if (!std::isfinite(w[i])) w[i] = 0; } bool si = w[0] > .5; pod::ritmo = w[8] <= -10 ? (int)w[8] : 0; const double o[3] = { pos_x, quota_y, pos_z };
	pod::punta(filo.passo(dt, o, { w[1], w[2], w[3], w[4], si && w[4] > 0 && w[6] != 4, w[5] == 11 || w[5] == 13 ? (int)w[5] : 1, (int)w[6] }, w[7]));
	if ((t -= dt) <= 0) { t = .1; if (si) pod::aggancia(); else pod::lascia(); }      // la telecamera nasce con la cabina e cambia oggetto: si riprova spesso, l'immagine deve essere subito quella giusta
	static long prima = 0; long n = pod::applicate; eta = n != prima ? 0 : eta + dt; prima = n; cab.metti(s.p, s.nome, pod::rifiutata ? -1 : eta < .5 ? 1 : 0);
}
static void camera_pod(double dt) {      // un inizio mandato mentre riprende ancora fa tornare indietro il contatore dei fotogrammi e congela l'immagine: serve sempre una fine in mezzo
	// La ripresa di DCS dura 10 s: si aspetta la sua fine naturale e si riparte a 10,15. La fine anticipata a 9,8 s con inizio 2 centesimi dopo (consegna retro) e' tolta: immagine nera o ferma (visto in volo il 25/12).
	// Nel breve vuoto fra una ripresa e l'altra si chiede a DCS di tenere l'ultima immagine.
	static const double DURA = 10.15; static Voce v = { "B1BCMD_CAMERA", 0 }, g = { "B1BFM_CAMERA", 0 }; static int prima = 0; static double t = 0; static bool avviata = false; if (!cab.pronta) return;
	int m = (int)lim(cab.leggi(v.p, v.nome, 0), 0, 2); t -= dt; if (m != prima) { if (prima) evento("gun_cam_end"); prima = m; t = 0; avviata = false; }
	bool rifa = m && t <= 0; if (rifa) { evento("gun_cam_start"); t = DURA; } pod::tieni = m && avviata && (t < .3 || t > DURA - .3); if (m && t < DURA - .5) avviata = true;
	cab.metti(g.p, g.nome, camera_guasta ? -1 : m);
#ifdef PROVA
	static double td = 0; if ((td -= dt) <= 0) { td = 1; guarda_camera(); { int n = pod::ntr.exchange(0); if (n > 220) n = 220; if (n > 0) { static char riga[240]; std::memcpy(riga, pod::tr, n); riga[n] = 0; nota("traccia: %s", riga); } } nota("camera: orientata %ld volte, rifiutata=%d %s, posto %.1f %.1f %.1f, aereo %.1f %.1f %.1f", pod::applicate.load(), pod::rifiutata, pod::perche, pod::posto[0], pod::posto[1], pod::posto[2], pos_x, quota_y, pos_z); nota("camera: chiesta 0:%ld 1:%ld 8:%ld altro:%ld disegnata %ld vive %ld passo %.4f sensore %d prova %d", pod::chieste[0].load(), pod::chieste[1].load(), pod::chieste[2].load(), pod::chieste[3].load(), pod::disegnate.load(), pod::vive.load(), passo_mira, pod::mira[pod::giro_ & 1].sensore, pod::mira[pod::giro_ & 1].prova); }
#endif
}
// Autopilota: avionica.lua decide i modi, qui arrivano numeri. Riferimenti: radianti, metri, Mach, m/s calibrati.
static Voce AFC[] = { {"B1BCMD_AP_B",0},{"B1BCMD_AP_B_RIF",0},{"B1BCMD_AP_R",0},{"B1BCMD_AP_R_RIF",0},{"B1BCMD_AP_AT",0},{"B1BCMD_AP_AT_RIF",0} };
static void scambia_afcs() {
	if (!cab.pronta) return; double w[6]; for (int i = 0; i < 6; i++) { w[i] = cab.leggi(AFC[i].p, AFC[i].nome, 0); if (!std::isfinite(w[i])) return; }
	Auto& a = A.ap; a.b = (int)lim(w[0], 0, 5); a.b_rif = w[1]; a.r = (int)lim(w[2], 0, 2); a.r_rif = lim(w[3], -60 * RAD, 60 * RAD); a.at = (int)lim(w[4], 0, 2); a.at_rif = w[5];
}
static int trim_tasti[3];
static double trim_cab(int i) { return cab.pronta ? cab.leggi(ORD[6 + i].p, ORD[6 + i].nome, 0) : 0; }

// ---------------- simulazione
// Serbatoi: quanto c'e' in ognuno lo decide avio/combustibile.lua (B1BCMD_SERB_...), qui ogni libbra sta al suo posto e DCS ricalcola peso, baricentro e inerzie.
// x = -braccio in piedi * 0,3048 (gli stessi di combustibile.lua, s), z a meta' del serbatoio (s). La quota totale e' sempre quella del modello: dalla cabina si prende solo la divisione.
struct Serbatoio { const char* nome; double cap, braccio, z; };
static const Serbatoio SERB[8] = { { "B1BCMD_SERB_F1", 33224, -36, 0 }, { "B1BCMD_SERB_F2", 37970, -17, 0 }, { "B1BCMD_SERB_F3", 25000, 15, 0 }, { "B1BCMD_SERB_F4", 52209, 30, 0 }, { "B1BCMD_SERB_WL", 17086, 3, -8 }, { "B1BCMD_SERB_WR", 17086, 3, 8 }, { "B1BCMD_SERB_ML", 11000, -9, -1 }, { "B1BCMD_SERB_MR", 11000, -9, 1 } };
static double carburante_in_dcs = 0, serb_q[8], serb_in_dcs[8], serb_x[8], serb_z[8]; static int guasto_comb = 0;      // guasto_comb: 1, 2 canali FCGMS, 4 pompa del serbatoio 4, 8 perdita dall'ala sinistra
static const bool STEINER = true;                        // DCS aggiunge da solo il trasporto d'inerzia (verificato in DCS il 28/12/2026 sulla riga "massa=" del registro)
static const double KP2 = 10;                            // raggio d'inerzia proprio di un serbatoio al quadrato, m2 (s)
static const double SCARICO = 3800 / 2.20462 / 60, PERDITA = 25 / 2.20462;      // scarico rapido 3800 lb/min [video della visita guidata]; perdita 25 lb/s (s, uguale a combustibile.lua)
static void leggi_serbatoi() {
	static Voce v[8], x = { "B1BFM_CG_X", 0 }, k = { "B1BFM_COMB_KO", 0 }; if (!cab.pronta) return; double q[8], t = 0; for (int i = 0; i < 8; i++) { v[i].nome = SERB[i].nome; q[i] = cab.leggi(v[i].p, v[i].nome, 0); if (!std::isfinite(q[i]) || q[i] < 0) q[i] = 0; t += q[i]; }
	if (t > 1) for (int i = 0; i < 8; i++) serb_q[i] = q[i]; cab.metti(x.p, x.nome, I.cg.x - scarto_cg()); cab.metti(k.p, k.nome, guasto_comb);
}
static void muovi_parti(double dt) {
	tempo_luci = std::fmod(tempo_luci + dt, 1000); { double p = presa; presa = verso(presa, presa_aperta, dt / 3 * A.imp.dentro()); A.imp.usa_dentro(A.attrito(p, presa, dt, 1, .4)); } 
	double vs = vel.x * (1 - 2 * (giro[1] * giro[1] + giro[2] * giro[2])) + vel.z * 2 * (giro[0] * giro[2] - giro[3] * giro[1]);      // velocita' sul terreno in avanti: col vento a terra le ruote restano ferme
	for (int k = 0; k < 3; k++) { bool era = ruote.rotta[k]; ruote.carico(dt, k, contatto[k]); if (!era && ruote.rotta[k]) nota("gamba %d rotta: %.0f N", k, contatto[k]); ruote.passo(dt, k, compressione[k], contatto[k] > 100, vs, I.v.x, A.conf.carrello); contro[k] = ruote.annulla(k, contatto[k] > 0 ? spinta_su[k] : 0); compressione[k] = 0; }
	for (int e = 0; e < 4; e++) ugello[e] = lim(A.m[e].ugello * (1 + .43 * A.m[e].pb), 0, 1);      // lo stesso ugello dello strumento; a postbruciatore pieno il disegno e' tutto aperto
	aletta[0] = A.aletta[0]; aletta[1] = A.aletta[1];      // alette SMCS: le muove il modello (flessione della fusoliera), solo a ruotino retratto e con lo SCAS inserito
}
// Squadra di terra: carrelli di corrente e aria, tubi, cavo, avieri (terra.h, esterno_terra.py). Lua chiede il servizio, qui la squadra lo collega e dice quando c'e' davvero.
static terra::Squadra squadra; static float terra_pub[3][terra::N] = {}; static std::atomic<unsigned> terra_giro{ 0 };
static void terra_pubblica() { unsigned g = (terra_giro.load(std::memory_order_relaxed) + 1) % 3; std::memcpy(terra_pub[g], squadra.arg, sizeof terra_pub[g]); terra_giro.store(g, std::memory_order_release); }
static void muovi_squadra(double dt) {
	static Voce v[] = { {"B1BCMD_GPU",0},{"B1BCMD_GCA",0},{"B1BCMD_SQUADRA",0} }, m[] = { {"B1BFM_SQUADRA",0},{"B1BFM_GPU_OK",0},{"B1BFM_GCA_OK",0} }; if (!cab.pronta || !valido) return;
	bool w[3]; for (int i = 0; i < 3; i++) { double x = cab.leggi(v[i].p, v[i].nome, 0); w[i] = std::isfinite(x) && x > .5; }
	squadra.passo(dt, w[0], w[1], w[2], I.terra, std::sqrt(vel.x * vel.x + vel.z * vel.z), ruote.corsa); terra_pubblica();
	cab.metti(m[0].p, m[0].nome, squadra.via ? 2 : 1); cab.metti(m[1].p, m[1].nome, squadra.gpu.vivo); cab.metti(m[2].p, m[2].nome, squadra.gca.vivo);
}
// I missili di DCS puntano l'ORIGINE dell'aereo. Con l'esca tutta fuori modello, cabina, teste e baricentro si spostano 46 m avanti rispetto all'origine, che cosi' cade sull'esca: decide avionica.lua (B1BCMD_ORIGINE), qui il baricentro e la telecamera del pod.
static const double ORIGINE = 46;
static void muovi_origine() {
	static Voce v = { "B1BCMD_ORIGINE", 0 }; if (!cab.pronta) return; double k = cab.leggi(v.p, v.nome, 0); origine = std::isfinite(k) && k > .5 && !I.terra;
	double s = origine ? ORIGINE : 0, x = giro[0], y = giro[1], z = giro[2], w = giro[3]; pod::scarto[0] = (float)(s * (1 - 2 * (y * y + z * z))); pod::scarto[1] = (float)(s * 2 * (x * y + w * z)); pod::scarto[2] = (float)(s * 2 * (x * z - w * y));
}
static void muovi_esca(double dt) {
	static Voce v[] = { {"B1BCMD_ESCA",0},{"B1BCMD_ESCA_POSTO",0},{"B1BCMD_ESCA_USATE",0},{"B1BCMD_ESCA_TAGLI",0} }, m = { "B1BFM_ESCA_M", 0 }; if (!cab.pronta || !valido) return;
	double w[4]; for (int i = 0; i < 4; i++) { w[i] = cab.leggi(v[i].p, v[i].nome, 0); if (!std::isfinite(w[i])) w[i] = 0; }
	int g = (int)w[3]; if (g != esca_tagli) { if (g > esca_tagli) esca_.taglia(); esca_tagli = g; } esca_.usate = (int)lim(w[2], 0, 4); esca_.ordina(w[0] > .5, (int)lim(w[1], 1, 4));
	esca::Aria a; a.rho = I.rho; a.quota = quota_y; a.suolo = suolo; a.vel = { vel.x, vel.y, vel.z }; a.vento = { vento_mondo.x, vento_mondo.y, vento_mondo.z }; a.q = { giro[0], giro[1], giro[2], giro[3] }; esca_.passo(dt, a); esca_pubblica(); cab.metti(m.p, m.nome, esca_.metri()); static Voce ko = { "B1BFM_ESCA_KO", 0 }; cab.metti(ko.p, ko.nome, esca_.distrutte);
}
#ifdef PROVA
// Solo nella DLL di prova: se rifornimento_hook.lua scrive Logs\\b1b_ar.txt, forze e momenti dell'aereo sono sostituiti da quelli che lo tengono nel posto chiesto dietro la cisterna. Serve a provare l'aggancio del boom, non e' un volo vero.
static void posto_di_prova(double dt) {
	static double q[12] = {}, eta = 9, tl = 9; static int n = -1; tl += dt; eta += dt; if (tl > .015) { tl = 0; static char p[512] = ""; if (!p[0]) std::snprintf(p, 512, "%s\\Saved Games\\DCS\\Logs\\b1b_ar.txt", std::getenv("USERPROFILE"));
		if (FILE* o = std::fopen(p, "r")) { int a = 0, z = -1; double r[11]; if (std::fscanf(o, "%d %lf %lf %lf %lf %lf %lf %lf %lf %lf %lf %lf %d", &a, r, r + 1, r + 2, r + 3, r + 4, r + 5, r + 6, r + 7, r + 8, r + 9, r + 10, &z) == 13 && a == z && a != n) { if (n >= 0 || a < 200) { n = a; eta = 0; for (int i = 0; i < 11; i++) q[i] = r[i]; } } std::fclose(o); } }
	if (eta > .5) return; double x = giro[0], y = giro[1], z = giro[2], w = giro[3];
	double ax[3][3] = { { 1 - 2 * (y * y + z * z), 2 * (x * y + w * z), 2 * (x * z - w * y) }, { 2 * (x * y - w * z), 1 - 2 * (x * x + z * z), 2 * (y * z + w * x) }, { 2 * (x * z + w * y), 2 * (y * z - w * x), 1 - 2 * (x * x + y * y) } };
	double ch = std::cos(q[6]), sh = std::sin(q[6]), e[3] = { q[0] + q[7] * ch - q[9] * sh, q[1] + q[8], q[2] + q[7] * sh + q[9] * ch }, v[3] = { vel.x, vel.y, vel.z }, a[3], l = std::sqrt(e[0] * e[0] + e[1] * e[1] + e[2] * e[2]) * .35, k = l > q[10] ? .35 * q[10] / l : .35;
	for (int i = 0; i < 3; i++) a[i] = lim(1.2 * (q[3 + i] + k * e[i] - v[i]), -4, 4); a[1] += 9.81; double f[3]; for (int j = 0; j < 3; j++) f[j] = I.massa * (a[0] * ax[j][0] + a[1] * ax[j][1] + a[2] * ax[j][2]); A.F = { f[0], f[1], f[2] };
	double d = std::remainder(q[6] - prua, 6.283185307); A.Mo = { I.Ix * (-1.0 * I.roll - 2 * I.w.x), I.Iy * (-1.0 * d - 2 * I.w.y), I.Iz * (1.0 * (3 * RAD - I.becc) - 2 * I.w.z) };
	static double t = 0; if ((t += dt) >= 1) { t = 0; nota("posto di prova: errore %.2f %.2f %.2f", e[0], e[1], e[2]); }
}
#endif
// Laser e puntatore IR veri (laser.h): avio/oso.lua dice se, dove e con che codice (B1BCMD_LAS...). B1BFM_LASER: 1 acceso davvero, 0 spento, -1 DCS non lo permette (resta la sola distanza).
static las::Fascio fascio;
static void muovi_laser(double dt) {
	static Voce v[] = { {"B1BCMD_LAS",0},{"B1BCMD_LAS_X",0},{"B1BCMD_LAS_Y",0},{"B1BCMD_LAS_Z",0},{"B1BCMD_LAS_COD",0},{"B1BCMD_LAS_N",0} }, s = { "B1BFM_LASER", 0 }; static double n = -1, eta = 9; if (!cab.pronta || !valido) return;
	double w[6]; for (int i = 0; i < 6; i++) w[i] = cab.leggi(v[i].p, v[i].nome, 0); if (w[5] != n) { n = w[5]; eta = 0; } else eta += dt; int che = std::isfinite(w[0]) && eta < 1 && !I.terra ? (int)w[0] : 0;      // l'avionica tace da un secondo: spento
	if (!che && !fascio.l.o && !fascio.i.o) { cab.metti(s.p, s.nome, fascio.guasto || las::mancano ? -1 : 0); return; }
	if (GetCurrentThreadId() != filo_finestra()) { las::mancano = true; las::perche = "filo diverso da quello della finestra"; }
	int st = -1; unsigned a = 0; if (!las::mancano && las::trova()) { a = che ? las::aereo(pos_x, quota_y, pos_z) : 0; st = fascio.passo(las::DCS, a, { (che & 1) != 0, (che & 2) != 0, (unsigned)lim(w[4], 0, 9999), { w[1], w[2], w[3], 0 }, { 14 + (origine ? ORIGINE : 0), -1.3, .95, 0 } }); }      // finestra del pod: V.POD.testa in avio/stive.lua
	static double senza = 0; senza = che && st == 0 ? senza + dt : 0; if (senza > 2) st = -1;      // aereo non trovato
	cab.metti(s.p, s.nome, st);
#ifdef PROVA
	static double t = 0; static int p = -9; if ((t -= dt) <= 0 || st != p) { t = 1; p = st; nota("laser: ordine %d stato %d aereo %u punto %p n.%u ir %p n.%u cod %u parte %x dove %d | %.1f %.1f %.1f %s", che, st, a, fascio.l.o, fascio.l.numero, fascio.i.o, fascio.i.numero, fascio.l.cod, las::scarto_fine, las::dove, w[1], w[2], w[3], las::perche); if (st == 1 && (che & 1)) { float o[3] = {}; las::V3 q{ w[1], w[2], w[3], 0 }; unsigned c = (unsigned)w[4]; int s1 = las::cercatore(q, c, o), s2 = las::cercatore(q, c == 1688 ? 1511 : 1688, o + 0); nota("cercatore: codice giusto %d sbagliato %d punto %.1f %.1f %.1f", s1, s2, o[0], o[1], o[2]); } }
#endif
}
static void lascia_laser() { if (las::pronte && !las::mancano && GetCurrentThreadId() == filo_finestra()) fascio.spegni(las::DCS); fascio = {}; }
void ed_fm_simulate(double dt) {
	aggancia_mira();
	if (dt <= 0) return; if (dt > 0.05) dt = 0.05; Comandi& c = A.c;
	double V = std::sqrt(I.v.x * I.v.x + I.v.y * I.v.y + I.v.z * I.v.z);
	if (aria_iniziale && valido && V > 50) {       // partenza in volo: configurazione, spinta e trim adatti alla velocita'
		aria_iniziale = false; I.massa += A.carburante - carburante_in_dcs; double M = V / I.a; c.freccia = A.conf.freccia = M < .45 ? 20 : M < .72 ? 25 : 67.5; comando_freccia_prima = -1;
		double q = .5 * I.rho * V * V, D = 0; for (int k = 0; k < 3; k++) { A.equilibra(I); D = q * S * Aero::calcola(A.alfa_trim, M, A.conf, 999).cd; double T = Spinta::militare(M, I.p / 101325) * LBF, r = std::pow(lim(D / T, 0, 1), 1 / 1.35); for (int e = 0; e < 4; e++) { if (!manetta_toccata) c.manetta[e] = r * Motore::SOGLIA; A.m[e].regime(r); A.m[e].spinta = D / 4; } }
		nota("volo iniziale V=%.0f M=%.2f alfa=%.2f manetta=%.2f massa=%.0f I=%.3g %.3g %.3g cg=%.2f %.2f", V, M, A.alfa_trim / RAD, c.manetta[0], I.massa, I.Ix, I.Iy, I.Iz, I.cg.x, I.cg.y);
	}
	auto tasti = [&](bool att, double meta, double& asse) { if (att) asse = verso(asse, meta, dt * (meta == 0 ? 2.5 : 1.2)); };
	tasti(tasti_b, barra_b_tasti, c.barra_b); tasti(tasti_r, barra_r_tasti, c.barra_r); tasti(tasti_p, pedali_tasti, c.pedali);
	for (int i = 0; i < 4; i++) if (double k = passo_manetta[i / 2]) c.manetta[i] = lim(c.manetta[i] + k * dt * .25, 0, 1);
	if (V > 30) { double st = std::sin(I.becc), ct = std::cos(I.becc); gamma_dcs = std::asin(lim((I.v.x * st + I.v.y * ct * std::cos(I.roll) - I.v.z * ct * std::sin(I.roll)) / V, -1, 1)); } else gamma_dcs = 0;
	scambia_cabina(dt); scambia_afcs();
	c.trim_b = (int)lim((trim_no & 1 ? 0 : trim_tasti[0] + trim_cab(0)) + (trim_no & 8 ? 0 : trim_bs), -1, 1); c.trim_r = trim_no & 2 ? 0 : (int)lim(trim_tasti[1] + trim_cab(1), -1, 1); c.trim_i = trim_no & 4 ? 0 : (int)lim(trim_tasti[2] + trim_cab(2), -1, 1);
	if (scarico && !A.infinito && A.imp.pompe) A.carburante = std::max(0.0, A.carburante - SCARICO * dt); if ((guasto_comb & 8) && !A.infinito && serb_q[4] > 1) A.carburante = std::max(0.0, A.carburante - std::min(PERDITA * dt, serb_q[4] / 2.20462)); leggi_serbatoi();
	c.freno_sx = std::max({ freno_tasti, asse_freno, asse_freno_sx }); c.freno_dx = std::max({ freno_tasti, asse_freno, asse_freno_dx }); { double k = A.imp.freno(); c.freno_sx *= k; c.freno_dx *= k; } if (freno_em) c.freno_sx = c.freno_dx = 1;      // senza pressione resta l'accumulatore, poi il freno di emergenza
	I.terra = A.conf.carrello > .9 && (contatto[1] > 5e3 || contatto[2] > 5e3); I.h = std::max(0.0, quota_y - suolo); I.quota = quota_y;
#ifdef PROVA
	static Voce pf = { "B1BCMD_PROVA_FUOCO", 0 }; if (cab.pronta) { int e = (int)cab.leggi(pf.p, pf.nome, 0); if (e >= 1 && e <= 4 && !c.senza[e - 1]) A.m[e - 1].incendio = true; }
#endif
	for (int k = 0; k < 3; k++) { if (A.ias > 492 * KT) vano_aperto[k] = false; double p = vano[k]; vano[k] = verso(vano[k], vano_aperto[k], dt / 4 * A.imp.dentro()); A.imp.usa_dentro(A.attrito(p, vano[k], dt, 1, 1)); } A.vani = vano[0] + vano[1] + vano[2];      // limite dei portelli 492 KCAS [G]
	if (valido) A.passo(dt, I);
#ifdef PROVA
	posto_di_prova(dt);
#endif
#ifdef PROVA
	{ static double tt = 0; tt += dt; if (tt >= 2) { tt = 0; nota("massa=%.0f carb=%.0f in_dcs=%.0f cg=%.3f %.3f %.3f I=%.4g %.4g %.4g serb=%.0f %.0f %.0f %.0f %.0f %.0f %.0f %.0f cgerr=%.2f", I.massa, A.carburante, carburante_in_dcs, I.cg.x, I.cg.y, I.cg.z, I.Ix, I.Iy, I.Iz, serb_in_dcs[0], serb_in_dcs[1], serb_in_dcs[2], serb_in_dcs[3], serb_in_dcs[4], serb_in_dcs[5], serb_in_dcs[6], serb_in_dcs[7], c.cg_err); nota("parti compr=%.3f %.3f %.3f ruote=%.1f %.1f vani=%.2f %.2f %.2f presa=%.2f ugelli=%.2f sterzo=%.0f", compressione[0], compressione[1], compressione[2], ruote.giri[0], ruote.giri[1], vano[0], vano[1], vano[2], presa, ugello[0], A.sterzata); } }
#endif
	muovi_parti(dt);
	muovi_rifornimento(dt); giudica_danni(); muovi_esca(dt); muovi_origine(); muovi_squadra(dt); muovi_cavi(dt); mira_pod(dt); camera_pod(dt); muovi_laser(dt); segui_posto(dt); segui_radio(dt); fosforo();
#ifdef PROVA
	static double t = 0, pr = 0; t += dt; if (t >= pr) { pr = t + 1; nota("t=%.0f kt=%.0f M=%.2f h=%.0f alfa=%.1f beta=%.1f nz=%.2f becc=%.1f roll=%.1f w=%.1f %.1f %.1f man=%.2f T=%.0f D=%.0f fr=%.1f flap=%.2f slat=%.2f carr=%.2f af=%.2f stab=%.1f tim=%.1f massa=%.0f carb=%.0f terra=%d N=%.0f %.0f %.0f barra=%.2f %.2f %.2f", t, A.ias / KT, A.mach, I.h, A.alfa / RAD, A.beta / RAD, A.nz, I.becc / RAD, I.roll / RAD, I.w.x / RAD, I.w.y / RAD, I.w.z / RAD, c.manetta[0], A.spinta(), A.q * S * A.cd, A.conf.freccia, A.conf.flap, A.conf.slat, A.conf.carrello, A.conf.aerofreno, A.stab / RAD, A.timone, I.massa, A.carburante, I.terra, contatto[0], contatto[1], contatto[2], c.barra_b, c.barra_r, c.pedali); }
#endif
	contatto[0] = contatto[1] = contatto[2] = 0;
}
void ed_fm_add_local_force(double& x, double& y, double& z, double& px, double& py, double& pz) { x = A.F.x; y = A.F.y; z = A.F.z; px = I.cg.x; py = I.cg.y; pz = I.cg.z; }
void ed_fm_add_local_moment(double& x, double& y, double& z) { x = A.Mo.x; y = A.Mo.y; z = A.Mo.z; }
void ed_fm_add_global_force(double&, double&, double&, double&, double&, double&) {}
void ed_fm_add_global_moment(double&, double&, double&) {}
bool ed_fm_add_local_force_component(double& x, double& y, double& z, double& px, double& py, double& pz) {      // DCS la chiama finche' risponde vero: una volta per gamba rotta
	static const double POS[3][3] = { { 15.99, -3.6, 0 }, { -1.9, -3.92, -2.01 }, { -1.9, -3.92, 2.01 } }; static int k = 0;
	for (; k < 3; k++) if (contro[k] < 0) { x = z = 0; y = contro[k]; px = POS[k][0]; py = POS[k][1]; pz = POS[k][2]; k++; return true; }
	k = 0; return false;
}
bool ed_fm_add_global_force_component(double&, double&, double&, double&, double&, double&) { return false; }
bool ed_fm_add_local_moment_component(double&, double&, double&) { return false; }
bool ed_fm_add_global_moment_component(double&, double&, double&) { return false; }

void ed_fm_set_surface(double h, double h_obj, unsigned, double, double, double) { suolo = std::max(h, h_obj); }
void ed_fm_set_atmosphere(double, double t, double a, double ro, double p, double wx, double wy, double wz) { vento_mondo = { wx, wy, wz }; I.T = t; I.a = a; I.rho = ro; I.p = p; }
void ed_fm_set_current_mass_state(double m, double x, double y, double z, double ix, double iy, double iz) { I.massa = m; I.cg = { x, y, z }; I.Ix = ix; I.Iy = iy; I.Iz = iz; }
void ed_fm_set_current_state(double, double, double, double vx, double vy, double vz, double px, double py, double pz, double, double, double, double, double, double, double qx, double qy, double qz, double qw) {
	quota_y = py;                                   // verticale del mondo vista dal corpo: da qui assetto senza dubbi di segno
	double ux = 2 * (qx * qy + qw * qz), uy = 1 - 2 * (qx * qx + qz * qz), uz = 2 * (qy * qz - qw * qx);
	giro[0] = qx; giro[1] = qy; giro[2] = qz; giro[3] = qw; pos_x = px; pos_z = pz; vel = { vx, vy, vz }; prua = std::atan2(2 * (qx * qz - qw * qy), 1 - 2 * (qy * qy + qz * qz));
	I.becc = std::asin(lim(ux, -1, 1)); I.roll = std::atan2(-uz, uy);
}
void ed_fm_set_current_state_body_axis(double, double, double, double vx, double vy, double vz, double wx, double wy, double wz, double, double, double, double ox, double oy, double oz, double, double, double, double, double) {
	I.v = { vx - wx, vy - wy, vz - wz }; I.w = { ox, oy, oz }; valido = I.massa > 1000 && I.rho > 0;
}
void ed_fm_suspension_feedback(int idx, const ed_fm_suspension_info* i) { if (idx >= 0 && idx < 3 && i) { compressione[idx] = i->struct_compression; ruota_dcs[idx] = i->wheel_speed_X; static double q[3] = { -9, -9, -9 }; if (std::fabs(q[idx] - i->integrity_factor) > .01) { q[idx] = i->integrity_factor; nota("integrita' gamba %d: %.3f", idx, q[idx]); } ruote.integrita(idx, i->integrity_factor); spinta_su[idx] = i->acting_force[1];
#ifdef PROVA
	static double tf[3] = {}; if (ruote.rotta[idx] && std::fabs(i->acting_force[1]) > 1 && ++tf[idx] <= 400 && ((int)tf[idx] % 20) == 1) nota("spinta gamba %d: F %.0f %.0f %.0f punto %.2f %.2f %.2f compr %.2f contro %.0f", idx, i->acting_force[0], i->acting_force[1], i->acting_force[2], i->acting_force_point[0], i->acting_force_point[1], i->acting_force_point[2], i->struct_compression, contro[idx]);
#endif
	} if (idx >= 0 && idx < 3 && i) contatto[idx] = std::sqrt(i->acting_force[0] * i->acting_force[0] + i->acting_force[1] * i->acting_force[1] + i->acting_force[2] * i->acting_force[2]); }

// ---------------- comandi: numeri generali di DCS, piu' 10101-10112 definiti in Input della mod
static double zona(double v, double z) { double a = std::fabs(v); return a <= z ? 0 : (v < 0 ? -1 : 1) * std::min(1.0, (a - z) / (1 - z)); }     // zona morta: gli HOTAS a riposo non danno mai zero esatto
void ed_fm_set_command(int k, float value) {
	Comandi& c = A.c; double v = value;
#ifdef PROVA
	if (k < 2001 || k > 2006) nota("comando %d %.3f", k, v); else { static double ult[8] = { 9,9,9,9,9,9,9,9 }; if (std::fabs(ult[k - 2001] - v) > .1) { ult[k - 2001] = v; nota("asse %d %.3f", k, v); } }
#endif
	auto leva = [&](int da, int a) { for (int i = da; i < a; i++) c.manetta[i] = lim(.5 * (1 - v), 0, 1); manetta_toccata = true; passo_manetta[0] = passo_manetta[1] = 0; };
	auto avvia = [&](int da, int a) { for (int i = da; i < a; i++) if (!A.m[i].acceso && !A.m[i].rotto) { A.m[i].avvio = true; if (A.ias < 110) A.imp.apu[i / 2].automatica = true; } };      // sopra circa 210 nodi basta il mulinello
	auto ferma = [&](int da, int a) { for (int i = da; i < a; i++) { A.m[i].acceso = A.m[i].avvio = false; A.imp.apu[i / 2].automatica = false; } };
	switch (k) {
	case 2001: c.barra_b = zona(v, .04); tasti_b = false; break;
	case 2002: c.barra_r = zona(v, .08); tasti_r = false; break;
	case 2003: c.pedali = zona(v, .06); tasti_p = false; break;
	case 2004: leva(0, 4); break; case 2005: leva(0, 2); break; case 2006: leva(2, 4); break;
	case 2101: asse_freno = lim(.5 * (1 + v), 0, 1); break; case 2102: case 2112: asse_freno_sx = lim(.5 * (1 + v), 0, 1); break; case 2103: case 2113: asse_freno_dx = lim(.5 * (1 + v), 0, 1); break;      // 2112 e 2113 = iCommandLeftWheelBrake e iCommandRightWheelBrake di DCS (numeri letti nei tasti salvati di altri moduli)
	// tastiera
	case 193: barra_b_tasti = -1; tasti_b = true; break; case 195: barra_b_tasti = 1; tasti_b = true; break; case 194: case 196: barra_b_tasti = 0; break;
	case 197: barra_r_tasti = -1; tasti_r = true; break; case 199: barra_r_tasti = 1; tasti_r = true; break; case 198: case 200: barra_r_tasti = 0; break;
	case 201: pedali_tasti = -1; tasti_p = true; break; case 203: pedali_tasti = 1; tasti_p = true; break; case 202: case 204: pedali_tasti = 0; break;
	case 1032: passo_manetta[0] = passo_manetta[1] = 1; break; case 1033: passo_manetta[0] = passo_manetta[1] = -1; break; case 1034: passo_manetta[0] = passo_manetta[1] = 0; break;
	case 1035: passo_manetta[0] = 1; break; case 1036: passo_manetta[0] = -1; break; case 1037: passo_manetta[0] = 0; break;
	case 1038: passo_manetta[1] = 1; break; case 1039: passo_manetta[1] = -1; break; case 1040: passo_manetta[1] = 0; break;
	case 163: case 164: for (double& m : c.manetta) m = lim(m + (k == 163 ? .1 : -.1), 0, 1); break;
	case 93: trim_tasti[1] = -1; break; case 94: trim_tasti[1] = 1; break; case 95: trim_tasti[0] = 1; break; case 96: trim_tasti[0] = -1; break;
	case 98: trim_tasti[2] = -1; break; case 99: trim_tasti[2] = 1; break; case 215: trim_tasti[0] = trim_tasti[1] = trim_tasti[2] = 0; break;
	// impianti
	case 68: c.carrello_giu = !c.carrello_giu; break; case 430: c.carrello_giu = false; break; case 431: c.carrello_giu = true; break;
	case 72: c.flap = c.flap ? 0 : 3; break; case 145: c.flap = std::min(3, c.flap + 1); break; case 146: c.flap = std::max(0, c.flap - 1); break;
	case 73: c.aerofreno = c.aerofreno > .5 ? 0 : 1; break; case 147: c.aerofreno = 1; break; case 148: c.aerofreno = 0; break;
	case 74: freno_tasti = 1; break; case 75: freno_tasti = 0; break;
	case 309: if (auto_si && I.terra) auto_n += auto_n % 2 ? 2 : 1; else avvia(0, 4); break; case 310: if (auto_si && I.terra) auto_n += auto_n % 2 ? 1 : 2; else ferma(0, 4); break;      // a terra la cabina esegue la sequenza con gli interruttori veri (avio/avviamento.lua)
	//      // da tastiera: accende le APU se servono, poi i motori uno per lato
	case 311: avvia(0, 2); break; case 312: avvia(2, 4); break; case 313: ferma(0, 2); break; case 314: ferma(2, 4); break;
	case 10101: c.freccia = lim(c.freccia + 5, 15, 67.5); break; case 10102: c.freccia = lim(c.freccia - 5, 15, 67.5); break;
	case 10103: c.freccia = 15; break; case 10104: c.freccia = 20; break; case 10105: c.freccia = 25; break; case 10106: c.freccia = 45; break; case 10107: c.freccia = 55; break; case 10108: c.freccia = 67.5; break;
	case 10134: case 10135: case 10136: vano_aperto[k - 10134] = !vano_aperto[k - 10134]; break; case 10137: { bool v = !(vano_aperto[0] && vano_aperto[1] && vano_aperto[2]); for (bool& x : vano_aperto) x = v; } break; case 10138: presa_aperta = !presa_aperta; break;
	case 10109: c.aerofreno = lim(v, 0, 1); break; case 10110: c.flap = (int)lim(v, 0, 3); break; case 10111: c.parcheggio = !c.parcheggio; break;
	}
}

// ---------------- carburante e massa
bool ed_fm_change_mass(double& dm, double& x, double& y, double& z, double& ix, double& iy, double& iz) {
	// DCS conosce solo il peso a vuoto: qui gli si passa ogni variazione, compreso tutto il pieno alla partenza.
	// DCS richiama finche' riceve vero: un serbatoio per volta. Il carburante delle ali arretra con la freccia: si toglie da dove era e si rimette dov'e'.
	static int k = 0;
	{	// baricentro che segue il modello spostato (muovi_origine): coppia di masse opposte, il peso non cambia. L'inerzia si riporta a quella di prima leggendo cio' che DCS dichiara.
		static int f = 0; static bool fuori = false; if (k == 0) {      // k > 0: DCS sta ancora ritirando i serbatoi dello stesso giro
		double meta = origine ? I.massa * ORIGINE : 0, d = lim(meta - momento, -.5 * I.massa, .5 * I.massa); bool muove = std::fabs(d) > 1;
		if (!fuori && muove && valido) { fuori = true; in0[0] = I.Ix; in0[1] = I.Iy; in0[2] = I.Iz; }
		if (fuori && f < 3) {
			double K = d / (2 * ORIGINE); f++; if (!muove) f = 3; y = z = 0; ix = iy = iz = 0;
			if (f == 1) { dm = K; x = ORIGINE; return true; } if (f == 2) { dm = -K; x = -ORIGINE; momento += d; return true; }
			double e[3] = { in0[0] - I.Ix, in0[1] - I.Iy, in0[2] - I.Iz }; bool pari = std::fabs(e[0]) < 1e-3 * in0[0] && std::fabs(e[1]) < 1e-3 * in0[1] && std::fabs(e[2]) < 1e-3 * in0[2];
			if (!pari) { dm = .001; x = I.cg.x; y = I.cg.y; z = I.cg.z; ix = e[0]; iy = e[1]; iz = e[2]; return true; } if (!origine && !muove) { fuori = false; momento = 0; }
		}
		f = 0; spostato = fuori; }
	}
	A.consumato = 0; double t = 0; for (int i = 0; i < 8; i++) t += serb_q[i];
	for (; k < 16; k++) { int i = k / 2; double posto = -.3048 * (SERB[i].braccio + (SERB[i].z * SERB[i].z > 9 ? 19.7 * (std::sin(A.conf.freccia * RAD) - std::sin(25 * RAD)) : 0));
		if (k % 2 == 0) { if (std::fabs(posto - serb_x[i]) < .05) continue; if (std::fabs(serb_in_dcs[i]) < .01) { serb_x[i] = posto; continue; } dm = -serb_in_dcs[i]; x = serb_x[i]; serb_x[i] = posto; }
		else { double q = A.carburante * (t > 1 ? serb_q[i] / t : SERB[i].cap / 204575); dm = q - serb_in_dcs[i]; if (std::fabs(dm) < .01) continue; x = serb_x[i]; }
		serb_in_dcs[i] += dm; carburante_in_dcs += dm; y = 0; z = SERB[i].z; ix = iy = iz = dm * KP2; if (!STEINER) { ix += dm * z * z; iy += dm * (x * x + z * z); iz += dm * x * x; }
		if (spostato) { double s = scarto_cg(); in0[0] += dm * (KP2 + z * z); in0[1] += dm * (KP2 + x * x + z * z); in0[2] += dm * (KP2 + x * x); momento += dm * s; x += s; } k++; return true;
	}
	k = 0; return false;
}
void ed_fm_set_internal_fuel(double f) { A.carburante = f; } double ed_fm_get_internal_fuel() { return A.carburante; }
void ed_fm_set_external_fuel(int, double, double, double, double) {} double ed_fm_get_external_fuel() { return 0; }
void ed_fm_refueling_add_fuel(double f) { if (!(f > 0)) return; double p = A.carburante; A.carburante = std::max(p, std::min(PIENO_KG, p + f)); ar_kg = ar_kg + (A.carburante - p); ar_eta = 0; }
void ed_fm_unlimited_fuel(bool v) { A.infinito = v; }

// ---------------- modello esterno: segni verificati sulle animazioni di esterno_2_edm.py
void ed_fm_set_draw_args_v2(float* a, size_t n) {
	if (n < 211) return; double g = A.conf.carrello; a[0] = (float)ruote.gamba(0, g); a[3] = (float)ruote.gamba(2, g); a[5] = (float)ruote.gamba(1, g);
	a[1] = (float)std::min(ruote.corsa[0], .8); { double k = lim((.9 - g) / .4, 0, 1); a[4] = (float)(ruote.corsa[2] + (1 - ruote.corsa[2]) * k); a[6] = (float)(ruote.corsa[1] + (1 - ruote.corsa[1]) * k); }      // rientrando gli ammortizzatori si accorciano: cosi' il carrello sta nel vano
	 a[2] = (float)lim(A.sterzata / 75, -1, 1); a[101] = (float)ruote.angolo[0]; a[102] = (float)ruote.angolo[2]; a[103] = (float)ruote.angolo[1];
	a[7] = (float)((A.conf.freccia - 15) / 52.5); a[9] = a[10] = (float)A.conf.flap; a[13] = a[14] = (float)A.conf.slat;
	// spoiler: la coppia interna fa anche da aerofreno; l'esterna in volo segue solo il rollio, a terra tutti insieme
	double af = A.conf.terra ? 0 : A.conf.aerofreno * 55; a[120] = (float)lim(A.spoiler_dx / 70, 0, 1); a[121] = (float)lim((A.spoiler_dx - af) / 70, 0, 1); a[122] = (float)lim(A.spoiler_sx / 70, 0, 1); a[123] = (float)lim((A.spoiler_sx - af) / 70, 0, 1);
	a[15] = (float)lim((A.stab / RAD + A.diff / 2) / 20, -1, 1); a[16] = (float)lim((A.stab / RAD - A.diff / 2) / 20, -1, 1); a[17] = (float)lim(-A.timone / 25, -1, 1); a[18] = (float)lim(-A.timone_basso / 25, -1, 1);
	// DCS disegna i carichi interni di TUTTE le stive solo se l'argomento 26 (portello anteriore) non e' zero: con un altro vano aperto resta a .005, mezzo grado, sotto la soglia .01 di "chiuso" in retro.lua
	a[22] = (float)presa; a[26] = (float)std::max(vano[0], std::min(.005, std::max(vano[1], vano[2]))); a[130] = (float)vano[1]; a[131] = (float)vano[2]; a[89] = (float)ugello[0]; a[133] = (float)ugello[1]; a[134] = (float)ugello[2]; a[90] = (float)ugello[3]; a[135] = (float)aletta[1]; a[136] = (float)aletta[0];
	double s = 0; for (int i = 0; i < 4; i++) { s = A.m[i].pb; if (i < 2) a[29] = (float)s; else a[28] = (float)s; }
	bool giu = A.conf.carrello > .9; a[208] = a[209] = giu && fari == 2 ? 1.f : 0.f; a[210] = giu && fari == 1 ? 1.f : 0.f;      // fari: aereo.lua, lights_data
	a[193] = anticoll ? (float)std::pow(std::max(0., std::cos(tempo_luci * 6.2831853)), 24) : 0.f; a[200] = a[201] = luci_ar; a[202] = luce_scivolo * (float)presa;      // anticollisione: un lampo al secondo (stima)
	if (n > eff::EST_FINE) for (int i = eff::EST_CONO; i < eff::EST_FINE; i++) a[i] = (float)effetti.esterno(i);      // vapore disegnato: esterno_vapore.py
	if (n > esca::ARG_FINE) { const float* q = esca_pub[esca_giro.load(std::memory_order_acquire)]; for (int i = esca::ARG; i < esca::ARG_FINE; i++) a[i] = q[i - esca::ARG]; }      // esca trainata: esterno_decoy.py
	a[67] = origine ? 1.f : 0.f;      // urto spostato con il modello: scorri() in genera_mod.py
	a[66] = (float)(esca_.metri() / esca::Filo::LUNGO);      // volume d'urto dell'esca: come 463, per il modello d'urto (esterno_origine.py)
	if (n > esca::ARG_ROTTA) a[esca::ARG_ROTTA] = esca_.rotta ? 1.f : 0.f;
	if (n > terra::ARG_FINE) { const float* q = terra_pub[terra_giro.load(std::memory_order_acquire)]; for (int i = 0; i < terra::N; i++) a[terra::ARG + i] = q[i]; }      // squadra di terra: esterno_terra.py
	{ static bool detto = false; if (!detto) { detto = true; nota("argomenti esterni disponibili: %zu", n); } }
	if (luci_nostre) a[190] = a[191] = a[192] = luci_pos;      // luci di posizione dal pannello LT, da quando si tocca l'interruttore
}
double ed_fm_get_shake_amplitude() { return A.tremito; }
void ed_fm_configure(const char*) {}
void ed_fm_release() { nvg::lascia(); lascia_laser(); esca_.azzera(); for (auto& b : esca_pub) for (float& f : b) f = 0; esca_tagli = 0; ar_kg = 0; ar_eta = 99; ar_stacco = ar_stacchi = 0; ar_no = false; squadra = {}; for (auto& b : terra_pub) for (float& f : b) f = 0; lascia_profilo(); pod::punta({}); pod::lascia(); carburante_in_dcs = 0; for (int i = 0; i < 8; i++) serb_q[i] = serb_in_dcs[i] = serb_x[i] = 0; guasto_comb = 0; nota("rilascio"); }

double ed_fm_get_param(unsigned k) {
	if (k < 100) { double n = std::max(A.imp.apu[0].n, A.imp.apu[1].n); return k == ED_FM_ENGINE_0_RELATED_RPM || k == ED_FM_ENGINE_0_CORE_RELATED_RPM ? n : 0; }      // APU: per DCS e' il motore 0
	if (k < 500) {
		Motore& m = A.m[k / 100 - 1]; double M = A.mach, mil = std::max(1.0, Spinta::militare(M, I.p / 101325) / 4 * LBF);
		switch (k % 100) {
		case ED_FM_ENGINE_0_RPM: return m.n1 * 7700; case ED_FM_ENGINE_0_RELATED_RPM: return m.n1; case ED_FM_ENGINE_0_CORE_RPM: return m.n2 * 14600; case ED_FM_ENGINE_0_CORE_RELATED_RPM: return m.n2;
		case ED_FM_ENGINE_0_THRUST: case ED_FM_ENGINE_0_CORE_THRUST: return m.spinta; case ED_FM_ENGINE_0_RELATED_THRUST: case ED_FM_ENGINE_0_CORE_RELATED_THRUST: return m.pb > 0 ? 1 + m.pb : std::min(1.0, m.spinta / mil);
		case ED_FM_ENGINE_0_TEMPERATURE: return m.egt; case ED_FM_ENGINE_0_FUEL_FLOW: return m.flusso; case ED_FM_ENGINE_0_COMBUSTION: return m.acceso ? 1 : 0; case ED_FM_ENGINE_0_OIL_PRESSURE: return m.olio * 6894.76;
		} return 0;
	}
	Comandi& c = A.c; const unsigned B = ED_FM_SUSPENSION_1_RELATIVE_BRAKE_MOMENT - ED_FM_SUSPENSION_0_RELATIVE_BRAKE_MOMENT, S0 = ED_FM_SUSPENSION_0_RELATIVE_BRAKE_MOMENT;
	if (k >= S0 && k < S0 + 3 * B) {
		unsigned g = (k - S0) / B; double x = ruote.sostegno((int)g, A.conf.carrello);
		switch ((k - S0) % B + S0) {
		case ED_FM_SUSPENSION_0_RELATIVE_BRAKE_MOMENT: return g == 0 ? 0 : c.parcheggio ? A.imp.freno() : g == 1 ? c.freno_sx : c.freno_dx;
		case ED_FM_SUSPENSION_0_GEAR_POST_STATE: return x; case ED_FM_SUSPENSION_0_UP_LOCK: return x <= 0 ? 1 : 0; case ED_FM_SUSPENSION_0_DOWN_LOCK: return x >= 1 ? 1 : 0;
		case ED_FM_SUSPENSION_0_WHEEL_YAW: return g == 0 ? -A.sterzata * RAD : 0; case ED_FM_SUSPENSION_0_WHEEL_SELF_ATTITUDE: return 0;
		} return 0;
	}
	switch (k) {
	case ED_FM_FUEL_INTERNAL_FUEL: case ED_FM_FUEL_TOTAL_FUEL: return A.carburante; case ED_FM_FUEL_LOW_SIGNAL: return A.carburante < 5000;
	case ED_FM_CAN_ACCEPT_FUEL_FROM_TANKER: ar_chiesto++; return ar_pronto() ? 1 : 0; case ED_FM_INTERRUPT_REFUEL: ar_interrotto++; return ar_pronto() ? 0 : 1; case ED_FM_FC3_AR_DOOR_PROBE_HANDLE_POS: return presa_aperta;
	case ED_FM_ANTI_SKID_ENABLE: return antiskid && !freno_em; case ED_FM_OXYGEN_SUPPLY: return 101000; case ED_FM_COCKPIT_PRESSURIZATION_OVER_EXTERNAL: return lim(75000 - I.p, 0, 55000); case ED_FM_FLOW_VELOCITY: return 400;
	case ED_FM_FC3_GEAR_HANDLE_POS: return c.carrello_giu; case ED_FM_FC3_FLAPS_HANDLE_POS: return c.flap / 3.; case ED_FM_FC3_SPEED_BRAKE_HANDLE_POS: return c.aerofreno;
	case ED_FM_FC3_STICK_PITCH: return c.barra_b; case ED_FM_FC3_STICK_ROLL: return c.barra_r; case ED_FM_FC3_RUDDER_PEDALS: return c.pedali; case ED_FM_FC3_THROTTLE_LEFT: return c.manetta[0]; case ED_FM_FC3_THROTTLE_RIGHT: return c.manetta[3];
	case ED_FM_FC3_WHEEL_BRAKE_LEFT: case ED_FM_FC3_WHEEL_BRAKE_COMMAND_LEFT: return c.freno_sx; case ED_FM_FC3_WHEEL_BRAKE_RIGHT: case ED_FM_FC3_WHEEL_BRAKE_COMMAND_RIGHT: return c.freno_dx;
	}
	return 0;
}

// ---------------- avvio
static void azzera(bool motori, bool terra) { danni_nulli();
	double f = A.carburante; bool inf = A.infinito; A = Aereo(); A.carburante = f; A.infinito = inf; for (auto& m : A.m) m.imposta(motori);
	A.c.carrello_giu = terra; A.conf.carrello = terra; A.c.freccia = A.conf.freccia = terra ? 20 : 25; aria_iniziale = !terra; manetta_toccata = false; trim_tasti[0] = trim_tasti[1] = trim_tasti[2] = 0; freno_tasti = 0;
	ruote.nuove(); tasti_b = tasti_r = tasti_p = false; passo_manetta[0] = passo_manetta[1] = 0; comando_freccia_prima = -1;
	if (terra) { A.alfa_trim = 7.2 * RAD; A.c.parcheggio = !motori; if (motori) { A.c.flap = 3; A.conf.slat = A.conf.flap = 1; } }       // trim di decollo
	nota("avvio motori=%d terra=%d carburante=%.0f", motori, terra, f);
}
void ed_fm_cold_start() { azzera(false, true); } void ed_fm_hot_start() { azzera(true, true); } void ed_fm_hot_start_in_air() { azzera(true, false); }
void ed_fm_repair() { danni_nulli(); guasto_scas = 0; guasto_comb = 0; ruote.nuove(); for (auto& m : A.m) { m.rotto = m.incendio = false; m.usura = m.t_pb = m.t_mil = m.pozza = 0; m.olio_q = std::max(m.olio_q, .92); } A.imp.ripara(); } bool ed_fm_need_to_be_repaired() { return false; }
// Incendio: DCS non lo comunica. Lo si accende col danno grave alla fusoliera o alle radici alari, o col guasto "ENGINE" previsto nella missione. Scelte nostre.
static void incendia(int e) { if (A.m[e].acceso) A.m[e].incendio = true; }
// Danni. DCS avvisa una zona per volta (0..1, 1 = intera) e in ordine qualunque: si raccolgono e si giudicano al passo dopo. Robustezza come in aereo.lua.
static struct Zona { int e; double forza, ora = 1, prima = 1; bool nuova = false; } zone[] = { { 0, 10 }, { 9, 14 }, { 35, 14 }, { 36, 14 }, { 55, 24 }, { 83, 6 }, { 84, 8 }, { 85, 8 }, { 98, 200 } };
static bool danni_nuovi = false;
void ed_fm_on_damage(int e, double k) { nota("danno %d %.4f", e, k); for (auto& z : zone) if (z.e == e) { z.ora = k; z.nuova = danni_nuovi = true; } }
static void giudica_danni() {
	if (!danni_nuovi) return; danni_nuovi = false; double aereo = 0, filo = 0;
	for (auto& z : zone) if (z.nuova) { double p = (z.prima - z.ora) * z.forza; (z.e == 98 ? filo : aereo) = std::max(z.e == 98 ? filo : aereo, p); }
	filo /= 3; bool sull_esca = filo > 3 && filo > .7 * aereo;      // scoppiato sull'esca (tre lastre, il danno si somma) o vicino all'aereo? Visti in DCS: 7,4 contro 7,0 e 10,8 contro 7,3 sull'esca; 2,4 contro 7,3 all'ala
	if (sull_esca && esca_.colpita()) nota("esca distrutta da un missile (%.1f contro %.1f)", filo, aereo);
	for (auto& z : zone) if (z.nuova) {
		z.nuova = false; if (z.e == 98 || z.ora >= z.prima) { z.prima = z.ora; continue; }
		z.prima = z.ora; double k = z.ora; int e = z.e;
		if (e >= 83 && e <= 85 && k < .75) ruote.rompi(e - 83); if (k > .5) continue;
		if (e == 35) incendia(0); else if (e == 36) incendia(3); else if (e == 9 || e == 55) incendia(e == 9 ? 1 : 2); }
}
static void danni_nulli() { for (auto& z : zone) { z.ora = z.prima = 1; z.nuova = false; } danni_nuovi = false; }
void ed_fm_on_planned_failure(const char* g) { nota("guasto %s", g ? g : ""); if (!g) return; if (std::strstr(g, "l_engine")) incendia(1); if (std::strstr(g, "r_engine")) incendia(2); { static const char* N[3] = { "scas_pitch", "scas_roll", "scas_yaw" }; for (int i = 0; i < 3; i++) if (std::strstr(g, N[i])) guasto_scas |= (guasto_scas >> (2 * i) & 1) ? 2 << (2 * i) : 1 << (2 * i); }      // primo guasto: una centralina, secondo: l'altra
	{ static const char* N[3] = { "gen_1", "gen_2", "gen_4" }; for (int i = 0; i < 3; i++) if (std::strstr(g, N[i])) A.imp.guasta_gen(i); }      // primo guasto: sgancio che RESET riarma; secondo: generatore perso
	if (std::strstr(g, "apu_l")) A.imp.apu[0].avaria = true; if (std::strstr(g, "apu_r")) A.imp.apu[1].avaria = true;      // sovratemperatura
	if (std::strstr(g, "fcgms")) guasto_comb |= guasto_comb & 1 ? 2 : 1; if (std::strstr(g, "xfer_pump")) guasto_comb |= 4; if (std::strstr(g, "fuel_leak")) guasto_comb |= 8;      // FCGMS: primo guasto un canale, secondo l'altro
	if (std::strstr(g, "hydro")) A.imp.perdita[0] = .05;      // perdita dall'impianto 1: si svuota in circa tre minuti (s)
 }
