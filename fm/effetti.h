// Effetti dell'aereo: tremori di cruscotto e pannelli, oggetti non fissati, condensa (ali, cono transonico, vortici), fumo delle gomme, spruzzi.
// Solo calcolo, nessuna dipendenza da DCS: si collauda con collaudo_effetti.cpp (compila.ps1 -Effetti). Assi del velivolo: x avanti, y alto, z destra.
// Quello che DCS non fornisce (umidita', stato della pista) e' stimato qui e dichiarato con (s). Ampiezze, frequenze e soglie sono stime nostre, salvo dove indicato.
#pragma once
#include <cmath>
#include <algorithm>
namespace eff {
inline double lim(double x, double a, double b) { return x < a ? a : x > b ? b : x; }
inline double liscio(double a, double b, double x) { double t = lim((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); }
struct V3 { double x = 0, y = 0, z = 0; };

// ---------------------------------------------------------------- argomenti della cabina, scritti come parametri e letti da mainpanel_init.lua.
// genera_mod.py legge questa tabella: numero e nome stanno solo qui.
enum { DASH_ALTO, DASH_LATO, DASH_BECC, TETTO_ALTO, TETTO_LATO, RETRO_ALTO, RETRO_LATO, PIED_LATO, NT,
	CINGHIA_SX = NT, CINGHIA_DX, LAMP_SX_LATO, LAMP_SX_AVANTI, LAMP_DX_LATO, LAMP_DX_AVANTI, MATITA_1, MATITA_2, CAVO_SX, CAVO_DX, PAGINA_SX, PAGINA_DX, PENNA_SX_AVANTI, PENNA_SX_LATO, PENNA_DX_AVANTI, PENNA_DX_LATO, NARG };
struct Arg { int n; const char* nome; };
static const Arg ARG[NARG] = {
	{ 2640, "B1B_EFF_DASH_ALTO" }, { 2641, "B1B_EFF_DASH_LATO" }, { 2642, "B1B_EFF_DASH_BECC" }, { 2643, "B1B_EFF_TETTO_ALTO" }, { 2644, "B1B_EFF_TETTO_LATO" }, { 2645, "B1B_EFF_RETRO_ALTO" }, { 2646, "B1B_EFF_RETRO_LATO" }, { 2647, "B1B_EFF_PIED_LATO" },
	{ 2650, "B1B_EFF_CINGHIA_SX" }, { 2651, "B1B_EFF_CINGHIA_DX" }, { 2652, "B1B_EFF_LAMP_SX_LATO" }, { 2653, "B1B_EFF_LAMP_SX_AVANTI" }, { 2654, "B1B_EFF_LAMP_DX_LATO" }, { 2655, "B1B_EFF_LAMP_DX_AVANTI" }, { 2656, "B1B_EFF_MATITA_1" }, { 2657, "B1B_EFF_MATITA_2" },
	{ 2658, "B1B_EFF_CAVO_SX" }, { 2659, "B1B_EFF_CAVO_DX" }, { 2660, "B1B_EFF_PAGINA_SX" }, { 2661, "B1B_EFF_PAGINA_DX" }, { 2662, "B1B_EFF_PENNA_SX_AVANTI" }, { 2663, "B1B_EFF_PENNA_SX_LATO" }, { 2664, "B1B_EFF_PENNA_DX_AVANTI" }, { 2665, "B1B_EFF_PENNA_DX_LATO" } };

// ---------------------------------------------------------------- stato del volo, riempito da dcs.cpp
struct Stato {
	V3 f{ 0, 9.80665, 0 };                                  // forza specifica in cabina, m/s2 (a terra fermi 0, 9.81, 0)
	double V = 0, mach = 0, q = 0, cl = 0, alfa = 0, alfa_lim = .2, nz = 1, T = 288.15, p = 101325;
	double freccia = 25, slat = 0, flap = 0, carrello = 0, aerofreno = 0, vani = 0;
	double n1 = 0, pb = 0, guasto = 0;                      // giri 0..1, postbruciatore medio 0..1, vibrazione da guasto
	bool terra = false, antiskid = true; double vt = 0;     // velocita' al suolo
	double freno[3] = { 0, 0, 0 }, contatto[3] = { 0, 0, 0 };      // muso, sinistro, destro: freno 0..1, forza a terra N
	double nuvola = -1, pioggia = -1;                       // da ed_fm_set_clouds_density; negativi = dato non valido
};

// ---------------------------------------------------------------- vibrazioni
struct Vibra { double motori, aria, transonico, sporco, buffet, pista, freni, guasto, tutto; };      // m/s2 efficaci circa
inline double campana(double x, double a, double m, double b) { return x <= a || x >= b ? 0 : x < m ? liscio(a, m, x) : 1 - liscio(m, b, x); }
inline Vibra vibrazioni(const Stato& s) {
	Vibra v; double qk = lim(s.q / 8000, 0, 1.5);
	v.motori = .08 * s.n1 + .40 * s.pb; v.aria = .45 * lim(s.q / 60000, 0, 1.3);
	v.transonico = 1.1 * campana(s.mach, .93, .985, 1.07) * lim(s.q / 25000, .15, 1.2);                       // urti mobili sull'ala e sulla fusoliera
	v.sporco = (s.terra ? .3 : 1) * qk * (.55 * s.carrello + .30 * s.flap + .10 * s.slat) + (s.terra ? 0 : (.9 * s.aerofreno + .35 * s.vani) * lim(s.q / 20000, 0, 1.3));
	v.buffet = s.terra ? 0 : 2.7 * liscio(.82, 1.12, s.alfa / std::max(s.alfa_lim, .02)) * qk / 1.5 * 1.2;       // comincia poco prima dell'avviso di stallo
	v.pista = s.terra ? 1.0 * lim(s.vt / 65, 0, 1.2) + .25 * liscio(.5, 4, s.vt) : 0;
	v.freni = s.terra ? 1.1 * std::max(s.freno[1], s.freno[2]) * liscio(1, 12, s.vt) * (s.antiskid ? 1 : 1.5) : 0; v.guasto = 1.5 * s.guasto;
	v.tutto = std::sqrt(v.motori * v.motori + v.aria * v.aria + v.transonico * v.transonico + v.sporco * v.sporco + v.buffet * v.buffet + v.pista * v.pista + v.freni * v.freni + v.guasto * v.guasto); return v;
}
struct Caso { unsigned seme = 4271; double operator()() { seme = seme * 1664525u + 1013904223u; return seme / 2147483648.0 - 1; } };      // -1..1, serie propria

// Pannelli su supporti elastici: un modo per argomento. Frequenze fra 4 e 9 Hz: sotto la meta' dei fotogrammi anche a 30 al secondo, cosi' il moto si vede liscio e non a scatti falsi.
// Uscita 1 = corsa piena nel modello (2,5 mm in alto, 2 mm di lato, 0,15 gradi); la tangente iperbolica impedisce di superarla.
struct Modo { double hz, z, gx, gy, gz, vib; };
static const Modo MODI[NT] = {
	{ 6.3, .10, 0, .055, 0, .30 }, { 5.1, .11, 0, 0, .060, .24 }, { 7.4, .10, .050, .020, 0, .22 },
	{ 7.9, .09, 0, .050, 0, .32 }, { 5.9, .10, 0, 0, .055, .30 }, { 5.6, .11, 0, .045, 0, .24 }, { 4.7, .12, 0, 0, .050, .20 }, { 6.8, .12, 0, 0, .040, .16 } };
struct Pannelli {
	double a[NT] = {}, v[NT] = {}, r[NT] = {}, lento[3] = {}; Caso caso;
	double uscita(int i) const { return std::tanh(a[i]); }
	void passo(double h, const V3& f, double vib) {
		double g[3] = { f.x, f.y - 9.80665, f.z }, d[3];
		// i pannelli sono rigidi: a g costanti non si spostano, li muovono solo colpi e variazioni rapide (sopra circa 1 Hz)
		for (int k = 0; k < 3; k++) { g[k] = lim(g[k], -60, 60); lento[k] += (g[k] - lento[k]) * h * 6; d[k] = g[k] - lento[k]; }
		for (int i = 0; i < NT; i++) {
			const Modo& m = MODI[i]; double w = 6.283185307 * m.hz; r[i] += -r[i] * h * 45 + caso() * std::sqrt(h * 45) * 1.7;
			double u = m.gx * d[0] + m.gy * d[1] + m.gz * d[2] + m.vib * .5 * vib * r[i];
			v[i] += h * (w * w * (u - a[i]) - 2 * m.z * w * v[i]); a[i] += h * v[i]; if (std::fabs(a[i]) > 3) { a[i] = a[i] > 0 ? 3 : -3; v[i] *= -.3; }
		}
	}
};

// ---------------------------------------------------------------- oggetti non fissati
// Pendolo: filo o cinghia di lunghezza l, angolo da fermo 0, fermo di gomma a max. Positivo = verso coda o verso sinistra (l'oggetto resta indietro).
struct Pendolo {
	double t = 0, v = 0; double max, l, c, vib;
	Pendolo(double m, double l_, double c_, double vb) : max(m), l(l_), c(c_), vib(vb) {}
	void passo(double h, double lato, double alto, double rum) {
		double acc = (lato * std::cos(t) - alto * std::sin(t)) / l + rum * vib / l - c * v; v += h * acc; t += h * v;
		if (std::fabs(t) > max) { t = t > 0 ? max : -max; v *= -.35; }
	}
	double uscita() const { return t / max; }
};
// Molla: braccio flessibile che si piega sotto carico (lampade a collo d'oca)
struct Molla {
	double a = 0, v = 0, hz, z, g, vib; Molla(double f, double z_, double g_, double vb) : hz(f), z(z_), g(g_), vib(vb) {}
	void passo(double h, double acc, double rum) { double w = 6.283185307 * hz; v += h * (w * w * (g * acc + vib * rum - a) - 2 * z * w * v); a += h * v; if (std::fabs(a) > 2.5) { a = a > 0 ? 2.5 : -2.5; v *= -.3; } }
	double uscita() const { return std::tanh(a); }
};
// Matita sul tavolino: rotola di lato vincendo un attrito, fra due sponde. x in frazione della corsa (corsa in m)
struct Rotola {
	double x = 0, v = 0, corsa, mu; Rotola(double c, double m) : corsa(c), mu(m) {}
	void passo(double h, double lato, double alto, double scossa) {
		double n = std::max(0.0, alto), a = -lato, att = mu * n * (1 - .6 * lim(scossa / 3, 0, 1));      // le scosse la aiutano a partire
		if (std::fabs(v) < 1e-4 && std::fabs(a) <= att) { v = 0; return; }
		double s = std::fabs(v) > 1e-4 ? (v > 0 ? 1 : -1) : (a > 0 ? 1 : -1), dv = h * a, fr = h * att; v += dv; if (v * s > 0) v = v * s > fr ? v - s * fr : 0; else if (std::fabs(v) < fr) v = 0;
		x += h * v / corsa; if (std::fabs(x) > 1) { x = x > 0 ? 1 : -1; v *= -.25; }
	}
};
// Pagine della lista di controllo: tenute dall'anello su un lato, si alzano quando il peso manca. 0 chiuse, 1 aperte di 25 gradi
struct Pagine {
	double a = 0, v = 0;
	void passo(double h, double alto, double rum) { double g = -alto * 1.6 + rum * .8; v += h * (g / .12 - 9 * v - (a > .75 ? 400 * (a - .75) : 0)); a += h * v; if (a < 0) { a = 0; v *= -.12; if (std::fabs(v) < .02) v = 0; } if (a > 1) { a = 1; v *= -.2; } }
};
struct Oggetti {
	Pendolo cin[2] = { { .9, .085, 3.5, .05 }, { .9, .085, 3.7, .05 } }, cavo[2] = { { .25, .20, 4.5, .04 }, { .25, .21, 4.2, .04 } }, pen[4] = { { .7, .121, 1.2, .045 }, { .7, .121, 1.2, .045 }, { .7, .115, 1.3, .045 }, { .7, .115, 1.3, .045 } };
	Molla lam[4] = { { 3.4, .06, .030, .11 }, { 4.1, .06, .024, .10 }, { 3.6, .06, .030, .11 }, { 3.9, .06, .024, .10 } }; Rotola mat[2] = { { .022, .10 }, { .016, .13 } }; Pagine pag[2]; double r[8] = {}, scossa = 0; Caso caso;
	double uscita(int i) const {
		switch (i) { case CINGHIA_SX: return cin[0].uscita(); case CINGHIA_DX: return cin[1].uscita(); case MATITA_1: return mat[0].x; case MATITA_2: return mat[1].x; case CAVO_SX: return cavo[0].uscita(); case CAVO_DX: return cavo[1].uscita(); case PAGINA_SX: return pag[0].a; case PAGINA_DX: return pag[1].a; }
		return i >= PENNA_SX_AVANTI ? pen[i - PENNA_SX_AVANTI].uscita() : lam[i - LAMP_SX_LATO].uscita();
	}
	void passo(double h, const V3& f, double vib) {
		double x = lim(f.x, -60, 60), y = lim(f.y, -60, 60), z = lim(f.z, -60, 60); for (double& q : r) q += -q * h * 30 + caso() * std::sqrt(h * 30) * 1.7; scossa += (std::fabs(y - 9.80665) + vib - scossa) * h * 8;
		for (int k = 0; k < 2; k++) { cin[k].passo(h, x, y, r[k] * vib); cavo[k].passo(h, x, y, r[k + 2] * vib); mat[k].passo(h, z, y, scossa); pag[k].passo(h, y, r[k + 4] * vib); }
		for (int k = 0; k < 4; k++) { pen[k].passo(h, k & 1 ? z : x, y, r[k + 4] * vib); lam[k].passo(h, k & 1 ? x : z, r[k] * vib); }
	}
};

// ---------------------------------------------------------------- condensa
// Tensione di vapore saturo, Pa (formula di Magnus, coefficienti WMO)
inline double saturo(double T) { double c = std::max(T, 160.) - 273.15; return 611.2 * std::exp(17.62 * c / (243.12 + c)); }
// Umidita' relativa: DCS non la da'. (s) dentro le nubi 1, con pioggia .92, altrimenti .55 vicino al suolo che cala salendo
inline double umidita(const Stato& s) { double z = 44330 * (1 - std::pow(lim(s.p, 5000, 105000) / 101325, .1903)), u = .55 - .30 * lim(z / 9000, 0, 1); if (s.nuvola > 0) u += (1 - u) * liscio(0, .25, s.nuvola); if (s.pioggia > 0) u = std::max(u, .92 * liscio(0, .15, s.pioggia)); return lim(u, 0, 1); }
// Quanta nebbia si forma dove la pressione scende di cp: l'aria si espande senza scambio di calore, si raffredda e supera la saturazione.
// da, a: sovrasaturazioni (rapporto) a cui la nebbia comincia e diventa piena. Sull'ala l'aria passa in pochi millesimi di secondo e serve molta sovrasaturazione; nel nocciolo di un vortice resta a lungo e ne basta poca.
inline double nebbia(double cp, double M, double T, double p, double ur, double da, double a) {
	double k = lim(1 + .7 * M * M * cp, .22, 1), Tl = T * std::pow(k, 2 / 7.), s = ur * k * saturo(T) / saturo(Tl), acqua = ur * saturo(T) / (461.5 * T) * 1000;      // g/m3: in aria fredda e secca non c'e' acqua da vedere
	return s <= da ? 0 : liscio(std::log(da), std::log(a), std::log(s)) * lim(acqua / 5, 0, 1) * lim(p / 60000, .3, 1);
}
struct Condensa { double ala = 0, cono = 0, radice = 0, punta = 0, bordo_flap = 0, posto_cono = 0; };
inline Condensa condensa(const Stato& s, double ur) {
	Condensa c; if (s.V < 30) return c; double cl = std::max(0., s.cl), pulito = std::max(0., cl - .75 * s.flap), k = lim((s.freccia - 25) / 42.5, 0, 1);
	c.ala = nebbia(-(.1 + 1.05 * cl), s.mach, s.T, s.p, ur, 2, 13);
	c.radice = nebbia(-4 * cl * cl * (.45 + .55 * k) * (1 - .6 * s.flap), s.mach, s.T, s.p, ur, 2, 15);                          // vortice della radice alare: piu' forte ad ali indietro
	c.punta = nebbia(-(.2 + 8 * pulito * pulito * (1 - .35 * k)), s.mach, s.T, s.p, ur, 2.4, 9);
	c.bordo_flap = nebbia(-(4.5 * s.flap * (.6 + .4 * cl)), s.mach, s.T, s.p, ur, 1.6, 6) * liscio(.15, .8, s.flap);
	double b = std::pow(campana(s.mach, .91, .99, 1.08), .6); c.cono = b * nebbia(-.62, s.mach, s.T, s.p, ur, 1.5, 12); c.posto_cono = liscio(.94, 1.03, s.mach);      // l'onda d'urto arretra con il Mach
	return c;
}

// ---------------------------------------------------------------- scie: linee di punti per l'effetto "LERX vortex" dell'interfaccia di DCS (posizione, velocita', raggio, opacita' per punto)
struct Punto { V3 p, v; double r = .1, o = 0; };
struct Scia { static const int N = 24; Punto k[N]; int n = 0; double opacita = 0; };
enum { S_RADICE_SX, S_RADICE_DX, S_PUNTA_SX, S_PUNTA_DX, S_FLAP_SX, S_FLAP_DX, S_FUMO_N, S_FUMO_SX, S_FUMO_DX, S_SPRUZZO_SX, S_SPRUZZO_DX, NS };
struct Posa { V3 p; double q[4] = { 0, 0, 0, 1 }; };      // posto dell'aereo nel mondo e assetto (x y z w)
inline V3 al_mondo(const Posa& a, V3 b) { double x = a.q[0], y = a.q[1], z = a.q[2], w = a.q[3];
	return { a.p.x + (1 - 2 * (y * y + z * z)) * b.x + 2 * (x * y - w * z) * b.y + 2 * (x * z + w * y) * b.z, a.p.y + 2 * (x * y + w * z) * b.x + (1 - 2 * (x * x + z * z)) * b.y + 2 * (y * z - w * x) * b.z, a.p.z + 2 * (x * z - w * y) * b.x + 2 * (y * z + w * x) * b.y + (1 - 2 * (x * x + y * y)) * b.z }; }
inline V3 al_corpo(const Posa& a, V3 m) { double x = a.q[0], y = a.q[1], z = a.q[2], w = a.q[3], X = m.x - a.p.x, Y = m.y - a.p.y, Z = m.z - a.p.z;
	return { (1 - 2 * (y * y + z * z)) * X + 2 * (x * y + w * z) * Y + 2 * (x * z - w * y) * Z, 2 * (x * y - w * z) * X + (1 - 2 * (x * x + z * z)) * Y + 2 * (y * z + w * x) * Z, 2 * (x * z + w * y) * X + 2 * (y * z - w * x) * Y + (1 - 2 * (x * x + y * y)) * Z }; }
// Coda di punti lasciati nell'aria: restano dove sono nati (piu' il vento) mentre l'aereo va avanti, quindi in virata la scia curva da sola e il fumo resta sulla pista.
struct Coda {
	struct Q { V3 p; double eta = 0, i = 0; } k[Scia::N]; int n = 0;
	void nasce(V3 p, double i) { int m = std::min(n, Scia::N - 1); for (int j = m; j > 0; j--) k[j] = k[j - 1]; k[0] = { p, 0, i }; n = m + 1; }
	void passo(double dt, const V3& vento, double vita, double sale) { for (int j = 0; j < n; j++) { k[j].eta += dt; k[j].p.x += vento.x * dt; k[j].p.y += (vento.y + sale) * dt; k[j].p.z += vento.z * dt; } while (n && k[n - 1].eta > vita) n--; }
};
inline void tangenti(Scia& s, double vel) { for (int i = 0; i < s.n; i++) { V3 a = s.k[std::max(0, i - 1)].p, b = s.k[std::min(s.n - 1, i + 1)].p; double d = std::sqrt((b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y) + (b.z - a.z) * (b.z - a.z)); s.k[i].v = d > 1e-6 ? V3{ (b.x - a.x) / d * vel, (b.y - a.y) / d * vel, (b.z - a.z) / d * vel } : V3{ -vel, 0, 0 }; } }

// Estremita' alare per freccia, misurata sul modello esterno (blender/esterno_vapore_misura.py)
inline V3 punta(double fr, int lato) {
	static const double F[6] = { 15, 20, 25, 45, 55, 67.5 }, X[6] = { -4.21, -5.68, -6.04, -10.73, -12.70, -14.39 }, Z[6] = { 20.86, 20.41, 19.95, 16.95, 14.87, 11.94 }; fr = lim(fr, 15, 67.5); int i = 0; while (i < 4 && fr > F[i + 1]) i++; double t = (fr - F[i]) / (F[i + 1] - F[i]);
	return { X[i] + (X[i + 1] - X[i]) * t, -.81, (lato ? 1 : -1) * (Z[i] + (Z[i + 1] - Z[i]) * t) };
}
// Punto fisso sull'ala mobile, dato ad ali a 15 gradi, dopo la rotazione attorno al perno (3,70 di lato, 0,05 avanti)
inline V3 sull_ala(double x, double y, double z, double fr, int lato) { double a = (lim(fr, 15, 67.5) - 15) * .017453293, dz = z - 3.70, dx = x - .05; return { .05 + dx * std::cos(a) - dz * std::sin(a), y, (lato ? 1 : -1) * (3.70 + dz * std::cos(a) + dx * std::sin(a)) }; }

struct Scie {
	Scia s[NS]; Coda punte[2], fumo[3]; double t_punta = 0, liv[NS] = {}, giri[3] = { 0, 0, 0 }, emette[3] = {}, d_fumo[3] = { 9, 9, 9 }, bagnato = 0, energia[3] = {}; bool toccava[3] = {}; Condensa c, lisce;
	static const V3& ruota(int k) { static const V3 R[3] = { { 15.99, -3.55, 0 }, { -1.9, -3.85, -2.01 }, { -1.9, -3.85, 2.01 } }; return R[k]; }
	// Ruote: all'arrivo sono ferme, l'attrito le porta alla velocita' del suolo. La potenza persa strisciando (attrito x carico x differenza di velocita') e' il fumo: dipende quindi da discesa, velocita' e rotazione.
	void gomme(double dt, const Stato& s_) {
		static const double RG[3] = { .41, .585, .585 }, INERZIA[3] = { 25, 180, 180 }, PIENO[3] = { 3e6, 1.5e7, 1.5e7 };      // inerzie di sospensioni.lua; potenza a cui il fumo e' pieno (s)
		if (s_.pioggia > .02) bagnato += (liscio(.02, .35, s_.pioggia) - bagnato) * std::min(1., dt / 20); else if (s_.pioggia >= 0) bagnato = std::max(0., bagnato - dt / 900);      // la pista si bagna in fretta e asciuga in un quarto d'ora (s)
		for (int k = 0; k < 3; k++) {
			double N = s_.contatto[k], P = 0; bool t = N > 100 && s_.carrello > .5;
			if (!t) { giri[k] *= std::max(0., 1 - dt * .25); if (s_.carrello < .5) giri[k] = 0; }
			else {
				double mu = (.62 - .32 * bagnato), sl = s_.vt - giri[k] * RG[k], fr = mu * N * lim(sl / 3, -1, 1), dw = fr * RG[k] / INERZIA[k] * dt, m = std::fabs(sl) / RG[k]; dw = lim(dw, -m, m);
				P = std::fabs(fr * sl); giri[k] += dw; if (!s_.antiskid && s_.freno[k] > .9 && s_.vt > 5) { giri[k] = 0; P = mu * N * s_.vt; }      // senza antiskid il freno a fondo blocca la ruota
				if (s_.vt < 3) { giri[k] = s_.vt / RG[k]; P = 0; }
			}
			energia[k] = t ? energia[k] + P * dt : 0; double i = lim(P / PIENO[k], 0, 1) * (1 - .85 * bagnato) * liscio(8, 25, s_.vt); emette[k] = i;
		}
	}
	void linea(int i, double op, const V3* P, const double* R, const double* O, int n, double vel) { Scia& a = s[i]; a.opacita = op; a.n = op > .004 ? n : 0; for (int j = 0; j < a.n; j++) { a.k[j].p = P[j]; a.k[j].r = R[j]; a.k[j].o = O[j]; } tangenti(a, vel); }
	void passo(double dt, const Stato& st, const Posa& posa, const V3& vento, double ur) {
		c = condensa(st, ur); auto va = [&](double& a, double b, double su, double giu) { a += (b - a) * std::min(1., dt / (b > a ? su : giu)); };      // comparsa e scomparsa graduali
		va(lisce.ala, c.ala, .12, .30); va(lisce.cono, c.cono, .18, .28); va(lisce.radice, c.radice, .10, .25); va(lisce.punta, c.punta, .10, .30); va(lisce.bordo_flap, c.bordo_flap, .2, .4); va(lisce.posto_cono, c.posto_cono, .3, .3);
		gomme(dt, st); double V = std::max(st.V, 30.);
		// punte: scia vera nello spazio, lunga circa 0,45 s
		t_punta += dt; bool nuovo = t_punta >= .02; if (nuovo) t_punta = 0;
		for (int l = 0; l < 2; l++) {
			V3 e = punta(st.freccia, l), m = al_mondo(posa, e); punte[l].passo(dt, vento, .02 * (Scia::N - 3), 0); if (nuovo) punte[l].nasce(m, lisce.punta);
			Scia& a = s[S_PUNTA_SX + l]; a.opacita = lisce.punta; a.n = 0; a.k[a.n++] = { e, {}, .05, lisce.punta }; double vita = .02 * (Scia::N - 3);
			for (int j = nuovo ? 1 : 0; j < punte[l].n && a.n < Scia::N; j++) { auto& q = punte[l].k[j]; double u = q.eta / vita; a.k[a.n++] = { al_corpo(posa, q.p), {}, .06 + .16 * u, q.i * (1 - u) * (1 - u) }; } if (lisce.punta < .01 || a.n < 3) a.n = 0; tangenti(a, V);
			// vortice della radice alare: dal bordo della radice (x 8, z 2,1) fino dietro l'ala
			double z = l ? 1 : -1; V3 P[6] = { { 8.2, .15, z * 2.15 }, { 5.2, .55, z * 2.9 }, { 2.0, .85, z * 3.6 }, { -2.0, 1.05, z * 4.1 }, { -7.0, 1.2, z * 4.4 }, { -13.0, 1.35, z * 4.6 } }; static const double R[6] = { .06, .12, .20, .28, .42, .60 }, O[6] = { .3, .8, 1, .9, .5, 0 };
			linea(S_RADICE_SX + l, lisce.radice, P, R, O, 6, V);
			// bordo esterno dei flap (circa 82% dell'apertura mobile), solo con flap estesi e ali avanti
			V3 b = sull_ala(-3.9, -1.0, 17.2, st.freccia, l), Q[5]; static const double R2[5] = { .05, .09, .13, .18, .24 }, O2[5] = { 1, .9, .7, .35, 0 }; for (int j = 0; j < 5; j++) Q[j] = { b.x - 3.5 * j - .6 * j * j, b.y - .10 * j, b.z - z * .05 * j * j }; linea(S_FLAP_SX + l, lisce.bordo_flap, Q, R2, O2, 5, V);
		}
		// fumo delle gomme: resta sulla pista, si allarga e svanisce in circa 4 s
		const double vita = 4.0;
		for (int k = 0; k < 3; k++) {
			V3 e = ruota(k); fumo[k].passo(dt, vento, vita, .35); d_fumo[k] += st.vt * dt; double i = emette[k]; bool prima = fumo[k].n && fumo[k].k[0].i > .02;
			if ((i > .02 || prima) && d_fumo[k] >= 1.6) { d_fumo[k] = 0; fumo[k].nasce(al_mondo(posa, e), i > .02 ? i : 0); }
			Scia& a = s[S_FUMO_N + k]; a.n = 0; a.opacita = 0; for (int j = 0; j < fumo[k].n; j++) { auto& q = fumo[k].k[j]; double u = q.eta / vita, o = q.i * (1 - u) * std::exp(-1.1 * q.eta); a.k[a.n++] = { al_corpo(posa, q.p), {}, .35 + 1.15 * std::sqrt(q.eta), o }; a.opacita = std::max(a.opacita, o); }
			if (a.n < 2 || a.opacita < .01) a.n = 0; else a.opacita = 1; tangenti(a, 1.);
		}
		// spruzzi delle gomme principali su pista bagnata
		for (int l = 0; l < 2; l++) {
			double i = st.contatto[1 + l] > 100 ? bagnato * liscio(14, 55, st.vt) : 0; va(liv[S_SPRUZZO_SX + l], i, .3, .4); V3 e = ruota(1 + l), Q[6]; double L = lim(st.vt * .33, 4, 24), z = l ? 1 : -1; static const double R3[6] = { .25, .55, .9, 1.25, 1.6, 2 }, O3[6] = { .5, .9, .8, .55, .25, 0 };
			for (int j = 0; j < 6; j++) { double u = j / 5.; Q[j] = { e.x - .4 - L * u, e.y - .1 + 3.2 * u * (1.15 - u), e.z + z * 1.1 * u }; } linea(S_SPRUZZO_SX + l, liv[S_SPRUZZO_SX + l] * .8, Q, R3, O3, 6, std::max(5., st.vt));
		}
	}
};

// ---------------------------------------------------------------- tutto insieme. Argomenti del modello esterno per il vapore disegnato (blender/esterno_vapore.py)
enum { EST_CONO = 240, EST_CONO_POSTO, EST_CONO_CABINA, EST_CONO_CODA, EST_ALA_SX, EST_ALA_DX, EST_FINE };
struct Effetti {
	Pannelli pan; Oggetti ogg; Scie scie; Vibra vib{}; double ur = .5, sfarfallio[4] = { 1, 1, 1, 1 }; Caso caso; int prova = 0;
	double uscita(int i) const { return i < NT ? pan.uscita(i) : ogg.uscita(i); }
	void passo(double dt, const Stato& s, const Posa& posa, const V3& vento) {
		if (!(dt > 0) || !std::isfinite(dt)) return; for (double q : { s.f.x, s.f.y, s.f.z, s.V, s.mach, s.q, s.cl, s.T, s.p, s.vt, posa.p.x, posa.p.y, posa.p.z, s.contatto[0], s.contatto[1], s.contatto[2] }) if (!std::isfinite(q)) return;
		if (dt > .1) dt = .1; vib = vibrazioni(s); int n = (int)std::ceil(dt / .002); double h = dt / n, v = std::min(vib.tutto, 6.); for (int i = 0; i < n; i++) { pan.passo(h, s.f, v); ogg.passo(h, s.f, v); }
		ur += (umidita(s) - ur) * std::min(1., dt / 1.5); for (double& q : sfarfallio) q = lim(q + (1 - q) * dt * 9 + caso() * std::sqrt(dt) * .9, .55, 1.25); scie.passo(dt, s, posa, vento, ur);
		if (prova) {      // B1BCMD_EFF_PROVA: accende un effetto alla volta per guardarlo in DCS (copione autoprova_effetti.lua)
			Condensa& l = scie.lisce; if (prova == 1) l.radice = 1; if (prova == 2) l.punta = 1; if (prova == 3) l.bordo_flap = 1; if (prova == 4) l.cono = 1; if (prova == 5) l.ala = 1; if (prova == 6) l = { 1, 1, 1, 1, 1, .5 };
		}
	}
	double esterno(int a) const { const Condensa& l = scie.lisce; switch (a) { case EST_CONO: return lim(l.cono * sfarfallio[0], 0, 1); case EST_CONO_POSTO: return l.posto_cono; case EST_CONO_CABINA: return lim(l.cono * l.cono * .6 * sfarfallio[1], 0, 1); case EST_CONO_CODA: return lim(l.cono * .8 * sfarfallio[1], 0, 1); case EST_ALA_SX: return lim(l.ala * sfarfallio[2], 0, 1); case EST_ALA_DX: return lim(l.ala * sfarfallio[3], 0, 1); } return 0; }
};
}
