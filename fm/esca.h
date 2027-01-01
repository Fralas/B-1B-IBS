// Esca trainata: filo di 30 m in 12 tratti piu' l'esca in fondo. Muove il modello fatto da blender/esterno_decoy.py (stessi numeri: TRATTI, FILO, ATTACCO, GIU, argomenti).
// Assi: mondo x nord, y su, z est; aereo x avanti, y su, z destra (come DCS). I nodi sono scritti rispetto all'aereo ma lungo gli assi del mondo; le velocita' sono quelle vere, cosi' virate e g entrano da sole.
// Fisica vera: peso, resistenza del filo (di traverso e lungo) e dell'esca, vento, filo che non si allunga (sistema risolto esatto a ogni passo).
// STIME nostre: masse, aree, spessore, tempi, aria della scia che vicino alla coda segue la fusoliera, tremolio. Nessun dato pubblico trovato per l'esca del B-1B; il rientro e' una scelta dell'utente.
#pragma once
#include <algorithm>
#include <cmath>
namespace esca {
struct V3 { double x = 0, y = 0, z = 0; };
inline V3 operator+(V3 a, V3 b) { return { a.x + b.x, a.y + b.y, a.z + b.z }; } inline V3 operator-(V3 a, V3 b) { return { a.x - b.x, a.y - b.y, a.z - b.z }; } inline V3 operator*(V3 a, double k) { return { a.x * k, a.y * k, a.z * k }; }
inline double dot(V3 a, V3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; } inline double len(V3 a) { return std::sqrt(dot(a, a)); } inline V3 unit(V3 a) { double l = len(a); return l > 1e-9 ? a * (1 / l) : V3{ -1, 0, 0 }; }
inline double sm(double a, double b, double x) { double t = std::min(1., std::max(0., (x - a) / (b - a))); return t * t * (3 - 2 * t); }
enum { TRATTI = 12, ARG = 460, ARG_VIS_SX = ARG, ARG_VIS_DX, ARG_PORTA, ARG_USCITA, ARG_ALETTE, ARG_TX, ARG_TY, ARG_TZ, ARG_COP, ARG_ANG = ARG + 13, ARG_DEC = ARG_ANG + 2 * TRATTI, ARG_FINE = ARG_DEC + 2, ARG_ROTTA = 513 };      // 513: esca distrutta, resta il cavo (esterno_origine.py)
enum Stato { DENTRO, ESCE, FUORI, RIENTRA, TAGLIATA };
struct Quat { double x = 0, y = 0, z = 0, w = 1; };
inline V3 gira(Quat q, V3 v) { V3 u{ q.x, q.y, q.z }, t{ 2 * (u.y * v.z - u.z * v.y), 2 * (u.z * v.x - u.x * v.z), 2 * (u.x * v.y - u.y * v.x) }; return { v.x + q.w * t.x + u.y * t.z - u.z * t.y, v.y + q.w * t.y + u.z * t.x - u.x * t.z, v.z + q.w * t.z + u.x * t.y - u.y * t.x }; }
inline V3 torna(Quat q, V3 v) { return gira({ -q.x, -q.y, -q.z, q.w }, v); }
struct Aria { double rho = 1.225, quota = 0, suolo = -1e9; V3 vel, vento; Quat q; };
struct Filo {
	static constexpr double LUNGO = 30, T_ESCE = 8, T_RIENTRA = 12;      // metri e secondi, uguali a M.STESA e M.RIENTRO di avio/dso.lua
	static constexpr double M_FILO = .02, D_FILO = .004, M_ESCA = 2.6, CDA = .0065;      // kg/m, m, kg, m2 (s)
	Stato stato = DENTRO; int posto = 1; double u = 0, alette = 0, t = 0, t_taglio = 0; V3 p[TRATTI + 1], v[TRATTI + 1], a{ -1, 0, 0 }, ap; float arg[ARG_FINE - ARG] = {}; int usate = 0; V3 taglio_da;
	double s() const { return u * u * (3 - 2 * u); }                 // frazione di filo fuori: parte e arriva piano
	double metri() const { return stato == DENTRO ? 0 : LUNGO * s(); }
	double lato() const { return posto % 2 ? -1 : 1; }                // posti 1 SX alto, 2 DX alto, 3 SX basso, 4 DX basso
	V3 attacco() const { return { -16.05, posto > 2 ? .03 - .22 : .03, 1.04 * lato() }; }
	static double mezza(double x) { static const double Y[] = { 16.6, 17, 17.6, 18, 18.6, 19, 19.4, 19.8 }, L[] = { .93, .80, .76, .72, .62, .56, .44, 0 }; double y = -x; if (y < Y[0] || y > Y[7]) return 0; int i = 0; while (y > Y[i + 1]) i++; return L[i] + (L[i + 1] - L[i]) * (y - Y[i]) / (Y[i + 1] - Y[i]); }
	void ordina(bool fuori, int n) { if (stato == TAGLIATA) return; if (fuori) { if (stato == DENTRO) { posto = std::min(4, std::max(1, n)); u = 0; alette = 0; stato = ESCE; dritto = true; } else if (stato == RIENTRA) stato = ESCE; } else if (stato == ESCE || stato == FUORI) stato = RIENTRA; }
	void taglia() { if (stato == DENTRO || stato == TAGLIATA) return; stato = TAGLIATA; t_taglio = 0; }
	bool rotta = false; int distrutte = 0;      // un missile l'ha colpita: il cavo resta fuori finche' il DSO non lo taglia
	bool colpita() { if (rotta || (stato != ESCE && stato != FUORI && stato != RIENTRA) || metri() < 15) return false; rotta = true; distrutte++; return true; }
	void azzera() { *this = Filo(); }
	bool dritto = true;
	void passo(double dt, const Aria& A) {
		if (stato == ESCE && (u += dt / T_ESCE) >= 1) { u = 1; stato = FUORI; } if (stato == RIENTRA && (u -= dt / T_RIENTRA) <= 0) { u = 0; stato = DENTRO; }
		if (stato == DENTRO) { rotta = false; uscite(A); return; }
		if (stato == TAGLIATA && (t_taglio += dt) > 4) { stato = DENTRO; u = 0; rotta = false; uscite(A); return; }      // qui, non al passo dopo: la nuova puo' essere gia' ordinata
		double L = LUNGO * s(), meta = L > 1.6 ? 1 : 0; alette += std::max(-dt / .5, std::min(dt / .35, meta - alette)); t += dt;
		int n = std::max(1, (int)std::ceil(dt / .004)); for (int k = 0; k < n; k++) sotto(dt / n, A, L); uscite(A);
	}
private:
	V3 aria(const Aria& A, V3 pos, int i) const {      // velocita' dell'aria nel punto: vento, scia lungo la fusoliera, tremolio
		V3 r = A.vento - A.vel; double V = len(r), d = std::max(0., -torna(A.q, pos).x - 16), w = V > 20 ? .85 * std::exp(-d / 5) : 0; V3 e = gira(A.q, { -V, 0, 0 }), m = r * (1 - w) + e * w; double k = .012 * V;
		m = m + V3{ 0, k * (std::sin(5.1 * t - .55 * i) + .6 * std::sin(11.3 * t - .9 * i + 1)), k * (std::sin(4.3 * t - .5 * i + 2) + .6 * std::sin(9.7 * t - .8 * i)) }; return m + A.vel;
	}
	void sotto(double h, const Aria& A, double L) {
		const int N = TRATTI; double l = L / N; V3 r0 = gira(A.q, attacco()), ass = gira(A.q, { -1, 0, 0 }); bool libero = stato == TAGLIATA;
		if (dritto || (!libero && L < .35)) { for (int i = 0; i <= N; i++) { p[i] = r0 + ass * (l * i); v[i] = A.vel; } a = ass; ap = {}; dritto = false; ancora = r0; return; }
		V3 q[N + 1], x[N + 1]; double im[N + 1]; for (int i = 0; i <= N; i++) { x[i] = p[i]; im[i] = 1 / (M_FILO * std::max(l, .05) + (i == N && !rotta ? M_ESCA : 0)); } if (!libero) im[0] = 0;
		for (int i = libero ? 0 : 1; i <= N; i++) {
			V3 w = aria(A, p[i], i), g = v[i]; g.y -= 9.81 * h; V3 rel = g - w, tg = unit(p[std::min(i + 1, N)] - p[std::max(i - 1, 0)]); double at = dot(rel, tg); V3 nn = rel - tg * at; double q0 = .5 * A.rho * im[i];
			double kn = q0 * 1.1 * D_FILO * l * len(nn), kt = q0 * .02 * 3.1416 * D_FILO * l * std::fabs(at); if (i == N && !rotta) { double c = q0 * CDA * (.45 + .55 * alette) * len(rel); kn += c * 1.6; kt += c; }
			g = w + tg * (at / (1 + kt * h)) + nn * (1 / (1 + kn * h)); v[i] = g; q[i] = p[i] + (g - A.vel) * h;
		}
		if (!libero) q[0] = r0;
		// lunghezza dei tratti: sistema a tre diagonali, tre giri di Newton
		for (int giro = 0; giro < 3; giro++) {
			double d[N], up[N], b[N]; V3 e[N]; for (int i = 0; i < N; i++) { V3 k = q[i + 1] - q[i]; double m = len(k); e[i] = m > 1e-9 ? k * (1 / m) : ass; b[i] = m - l; d[i] = im[i] + im[i + 1]; }
			for (int i = 0; i + 1 < N; i++) up[i] = -im[i + 1] * dot(e[i], e[i + 1]);
			for (int i = 1; i < N; i++) { double f = up[i - 1] / d[i - 1]; d[i] -= f * up[i - 1]; b[i] -= f * b[i - 1]; }
			double lam[N]; for (int i = N - 1; i >= 0; i--) lam[i] = (b[i] - (i + 1 < N ? up[i] * lam[i + 1] : 0)) / d[i];
			for (int i = 0; i < N; i++) { q[i] = q[i] + e[i] * (lam[i] * im[i]); q[i + 1] = q[i + 1] - e[i] * (lam[i] * im[i + 1]); }
		}
		if (!libero) {
			double w = 1 - sm(.6, 3.2, L);      // ultimi metri: il filo e' guidato dalla bocca del pod
			for (int i = 1; i <= N; i++) {
				if (w > 0) q[i] = q[i] + (r0 + ass * (l * i) - q[i]) * w;
				V3 c = torna(A.q, q[i]); double m = mezza(c.x) + .12; if (m > .13 && std::fabs(c.y) < .8 && c.z * lato() < m && c.z * lato() > -.6) { c.z = m * lato(); q[i] = gira(A.q, c); }      // non passa dentro la coda
			}
		}
		if (A.quota > -1e8) for (int i = 1; i <= N; i++) q[i].y = std::max(q[i].y, A.suolo + .05 - A.quota);
		for (int i = 0; i <= N; i++) { v[i] = A.vel + (q[i] - x[i]) * (1 / h); if (i == 0 && !libero) v[0] = A.vel; p[i] = q[i]; }
		// assetto dell'esca: banderuola smorzata nel vento relativo
		V3 w = aria(A, p[N], N) - v[N]; double V = len(w), om = std::min(25., .09 * V); V3 m = V > 5 ? unit(w) : unit(p[N] - p[N - 1]); if (L < 3.2) m = unit(ass * (1 - sm(.6, 3.2, L)) + m * sm(.6, 3.2, L));
		ap = (ap + (m - a) * (om * om * h)) * (1 / (1 + 2 * .3 * om * h)); a = unit(a + ap * h);
	}
	V3 ancora;
	void uscite(const Aria& A) {
		for (float& f : arg) f = 0; auto w = [&](int k, double x) { arg[k - ARG] = (float)std::min(1., std::max(-1., x)); };
		for (int i = 0; i < 4; i++) w(ARG_COP + i, i < usate || (stato != DENTRO && i == posto - 1) ? 1 : 0);
		if (stato == DENTRO) return;
		w(lato() < 0 ? ARG_VIS_SX : ARG_VIS_DX, 1); w(ARG_PORTA, posto > 2 ? 1 : 0); w(ARG_USCITA, s()); w(ARG_ALETTE, alette);
		auto rfu = [&](V3 m) { V3 c = torna(A.q, m); return V3{ c.z, c.x, c.y }; };      // destra, avanti, alto: assi del modello
		if (stato == TAGLIATA) { V3 d = rfu(p[0]), o = attacco(); d = d - V3{ o.z, o.x, o.y }; w(ARG_TX, -d.y / 160); w(ARG_TY, d.x / 60); w(ARG_TZ, d.z / 60); if (-d.y > 160) { arg[ARG_VIS_SX - ARG] = arg[ARG_VIS_DX - ARG] = 0; } }
		V3 X{ 1, 0, 0 }, Y{ 0, 1, 0 }, Z{ 0, 0, 1 };      // colonne dell'orientamento raggiunto fin qui
		for (int i = 0; i <= TRATTI; i++) {
			V3 d = rfu(i < TRATTI ? unit(p[i + 1] - p[i]) : a), c{ dot(d, X), dot(d, Y), dot(d, Z) }; double ps = std::atan2(c.x, -c.y), th = std::asin(std::max(-1., std::min(1., -c.z)));
			if (i < TRATTI && s() * LUNGO < .02) ps = th = 0;
			// Rz(ps) Rx(th) porta (0,-1,0) in (sin ps cos th, -cos ps cos th, -sin th)
			w(ARG_ANG + 2 * i, ps / 3.1415927); w(ARG_ANG + 2 * i + 1, th / 1.5707963);
			double C = std::cos(ps), S = std::sin(ps), Ct = std::cos(th), St = std::sin(th); V3 X1 = X * C + Y * S, Y1 = Y * C - X * S; X = X1; Y = Y1 * Ct + Z * St; Z = Z * Ct - Y1 * St;
		}
	}
};
}
