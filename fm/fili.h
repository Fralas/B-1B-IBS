// Cavetti d'acciaio ai lati dello schermo scorrevole: tre oscillatori smorzati per cavetto, spinti dalle accelerazioni sentite in cabina.
// Geometria e inerzie da blender/corde.py (corde.h); rigidezze, smorzamenti e livello delle vibrazioni sono stimati.
#pragma once
#include <cmath>
#include "corde.h"
namespace fili {
struct V3 { double x, y, z; };
struct Fili {
	double a[6] = {}, v[6] = {}, rumore[3] = {}, liscia[3] = {}; unsigned seme = 7;
	double caso() { seme = seme * 1664525u + 1013904223u; return seme / 2147483648.0 - 1; }
	double uscita(int i) const { return std::tanh(a[i]); }      // il filo si irrigidisce verso il fondo corsa
	// f: forza specifica in cabina (m/s2, assi del velivolo: avanti, alto, destra; a terra fermi vale 0, 9.81, 0). vib: ampiezza delle vibrazioni in m/s2
	void passo(double dt, V3 f, double vib) {
		double g[3] = { f.x, f.y - 9.80665, f.z };
		for (int k = 0; k < 3; k++) { if (!std::isfinite(g[k])) return; double l = 80; g[k] = g[k] < -l ? -l : g[k] > l ? l : g[k]; }
		int n = (int)std::ceil(dt / .002); if (n < 1) n = 1; if (n > 60) n = 60; double h = dt / n;
		for (int s = 0; s < n; s++) {
			for (int k = 0; k < 3; k++) { liscia[k] += (g[k] - liscia[k]) * h * 90; rumore[k] += -rumore[k] * h * 60 + caso() * std::sqrt(h * 60) * 1.7; }
			for (int i = 0; i < 6; i++) {
				const double* c = CORDE[i]; double q = 0; for (int k = 0; k < 3; k++) q -= c[k] * (liscia[k] + rumore[k] * vib);
				double w = c[4], x = a[i]; v[i] += h * (q / c[3] - w * w * x * (1 + .35 * x * x) - 2 * c[5] * w * v[i]); a[i] += h * v[i];
				if (std::fabs(a[i]) > 2.5) { a[i] = a[i] > 0 ? 2.5 : -2.5; v[i] *= -.3; }
			}
		}
	}
};
}
