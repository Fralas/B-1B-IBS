// SCRITTO DA blender/esterno_terra.py: non cambiarlo a mano. Tempi e misure uguali al modello 3D della squadra di terra.
#pragma once
namespace terra {
enum { ARG = 500, ARG_Z = 500, ARG_BECC = 501, ARG_ROLL = 502, ARG_VIS_G = 503, ARG_T_G = 504, ARG_IDLE_G = 505, ARG_VIS_A = 506, ARG_T_A = 507, ARG_IDLE_A = 508, ARG_AG_G = 509, ARG_AG_A = 510, ARG_AG_B = 511, ARG_FINE = 512 };
constexpr double Y0 = 6.0, Z0 = -3.753365, BECC0 = 1.280855, ESC_Z = 0.5, ESC_G = 4.0, ESC_AG = 0.25, CORSA0 = 0.6;
constexpr double MUSO[3] = { 15.99, -3.77, 0.4 }, PRINC[3] = { -1.9, -4.2, 0.45 }, CARREG = 2.01;
constexpr double DUR_G = 66.0, DUR_A = 72.0, IDLE = 14.0;      // un giro intero: meta' collega, meta' scollega
constexpr double ACCESO_G = 28.70, SPENTO_G = 35.60, ACCESO_A = 30.63, SPENTO_A = 38.60;
constexpr double AG_G[4] = { 12.60, 14.60, 42.40, 44.20 }, AG_A[4] = { 18.90, 20.50, 47.70, 49.00 }, AG_B[4] = { 13.70, 15.30, 52.90, 54.20 };      // innesto da .. a, sfilo da .. a
constexpr double PRESA_G[3] = { -3.6000, -3.0500, -2.2256 }, PRESA_A[3] = { -0.8000, 12.7500, -0.7800 }, PRESA_B[3] = { -0.8000, 15.3600, -0.6779 };
}
