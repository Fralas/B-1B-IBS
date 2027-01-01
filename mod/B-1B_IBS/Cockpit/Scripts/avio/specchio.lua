-- Specchio dello stato: trasforma una tabella dell'avionica in testo e la ricostruisce in un'altra cabina. Solo numeri, scritte, si'/no e tabelle; le funzioni restano quelle della cabina.
-- Una tabella presente due volte viene scritta una volta sola e poi richiamata (@), cosi' "il bersaglio e' il waypoint 3" resta vero anche di la'.
local M = { MAX = 6000, FONDO = 10 }
local function esc(s) return (s:gsub("[^%w_%-%.]", function(c) return ("%%%02X"):format(c:byte()) end)) end
local function unesc(s) return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)) end
local function num(v) if v % 1 == 0 and math.abs(v) < 1e9 then return ("%d"):format(v) end; return ("%.9g"):format(v) end
local function val(v)                           -- valore semplice -> testo, nil se non si trasmette
	local t = type(v); if t == "number" then if v ~= v or v == math.huge or v == -math.huge then return end; return "n" .. num(v) elseif t == "string" then return "s" .. esc(v) elseif t == "boolean" then return v and "t" or "f" end
end
local function chiave(k) local t = type(k); if t == "number" then return "#" .. num(k) elseif t == "string" then return esc(k) end end
local function leggi_chiave(s) if s:sub(1, 1) == "#" then return tonumber(s:sub(2)) end; return unesc(s) end
-- fissi: tabelle che il codice tiene per se' (chiuse nelle funzioni). Si aggiornano sul posto; tutte le altre, se diverse, si sostituiscono intere, per non cambiare di nascosto un punto usato anche altrove
function M.fissi(t, f, giu) f = f or setmetatable({}, { __mode = "k" }); giu = giu or 0; if f[t] or giu > M.FONDO then return f end; f[t] = true; for _, v in pairs(t) do if type(v) == "table" then M.fissi(v, f, giu + 1) end end; return f end
-- fuori = nomi da non trasmettere; altrove = { [tabella] = richiamo } di altre radici
function M.scrivi(t, fuori, altrove)
	local r, visti, n = {}, {}, 0
	local function giu(x, via, f)
		visti[x] = via; local kk = {}; for k in pairs(x) do if not (type(k) == "string" and fuori[k]) then local c = chiave(k); if c then kk[#kk + 1] = { c, k } end end end; table.sort(kk, function(a, b) return a[1] < b[1] end)
		for _, q in ipairs(kk) do local v = x[q[2]]; local p = via == "" and q[1] or via .. "/" .. q[1]
			if type(v) == "table" then local a = visti[v]; local b = not a and altrove and altrove[v]; if a then r[#r + 1] = p .. "=@" .. a elseif b then r[#r + 1] = p .. "=&" .. b elseif f < M.FONDO then r[#r + 1] = p .. "={"; giu(v, p, f + 1) end
			else local w = val(v); if w then r[#r + 1] = p .. "=" .. w end end; n = n + 1; if n > M.MAX then error "stato troppo grande" end end
	end
	giu(t, "", 0); return table.concat(r, ";")
end
function M.indice(t, fuori, nome) local r = {}; local function giu(x, via, f) if r[x] or f > M.FONDO then return end; r[x] = nome .. "/" .. via; for k, v in pairs(x) do if type(v) == "table" and not (type(k) == "string" and fuori[k]) then local c = chiave(k); if c then giu(v, via == "" and c or via .. "/" .. c, f + 1) end end end end; giu(t, "", 0); return r end
local function trova(t, via) for k in via:gmatch "[^/]+" do if type(t) ~= "table" then return end; t = t[leggi_chiave(k)] end; return type(t) == "table" and t or nil end
-- applica il testo alla tabella; radici(nome) -> tabella per i richiami &. Restituisce vero se qualcosa e' cambiato
function M.applica(t, testo, fuori, fissi, radici)
	local albero, n = { k = {}, v = {} }, 0; local per_via = { [""] = albero }
	for via, x in testo:gmatch "([^=;]+)=([^;]*)" do
		n = n + 1; if n > M.MAX then return false end; local padre, c = via:match "^(.*)/([^/]+)$"; if not padre then padre, c = "", via end; local p = per_via[padre]; local k = leggi_chiave(c)
		if p and k ~= nil then local a = x:sub(1, 1); local b = x:sub(2)
			if a == "{" then local f = { k = {}, v = {} }; per_via[via] = f; p.v[k] = f elseif a == "@" then p.v[k] = { rif = b } elseif a == "&" then p.v[k] = { altro = b }
			elseif a == "n" then local z = tonumber(b); if z and z == z and math.abs(z) < 1e15 then p.v[k] = z end elseif a == "s" then p.v[k] = unesc(b) elseif a == "t" then p.v[k] = true elseif a == "f" then p.v[k] = false end end
	end
	local cambiato, usate, rimandi = false, {}, {}
	local function tenuta(k, v) return type(k) == "string" and fuori[k] or type(v) == "function" or type(v) == "userdata" or type(k) ~= "string" and type(k) ~= "number" end
	local function uguale(x, nodo)               -- stessa sostanza: valori semplici e sottotabelle
		if usate[x] then return false end
		for k, v in pairs(nodo.v) do local w = x[k]; if type(v) == "table" then if v.rif or v.altro then if type(w) ~= "table" then return false end elseif type(w) ~= "table" or not uguale(w, v) then return false end elseif type(w) == "table" or val(w) ~= val(v) then return false end end
		for k, v in pairs(x) do if nodo.v[k] == nil and not tenuta(k, v) then return false end end; return true
	end
	local function versa(x, nodo)
		usate[x] = true; nodo.t = x
		for k, v in pairs(x) do if nodo.v[k] == nil and not tenuta(k, v) then x[k] = nil; cambiato = true end end
		for k, v in pairs(nodo.v) do if not (type(k) == "string" and fuori[k]) then local w = x[k]
			if type(w) == "function" then                      -- mai al posto di una funzione
			elseif type(v) ~= "table" then if type(w) == "table" or val(w) ~= val(v) then x[k] = v; cambiato = true end
			elseif v.rif or v.altro then rimandi[#rimandi + 1] = { x, k, v }
			elseif type(w) == "table" and not usate[w] and (fissi[w] or uguale(w, v)) then versa(w, v)
			else local nuovo = {}; x[k] = nuovo; cambiato = true; versa(nuovo, v) end end end
	end
	versa(t, albero)
	for _, q in ipairs(rimandi) do local x, k, v = q[1], q[2], q[3]; local w; if v.rif then local nd = per_via[v.rif]; w = nd and nd.t else local nome, via = v.altro:match "^([^/]+)/(.*)$"; local rad = nome and radici and radici(nome); w = rad and trova(rad, via) end; if x[k] ~= w then x[k] = w; cambiato = true end end
	return cambiato
end
return M
