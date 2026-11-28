-- Kennzeichenscanner + Radar, "Person/Fahrzeug vor mir", Dienst-Chat-Weiterleitung

local Flagged = {}
local anprOn = Config.ANPR.autoOn
local alerted = {}
local hudShown = false

local function normPlate(p) return (tostring(p or ''):upper():gsub('%s+', '')) end
local function trimPlate(p) return (tostring(p or ''):gsub('^%s+', ''):gsub('%s+$', '')) end

RegisterNetEvent('ds_polizei:flaggedPlates', function(map) Flagged = map or {} end)

local function scan(veh, forward)
    local dir = forward and 1.0 or -1.0
    local from = GetOffsetFromEntityInWorldCoords(veh, 0.0, dir * 3.0, 0.3)
    local to = GetOffsetFromEntityInWorldCoords(veh, 0.0, dir * Config.ANPR.range, 0.3)
    local ray = StartShapeTestCapsule(from.x, from.y, from.z, to.x, to.y, to.z, 2.2, 10, veh, 7)
    local _, hit, _, _, ent = GetShapeTestResult(ray)
    if hit == 1 and ent ~= 0 and DoesEntityExist(ent) and IsEntityAVehicle(ent) then
        local plate = trimPlate(GetVehicleNumberPlateText(ent))
        local flag = Flagged[normPlate(plate)]
        return { plate = plate, speed = math.floor(GetEntitySpeed(ent) * 3.6 + 0.5), flag = flag and flag.reason or nil }
    end
    return nil
end

local function alert(res)
    local key = normPlate(res.plate)
    if alerted[key] and GetGameTimer() - alerted[key] < Config.ANPR.alertCooldown * 1000 then return end
    alerted[key] = GetGameTimer()
    for _ = 1, 2 do
        PlaySoundFrontend(-1, 'Beep_Red', 'DLC_HEIST_HACKING_SNAKE_SOUNDS', true)
        Wait(180)
    end
    Notify(('KENNZEICHEN-TREFFER: %s\n%s'):format(res.plate, res.flag), 'error', 10000)
    Nui('radioFlash', { text = 'ANPR', sub = res.plate .. ' gesucht', hold = 5000 })
    TriggerServerEvent('ds_polizei:anprHit', res.plate, StreetAt(GetEntityCoords(PlayerPedId())))
end

CreateThread(function()
    if not Config.ANPR.enabled then return end
    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        local active = OnDuty and anprOn and veh ~= 0 and Config.ANPR.vehicleClasses[GetVehicleClass(veh)]
        if active then
            sleep = Config.ANPR.interval
            local front, rear = scan(veh, true), scan(veh, false)
            local own = math.floor(GetEntitySpeed(veh) * 3.6 + 0.5)
            Nui('anpr', { show = true, front = front, rear = rear, own = own })
            hudShown = true
            if front and front.flag then CreateThread(function() alert(front) end) end
            if rear and rear.flag then CreateThread(function() alert(rear) end) end
        elseif hudShown then
            Nui('anpr', { show = false })
            hudShown = false
        end
        Wait(sleep)
    end
end)

RegisterCommand(Config.ANPR.command, function()
    anprOn = not anprOn
    Notify(anprOn and 'Kennzeichenscanner eingeschaltet.' or 'Kennzeichenscanner ausgeschaltet.', 'inform', 2500)
end, false)
if Config.ANPR.key and Config.ANPR.key ~= '' then
    RegisterKeyMapping(Config.ANPR.command, 'Polizei: Kennzeichenscanner an/aus', 'keyboard', Config.ANPR.key)
end

---------------------------------------------------------------------
-- Person / Fahrzeug vor mir
---------------------------------------------------------------------
RegisterNUICallback('nearbyPerson', function(_, cb)
    local me = PlayerPedId()
    local myPos = GetEntityCoords(me)
    local best, bestDist = nil, Config.Nearby.personDistance
    for _, pid in ipairs(GetActivePlayers()) do
        if pid ~= PlayerId() then
            local d = #(GetEntityCoords(GetPlayerPed(pid)) - myPos)
            if d <= bestDist then best, bestDist = pid, d end
        end
    end
    cb(best and { target = GetPlayerServerId(best) } or { none = true })
end)

RegisterNUICallback('nearbyVehicle', function(_, cb)
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 and not Config.ANPR.vehicleClasses[GetVehicleClass(veh)] then
        return cb({ plate = trimPlate(GetVehicleNumberPlateText(veh)) })
    end
    local closest = lib.getClosestVehicle(GetEntityCoords(ped), Config.Nearby.vehicleDistance, false)
    if not closest then return cb({ none = true }) end
    cb({ plate = trimPlate(GetVehicleNumberPlateText(closest)) })
end)

---------------------------------------------------------------------
-- Dienst-Chat
---------------------------------------------------------------------
RegisterNetEvent('ds_polizei:chat', function(msg)
    Nui('chat', msg)
    if not MDTOpen and Config.Chat.notifyWhenClosed and msg.src ~= GetPlayerServerId(PlayerId()) then
        local who = msg.system and 'System' or (msg.callsign or msg.author or '?')
        lib.notify({ title = 'Dienst-Chat', description = ('%s: %s'):format(who, msg.text), type = 'inform', duration = 5000, position = 'top-right' })
    end
end)
