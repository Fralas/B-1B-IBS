// Statuetta da cruscotto che danza: nove oscillatori smorzati in fila (bacino -> gonna, testa -> pompon, braccio, coda), spinti da accelerazioni in cabina,
// vibrazioni, rullaggio, un filo di luce solare e dal tocco. Tutto entra come forza negli stessi oscillatori: nessuno scatto. Frequenze, smorzamenti e ampiezze sono stimati.
// Uscite -1..1 per gli argomenti 2600-2608 (blender/statuetta_01_ratto.py, PERNI). Stesso metodo di fili.h.
#pragma once
#include <cmath>
namespace danza {
enum { LATO, AVANTI, GIRO, GONNA, TESTA_L, TESTA_A, POMPON, BRACCIO, CODA, N };
struct Spinta {
	double x = 0, y = 9.80665, z = 0;      // forza specifica in cabina, m/s2, assi del velivolo: avanti, alto, destra (a terra fermi 0, 9.81, 0)
	double vib = 0;                        // livello di vibrazione, lo stesso dei cavetti
	double rullo = 0;                      // velocita' al suolo in m/s se le ruote toccano, altrimenti 0
	double luce = 0;                       // luce del giorno 0..1 sul pannellino; 0 = niente moto solare
};
// pulsazione (Hz), smorzamento, m/s2 -> spinta: avanti, alto (oltre 1 g), destra; vibrazione; colpi del rullaggio; padre e quanto lo segue; danza: ampiezza, giri del ritmo, fase; colpo del tocco
struct Riga { double hz, z, gx, gy, gz, vib, colpi; int padre; double segue, balla, armonica, fase, tocco; };
static const Riga R[N] = {
	{ 1.75, .085,  .00,  .00, -.055, .16, .22, -1,       0.0,  .62, 1, 0.0,  .60 },      // bacino di lato: con la spinta verso destra la figura resta indietro, a sinistra
	{ 2.15, .095, -.050, .045, .00,  .15, .20, -1,       0.0,  .30, 2, 0.9,  .28 },      // bacino avanti (+ = verso chi guarda, cioe' verso la coda dell'aereo)
	{ 2.45, .090,  .00,  .00,  .020, .13, .08, LATO,     0.25, .52, 1, 1.6, -.42 },      // torsione
	{ 2.30, .075,  .00,  .00, -.018, .16, .10, LATO,    -0.60, .22, 1, 2.6, -.25 },      // gonna: resta indietro sul bacino
	{ 2.75, .080,  .00,  .00, -.026, .17, .10, LATO,    -0.55, .24, 1, 3.3,  .30 },      // testa di lato
	{ 3.20, .090, -.022, .050, .00,  .17, .12, AVANTI,  -0.45, .26, 2, 2.0,  .30 },      // testa: annuisce, coi g si abbassa
	{ 3.70, .060,  .00,  .00, -.040, .24, .14, TESTA_L, -0.80, .26, 1, 4.0,  .45 },      // pompon
	{ 3.45, .110, -.010, .020, .00,  .15, .08, GIRO,    -0.35, .55, 2, 0.4,  .55 },      // braccio che pizzica le corde
	{ 1.95, .070,  .00,  .00, -.045, .18, .14, GIRO,    -0.50, .30, 1, 5.0, -.45 },      // coda
};
struct Statuetta {
	double a[N] = {}, v[N] = {}, rum[N] = {}, sco[2] = {}, liscia[3] = {}, luce = 0, rit = 0, sole = 0, energia = 0, festa = 0, colpo = 0; unsigned seme = 20251;
	double caso() { seme = seme * 1664525u + 1013904223u; return seme / 2147483648.0 - 1; }
	double uscita(int i) const { return std::tanh(a[i]); }      // si irrigidisce verso il fondo corsa: mai oltre -1..1
	// Clic sulla statuetta: spinta e danza che si spegne da sola; i clic ripetuti si sommano fino a un massimo
	void tocca(double quanto = 1) { if (!(quanto > 0)) return; energia += quanto * .62 * (1 - energia / 1.25); if (energia > 1.25) energia = 1.25; colpo += quanto; if (colpo > 1.5) colpo = 1.5; }
	void passo(double dt, const Spinta& s) {
		if (!(dt > 0) || !std::isfinite(dt)) return; if (dt > .25) dt = .25;
		double g[3] = { s.x, s.y - 9.80665, s.z }, vib = s.vib, ru = s.rullo, lu = s.luce;
		for (double& q : g) { if (!std::isfinite(q)) return; q = q < -40 ? -40 : q > 40 ? 40 : q; double m = std::fabs(q); q *= m / (m + .06); }      // il tremolio numerico da fermi non la muove
		if (!(vib > 0)) vib = 0; if (vib > 6) vib = 6; if (!(ru > 0)) ru = 0; if (!(lu > 0)) lu = 0; if (lu > 1) lu = 1;
		ru = ru / (ru + 6);      // colpi delle ruote: gia' chiari a passo d'uomo, poi crescono poco
		int n = (int)std::ceil(dt / .002); double h = dt / n; const double PI2 = 6.283185307179586;
		for (int k = 0; k < n; k++) {
			for (int i = 0; i < 3; i++) liscia[i] += (g[i] - liscia[i]) * h * 60;
			for (int i = 0; i < 2; i++) sco[i] += -sco[i] * h * 14 + caso() * std::sqrt(h * 14) * 1.7;      // colpi larghi, circa 2 Hz
			luce += (lu - luce) * h * .4; sole += h * PI2 * .55; if (sole > PI2) sole -= PI2;
			energia -= energia * h / 2.3; festa += (energia - festa) * h * 9; rit += h * PI2 * 1.85; if (rit > PI2) rit -= PI2;      // la danza entra in un decimo di secondo e dura circa 6
			double sp = colpo * std::fmin(1, h * 22); colpo -= sp;
			double av[N];
			for (int i = 0; i < N; i++) {
				const Riga& r = R[i]; double w = PI2 * r.hz, x = a[i]; rum[i] += -rum[i] * h * 30 + caso() * std::sqrt(h * 30) * 1.7;
				double f = r.gx * liscia[0] + r.gy * liscia[1] + r.gz * liscia[2] + r.vib * vib * rum[i] * .62 + r.colpi * ru * sco[i & 1] * .95;
				f += festa * r.balla * (2 * r.z + .30) * 1.55 * std::sin(r.armonica * rit + r.fase);      // ritmo della danza
				if (i == LATO) f += .075 * luce * std::sin(sole); if (i == GIRO) f += .045 * luce * std::sin(sole + 1.2);      // moto solare, lento
				double q = w * w * (f - x * (1 + .55 * x * x)) - 2 * r.z * w * v[i]; if (r.padre >= 0) q += r.segue * av[r.padre];
				av[i] = q; v[i] += h * q + sp * r.tocco * w * .95; a[i] += h * v[i];
				if (std::fabs(a[i]) > 2.2) { a[i] = a[i] > 0 ? 2.2 : -2.2; v[i] *= -.25; }
			}
		}
	}
};
}
