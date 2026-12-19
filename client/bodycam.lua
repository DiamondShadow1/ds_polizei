-- Bodycam (Client): an/aus, Bilder aufnehmen, Markierungen, Live-Kamera für die Leitstelle

local CFG = Config.Bodycam
local bc = { on = false, recId = nil, recording = false, watched = false }
local live = nil
local pending, reqSeq = {}, 0

local function hud()
    Nui('bodycam', { type = 'self', enabled = CFG.enabled, on = bc.on, watched = bc.watched, recording = bc.recording })
end
BodycamHud = hud

function BodycamSet(on)
    if not CFG.enabled then return end
    local ok, recId, recording = lib.callback.await('ds_polizei:bodycamToggle', false, on)
    if not ok then return Notify(recId or 'Bodycam nicht verfügbar.', 'error') end
    bc.on = on
    bc.recId = on and recId or nil
    bc.recording = on and recording == true
    if not on then bc.watched = false end
    hud()
    if on then
        Notify(bc.recording and 'Bodycam eingeschaltet – Aufnahme läuft.' or 'Bodycam eingeschaltet (Live-Zugriff, Aufnahme nicht verfügbar).', 'inform', 4000)
    else
        Notify('Bodycam ausgeschaltet.', 'inform', 3000)
    end
end

function BodycamToggle()
    if not CFG.enabled then return end
    if not bc.on and not OnDuty then return Notify('Die Bodycam gibt es nur im Dienst.', 'error') end
    BodycamSet(not bc.on)
end

RegisterCommand(CFG.command, BodycamToggle, false)
RegisterNUICallback('bodycamToggle', function(_, cb) BodycamToggle() cb({}) end)
if CFG.key and CFG.key ~= '' then
    RegisterKeyMapping(CFG.command, 'Polizei: Bodycam an/aus', 'keyboard', CFG.key)
end

RegisterCommand(CFG.markCommand, function(_, args)
    if not bc.recording then return Notify('Es läuft keine Bodycam-Aufnahme.', 'error') end
    TriggerServerEvent('ds_polizei:bodycamMark', 'mark', table.concat(args, ' '))
    Notify('Markierung gesetzt.', 'success', 2000)
end, false)

AddEventHandler('ds_polizei:client:duty', function(state)
    if state and CFG.autoOnDuty then
        SetTimeout(1500, function() if OnDuty and not bc.on then BodycamSet(true) end end)
    elseif not state then
        bc.on, bc.recording, bc.watched, bc.recId = false, false, false, nil
        hud()
    end
end)

RegisterNetEvent('ds_polizei:bodycamRecId', function(recId) bc.recId = recId end)
RegisterNetEvent('ds_polizei:bodycamWatched', function(state)
    bc.watched = state
    hud()
end)
RegisterNetEvent('ds_polizei:bodycamList', function() Nui('bodycam', { type = 'list' }) end)

---------------------------------------------------------------------
-- Aufnahme: ein Bild alle paar Sekunden über screenshot-basic
---------------------------------------------------------------------
CreateThread(function()
    while true do
        if bc.on and bc.recording and GetResourceState('screenshot-basic') == 'started' then
            local recId = bc.recId
            local ok = pcall(function()
                exports['screenshot-basic']:requestScreenshot({ encoding = 'jpg', quality = CFG.quality }, function(data)
                    if bc.on and bc.recId == recId and type(data) == 'string' then
                        TriggerLatentServerEvent('ds_polizei:bodycamFrame', CFG.uploadRate, recId, data, StreetAt(GetEntityCoords(PlayerPedId())))
                    end
                end)
            end)
            if not ok then bc.recording = false hud() end
            Wait(CFG.interval)
        else
            Wait(1000)
        end
    end
end)

-- Schussabgabe automatisch markieren
CreateThread(function()
    local last = 0
    while true do
        local ped = PlayerPedId()
        if bc.recording and IsPedArmed(ped, 4) then
            Wait(0)
            if IsPedShooting(ped) and GetGameTimer() - last > 4000 then
                last = GetGameTimer()
                TriggerServerEvent('ds_polizei:bodycamMark', 'shot', GetWeaponInfo(GetSelectedPedWeapon(ped)).label)
            end
        else
            Wait(500)
        end
    end
end)

---------------------------------------------------------------------
-- Einzelbilder für das Abspielen im MDT
---------------------------------------------------------------------
RegisterNUICallback('bcFrame', function(d, cb)
    reqSeq = reqSeq + 1
    local id = reqSeq
    pending[id] = cb
    TriggerServerEvent('ds_polizei:bodycamReq', d.id, d.idx, id)
    SetTimeout(20000, function()
        if pending[id] then pending[id]({}) pending[id] = nil end
    end)
end)

RegisterNetEvent('ds_polizei:bodycamData', function(reqId, data)
    local cb = pending[reqId]
    if cb then pending[reqId] = nil cb({ data = data }) end
end)

---------------------------------------------------------------------
-- Live-Kamera (läuft auf dem Rechner der Leitstelle)
---------------------------------------------------------------------
local function stopLive(reason)
    if not live then return end
    live.stop = true
    live = nil
    RenderScriptCams(false, false, 0, true, true)
    ClearFocus()
    ClearTimecycleModifier()
    TriggerServerEvent('ds_polizei:bodycamLiveStop')
    Nui('bodycam', { type = 'liveEnd' })
    if MDTOpen then SetNuiFocus(true, true) else SetNuiFocus(false, false) end
    if reason then Notify(reason, 'inform', 4000) end
end

local function startLive(info)
    if live then live.stop = true end
    local session = { target = info.src, list = info.list or {}, info = info }
    live = session
    Nui('bodycam', { type = 'liveStart', callsign = info.callsign, name = info.name })
    SetNuiFocus(true, false)

    CreateThread(function()
        -- warten, bis der Beamte bei uns gestreamt ist
        local player, t = -1, GetGameTimer()
        while not session.stop and GetGameTimer() - t < 8000 do
            player = GetPlayerFromServerId(session.target)
            if player ~= -1 and DoesEntityExist(GetPlayerPed(player)) then break end
            Wait(100)
        end
        if session.stop then return end
        if player == -1 then return stopLive('Die Bodycam ist gerade nicht erreichbar.') end

        local cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
        SetCamFov(cam, 80.0)
        RenderScriptCams(true, false, 0, true, true)
        if CFG.timecycle and CFG.timecycle ~= '' then
            SetTimecycleModifier(CFG.timecycle)
            SetTimecycleModifierStrength(0.55)
        end
        local focusPed = 0
        while not session.stop do
            local ped = GetPlayerPed(player)
            if not DoesEntityExist(ped) then
                player = GetPlayerFromServerId(session.target)
                if player == -1 then break end
                ped = GetPlayerPed(player)
            end
            if ped ~= focusPed then SetFocusEntity(ped) focusPed = ped end
            local DASH = Config.Streife and Config.Streife.Dashcam
            local veh = (DASH and DASH.enabled ~= false and DASH.liveInVehicle ~= false) and GetVehiclePedIsIn(ped, false) or 0
            if veh ~= 0 then
                -- Dashcam: Frontkamera im Streifenwagen
                local o = DASH.offset or vec3(0.0, 0.55, 0.62)
                local p = GetOffsetFromEntityInWorldCoords(veh, o.x, o.y, o.z)
                local vr = GetEntityRotation(veh, 2)
                SetCamCoord(cam, p.x, p.y, p.z)
                SetCamRot(cam, vr.x - 4.0, vr.y, vr.z, 2)
            else
                local pos = GetPedBoneCoords(ped, 24818, 0.0, 0.0, 0.0)
                local hdg = GetEntityHeading(ped)
                local r = math.rad(hdg)
                SetCamCoord(cam, pos.x - math.sin(r) * 0.32, pos.y + math.cos(r) * 0.32, pos.z + 0.04)
                SetCamRot(cam, -6.0, 0.0, hdg, 2)
            end
            HideHudAndRadarThisFrame()
            Wait(0)
        end
        DestroyCam(cam, false)
        if live == session then stopLive('Verbindung zur Bodycam verloren.') end
    end)
end

local function requestLive(src)
    local res = lib.callback.await('ds_polizei:action', false, 'bodycamLive', { src = src })
    if res and res.ok then startLive(res.data) end
    return res
end

RegisterNUICallback('bcLive', function(d, cb)
    cb(requestLive(tonumber(d.src)) or { ok = false, error = 'Keine Antwort' })
end)

RegisterNUICallback('bcLiveCtl', function(d, cb)
    cb({})
    if not live then return end
    if d.action == 'stop' then return stopLive() end
    local res = lib.callback.await('ds_polizei:action', false, 'bodycamActive', {})
    local list = res and res.ok and res.data or {}
    local others = {}
    for _, u in ipairs(list) do if u.src ~= GetPlayerServerId(PlayerId()) then others[#others + 1] = u end end
    if #others == 0 then return end
    local idx = 1
    for i, u in ipairs(others) do if u.src == live.target then idx = i end end
    idx = d.action == 'next' and (idx % #others + 1) or ((idx - 2) % #others + 1)
    requestLive(others[idx].src)
end)

RegisterNetEvent('ds_polizei:bodycamLiveEnded', function(reason) stopLive(reason) end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and live then
        RenderScriptCams(false, false, 0, true, true)
        ClearFocus()
        ClearTimecycleModifier()
    end
end)

exports('IsBodycamOn', function() return bc.on end)
