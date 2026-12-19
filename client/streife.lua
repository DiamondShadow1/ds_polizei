-- Streifen-Paket (5.4.0) – Client: Tests, Nagelband, Absperrungen, Verwahrung, Dashcam-Automatik,
-- Fahndungsplakate, Metalldetektor
local S = Config.Streife or {}
local function on(k) return S[k] and S[k].enabled ~= false end

local function sid(ped) local p = NetworkGetPlayerIndexFromPed(ped) return p ~= -1 and GetPlayerServerId(p) or nil end
local function hasItem(name)
    if not name then return true end
    local ok, n = pcall(function() return OXI:Search('count', name) end)
    return ok and (tonumber(n) or 0) > 0
end
local function loadModel(m)
    local h = type(m) == 'number' and m or joaat(m)
    if not IsModelInCdimage(h) then return nil end
    RequestModel(h)
    local t = GetGameTimer()
    while not HasModelLoaded(h) and GetGameTimer() - t < 5000 do Wait(10) end
    return HasModelLoaded(h) and h or nil
end
local function progress(label, ms, dict, clip, flag)
    return lib.progressBar({ duration = ms, label = label, canCancel = true, disable = { move = true, car = true, combat = true },
        anim = dict and { dict = dict, clip = clip, flag = flag or 49 } or nil })
end
local stTextVal
local function textUI(key, text)
    if text then
        if key ~= CurrentStText or text ~= stTextVal then lib.showTextUI(text, { position = 'left-center' }) CurrentStText, stTextVal = key, text end
    elseif CurrentStText == key then
        lib.hideTextUI() CurrentStText, stTextVal = nil, nil
    end
end
local function draw3D(c, text)
    local onScreen, x, y = World3dToScreen2d(c.x, c.y, c.z)
    if not onScreen then return end
    SetTextScale(0.36, 0.36) SetTextFont(4) SetTextCentre(true) SetTextOutline()
    SetTextColour(255, 255, 255, 230)
    BeginTextCommandDisplayText('STRING') AddTextComponentSubstringPlayerName(text) EndTextCommandDisplayText(x, y)
end
local WorldProps = {}
local function fmt2(n) return (('%.2f'):format(n)):gsub('%.', ',') end

---------------------------------------------------------------------
-- 1) ALKOHOL- UND DROGENTEST
---------------------------------------------------------------------
local T = S.Test or {}

lib.callback.register('ds_polizei:stConsent', function(kind, who, secs)
    local done = false
    SetTimeout((secs or 15) * 1000, function() if not done then lib.closeAlertDialog() end end)
    local r = lib.alertDialog({
        header = kind == 'drug' and 'Drogenschnelltest' or 'Atemalkoholtest',
        content = ('**%s** möchte bei dir einen %s durchführen.\n\nWillst du mitmachen? Eine Verweigerung wird vermerkt.'):format(
            who or 'Ein Beamter', kind == 'drug' and 'Drogenschnelltest (Speichel)' or 'Atemalkoholtest'),
        centered = true, cancel = true, labels = { confirm = 'Mitmachen', cancel = 'Verweigern' },
    })
    done = true
    return r == 'confirm'
end)

local function doTest(ped, kind)
    local target = sid(ped)
    if not target then return end
    Notify(kind == 'drug' and 'Drogenschnelltest angeboten …' or 'Atemalkoholtest angeboten …', 'inform', 3000)
    local ok, msg, res = lib.callback.await('ds_polizei:stTest', false, target, kind)
    if not ok then return Notify(msg or 'Fehlgeschlagen.', 'error') end
    if res.refused then
        local r = lib.alertDialog({ header = 'Test verweigert', centered = true, cancel = true,
            content = ('**%s** hat den %s verweigert.\n\nTipp: Eine Blutprobe kann im Krankenhaus angeordnet werden.'):format(res.name, kind == 'drug' and 'Drogenschnelltest' or 'Atemalkoholtest'),
            labels = { confirm = 'In Akte vermerken', cancel = 'Schließen' } })
        if r == 'confirm' then local s, m = lib.callback.await('ds_polizei:stTestSave', false) Notify(m, s and 'success' or 'error') end
        return
    end
    if not progress(kind == 'drug' and 'Speichelprobe wird ausgewertet …' or 'Messung läuft – Person pustet …', kind == 'drug' and 6000 or 4000,
        'amb@code_human_police_investigate@idle_a', 'idle_b') then return end
    ClearPedTasks(PlayerPedId())
    local content
    if kind == 'drug' then
        content = #res.positive > 0
            and ('### 🔴 POSITIV\n\n%s\n\n_Testperson: %s_'):format(table.concat((function() local t = {} for _, p in ipairs(res.positive) do t[#t + 1] = '- **' .. p .. '**' end return t end)(), '\n'), res.name)
            or ('### 🟢 NEGATIV\n\nKeine der getesteten Substanzen nachweisbar.\n\n_Testperson: %s_'):format(res.name)
    else
        content = ('# %s ‰\n\n%s\n\n_Testperson: %s · Grenzwert %s ‰_'):format(fmt2(res.value),
            res.over and '🔴 **Über dem Grenzwert**' or '🟢 Unter dem Grenzwert', res.name, fmt2(res.limit))
    end
    local r = lib.alertDialog({ header = kind == 'drug' and 'Drogenschnelltest – Ergebnis' or 'Atemalkohol – Messergebnis',
        content = content, centered = true, cancel = true, labels = { confirm = 'In Akte vermerken', cancel = 'Schließen' } })
    if r == 'confirm' then local s, m = lib.callback.await('ds_polizei:stTestSave', false) Notify(m, s and 'success' or 'error') end
end

CreateThread(function()
    while not IARegister do Wait(100) end
    if on('Test') then
        IARegister('person', { name = 'alcotest', label = 'Atemalkoholtest', icon = 'wind',
            show = function() return hasItem(T.alcoholItem) end, run = function(ped) doTest(ped, 'alc') end })
        IARegister('person', { name = 'drugtest', label = 'Drogenschnelltest', icon = 'flask-vial',
            show = function() return hasItem(T.drugItem) end, run = function(ped) doTest(ped, 'drug') end })
    end
    if on('Impound') then
        IARegister('vehicle', { name = 'impound', label = 'Sicherstellen (Verwahrung)', icon = 'truck-pickup',
            show = function() return OnDuty == true end, run = function(veh) ImpoundVehicle(veh) end })
    end
end)

---------------------------------------------------------------------
-- 2) NAGELBAND
---------------------------------------------------------------------
local SP = S.Spikes or {}
local Spikes = {}       -- id -> { data, obj, min, max }
local WHEELS = { { 'wheel_lf', 0 }, { 'wheel_rf', 1 }, { 'wheel_lm1', 2 }, { 'wheel_rm1', 3 }, { 'wheel_lr', 4 }, { 'wheel_rr', 5 } }

local function spawnSpike(d)
    local h = loadModel(SP.prop or 'p_ld_stinger_s')
    if not h then return end
    local obj = CreateObject(h, d.coords.x, d.coords.y, d.coords.z, false, false, false)
    SetEntityHeading(obj, d.heading)
    PlaceObjectOnGroundProperly(obj)
    FreezeEntityPosition(obj, true)
    SetEntityCollision(obj, false, false)
    local mn, mx = GetModelDimensions(h)
    Spikes[d.id] = { data = d, obj = obj, min = mn, max = mx }
end

RegisterNetEvent('ds_polizei:stSpikeAdd', function(d) if on('Spikes') then spawnSpike(d) end end)
RegisterNetEvent('ds_polizei:stSpikeDel', function(id)
    local s = Spikes[id]
    if s then if DoesEntityExist(s.obj) then DeleteEntity(s.obj) end Spikes[id] = nil end
end)

exports('useSpikes', function()
    if not on('Spikes') then return end
    if SP.onlyPolice ~= false and not OnDuty then return Notify('Nur im Dienst.', 'error') end
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return Notify('Steig erst aus.', 'error') end
    if not progress('Nagelband auslegen …', 2500, 'amb@medic@standing@kneel@base', 'base') then return end
    ClearPedTasks(ped)
    local c = GetOffsetFromEntityInWorldCoords(ped, 0.0, 2.2, -0.9)
    TriggerServerEvent('ds_polizei:stSpikePlace', vector3(c.x, c.y, c.z), GetEntityHeading(ped))
end)

-- Reifen platzen lassen (nur der Fahrer prüft sein eigenes Fahrzeug)
CreateThread(function()
    while true do
        local wait = 500
        if next(Spikes) then
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
                local vp = GetEntityCoords(veh)
                for _, s in pairs(Spikes) do
                    if #(vp - s.data.coords) < 30.0 then
                        wait = 0
                        for _, w in ipairs(WHEELS) do
                            local bone = GetEntityBoneIndexByName(veh, w[1])
                            if bone ~= -1 and not IsVehicleTyreBurst(veh, w[2], false) then
                                local wp = GetWorldPositionOfEntityBone(veh, bone)
                                local l = GetOffsetFromEntityGivenWorldCoords(s.obj, wp.x, wp.y, wp.z)
                                if l.x >= s.min.x - 0.15 and l.x <= s.max.x + 0.15 and l.y >= s.min.y - 0.15 and l.y <= s.max.y + 0.15 and math.abs(l.z) < 1.2 then
                                    SetVehicleTyreBurst(veh, w[2], false, 1000.0)
                                end
                            end
                        end
                    end
                end
            end
        end
        Wait(wait)
    end
end)

---------------------------------------------------------------------
-- 3) ABSPERRUNGEN
---------------------------------------------------------------------
local BA = S.Barriers or {}
local Barriers = {}     -- id -> { obj, zone, data }

local function spawnBarrier(d)
    local h = loadModel(d.model)
    if not h then return end
    local obj = CreateObject(h, d.coords.x, d.coords.y, d.coords.z, false, false, false)
    SetEntityHeading(obj, d.heading)
    PlaceObjectOnGroundProperly(obj)
    FreezeEntityPosition(obj, true)
    local zone = AddRoadNodeSpeedZone(d.coords.x, d.coords.y, d.coords.z, BA.slowRadius or 25.0, BA.slowSpeed or 4.0, false)
    Barriers[d.id] = { obj = obj, zone = zone, data = d }
end

RegisterNetEvent('ds_polizei:stBarrierAdd', function(d) if on('Barriers') then spawnBarrier(d) end end)
RegisterNetEvent('ds_polizei:stBarrierDel', function(id)
    local b = Barriers[id]
    if not b then return end
    if DoesEntityExist(b.obj) then DeleteEntity(b.obj) end
    if b.zone then RemoveRoadNodeSpeedZone(b.zone) end
    Barriers[id] = nil
end)

local placing = false
local function raycastFront(dist)
    local cam = GetGameplayCamCoord()
    local rot = GetGameplayCamRot(2)
    local rx, rz = math.rad(rot.x), math.rad(rot.z)
    local dir = vector3(-math.sin(rz) * math.abs(math.cos(rx)), math.cos(rz) * math.abs(math.cos(rx)), math.sin(rx))
    local to = cam + dir * dist
    local ray = StartExpensiveSynchronousShapeTestLosProbe(cam.x, cam.y, cam.z, to.x, to.y, to.z, 1 + 16, PlayerPedId(), 7)
    local _, hit, pos = GetShapeTestResult(ray)
    if hit == 1 then return pos end
    return GetOffsetFromEntityInWorldCoords(PlayerPedId(), 0.0, 3.0, -0.9)
end

local function placeMode(index)
    local obj = BA.objects[index]
    local h = loadModel(obj.model)
    if not h then return Notify('Dieses Objekt gibt es nicht.', 'error') end
    placing = true
    local ped = PlayerPedId()
    local heading = GetEntityHeading(ped)
    local pos = GetEntityCoords(ped)
    local ghost = CreateObject(h, pos.x, pos.y, pos.z, false, false, false)
    SetEntityAlpha(ghost, 160, false) SetEntityCollision(ghost, false, false) FreezeEntityPosition(ghost, true)
    lib.showTextUI(('[E] Aufstellen · [Mausrad/←→] Drehen · [⌫] Fertig\n%s'):format(obj.label), { position = 'left-center' })
    while placing do
        local p = raycastFront(8.0)
        if #(p - GetEntityCoords(ped)) > 7.0 then p = GetOffsetFromEntityInWorldCoords(ped, 0.0, 3.0, -0.9) end
        SetEntityCoords(ghost, p.x, p.y, p.z, false, false, false, false)
        PlaceObjectOnGroundProperly(ghost)
        SetEntityHeading(ghost, heading)
        DisableControlAction(0, 14, true) DisableControlAction(0, 15, true) DisableControlAction(0, 24, true) DisableControlAction(0, 25, true)
        if IsDisabledControlPressed(0, 14) or IsControlPressed(0, 175) then heading = heading - 3.0 end
        if IsDisabledControlPressed(0, 15) or IsControlPressed(0, 174) then heading = heading + 3.0 end
        if IsControlJustPressed(0, 38) then
            local c = GetEntityCoords(ghost)
            TriggerServerEvent('ds_polizei:stBarrierPlace', index, vector3(c.x, c.y, c.z), heading)
            PlaySoundFrontend(-1, 'PICK_UP', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
        end
        if IsControlJustPressed(0, 177) or IsPedInAnyVehicle(ped, false) or not OnDuty then placing = false end
        Wait(0)
    end
    DeleteEntity(ghost)
    lib.hideTextUI()
end

local function barrierMenu()
    if not on('Barriers') then return end
    if not OnDuty then return Notify('Nur im Dienst.', 'error') end
    local opts = {}
    for i, o in ipairs(BA.objects or {}) do
        opts[#opts + 1] = { title = o.label, icon = o.icon or 'road-barrier', onSelect = function() CreateThread(function() placeMode(i) end) end }
    end
    opts[#opts + 1] = { title = 'Alle meine Absperrungen abbauen', icon = 'trash', onSelect = function() TriggerServerEvent('ds_polizei:stBarrierClearMine') end }
    lib.registerContext({ id = 'ds_pol_barrier', title = 'Absperrung aufstellen', options = opts })
    lib.showContext('ds_pol_barrier')
end
if on('Barriers') then RegisterCommand(BA.command or 'absperren', barrierMenu, false) end

---------------------------------------------------------------------
-- Einsammeln / Abbauen in der Nähe ([E])
---------------------------------------------------------------------
CreateThread(function()
    while true do
        local wait = 600
        local ped = PlayerPedId()
        if not placing and not IsPedInAnyVehicle(ped, false) and (OnDuty or SP.onlyPolice == false) then
            local pc = GetEntityCoords(ped)
            local spike, bar
            for id, s in pairs(Spikes) do if #(pc - s.data.coords) < 2.5 then spike = id break end end
            if not spike and OnDuty then
                for id, b in pairs(Barriers) do if #(pc - b.data.coords) < 1.8 then bar = id break end end
            end
            if spike then
                wait = 0
                textUI('spike', '[E] Nagelband einsammeln')
                if IsControlJustPressed(0, 38) then TriggerServerEvent('ds_polizei:stSpikeTake', spike) end
            elseif bar then
                wait = 0
                textUI('spike', '[E] Absperrung abbauen')
                if IsControlJustPressed(0, 38) then TriggerServerEvent('ds_polizei:stBarrierDel', bar) end
            else
                textUI('spike', nil)
            end
        else
            textUI('spike', nil)
        end
        Wait(wait)
    end
end)

---------------------------------------------------------------------
-- 5) VERWAHRUNG
---------------------------------------------------------------------
local IM = S.Impound or {}

function ImpoundVehicle(veh)
    local plate = (GetVehicleNumberPlateText(veh) or ''):gsub('^%s+', ''):gsub('%s+$', '')
    local model = GetLabelText(GetDisplayNameFromVehicleModel(GetEntityModel(veh)))
    local r = lib.inputDialog(('Fahrzeug %s sicherstellen'):format(plate), {
        { type = 'input', label = 'Grund', placeholder = 'z. B. Falschparken, Beweismittel, Fahren ohne Fahrerlaubnis', required = true, max = 200 },
        { type = 'number', label = 'Gebühr für die Herausgabe ($)', default = IM.fee or 750, min = 0, max = IM.feeMax or 25000 },
    })
    if not r then return end
    if not progress('Abschleppdienst wird gerufen …', IM.time or 8000, 'amb@world_human_clipboard@male@base', 'base') then return end
    ClearPedTasks(PlayerPedId())
    if not DoesEntityExist(veh) then return Notify('Das Fahrzeug ist weg.', 'error') end
    local ok, msg = lib.callback.await('ds_polizei:stImpound', false, VehToNet(veh), plate, model, r[1], r[2])
    Notify(msg or (ok and 'Sichergestellt.' or 'Fehlgeschlagen.'), ok and 'success' or 'error')
end

local function spawnReleased(d)
    local props = d.props or {}
    local h = loadModel(props.model or 'blista')
    if not h then return Notify('Fahrzeugmodell nicht gefunden.', 'error') end
    local s = d.spawn
    if IsAnyVehicleNearPoint(s.x, s.y, s.z, 3.0) then
        Notify('Der Abholplatz ist gerade belegt – kurz warten.', 'error')
        local t = GetGameTimer()
        while IsAnyVehicleNearPoint(s.x, s.y, s.z, 3.0) and GetGameTimer() - t < 15000 do Wait(500) end
    end
    local veh = CreateVehicle(h, s.x, s.y, s.z, s.w, true, false)
    SetVehicleOnGroundProperly(veh)
    pcall(function() lib.setVehicleProperties(veh, props) end)
    SetVehicleNumberPlateText(veh, d.plate)
    SetEntityAsMissionEntity(veh, true, true)
    TaskWarpPedIntoVehicle(PlayerPedId(), veh, -1)
    Notify(('Dein Fahrzeug %s steht bereit.'):format(d.plate), 'success')
end

local function lotMenu()
    local list = lib.callback.await('ds_polizei:stImpoundMine', false) or {}
    if #list == 0 then return Notify('Von dir ist hier kein Fahrzeug verwahrt.', 'inform') end
    local opts = {}
    for _, v in ipairs(list) do
        local fee = v.status == 'freigegeben' and 0 or (v.gebuehr or 0)
        opts[#opts + 1] = { title = ('%s · %s'):format(v.plate, v.model or ''), icon = 'car',
            description = ('Grund: %s\nGebühr: %s'):format(v.grund or '–', fee > 0 and (fee .. ' $') or 'keine (freigegeben)'),
            onSelect = function()
                local ok, msg, d = lib.callback.await('ds_polizei:stImpoundRelease', false, v.id)
                if not ok then return Notify(msg or 'Fehlgeschlagen.', 'error') end
                spawnReleased(d)
            end }
    end
    lib.registerContext({ id = 'ds_pol_lot', title = IM.lot.label, options = opts })
    lib.showContext('ds_pol_lot')
end

CreateThread(function()
    if not on('Impound') or not IM.lot then return end
    local c = IM.lot.coords
    if IM.lot.blip then
        local b = AddBlipForCoord(c.x, c.y, c.z)
        SetBlipSprite(b, IM.lot.blip.sprite or 68) SetBlipColour(b, IM.lot.blip.color or 38) SetBlipScale(b, IM.lot.blip.scale or 0.8)
        SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING') AddTextComponentSubstringPlayerName(IM.lot.label) EndTextCommandSetBlipName(b)
    end
    while true do
        local wait = 1000
        local d = #(GetEntityCoords(PlayerPedId()) - c)
        if d < 20.0 then
            wait = 0
            DrawMarker(36, c.x, c.y, c.z + 0.2, 0, 0, 0, 0, 0, 0, 0.6, 0.6, 0.6, 40, 140, 255, 160, false, true, 2, false, nil, nil, false)
            if d < 2.0 then
                textUI('lot', '[E] Verwahrte Fahrzeuge')
                if IsControlJustPressed(0, 38) then lotMenu() end
            else textUI('lot', nil) end
        else textUI('lot', nil) end
        Wait(wait)
    end
end)

---------------------------------------------------------------------
-- 6) DASHCAM: Blaulicht → Aufnahme startet automatisch
---------------------------------------------------------------------
CreateThread(function()
    if not on('Dashcam') or not S.Dashcam.autoOnSiren then return end
    local last = false
    while true do
        Wait(1000)
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        local siren = OnDuty == true and veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped and IsVehicleSirenOn(veh)
        if siren and not last then
            local isOn = false
            pcall(function() isOn = exports[GetCurrentResourceName()]:IsBodycamOn() end)
            if not isOn and BodycamSet then BodycamSet(true) Wait(1500) end
            TriggerServerEvent('ds_polizei:bodycamMark', 'mark', 'Blaulicht an (Dashcam)')
        end
        last = siren
    end
end)

---------------------------------------------------------------------
-- 8) FAHNDUNGSPLAKATE
---------------------------------------------------------------------
local PO = S.Posters or {}
local posterCount = 0
RegisterNetEvent('ds_polizei:stPosterCount', function(n) posterCount = tonumber(n) or 0 end)

local function openPosters(i)
    local d = lib.callback.await('ds_polizei:stPostersPublic', false, i)
    if not d then return end
    Nui('posters', d)
    SetNuiFocus(true, true)
end

CreateThread(function()
    if not on('Posters') then return end
    posterCount = lib.callback.await('ds_polizei:stPosterCount', false) or 0
    local h = PO.prop and PO.prop ~= '' and loadModel(PO.prop) or nil
    for _, b in ipairs(PO.boards or {}) do
        if h then
            local o = CreateObject(h, b.coords.x, b.coords.y, b.coords.z - 1.0, false, false, false)
            PlaceObjectOnGroundProperly(o) FreezeEntityPosition(o, true)
            WorldProps[#WorldProps + 1] = o
            if b.heading then SetEntityHeading(o, b.heading) end
        end
    end
    while true do
        local wait = 1000
        local pc = GetEntityCoords(PlayerPedId())
        local close
        for i, b in ipairs(PO.boards or {}) do
            local d = #(pc - b.coords)
            if d < 15.0 then
                wait = 0
                draw3D(b.coords + vector3(0, 0, 1.1), posterCount > 0 and ('~r~GESUCHT~w~  (%d)'):format(posterCount) or 'Fahndungsplakate')
                if d < 2.0 then close = i end
            end
        end
        if close then
            textUI('poster', '[E] Fahndungsplakate ansehen')
            if IsControlJustPressed(0, 38) then openPosters(close) end
        else textUI('poster', nil) end
        Wait(wait)
    end
end)

---------------------------------------------------------------------
-- 9) METALLDETEKTOR
---------------------------------------------------------------------
local DE = S.Detector or {}
local flash = {}

RegisterNetEvent('ds_polizei:stDetectorFx', function(gate, alarm)
    local g = (DE.gates or {})[gate]
    if not g or #(GetEntityCoords(PlayerPedId()) - g.coords) > 30.0 then return end
    PlaySoundFromCoord(-1, alarm and 'CHECKPOINT_MISSED' or 'CHECKPOINT_NORMAL', g.coords.x, g.coords.y, g.coords.z, 'HUD_MINI_GAME_SOUNDSET', false, 15, false)
    if alarm then
        CreateThread(function()
            for _ = 1, 3 do PlaySoundFromCoord(-1, 'Beep_Red', g.coords.x, g.coords.y, g.coords.z, 'DLC_HEIST_HACKING_SNAKE_SOUNDS', false, 15, false) Wait(350) end
        end)
    end
    flash[gate] = { until_ = GetGameTimer() + 1800, alarm = alarm }
end)

CreateThread(function()
    if not on('Detector') then return end
    local h = DE.prop and DE.prop ~= '' and loadModel(DE.prop) or nil
    for _, g in ipairs(DE.gates or {}) do
        if h then
            local o = CreateObject(h, g.coords.x, g.coords.y, g.coords.z - 1.0, false, false, false)
            SetEntityHeading(o, g.heading or 0.0) PlaceObjectOnGroundProperly(o) FreezeEntityPosition(o, true)
            WorldProps[#WorldProps + 1] = o
        end
    end
    local inside = {}
    while true do
        local wait = 500
        local ped = PlayerPedId()
        local pc = GetEntityCoords(ped)
        for i, g in ipairs(DE.gates or {}) do
            local d = #(pc - g.coords)
            if d < 10.0 then wait = 0 end
            local f = flash[i]
            if f and GetGameTimer() < f.until_ then
                DrawLightWithRange(g.coords.x, g.coords.y, g.coords.z + 1.2, f.alarm and 255 or 0, f.alarm and 0 or 255, 0, 3.0, 4.0)
            end
            local now = d < (DE.radius or 0.9) and not IsPedInAnyVehicle(ped, false)
            if now and not inside[i] then TriggerServerEvent('ds_polizei:stDetector', i) end
            inside[i] = now
        end
        Wait(wait)
    end
end)

---------------------------------------------------------------------
-- Beim Join: Nagelbänder und Absperrungen holen
---------------------------------------------------------------------
CreateThread(function()
    Wait(3000)
    local st = lib.callback.await('ds_polizei:stState', false) or {}
    for _, d in pairs(st.spikes or {}) do if not Spikes[d.id] and on('Spikes') then spawnSpike(d) end end
    for _, d in pairs(st.barriers or {}) do if not Barriers[d.id] and on('Barriers') then spawnBarrier(d) end end
end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    for _, s in pairs(Spikes) do if DoesEntityExist(s.obj) then DeleteEntity(s.obj) end end
    for _, b in pairs(Barriers) do if DoesEntityExist(b.obj) then DeleteEntity(b.obj) end if b.zone then RemoveRoadNodeSpeedZone(b.zone) end end
    for _, o in ipairs(WorldProps) do if DoesEntityExist(o) then DeleteEntity(o) end end
    if CurrentStText then lib.hideTextUI() end
end)
