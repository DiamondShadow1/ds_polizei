-- Spurensicherung (Client): Hülsen/Projektile/Blut erzeugen, mit Taschenlampe finden, sichern, Labor

local Evidence = {}
local flashlightHash = GetHashKey(Config.Evidence.flashlight)

RegisterNetEvent('ds_polizei:evidenceSnapshot', function(list)
    Evidence = {}
    for _, ev in ipairs(list) do Evidence[ev.id] = ev end
end)
RegisterNetEvent('ds_polizei:evidenceAdd', function(ev) Evidence[ev.id] = ev end)
RegisterNetEvent('ds_polizei:evidenceRemove', function(id) Evidence[id] = nil end)
AddEventHandler('ds_polizei:client:duty', function(state) if not state then Evidence = {} end end)

local function groundPos(c)
    local found, z = GetGroundZFor_3dCoord(c.x, c.y, c.z + 1.0, false)
    return vector3(c.x, c.y, found and z or (c.z - 0.95))
end

---------------------------------------------------------------------
-- Schüsse → Hülse auswerfen
---------------------------------------------------------------------
CreateThread(function()
    local lastShot = 0
    while true do
        local ped = PlayerPedId()
        if IsPedArmed(ped, 4) then
            Wait(0)
            if IsPedShooting(ped) then
                local now = GetGameTimer()
                DSLastShot = now   -- für Schmauchspuren (Abwaschen beim Schwimmen)
                if now - lastShot > Config.Evidence.casings.interval then
                    lastShot = now
                    local off = GetOffsetFromEntityInWorldCoords(ped, 0.4 + math.random() * 0.8, -0.3 + math.random() * 0.9, 0.0)
                    local pos = groundPos(off)
                    local weapon = GetSelectedPedWeapon(ped)
                    CreateThread(function()
                        -- Einschlagpunkt steht erst kurz nach dem Schuss fest
                        Wait(60)
                        local hit, impact = GetPedLastWeaponImpactCoord(ped)
                        local imp = (hit and impact and #(impact - pos) > 0.5) and impact or nil
                        TriggerServerEvent('ds_polizei:shot', pos, StreetAt(pos), weapon, imp, imp and StreetAt(imp) or nil)
                    end)
                end
            end
        else
            Wait(400)
        end
    end
end)

---------------------------------------------------------------------
-- Verletzungen → Blutspur
---------------------------------------------------------------------
local lastHealth = 200
CreateThread(function()
    while true do
        Wait(1000)
        lastHealth = GetEntityHealth(PlayerPedId())
    end
end)

AddEventHandler('gameEventTriggered', function(name, args)
    if name ~= 'CEventNetworkEntityDamage' or not Config.Evidence.blood.enabled then return end
    local ped = PlayerPedId()
    if args[1] ~= ped then return end
    local health = GetEntityHealth(ped)
    if lastHealth - health >= Config.Evidence.blood.minDamage then
        local pos = groundPos(GetEntityCoords(ped))
        TriggerServerEvent('ds_polizei:bleed', pos, StreetAt(pos))
    end
    lastHealth = health
end)

---------------------------------------------------------------------
-- Mit der Taschenlampe absuchen
---------------------------------------------------------------------
local function rotToDir(rot)
    local z, x = math.rad(rot.z), math.rad(rot.x)
    local cx = math.abs(math.cos(x))
    return vector3(-math.sin(z) * cx, math.cos(z) * cx, math.sin(x))
end

local function text3d(c, text, scale)
    local onScreen, sx, sy = World3dToScreen2d(c.x, c.y, c.z)
    if not onScreen then return end
    SetTextScale(scale or 0.3, scale or 0.3)
    SetTextFont(4)
    SetTextColour(255, 255, 255, 230)
    SetTextOutline()
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(sx, sy)
end

local collecting = false
local function collect(ev)
    if collecting then return end
    collecting = true
    if lib.progressBar({
        duration = Config.Evidence.pickupTime, label = 'Spur in Beweistüte sichern …', canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'amb@medic@standing@kneel@base', clip = 'base', flag = 1 },
    }) then
        local ok, msg = lib.callback.await('ds_polizei:collectEvidence', false, ev.id)
        Notify(msg or (ok and 'Gesichert.' or 'Fehlgeschlagen.'), ok and 'success' or 'error')
    end
    collecting = false
end

CreateThread(function()
    local cfg = Config.Evidence
    while true do
        local sleep = 500
        if OnDuty and next(Evidence) then
            local ped = PlayerPedId()
            if GetSelectedPedWeapon(ped) == flashlightHash and (not cfg.requireAiming or IsPlayerFreeAiming(PlayerId())) then
                sleep = 0
                local pedPos = GetEntityCoords(ped)
                local camPos = GetGameplayCamCoord()
                local dir = rotToDir(GetGameplayCamRot(2))
                local closest, closestDist = nil, cfg.pickupDistance

                for _, ev in pairs(Evidence) do
                    local p = vector3(ev.coords.x, ev.coords.y, ev.coords.z)
                    local dist = #(pedPos - p)
                    if dist <= cfg.viewDistance then
                        local to = p - camPos
                        local len = #to
                        local dot = len > 0 and ((to.x * dir.x + to.y * dir.y + to.z * dir.z) / len) or 1
                        -- im Lichtkegel (ca. 22°) oder direkt vor den Füßen
                        if dot > 0.925 or dist < 1.2 then
                            if ev.type == 'casing' then
                                DrawMarker(28, p.x, p.y, p.z + 0.03, 0, 0, 0, 0, 0, 0, 0.05, 0.05, 0.05, 230, 190, 60, 230, false, false, 2, false, nil, nil, false)
                                DrawMarker(25, p.x, p.y, p.z + 0.01, 0, 0, 0, 0, 0, 0, 0.35, 0.35, 0.35, 230, 190, 60, 90, false, false, 2, false, nil, nil, false)
                            elseif ev.type == 'projectile' then
                                -- Einschuss: kann an Wänden sitzen, daher ohne Bodenring
                                DrawMarker(28, p.x, p.y, p.z, 0, 0, 0, 0, 0, 0, 0.06, 0.06, 0.06, 196, 120, 70, 240, false, false, 2, false, nil, nil, false)
                                DrawMarker(28, p.x, p.y, p.z, 0, 0, 0, 0, 0, 0, 0.22, 0.22, 0.22, 196, 120, 70, 60, false, false, 2, false, nil, nil, false)
                            elseif ev.type == 'paint' then
                                local c = ev.rgb or { 200, 200, 200 }
                                DrawMarker(25, p.x, p.y, p.z + 0.01, 0, 0, 0, 0, 0, 0, 0.28, 0.28, 0.28, c[1], c[2], c[3], 220, false, false, 2, false, nil, nil, false)
                                DrawMarker(25, p.x, p.y, p.z + 0.01, 0, 0, 0, 0, 0, 0, 0.7, 0.7, 0.7, 255, 255, 255, 50, false, false, 2, false, nil, nil, false)
                            else
                                DrawMarker(25, p.x, p.y, p.z + 0.01, 0, 0, 0, 0, 0, 0, 0.55, 0.55, 0.55, 150, 10, 10, 170, false, false, 2, false, nil, nil, false)
                            end
                            if dist < 5.0 then text3d(vector3(p.x, p.y, p.z + 0.25), ev.label, 0.28) end
                            if dist <= closestDist then closest, closestDist = ev, dist end
                        end
                    end
                end

                if closest and not collecting then
                    local p = closest.coords
                    text3d(vector3(p.x, p.y, p.z + 0.45), '~b~[E]~w~ In Beweistüte sichern', 0.32)
                    if IsControlJustReleased(0, 38) then CreateThread(function() collect(closest) end) end
                end
            end
        end
        Wait(sleep)
    end
end)

---------------------------------------------------------------------
-- Labor: Laborterminal (NUI) – Beweistüten abgeben, Auswertungen verfolgen, Gutachten lesen, abholen
---------------------------------------------------------------------
local labOpen = false
local labProp = nil
local CLIP = { model = 'p_amb_clipboard_01', dict = 'missfam4', anim = 'base' }

local function overview()
    return lib.callback.await('ds_polizei:labOverview', false)
end

-- Klemmbrett: eigenes Prop statt GTA-Szenario (das Szenario lässt sein Klemmbrett beim Beenden fallen)
local function clipboardOn()
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return end
    lib.requestAnimDict(CLIP.dict)
    TaskPlayAnim(ped, CLIP.dict, CLIP.anim, 3.0, 3.0, -1, 49, 0, false, false, false)
    local model = lib.requestModel(CLIP.model)
    local c = GetEntityCoords(ped)
    labProp = CreateObject(model, c.x, c.y, c.z + 0.2, true, true, false)
    SetEntityCollision(labProp, false, false)
    AttachEntityToEntity(labProp, ped, GetPedBoneIndex(ped, 36029), 0.16, 0.08, 0.1, -130.0, -50.0, 0.0, true, true, false, true, 1, true)
    SetModelAsNoLongerNeeded(model)
end

local function clipboardOff()
    StopAnimTask(PlayerPedId(), CLIP.dict, CLIP.anim, 2.0)
    if labProp and DoesEntityExist(labProp) then
        DetachEntity(labProp, true, false)
        DeleteEntity(labProp)
    end
    labProp = nil
end

local closeLab

function OpenLab()
    if labOpen then return end
    local data = overview()
    if not data then return Notify('Labor nicht verfügbar.', 'error') end
    labOpen = true
    Nui('lab', data)
    SetNuiFocus(true, true)
    clipboardOn()
    -- Animation halten und Labor sauber schließen, wenn man weggeht, stirbt oder einsteigt
    local start = GetEntityCoords(PlayerPedId())
    CreateThread(function()
        while labOpen do
            local ped = PlayerPedId()
            if IsEntityDead(ped) or IsPedInAnyVehicle(ped, false) or #(GetEntityCoords(ped) - start) > 6.0 then
                Nui('labForceClose', {})
                closeLab()
                break
            end
            if labProp and not IsEntityPlayingAnim(ped, CLIP.dict, CLIP.anim, 3) then
                TaskPlayAnim(ped, CLIP.dict, CLIP.anim, 3.0, 3.0, -1, 49, 0, false, false, false)
            end
            Wait(500)
        end
    end)
end

closeLab = function()
    if not labOpen then return end
    labOpen = false
    if not MDTOpen then SetNuiFocus(false, false) end
    clipboardOff()
end

RegisterNUICallback('labClose', function(_, cb) closeLab() cb({}) end)
RegisterNUICallback('labRefresh', function(_, cb) cb(overview() or {}) end)
RegisterNUICallback('labSubmit', function(d, cb)
    local ok, msg = lib.callback.await('ds_polizei:labSubmit', false, d.slot)
    cb({ ok = ok, msg = msg, data = overview() })
end)
RegisterNUICallback('labRetrieve', function(d, cb)
    local ok, msg = lib.callback.await('ds_polizei:labRetrieve', false, d.id)
    cb({ ok = ok, msg = msg, data = overview() })
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then clipboardOff() end
end)
