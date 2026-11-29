-- Fahrzeugortung (Client): Ergebnis auf der Karte zeigen, kurz verfolgen, Sender aus-/einbauen

local G = Config.GPS
if not G or not G.enabled then return end

local track = nil   -- { plate, blip, session }

local function clearTrack()
    if track and track.blip and DoesBlipExist(track.blip) then RemoveBlip(track.blip) end
    track = nil
end

local function placeBlip(r)
    if not track then return end
    if track.blip and DoesBlipExist(track.blip) then
        SetBlipCoords(track.blip, r.x + 0.0, r.y + 0.0, r.z + 0.0)
    else
        local b = AddBlipForCoord(r.x + 0.0, r.y + 0.0, r.z + 0.0)
        SetBlipSprite(b, 225)
        SetBlipColour(b, 1)
        SetBlipScale(b, 1.0)
        SetBlipFlashes(b, true)
        SetBlipAsShortRange(b, false)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName('GPS-Ortung ' .. track.plate)
        EndTextCommandSetBlipName(b)
        track.blip = b
    end
end

-- Aus dem MDT: Fahrzeug wurde geortet
RegisterNUICallback('gpsShow', function(r, cb)
    cb({ street = StreetAt(vector3(r.x + 0.0, r.y + 0.0, r.z + 0.0)) })
    clearTrack()
    local session = {}
    track = { plate = r.plate, session = session }
    placeBlip(r)
    SetNewWaypoint(r.x + 0.0, r.y + 0.0)
    local follow = tonumber(r.follow) or 0
    if follow <= 0 then
        SetTimeout(60000, function() if track and track.session == session then clearTrack() end end)
        return
    end
    Notify(('GPS-Ortung %s: Fahrzeug wird %d Sekunden verfolgt.'):format(r.plate, follow), 'inform', 5000)
    CreateThread(function()
        local endAt = GetGameTimer() + follow * 1000
        while track and track.session == session and GetGameTimer() < endAt do
            Wait(G.followInterval or 5000)
            if not (track and track.session == session) then return end
            local res = lib.callback.await('ds_polizei:action', false, 'gpsLocate', { plate = r.plate, follow = true })
            local d = res and res.ok and res.data
            if not d or not d.found then
                Notify(('GPS-Ortung %s: %s'):format(r.plate, d and d.reason or 'Signal verloren.'), 'error', 6000)
                if track and track.blip then SetBlipFlashes(track.blip, false) SetBlipColour(track.blip, 40) end
                break
            end
            placeBlip(d)
        end
        Wait(30000)
        if track and track.session == session then clearTrack() end
    end)
end)

RegisterCommand('gpsende', function() clearTrack() Notify('GPS-Ortung beendet.', 'inform') end, false)

---------------------------------------------------------------------
-- Sender aus- und einbauen
---------------------------------------------------------------------
local busy = false

local function closestVehicle()
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return nil, 'Steig zuerst aus.' end
    local veh = lib.getClosestVehicle(GetEntityCoords(ped), 3.0, false)
    if not veh then return nil, 'Kein Fahrzeug in der Nähe.' end
    return veh
end

local function work(label, duration)
    return lib.progressBar({
        duration = duration, label = label, useWhileDead = false, canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'mini@repair', clip = 'fixing_a_ped' },
    })
end

local function removeSender()
    if busy then return end
    local veh, err = closestVehicle()
    if not veh then return Notify(err, 'error') end
    local netId = NetworkGetNetworkIdFromEntity(veh)
    local info = lib.callback.await('ds_polizei:gpsCheck', false, netId)
    if not info then return Notify('Kein Fahrzeug in der Nähe.', 'error') end
    if info.state ~= 'aktiv' then return Notify('In diesem Fahrzeug findest du keinen GPS-Sender.', 'error') end
    if not info.hasTool then return Notify('Dafür brauchst du Werkzeug.', 'error') end
    busy = true
    local done = work('GPS-Sender ausbauen …', G.removeTime or 25000)
    busy = false
    if not done then return Notify('Abgebrochen.', 'inform') end
    local ok, res = lib.callback.await('ds_polizei:gpsRemove', false, netId)
    Notify(ok and ('GPS-Sender aus %s ausgebaut – das Fahrzeug sendet kein Signal mehr.'):format(res) or res, ok and 'success' or 'error', 6000)
end

local function installSender()
    if busy then return end
    local veh, err = closestVehicle()
    if not veh then return Notify(err, 'error') end
    local netId = NetworkGetNetworkIdFromEntity(veh)
    local info = lib.callback.await('ds_polizei:gpsCheck', false, netId)
    if not info then return Notify('Kein Fahrzeug in der Nähe.', 'error') end
    if info.state == 'aktiv' then return Notify('Dieses Fahrzeug hat bereits einen GPS-Sender.', 'error') end
    if info.state == 'keiner' then return Notify('Das Fahrzeug ist nicht zugelassen – kein Sender möglich.', 'error') end
    busy = true
    local done = work('GPS-Sender einbauen …', G.installTime or 15000)
    busy = false
    if not done then return Notify('Abgebrochen.', 'inform') end
    local ok, res = lib.callback.await('ds_polizei:gpsInstall', false, netId)
    Notify(ok and ('GPS-Sender in %s eingebaut – das Fahrzeug ist wieder ortbar.'):format(res) or res, ok and 'success' or 'error', 6000)
end

if G.removeCommand and G.removeCommand ~= '' then
    RegisterCommand(G.removeCommand, removeSender, false)
end
exports('useGpsSender', function() installSender() end)
