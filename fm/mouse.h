// Mouse per le lavagne sui finestrini e sui notepad (avio/lavagna.lua). DCS non da' agli script della cabina la posizione del mouse: la da' questa funzione.
// La cabina la carica con require "B1B_IBS_FM": non passa dal modello di volo, quindi funziona da ogni posto. Legge solo posizione, tasto sinistro e F2-F12, e solo con la finestra di DCS in primo piano.
// Risultato: niente se DCS non e' davanti; altrimenti x, y (0-1 dall'angolo in alto a sinistra), tasto sinistro premuto, larghezza e altezza in pixel, uno dei tasti F2-F12 premuto (viste esterne: DCS non ne avvisa la cabina).
#pragma once
#include <windows.h>
#include <cstring>
namespace mouse {
struct lua_State; typedef int (*Fun)(lua_State*); typedef void (*Num)(lua_State*, double); typedef void (*Bool)(lua_State*, int); typedef void (*Chiusa)(lua_State*, Fun, int);
static Num num; static Bool logico; static Chiusa chiusa; static HWND fin = nullptr;
static HWND finestra() {
	if (fin && IsWindow(fin)) return fin; fin = nullptr;
	EnumWindows([](HWND h, LPARAM) -> BOOL { DWORD q; GetWindowThreadProcessId(h, &q); char c[32]; if (q == GetCurrentProcessId() && IsWindowVisible(h) && GetClassNameA(h, c, 32) && !std::strcmp(c, "DCS")) { fin = h; return FALSE; } return TRUE; }, 0);
	return fin;
}
static int leggi(lua_State* L) {
	HWND h = finestra(); POINT p; RECT r; if (!h || GetForegroundWindow() != h || !GetCursorPos(&p) || !ScreenToClient(h, &p) || !GetClientRect(h, &r) || r.right < 1 || r.bottom < 1) return 0;
	int tasto = GetSystemMetrics(SM_SWAPBUTTON) ? VK_RBUTTON : VK_LBUTTON;
	num(L, (double)p.x / r.right); num(L, (double)p.y / r.bottom); logico(L, (GetAsyncKeyState(tasto) & 0x8000) != 0); num(L, r.right); num(L, r.bottom);
	bool vista = false; for (int k = VK_F2; k <= VK_F12; ++k) if (GetAsyncKeyState(k) & 0x8000) vista = true; logico(L, vista); return 6;
}
}
extern "C" __declspec(dllexport) int luaopen_B1B_IBS_FM(mouse::lua_State* L) {
	HMODULE m = GetModuleHandleA("lua.dll"); if (!m) return 0;
	mouse::num = (mouse::Num)GetProcAddress(m, "lua_pushnumber"); mouse::logico = (mouse::Bool)GetProcAddress(m, "lua_pushboolean"); mouse::chiusa = (mouse::Chiusa)GetProcAddress(m, "lua_pushcclosure");
	if (!mouse::num || !mouse::logico || !mouse::chiusa) return 0; mouse::chiusa(L, mouse::leggi, 0); return 1;
}
