-- Verkehrsüberwachung (Client): Blitzer messen, Props, mobile Blitzer aufstellen/bedienen, Laserpistole

local R = Config.Radar
local Radars = GlobalState.dsRadars or {}
local lastHit = {}
local cosHalf = math.cos(math.rad((R.cone or 40) / 2))

AddStateBagChangeHandler('dsRadars', 'global', function(_, _, value) Radars = value or {} end)
RegisterNetEvent('ds_polizei:radarCapture', function(d) Nui('radarCapture', d) end)

local function trimPlate(p) return (tostring(p or ''):gsub('^%s+', ''):gsub('%s+$', '')) end

function DSVehLabel(veh)
    local model = GetEntityModel(veh)
    local name = GetDisplayNameFromVehicleModel(model)
    if not name or name == 'CARNOTFOUND' then return 'Fahrzeug' end
    local label = GetLabelText(name)
    if not label or label == 'NULL' then label = name end
    local make = GetLabelText(GetMakeNameFromVehicleModel(model))
    if make and make ~= 'NULL' and make ~= '' then label = make .. ' ' .. label end
    return label
end

local function vehColor(veh)
    if ErmVehicleColor then
        local ok, c = pcall(ErmVehicleColor, veh)
        if ok and c then return c end
    end
    return ''
end

local function loadFirst(list)
    for _, name in ipairs(list) do
        if name and name ~= '' then
            local hash = type(name) == 'number' and name or GetHashKey(name)
            if IsModelInCdimage(hash) then
                local ok = pcall(lib.requestModel, hash, 5000)
                if ok then return hash end
            end
        end
    end
end

local function mobileModels()
    local l = { R.mobile.model }
    for _, m in ipairs(R.mobile.fallback or {}) do l[#l + 1] = m end
    return l
end

local function fixedModels()
    local l = { R.fixedModel }
    for _, m in ipairs(R.mobile.fallback or {}) do l[#l + 1] = m end
    return l
end

---------------------------------------------------------------------
-- Blitzlicht
---------------------------------------------------------------------
local function screenFlash()
    Nui('radarFlash', {})
    PlaySoundFrontend(-1, 'Camera_Shoot', 'Phone_Soundset_Franklin', true)
end

RegisterNetEvent('ds_polizei:radarFlash', function(c)
    CreateThread(function()
        local t = GetGameTimer()
        PlaySoundFromCoord(-1, 'Camera_Shoot', c.x, c.y, c.z, 'Phone_Soundset_Franklin', false, 40, false)
        while GetGameTimer() - t < 140 do
            DrawLightWithRangeAndShadow(c.x, c.y, c.z + 1.4, 255, 255, 255, 28.0, 40.0, 4.0)
            Wait(0)
        end
    end)
end)

---------------------------------------------------------------------
-- Messung: läuft beim Fahrer
---------------------------------------------------------------------
CreateThread(function()
    while true do
        local sleep = 700
        if R.enabled and #Radars > 0 then
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
                sleep = 150
                local cls = GetVehicleClass(veh)
                if not R.ignoreClasses[cls] and not (R.ignoreEmergency and cls == 18 and IsVehicleSirenOn(veh)) then
                    local p = GetEntityCoords(veh)
                    local speed = GetEntitySpeed(veh) * 3.6
                    local now = GetGameTimer()
                    for _, r in ipairs(Radars) do
                        if r.active then
                            local dx, dy, dz = p.x - r.x, p.y - r.y, p.z - r.z
                            local dist = math.sqrt(dx * dx + dy * dy)
                            if dist <= R.range and dist > 1.5 and math.abs(dz) < 10.0 then
                                local hr = math.rad(r.h)
                                if (dx * -math.sin(hr) + dy * math.cos(hr)) / dist >= cosHalf then
                                    local measured = math.floor(speed) - R.tolerance
                                    if measured > r.limit and (not lastHit[r.id] or now - lastHit[r.id] > R.cooldown * 1000) then
                                        lastHit[r.id] = now
                                        TriggerServerEvent('ds_polizei:radarHit', r.id, speed, StreetAt(p), { model = DSVehLabel(veh), color = vehColor(veh) })
                                        screenFlash()
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

---------------------------------------------------------------------
-- Props der Anlagen (nur lokal, nur in der Nähe)
---------------------------------------------------------------------
local Props = {}

local function deleteProp(id)
    if Props[id] and DoesEntityExist(Props[id].obj) then DeleteEntity(Props[id].obj) end
    Props[id] = nil
end

CreateThread(function()
    while true do
        Wait(1500)
        local me = GetEntityCoords(PlayerPedId())
        local seen = {}
        for _, r in ipairs(Radars) do
            if r.prop then
                seen[r.id] = true
                local d = #(me - vector3(r.x, r.y, r.z))
                local key = ('%.2f:%.2f:%.1f'):format(r.x, r.y, r.h)
                if Props[r.id] and Props[r.id].key ~= key then deleteProp(r.id) end
                if d < 180.0 and not Props[r.id] then
                    local model = loadFirst(r.typ == 'mobil' and mobileModels() or fixedModels())
                    if model then
                        local obj = CreateObjectNoOffset(model, r.x, r.y, r.z, false, false, false)
                        SetEntityHeading(obj, r.h + (R.mobile.headingOffset or 0.0))
                        PlaceObjectOnGroundProperly(obj)
                        FreezeEntityPosition(obj, true)
                        SetEntityInvincible(obj, true)
                        SetModelAsNoLongerNeeded(model)
                        Props[r.id] = { obj = obj, key = key }
                    end
                elseif d > 220.0 and Props[r.id] then
                    deleteProp(r.id)
                end
            end
        end
        for id in pairs(Props) do if not seen[id] then deleteProp(id) end end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for id in pairs(Props) do deleteProp(id) end
end)

---------------------------------------------------------------------
-- Messkegel zeichnen (beim Aufstellen und Bedienen)
---------------------------------------------------------------------
local function drawCone(x, y, z, h, r, g, b)
    local half = math.rad((R.cone or 40) / 2)
    local function edge(a)
        local hr = math.rad(h) + a
        return x - math.sin(hr) * R.range, y + math.cos(hr) * R.range
    end
    local lx, ly = edge(half)
    local rx, ry = edge(-half)
    local cx, cy = edge(0)
    DrawLine(x, y, z + 0.3, lx, ly, z + 0.3, r, g, b, 200)
    DrawLine(x, y, z + 0.3, rx, ry, z + 0.3, r, g, b, 200)
    DrawLine(lx, ly, z + 0.3, cx, cy, z + 0.3, r, g, b, 120)
    DrawLine(cx, cy, z + 0.3, rx, ry, z + 0.3, r, g, b, 120)
    DrawLine(x, y, z + 0.3, cx, cy, z + 0.3, r, g, b, 90)
end

---------------------------------------------------------------------
-- Mobilen Blitzer aufstellen (Item)
---------------------------------------------------------------------
local placing = false

local function groundZ(x, y, z)
    local ok, gz = GetGroundZFor_3dCoord(x, y, z + 2.0, false)
    return ok and gz or z
end

local function placeRadar()
    if placing then return end
    if not R.enabled then return Notify('Blitzer sind deaktiviert.', 'error') end
    if not OnDuty then return Notify('Du musst im Dienst sein.', 'error') end
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return Notify('Steig zuerst aus.', 'error') end
    local model = loadFirst(mobileModels())
    if not model then return Notify('Kein Blitzer-Modell gefunden (Config.Radar.mobile.model).', 'error') end

    placing = true
    local heading = GetEntityHeading(ped)
    local start = GetEntityCoords(ped)
    local obj = CreateObjectNoOffset(model, start.x, start.y, start.z, false, false, false)
    SetEntityAlpha(obj, 170, false)
    SetEntityCollision(obj, false, false)
    FreezeEntityPosition(obj, true)
    lib.showTextUI('[E] Aufstellen  ·  [← →] / Mausrad drehen  ·  [Backspace] Abbrechen', { position = 'left-center' })

    local confirmed, pos = false, nil
    while placing do
        Wait(0)
        ped = PlayerPedId()
        local off = GetOffsetFromEntityInWorldCoords(ped, 0.0, 1.4, 0.0)
        pos = vector3(off.x, off.y, groundZ(off.x, off.y, off.z))
        SetEntityCoordsNoOffset(obj, pos.x, pos.y, pos.z, false, false, false)
        SetEntityHeading(obj, heading + (R.mobile.headingOffset or 0.0))
        drawCone(pos.x, pos.y, pos.z, heading, 80, 170, 255)
        for _, c in ipairs({ 14, 15, 16, 17, 24, 25, 37, 140, 141, 142, 257 }) do DisableControlAction(0, c, true) end
        if IsDisabledControlPressed(0, 174) or IsControlPressed(0, 174) then heading = heading + 1.5 end
        if IsDisabledControlPressed(0, 175) or IsControlPressed(0, 175) then heading = heading - 1.5 end
        if IsDisabledControlJustPressed(0, 15) then heading = heading + 7.5 end
        if IsDisabledControlJustPressed(0, 14) then heading = heading - 7.5 end
        if IsControlJustReleased(0, 38) then confirmed = true; placing = false end
        if IsControlJustReleased(0, 177) or IsEntityDead(ped) or IsPedInAnyVehicle(ped, false) then placing = false end
    end
    lib.hideTextUI()
    DeleteEntity(obj)
    SetModelAsNoLongerNeeded(model)
    if not confirmed then return end

    local opts = {}
    for _, l in ipairs(R.mobile.limits) do opts[#opts + 1] = { value = l, label = l .. ' km/h' } end
    local input = lib.inputDialog('Mobiler Blitzer', {
        { type = 'input', label = 'Bezeichnung (optional)', placeholder = 'z. B. Schule Davis Ave', max = 60 },
        { type = 'select', label = 'Erlaubte Geschwindigkeit', options = opts, default = 50, required = true },
    })
    if not input or not input[2] then return end
    if not lib.progressBar({
        duration = R.mobile.placeTime, label = 'Blitzer aufbauen und ausrichten …', canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'mini@repair', clip = 'fixing_a_ped', flag = 1 },
    }) then return end
    local ok, msg = lib.callback.await('ds_polizei:radarPlace', false, pos, heading % 360.0, input[2], input[1], StreetAt(pos))
    Notify(msg or (ok and 'Aufgestellt.' or 'Fehlgeschlagen.'), ok and 'success' or 'error')
end

exports('useMobileRadar', function() CreateThread(placeRadar) end)

---------------------------------------------------------------------
-- Blitzer bedienen (Beamte im Dienst, zu Fuß)
---------------------------------------------------------------------
local function openRadarMenu(r)
    local info = lib.callback.await('ds_polizei:radarInfo', false, r.id)
    if not info then return end
    local opts = {
        { title = ('%s · %d km/h'):format(info.typ == 'mobil' and 'Mobiler Blitzer' or 'Feste Anlage', info.limit),
          description = (info.by and ('Aufgestellt von %s · '):format(info.by) or '') .. ('%d Messungen in 24 h · %s'):format(info.today, info.active and 'misst' or 'AUS'),
          icon = 'gauge-high', readOnly = true },
    }
    for _, m in ipairs(info.last) do
        opts[#opts + 1] = { title = ('%s – %d km/h'):format(m.kennzeichen or '?', m.tempo), description = ('erlaubt %d · %s · %s Uhr'):format(m.erlaubt, m.status, m.t or '?'),
            icon = 'car', readOnly = true }
    end
    if info.canControl then
        if info.limits then
            opts[#opts + 1] = { title = 'Tempolimit ändern', icon = 'sliders', onSelect = function()
                local o = {}
                for _, l in ipairs(info.limits) do o[#o + 1] = { value = l, label = l .. ' km/h' } end
                local inp = lib.inputDialog(info.name, { { type = 'select', label = 'Erlaubte Geschwindigkeit', options = o, default = info.limit, required = true } })
                if not inp then return end
                local ok, msg = lib.callback.await('ds_polizei:radarControl', false, r.id, 'limit', inp[1])
                Notify(msg, ok and 'success' or 'error')
            end }
        end
        opts[#opts + 1] = { title = info.active and 'Messung ausschalten' or 'Messung einschalten', icon = 'power-off', onSelect = function()
            local ok, msg = lib.callback.await('ds_polizei:radarControl', false, r.id, 'toggle')
            Notify(msg, ok and 'success' or 'error')
        end }
        if info.typ == 'mobil' then
            opts[#opts + 1] = { title = 'Abbauen', icon = 'box', iconColor = '#e5484d', onSelect = function()
                if not lib.progressBar({ duration = R.mobile.placeTime, label = 'Blitzer abbauen …', canCancel = true,
                    disable = { move = true, car = true, combat = true }, anim = { dict = 'mini@repair', clip = 'fixing_a_ped', flag = 1 } }) then return end
                local ok, msg = lib.callback.await('ds_polizei:radarControl', false, r.id, 'remove')
                Notify(msg, ok and 'success' or 'error')
            end }
        end
    end
    lib.registerContext({ id = 'ds_polizei_radar', title = info.name, options = opts })
    lib.showContext('ds_polizei_radar')
end

CreateThread(function()
    while true do
        local sleep = 800
        if OnDuty and #Radars > 0 then
            local ped = PlayerPedId()
            if not IsPedInAnyVehicle(ped, false) then
                local me = GetEntityCoords(ped)
                local best, bd = nil, 2.2
                for _, r in ipairs(Radars) do
                    local d = #(me - vector3(r.x, r.y, r.z))
                    if d < bd then best, bd = r, d end
                end
                if best then
                    sleep = 0
                    drawCone(best.x, best.y, best.z, best.h, best.active and 255 or 120, best.active and 190 or 120, best.active and 60 or 120)
                    BeginTextCommandDisplayHelp('STRING')
                    AddTextComponentSubstringPlayerName(('~INPUT_CONTEXT~ %s bedienen (%d km/h)'):format(best.name, best.limit))
                    EndTextCommandDisplayHelp(0, false, false, -1)
                    if IsControlJustReleased(0, 38) then openRadarMenu(best) end
                end
            end
        end
        Wait(sleep)
    end
end)

---------------------------------------------------------------------
-- Laserpistole (Lidar)
---------------------------------------------------------------------
local lidar = { on = false, obj = nil, limit = 2, read = nil, readAt = 0 }
local LD = R.lidar

local function rotToDir(rot)
    local z, x = math.rad(rot.z), math.rad(rot.x)
    local cx = math.abs(math.cos(x))
    return vector3(-math.sin(z) * cx, math.cos(z) * cx, math.sin(x))
end

local function lidarProp(on)
    local ped = PlayerPedId()
    if lidar.obj and DoesEntityExist(lidar.obj) then DeleteEntity(lidar.obj) end
    lidar.obj = nil
    if not on or not LD.prop or LD.prop == '' or IsPedInAnyVehicle(ped, false) then return end
    local model = loadFirst({ LD.prop })
    if not model then return end
    local c = GetEntityCoords(ped)
    lidar.obj = CreateObject(model, c.x, c.y, c.z, true, true, false)
    SetEntityCollision(lidar.obj, false, false)
    local o = LD.offset or { 0, 0, 0, 0, 0, 0 }
    AttachEntityToEntity(lidar.obj, ped, GetPedBoneIndex(ped, LD.bone or 28422), o[1], o[2], o[3], o[4], o[5], o[6], true, true, false, true, 1, true)
    SetModelAsNoLongerNeeded(model)
end

local function stopLidar()
    if not lidar.on then return end
    lidar.on = false
    lidarProp(false)
    StopAnimTask(PlayerPedId(), 'cellphone@', 'cellphone_text_read_base', 2.0)
    Nui('lidar', { show = false })
end

local function measure(ped)
    local cam = GetGameplayCamCoord()
    local dir = rotToDir(GetGameplayCamRot(2))
    local to = cam + dir * LD.range
    local ray = StartShapeTestCapsule(cam.x, cam.y, cam.z, to.x, to.y, to.z, 0.45, 1 + 2 + 16, ped, 7)
    local _, hit, endPos, _, ent = GetShapeTestResult(ray)
    if hit ~= 1 or ent == 0 or not DoesEntityExist(ent) or not IsEntityAVehicle(ent) then return nil end
    local driver = GetPedInVehicleSeat(ent, -1)
    local dsrc
    if driver ~= 0 and IsPedAPlayer(driver) then dsrc = GetPlayerServerId(NetworkGetPlayerIndexFromPed(driver)) end
    return {
        speed = math.floor(GetEntitySpeed(ent) * 3.6 + 0.5), dist = #(GetEntityCoords(ped) - endPos),
        plate = trimPlate(GetVehicleNumberPlateText(ent)), model = DSVehLabel(ent), color = vehColor(ent), driver = dsrc,
        street = StreetAt(GetEntityCoords(ent)),
    }
end

local function startLidar()
    if lidar.on then return stopLidar() end
    if not OnDuty then return Notify('Du musst im Dienst sein.', 'error') end
    lidar.on = true
    lidarProp(true)
    Notify('Laserpistole: Rechtsklick zielen, Mausrad = Tempolimit, E = Messung speichern, Backspace = weglegen.', 'inform', 7000)
    CreateThread(function()
        local lastUi, saving = 0, false
        while lidar.on do
            Wait(0)
            local ped = PlayerPedId()
            if IsEntityDead(ped) or not OnDuty then stopLidar() break end
            for _, c in ipairs({ 14, 15, 16, 17, 24, 140, 141, 142, 257, 263 }) do DisableControlAction(0, c, true) end
            local aiming = IsControlPressed(0, 25) or IsDisabledControlPressed(0, 25)
            local now = GetGameTimer()
            if IsDisabledControlJustPressed(0, 15) then lidar.limit = math.min(#LD.limits, lidar.limit + 1) end
            if IsDisabledControlJustPressed(0, 14) then lidar.limit = math.max(1, lidar.limit - 1) end
            local limit = LD.limits[lidar.limit] or 50

            if aiming then
                if not IsPedInAnyVehicle(ped, false) and not IsEntityPlayingAnim(ped, 'cellphone@', 'cellphone_text_read_base', 3) then
                    lib.requestAnimDict('cellphone@')
                    TaskPlayAnim(ped, 'cellphone@', 'cellphone_text_read_base', 4.0, 4.0, -1, 49, 0, false, false, false)
                end
                local m = measure(ped)
                if m then lidar.read, lidar.readAt = m, now end
                if lidar.read and now - lidar.readAt > 2500 then lidar.read = nil end
                if now - lastUi > 90 then
                    lastUi = now
                    local r = lidar.read
                    Nui('lidar', { show = true, aim = true, limit = limit, live = m ~= nil, speed = r and r.speed, dist = r and r.dist, plate = r and r.plate, model = r and r.model, tolerance = R.tolerance })
                end
                if lidar.read and not saving and IsControlJustReleased(0, 38) then
                    saving = true
                    local r = lidar.read
                    CreateThread(function()
                        local ok, msg = lib.callback.await('ds_polizei:lidarSave', false, { speed = r.speed, plate = r.plate, model = r.model, color = r.color, driver = r.driver, street = r.street, limit = limit })
                        Notify(msg, ok and 'success' or 'error')
                        Nui('lidar', { saved = ok })
                        saving = false
                    end)
                end
            else
                if IsEntityPlayingAnim(ped, 'cellphone@', 'cellphone_text_read_base', 3) then StopAnimTask(ped, 'cellphone@', 'cellphone_text_read_base', 2.0) end
                if now - lastUi > 300 then
                    lastUi = now
                    Nui('lidar', { show = true, aim = false, limit = limit })
                end
            end
            if IsControlJustReleased(0, 177) then stopLidar() end
        end
    end)
end

exports('useLidar', function() startLidar() end)
AddEventHandler('ds_polizei:client:duty', function(state) if not state then stopLidar() end end)
AddEventHandler('onResourceStop', function(res) if res == GetCurrentResourceName() then stopLidar() end end)

---------------------------------------------------------------------
-- Admin-Hilfe: Position für feste Anlagen
---------------------------------------------------------------------
RegisterCommand('blitzerpos', function()
    local ped = PlayerPedId()
    local c, h = GetEntityCoords(ped), GetEntityHeading(ped)
    local line = ("{ name = 'Neue Anlage', coords = vec4(%.2f, %.2f, %.2f, %.1f), limit = 50, prop = true },"):format(c.x, c.y, c.z - 1.0, h)
    lib.setClipboard(line)
    print(line)
    Notify('Blitzer-Position in die Zwischenablage kopiert (Blickrichtung = Messrichtung).', 'success')
end, false)
