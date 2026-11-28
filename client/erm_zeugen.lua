-- Ermittlung (Client): Aussehen erfassen, Zeugen darstellen & befragen, Phantombild

local CFG = Config.Ermittlung.Zeugen
local PB = Config.Ermittlung.Phantombild

---------------------------------------------------------------------
-- Fahrzeugfarbe als Wort
---------------------------------------------------------------------
local INDEX_COLORS = {
    { 0, 2, 'schwarz' }, { 3, 9, 'silber' }, { 10, 11, 'grau' }, { 12, 12, 'schwarz' }, { 13, 14, 'grau' }, { 15, 16, 'schwarz' },
    { 17, 20, 'silber' }, { 21, 22, 'schwarz' }, { 23, 26, 'silber' }, { 27, 35, 'rot' }, { 36, 36, 'orange' }, { 37, 37, 'gold' },
    { 38, 38, 'orange' }, { 39, 40, 'rot' }, { 41, 41, 'orange' }, { 42, 42, 'gelb' }, { 43, 48, 'rot' }, { 49, 60, 'grün' },
    { 61, 87, 'blau' }, { 88, 89, 'gelb' }, { 90, 90, 'braun' }, { 91, 91, 'gelb' }, { 92, 92, 'grün' }, { 93, 95, 'beige' },
    { 96, 104, 'braun' }, { 105, 107, 'beige' }, { 108, 110, 'braun' }, { 111, 113, 'weiß' }, { 114, 116, 'braun' },
    { 117, 120, 'silber' }, { 121, 122, 'weiß' }, { 123, 124, 'orange' }, { 125, 125, 'grün' }, { 126, 126, 'gelb' },
    { 127, 127, 'blau' }, { 128, 128, 'grün' }, { 129, 129, 'braun' }, { 130, 130, 'orange' }, { 131, 132, 'weiß' },
    { 133, 133, 'grün' }, { 134, 134, 'weiß' }, { 135, 137, 'pink' }, { 138, 138, 'orange' }, { 139, 139, 'grün' },
    { 140, 141, 'blau' }, { 142, 142, 'lila' }, { 143, 143, 'rot' }, { 144, 144, 'grün' }, { 145, 145, 'lila' },
    { 146, 146, 'blau' }, { 147, 147, 'schwarz' }, { 148, 149, 'lila' }, { 150, 150, 'rot' }, { 151, 152, 'grün' },
    { 153, 154, 'beige' }, { 155, 155, 'grün' }, { 156, 156, 'silber' }, { 157, 157, 'blau' }, { 158, 159, 'gold' },
}

local function rgbWord(r, g, b)
    local max, min = math.max(r, g, b), math.min(r, g, b)
    local l = (max + min) / 510
    local s = max == min and 0 or (max - min) / (255 - math.abs(max + min - 255))
    if l < 0.16 then return 'schwarz' end
    if s < 0.18 then return l > 0.8 and 'weiß' or l > 0.55 and 'silber' or 'grau' end
    local h
    if max == r then h = ((g - b) / (max - min)) % 6
    elseif max == g then h = (b - r) / (max - min) + 2
    else h = (r - g) / (max - min) + 4 end
    h = h * 60
    if h < 15 or h >= 340 then return 'rot' end
    if h < 40 then return l < 0.35 and 'braun' or 'orange' end
    if h < 65 then return l < 0.35 and 'braun' or 'gelb' end
    if h < 165 then return 'grün' end
    if h < 255 then return 'blau' end
    if h < 300 then return 'lila' end
    return 'pink'
end

function ErmVehicleColor(veh)
    if GetIsVehiclePrimaryColourCustom(veh) then
        local r, g, b = GetVehicleCustomPrimaryColour(veh)
        return rgbWord(r, g, b)
    end
    local idx = GetVehicleColours(veh)
    for _, e in ipairs(INDEX_COLORS) do
        if idx >= e[1] and idx <= e[2] then return e[3] end
    end
    return 'dunkel'
end

local function vehLabel(model)
    local name = GetDisplayNameFromVehicleModel(model)
    local label = GetLabelText(name)
    if not label or label == 'NULL' then label = name end
    return label
end

local function trim(s) return (tostring(s or ''):gsub('^%s+', ''):gsub('%s+$', '')) end

---------------------------------------------------------------------
-- Aussehen erfassen (wird bei einer Tat als Täterbeschreibung genutzt)
---------------------------------------------------------------------
local MALE, FEMALE = GetHashKey('mp_m_freemode_01'), GetHashKey('mp_f_freemode_01')

local function snapshot()
    local ped = PlayerPedId()
    local model = GetEntityModel(ped)
    local s = { fm = model == MALE and 'm' or model == FEMALE and 'f' or nil, hour = GetClockHours() }
    if s.fm then
        s.c, s.p = {}, {}
        for _, id in ipairs({ 1, 2, 3, 4, 6, 8, 11 }) do
            s.c[tostring(id)] = { GetPedDrawableVariation(ped, id), GetPedTextureVariation(ped, id) }
        end
        for _, id in ipairs({ 0, 1 }) do
            s.p[tostring(id)] = { GetPedPropIndex(ped, id), GetPedPropTextureIndex(ped, id) }
        end
        s.hair = { GetPedHairColor(ped), GetPedHairHighlightColor(ped) }
    end
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 then
        s.veh = { label = vehLabel(GetEntityModel(veh)), color = ErmVehicleColor(veh), plate = trim(GetVehicleNumberPlateText(veh)) }
    end
    return s
end

CreateThread(function()
    if not CFG.enabled then return end
    local last = ''
    while true do
        Wait(4000)
        local s = snapshot()
        local hourless = json.encode({ s.c, s.p, s.hair, s.veh, s.fm })
        if hourless ~= last then
            last = hourless
            TriggerServerEvent('ds_erm:look', s)
        end
    end
end)

lib.callback.register('ds_erm:locate', function()
    local s = snapshot()
    return { street = StreetAt(GetEntityCoords(PlayerPedId())), veh = s.veh }
end)

---------------------------------------------------------------------
-- Zeugen darstellen
---------------------------------------------------------------------
local Witnesses = {}   -- [id] = Daten vom Server
local Peds = {}        -- [id] = { ped, blip }
local placing = {}

local function removePed(id)
    local p = Peds[id]
    if not p then return end
    if p.blip and DoesBlipExist(p.blip) then RemoveBlip(p.blip) end
    if DoesEntityExist(p.ped) then
        if p.walkAway then
            TaskWanderStandard(p.ped, 10.0, 10)
            local ped = p.ped
            SetTimeout(20000, function() if DoesEntityExist(ped) then DeleteEntity(ped) end end)
        else
            DeleteEntity(p.ped)
        end
    end
    Peds[id] = nil
end

RegisterNetEvent('ds_erm:witnesses', function(list)
    local seen = {}
    for _, w in ipairs(list or {}) do
        seen[w.id] = true
        local old = Witnesses[w.id]
        Witnesses[w.id] = w
        if w.questioned and Peds[w.id] and not Peds[w.id].walkAway then
            Peds[w.id].walkAway = true
            SetTimeout(4000, function() removePed(w.id) end)
        elseif old and old.coords == nil and w.coords and Peds[w.id] then
            removePed(w.id)
        end
    end
    for id in pairs(Witnesses) do
        if not seen[id] then
            Witnesses[id] = nil
            if Peds[id] then Peds[id].walkAway = true removePed(id) end
        end
    end
end)

CreateThread(function()
    Wait(3000)
    TriggerServerEvent('ds_erm:requestWitnesses')
end)

local function findSpot(center, dist)
    for _ = 1, 8 do
        local a = math.random() * math.pi * 2
        local x, y = center.x + math.cos(a) * dist, center.y + math.sin(a) * dist
        local ok, safe = GetSafeCoordForPed(x, y, center.z + 1.0, true, 16)
        if ok and #(safe - vector3(center.x, center.y, center.z)) < 85.0 then
            return safe, math.deg(math.atan(center.y - safe.y, center.x - safe.x)) - 90.0
        end
    end
    local found, z = GetGroundZFor_3dCoord(center.x + 4.0, center.y + 4.0, center.z + 2.0, false)
    return vector3(center.x + 4.0, center.y + 4.0, found and z or center.z), 0.0
end

CreateThread(function()
    if not CFG.enabled then return end
    while true do
        local pos = GetEntityCoords(PlayerPedId())
        for id, w in pairs(Witnesses) do
            -- Platzieren: erster Beamter in der Nähe sucht passende Stellen
            if not w.coords and OnDuty and w.crimeCoords and not placing[id] then
                local c = w.crimeCoords
                if #(pos - vector3(c.x, c.y, c.z)) < CFG.placeRadius then
                    placing[id] = true
                    local spot, h = findSpot(c, math.min(w.dist, 45.0))
                    TriggerServerEvent('ds_erm:place', id, { x = spot.x, y = spot.y, z = spot.z, h = h })
                end
            end
            -- Darstellen
            if w.coords and not w.questioned then
                local wp = vector3(w.coords.x, w.coords.y, w.coords.z)
                local d = #(pos - wp)
                if d < 120.0 and not Peds[id] then
                    local model = lib.requestModel(w.model, 5000)
                    local ped = CreatePed(4, model, wp.x, wp.y, wp.z, w.coords.h or 0.0, false, true)
                    SetModelAsNoLongerNeeded(model)
                    SetEntityAsMissionEntity(ped, true, true)
                    SetBlockingOfNonTemporaryEvents(ped, true)
                    SetEntityInvincible(ped, true)
                    SetPedCanRagdoll(ped, false)
                    SetPedFleeAttributes(ped, 0, false)
                    TaskStartScenarioInPlace(ped, w.scenario, 0, true)
                    local p = { ped = ped }
                    if CFG.blip and OnDuty then
                        p.blip = AddBlipForEntity(ped)
                        SetBlipSprite(p.blip, 480)
                        SetBlipColour(p.blip, 5)
                        SetBlipScale(p.blip, 0.7)
                        BeginTextCommandSetBlipName('STRING')
                        AddTextComponentSubstringPlayerName('Zeuge')
                        EndTextCommandSetBlipName(p.blip)
                    end
                    Peds[id] = p
                elseif d > 140.0 and Peds[id] and not Peds[id].walkAway then
                    removePed(id)
                end
            end
        end
        Wait(1000)
    end
end)

---------------------------------------------------------------------
-- Befragen
---------------------------------------------------------------------
local questioning = false
local hint = false

local function question(id)
    if questioning then return end
    questioning = true
    local p = Peds[id]
    if p and DoesEntityExist(p.ped) then
        ClearPedTasks(p.ped)
        TaskTurnPedToFaceEntity(p.ped, PlayerPedId(), 1500)
        TaskTurnPedToFaceEntity(PlayerPedId(), p.ped, 1500)
    end
    local res = lib.callback.await('ds_erm:question', false, id)
    if not res then
        questioning = false
        return Notify('Der Zeuge möchte gerade nicht reden.', 'error')
    end
    Nui('ermWitness', res)
    SetNuiFocus(true, true)
end

RegisterNUICallback('ermWitnessDone', function(_, cb)
    questioning = false
    if not MDTOpen then SetNuiFocus(false, false) end
    cb({})
end)

CreateThread(function()
    while true do
        local sleep = 500
        if OnDuty and next(Peds) then
            local pos = GetEntityCoords(PlayerPedId())
            local near
            for id, p in pairs(Peds) do
                if not p.walkAway and DoesEntityExist(p.ped) and #(pos - GetEntityCoords(p.ped)) < 2.2 then near = id break end
            end
            if near and not questioning then
                sleep = 0
                if not hint then lib.showTextUI('[E] Zeugen befragen', { position = 'left-center', icon = 'comments' }) hint = true end
                if IsControlJustReleased(0, 38) then
                    lib.hideTextUI() hint = false
                    CreateThread(function() question(near) end)
                end
            elseif hint then
                lib.hideTextUI() hint = false
            end
        elseif hint then
            lib.hideTextUI() hint = false
        end
        Wait(sleep)
    end
end)

---------------------------------------------------------------------
-- Phantombild im Gegenüberstellungsraum
---------------------------------------------------------------------
local phantom = nil

local function endPhantom()
    if not phantom then return end
    local p = phantom
    phantom = nil
    DoScreenFadeOut(250)
    Wait(260)
    if DoesEntityExist(p.ped) then DeleteEntity(p.ped) end
    RenderScriptCams(false, false, 0, true, true)
    DestroyCam(p.cam, false)
    ClearFocus()
    Nui('ermPhantom', { show = false })
    DoScreenFadeIn(300)
    if p.reopen then OpenMDT() else SetNuiFocus(false, false) end
end

RegisterNUICallback('ermPhantom', function(data, cb)
    cb({})
    if data.action == 'close' then return endPhantom() end
    if phantom and DoesEntityExist(phantom.ped) then
        local h = GetEntityHeading(phantom.ped) + (data.action == 'left' and -45.0 or 45.0)
        SetEntityHeading(phantom.ped, h)
    end
end)

RegisterNUICallback('ermShowPhantom', function(data, cb)
    cb({})
    local d = lib.callback.await('ds_erm:phantom', false, data.id)
    if not d then return Notify('Phantombild nicht verfügbar.', 'error') end
    local reopen = MDTOpen
    if MDTOpen then CloseMDT() end

    DoScreenFadeOut(250)
    Wait(260)
    local p4 = PB.ped
    RequestCollisionAtCoord(p4.x, p4.y, p4.z)
    SetFocusPosAndVel(PB.cam.x, PB.cam.y, PB.cam.z, 0.0, 0.0, 0.0)
    local interior = GetInteriorAtCoords(p4.x, p4.y, p4.z)
    if interior ~= 0 then
        PinInteriorInMemory(interior)
        local t = GetGameTimer()
        while not IsInteriorReady(interior) and GetGameTimer() - t < 5000 do Wait(50) end
    end

    local modelName = d.fm == 'f' and 'mp_f_freemode_01' or 'mp_m_freemode_01'
    local model = lib.requestModel(modelName, 5000)
    local ped = CreatePed(4, model, p4.x, p4.y, p4.z, p4.w, false, true)
    SetModelAsNoLongerNeeded(model)
    FreezeEntityPosition(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetEntityInvincible(ped, true)
    -- neutrales Grundgerüst, dann nur die bekannten Teile
    SetPedDefaultComponentVariation(ped)
    SetPedHeadBlendData(ped, 0, 0, 0, 0, 0, 0, 0.0, 0.0, 0.0, false)
    if d.fm == 'f' then
        SetPedComponentVariation(ped, 11, 5, 0, 0); SetPedComponentVariation(ped, 8, 2, 0, 0); SetPedComponentVariation(ped, 3, 4, 0, 0)
        SetPedComponentVariation(ped, 4, 4, 0, 0); SetPedComponentVariation(ped, 6, 5, 0, 0)
    else
        SetPedComponentVariation(ped, 11, 4, 0, 0); SetPedComponentVariation(ped, 8, 15, 0, 0); SetPedComponentVariation(ped, 3, 4, 0, 0)
        SetPedComponentVariation(ped, 4, 4, 0, 0); SetPedComponentVariation(ped, 6, 5, 0, 0)
    end
    SetPedComponentVariation(ped, 2, 0, 0, 0)
    for cid, v in pairs(d.comps or {}) do SetPedComponentVariation(ped, tonumber(cid), v[1], v[2], 0) end
    ClearAllPedProps(ped)
    for pid, v in pairs(d.props or {}) do if v[1] ~= -1 then SetPedPropIndex(ped, tonumber(pid), v[1], v[2], true) end end
    if d.hair then SetPedHairColor(ped, d.hair[1], d.hair[2]) end

    local cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', PB.cam.x, PB.cam.y, PB.cam.z, 0.0, 0.0, 0.0, PB.fov, false, 2)
    PointCamAtCoord(cam, PB.lookAt.x, PB.lookAt.y, PB.lookAt.z)
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 0, true, true)
    phantom = { ped = ped, cam = cam, reopen = reopen }
    Nui('ermPhantom', { show = true, id = d.id, known = d.known, gender = d.fm })
    SetNuiFocus(true, true)
    DoScreenFadeIn(350)

    CreateThread(function()
        while phantom and phantom.ped == ped do
            HideHudAndRadarThisFrame()
            Wait(0)
        end
    end)
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for id in pairs(Peds) do
        local p = Peds[id]
        if p.blip and DoesBlipExist(p.blip) then RemoveBlip(p.blip) end
        if DoesEntityExist(p.ped) then DeleteEntity(p.ped) end
    end
    if phantom then
        if DoesEntityExist(phantom.ped) then DeleteEntity(phantom.ped) end
        RenderScriptCams(false, false, 0, true, true)
        ClearFocus()
    end
    if hint then lib.hideTextUI() end
end)
