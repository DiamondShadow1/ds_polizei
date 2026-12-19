-- Hubschrauber-Kamera (5.4.0): Zoom, Nacht-/Wärmebild, Ziel verfolgen, Kennzeichen lesen, Suchscheinwerfer
local H = (Config.Streife or {}).Heli or {}
if H.enabled == false then return end

local MODELS = {}
for _, m in ipairs(H.models or {}) do MODELS[joaat(m)] = true end
local SEATS = {}
for _, s in ipairs(H.seats or { -1, 0 }) do SEATS[s] = true end

local camOn, cam, fov = false, nil, 50.0
local vision = 0          -- 0 normal, 1 Nachtsicht, 2 Wärmebild
local lock = nil          -- verfolgtes Entity
local light = false
local plateInfo, plateAt = nil, 0
local VISION = { 'Normal', 'Nachtsicht', 'Wärmebild' }

local function myHeli()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 or not MODELS[GetEntityModel(veh)] then return nil end
    for seat in pairs(SEATS) do if GetPedInVehicleSeat(veh, seat) == ped then return veh end end
    return nil
end

local function txt(x, y, s, scale, r, g, b, center)
    SetTextFont(4) SetTextScale(scale or 0.4, scale or 0.4) SetTextColour(r or 255, g or 255, b or 255, 230)
    SetTextOutline() if center then SetTextCentre(true) end
    BeginTextCommandDisplayText('STRING') AddTextComponentSubstringPlayerName(s) EndTextCommandDisplayText(x, y)
end

local function rotToDir(rot)
    local rx, rz = math.rad(rot.x), math.rad(rot.z)
    return vector3(-math.sin(rz) * math.abs(math.cos(rx)), math.cos(rz) * math.abs(math.cos(rx)), math.sin(rx))
end

local function aimed(heli)
    local from = GetCamCoord(cam)
    local to = from + rotToDir(GetCamRot(cam, 2)) * 1500.0
    local ray = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, 1 + 2 + 4 + 8 + 16, heli, 7)
    local _, hit, pos, _, ent = GetShapeTestResult(ray)
    return hit == 1 and pos or nil, ent
end

local function setVision(v)
    vision = v
    SetNightvision(v == 1)
    SetSeethrough(v == 2)
end

local function stopCam()
    camOn = false
    if cam then RenderScriptCams(false, false, 0, true, false) DestroyCam(cam, false) cam = nil end
    setVision(0)
    ClearTimecycleModifier()
    lock = nil
    if light then light = false TriggerServerEvent('ds_polizei:stHeliLight', 0, false, nil) end
end

local function startCam(heli)
    if H.lehrgang and not lib.callback.await('ds_polizei:stHasCourse', false, H.lehrgang) then
        return Notify('Für die Hubschrauber-Kamera brauchst du den Lehrgang der Luftstaffel.', 'error')
    end
    camOn = true
    cam = CreateCam('DEFAULT_SCRIPTED_FLY_CAMERA', true)
    AttachCamToEntity(cam, heli, 0.0, 0.0, -1.5, true)
    SetCamRot(cam, -30.0, 0.0, GetEntityHeading(heli), 2)
    SetCamFov(cam, fov)
    RenderScriptCams(true, false, 0, true, false)
    SetTimecycleModifier('heliGunCam')
    SetTimecycleModifierStrength(0.35)
    CreateThread(function()
        local lastLight = 0
        while camOn do
            heli = myHeli()
            if not heli then break end
            -- Steuerung: Maus drehen, Mausrad zoomen
            local rot = GetCamRot(cam, 2)
            local zoomFac = (fov - (H.fovMin or 4.0)) / ((H.fovMax or 70.0) - (H.fovMin or 4.0)) * 0.9 + 0.1
            if lock and DoesEntityExist(lock) then
                local tp = GetEntityCoords(lock)
                local cp = GetCamCoord(cam)
                local d = tp - cp
                local hdg = math.deg(math.atan(d.y, d.x)) - 90.0
                local pitch = math.deg(math.atan(d.z, math.sqrt(d.x * d.x + d.y * d.y)))
                SetCamRot(cam, pitch, 0.0, hdg, 2)
            else
                lock = nil
                local mx = GetDisabledControlNormal(0, 1) * 8.0 * zoomFac
                local my = GetDisabledControlNormal(0, 2) * 8.0 * zoomFac
                SetCamRot(cam, math.max(-89.0, math.min(10.0, rot.x - my)), 0.0, rot.z - mx, 2)
            end
            if IsDisabledControlJustPressed(0, 241) then fov = math.max(H.fovMin or 4.0, fov - 4.0) end
            if IsDisabledControlJustPressed(0, 242) then fov = math.min(H.fovMax or 70.0, fov + 4.0) end
            SetCamFov(cam, fov)

            DisableControlAction(0, 1, true) DisableControlAction(0, 2, true)
            DisableControlAction(0, 24, true) DisableControlAction(0, 25, true)
            DisableControlAction(0, 241, true) DisableControlAction(0, 242, true)
            HideHudAndRadarThisFrame()

            local pos, ent = aimed(heli)
            -- [N] Sichtmodus, [L] Ziel verfolgen, [H] Scheinwerfer, [ENTER] Kennzeichen prüfen
            if IsControlJustPressed(0, 249) or IsControlJustPressed(0, 306) then setVision((vision + 1) % 3) end
            if IsControlJustPressed(0, 182) then
                if lock then lock = nil
                elseif ent and ent ~= 0 and (IsEntityAVehicle(ent) or IsEntityAPed(ent)) then lock = ent end
            end
            if H.spotlight ~= false and IsControlJustPressed(0, 74) then light = not light end
            local target = lock and DoesEntityExist(lock) and lock or (ent and ent ~= 0 and IsEntityAVehicle(ent) and ent or nil)
            local veh = target and (IsEntityAVehicle(target) and target or (IsEntityAPed(target) and GetVehiclePedIsIn(target, false) ~= 0 and GetVehiclePedIsIn(target, false))) or nil
            if IsControlJustPressed(0, 191) and veh then
                local plate = (GetVehicleNumberPlateText(veh) or ''):gsub('^%s+', ''):gsub('%s+$', '')
                plateInfo = lib.callback.await('ds_polizei:stPlateCheck', false, plate)
                plateAt = GetGameTimer()
            end

            -- Scheinwerfer
            if light and pos then
                local hp = GetEntityCoords(heli) - vector3(0, 0, 1.5)
                local dir = pos - hp
                local len = #dir
                dir = dir / len
                DrawSpotLight(hp.x, hp.y, hp.z, dir.x, dir.y, dir.z, 255, 255, 235, len + 30.0, 12.0, 0.0, 9.0, 1.0)
                if GetGameTimer() - lastLight > 300 then
                    lastLight = GetGameTimer()
                    TriggerServerEvent('ds_polizei:stHeliLight', VehToNet(heli), true, pos)
                end
            elseif not light and lastLight ~= 0 then
                lastLight = 0
                TriggerServerEvent('ds_polizei:stHeliLight', VehToNet(heli), false, nil)
            end

            -- Anzeige
            DrawRect(0.5, 0.5, 0.012, 0.0018, 255, 255, 255, 200)
            DrawRect(0.5, 0.5, 0.0012, 0.02, 255, 255, 255, 200)
            local hp = GetEntityCoords(heli)
            local camRot = GetCamRot(cam, 2)
            txt(0.03, 0.05, ('%s  ·  POLIZEI LUFTSTAFFEL'):format(Config.OrgShort or 'PD'), 0.45, 120, 200, 255)
            local _, gz = GetGroundZFor_3dCoord(hp.x, hp.y, hp.z, false)
            txt(0.03, 0.085, ('ZOOM %.1fx   SICHT %s   KURS %03d°   HÖHE %d m'):format(70.0 / fov, VISION[vision + 1]:upper(),
                math.floor((360 - camRot.z) % 360), math.floor(hp.z - (gz or 0))), 0.36)
            if pos then txt(0.03, 0.115, ('ZIEL  %s'):format(StreetAt and StreetAt(pos) or ''), 0.36) end
            if lock then txt(0.5, 0.53, 'ZIEL VERFOLGT', 0.4, 255, 80, 80, true) end
            if veh then
                local spd = math.floor(GetEntitySpeed(veh) * 3.6)
                local plate = (GetVehicleNumberPlateText(veh) or ''):gsub('^%s+', ''):gsub('%s+$', '')
                txt(0.5, 0.56, ('%s   ·   %d km/h'):format(plate, spd), 0.42, 255, 230, 120, true)
            end
            if plateInfo and GetGameTimer() - plateAt < 12000 then
                local p = plateInfo
                local line = p.bolo and ('~r~FAHNDUNG: %s~s~'):format(p.bolo) or (p.stolen and '~r~ALS GESTOHLEN GEMELDET~s~' or '~g~keine Fahndung~s~')
                txt(0.5, 0.6, ('Kennzeichen %s · Halter: %s · %s'):format(p.plate, p.owner or 'unbekannt', line), 0.38, 255, 255, 255, true)
            end
            txt(0.03, 0.93, '[Maus] Schwenken  [Mausrad] Zoom  [N] Sicht  [L] Verfolgen  [H] Scheinwerfer  [Enter] Kennzeichen prüfen  [E] Beenden', 0.3, 200, 200, 200)
            Wait(0)
        end
        stopCam()
    end)
end

RegisterCommand('+ds_helicam', function()
    if camOn then return stopCam() end
    local heli = myHeli()
    if not heli then return end
    if not OnDuty then return Notify('Nur im Dienst.', 'error') end
    startCam(heli)
end, false)
RegisterCommand('-ds_helicam', function() end, false)
RegisterKeyMapping('+ds_helicam', 'Polizei: Hubschrauber-Kamera', 'keyboard', H.key or 'E')

-- Scheinwerfer anderer Hubschrauber
local lights = {}
RegisterNetEvent('ds_polizei:stHeliLight', function(src, netHeli, state, target)
    if not state then lights[src] = nil return end
    lights[src] = { net = netHeli, target = target, t = GetGameTimer() }
end)

CreateThread(function()
    while true do
        local wait = 500
        for src, l in pairs(lights) do
            if GetGameTimer() - l.t > 2000 then lights[src] = nil
            else
                local heli = NetworkDoesNetworkIdExist(l.net) and NetToVeh(l.net) or 0
                if heli ~= 0 and DoesEntityExist(heli) and l.target then
                    wait = 0
                    local hp = GetEntityCoords(heli) - vector3(0, 0, 1.5)
                    local dir = l.target - hp
                    local len = #dir
                    dir = dir / len
                    DrawSpotLight(hp.x, hp.y, hp.z, dir.x, dir.y, dir.z, 255, 255, 235, len + 30.0, 12.0, 0.0, 9.0, 1.0)
                end
            end
        end
        Wait(wait)
    end
end)

AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() and camOn then stopCam() end end)
