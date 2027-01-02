// Fosforo bianco del visore notturno. DCS disegna l'immagine (PostEffects.dll, classe PostEffectNVD_HDR) col colore che le passa ad ogni fotogramma, sempre verde: nessuna impostazione lo cambia.
// Qui si sostituisce in memoria una sola voce della sua tabella virtuale, setParamsList (la settima): quando il pilota ha scelto il bianco il colore diventa il nostro, con la stessa luminosita'; il resto (guadagno, grana, VR) resta di DCS.
// Nessun file di DCS viene toccato. La tabella si trova dal nome della classe, non da un indirizzo fisso, e si controlla che la funzione sia quella attesa: se un aggiornamento la cambia, resta il verde. Banco: collaudo_nvg.cpp
#pragma once
#include <windows.h>
#include <atomic>
#include <cstring>
namespace nvg {
typedef void (*P_PARAM)(void* io, int n, char** args);      // args: il va_list di chi chiama, per riferimento
static std::atomic<bool> bianco{ false }; static P_PARAM originale = nullptr; static void** voce = nullptr;
static const float TINTA[3] = { .80f, .95f, 1.f };      // fosforo bianco P45: bianco appena azzurro. Stima dalle foto
static float luce(const float* c) { return .2126f * c[0] + .7152f * c[1] + .0722f * c[2]; }
static void nostra(void* io, int n, char** args) {
	if (!bianco.load(std::memory_order_relaxed) || n < 3 || !args || !*args) return originale(io, n, args);
	char* a = *args; const float* suo; std::memcpy(&suo, a, sizeof suo); if (!suo) return originale(io, n, args);
	float k = luce(suo) / luce(TINTA), mio[3] = { TINTA[0] * k, TINTA[1] * k, TINTA[2] * k }; const float* p = mio;
	std::memcpy(a, &p, sizeof p); originale(io, n, args); std::memcpy(a, &suo, sizeof suo);      // l'originale copia il colore subito: il nostro puo' stare sullo stack
}
static bool scrivi(void** dove, void* che) { DWORD v; if (!VirtualProtect(dove, sizeof(void*), PAGE_READWRITE, &v)) return false; InterlockedExchangePointer(dove, che); VirtualProtect(dove, sizeof(void*), v, &v); return true; }
// motivo di un rifiuto, oppure nullptr: agganciato
static const char* aggancia(HMODULE m) {
	if (voce) return nullptr; if (!m) return "PostEffects.dll assente";
	char* b = (char*)m; auto* nt = (IMAGE_NT_HEADERS*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew); auto* s = IMAGE_FIRST_SECTION(nt); const int ns = nt->FileHeader.NumberOfSections;
	static const char NOME[] = ".?AVPostEffectNVD_HDR@PostEffects@@"; DWORD tipo = 0, loc = 0; void** tab = nullptr;
	auto cerca = [&](auto f) { for (int i = 0; i < ns; i++) { if (!(s[i].Characteristics & IMAGE_SCN_MEM_READ) || s[i].Characteristics & (IMAGE_SCN_MEM_DISCARDABLE | IMAGE_SCN_MEM_EXECUTE)) continue; DWORD l = s[i].Misc.VirtualSize; for (DWORD k = 0; k + 64 <= l; k += 4) if (f(s[i].VirtualAddress + k)) return true; } return false; };
	if (!cerca([&](DWORD r) { if (r % 8 || std::memcmp(b + r, NOME, sizeof NOME)) return false; tipo = r - 16; return true; })) return "classe non trovata";
	if (!cerca([&](DWORD r) { const DWORD* q = (const DWORD*)(b + r); if (q[0] != 1 || q[1] != 0 || q[3] != tipo || q[5] != r) return false; loc = r; return true; })) return "descrittore non trovato";
	if (!cerca([&](DWORD r) { if (r % 8 || *(char**)(b + r) != b + loc) return false; tab = (void**)(b + r + 8); return true; })) return "tabella non trovata";
	char* f = (char*)tab[7]; bool dentro = false; for (int i = 0; i < ns; i++) if (s[i].Characteristics & IMAGE_SCN_MEM_EXECUTE) dentro |= f >= b + s[i].VirtualAddress && f + 160 < b + s[i].VirtualAddress + s[i].Misc.VirtualSize;
	if (!dentro) return "funzione fuori dal modulo";
	// deve leggere args (terzo argomento) e scrivere colore +258, guadagno +264 e bandiera +26C
	static const unsigned char INIZIO[] = { 0x4D, 0x8B, 0x08 }; if (std::memcmp(f, INIZIO, 3)) return "funzione cambiata";
	auto ha = [&](DWORD x) { for (int i = 0; i < 112; i++) if (!std::memcmp(f + i, &x, 4)) return true; return false; }; if (!ha(0x258) || !ha(0x264) || !ha(0x26C)) return "campi cambiati";
	originale = (P_PARAM)f; if (!scrivi(tab + 7, (void*)&nostra)) return "memoria protetta"; voce = tab + 7; return nullptr;
}
static void lascia() { bianco = false; if (voce && *voce == (void*)&nostra) scrivi(voce, (void*)originale); voce = nullptr; }
}
