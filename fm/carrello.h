// Carrello: ammortizzatori e ruote visibili, e quando una gamba cede. Molle e smorzatori stanno in sospensioni.lua.
// La rottura la decidiamo noi: quando la decide DCS disegna le gambe rientrate per un terzo ma l'aereo resta appoggiato su ruote che non si vedono (visto il 26/12/2026). Ordine: muso, principale sinistro, principale destro.
#pragma once
#include <algorithm>
#include <cmath>
namespace b1 {
struct Ruote {
	double corsa[3] = {}, giri[3] = {}, angolo[3] = {}, crollo[3] = {}; bool rotta[3] = {}; double oltre[3] = {}, intero[3] = {};       // corsa 0..1, giri in rad/s, angolo in giri 0..1, crollo 0 intera .. 1 piegata
	static double raggio(int k) { return k ? .585 : .41; }
	// Aria sulle ruote a carrello fuori: poca coppia, quindi il battistrada va a pochi centesimi della velocita' dell'aria; ogni ruota un po' diversa (s)
	static double presa(int k) { static const double P[3] = { .050, .060, .066 }; return P[k]; }
	void rompi(int k) { if (k >= 0 && k < 3) rotta[k] = true; }
	// carico massimo di una gamba (N, stima): la principale cede oltre circa 1300 ft/min a 117 t; deve durare almeno 12 ms, cosi' un picco isolato di calcolo non conta
	static double limite(int k) { return k ? 2.9e6 : 9e5; }
	void carico(double dt, int k, double N) { oltre[k] = std::isfinite(N) && N > limite(k) ? oltre[k] + dt : 0; if (oltre[k] >= .012) rompi(k); }
	void integrita(int k, double q) { if (!std::isfinite(q)) return; if (q > .99) intero[k] = 1; else if (intero[k] && q < .75) rompi(k); }      // danno deciso da DCS (colpi, urti)
	double sana() const { double m = 1; for (double c : crollo) m = std::min(m, 1 - c); return m; }
	double sostegno(int k, double fuori) const { return std::min(fuori, 1 - crollo[k]); }      // per la fisica: gamba piegata = carrello rientrato, l'aereo scende sul ventre
	// DCS continua a far spingere la ruota anche a carrello rientrato (misurato il 26/12/2026: 100-280 kN a gamba rotta): qui la spinta contraria, in N verso il basso
	double annulla(int k, double Fy) const { return std::isfinite(Fy) ? -std::max(0., Fy) * crollo[k] : 0; }
	void nuove() { *this = Ruote(); }
	// compressa: 0..1 da DCS; tocca: la ruota porta peso; v_suolo, v_aria: m/s in avanti; fuori: posizione del carrello 0..1
	void passo(double dt, int k, double compressa, bool tocca, double v_suolo, double v_aria, double fuori) {
		if (!std::isfinite(compressa)) compressa = 0; compressa = std::clamp(compressa, 0., 1.);
		corsa[k] += (compressa - corsa[k]) * (1 - std::exp(-dt * 45));                              // segue anche la botta, che dura un decimo di secondo
		crollo[k] = std::clamp(crollo[k] + (rotta[k] ? dt / .5 : -dt), 0., 1.);
		if (tocca && !rotta[k]) giri[k] = v_suolo / raggio(k);
		else { bool f = fuori > .9 && !rotta[k]; double m = f && std::isfinite(v_aria) ? presa(k) * std::max(0., v_aria) / raggio(k) : 0; giri[k] += (m - giri[k]) * (1 - std::exp(-dt * (f ? .3 : 3))); }      // rientrando le ruote vengono frenate
		if (fuori < .5) giri[k] = 0;
		angolo[k] += giri[k] * dt / 6.283185307179586; angolo[k] -= std::floor(angolo[k]);
	}
	// argomento disegnato: una gamba rotta si piega fin dove il modello la nasconde (0,32), altrimenti bucherebbe la pista
	double gamba(int k, double fuori) const { return std::min(fuori, 1 - .68 * crollo[k]); }
};
}
