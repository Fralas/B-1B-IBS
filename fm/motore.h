// B-1B: motori F101-GE-102. Solo fisica, si collauda con collaudo.cpp. Fonti e gradi di certezza: DATI.md, sezione "Motori e impianti".
// Le curve a regime (spinta, consumo) sono quelle di sempre; qui sotto cambia il modo in cui il motore ci arriva.
// [N1]=NASA TM-86031, [N2]=NASA CP-2298 relazione 11 (F100), [E]=certificato EASA CFM56 (nucleo F101), [F]=schede di studio F110 (non ufficiali), (s)=stima nostra.
#pragma once
#include <cmath>
#include <algorithm>
namespace b1 {
const double PI = 3.14159265358979, RAD = PI / 180, G = 9.80665, LBF = 4.4482216, LB = 0.45359237, KT = 0.5144444, FT = 0.3048;
const double S = 1950 * FT * FT;                                   // superficie di riferimento, ft2 -> m2
inline double lim(double x, double a, double b) { return x < a ? a : x > b ? b : x; }
inline double verso(double x, double meta, double passo) { return x + lim(meta - x, -passo, passo); }
inline double segui(double x, double meta, double dt, double tau) { return x + (meta - x) * (1 - std::exp(-dt / tau)); }      // ritardo del primo ordine, esatto per ogni passo di tempo
template <int N> double tab(const double (&X)[N], const double (&Y)[N], double x) {
	if (x <= X[0]) return Y[0];
	for (int i = 1; i < N; i++) if (x <= X[i]) return Y[i - 1] + (Y[i] - Y[i - 1]) * (x - X[i - 1]) / (X[i] - X[i - 1]);
	return Y[N - 1];
}

// ---------------------------------------------------------------- spinta installata
// Totale dei 4 motori in libbre, a livello del mare e a 15.000 ft; sopra segue la pressione. Ricavata da accelerazioni, virate, salite e decolli misurati.
struct Spinta {
	static double coppia(double M, double delta, const double (&X)[8], const double (&L)[8], const double (&H)[8], double alto) {
		double t0 = tab(X, L, M), t15 = tab(X, H, M) / 0.5643;       // riferite a delta = 1
		double k = lim((1 - delta) / (1 - 0.5643), -0.2, 1), t = t0 + (t15 - t0) * k;
		if (delta < 0.5643) t *= 1 + (alto - 1) * lim((0.5643 - delta) / (0.5643 - 0.2234), 0, 1);
		return t * delta;
	}
	static double militare(double M, double d) {
		static const double X[8] = { 0, .2, .4, .6, .76, .9, 1.05, 1.2 };
		static const double L[8] = { 66000, 61000, 58500, 59000, 61500, 65500, 67000, 66000 }, H[8] = { 40500, 40500, 41000, 42000, 43300, 45500, 46500, 47000 };
		return coppia(M, d, X, L, H, 1.10);
	}
	static double massima(double M, double d) {
		static const double X[8] = { 0, .25, .4, .56, .66, .76, .9, 1.2 };
		static const double L[8] = { 113000, 106000, 109000, 116000, 121000, 129000, 141000, 150000 }, H[8] = { 82000, 82000, 83000, 86500, 93500, 103000, 116000, 122000 };
		return coppia(M, d, X, L, H, 1.08);
	}
	static double consumo_secco(double M, double T) { return (0.56 + 0.30 * M) * std::sqrt(T / 288.15); }          // lb/lbf/h: 0,562 da fermo
	static double consumo_pb(double M, double T) { return (2.46 + 0.55 * M) * std::sqrt(T / 288.15); }              // 2,46 da fermo; 296.200 lb/h misurate [G fig. 4]
};

// ---------------------------------------------------------------- LIMITI: tutti qui, si cambiano solo in questo punto
// Per l'F101 NESSUN limite di tempo o di temperatura risulta pubblico. Valori prudenti dichiarati, dalla famiglia vicina o stimati.
struct Limiti {
	double min_massima = 5;            // minuti continui in postbruciatore prima che l'usura cresca. [E] spinta di decollo CFM56: 5 min (10 con un motore in avaria). Per l'F101: (s)
	double min_militare = 30;          // minuti continui sopra il 95% della corsa secca. Consuetudine dei motori militari, (s)
	double egt_regime = 950;           // C. [E] decollo CFM56-7B 950, continuo 925; [F] F110 980
	double egt_avvio = 725;            // C. [E] CFM56 a terra 725; [F] F110 935
	double olio_minimo = 13;           // psi. [E] 90 kPa; [F] F110 15 al minimo
	double olio_secondi = 10;          // secondi sotto il minimo. [E] 10 s
	double usura_tempo = 0.0015;       // usura al minuto con durata doppia del limite; cresce col quadrato dell'eccesso (s)
	double recupero = 1.0;             // minuti di credito recuperati per minuto a potenza ridotta (s)
};
static Limiti LIMITI;

// ---------------------------------------------------------------- motore
struct Ambiente { bool starter = true, pompe = true; double nz = 1; };       // starter: albero trascinato dall'APU o ad aria (il motore da solo, in prova, lo ha sempre); pompe: pompe di alimentazione del combustibile
struct Motore {
	double manetta = 0, n2 = 0, pb = 0, n1 = 0, egt = 15, spinta = 0, flusso = 0;       // manetta 0..1, postbruciatore sopra SOGLIA. n1, n2 = frazione del regime militare
	bool acceso = false, avvio = false, rotto = false;
	double ugello = 0.9, olio = 0, olio_t = 15, olio_q = 0.92, accel = 0, comando = 0, caldo = 0;      // ugello 0..1, olio psi, C, frazione; accel = d(n2)/dt; comando = richiesta arrivata al regolatore; caldo = parti calde 0..1
	double usura = 0, t_mil = 0, t_pb = 0, vibra = 0, t_olio = 0, pozza = 0, t_luce = 0, t_accensione = 0, picco = 0; bool incendio = false, luce = false, pressione = false;
	int id = 0; unsigned caso = 12345;
	static constexpr double SOGLIA = 0.80, MINIMO = 0.66;
	// quattro motori non sono mai identici: prontezza, temperatura, giri letti, olio (s)
	double pronto() const { static const double K[5] = { 1, 1.02, .965, 1.0, .985 }; return K[id]; }
	double egt_suo() const { static const double K[5] = { 0, 6, -8, 11, -3 }; return K[id]; }
	double giri_suoi() const { static const double K[5] = { 0, .002, -.003, .004, -.001 }; return K[id]; }
	double olio_suo() const { static const double K[5] = { 0, 1.5, -1, .5, -2 }; return K[id]; }
	// giri mostrati in cabina: 100% a militare, fino al 110% al massimo postbruciatore (scelta dell'utente). Solo lettura: fisica e suono usano n1 e n2
	static constexpr double GIRI_PB = .10;
	double n2_letto() const { return n2 * (1 + giri_suoi()) + GIRI_PB * pb; }  double n1_letto() const { return n1 * (1 - .7 * giri_suoi()) + GIRI_PB * pb; }
	double egt_letta() const { return egt + egt_suo() * lim((egt - 200) / 500, 0, 1); }
	double sorte() { caso = caso * 1103515245u + 12345u; return ((caso >> 16) & 0x7fff) / 32768.0; }      // sempre la stessa sequenza: prove ripetibili
	static double n1_regime(double r) { return 0.30 + 0.70 * std::pow(r, 0.8); }
	static double ugello_regime(double r, double pb) { return pb > .01 ? .30 + .40 * pb : .92 - .80 * std::pow(lim(r / .75, 0, 1), .7); }      // [F] oltre 94% al minimo, sotto 15% a militare, 40-70% in postbruciatore
	double calo() const { return 1 - .12 * lim((usura - .10) / .90, 0, 1); }                       // spinta residua: fino al 10% di usura non si nota
	void imposta(bool on) { int i = id; *this = Motore(); id = i; caso = 12345u + 977u * i; acceso = on; if (on) regime(0); }
	// porta tutto a regime di colpo (inizio missione): r = posizione della corsa secca 0..1
	void regime(double r) {
		acceso = true; avvio = false; n2 = MINIMO + (1 - MINIMO) * r; n1 = n1_regime(r); egt = 480 + 420 * r; pb = accel = 0; comando = r; caldo = r; luce = pressione = true;
		olio_t = 75 + 35 * r; olio = pressione_olio(1); ugello = ugello_regime(r, 0);
	}
	double pressione_olio(double nz) const {      // cresce coi giri, piu' alta a olio freddo; g negativi e olio scarso la tolgono
		return std::max(0.0, (50 * n2 + (n2 > .1 ? olio_suo() : 0)) * (1 + .012 * lim(60 - olio_t, 0, 60)) * (nz < 0 ? 0 : 1) * lim(olio_q / .15, 0, 1));
	}
	void passo(double dt, double M, double delta, double T, bool carburante, bool accensione = true, bool blocco = false, const Ambiente& amb = Ambiente()) {
		if (rotto || !carburante) acceso = false; if (rotto) avvio = false;
		double th = T / 288.15, pt = delta * std::pow(1 + .2 * M * M, 3.5), aria = std::pow(lim(pt, .08, 1.5), .30);      // aria densa = coppia disponibile. [N2] F100: 5,5 s per il 98% della ventola a 50.000 ft e 150 kt
		double secco = std::max(lim(manetta / SOGLIA, 0, 1), blocco && M > 1 ? 0.85 : 0.0), chiesto = manetta > SOGLIA + 0.01 ? lim((manetta - SOGLIA) / (1 - SOGLIA), 0.1, 1) : 0;
		if (!amb.pompe) { secco = std::min(secco, lim(.55 + .45 * (delta - .30) / .35, .35, 1)); chiesto = 0; }      // senza pompe il motore aspira da solo: basta solo a bassa quota, niente postbruciatore (s)
		comando = segui(comando, secco, dt, .12);                                                 // attuatore e regolatore
		// ---- giri del nucleo
		if (acceso) {
			double meta = MINIMO + (1 - MINIMO) * comando, su = .026 + .100 * std::pow(lim((n2 - MINIMO) / .20, 0, 1), 1.25) - .03 * lim((n2 - .86) / .14, 0, 1), giu = .040 + .110 * lim((n2 - MINIMO) / .22, 0, 1);
			double chiesta = lim((meta - n2) * 2.6, -giu * (.45 + .55 * aria), su * aria * pronto() * (1 - .25 * usura));
			accel = segui(accel, chiesta, dt, chiesta > accel && chiesta > 0 ? .32 : .20);            // il combustibile sale poco alla volta: il motore non strappa
			n2 += accel * dt; picco = std::max(picco * (1 - dt), 0.0);
		} else if (avvio) avviamento(dt, M, delta, carburante, accensione, amb);
		else {                                                                                  // spento: rallenta da solo fino al mulinello
			double fermo = lim(M * .25, 0, .20), tau = 6.8 * std::pow(lim(delta, .1, 1.1), -.69);        // [N1] F100 a 200 kt: da militare al 40% in 8 s a 3.050 m e 17 s a 10.700 m
			n2 = segui(n2, fermo, dt, tau); if (n2 < .002) n2 = 0; accel = 0; pozza = std::max(0., pozza - dt * .1); luce = false; t_luce = 0;
		}
		double r = acceso ? lim((n2 - MINIMO) / (1 - MINIMO), 0, 1) : 0;
		// ---- ventola: legata al nucleo solo dal gas, quindi arriva dopo
		double n1m = acceso ? n1_regime(r) : avvio && luce ? .05 + .25 * std::pow(n2 / MINIMO, 2.2) : std::max(n2 * .30, lim(M * .35, 0, .35));
		n1 = segui(n1, n1m, dt, acceso ? .32 + .38 * (1 - r) : luce ? .9 : 9); if (n1 < .002) n1 = 0;
		double rv = acceso ? std::pow(lim((n1 - .30) / .70, 0, 1), 1.25) : 0;                        // la spinta la fa soprattutto la ventola
		// ---- postbruciatore a stadi
		postbruciatore(dt, chiesto, pt, rv);
		// ---- spinta e consumo: a regime identici ai valori collaudati
		double mil = Spinta::militare(M, delta) / 4, mx = Spinta::massima(M, delta) / 4, minimo = std::max(0.0, 0.045 - 0.05 * M);
		double secca = acceso ? mil * (minimo + (1 - minimo) * std::pow(rv, 1.35)) : 0, secca2 = acceso ? mil * (minimo + (1 - minimo) * std::pow(r, 1.35)) : 0;
		spinta = (secca + pb * (mx - mil)) * LBF * calo();
		double f0 = secca2 * Spinta::consumo_secco(M, T) * (1 + 0.06 * std::pow(r, 6)) + (acceso ? 1050 * std::max(delta, 0.25) * (1 - r) : 0);    // minimo ~1.100 lb/h (s)
		double spreme = accel > 0 ? .45 * lim(accel / .10, 0, 1) : .60 * lim(accel / .14, -1, 0);      // accelerando il regolatore da' piu' combustibile di quello di regime, rallentando meno
		double fm = mil * 1.06 * Spinta::consumo_secco(M, T), fx = mx * Spinta::consumo_pb(M, T);
		flusso = (f0 * (1 + spreme) * (1 + .03 * usura) + pb * std::max(0.0, fx - fm) + (avvio && pressione ? 420 + 450 * lim((n2 - .2) / .46, 0, 1) : 0)) * LB / 3600;                    // kg/s
		// ---- temperatura di scarico: segue il combustibile, poi la termocoppia
		caldo = segui(caldo, r, dt, 45);
		double te = acceso ? 480 + 420 * r + (accel > 0 ? 130 * lim(accel / .10, 0, 1) : 110 * lim(accel / .14, -1, 0)) + 18 * lim(r - caldo, 0, 1) + 65 * lim((usura - .05) / .95, 0, 1) + picco : avvio && luce ? 430 + 190 * std::sin(PI * lim((n2 - .16) / .52, 0, 1)) + picco : T - 273.15;
		egt = segui(egt, te, dt, acceso || luce ? 1.0 : 240 / (1 + 30 * n2));                          // spento si raffredda con l'aria che passa
		ugello = verso(ugello, acceso ? ugello_regime(comando * .5 + r * .5, pb > .01 ? pb : t_accensione > .2 ? .02 : 0) : .92, dt * .55);      // si apre un poco prima dell'accensione [N2]
		// ---- olio
		double regime_t = n2 > .05 ? 40 + 70 * n2 + 12 * pb + 25 * usura : T - 273.15; olio_t = segui(olio_t, regime_t, dt, n2 > .3 ? 110 : 900);
		olio_q = std::max(0., olio_q - dt * (acceso ? 1 / 3.6e5 * (1 + 40 * std::max(0., usura - .5)) : 0));      // consumo minimo: 1% all'ora, molto di piu' a motore rovinato (s)
		olio = segui(olio, pressione_olio(amb.nz), dt, .7);
		vita(dt, comando, r);
	}
	double olio_quantita() const { return lim(olio_q - .10 * lim(n2 / .6, 0, 1), 0, 1); }             // in moto una parte dell'olio e' in giro (s)

private:
	void avviamento(double dt, double M, double delta, bool carburante, bool accensione, const Ambiente& amb) {
		double fermo = lim(M * .25, 0, .20);
		bool traina = amb.starter && n2 < .58;                                                   // il convertitore si svuota al 57-59% [schede di studio B-1A]
		if (!luce) {
			if (traina) n2 += dt * .034 * lim((.245 - n2) / .10, -1, 1); else n2 = segui(n2, fermo, dt, 6.8 * std::pow(lim(delta, .1, 1.1), -.69));
			pressione = carburante && n2 > (M > .2 ? .10 : .18);                                    // sotto questi giri il regolatore non da' combustibile (s)
			if (pressione && !accensione) pozza = std::min(20., pozza + dt); else if (!pressione) pozza = std::max(0., pozza - dt * .1);
			t_luce = pressione && accensione ? t_luce + dt : 0;
			if (t_luce > (M > .2 ? 9 : 2.5)) { t_luce = 0; if (sorte() < (delta < .25 ? .75 : .985)) { luce = true; picco = 14 * pozza; pozza = 0; } }      // [N1] in volo circa 10 s dal combustibile alla fiamma; ogni tanto non prende e riprova (s)
			accel = 0; return;
		}
		if (!carburante) { luce = false; return; }
		double x = lim((n2 - .16) / .50, 0, 1), vento = lim((M * std::sqrt(lim(delta, .1, 1)) - .19) / .10, -1, 1);      // [N1] sotto circa 175-200 kt il motore resta appeso
		double spinge = .0065 + .015 * x + (traina ? .009 : 0) + (amb.starter ? 0 : .0045 * vento - .0055 * (1 - x));
		if (picco > 60) spinge *= .7; spinge *= pronto();
		if (n2 < .35 && !amb.starter && vento < 0) spinge = std::min(spinge, 0.0005);
		accel = segui(accel, spinge, dt, .8); n2 += accel * dt;
		if (accel < .002) picco = std::min(260., picco + 5 * dt); else picco = std::max(0., picco - 6 * dt);      // appeso: il combustibile brucia ma i giri non salgono, la temperatura si'
		if (n2 >= MINIMO) { acceso = true; avvio = false; comando = 0; picco = 0; }
	}
	void postbruciatore(double dt, double chiesto, double pt, double rv) {
		bool puo = acceso && chiesto > 0 && rv > (pt < .30 ? .97 : .88);                             // consenso solo a ventola quasi a regime [N2: 98% in quota]
		if (!puo) { t_accensione = 0; pb = verso(pb, 0, dt * 1.3); if (pb < .001) pb = 0; return; }
		if (pb <= 0) {                                                                           // riempimento del primo stadio e fiamma: circa 0,4-1 s [N2]
			t_accensione += dt; if (t_accensione > .8 / lim(std::sqrt(pt), .5, 1)) { if (sorte() < lim((pt - .06) / .10, .1, 1)) { pb = .02; t_accensione = 0; } else t_accensione = -1.5; }      // aria rarefatta: non prende e riprova da solo
			return;
		}
		if (pb < .10) { pb = std::min(.10, pb + dt * .16); return; }                                 // la fiamma si stabilizza prima degli altri stadi [N2]
		double fase = std::fmod((pb - .10) / .225, 1.0);                                           // quattro stadi: ogni collettore si riempie, poi spinge
		pb = pb > chiesto ? std::max(chiesto, pb - dt * 1.3) : std::min(chiesto, pb + dt * (fase < .15 ? .12 : .50));
	}
	void vita(double dt, double corsa, double r) {
		const Limiti& L = LIMITI; double min = dt / 60;
		bool alto = acceso && corsa > .95 && r > .9;
		if (acceso && pb > .05) t_pb += min; else t_pb = std::max(0., t_pb - min * L.recupero); if (alto) t_mil += min; else t_mil = std::max(0., t_mil - min * L.recupero);
		double e1 = std::max(0., t_pb / L.min_massima - 1), e2 = std::max(0., t_mil / L.min_militare - 1), d = 0;
		if (acceso && pb > .05) d += L.usura_tempo * e1 * e1 * min; if (alto) d += L.usura_tempo * e2 * e2 * min;
		if (acceso && egt > L.egt_regime + 20) d += dt * 2.0e-4 * std::pow((egt - L.egt_regime) / 25, 2);      // solo sovratemperature vere: il picco normale di accelerazione non conta (s)
		if (avvio && egt > L.egt_avvio) d += dt * 1.5e-4 * std::pow((egt - L.egt_avvio) / 25, 2);              // partenza calda: si puo' ancora chiudere il combustibile in tempo
		t_olio = acceso && olio < L.olio_minimo ? t_olio + dt : std::max(0., t_olio - dt); if (t_olio > L.olio_secondi) d += dt * .0012 * (t_olio - L.olio_secondi) / 10;      // cuscinetti senza olio
		if (incendio) d += dt / 95;
		if (acceso && usura > .75) d += dt * .0015 * (usura - .6);                                  // un motore molto rovinato peggiora da solo
		usura = std::min(1.0, usura + d);
		if (acceso && usura > .85 && sorte() < dt * .05 * (usura - .85) / .15) incendio = incendio || sorte() < .25;      // nell'ultimo tratto puo' prendere fuoco
		if (usura >= 1) { rotto = true; acceso = avvio = false; }
		vibra = segui(vibra, (acceso ? .02 + .9 * std::pow(lim((usura - .15) / .85, 0, 1), 1.5) : 0) * (.4 + .6 * n2), dt, 1.5);
	}
};
}
