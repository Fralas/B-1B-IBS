-- Accordo fra i posti: ogni valore condiviso porta una versione e il posto che l'ha cambiato. Vince la versione piu' alta; a pari versione il posto piu' basso, cosi' due cabine che cambiano la stessa cosa insieme finiscono uguali.
-- Solo stato e testo: il trasporto (file scritto e letto dalla cabina, rete a carico di chi lo installa) sta in apparati.lua. Senza trasporto ogni cabina funziona da sola.
local A = { SIGLA = "B1R1" }
-- valide = { nome = funzione(testo) -> valore o nil }: cio' che arriva da fuori si controlla sempre
function A.nuovo(valide)
	local s = { val = {}, ver = {}, chi = {}, max = 0 }
	function s.semina(n, x) s.val[n] = x end      -- valore di partenza: versione 0, cede a qualsiasi altro
	function s.metti(n, x, posto)                 -- cambiato qui
		if s.val[n] == x then return false end; s.max = s.max + 1; s.val[n], s.ver[n], s.chi[n] = x, s.max, posto or 0; return true
	end
	function s.unisci(n, ver, chi, x)             -- arrivato da un altro posto; vero se il valore cambia
		local v0, c0 = s.ver[n] or 0, s.chi[n] or 9; if ver > s.max then s.max = ver end
		if ver < v0 or ver == v0 and chi >= c0 then return false end
		s.ver[n], s.chi[n] = ver, chi; if s.val[n] == x then return false end; s.val[n] = x; return true
	end
	function s.testo()                            -- istantanea completa: chi entra tardi riceve tutto, chi la rilegge non cambia nulla
		local r = {}; for n, x in pairs(s.val) do if (s.ver[n] or 0) > 0 then r[#r + 1] = ("%s=%d.%d.%s"):format(n, s.ver[n], s.chi[n], tostring(x)) end end
		table.sort(r); return A.SIGLA .. ";" .. table.concat(r, ";")
	end
	function s.leggi(t)                           -- restituisce { nome = valore } di cio' che e' cambiato
		local r = {}; if type(t) ~= "string" or t:sub(1, #A.SIGLA + 1) ~= A.SIGLA .. ";" or #t > 4000 then return r end
		for n, ver, chi, x in t:gmatch "([%w_]+)=(%d+)%.(%d)%.([^;]*)" do
			ver, chi = tonumber(ver), tonumber(chi); local f = valide[n]; if f and ver > 0 and ver < 1e6 and chi < 4 then x = f(x); if x ~= nil and s.unisci(n, ver, chi, x) then r[n] = x end end
		end; return r
	end
	return s
end
return A
