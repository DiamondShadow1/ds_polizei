-- Leitstelle (Client): Notruf 110, Alarmierungen, Einsatz-Blips, Kollegen-Blips

local myServerId = GetPlayerServerId(PlayerId())

---------------------------------------------------------------------
-- Notruf 110 (alle Spieler)
---------------------------------------------------------------------
RegisterCommand(Config.Dispatch.emergencyCommand, function(_, args)
    local text = table.concat(args, ' ')
    if text == '' then
        local input = lib.inputDialog('Notruf ' .. Config.Dispatch.emergencyCommand, {
            { type = 'textarea', label = 'Was ist passiert?', required = true, min = 3, max = 300 },
        })
        if not input then return end
        text = input[1]
    end
    TriggerServerEvent('ds_polizei:emergencyCall', text, StreetAt(GetEntityCoords(PlayerPedId())))
end, false)
TriggerEvent('chat:addSuggestion', '/' .. Config.Dispatch.emergencyCommand, 'Polizei-Notruf wählen', { { name = 'Text', help = 'Was ist passiert?' } })

-- Straßenname für einen Punkt (Sky-Phone-Notruf: ungefährer Bereich)
lib.callback.register('ds_polizei:streetAt', function(c)
    if type(c) ~= 'table' or not tonumber(c.x) then return nil end
    return StreetAt(vector3(c.x + 0.0, c.y + 0.0, (c.z or 0) + 0.0))
end)

---------------------------------------------------------------------
-- Einsatz-Blips
---------------------------------------------------------------------
local function tempCallBlip(call, sprite, color)
    if not call.coords then return end
    local c = call.coords
    local blip = AddBlipForCoord(c.x, c.y, c.z)
    SetBlipSprite(blip, sprite or 161)
    SetBlipColour(blip, color or (call.priority == 1 and 1 or 47))
    SetBlipScale(blip, 1.1)
    SetBlipFlashes(blip, true)
    SetBlipAsShortRange(blip, false)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(('#%d %s'):format(call.id or 0, call.title or 'Einsatz'))
    EndTextCommandSetBlipName(blip)
    local area
    if call.area then   -- ungefährer Bereich statt genauem Punkt
        area = AddBlipForRadius(c.x + 0.0, c.y + 0.0, c.z + 0.0, call.area + 0.0)
        SetBlipColour(area, call.priority == 1 and 1 or 47)
        SetBlipAlpha(area, 90)
    end
    SetTimeout(Config.Dispatch.callBlipTime * 1000, function()
        if DoesBlipExist(blip) then RemoveBlip(blip) end
        if area and DoesBlipExist(area) then RemoveBlip(area) end
    end)
end

RegisterNetEvent('ds_polizei:newCall', function(call)
    if not OnDuty then return end
    Nui('newCall', call)
    PlaySoundFrontend(-1, call.priority == 1 and 'TIMER_STOP' or 'Event_Message_Purple', call.priority == 1 and 'HUD_MINI_GAME_SOUNDSET' or 'GTAO_FM_Events_Soundset', true)
    Nui('radioFlash', { text = ('E#%d'):format(call.id), sub = call.title, hold = 5000 })
    Notify(('Einsatz #%d – %s\n%s'):format(call.id, call.title, call.street or ''), call.priority == 1 and 'error' or 'warning', 9000)
    tempCallBlip(call)
end)

RegisterNetEvent('ds_polizei:assigned', function(call)
    PlaySoundFrontend(-1, 'CONFIRM_BEEP', 'HUD_MINI_GAME_SOUNDSET', true)
    Notify(('Alarmierung: Einsatz #%d – %s'):format(call.id, call.title), 'warning', 9000)
    Nui('radioFlash', { text = 'ALARM', sub = ('#%d %s'):format(call.id, call.title), hold = 7000 })
    if Config.Dispatch.autoWaypointOnAssign and call.coords then
        SetNewWaypoint(call.coords.x + 0.0, call.coords.y + 0.0)
    end
end)

RegisterNetEvent('ds_polizei:officerEmergency', function(callsign, coords)
    if not OnDuty then return end
    for _ = 1, 3 do
        PlaySoundFrontend(-1, 'Beep_Red', 'DLC_HEIST_HACKING_SNAKE_SOUNDS', true)
        Wait(250)
    end
    Notify(('NOTRUF BEAMTER: %s braucht sofort Unterstützung!'):format(callsign), 'error', 12000)
end)

-- Eigener Status/Rufname aus dem Leitstellen-Snapshot
RegisterNetEvent('ds_polizei:dispatch', function(snapshot)
    for _, u in ipairs(snapshot.units or {}) do
        if u.src == myServerId then
            local changed = Radio.status ~= u.status or Radio.callsign ~= u.callsign
            Radio.status, Radio.callsign = u.status, u.callsign
            if changed then RadioPushState() end
            break
        end
    end
end)

---------------------------------------------------------------------
-- Live-Positionen: an die Live-Map + Kollegen-Blips
---------------------------------------------------------------------
local unitBlips = {}
local STATUS_BLIP = { [0] = 1, [1] = 2, [2] = 2, [3] = 5, [4] = 17, [5] = 3, [6] = 40, [7] = 27, [8] = 27, [9] = 3 }

local function clearBlips()
    for src, b in pairs(unitBlips) do
        if DoesBlipExist(b) then RemoveBlip(b) end
        unitBlips[src] = nil
    end
end

RegisterNetEvent('ds_polizei:positions', function(list)
    Nui('positions', list)
    if not Config.LiveMap.blips or not OnDuty then return clearBlips() end

    local seen = {}
    for _, u in ipairs(list) do
        if u.src ~= myServerId then
            seen[u.src] = true
            local b = unitBlips[u.src]
            if not b or not DoesBlipExist(b) then
                b = AddBlipForCoord(u.x, u.y, 0.0)
                SetBlipSprite(b, Config.LiveMap.blipSprite)
                SetBlipScale(b, Config.LiveMap.blipScale)
                SetBlipCategory(b, 7)
                SetBlipAsShortRange(b, false)
                unitBlips[u.src] = b
            end
            SetBlipCoords(b, u.x, u.y, 0.0)
            SetBlipRotation(b, math.floor(u.h or 0))
            ShowHeadingIndicatorOnBlip(b, true)
            SetBlipColour(b, STATUS_BLIP[u.status] or 3)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName(('%s (%s)'):format(u.callsign or '?', Config.FMS[u.status] and Config.FMS[u.status].short or u.status))
            EndTextCommandSetBlipName(b)
        end
    end
    for src, b in pairs(unitBlips) do
        if not seen[src] then
            if DoesBlipExist(b) then RemoveBlip(b) end
            unitBlips[src] = nil
        end
    end
end)

AddEventHandler('ds_polizei:client:duty', function(state) if not state then clearBlips() end end)
