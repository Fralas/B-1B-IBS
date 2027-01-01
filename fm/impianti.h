// B-1B: idraulica, elettricita', APU e avviamento. Solo fisica, si collauda con collaudo.cpp. Fonti: DATI.md, sezione "Motori e impianti".
// Certo: 4 impianti idraulici indipendenti a 4000 psi, 230 V 400 Hz, generatori sui motori 1, 2 e 4 (scritte in cabina), APU sinistra e destra accoppiate agli accessori ("ADS") 2 e 4 (scritte in cabina),
// APU avviate con energia idraulica accumulata [SAE 740886], avviamento con aria incrociata di riserva [SAE 841607], motori spenti = niente idraulica ne' corrente [USAF 1998].
// Rete elettrica e APU come in AFFTC, Electrical Subsystems Flight Test Handbook, DTIC ADA139783 (1984) [AE]; avviamento meccanico piu' pneumatico per ogni APU come in SAE 841607. Tabella dei valori: avviamento_lavoro/FONTI.md.
// Stimato (s): portate, carichi, quale impianto muove che cosa, potenze, durata della batteria, tempi dell'APU.
#pragma once
#include "motore.h"
namespace b1 {
struct ComandiImp {                                       // tutto zero = condizione normale
	int el_off = 0;                                        // 1,2,4 generatori 1,2,4 staccati; 8,16,32 CSD scollegati; 64 batteria; 128 generatore d'emergenza OFF; 256 forzato ON
	int apu[2] = { 0, 0 };                                 // 0 OFF, 1 RUN, 2 START
	int aria = 0;                                          // 1..8 spillo dei motori chiuso; 16,32 APU: aria ON; 64 CRSVR AIR aperta; 128,256 L/R DRIVE su DECOUPLE; 512,1024 pulsante FIRE dell'APU
	bool carrello_alt = false;                             // LDG GR ALTER
	int est = 0;                                           // 1 carrello elettrico collegato alla presa, 2 EXT PWR su ON, 4 su RESET; 8,16,32 GEN 1,2,4 su RESET
};
struct LimitiImp {
	double psi = 4000, portata = 1.0, cedevolezza = .001;     // portata di una pompa gal/s, volume elastico gal/psi (s)
	double kw_gen = 115, kw_missione = 75, kw_base = 55, kw_ghiaccio = 12;      // potenza di un generatore e carichi (s)
	double batteria_min = 30;                              // minuti con le sole utenze essenziali (s)
	double kw_em = 12, em_portata = .16;                    // carico sull'emergenza e olio che la tira: .16 gal/s a 4000 psi sono 16,7 kW, rendimento 0,72; a pressione minore ne passa di piu' (s)
	double apu_egt = 760, apu_sotto = 12; double apu_tempo = 20, apu_consumo = 200, apu_quota = 20000;      // secondi, lb/h, ft (s)
};
static LimitiImp LIMITI_IMP;
struct Apu { double n = 0, acc = 0, carica = 1; bool gira = false, automatica = false; int prima = 0;
	double egt = 15, carico = 0, t_sotto = 0; bool avaria = false; int blocco = 0; };                                  // egt C, carico 0..1; blocco: 1 sovratemperatura, 2 giri bassi, 3 pulsante FIRE. Resta finche' APU MODE non torna su OFF      // n 0..1, acc = accessori trascinati 0..1, carica = accumulatore idraulico d'avviamento
struct Impianti {
	double psi[4] = { 0, 0, 0, 0 }, persi[4] = { 0, 0, 0, 0 }, gradi[4] = { 15, 15, 15, 15 }, uso[4] = { 0, 0, 0, 0 }, perdita[4] = { 0, 0, 0, 0 };
	bool gen[3] = { false, false, false }, em = false, distacco = false, pompe = true, nuovo = true; double tg[3] = { 0, 0, 0 }, volt[3] = { 0, 0, 0 }, hz[3] = { 0, 0, 0 }, em_v = 0, t_em = 0, batteria = 1, kw = 0, t_sovra = 0;
	Apu apu[2]; int livello = 4;                            // 0 niente, 1 batteria, 2 generatore d'emergenza, 3 rete con carichi di missione staccati, 4 tutto
	// rete [AE]: barre primarie 1-4 in parallelo, barra essenziale, due barre in continua (FWD dalla essenziale, AFT dalla 3), ognuna con la sua batteria
	bool ac = false, ess = false, dc_ant = false, dc_post = false, est = false, est_pronta = false, em_arma = false; double batteria_post = 1, kw_g[3] = { 0, 0, 0 }, kw_est = 0, t_est = 0; int modo = 0, guasto_gen[3] = { 0, 0, 0 };      // modo = LM della gestione dei carichi: 2 solo APU, 3 un generatore, 4 tutto. guasto_gen: 1 sganciato (RESET lo riarma), 2 rotto
	int barre() const { return (ac ? 15 : 0) + (ess ? 16 : 0) + (dc_ant ? 32 : 0) + (dc_post ? 64 : 0) + (est ? 128 : 0) + (em ? 256 : 0) + (gen[0] ? 512 : 0) + (gen[1] ? 1024 : 0) + (gen[2] ? 2048 : 0); }
	static double volt_batteria(double b) { return 21.5 + 3 * std::pow(b, .4) - (b < .1 ? 25 * (.1 - b) : 0); }
	double dc2() const { return ac ? 28 : dc_post ? volt_batteria(batteria_post) : 0; }
	void guasta_gen(int g) { guasto_gen[g] = std::min(2, guasto_gen[g] + 1); }
	void ripara() { for (int i = 0; i < 4; i++) persi[i] = perdita[i] = 0; batteria = batteria_post = freni = 1; for (int& g : guasto_gen) g = 0; for (Apu& a : apu) { a.carica = 1; a.avaria = false; a.blocco = 0; } }
	double freni = 1, freno_prima = 0; bool traina[4] = { false, false, false, false }; double estratto = 0;      // accumulatore dei freni 0..1

	static double capienza(int i) { return i == 0 || i == 3 ? 8.6 : 14.4; }                    // galloni, dagli archi degli strumenti
	double disp(int i) const { return lim((psi[i] - 1200) / 1800, 0, 1); }                       // quanto un impianto riesce ancora a muovere (s)
	// Attribuzione (s): 1+4 ali, flap, slat, aerofreni; 2+3 (serbatoi piu' grandi) carrello, portelli, sterzo, freni; superfici di volo su tutti e quattro.
	double fuori() const { return .5 * (disp(0) + disp(3)); }  double dentro() const { return .5 * (disp(1) + disp(2)); }
	double superfici() const { return lim(1.6 * .25 * (disp(0) + disp(1) + disp(2) + disp(3)), 0, 1); }      // con un impianto perso nessuna differenza, con due i comandi sono piu' lenti
	void usa_fuori(double g) { usa(0, 3, g); } void usa_dentro(double g) { usa(1, 2, g); } void usa_tutti(double g) { usa(0, 3, g * .5); usa(1, 2, g * .5); }      // g = galloni al secondo
	void usa(int a, int b, double g) { double x = disp(a), y = disp(b); if (x + y > 0) { uso[a] += g * x / (x + y); uso[b] += g * y / (x + y); } }
	double quantita(int i, double carrello) const {              // galloni letti: olio caldo si dilata, gli accumulatori carichi e i martinetti fuori ne tengono una parte
		return std::max(0., capienza(i) - persi[i] + .008 * (gradi[i] - 50) - .5 * (psi[i] / 4000 - 1) - (i == 1 || i == 2 ? .35 * (carrello - .5) : 0));
	}
	double dc() const { return livello >= 2 ? 28 : livello == 1 ? volt_batteria(batteria) : 0; }
	double freno() const { return std::max(dentro(), lim(freni / .08, 0, 1)); }
	void spegni_apu(int l) { apu[l].gira = apu[l].automatica = false; }

	// motori accesi all'inizio della missione: tutto gia' in pressione e in rete
	void stabile(const Motore* m) {
		nuovo = false; static const int E[3] = { 0, 1, 3 };
		for (int i = 0; i < 4; i++) if (m[i].acceso) { psi[i] = LIMITI_IMP.psi; gradi[i] = 60; }
		for (int g = 0; g < 3; g++) if (m[E[g]].acceso) { gen[g] = true; volt[g] = 230; hz[g] = 400; }
		int n = gen[0] + gen[1] + gen[2]; livello = n > 1 ? 4 : n ? 3 : 1; pompe = ac = ess = em_arma = n > 0; dc_ant = dc_post = true; modo = n > 1 ? 4 : n ? 3 : 0;
	}
	void passo(double dt, Motore* m, const ComandiImp& c, double M, double delta, double T, bool carburante, double carico_ghiaccio, double pedale) {
		if (nuovo) stabile(m); const LimitiImp& L = LIMITI_IMP; static const int E[3] = { 0, 1, 3 }; estratto = 0;
		// ---- APU: turbina lanciata dall'accumulatore idraulico, comandi e protezioni dalla barra continua posteriore [AE]
		for (int l = 0; l < 2; l++) { Apu& a = apu[l]; int da = l * 2; bool vietata = c.aria >> (9 + l) & 1;
			if (a.automatica && !(m[da].avvio || m[da + 1].avvio)) a.automatica = false;                          // finita la sequenza si spegne da sola, se l'interruttore e' su OFF
			if (c.apu[l] == 0 && !a.automatica) a.blocco = 0; if (vietata && a.gira) a.blocco = 3;
			bool voluta = (c.apu[l] > 0 || a.automatica) && carburante && !vietata && dc_post && !a.blocco, avvia = c.apu[l] == 2 && a.prima != 2 || a.automatica; a.prima = c.apu[l];
			if (!voluta) a.gira = false; else if (avvia && !a.gira && a.carica >= .45 && delta > std::pow(1 - 6.8756e-6 * L.apu_quota, 5.2559)) { a.gira = true; a.t_sotto = 0; a.carica -= .45; }
			if (a.gira) { a.n = std::min(1., a.n + dt / L.apu_tempo * (a.n < .25 ? .8 : 1.08)); estratto += L.apu_consumo * LB / 3600 * (.4 + .6 * a.n); } else { a.n = segui(a.n, 0, dt, 7); if (a.n < .002) a.n = 0; }
			a.acc = verso(a.acc, a.n > .95 && !(c.aria >> (7 + l) & 1) ? 1 : 0, dt / 4);                          // accessori a regime in 4 s [schede di studio B-1A]
			if (psi[l ? 2 : 1] > 3000) { a.carica = std::min(1., a.carica + dt / 60); uso[l ? 2 : 1] += a.carica < 1 ? .02 : 0; }      // APU sinistra dall'impianto 2, destra dal 3 [idem]
			bool aria_aperta = c.aria >> (4 + l) & 1, trascina = a.acc > .5 && m[da + 1].n2 < .55;                  // carico: generatore, pompa, aria spillata; piu' alto mentre avvia un motore (s)
			a.carico = a.gira ? lim((trascina ? .12 + .38 * kw_g[l + 1] / L.kw_gen : 0) + (aria_aperta ? .12 : 0) + (traina[da] || traina[da + 1] ? .28 : 0), 0, 1) : 0;
			double te = a.gira && a.n > .12 ? 400 + 230 * std::sin(PI * lim(a.n, 0, 1)) + 270 * a.carico + 1.5 * lim(T - 288, -40, 40) + (a.avaria ? 500 : 0) : T - 273.15;
			a.egt = segui(a.egt, te, dt, a.gira ? 2.5 : 90); a.t_sotto = a.gira && a.n < .95 ? a.t_sotto + dt : 0;
			if (a.gira && a.egt > L.apu_egt) a.blocco = 1; else if (a.gira && a.t_sotto > L.apu_tempo + L.apu_sotto) a.blocco = 2; if (a.blocco) a.gira = false;
		}
		// ---- avviamento [SAE 841607]: ogni APU ha un collegamento meccanico (il motore del suo ADS, 2 o 4) e uno ad aria (1 o 3, con L / R BLEED AIR aperta); uno per volta. CRSVR AIR porta l'aria di un motore acceso o dell'altra APU
		for (int i = 0; i < 4; i++) traina[i] = false;
		int libero = -1; bool aria = false; if (c.aria & 64) { for (int i = 0; i < 4; i++) aria |= m[i].acceso && !(c.aria >> i & 1); for (int l = 0; l < 2; l++) aria |= apu[l].n > .95 && (c.aria >> (4 + l) & 1); }
		for (int l = 0; l < 2; l++) { int s = -1, d = l * 2; auto chiede = [&](int i) { return m[i].avvio && m[i].n2 < .58; };
			for (int i = d; i < d + 2; i++) { bool puo = i == d ? apu[l].n > .95 && ((c.aria >> (4 + l) & 1) || apu[l].automatica) : apu[l].acc >= 1; if (chiede(i) && puo && (s < 0 || m[i].n2 > m[s].n2 + .005)) s = i; }
			if (s >= 0) traina[s] = true; for (int i = d; i < d + 2; i++) if (chiede(i) && i != s && (libero < 0 || m[i].n2 > m[libero].n2 + .005)) libero = i; }
		if (aria && libero >= 0) traina[libero] = true;
		// ---- idraulica
		if (pedale > freno_prima + .05) { if (dentro() < .5) freni = std::max(0., freni - .10 * (pedale - freno_prima)); freno_prima = pedale; } else if (pedale < freno_prima) freno_prima = pedale;      // circa dieci frenate piene (s)
		if (psi[1] > 3000 || psi[2] > 3000) freni = std::min(1., freni + dt / 20);
		for (int i = 0; i < 4; i++) {
			double giri = m[i].n2; if (i == 1) giri = std::max(giri, .62 * apu[0].acc); if (i == 3) giri = std::max(giri, .62 * apu[1].acc);
			if (m[i].incendio && m[i].usura > .5) perdita[i] = std::max(perdita[i], .06);                        // il fuoco taglia i tubi (s)
			double resta = capienza(i) - persi[i], por = L.portata * lim((giri - .20) / .40, 0, 1) * lim(resta / 1.0, 0, 1);
			persi[i] = std::min(capienza(i), persi[i] + perdita[i] * lim(psi[i] / 4000, .1, 1) * dt);
			double fuga = L.cedevolezza * psi[i] / 25, k = por / 150, meta = L.psi + 24;                          // regolazione: la pompa da' portata piena 150 psi sotto il valore nominale
			// passo implicito: stabile con qualunque passo di tempo
			double p1 = (psi[i] + dt * (k * meta - uso[i]) / L.cedevolezza) / (1 + dt * (k / L.cedevolezza + 1. / 25));
			if (p1 < meta - 150) p1 = std::min(meta - 150, psi[i] + dt * (por - uso[i] - fuga) / L.cedevolezza);      // pompa gia' al massimo
			psi[i] = lim(p1, 0, L.psi + 24);
			gradi[i] = segui(gradi[i], T - 273.15 + (giri > .3 ? 55 + 20 * lim(uso[i] / .5, 0, 1) : 0), dt, giri > .3 ? 420 : 1800); uso[i] = 0;
		}
		// ---- elettricita' [AE]
		int n = 0; for (int g = 0; g < 3; g++) {
			if (guasto_gen[g] == 1 && (c.est >> (3 + g) & 1)) guasto_gen[g] = 0;                                   // GEN su RESET: riarma la centralina dopo uno sgancio
			int e = E[g]; bool gira = m[e].n2 > (gen[g] ? .53 : .58) || g > 0 && apu[g - 1].acc > (gen[g] ? .9 : .99), ok = gira && !(c.el_off >> g & 1) && !(c.el_off >> (3 + g) & 1) && !guasto_gen[g];
			tg[g] = ok ? tg[g] + dt : 0; gen[g] = ok && (gen[g] || tg[g] > 1); n += gen[g];                       // entra in rete dopo circa un secondo di tensione stabile (s)
			bool eccitato = gira && !(c.el_off >> (3 + g) & 1); static const double DV[3] = { .4, -.6, .2 }, DH[3] = { .3, -.4, .1 };      // la tensione si legge solo a generatore inserito, come nel pannello precedente
			volt[g] = segui(volt[g], ok ? 230 + DV[g] - (gen[g] ? 1.2 * lim(kw_g[g] / L.kw_gen, 0, 1.5) : 0) : 0, dt, .25); hz[g] = segui(hz[g], eccitato && ok ? 400 + DH[g] : 0, dt, .3);
		}
		// presa esterna: RESET e poi ON chiude il contattore; quando un generatore va in linea il carrello si stacca dopo un breve parallelo e va riarmato
		if (!(c.est & 1) || !(c.est & 6)) est_pronta = est = false; else if (c.est & 4) { est_pronta = true; est = false; }
		if (est_pronta && (c.est & 2) && !n) est = true; t_est = est && n ? t_est + dt : 0; if (t_est > .3) est = est_pronta = false;
		ac = n > 0 || est; if (ac) em_arma = true;
		// generatore d'emergenza: motore idraulico sull'impianto 4, parte da solo quando si perde la rete e resta inserito finche' l'interruttore non passa da OFF
		bool forza = c.el_off & 256, spento = c.el_off & 128, vuole = !spento && (forza || em || em_arma && !ac) && psi[3] > (em ? 1500 : 2000);
		if (em && !vuole && M < .1) em_arma = ac;                                                               // a terra, finita la pressione, non riparte da solo
		t_em = vuole ? t_em + dt : 0; em = vuole && t_em > 1.5; if (vuole) uso[3] += L.em_portata * L.psi / std::max(psi[3], 1500.); em_v = segui(em_v, em ? 229.5 : 0, dt, .25);
		ess = ac || em;
		// carichi: un solo generatore non regge tutto, dopo pochi secondi si staccano le utenze di missione; con le sole APU restano i carichi per l'avviamento finche' non gira il primo motore
		bool motore = false; for (int i = 0; i < 4; i++) motore |= m[i].acceso; double base = L.kw_base + L.kw_ghiaccio * carico_ghiaccio; bool stretto = n > 0 && base + L.kw_missione > n * L.kw_gen, solo_apu = n > 0 && !motore;
		t_sovra = stretto ? t_sovra + dt : 0; if (t_sovra > 3 || solo_apu) distacco = true; else if (!stretto && n > 0) distacco = false;
		modo = !n ? 0 : solo_apu ? 2 : distacco ? 3 : 4;
		kw = ac ? base + (n && distacco ? 0 : L.kw_missione) : em ? L.kw_em : 0; for (int g = 0; g < 3; g++) kw_g[g] = gen[g] ? kw / n : 0; kw_est = est && !n ? kw : 0;
		// continua: ogni barra dal suo raddrizzatore, altrimenti dalla sua batteria. Ricarica: FWD dalla barra 3, AFT dalla barra 1. ALERT ARM senza il pulsante d'allarme vale come staccata
		bool inserita = !(c.el_off & 64), bat = inserita && batteria > 0, bat2 = inserita && batteria_post > 0; double giu = dt / 60 / L.batteria_min, su = dt / 60 / 45;
		if (!ess && bat) batteria = std::max(0., batteria - giu); else if (ac && inserita) batteria = std::min(1., batteria + su);
		if (!ac && bat2) batteria_post = std::max(0., batteria_post - giu * .7); else if (ac && inserita) batteria_post = std::min(1., batteria_post + su);
		dc_ant = ess || bat; dc_post = ac || bat2;
		livello = ac ? (n && distacco ? 3 : 4) : em ? 2 : bat ? 1 : 0; pompe = livello >= 2;
	}
};
}
