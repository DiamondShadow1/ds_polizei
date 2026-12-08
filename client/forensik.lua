-- Erweiterte Forensik (Client): Fingerabdrücke an Fahrzeugen, Daktyloskopie-Koffer, Fingerabdruckscanner,
-- Schmauchspuren-Test, Lacksplitter bei Unfällen

local FP = Config.Fingerprints
local touched = {}

local function hasGloves(ped)
    local ok, g = pcall(Config.HasGloves, ped)
    return ok and g == true
end

---------------------------------------------------------------------
-- Abdrücke hinterlassen: Türgriff beim Einsteigen, Lenkrad beim Fahren, Kofferraum
---------------------------------------------------------------------
local SEAT_SPOT = { [-1] = { 'door_dside_f', 0 }, [0] = { 'door_pside_f', 1 }, [1] = { 'door_dside_r', 2 }, [2] = { 'door_pside_r', 3 } }
local NO_DOORS = { [8] = true, [13] = true, [14] = true, [15] = true, [16] = true, [21] = true }

local function touch(veh, spot)
    if not DoesEntityExist(veh) or not NetworkGetEntityIsNetworked(veh) then return end
    if FP.ignorePolice and OnDuty then return end
    local netId = VehToNet(veh)
    local key = netId .. ':' .. spot
    local now = GetGameTimer()
    if touched[key] and now - touched[key] < 20000 then return end
    touched[key] = now
    TriggerServerEvent('ds_polizei:fpTouch', netId, spot, hasGloves(PlayerPedId()))
end

CreateThread(function()
    local lastVeh, wheelDone = 0, false
    local bootAngle = {}
    while true do
        local sleep = 400
        if FP.enabled then
            local ped = PlayerPedId()
            local tryVeh = GetVehiclePedIsTryingToEnter(ped)
            if tryVeh ~= 0 then
                sleep = 100
                local s = SEAT_SPOT[GetSeatPedIsTryingToEnter(ped)]
                if s and not NO_DOORS[GetVehicleClass(tryVeh)] and GetVehicleDoorAngleRatio(tryVeh, s[2]) < 0.05 then touch(tryVeh, s[1]) end
            end
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 then
                if veh ~= lastVeh then lastVeh, wheelDone = veh, false end
                if not wheelDone and GetPedInVehicleSeat(veh, -1) == ped and GetEntitySpeed(veh) > 2.0 then
                    wheelDone = true
                    touch(veh, 'wheel')
                end
            else
                lastVeh = 0
                -- Kofferraum: Deckel geht auf, während man direkt dahinter steht
                local near = lib.getClosestVehicle(GetEntityCoords(ped), 4.0, false)
                if near then
                    sleep = 250
                    local a = GetVehicleDoorAngleRatio(near, 5)
                    local prev = bootAngle[near] or a
                    bootAngle[near] = a
                    if prev < 0.05 and a > 0.1 then
                        local rel = GetOffsetFromEntityGivenWorldCoords(near, GetEntityCoords(ped))
                        if rel.y < -1.2 then touch(near, 'boot') end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

CreateThread(function()
    while true do
        Wait(60000)
        local now = GetGameTimer()
        for k, t in pairs(touched) do if now - t > 60000 then touched[k] = nil end end
    end
end)

---------------------------------------------------------------------
-- Daktyloskopie-Koffer: Fahrzeug einpinseln, Abdruck abziehen
---------------------------------------------------------------------
local busy = false

local function liftFrom(veh, netId, p)
    if not lib.progressBar({
        duration = FP.liftTime, label = ('Abdruck sichern: %s …'):format(p.spot), canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@', clip = 'machinic_loop_mechandplayer', flag = 1 },
    }) then return end
    local ok, msg = lib.callback.await('ds_polizei:fpLift', false, netId, p.id, StreetAt(GetEntityCoords(veh)), DSVehLabel and DSVehLabel(veh) or '')
    Notify(msg or (ok and 'Gesichert.' or 'Fehlgeschlagen.'), ok and 'success' or 'error')
end

local function useKit()
    if busy then return end
    if not OnDuty then return Notify('Du musst im Dienst sein.', 'error') end
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return Notify('Steig zuerst aus.', 'error') end
    local veh = lib.getClosestVehicle(GetEntityCoords(ped), FP.liftDistance, false)
    if not veh then return Notify('Kein Fahrzeug in der Nähe.', 'error') end
    if not NetworkGetEntityIsNetworked(veh) then return Notify('An diesem Fahrzeug ist keine Spurensicherung möglich.', 'error') end
    busy = true
    local netId = VehToNet(veh)
    local done = lib.progressBar({
        duration = 3000, label = 'Griffe und Lenkrad mit Rußpulver einpinseln …', canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@', clip = 'machinic_loop_mechandplayer', flag = 1 },
    })
    if not done then busy = false return end
    local ok, res = lib.callback.await('ds_polizei:fpList', false, netId)
    busy = false
    if not ok then return Notify(res or 'Fehlgeschlagen.', 'error') end
    if #res.prints == 0 then return Notify(('Keine Abdrücke an %s sichtbar.'):format(res.plate), 'inform', 6000) end

    local opts = {}
    for _, p in ipairs(res.prints) do
        opts[#opts + 1] = {
            title = p.spot,
            description = ('%s · %s%s'):format(p.quality, p.age, p.gloves and ' · keine Papillarleisten' or (p.usable and '' or ' · vermutlich nicht auswertbar')),
            icon = p.gloves and 'mitten' or 'fingerprint',
            iconColor = p.gloves and '#9aa3ad' or (p.usable and '#4fa3ff' or '#c9a227'),
            onSelect = function() liftFrom(veh, netId, p) end,
        }
    end
    lib.registerContext({ id = 'ds_polizei_fp', title = ('Spuren an %s'):format(res.plate), options = opts })
    lib.showContext('ds_polizei_fp')
end
exports('useFingerprintKit', function() CreateThread(useKit) end)

---------------------------------------------------------------------
-- Fingerabdruckscanner: Person identifizieren und ins AFIS aufnehmen
---------------------------------------------------------------------
local function closestPlayer(dist)
    local pid = lib.getClosestPlayer(GetEntityCoords(PlayerPedId()), dist, false)
    return pid and GetPlayerServerId(pid) or nil
end

local function useScanner(forced)
    if busy then return end
    if not OnDuty then return Notify('Du musst im Dienst sein.', 'error') end
    local target = forced or closestPlayer(FP.scanDistance)
    if not target then return Notify('Niemand in der Nähe.', 'error') end
    busy = true
    local done = lib.progressBar({
        duration = FP.scanTime, label = 'Fingerabdruck scannen …', canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'mp_arresting', clip = 'a_uncuff', flag = 49 },
    })
    if not done then busy = false return end
    local ok, r = lib.callback.await('ds_polizei:fpScan', false, target)
    busy = false
    if not ok then return Notify(r or 'Scan fehlgeschlagen.', 'error') end
    PlaySoundFrontend(-1, 'Beep_Green', 'DLC_HEIST_HACKING_SNAKE_SOUNDS', true)
    local lines = {
        ('**%s**'):format(r.name),
        ('Geburtsdatum: %s'):format(r.dob or 'unbekannt'),
        r.warrants > 0 and ('⚠ **%d offene(r) Haftbefehl(e)**'):format(r.warrants) or 'Keine offenen Haftbefehle',
        r.fines > 0 and ('%d unbezahlte(s) Bußgeld(er)'):format(r.fines) or nil,
        r.known and 'AFIS: bereits erfasst – Datensatz aktualisiert' or 'AFIS: **neu erfasst** (ED-Behandlung)',
    }
    local text = {}
    for _, l in ipairs(lines) do if l then text[#text + 1] = l end end
    lib.alertDialog({ header = 'Fingerabdruckscanner', content = table.concat(text, '  \n'), centered = true })
end
exports('useFingerprintScanner', function() CreateThread(useScanner) end)
function ForensikScan(target) useScanner(target) end   -- für das [ALT]-Menü

---------------------------------------------------------------------
-- Schmauchspuren
---------------------------------------------------------------------
local function useGsr(forced)
    if busy then return end
    if not OnDuty then return Notify('Du musst im Dienst sein.', 'error') end
    local target = forced or closestPlayer(Config.GSR.testDistance)
    if not target then return Notify('Niemand in der Nähe.', 'error') end
    busy = true
    local done = lib.progressBar({
        duration = Config.GSR.testTime, label = 'Abrieb von den Händen nehmen …', canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'mp_arresting', clip = 'a_uncuff', flag = 49 },
    })
    if not done then busy = false return end
    local ok, msg = lib.callback.await('ds_polizei:gsrTest', false, target, StreetAt(GetEntityCoords(PlayerPedId())))
    busy = false
    Notify(msg or (ok and 'Probe genommen.' or 'Fehlgeschlagen.'), ok and 'success' or 'error')
end
exports('useGsrKit', function() CreateThread(useGsr) end)
function ForensikGsr(target) useGsr(target) end

-- Schwimmen wäscht Rückstände ab
CreateThread(function()
    local lastWash = 0
    while true do
        Wait(2000)
        if Config.GSR.enabled and Config.GSR.washOff and DSLastShot and GetGameTimer() - DSLastShot < Config.GSR.duration * 60000 then
            local ped = PlayerPedId()
            if (IsPedSwimming(ped) or IsPedSwimmingUnderWater(ped)) and GetGameTimer() - lastWash > 30000 then
                lastWash = GetGameTimer()
                DSLastShot = nil
                TriggerServerEvent('ds_polizei:gsrWash')
            end
        end
    end
end)

---------------------------------------------------------------------
-- Lacksplitter bei Unfällen
---------------------------------------------------------------------
local function paintRgb(veh)
    if GetIsVehiclePrimaryColourCustom(veh) then
        local r, g, b = GetVehicleCustomPrimaryColour(veh)
        return { r, g, b }
    end
    local ok, r, g, b = pcall(GetVehicleColor, veh)
    if ok and r then return { r, g, b } end
    return nil
end

CreateThread(function()
    local PC = Config.PaintChips
    local lastVeh, lastBody, lastSpeed, lastChip = 0, 1000.0, 0.0, 0
    while true do
        local sleep = 600
        if PC.enabled then
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped and not NO_DOORS[GetVehicleClass(veh)] then
                sleep = 100
                local body = GetVehicleBodyHealth(veh)
                if veh ~= lastVeh then lastVeh, lastBody = veh, body end
                local now = GetGameTimer()
                if lastBody - body >= PC.minDamage and lastSpeed >= PC.minSpeed and now - lastChip > PC.interval then
                    lastChip = now
                    local front = GetOffsetFromEntityInWorldCoords(veh, 0.0, (GetEntitySpeedVector(veh, true).y >= 0) and 2.0 or -2.0, 0.0)
                    local found, z = GetGroundZFor_3dCoord(front.x, front.y, front.z + 1.0, false)
                    local pos = vector3(front.x, front.y, found and z or front.z - 0.6)
                    TriggerServerEvent('ds_polizei:paint', pos, StreetAt(pos), {
                        model = DSVehLabel and DSVehLabel(veh) or '', colorName = ErmVehicleColor and ErmVehicleColor(veh) or '', rgb = paintRgb(veh),
                    })
                end
                lastBody, lastSpeed = body, GetEntitySpeed(veh) * 3.6
            else
                lastVeh = 0
            end
        end
        Wait(sleep)
    end
end)

---------------------------------------------------------------------
-- Hilfe für Admins: Arm-Modell / Handschuhe prüfen
---------------------------------------------------------------------
RegisterCommand('handschuhcheck', function()
    local ped = PlayerPedId()
    local arms = GetPedDrawableVariation(ped, 3)
    Notify(('Arm-Modell (Komponente 3): %d – %s'):format(arms, hasGloves(ped) and 'zählt als HANDSCHUHE' or 'zählt als nackte Hände'), 'inform', 8000)
end, false)
