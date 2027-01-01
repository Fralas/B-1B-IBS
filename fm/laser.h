// Laser e puntatore infrarosso VERI del pod: punti che DCS fa vedere a bombe, missili e cercatori degli altri aerei. Codice nostro.
// DCS non offre alle mod un laser di cabina: qui si chiamano per nome le funzioni pubblicate dalle sue librerie, le stesse che usa il telemetro dei suoi aerei (avRangefinder in CockpitBase.dll).
// Non sono documentate: ogni passo e' verificato e al primo dubbio ci si ferma; il laser torna allora a dare solo la distanza, come prima. Si spegne con l'opzione "TGT POD real laser".
// La parte che decide (Fascio) non dipende da DCS e si prova con collaudo_laser.cpp.
#pragma once
#include <cmath>
namespace las {
struct alignas(16) V3 { double x, y, z, w; };      // il quarto numero e' solo spazio
struct Ordine { bool laser, ir; unsigned codice; V3 p, da; };      // p = punto illuminato nel mondo (x nord, y alto, z est); da = finestra del pod negli assi dell'aereo
struct Funzioni {      // riempita da DCS (sotto) o dal banco
	void* (*crea)(unsigned aereo, const V3& da, const V3& p, unsigned codice); void* (*crea_ir)(unsigned aereo, const V3& da, const V3& p);
	void (*sposta)(void*, const V3&); void (*codice)(void*, unsigned); void (*spegni)(void*); bool (*vivo)(void*, unsigned& numero);      // vivo: e' ancora il punto creato da noi? numero = quello che gli ha dato DCS, 0 se non ancora noto
};
struct Punto {
	void* o = nullptr; unsigned numero = 0, cod = 0; V3 p{}, da{}; int rifatti = 0;
	void via(const Funzioni& f) { if (o && f.vivo(o, numero)) f.spegni(o); o = nullptr; numero = 0; }      // un punto che non e' piu' il nostro si dimentica, senza toccarlo
};
static bool lontani(const V3& a, const V3& b, double d) { return std::fabs(a.x - b.x) > d || std::fabs(a.y - b.y) > d || std::fabs(a.z - b.z) > d; }
struct Fascio {
	Punto l, i; bool guasto = false; enum { PROVE = 3 };
	bool uno(const Funzioni& f, Punto& k, bool si, bool ir, unsigned aereo, const Ordine& q) {
		if (!si) { k.via(f); k.rifatti = 0; return true; }
		if (k.o && !f.vivo(k.o, k.numero)) { k.o = nullptr; k.numero = 0; }      // DCS lo ha tolto da solo
		if (k.o && lontani(k.da, q.da, 1)) k.via(f);      // pod spostato rispetto all'origine (esca fuori): si rifa'
		if (!k.o) { if (k.rifatti >= PROVE) return false; if (!aereo) return true; k.rifatti++; k.o = ir ? f.crea_ir(aereo, q.da, q.p) : f.crea(aereo, q.da, q.p, q.codice); k.numero = 0; k.cod = q.codice; k.p = q.p; k.da = q.da; if (!k.o || !f.vivo(k.o, k.numero)) { k.o = nullptr; return false; } return true; }
		if (!ir && k.cod != q.codice) { f.codice(k.o, q.codice); k.cod = q.codice; }
		if (lontani(k.p, q.p, .02)) { f.sposta(k.o, q.p); k.p = q.p; }
		return true;
	}
	// stato: 1 almeno un punto acceso, 0 spento o aereo non ancora trovato, -1 guasto
	int passo(const Funzioni& f, unsigned aereo, Ordine q) {
		if (!std::isfinite(q.p.x + q.p.y + q.p.z) || q.codice < 1111 || q.codice > 1788) q.laser = q.ir = false;
		if (guasto) return -1;
		if (!uno(f, l, q.laser, false, aereo, q) || !uno(f, i, q.ir, true, aereo, q)) { guasto = true; l.via(f); i.via(f); return -1; }
		return l.o || i.o ? 1 : 0;
	}
	void spegni(const Funzioni& f) { l.via(f); i.via(f); l = i = {}; }
};
}
#ifdef _WINDOWS_
namespace las {
// Posizioni lette dal telemetro di CockpitBase.dll (2.9.34): numero di ogni oggetto a 0x1C; l'aereo sta 0x100 prima del legame che lo indica
enum { NUMERO = 0x1C, LEGAME = 0x100, CERCA = 0x400 };
static void* (*c_laser)(unsigned, const V3&, const V3&, unsigned); static void* (*c_ir)(unsigned, const V3&, const V3&); static void (*c_sposta)(void*, const V3&); static void (*c_codice)(void*, unsigned); static void (*c_uccidi)(void*); static const float* (*c_posto)(void*);
static void* tab_fine = nullptr; static char* giocatore = nullptr; static void* (*c_radio)(); static int scarto_fine = 0; static bool pronte = false, mancano = false; static const char* perche = "";
static int parte_fine(void* o) { for (int k = 8; k < CERCA; k += 8) if (*(void**)((char*)o + k) == tab_fine) return k; return 0; }      // la parte dell'oggetto che DCS usa per toglierlo, riconosciuta dalla sua tabella
static bool w_vivo(void* o, unsigned& n) {
	__try { if (!scarto_fine) scarto_fine = parte_fine(o); if (!scarto_fine || *(void**)((char*)o + scarto_fine) != tab_fine) return false; unsigned v = *(unsigned*)((char*)o + NUMERO); if (!n) n = v; return n == v; } __except (EXCEPTION_EXECUTE_HANDLER) { return false; } }
static void* w_crea(unsigned a, const V3& da, const V3& p, unsigned c) { __try { return c_laser(a, da, p, c); } __except (EXCEPTION_EXECUTE_HANDLER) { perche = "creazione del laser fallita"; return nullptr; } }
static void* w_crea_ir(unsigned a, const V3& da, const V3& p) { __try { return c_ir(a, da, p); } __except (EXCEPTION_EXECUTE_HANDLER) { perche = "creazione del puntatore fallita"; return nullptr; } }
static void w_sposta(void* o, const V3& p) { __try { c_sposta(o, p); } __except (EXCEPTION_EXECUTE_HANDLER) { mancano = true; perche = "spostamento fallito"; } }
static void w_codice(void* o, unsigned c) { __try { c_codice(o, c); } __except (EXCEPTION_EXECUTE_HANDLER) { mancano = true; perche = "cambio di codice fallito"; } }
static void w_spegni(void* o) { __try { c_uccidi((char*)o + scarto_fine); } __except (EXCEPTION_EXECUTE_HANDLER) { mancano = true; perche = "spegnimento fallito"; } }
static const Funzioni DCS{ w_crea, w_crea_ir, w_sposta, w_codice, w_spegni, w_vivo };
static bool trova() {
	if (pronte || mancano) return pronte; HMODULE g = GetModuleHandleA("WorldGeneral.dll"), w = GetModuleHandleA("World.dll"), b = GetModuleHandleA("CockpitBase.dll"); if (!g || !w || !b) return false;
	auto f = [](HMODULE m, const char* n) { return (void*)GetProcAddress(m, n); };
	(void*&)c_laser = f(g, "?create_laser_spot@woSpot@@SAPEAV1@IAEBVVec3d@osg@@0I@Z"); (void*&)c_ir = f(g, "?create_infrared_spot@woSpot@@SAPEAV1@IAEBVVec3d@osg@@0@Z"); (void*&)c_sposta = f(g, "?set_point@woSpot@@QEAAXAEBVVec3d@osg@@@Z"); (void*&)c_codice = f(g, "?set_code@woSpot@@QEAAXI@Z");
	(void*&)c_posto = f(g, "?Position@MovingObject@@UEAAAEBV?$wPosition3@M@@XZ"); tab_fine = f(g, "??_7woSpot@@6BSuicide@@@"); (void*&)c_uccidi = f(w, "?registerToKill@wSimCalendar@@SAXPEAVSuicide@@@Z"); giocatore = (char*)f(g, "?globalHumanPlane@@3PEAVIwHumanPlane@@EA"); (void*&)c_radio = f(b, "?c_get_communicator@cockpit@@YAPEAVwHumanCommunicator@@XZ");
	pronte = c_laser && c_ir && c_sposta && c_codice && c_posto && tab_fine && c_uccidi && c_radio && giocatore; if (!pronte) { mancano = true; perche = "funzioni di DCS non trovate"; } return pronte;
}
// Numero del nostro aereo per DCS. Si parte dall'oggetto delle radio (c_get_communicator: nella 2.9.34 il legame con l'aereo e' a 0x40) e, se manca, dall'aereo del giocatore (globalHumanPlane, due passi). In sola lettura si cerca l'oggetto che sta davvero dove siamo noi: entro 200 m su tutti e tre gli assi, altrimenti 0 = non trovato
static bool leggibile(const void* p, size_t n) { MEMORY_BASIC_INFORMATION m; if ((size_t)p < 0x10000 || ((size_t)p & 7) || !VirtualQuery(p, &m, sizeof m) || m.State != MEM_COMMIT || (m.Protect & (PAGE_NOACCESS | PAGE_GUARD))) return false; return (char*)p + n <= (char*)m.BaseAddress + m.RegionSize; }
static unsigned siamo_noi(char* m, double x, double y, double z) {
	if (!leggibile(m, 0x200)) return 0;
	__try { const float* p = c_posto(m); if (!p || ((size_t)p & 3) || !leggibile((void*)((size_t)p & ~(size_t)7), 72)) return 0; p += 12; if (!(std::fabs(p[0] - x) < 200 && std::fabs(p[1] - y) < 200 && std::fabs(p[2] - z) < 200)) return 0; return *(unsigned*)(m + NUMERO); } __except (EXCEPTION_EXECUTE_HANDLER) { return 0; } }
#ifdef PROVA
// Solo prove: il cercatore di DCS (detectLaserSpot), messo 2 km a sud e 2 km sopra il punto e puntato verso di lui, lo vede con quel codice? Un bit per ogni valore provato del secondo argomento, che non e' documentato
static int cercatore(const V3& p, unsigned cod, float* dv) {
	typedef bool (*D)(const float*, float, float*, unsigned); static D d = (D)GetProcAddress(GetModuleHandleA("WorldGeneral.dll"), "?detectLaserSpot@woSpot@@SA_NAEAV?$wPosition3@M@@MAEAVVec3f@osg@@I@Z"); if (!d) return -1;
	const float r = .70710678f; alignas(16) float m[16] = { r, -r, 0, 0, r, r, 0, 0, 0, 0, 1, 0, (float)p.x - 2000, (float)p.y + 2000, (float)p.z, 0 }; const float q[] = { .2f, 1, 30, 20000 }; int s = 0;
	for (int i = 0; i < 4; i++) { alignas(16) float o[4] = {}; __try { if (d(m, q[i], o, cod)) { s |= 1 << i; dv[0] = o[0]; dv[1] = o[1]; dv[2] = o[2]; } } __except (EXCEPTION_EXECUTE_HANDLER) { return -2; } } return s;
}
#endif
static int dove = 0;      // da dove e' stato trovato: 0 mai, 1000 + posto = radio, 5000 + posto = aereo del giocatore
static char* radio() { __try { return (char*)c_radio(); } __except (EXCEPTION_EXECUTE_HANDLER) { return nullptr; } }
static char* legame(char* o, int fino, double x, double y, double z, int& k) { for (k = 0; k < fino && leggibile(o + k, 8); k += 8) { char* q = *(char**)(o + k); if ((size_t)q > 0x20000 && siamo_noi(q - LEGAME, x, y, z)) return q - LEGAME; } return nullptr; }
static unsigned aereo(double x, double y, double z) {
	static char* noto = nullptr; static int attesa = 0; unsigned n; if (noto && (n = siamo_noi(noto, x, y, z))) return n; noto = nullptr; if (attesa > 0) { attesa--; return 0; } attesa = 30; int k = 0;      // se non c'e' si riprova ogni 30 passi
	char* c = radio(); if (c && leggibile(c, 8) && (noto = legame(c, 0x200, x, y, z, k))) { dove = 1000 + k; return siamo_noi(noto, x, y, z); }
	char* g = *(char**)giocatore; if (g && leggibile(g, 8)) for (int q = 0; q < CERCA && leggibile(g + q, 8); q += 8) { char* l = *(char**)(g + q); if ((size_t)l > 0x20000 && leggibile(l, 8) && (noto = legame(l, 0x50, x, y, z, k))) { dove = 5000 + q; return siamo_noi(noto, x, y, z); } }
	return 0;
}
}
#endif
