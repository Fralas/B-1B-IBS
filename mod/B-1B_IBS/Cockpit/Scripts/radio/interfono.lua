-- Interfono fra i posti: la voce e il tasto PTT sono quelli di DCS (stanza Intercom della chat vocale). GUI dichiarato come negli aerei di DCS leggibili
local gettext = require("i_18n"); local _ = gettext.translate
GUI = { interphone = { interphone = true, displayName = _("Intercom") } }
local dev = GetSelf()
function post_initialize() end
function SetCommand() end
need_to_be_closed = false
