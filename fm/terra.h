// Squadra di terra: carrello della corrente (GPU), carrello dell'aria (ACU), cavo, tubi e quattro avieri. Muove il modello fatto da blender/esterno_terra.py.
// Ogni servizio ha un orologio solo: 0 tutto staccato, 0..meta' la squadra collega, meta' tutto collegato, meta'..fine scollega e torna a 0 (stessa posa). Fra una sequenza e l'altra gli avieri aspettano (giro di idle).
// Il piazzale si ricava dalle ruote: gli ammortizzatori si muovono, scarpe e gomme restano per terra. Il raccordo segue la pelle dell'aereo.
// STIME nostre: tempi, posti dei carrelli, quando la squadra compare. Misure e tempi: terra_dati.h, scritto da Blender.
#pragma once
#include <algorithm>
#include <cmath>
#include "terra_dati.h"
namespace terra {
enum { N = ARG_FINE - ARG };
inline double taglia(double x) { return std::min(1., std::max(-1., x)); }
inline double sm(double a, double b, double x) { double t = std::min(1., std::max(0., (x - a) / (b - a))); return t * t * (3 - 2 * t); }
struct Servizio {
	double dur, acceso, spento; double t = 0, fase = 0; bool vivo = false;
	bool fermo() const { return t == 0 || t == dur / 2; }
	void passo(double dt, bool voglio) {
		const double meta = dur / 2; bool parte = t == 0 ? voglio : t == meta ? !voglio : true;
		if (parte && fermo() && fase != 0) {      // prima gli avieri finiscono il gesto, per la via piu' corta e tre volte piu' svelti
			double d = 3 * dt / IDLE; if (fase <= .5) fase = std::max(0., fase - d); else if ((fase += d) >= 1) fase = 0; if (fase != 0) return;
		}
		if (parte) { double p = t; t += dt; if (p < meta && t >= meta) t = meta; if (t >= dur) t = 0; }
		else if ((fase += dt / IDLE) >= 1) fase -= 1;
		vivo = t >= acceso && t < spento;
	}
	double aggancio(const double* q) const { return sm(q[0], q[1], t) * (1 - sm(q[2], q[3], t)); }
	void azzera() { t = fase = 0; vivo = false; }
};
struct Squadra {
	Servizio gpu{ DUR_G, ACCESO_G, SPENTO_G }, gca{ DUR_A, ACCESO_A, SPENTO_A }; float arg[N] = {}; bool vis_g = false, vis_a = false, via = false; double mosso = 0;
	// v: velocita' sul terreno; corsa: ammortizzatori muso, sinistra, destra (0 disteso .. 1). freddo: partenza a motori spenti, i carrelli sono gia' li'
	void passo(double dt, bool voglio_g, bool voglio_a, bool freddo, bool a_terra, double v, const double corsa[3]) {
		mosso = !a_terra || v > .5 ? mosso + dt : 0;      // mezzo secondo di tolleranza: l'aereo dondola sui freni
		if (mosso > .5 || v > 1.5) { if (vis_g || vis_a) via = true; if (!partito && (v > 1.5 || mosso > 5)) partito = true; vis_g = vis_a = false; gpu.azzera(); gca.azzera(); }
		else if (mosso == 0 && a_terra) {
			if (via && !voglio_g && !voglio_a) via = false;      // la cabina ha capito
			if (!via) { if (freddo && !partito) vis_g = vis_a = true; vis_g |= voglio_g; vis_a |= voglio_a; if (vis_g) gpu.passo(dt, voglio_g); if (vis_a) gca.passo(dt, voglio_a); }
		}
		uscite(corsa);
	}
	bool partito = false;      // dopo il rullaggio la squadra torna solo se la si chiama
private:
	void uscite(const double c[3]) {
		for (float& f : arg) f = 0; if (!vis_g && !vis_a) return; auto w = [&](int k, double x) { arg[k - ARG] = (float)taglia(x); }; const double G = 57.29577951308232;
		double zm = MUSO[1] + MUSO[2] * c[0], zs = PRINC[1] + PRINC[2] * c[1], zd = PRINC[1] + PRINC[2] * c[2], p = (zm - (zs + zd) / 2) / (MUSO[0] - PRINC[0]), z = (zs + zd) / 2 + p * (Y0 - PRINC[0]), r = (zd - zs) / (2 * CARREG), p0 = std::tan(BECC0 / G);
		w(ARG_Z, (z - Z0) / ESC_Z); w(ARG_BECC, (std::atan(p) * G - BECC0) / ESC_G); w(ARG_ROLL, -std::atan(r) * G / ESC_G);
		auto scarto = [&](const double* P) { return -((z - Z0) + (p - p0) * (P[1] - Y0) + r * P[0]) / ESC_AG; };      // la pelle sale rispetto al piazzale se gli ammortizzatori si distendono
		w(ARG_VIS_G, vis_g); w(ARG_T_G, gpu.t / DUR_G); w(ARG_IDLE_G, gpu.fase); w(ARG_AG_G, scarto(PRESA_G) * gpu.aggancio(AG_G));
		w(ARG_VIS_A, vis_a); w(ARG_T_A, gca.t / DUR_A); w(ARG_IDLE_A, gca.fase); w(ARG_AG_A, scarto(PRESA_A) * gca.aggancio(AG_A)); w(ARG_AG_B, scarto(PRESA_B) * gca.aggancio(AG_B));
	}
};
}
