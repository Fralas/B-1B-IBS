-- PROVA: misure della telecamera fissa, usate dalla telecamera, dalla pagina TGT POD e dai calcoli. Metri e radianti, assi del modello (x avanti, y alto, z destra)
local P = dofile((AVIO_CARTELLA or LockOn_Options and LockOn_Options.script_path .. "avio/") .. "stive.lua").POD.testa
return { SCHERMO = 0, POS = { P.x + .6, P.y - .45, P.z }, EL = math.rad(-12), CAMPO = math.rad(40), ASP = 1.5 }      -- campo in orizzontale; 1,5 = proporzione della ripresa di DCS
