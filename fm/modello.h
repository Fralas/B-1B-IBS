// B-1B: modello di volo. Solo fisica, nessuna dipendenza da DCS (si collauda con collaudo.cpp).
// Fonti e stime: vedi DATI.md. [G]=tesi Gates 2023, [M]=tesi Malycke 2022, (s)=stima nostra.
// Assi DCS: x avanti, y alto, z destra. wx>0 rollio a destra, wy>0 muso a sinistra, wz>0 muso su.
#pragma once
#include "motore.h"
#include "impianti.h"
namespace b1 {
struct Vec { double x = 0, y = 0, z = 0; };

// ---------------------------------------------------------------- aerodinamica statica
struct Assetto { double freccia = 25, slat = 0, flap = 0, carrello = 0, aerofreno = 0; bool terra = false; };       // freccia in gradi, il resto 0..1
struct Coef { double cl, cd, cla, alfa_stallo; };
struct Aero {
	static double apertura(double fr) { return 2 * (6.2 + 15.2 * std::cos(fr * RAD)); }           // 137 ft a 15 gradi, 79 ft a 67,5 (scheda USAF)
	static double cla(double fr, double M) {                                                       // per radiante
		static const double F[5] = { 15, 25, 35, 50, 67.5 }, A[5] = { 5.35, 5.15, 4.75, 4.05, 3.45 };
		static const double X[7] = { 0, .5, .7, .885, 1.0, 1.1, 1.25 };
		static const double B25[7] = { 1, 1.05, 1.12, 1.15, 1.05, .98, .90 }, B67[7] = { 1, 1.03, 1.09, 1.194, 1.20, 1.14, 1.04 };   // 4,12 a M 0,885 [M fig. B-11]
		double k = lim((fr - 25) / 42.5, 0, 1);
		return tab(F, A, fr) * (tab(X, B25, M) * (1 - k) + tab(X, B67, M) * k);
	}
	static double onda(double fr, double M, double cl = 0.5) {                                                // resistenza d'onda
		static const double X25[8] = { 0, .66, .72, .80, .85, .92, 1.0, 1.25 }, D25[8] = { 0, 0, .005, .015, .033, .060, .085, .095 };
		static const double X67[10] = { 0, .80, .85, .90, .94, .97, 1.0, 1.05, 1.1, 1.25 }, D67[10] = { 0, 0, .0010, .0030, .0055, .0100, .0165, .0240, .0275, .0310 };
		double k = lim((fr - 25) / 42.5, 0, 1); k = std::pow(k, 0.7);
		return tab(X25, D25, M + 0.14 * lim(cl - 0.5, 0, 0.6)) * (1 - k) + tab(X67, D67, M) * k;
	}
	// h = altezza dell'ala dal suolo in m (effetto suolo)
	static Coef calcola(double alfa, double M, const Assetto& a, double h) {
		Coef r; double fr = lim(a.freccia, 15, 67.5), k = lim((fr - 25) / 42.5, 0, 1), b = apertura(fr);
		r.cla = cla(fr, M);
		double suolo = 1; if (h < b) { double x = 16 * h / b; suolo = x * x / (1 + x * x); }
		double a0 = -1.0 * (1 - k) * RAD;
		// PA20 a flap e slat estesi: CL 2,27 a 15 gradi e 127 kt [M, avvicinamento allo stallo]; CL 1,7 a 8 gradi al distacco
		double dcl = 0.75 * a.flap, base = r.cla * (1 + 0.04 * a.slat) * (1 + 0.13 * (1 - suolo));
		r.alfa_stallo = (tab({ 15., 25., 45., 67.5 }, { 13.5, 14., 18., 24. }, fr) + 4.0 * a.slat * (1 - k)) * RAD;
		double x = alfa - a0, xs = r.alfa_stallo - a0;
		double lin = base * x + dcl * (1 + 0.13 * (1 - suolo));
		if (x > xs) { double m = base * xs + dcl; lin = m * (1 - 0.35 * lim((x - xs) / (10 * RAD), 0, 1)); }                // dopo lo stallo (s)
		double neg = -(base * 9 * RAD) - 0.1; if (lin < neg) lin = neg;
		double grande = lim((std::fabs(alfa) - 28 * RAD) / (17 * RAD), 0, 1);
		r.cl = lin * (1 - grande) + grande * 1.1 * std::sin(2 * alfa);
				// resistenza: polari ricavate dal consumo in volo livellato [M fig. B-1] e dalle virate sostenute [G tab. 10]
		double cd0 = tab({ 15., 25., 45., 67.5 }, { .0220, .0215, .0203, .0195 }, fr), e = 0.80 - 0.14 * k;
		double ar = b * b / S, ind = 1 / (PI * ar * e) * (0.35 + 0.65 * suolo);
		double cs = 0.75 - 0.40 * k + 0.95 * a.flap + 0.25 * a.slat, alto = std::max(0.0, std::fabs(r.cl) - cs);
		double c = 0.2 * (1 - k) + k * tab({ .5, .6, .76, .9, 1.2 }, { 1.0, 1.1, 1.9, 3.6, 4.0 }, M);
		r.cd = cd0 + onda(fr, M, r.cl) + ind * std::pow(r.cl - 0.35 * dcl, 2) + c * alto * alto + 0.020 * a.carrello + 0.008 * a.slat + 0.032 * a.flap;
		if (x > xs) r.cd += 0.9 * std::pow(std::sin(x - xs), 1.5);
		r.cd = r.cd * (1 - grande) + grande * (0.1 + 1.8 * std::pow(std::sin(alfa), 2));
		// aerofreni: in volo solo spoiler interni a 55 gradi, a terra tutti [G app. B]
		r.cd += a.aerofreno * (a.terra ? 0.085 : 0.040); r.cl -= a.aerofreno * (a.terra ? 0.55 : 0.10) * (0.6 + 0.4 * a.flap);
		return r;
	}
	template <int N> static double tab(const double (&X)[N], const double (&Y)[N], double x) { return b1::tab(X, Y, x); }
};

// ---------------------------------------------------------------- aereo completo
struct Ingresso {
	Vec v, w;                            // velocita' rispetto all'aria e rotazione, assi corpo
	double p = 101325, T = 288.15, rho = 1.225, a = 340.3, becc = 0, roll = 0, h = 1000;      // h = altezza del baricentro dal suolo
	double quota = 1000;                   // livello del mare, m
	double massa = 120000, Ix = 4e6, Iy = 1.35e7, Iz = 1.0e7; Vec cg; bool terra = false;
};
struct Comandi {
	double barra_b = 0, barra_r = 0, pedali = 0;         // -1..1: barra_b>0 indietro (muso su), barra_r>0 destra, pedali>0 destra
	double manetta[4] = { 0, 0, 0, 0 };
	int trim_b = 0, trim_r = 0, trim_i = 0;               // pulsanti di trim: +1 muso su, ala destra giu', muso a destra
	bool carrello_giu = true; int flap = 0;               // 0 retratti, 1 solo slat, 2 meta', 3 tutti
	double freccia = 25; double aerofreno = 0; bool af_chiusi = false;      // af_chiusi: SPD BRK su EMERG RETRACT
	double freno_sx = 0, freno_dx = 0; bool parcheggio = false, sterzo_taxi = false, sterzo = true;
	// interruttori FLT CONTR PWR e simili
	bool aug_b = true, aug_r = true, aug_y = true, aug_sp = true, smcs = true; int sis = 0;       // sis: 0 SEF, 1 SIS, 2 spento
	bool senza[4] = { false, false, false, false }, flap_fermi = false, tto = false, antighiaccio = false, roll_lim = false, guad_fisso = false, lockup = false, margine = false, accensione = true; int scas_ko = 0; int ala_alt = 0; double cg_err = 0;      // cg_err: scarto dal baricentro previsto, % corda; scas_ko: canali SCAS guasti, bit 1,2 beccheggio, 4,8 rollio, 16,32 imbardata
};
// AFCS [M app. D; G app. B]: agisce tramite lo SCAS, la barra in cabina non si muove. Guadagni nostri (s), limiti pubblicati.
struct Auto {
	enum { NO = 0, TRAIETTORIA = 1, QUOTA = 2, MACH = 3, CAS = 4, TERRENO = 5 };      // beccheggio
	int b = 0, r = 0, at = 0; double b_rif = 0, r_rif = 0, at_rif = 0;                // r: 1 rollio mantenuto, 2 rotta (4 gradi/s); at: 1 Mach, 2 velocita' calibrata
	double nz_c = 1, da = 0, cr = 0, man = 0;                                         // uscite
	int b_prima = 0, at_prima = 0; double gi = 0, V_prima = 0, acc = 0, at_i = 0;
	double leva[4] = { 0, 0, 0, 0 }, mano0[4] = { 0, 0, 0, 0 }, leva_v = 0, va = 0, aa = 0, ad = 0; bool ripresa[4] = { false, false, false, false }, ferma = true;      // automanetta: posizione delle quattro leve e rapidita', velocita' e accelerazione filtrate, accelerazione chiesta; ripresa: la leva aspetta e poi raggiunge quella del pilota; mano0: manetta del pilota allo stacco
	static constexpr double CORSA = 0.06, SCATTO = 0.06, MANO = 0.6;                  // servo: al massimo 6% di corsa al secondo, raggiunto in un secondo; ritorno alla mano del pilota 60% al secondo (s)
};
struct Aereo {
	Auto ap;
	Comandi c; ComandiImp ci; Motore m[4]; Impianti imp; Assetto conf;
	Aereo() { for (int i = 0; i < 4; i++) { m[i].id = i + 1; m[i].caso = 12345u + 977u * (i + 1); } }
	// senza corrente lo SCAS e' spento
	// Architettura [SAE 831485; M app. D; G app. B]: comando elettrico (SCAS) e meccanico insieme su ogni asse. Due centraline per asse, ciascuna a doppio canale.
	// Persa una: beccheggio pieno, rollio all'80% del differenziale, imbardata -20%. Perse entrambe o interruttore spento: resta la via meccanica.
	int centraline(int asse) const { int b = c.scas_ko >> (2 * asse) & 3; return 2 - (b & 1) - (b >> 1); }
	bool vivo(int asse, bool acceso) const { return acceso && imp.livello > 0 && (imp.nuovo || imp.superfici() > .02) && centraline(asse) > 0; }
	bool aug_b() const { return vivo(0, c.aug_b); } bool aug_r() const { return vivo(1, c.aug_r); } bool aug_y() const { return vivo(2, c.aug_y); } bool aug_sp() const { return c.aug_sp && imp.livello > 0; }
	double quota_r() const { return !aug_r() ? 0 : centraline(1) == 2 ? 1 : .8; } double quota_y() const { return !aug_y() ? 0 : centraline(2) == 2 ? 1 : .8; }
	bool smcs_attivo() const { return c.smcs && aug_b() && aug_y() && conf.carrello < .01; }      // solo a ruotino retratto e con SCAS di beccheggio e imbardata [M app. D]
	double attrito(double prima, double ora, double dt, double corsa, double galloni) const { return std::fabs(ora - prima) / corsa * galloni / std::max(dt, 1e-4); }      // portata per un movimento: galloni a corsa intera
	double carburante = 40000, consumato = 0; bool infinito = false;
	// stato
	double alfa_trim = 3 * RAD, trim_r = 0, trim_i = 0, stab = 0, diff = 0, spoiler_sx = 0, spoiler_dx = 0, timone = 0, timone_basso = 0, sterzata = 0;
	double vani = 0;                                      // vani bombe aperti, 0..3
	double alfa = 0, beta = 0, V = 0, mach = 0, q = 0, ias = 0, nz = 1, cl = 0, cd = 0, alfa_lim = 0, incidenza_rel = 0, roll_f = 0, spoiler_f = 0, tremito = 0; bool stallo_avviso = false;
	double alfa_prima = 0, alfa_rateo = 0, nz_lento = 1, ny_lento = 0, flesso[2] = { 0, 0 }, flesso_v[2] = { 0, 0 }, aletta[2] = { 0, 0 }; bool primo = true; double presa = 1;      // flesso: flessione della fusoliera al posto di pilotaggio, g (verticale, laterale); alette -1..1 = 20 gradi; presa: quanto dello SCAS di beccheggio e' in linea
	Vec F, Mo;                            // forza e momento sul baricentro, assi corpo

	static double smorza(double x, double z) { double s = x < 0 ? -1 : 1; x = std::fabs(x); return x < z ? 0 : s * (x - z) / (1 - z); }
	// Frequenze con SCAS: 1,63 rad/s a 185 kt, 2,93 a 320 kt, 3,45 a 450 kt/67 gradi [M tab. 22]; 4,45 a M 0,85 a bassa quota [NASA CR-143838 app. A]
	static double w_corto(double q, double ks = 0) { return std::min((0.0225 - 0.0027 * ks) * std::sqrt(q), 4.6); }
	// Senza SCAS, rapporti cellula nuda / aumentata [NASA CR-143838 app. A]: 2,06/4,45 rad/s; 0,58/0,64; barra 10/8 lb per g; olandese 2,2/2,0 rad/s e 0,1/0,5; rollio 0,51/0,12 s
	static constexpr double NUDO_W = 2.06 / 4.45, NUDO_Z = 0.58 / 0.64, NUDO_BARRA = 0.8, NUDO_WD = 2.2 / 2.0, NUDO_ZD = 0.1 /* valore, non rapporto */, NUDO_TAU = 0.51 / 0.12;
	// Rollio olandese: 1,57 rad/s a 320 kt/25 gradi e 2,2 a 450 kt/67 gradi [M tab. 24]
	static double w_oland(double q, double pa) { return 0.0122 * std::sqrt(q) * (1 + 0.25 * pa); }

	int sis_attivo() const { return aug_b() ? c.sis : 2; }
	double soglia_stallo() const { return sis_attivo() == 2 ? 0.80 : 0.95; }                // [M app. D]
	double limite_alfa() const {          // gradi: allarme al 95% (15 gradi in PA20 [M]); con ali indietro CL limite ~0,49 [G fig. 5]
		double k = lim((conf.freccia - 25) / 42.5, 0, 1), base = 11.5 - 3.3 * k;
		double a = base + (15.8 - base) * conf.slat * (1 - k); return sis_attivo() == 1 ? a * 0.92 : a;      // il SEF arriva a incidenze maggiori del solo SIS [M app. D]; 8% (s)
	}
	double spinta() const { double t = 0; for (auto& e : m) t += e.spinta; return t; }

	// Ground spoiler automatici (richiesta dell'utente, logica nostra (s)): peso sulle ruote e quattro manette al minimo. Basta una manetta avanti, o EMERG RETRACT, per richiuderli.
	// La manetta vale 0 sotto .03 (un asse vero a riposo non da' mai zero esatto) e torna "avanti" sopra .06, cosi' non sbattono sulla soglia.
	bool a_terra_auto = false;
	void ground_spoiler(const Ingresso& in) { double mx = 0; for (double x : c.manetta) mx = std::max(mx, x); a_terra_auto = in.terra && !c.af_chiusi && !ap.at && mx < (a_terra_auto ? .06 : .03); }
	void sistemi(double dt, const Ingresso& in) {
		// carrello (s: 10 s), slat 5 s poi flap 20 s, ali 1 grado/s [G fig. B-3], blocchi: flap solo fino a 20 gradi, carrello solo fino a 35 [G app. B]
		// ogni movimento va alla velocita' che la pressione consente e consuma olio: fo = impianti 1+4, de = impianti 2+3
		double fo = imp.fuori(), de = imp.dentro(); Assetto p = conf;
		if (!(in.terra && !c.carrello_giu)) conf.carrello = verso(conf.carrello, c.carrello_giu ? 1 : 0, dt / 10 * de);
		if (ci.carrello_alt && c.carrello_giu && de < .5) conf.carrello = verso(conf.carrello, 1, dt / 18);      // LDG GR ALTER: scende col proprio peso (s)
		double fl = conf.freccia > 20.5 ? 0 : c.flap >= 3 ? 1 : c.flap == 2 ? 0.5 : 0, sl = c.flap >= 1 ? 1 : 0;
		if (c.flap_fermi) { fl = conf.flap; sl = conf.slat; } else if (conf.slat > 0.99) conf.flap = verso(conf.flap, fl, dt / 20 * fo); else if (conf.flap > 0) conf.flap = verso(conf.flap, 0, dt / 20 * fo);
		if (!c.flap_fermi && (conf.flap <= 0.001 || sl > 0.5)) conf.slat = verso(conf.slat, sl, dt / 5 * fo);
		if (c.ala_alt == 1) c.freccia = conf.freccia; else if (c.ala_alt == 2) c.freccia = 15;    // ALTER WG SWP: ferma, oppure solo in avanti [M app. D]
		double fr = lim(c.freccia, 15, 67.5);
		if (conf.flap > 0.001 || fl > 0) fr = std::min(fr, std::max(20.0, std::min(conf.freccia, 20.5)));
		if (c.carrello_giu || conf.carrello > 0.01) fr = std::min(fr, std::max(35.0, conf.freccia));
		c.freccia = fr;                                                                          // i blocchi agiscono sulla leva
		conf.freccia = verso(conf.freccia, fr, dt * fo);
		ground_spoiler(in); double af = c.af_chiusi ? 0 : a_terra_auto ? 1 : lim(c.aerofreno, 0, 1); conf.aerofreno = fo > .02 ? verso(conf.aerofreno, af, dt / 2.4 * fo) : verso(conf.aerofreno, 0, dt / 8 * lim(q / 8000, 0, 1)); conf.terra = in.terra;      // senza pressione l'aria li richiude
		imp.usa_fuori(attrito(p.freccia, conf.freccia, dt, 52.5, 26) + attrito(p.flap, conf.flap, dt, 1, 8) + attrito(p.slat, conf.slat, dt, 1, 2.5) + attrito(p.aerofreno, conf.aerofreno, dt, 1, 1.2)); imp.usa_dentro(attrito(p.carrello, conf.carrello, dt, 1, 8) * (de > .02));
	}
	void afcs(double dt, const Ingresso& in, double cla) {
		double st = std::sin(in.becc), ct = std::cos(in.becc), sf = std::sin(in.roll), cf = std::cos(in.roll), U = std::max(V, 60.0);
		double gam = std::asin(lim((in.v.x * st + in.v.y * ct * cf - in.v.z * ct * sf) / U, -1, 1));
		if (ap.V_prima > 0) ap.acc += ((V - ap.V_prima) / dt - ap.acc) * lim(dt * 2, 0, 1); ap.V_prima = V;
		ap.da = ap.cr = 0; ap.nz_c = 1; if (imp.livello < 2) ap.b = ap.r = ap.at = 0; if (!aug_b()) ap.b = 0; if (!aug_r()) ap.r = 0;      // serve la corrente alternata; ogni asse passa dal suo SCAS [M app. D: split-axis]
		if (ap.b != ap.b_prima) { ap.b_prima = ap.b; ap.gi = gam; }
		if (ap.b && !in.terra) {
			double gc = ap.b_rif, k = 0.6;
			if (ap.b == Auto::QUOTA) gc = ap.gi = verso(ap.gi, lim(0.12 * (ap.b_rif - in.quota) / U, -0.10, 0.10), 1.2 * RAD * dt);      // cattura dolce
			else if (ap.b == Auto::MACH || ap.b == Auto::CAS) {        // velocita' tenuta col beccheggio
				double e = ap.b == Auto::MACH ? ap.b_rif * in.a - V : (ap.b_rif - ias) * V / std::max(ias, 30.0), d = lim(0.08 * e, -1.5, 1.5) - ap.acc;
				ap.gi = lim(ap.gi - d / G * 0.20 * dt, -15 * RAD, 15 * RAD); gc = lim(ap.gi - d / G * 0.5, -15 * RAD, 15 * RAD);
			} else if (ap.b == Auto::TERRENO) k = 1.0;
			double nmax = conf.freccia >= 63 ? 2.4 : 1.85;                                      // limitatore pubblicato
			ap.nz_c = lim((std::cos(gam) + U / G * k * (gc - gam)) / std::max(cf, 0.5), 0.2, nmax);
			double ag = in.massa * G / std::max((c.guad_fisso ? 14600 : q) * S * cla, 1.0);           // AFCS PITCH GAIN FIXED: guadagno di 300 KCAS (dedotto)
			ap.da = lim(0.7 * ag * (ap.nz_c - 1), -4 * RAD, 6 * RAD);
			alfa_trim = lim(alfa_trim + lim(1.1 * ag * (ap.nz_c - nz), -1.5 * RAD, 1.5 * RAD) * dt, -4 * RAD, 14 * RAD);      // trim automatico
		}
		if (ap.r && !in.terra) {
			double m = (ap.r == 2 ? 4 : 8) * RAD; ap.cr = lim(1.0 * (ap.r_rif - in.roll), -m, m);                             // rateo di rollio chiesto, rad/s
		}
		automanetta(dt, in);
	}
	// Automanetta: da minimo a militare, mai postbruciatore [G app. B: "idle to MIL"]; Mach +-0,02, col carrello fuori KCAS +-5 [G app. B]. Filtri, guadagni e servo nostri (s).
	// La velocita' all'aria balla con le raffiche: a breve termine conta l'accelerazione inerziale, a lungo termine l'anemometro. Lo scarto chiede un'accelerazione, la spinta la insegue, un servo lento muove le leve.
	void automanetta(double dt, const Ingresso& in) {
		double st = std::sin(in.becc), ct = std::cos(in.becc), sf = std::sin(in.roll), cf = std::cos(in.roll), U = std::max(V, 60.0);
		double ai = ((F.x / in.massa - G * st) * in.v.x + (F.y / in.massa - G * ct * cf) * in.v.y + (F.z / in.massa + G * ct * sf) * in.v.z) / U;      // accelerazione lungo la traiettoria
		if (ap.at != ap.at_prima) {
			if (ap.at && !ap.at_prima) {      // si inserisce dalle leve come sono: nessun salto
				ap.at_i = 0; for (int i = 0; i < 4; i++) { if (!ap.ripresa[i]) ap.leva[i] = lim(c.manetta[i], 0, 1); ap.ripresa[i] = false; ap.at_i += lim(ap.leva[i], 0, Motore::SOGLIA) / 4; }
				ap.va = V; ap.ad = ap.aa = ai; ap.leva_v = 0; ap.ferma = true; ap.man = ap.at_i;
			} else if (!ap.at) for (int i = 0; i < 4; i++) { ap.mano0[i] = -1; if (c.manetta[i] > .03) ap.mano0[i] = c.manetta[i] = ap.leva[i]; ap.ripresa[i] = true; }      // si stacca dove sono le leve; manette del pilota gia' al minimo: ci tornano, ma accompagnate
			ap.at_prima = ap.at;
		}
		if (ap.at) {
			ap.va += (ai + (V - ap.va) / 10.0) * dt; ap.aa += (ai - ap.aa) * lim(dt / 2.0, 0, 1);
			double e = ap.at == 1 ? ap.at_rif * in.a - ap.va : (ap.at_rif - ias * ap.va / U) * U / std::max(ias, 30.0);
			ap.ad = verso(ap.ad, lim(0.08 * e, -0.8, 0.8), 0.20 * dt);                              // la richiesta cresce con dolcezza
			double kg = Motore::SOGLIA * in.massa / std::max(Spinta::militare(mach, in.p / 101325) * LBF, 1.0), d = ap.ad - ap.aa;      // corsa per 1 m/s2: uguale risposta a ogni peso e quota
			double u = lim(ap.at_i + 0.42 * kg * d, 0, Motore::SOGLIA), di = 0.10 * kg * d * dt;
			if (std::fabs(u - ap.man) < .08 || di * (u - ap.man) < 0) ap.at_i = lim(ap.at_i + di, 0, Motore::SOGLIA);      // niente accumulo mentre il servo rincorre
			// servo: parte se lo scarto supera 1% di corsa, si ferma sul posto; ai due fondi corsa arriva sempre; velocita' e accelerazione limitate
			double x = u - ap.man; if (std::fabs(x) > .010 || u <= 0 || u >= Motore::SOGLIA) ap.ferma = false; else if (std::fabs(x) < .001 && std::fabs(ap.leva_v) < .002) ap.ferma = true;
			double vu = ap.ferma ? 0 : lim(1.2 * x, -ap.CORSA, ap.CORSA); ap.leva_v = verso(ap.leva_v, vu, ap.SCATTO * dt); ap.man = lim(ap.man + ap.leva_v * dt, 0, Motore::SOGLIA);
			for (int i = 0; i < 4; i++) ap.leva[i] = verso(ap.leva[i], ap.man, std::max(std::fabs(ap.leva_v), ap.CORSA) * dt);      // leve sfalsate o in postbruciatore: raggiungono le altre col passo del servo
		} else for (int i = 0; i < 4; i++) if (ap.ripresa[i]) { ap.leva[i] = verso(ap.leva[i], c.manetta[i], ap.MANO * dt); if (ap.leva[i] == c.manetta[i] && c.manetta[i] != ap.mano0[i]) ap.ripresa[i] = false; }
	}
	void passo(double dt, const Ingresso& in) {
		double fr_prima = conf.freccia; sistemi(dt, in);
		V = std::sqrt(in.v.x * in.v.x + in.v.y * in.v.y + in.v.z * in.v.z); mach = V / in.a; q = 0.5 * in.rho * V * V;
		double pt = (std::pow(1 + in.p / 101325 * (std::pow(1 + 0.2 * mach * mach, 3.5) - 1), 1 / 3.5) - 1);
		ias = 340.294 * std::sqrt(5 * std::max(0.0, pt));                                        // calibrata (subsonico), m/s
		alfa = V > 3 ? std::atan2(-in.v.y, in.v.x) : 0; beta = V > 3 ? std::asin(lim(in.v.z / V, -1, 1)) : 0;
		double delta = in.p / 101325; F = Vec(); Mo = Vec();
		imp.passo(dt, m, ci, mach, delta, in.T, carburante > 0, c.antighiaccio, std::max(c.freno_sx, c.freno_dx));
		double su = imp.superfici(), stab_p = stab, roll_p = roll_f, tim_p = timone, ste_p = sterzata;
		// motori: ugelli della nostra cellula (z -4,455 -2,8 2,8 4,455 m; y -1,42)
		static const double Z[4] = { -4.455, -2.8, 2.8, 4.455 }; double ff = 0;
		for (int i = 0; i < 4; i++) {
			m[i].manetta = ap.at_prima || ap.ripresa[i] ? ap.leva[i] : c.manetta[i]; { Ambiente amb; amb.starter = imp.traina[i]; amb.pompe = imp.pompe; amb.nz = nz; m[i].passo(dt, mach, delta, in.T, carburante > 0 && !c.senza[i], c.accensione && imp.livello > 0, c.lockup, amb); }      // SPEED LOCKUP: oltre Mach 1 i giri non scendono al minimo (dedotto)
			if (c.margine) m[i].spinta *= 0.98;                                                     // INC STALL MARG: ugello piu' aperto (dedotto, s)
			if (c.antighiaccio && m[i].acceso) m[i].spinta *= 0.97; ff += m[i].flusso;      // aria spillata: -3% (s)
			F.x += m[i].spinta; Mo.y += (Z[i] - in.cg.z) * m[i].spinta;                         // y di spinta compensato dal trim
		}
		double usato = infinito ? 0 : std::min(carburante, (ff + imp.estratto) * dt); carburante -= usato; consumato += usato;
		// forze aerodinamiche
		Coef k = Aero::calcola(alfa, mach, conf, std::max(0.5, in.h - 0.5)); cl = k.cl; cd = k.cd + 0.0025 * vani;      // portelli dei vani aperti, per vano (s)
		double cy = -0.60 * beta, ca = std::cos(alfa), sa = std::sin(alfa);                      // forza laterale [M: 5 gradi di rollio a 8 di derapata]
		double asim = std::fabs(beta) > 0.35 ? 0.6 * std::pow(std::sin(beta), 2) : 0.25 * beta * beta;
		double L = q * S * cl, D = q * S * (cd + asim);
		F.x += L * sa - D * ca; F.y += L * ca + D * sa; F.z += q * S * cy;
		nz = F.y / (in.massa * G);
		if (conf.freccia != fr_prima && !in.terra && !ap.b && q > 500) {      // ali in moto: travaso del carburante e SCAS compensano quasi tutto; al pilota restano 4,5-7 lb [M tab. 6 e testo]. Quota 70% dedotta da li'
			auto ag = [&](double f) { return std::min(in.massa * G / (q * S * Aero::cla(f, mach)), .25) - (1 - lim((f - 25) / 42.5, 0, 1)) * RAD; }; alfa_trim = lim(alfa_trim + .7 * (ag(conf.freccia) - ag(fr_prima)), -4 * RAD, 14 * RAD);
		}
		afcs(dt, in, k.cla);
		// ---------------- beccheggio: cellula + SCAS riproducono frequenza e smorzamento misurati
		double pa = conf.slat, ks = lim((conf.freccia - 25) / 42.5, 0, 1);
		double w = w_corto(q, ks), wp = w, zeta = 0.70 - 0.20 * ks /* 0,7 / 0,7 / 0,5 */; double zp = zeta; bool su_b = aug_b(); presa = verso(presa, su_b || in.terra ? 1 : 0, dt / .5); w *= NUDO_W + (1 - NUDO_W) * presa; zeta *= NUDO_Z + (1 - NUDO_Z) * presa;      // a terra conta l'autorita' dello stabilatore, uguale con e senza SCAS
		double za = q * S * k.cla / (in.massa * std::max(V, 30.0));
		double mq = std::max(0.25 * w, 2 * zeta * w - za), ma = std::max(0.3 * w * w, w * w - mq * za);
		double pollici = lim(c.barra_b, -1, 1); pollici *= pollici > 0 ? 6.0 : 4.5;               // corsa barra 6 in indietro, 4,5 avanti [M]
		alfa_lim = limite_alfa() * RAD;
		if (primo) { alfa_prima = alfa; primo = false; } alfa_rateo += (lim((alfa - alfa_prima) / dt, -.5, .5) - alfa_rateo) * dt / (.3 + dt); alfa_prima = alfa;
		double oltre = alfa + lim(2.5 * (alfa_rateo - 0.5 * RAD), 0, 1.5 * RAD) - soglia_stallo() * alfa_lim;      // anticipo sul rateo oltre 0,5 gradi/s, al massimo 1,5 gradi: allarme a 13,5 gradi a 5 kt/s, a 15 a 1 kt/s [M, avvicinamento allo stallo]
		stallo_avviso = oltre > 0 && !in.terra && ias > 30;
		if (sis_attivo() == 2) oltre = 0; else if (pollici > 0 && oltre > -1.5 * RAD) { double x = lim((oltre + 1.5 * RAD) / (3 * RAD), 0, 1); pollici = (std::min(pollici, 1.25) + std::max(0.0, pollici - 1.25) * (1 - x)) * (1 - 0.25 * x); }     // SIS/SEF: toglie il comando meccanico oltre 1,25 pollici e il 25% di quello elettrico [G app. B]; progressione (s)
		double da = pollici * 1.246 * RAD * (w < 1e-3 ? 1 : presa + (1 - presa) * NUDO_BARRA * (ma / (w * w)) / std::max(0.3, 1 - std::max(0.25 * wp, 2 * zp * wp - za) * za / (wp * wp))) + ap.da;                                                      // 2,3 in/g e 0,349 g/grado [M fig. B-10, B-11]
		// trim: 1,05 gradi/s di stabilatore [G fig. B-3]
		alfa_trim = lim(alfa_trim + c.trim_b * dt * 0.65 * RAD, -4 * RAD, 14 * RAD);
		double disturbo = -(0.31 * conf.carrello + 0.31 * conf.slat + 1.6 * conf.flap) * RAD;    // sforzi di barra ai cambi di configurazione [M tab. 6]
		double eq = 3 * RAD + 2 * RAD * pa;                                                     // incidenza a stabilatore zero (s)
		double md = 0.537 * wp * wp + 1e-6;                                                      // efficacia dello stabilatore: e' della cellula, non cambia con lo SCAS
		double fs = 0.6 * presa;                                                              // parte dello smorzamento data dallo SCAS muovendo lo stabilatore (s)
		double chiesto = (w * w * da + ma * (alfa_trim - eq) - fs * mq * in.w.z * lim(q / 1500, 0, 1) - w * w * 1.2 * lim(oltre, 0, 0.3) * (in.terra ? 0 : 1)) / md;
		stab = verso(stab, lim(chiesto, -10 * RAD, 20 * RAD), 25 * RAD * dt * su);                   // corsa e velocita' [G fig. B-3]
		double acc_z = md * stab - ma * (alfa - eq - disturbo) - (1 - fs) * mq * in.w.z;
		if (!in.terra) {      // oltre l'incidenza di stabilita' neutra (limite SIS) la cellula tende a impennarsi prima che l'ala stalli [Kenny 1986; G app. B]; SIS/SEF la trattengono finche' hanno autorita'. Pendenza (s)
			double an = limite_alfa() * (sis_attivo() == 1 ? 1 : .92) * RAD, u = std::max(0.0, alfa - (sis_attivo() == 2 ? .70 * an : 1.10 * alfa_lim)), sp = .30 * an; acc_z += ma * (u < 1.25 * sp ? u * u / (2 * sp) : 1.25 * u - .78125 * sp);
		}
		double cede = k.alfa_stallo + (sis_attivo() == 2 ? 6 * RAD : 0); if (alfa > cede) acc_z -= 1.5 * w * w * (alfa - cede);
		Mo.z += in.Iz * acc_z + L * ca * c.cg_err / 100 * 4.66;                                    // portanza fuori dal baricentro previsto; corda media 15,3 ft
		if (c.tto && in.terra) { alfa_trim = verso(alfa_trim, 7.2 * RAD, 2 * RAD * dt); trim_r = verso(trim_r, 0, .1 * dt); trim_i = verso(trim_i, 0, 3 * dt); }      // TTO: trim di decollo
		// ---------------- rollio: costanti 0,38 / 0,35 / 0,24 s [M tab. 25]; ratei dai tempi per 30 e 90 gradi [M tab. 27-28]
		double tau, pmax, vr;
		{ double t1 = 0.35 - 0.11 * ks, p1 = 30 + 46 * ks, v1 = 206 + 80 * ks; tau = t1 + (0.38 - t1) * pa; pmax = p1 + (77 - p1) * pa; vr = v1 + (112 - v1) * pa; }
		double sr = quota_r(), tb = tau * NUDO_TAU; tau = 1 / (1 / tb + (1 / tau - 1 / tb) * sr);
		double fv = lim(q / (0.5 * 0.905 * vr * vr), 0, 4), rv = std::sqrt(fv), cr = smorza(lim(c.barra_r, -1, 1), 0.02);
		// chi fa rollare: stabilatori differenziali (solo SCAS), spoiler interni (meccanici), spoiler esterni (elettrici, mai sopra Mach 1). Banda morta degli spoiler 0,5 pollici su 5,5, esterni 0,1 sotto M 0,45 con ali avanti [M app. D].
		// Differenziale ad ali indietro: 1,9 rad/s2 x 0,51 s = 55 gradi/s [NASA CR-143838] sui 76 totali (dedotto); il resto delle quote (s)
		double qc = .30 + .42 * ks, qi = .50 - .33 * ks, qe = 1 - qc - qi; bool lento = mach < .45 && conf.freccia < 34;
		double hml = c.roll_lim ? 1 - 0.50 * lim((q - 30000) / 20000, 0, 1) : 1;                 // HML: riduce solo il differenziale (s sull'entita')
		cr = qc * cr * sr * hml + qi * smorza(cr, .5 / 5.5) + (aug_r() && aug_sp() && mach < 1 ? qe * smorza(cr, (lento ? .1 : .5) / 5.5) : 0);
		trim_r = lim(trim_r + c.trim_r * dt * 0.06, -0.25, 0.25);
		double carico = pa > 0.5 ? 1 : b1::tab({ 0., 1.15, 2.3, 4.0 }, { 1., .40, .34, .30 }, std::max(0.0, pollici));       // il differenziale si riduce con barra indietro [G app. B; M tab. 28]
		double cmd = lim(cr * carico + (mach > 1 ? trim_r * sr : trim_r) +      // trim di rollio: spoiler interni sotto Mach 1, differenziale sopra [M app. D]
			 ap.cr / (pmax * RAD * lim(rv, 0.4, 1.25)), -1, 1), forza = tau > 0 ? std::min(rv, 1.6) / tau : 0;
		roll_f = su > .02 ? verso(roll_f, cmd, dt * 7 * su) : verso(roll_f, 0, dt * .15);                                                     // i tempi misurati comprendono gia' il ritardo degli attuatori
		double p_cmd = roll_f * pmax * RAD * std::min(1.25, rv);
		double lb = (7 * pa + (1 - pa) * (6 + 8 * ks)) * std::min(fv, 1.5);                      // effetto diedro: tra rapporto phi/beta e barra in derapata [M]
		double acc_x = (p_cmd - in.w.x) * forza - lb * beta;
		// ---------------- imbardata
		double wd = w_oland(q, pa), zd = 0.60 - 0.20 * ks - (0.27 - 0.20 * ks) * pa; double sy = quota_y(); zd = NUDO_ZD + (zd - NUDO_ZD) * sy; wd *= NUDO_WD + (1 - NUDO_WD) * sy;
		double lim_t = conf.slat > 0.5 || conf.carrello > 0.5 ? 25 : 10;                          // corsa timone [G fig. B-3]
		trim_i = lim(trim_i + c.trim_i * dt * 1.0, -10, 10);
		timone = verso(timone, lim(lim(c.pedali, -1, 1) * lim_t + trim_i, -lim_t, lim_t), 25 * dt * su); if (su <= .02) timone = verso(timone, 0, 3 * dt);
		double yv = 0.60 * q * S / (in.massa * std::max(V, 30.0)), nr = std::max(0.02 * wd, 2 * zd * wd - yv);
		double coord = aug_y() && V > 40 && !in.terra ? G / V * std::sin(in.roll) * std::cos(in.becc) : 0;     // virata coordinata: il wy richiesto e' negativo a destra
		double effetto = (lim_t > 20 ? 8.0 / 25 : 5.0 / 10) * RAD * timone * (sy > 0 ? 1 : 2. / 3);     // senza SCAS il pannello inferiore non segue i pedali (quota s)
	                       // 8 gradi a 25, 5 gradi a 10 [M]
		double r = -in.w.y;                                                                      // r>0 muso a destra
		double acc_r = wd * wd * (beta + effetto) - nr * (r - coord) - (3 + 1 * ks + 2 * pa) * RAD * (sy > 0 || pa < .5 ? 1 : 1.5) * (.3 + .7 * sr) * roll_f * wd * wd;        // beta>0 = aria da destra: il muso va a destra. Imbardata inversa 1-2 gradi, 2-3 ad ali 67 [M]; con gli slat fuori la riduce l'interconnessione dello SCAS; viene quasi tutta dal differenziale (s)
		Mo.x += in.Ix * acc_x; Mo.y -= in.Iy * acc_r;
		timone_basso = verso(timone_basso, sy > 0 ? lim(timone - (r - coord) * 25 / RAD * 0.02 * sy, -25, 25) : 0, 80 * dt * su);      // 80 gradi/s [G fig. B-3]
		// superfici in vista
		diff = verso(diff, 20 * roll_f, 50 * dt);
		spoiler_f = verso(spoiler_f, roll_f, dt / 1.2);                                          // corsa piena in 1,2 s [G fig. B-3]
		double sb = conf.aerofreno * 55, sp = 70 * std::fabs(spoiler_f);
		spoiler_dx = lim(sb + (spoiler_f > 0 ? sp : -sp * 0.5), 0, 70); spoiler_sx = lim(sb + (spoiler_f < 0 ? sp : -sp * 0.5), 0, 70);
		sterzata = verso(sterzata, c.sterzo ? lim(c.pedali, -1, 1) * (c.sterzo_taxi ? 75 : 30) * (conf.carrello > 0.9 ? 1 : 0) : 0, 40 * dt * std::max(.1, imp.dentro())); if (imp.dentro() < .02) sterzata = verso(ste_p, 0, 4 * dt);      // senza pressione il ruotino si raddrizza da solo
		imp.usa_tutti(attrito(stab_p, stab, dt, 30 * RAD, .5) + attrito(roll_p, roll_f, dt, 2, .5) + attrito(tim_p, timone, dt, 50, .25)); imp.usa_dentro(attrito(ste_p, sterzata, dt, 150, .3));
		tremito = in.terra ? 0 : lim((alfa - 0.88 * alfa_lim) / (0.3 * alfa_lim), 0, 1) * lim(q / 8000, 0, 1) * 0.4 + 0.05 * conf.aerofreno; for (auto& e : m) tremito += .25 * e.vibra * (e.usura > .15);
		if (!in.terra && !(c.smcs && aug_b() && aug_y()) && conf.carrello < .01) tremito += 0.10 * lim(q / 35000, 0, 1);      // SMCS spento: la fusoliera flette (s)
		// primo modo di flessione a 2,07 Hz; con SMCS la risposta al posto di pilotaggio si dimezza [NASA CR-143838]. Alette +-20 gradi, 200 gradi/s, sul segnale di velocita' strutturale [NASA CR-143846]. Smorzamenti assoluti e guadagni (s)
		{ double W = 13.0, z = smcs_attivo() ? .10 : .05, e[2] = { nz, F.z / (in.massa * G) }, *l[2] = { &nz_lento, &ny_lento }; double s[2];
		  for (int i = 0; i < 2; i++) { *l[i] += (e[i] - *l[i]) * std::min(1.0, dt * 2); double u = in.terra ? 0 : .15 * lim(e[i] - *l[i], -2, 2); flesso_v[i] = (flesso_v[i] + dt * W * W * (u - flesso[i])) / (1 + 2 * z * W * dt); flesso[i] = lim(flesso[i] + dt * flesso_v[i], -.6, .6); flesso_v[i] = lim(flesso_v[i], -.6 * W, .6 * W); s[i] = smcs_attivo() ? flesso_v[i] / W * 8 : 0; }
		  aletta[0] = verso(aletta[0], lim(-s[0] - s[1], -1, 1), dt * 10); aletta[1] = verso(aletta[1], lim(-s[0] + s[1], -1, 1), dt * 10);
		  tremito += std::min(.15, .5 * std::sqrt(flesso[0] * flesso[0] + flesso[1] * flesso[1] + (flesso_v[0] * flesso_v[0] + flesso_v[1] * flesso_v[1]) / (W * W))); }
	}
	// mette l'aereo in equilibrio per una partenza in volo
	void equilibra(const Ingresso& in, double n = 1) {
		double v = std::sqrt(in.v.x * in.v.x + in.v.y * in.v.y + in.v.z * in.v.z), qq = 0.5 * in.rho * v * v, x = 0;
		for (int i = 0; i < 60; i++) { Coef k = Aero::calcola(x, v / in.a, conf, in.h); double e = n * in.massa * G * std::cos(in.becc) - qq * S * k.cl - spinta() * std::sin(x); x += 0.7 * e / (qq * S * k.cla + 1); x = lim(x, -0.1, 0.3); }
		alfa_trim = x + (0.31 * conf.carrello + 0.31 * conf.slat + 1.6 * conf.flap) * RAD;
	}
};
}
