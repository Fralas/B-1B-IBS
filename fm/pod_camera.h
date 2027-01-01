// Telecamera orientabile del pod: codice nostro. DCS costruisce l'inquadratura di ccGunCamera (fissa) a ogni immagine; subito dopo qui si riscrivono direzione e campo.
// Non si tocca il codice di DCS: la sola telecamera del pod riceve una copia privata della propria tabella di funzioni, con una voce cambiata.
// La disposizione interna non e' documentata: ogni passo e' verificato e al primo dubbio ci si ferma, lasciando la telecamera fissa.
#pragma once
#include <atomic>
#include <cmath>
#include <cstring>
namespace pod {
struct Mira { double x, y, z, campo; bool attiva; int sensore, prova; };      // punto guardato nel mondo (x nord, y alto, z est), campo orizzontale in radianti
// assi della ripresa verso il punto, orizzonte livellato: avanti, alto, destra. Falso se il punto e' troppo vicino o i numeri non sono validi
inline bool assi(const double o[3], const Mira& m, float a[3], float u[3], float d[3]) {
	double x = m.x - o[0], y = m.y - o[1], z = m.z - o[2], r = std::sqrt(x * x + y * y + z * z); if (!std::isfinite(r) || r < 5) return false; x /= r; y /= r; z /= r;
	double h = std::sqrt(x * x + z * z); double dx, dz; if (h < 1e-4) return false; dx = -z / h; dz = x / h;      // destra = avanti x alto del mondo
	a[0] = (float)x; a[1] = (float)y; a[2] = (float)z; d[0] = (float)dx; d[1] = 0; d[2] = (float)dz;
	u[0] = (float)(-dz * y); u[1] = (float)(dz * x - dx * z); u[2] = (float)(dx * y); return true;      // alto = destra x avanti
}
inline float verticale(double campo, double prop) { return (float)(2 * std::atan(std::tan(campo / 2) / prop)); }
// L'avionica da' un punto nuovo fino a 60 volte al secondo (20 senza ciclo.lua), ma DCS la chiama a fotogramma: i punti arrivano a intervalli irregolari (per esempio 48 e 64 ms). Muoversi "da qui al punto nuovo" ripeteva quell'irregolarita' nell'immagine.
// Qui i punti finiscono in una piccola fila e si leggono a velocita' costante, con un ritardo di poco piu' di un passo: la testina di lettura si corregge piano, quindi l'irregolarita' degli arrivi non si vede.
// Si interpola fra le direzioni e non fra i punti: a volo radente un punto a terra scappa di chilometri.
struct Filo {
	static constexpr double RITARDO = 1.25; double T = .05; static constexpr int K = 8; Mira c[K]{}, ora{}; double testa = 0, eta = 0, n = -1; long ult = 0, primo = 0;      // T = intervallo medio fra due punti, misurato; RITARDO in passi; ult, primo = ultimo e primo punto in fila
	static bool verso(const double o[3], const Mira& m, double v[3], double& d) { v[0] = m.x - o[0]; v[1] = m.y - o[1]; v[2] = m.z - o[2]; d = std::sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]); if (!(d > 5)) return false; for (int k = 0; k < 3; k++) v[k] /= d; return true; }
	const Mira& passo(double dt, const double o[3], const Mira& nuova, double numero) {      // numero = conta gli invii dell'avionica
		if (!nuova.attiva || !ora.attiva) { ult = primo = 0; c[0] = ora = nuova; testa = 0; eta = 0; n = numero; return ora; }
		eta += dt; if (numero != n) { if (ult > primo) { double g = eta < .008 ? .008 : eta > .1 ? .1 : eta; T += (g - T) * .06; } n = numero; ult++; c[ult % K] = nuova; eta = 0; if (ult - primo >= K - 1) primo = ult - K + 2; }
		double giusta = ult + (eta < 2 * T ? eta / T : 2) - RITARDO, e = giusta - testa; testa += dt / T * (1 + (e > 1 ? 1 : e < -1 ? -1 : e) * .25); if (e > 2 || e < -2) testa = giusta;      // correzione lenta: un quarto di passo per ogni passo d'errore
		if (testa > ult) testa = (double)ult; if (testa < primo) testa = (double)primo;
		long i = (long)testa; if (i >= ult) i = ult > primo ? ult - 1 : ult; const Mira &a = c[i % K], &b = c[(i < ult ? i + 1 : i) % K]; double s = testa - i; s = s < 0 ? 0 : s > 1 ? 1 : s;
		double p[2][3], d[2]; ora = s < .5 ? a : b; ora.attiva = true; ora.sensore = nuova.sensore; ora.prova = nuova.prova; if (s <= 0 || s >= 1) return ora;
		if (!verso(o, a, p[0], d[0]) || !verso(o, b, p[1], d[1])) return ora;
		double v[3], r = 0; for (int k = 0; k < 3; k++) { v[k] = p[0][k] * (1 - s) + p[1][k] * s; r += v[k] * v[k]; } r = std::sqrt(r); if (!(r > .05)) return ora;      // direzioni opposte: niente via di mezzo
		double q = 1 / ((1 - s) / d[0] + s / d[1]) / r; ora.x = o[0] + v[0] * q; ora.y = o[1] + v[1] * q; ora.z = o[2] + v[2] * q;
		if (a.campo > 0 && b.campo > 0) ora.campo = a.campo * std::pow(b.campo / a.campo, s); return ora;
	}
};
}
#ifdef _WINDOWS_
namespace pod {
enum { VOCI = 44, V_DISEGNA = 9, V_VISTA = 21, V_POSTO = 22, V_CONDIZIONE = 23, SCHERMO = 0 };
static const float CAMPO_FISSO = .6981317f, PROP = 1.5f;      // CAMPO e proporzione di avio/camera.lua: servono a riconoscere la telecamera
static void* copia[VOCI + 1]; static void** originale = nullptr; static void* oggetto = nullptr; static bool rifiutata = false; static const char* perche = "";
static std::atomic<unsigned> giro_{ 0 }; static Mira mira[2]; static std::atomic<long> applicate{ 0 }; static double posto[3]; static std::atomic<float> scarto[3];      // scarto: di quanto il modello e' disegnato avanti all'origine (dcs.cpp, muovi_origine), assi del mondo
static void punta(const Mira& m) { unsigned g = giro_.load(std::memory_order_relaxed) + 1; mira[g & 1] = m; giro_.store(g, std::memory_order_release); }
static bool circa(float a, float b) { return std::fabs(a - b) < 1e-3f; }
static bool terna(const float* a, const float* b, const float* c) { auto p = [](const float* x, const float* y) { return x[0] * y[0] + x[1] * y[1] + x[2] * y[2]; }; return std::fabs(p(a, a) - 1) < .01 && std::fabs(p(b, b) - 1) < .01 && std::fabs(p(c, c) - 1) < .01 && std::fabs(p(a, b)) < .01 && std::fabs(p(a, c)) < .01 && std::fabs(p(b, c)) < .01; }
static void* __fastcall vista(void* o) {
	void* c = ((void*(__fastcall*)(void*))originale[V_VISTA])(o); if (rifiutata || !c) return c;
	__try {
		Mira m = mira[giro_.load(std::memory_order_acquire) & 1]; if (!m.attiva) return c;
		char* q = (char*)c; float *a = (float*)(q + 0x230), *u = (float*)(q + 0x240), *d = (float*)(q + 0x250), *p = (float*)(q + 0x260), *f = (float*)(q + 0x2b0); double pos[3];
		((void*(__fastcall*)(void*, double*))originale[V_POSTO])(o, pos);
		if (!circa(f[0], CAMPO_FISSO) || !circa(f[2], PROP) || !terna(a, u, d) || std::fabs(p[0] - pos[0]) > 1 || std::fabs(p[1] - pos[1]) > 1 || std::fabs(p[2] - pos[2]) > 1) { rifiutata = true; perche = "inquadratura diversa dal previsto"; return c; }
		for (int i = 0; i < 3; i++) { float s = scarto[i].load(std::memory_order_relaxed); p[i] += s; pos[i] += s; }
		float A[3], U[3], D[3]; if (!(m.campo > .001 && m.campo < 2) || !assi(pos, m, A, U, D)) return c;
		std::memcpy(a, A, 12); std::memcpy(u, U, 12); std::memcpy(d, D, 12); f[0] = (float)m.campo; f[1] = verticale(m.campo, f[2]); std::memcpy(posto, pos, sizeof pos); applicate++;
	} __except (EXCEPTION_EXECUTE_HANDLER) { rifiutata = true; perche = "lettura fallita"; }
	return c;
}
// quale ripresa chiede DCS: 0 spenta, 8 tieni l'ultima, 1 TV, 11 infrarosso, 13 luce scarsa
static std::atomic<int> ritmo{ 0 };      // 0 = cadenza normale; valori negativi solo nelle prove
// Una ripresa ogni tre fotogrammi, sempre. Provato in DCS il 25/12/2026: con una ripresa per fotogramma lo schermo resta nero o fermo, con ritmi a tempo (30 o 60 al secondo) scorre a tratti; ogni tre fotogrammi scorre regolare.
// Dei tre fotogrammi pero' ne va bene uno solo: se la ripresa cade su un altro, DCS chiama "disegna" e lo schermo resta sull'immagine vecchia (6 aperture buone senza chiamate, 1 ferma per 22 s con una chiamata a ogni ripresa). La chiamata fa da spia: si ritarda di un fotogramma finche' non sparisce.
static std::atomic<bool> fuori_passo{ false };
static bool tocca() {
	static int giro = 0;
#ifdef PROVA
	int r = ritmo.load(std::memory_order_relaxed); if (r <= -10) { int l = -r / 10, h = -r % 10; giro = (giro + 1) % (l + h); return giro < l; }      // l fotogrammi di ripresa e h di pausa
#endif
	// un fotogramma di ritardo, poi tre riprese di prova prima di giudicare ancora: a DCS ne servono almeno due di fila sul fotogramma giusto (spostando a ogni ripresa non si agganciava mai)
	static int riprese = 0; if (fuori_passo.exchange(false) && riprese >= 3) { riprese = 0; return false; }
	giro = (giro + 1) % 3; if (giro) return false; riprese++; return true;
}
static std::atomic<long> chieste[4], disegnate{ 0 }; static std::atomic<long> vive{ 0 }; static std::atomic<bool> tieni{ false };      // tieni: fra la fine di una ripresa e l'inizio della seguente resta l'ultima immagine invece del nero
#ifdef PROVA
static char tr[1024]; static std::atomic<int> ntr{ 0 };      // traccia: per ogni fotogramma che cosa chiede DCS, che cosa rispondiamo noi (maiuscola = ripresa), * = disegnata
static void segna(char c) { int n = ntr.load(); if (n < 1000) { tr[n] = c; ntr = n + 1; } }
#else
static void segna(char) {}
#endif
static int __fastcall condizione(void* o) {
	int c = ((int(__fastcall*)(void*))originale[V_CONDIZIONE])(o); chieste[c == 0 ? 0 : c == 1 ? 1 : c == 8 ? 2 : 3]++; const Mira& m = mira[giro_.load(std::memory_order_acquire) & 1];
	// Il ritmo lo decidiamo noi: DCS ne riprende 30 al secondo a intervalli irregolari
	int nativa = c; if (ritmo.load(std::memory_order_relaxed) == -99) { segna(c == 1 ? 'A' : c == 8 ? 'b' : c ? 'x' : 'o'); if (c == 1) vive++; return c == 1 && m.sensore > 1 ? m.sensore : c; }
	if (rifiutata) return c; bool vuoto = !c && tieni.load(std::memory_order_relaxed); if (!c && !vuoto) return 0; if (c == 1 || c == 8 || vuoto) c = m.prova == 1 || m.prova == 4 || tocca() ? 1 : 8; segna(char((nativa == 1 ? 'a' : nativa == 8 ? 'b' : 'o') - (c == 1 ? 32 : 0))); if (c == 1) vive++; return c == 1 && m.sensore > 1 ? m.sensore : c;
}
static void __fastcall disegna(void* o) { disegnate++; fuori_passo = true; segna('*'); ((void(__fastcall*)(void*))originale[V_DISEGNA])(o); }
static void** cerca() {      // la telecamera sta nell'elenco pubblico degli schermi interni di DCS
	HMODULE b = GetModuleHandleA("CockpitBase.dll"); if (!b) return nullptr; void*** v = (void***)GetProcAddress(b, "?render_targets@ccDrawable@cockpit@@2V?$vector@PEAVccDrawable@cockpit@@V?$allocator@PEAVccDrawable@cockpit@@@ed@@@ed@@A");
	if (!v) { rifiutata = true; perche = "elenco degli schermi non trovato"; return nullptr; } if (!v[0] || v[1] - v[0] <= SCHERMO || v[1] - v[0] > 64) return nullptr; return (void**)v[0][SCHERMO];
}
static bool sicura(void** t) {      // il nome della classe e una funzione nota devono essere al loro posto
	char* b = (char*)GetModuleHandleA("CockpitBase.dll"); int* l = (int*)t[-1]; if (l[0] != 1 || l[1] != 0) return false; if (std::strncmp(b + l[3] + 16, ".?AVccGunCamera@cockpit@@", 25)) return false;
	return t[V_CONDIZIONE] == (void*)GetProcAddress((HMODULE)b, "?get_screen_condition@ccIndicator@cockpit@@UEAA?AW4TVScreenCondition@@XZ");
}
static void lascia() { __try { if (oggetto && (void*)cerca() == oggetto && *(void***)oggetto == copia + 1) *(void***)oggetto = originale; } __except (EXCEPTION_EXECUTE_HANDLER) {} oggetto = nullptr; }
static void aggancia() {      // da ripetere: la telecamera nasce con la cabina
	if (rifiutata) { if (oggetto) lascia(); return; }
	__try {
		void** o = cerca(); if (!o || *(void***)o == copia + 1) return; void** t = *(void***)o; if (!sicura(t)) { rifiutata = true; perche = "tabella diversa dal previsto"; return; }
		std::memcpy(copia, t - 1, sizeof copia); originale = t; copia[1 + V_VISTA] = (void*)&vista; copia[1 + V_CONDIZIONE] = (void*)&condizione; copia[1 + V_DISEGNA] = (void*)&disegna;
		HMODULE io; GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_PIN, (LPCSTR)&vista, &io);      // la libreria resta caricata finche' DCS puo' chiamarla
		oggetto = o; *(void** volatile*)o = copia + 1;
	} __except (EXCEPTION_EXECUTE_HANDLER) { rifiutata = true; perche = "aggancio fallito"; }
}
}
#endif
