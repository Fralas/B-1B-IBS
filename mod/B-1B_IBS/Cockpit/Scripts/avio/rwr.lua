-- Ricevitore radar generico di DCS (avSimpleRWR): da' direzione e stato dei radar che ci illuminano, non la distanza. Fonte dell'overlay RWR del TSD.
local dev = GetSelf()
make_default_activity(.1)
MaxThreats, EmitterLiveTime, EmitterSoundTime, LaunchSoundDelay = 16, 7, 0, 0
RWR_detection_coeff, DefaultType = .85, 100
acquisition_sounds, lock_sounds = {}, {}      -- nessun suono: quelli veri del B-1B non sono documentati
eyes = {}
for i, a in ipairs { 45, 135, -135, -45 } do eyes[i] = { position = { x = 0, y = 0, z = 0 }, orientation = { azimuth = math.rad(a), elevation = 0 }, field_of_view = math.rad(120) } end
function post_initialize() pcall(function() dev:set_power(true) end) end
function update() end
function SetCommand() end
need_to_be_closed = false
