-- Icone delle armi per la pagina SMS: texture scr_armi (muso in alto) e scr_armi_l (muso a sinistra), fatte da strumenti/armi_tex.py che legge l'ordine da qui. Un'arma nuova va aggiunta in tutti e due i file.
local S = {}
S.NOMI = { "MK-82", "MK-82AIR", "GBU-38", "GBU-54", "CBU-87", "CBU-97", "CBU-103", "CBU-105", "MK-84", "MK-84AIR", "GBU-31", "GBU-31V3", "AGM-154A", "AGM-154C" }
S.N = {}; for i, s in ipairs(S.NOMI) do S.N[s] = i end
S.PIENA = .94      -- parte della cella occupata dall'arma in lunghezza
-- angoli nella texture, nell'ordine di figura() (alto sinistra, alto destra, basso destra, basso sinistra). vuota = arma sganciata
function S.uv(n, vuota, coricata)
	local c, r = (n - 1) % 8, math.floor((n - 1) / 8) + (vuota and 2 or 0); local a, b, x, y = c / 8, (c + 1) / 8, r / 4, (r + 1) / 4
	if coricata then a, b, x, y = r / 4, (r + 1) / 4, 1 - (c + 1) / 8, 1 - c / 8 end      -- foglio girato di un quarto di giro
	return { { a, x }, { b, x }, { b, y }, { a, y } }
end
return S
