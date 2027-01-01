-- Alimentazione della radio: c'e' finche' il modello di volo ha almeno la batteria (B1BFM_LIVELLO, vedi sorgenti/fm/impianti.h).
local dev = GetSelf()
make_default_activity(1)
local attivo, livello = get_param_handle("B1BFM_ATTIVO"), get_param_handle("B1BFM_LIVELLO")
local function dai() local si = not ((tonumber(attivo:get()) or 0) > .5 and (tonumber(livello:get()) or 0) < 1); dev:DC_Battery_on(si); dev:AC_Generator_1_on(si) end
function post_initialize() dai() end
function update() dai() end
function SetCommand() end
need_to_be_closed = false
