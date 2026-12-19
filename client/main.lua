-- Kern (Client): Jobstatus, MDT öffnen/schließen, Tablet-Prop, NUI-Brücke
-- Framework-Teile (ESX, Benachrichtigungen) stehen in client/bridge.lua
if not IsPolice then
    -- client/bridge.lua wurde nicht geladen (meist: fxmanifest geändert, aber kein "refresh" in der Server-Konsole)
    print('^1[ds_polizei] client/bridge.lua fehlt oder wurde nicht geladen. In der Server-Konsole "refresh" und danach "ensure ds_polizei" eingeben.^0')
    ESX = ESX or exports['es_extended']:getSharedObject()
    PlayerData = PlayerData or ESX.GetPlayerData() or {}
    function IsPolice() return PlayerData.job and Config.Jobs[PlayerData.job.name] ~= nil end
    function Notify(msg, ntype, duration) lib.notify({ title = Config.OrgShort, description = msg, type = ntype or 'inform', duration = duration or 5000 }) end
end
if not Locale then
    -- shared/locale.lua wurde nicht geladen (meist: neue Version eingespielt, aber kein "refresh" in der Server-Konsole)
    print('^1[ds_polizei] shared/locale.lua wurde nicht geladen. In der Server-Konsole "refresh" und danach "ensure ds_polizei" eingeben (oder Server neu starten). Bis dahin laufen alle Texte auf Deutsch.^0')
    Locale = { lang = 'de', dicts = {}, memo = {}, Languages = { { code = 'de', label = 'Deutsch' } } }
    function Locale.Load(l) Locale.dicts[l] = Locale.dicts[l] or { exact = {}, patterns = {}, raw = {} } return Locale.dicts[l] end
    function Locale.Translate(s) return s end
    function Locale.Set() end
    function Locale.SetPlayer() end
    T = T or function(s, ...) if select('#', ...) > 0 then return s:format(...) end return s end
end
OnDuty = LocalPlayer.state.ds_duty == true
MDTOpen = false
NuiReady = false

local tabletObj, consoleMode = nil, nil

function Nui(msgType, data)
    SendNUIMessage({ type = msgType, data = data })
end

function StreetAt(coords)
    local s1, s2 = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
    local a, b = GetStreetNameFromHashKey(s1), s2 ~= 0 and GetStreetNameFromHashKey(s2) or nil
    local zone = GetLabelText(GetNameOfZone(coords.x, coords.y, coords.z))
    local street = (b and b ~= '') and (a .. ' / ' .. b) or a
    if zone and zone ~= 'NULL' and zone ~= '' then street = street .. ', ' .. zone end
    return street
end

AddStateBagChangeHandler('ds_duty', ('player:%s'):format(GetPlayerServerId(PlayerId())), function(_, _, value)
    OnDuty = value == true
end)

RegisterNetEvent('ds_polizei:dutyChanged', function(state, start)
    OnDuty = state
    Nui('duty', { onDuty = state, start = start })
    TriggerEvent('ds_polizei:client:duty', state)
    if not state and MDTOpen and not consoleMode then CloseMDT() end
end)

---------------------------------------------------------------------
-- Tablet-Prop & Animation
---------------------------------------------------------------------
local function startTabletAnim()
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then
        -- Im Fahrzeug nur das Prop (Animation würde mit dem Sitz kollidieren)
    else
        lib.requestAnimDict(Config.MDT.animDict)
        TaskPlayAnim(ped, Config.MDT.animDict, Config.MDT.anim, 3.0, 3.0, -1, 49, 0, false, false, false)
    end
    local model = lib.requestModel(Config.MDT.prop)
    local c = GetEntityCoords(ped)
    tabletObj = CreateObject(model, c.x, c.y, c.z + 0.2, true, true, false)
    SetEntityCollision(tabletObj, false, false)
    AttachEntityToEntity(tabletObj, ped, GetPedBoneIndex(ped, 60309), 0.03, 0.002, -0.0, 10.0, 160.0, 0.0, true, false, false, false, 2, true)
    SetModelAsNoLongerNeeded(model)
end

local function stopTabletAnim()
    local ped = PlayerPedId()
    StopAnimTask(ped, Config.MDT.animDict, Config.MDT.anim, 2.0)
    if tabletObj and DoesEntityExist(tabletObj) then
        DetachEntity(tabletObj, true, false)
        DeleteEntity(tabletObj)
    end
    tabletObj = nil
end

-- Animation halten, falls etwas sie abbricht
CreateThread(function()
    while true do
        if MDTOpen and tabletObj then
            local ped = PlayerPedId()
            if not IsPedInAnyVehicle(ped, false) and not IsEntityPlayingAnim(ped, Config.MDT.animDict, Config.MDT.anim, 3) then
                TaskPlayAnim(ped, Config.MDT.animDict, Config.MDT.anim, 3.0, 3.0, -1, 49, 0, false, false, false)
            end
            Wait(500)
        else
            Wait(1000)
        end
    end
end)

---------------------------------------------------------------------
-- Öffnen / Schließen
---------------------------------------------------------------------
function OpenMDT(consoleIndex)
    if MDTOpen then return end
    if not IsPolice() then return Notify('Das MDT ist nur für Polizeibeamte.', 'error') end
    if not consoleIndex then
        if Config.MDT.requireDuty and not OnDuty then return Notify('Stempel dich zuerst ein.', 'error') end
        if Config.MDT.requireItem and (OXI:Search('count', Config.Items.tablet) or 0) < 1 then
            return Notify('Du hast kein MDT-Tablet dabei.', 'error')
        end
    end

    local res = lib.callback.await('ds_polizei:action', false, 'init')
    if not res or not res.ok then return Notify(res and res.error or 'MDT nicht erreichbar.', 'error') end

    MDTOpen, consoleMode = true, consoleIndex
    TriggerServerEvent('ds_polizei:mdtState', true, consoleIndex)
    if not consoleIndex then startTabletAnim() end
    res.data.mode = consoleIndex and 'console' or 'tablet'
    res.data.consoleFull = Config.Dispatch.consoleFullscreen == true
    Nui('open', res.data)
    SetNuiFocus(true, true)
    if BodycamHud then BodycamHud() end
end

function CloseMDT()
    if not MDTOpen then return end
    MDTOpen = false
    if not consoleMode then stopTabletAnim() end
    consoleMode = nil
    TriggerServerEvent('ds_polizei:mdtState', false)
    Nui('close')
    SetNuiFocus(false, false)
end

exports('useTablet', function() OpenMDT() end)
exports('OpenMDT', OpenMDT)
exports('IsOnDuty', function() return OnDuty end)

RegisterCommand(Config.MDT.command, function() if MDTOpen then CloseMDT() else OpenMDT() end end, false)
RegisterKeyMapping(Config.MDT.command, 'Polizei: MDT-Tablet öffnen', 'keyboard', Config.MDT.key)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if MDTOpen then SetNuiFocus(false, false) stopTabletAnim() end
end)

---------------------------------------------------------------------
-- NUI-Callbacks
---------------------------------------------------------------------
local function modelLabel(model)
    if not model then return 'Unbekannt' end
    local name = GetDisplayNameFromVehicleModel(model)
    if not name or name == 'CARNOTFOUND' then return 'Unbekanntes Modell' end
    local label = GetLabelText(name)
    local make = GetLabelText(GetMakeNameFromVehicleModel(model))
    if label == 'NULL' then label = name end
    if make and make ~= 'NULL' and make ~= '' then label = make .. ' ' .. label end
    return label
end

local function resolveModels(list)
    for _, v in ipairs(list or {}) do v.modelLabel = modelLabel(v.model) end
end

local function i18nPayload()
    local d = Locale.dicts[Locale.lang] or Locale.Load(Locale.lang)
    return { lang = Locale.lang, dict = d.raw, allow = Config.AllowPlayerLocale ~= false, languages = Locale.Languages }
end

RegisterNUICallback('ready', function(_, cb)
    NuiReady = true
    cb(i18nPayload())
end)

-- Sprache im MDT umstellen (Einstellungen)
RegisterNUICallback('setLang', function(data, cb)
    if Config.AllowPlayerLocale ~= false and type(data) == 'table' then Locale.SetPlayer(data.lang) end
    cb(i18nPayload())
end)
AddEventHandler('ds_polizei:localeChanged', function() Nui('i18n', i18nPayload()) end)

RegisterNUICallback('action', function(body, cb)
    local res = lib.callback.await('ds_polizei:action', false, body.name, body.data or {})
    if res and res.ok and res.data then
        if body.name == 'searchVehicles' then resolveModels(res.data)
        elseif body.name == 'getVehicle' then res.data.modelLabel = modelLabel(res.data.model)
        elseif body.name == 'getPerson' then resolveModels(res.data.vehicles) end
    end
    cb(res or { ok = false, error = 'Keine Antwort vom Server' })
end)

-- Aktenaustausch (ds_akten): Anfragen aus dem MDT-Programm weiterleiten
RegisterNUICallback('akten', function(d, cb)
    if GetResourceState('ds_akten') ~= 'started' then return cb({ ok = false, error = 'Der Aktenaustausch (ds_akten) läuft nicht.' }) end
    cb(exports.ds_akten:Call(d.action, d.data or {}))
end)

RegisterNUICallback('close', function(_, cb)
    CloseMDT()
    cb({})
end)

RegisterNUICallback('myPosition', function(_, cb)
    local c = GetEntityCoords(PlayerPedId())
    cb({ x = c.x, y = c.y, z = c.z, street = StreetAt(c) })
end)

RegisterNUICallback('waypointPosition', function(_, cb)
    local blip = GetFirstBlipInfoId(8)
    if not DoesBlipExist(blip) then return cb({ none = true }) end
    local c = GetBlipInfoIdCoord(blip)
    local found, z = GetGroundZFor_3dCoord(c.x, c.y, 1000.0, false)
    local pos = vector3(c.x, c.y, found and z or 0.0)
    cb({ x = pos.x, y = pos.y, z = pos.z, street = StreetAt(pos) })
end)

RegisterNUICallback('setWaypoint', function(data, cb)
    if tonumber(data.x) and tonumber(data.y) then
        SetNewWaypoint(tonumber(data.x) + 0.0, tonumber(data.y) + 0.0)
        Notify('Wegpunkt gesetzt.', 'inform', 2500)
    end
    cb({})
end)

-- Server-Pushes an die Oberfläche weiterreichen
RegisterNetEvent('ds_polizei:dispatch', function(snapshot) Nui('dispatch', snapshot) end)
RegisterNetEvent('ds_polizei:mdtToast', function(title, text, ttype)
    Nui('toast', { title = title, text = text, type = ttype })
    if not MDTOpen then Notify(text, ttype == 'warning' and 'warning' or 'inform', 6000) end
end)

RegisterNetEvent('ds_polizei:copyCoords', function()
    local c = GetEntityCoords(PlayerPedId())
    local s = ('vec3(%.2f, %.2f, %.2f)'):format(c.x, c.y, c.z)
    lib.setClipboard(s)
    Notify('Kopiert: ' .. s, 'success')
end)
