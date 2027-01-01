-- Advanced Targeting Pod (Sniper, AN/AAQ-33) sul pilone del B-1B. Nostro e' solo il pilone (B1B_IBS_ATP.edm); il pod e' quello gia' presente in DCS, chiamato per nome: nessun file copiato.
-- Campi come il carico {AN_AAQ_33} di DCS, che ha anche i due sensori ottici.
local POD_GIU = -0.17      -- metri: attacco del pod rispetto all'attacco del pilone. STIMA (asse del pod 60 cm piu' sotto): da ritoccare guardando il gioco
-- Tipo { 4, 5, 32 } (contenitore) e payload_CLSID, come i pod con supporto dell'F-14 di DCS. Con { 4, 15, 44 } (pod semplice) DCS non disegna ne' pilone ne' pod (provato il 01/01/2027).
declare_loadout {
	category = CAT_PODS, CLSID = "{B1B_IBS_ATP}", attribute = { 4, 5, 32, WSTYPE_PLACEHOLDER }, Count = 1, Weight = 603, Cx_pil = 0.0012,      -- kg: 202 pod + 401 pilone e rastrelliera (884 lb); resistenza stimata
	Picture = "AN_AAQ_33.png", displayName = _("AN/AAQ-33 ATP con pilone (B-1B IBS)"),
	shape_table_data = { { file = "B1B_IBS_ATP", life = 1, fire = { 0, 1 }, username = "B1B_IBS_ATP", index = WSTYPE_PLACEHOLDER } },
	Elements = { { ShapeName = "B1B_IBS_ATP", IsAdapter = true }, { payload_CLSID = "{AN_AAQ_33}", Position = { 0, POD_GIU, 0 } } },
	Sensors = { OPTIC = { "Sniper XR FLIR", "Sniper XR CCD TV" } },
}
