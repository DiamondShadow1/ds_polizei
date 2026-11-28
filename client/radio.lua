-- Handfunkgerät: pma-voice-Kanäle, Lautstärke, FMS-Status über Tasten, Notrufknopf

Radio = {
    on = false, open = false,
    channel = Config.Radio.defaultChannel, volume = 50,
    status = 6,
}
local radioProp = nil
local restricted = {}
for _, ch in ipairs(Config.Radio.restrictedChannels) do restricted[ch] = true end

local function hasRadio()
    if not Config.Radio.requireItem then return true end
    return (exports.ox_inventory:Search('count', Config.Items.radio) or 0) > 0
end

local function channelName(ch)
    return Config.Radio.channelNames[ch] or ('Kanal ' .. ch)
end

function RadioPushState()
    Nui('radioState', {
        on = Radio.on, open = Radio.open, channel = Radio.channel, channelName = channelName(Radio.channel),
        volume = Radio.volume, status = Radio.status, onDuty = OnDuty,
        fms = Config.FMS[Radio.status],
        callsign = Radio.callsign,
    })
end
local pushState = RadioPushState

local function voice(fn, ...)
    if GetResourceState('pma-voice') ~= 'started' then return end
    local ok, err = pcall(function(...) exports['pma-voice'][fn](exports['pma-voice'], ...) end, ...)
    if not ok and Config.Debug then print('[ds_polizei] pma-voice:', fn, err) end
end

local function joinChannel(ch)
    if restricted[ch] and not OnDuty then
        Nui('radioFlash', { text = 'KEIN ZUGRIFF', sub = 'Nur im Dienst' })
        voice('setRadioChannel', 0)
        return false
    end
    voice('setRadioChannel', ch)
    return true
end

function RadioPower(state)
    if state and not hasRadio() then return Notify('Du hast kein Funkgerät dabei.', 'error') end
    Radio.on = state
    if state then
        voice('setVoiceProperty', 'radioEnabled', true)
        voice('setRadioVolume', Radio.volume)
        joinChannel(Radio.channel)
        PlaySoundFrontend(-1, 'Start_Squelch', 'CB_RADIO_SFX', true)
    else
        voice('setRadioChannel', 0)
        voice('setVoiceProperty', 'radioEnabled', false)
        PlaySoundFrontend(-1, 'End_Squelch', 'CB_RADIO_SFX', true)
    end
    pushState()
end

---------------------------------------------------------------------
-- Prop & Animation beim Bedienen
---------------------------------------------------------------------
local function propOn()
    local ped = PlayerPedId()
    lib.requestAnimDict('cellphone@')
    TaskPlayAnim(ped, 'cellphone@', 'cellphone_text_read_base', 2.0, 2.0, -1, 50, 0, false, false, false)
    local model = lib.requestModel('prop_cs_hand_radio')
    local c = GetEntityCoords(ped)
    radioProp = CreateObject(model, c.x, c.y, c.z, true, true, false)
    SetEntityCollision(radioProp, false, false)
    AttachEntityToEntity(radioProp, ped, GetPedBoneIndex(ped, 28422), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, true, true, false, true, 1, true)
    SetModelAsNoLongerNeeded(model)
end

local function propOff()
    StopAnimTask(PlayerPedId(), 'cellphone@', 'cellphone_text_read_base', 1.0)
    if radioProp and DoesEntityExist(radioProp) then DeleteEntity(radioProp) end
    radioProp = nil
end

function OpenRadio()
    if Radio.open or MDTOpen then return end
    if not hasRadio() then return Notify('Du hast kein Funkgerät dabei.', 'error') end
    Radio.open = true
    if not IsPedInAnyVehicle(PlayerPedId(), false) then propOn() end
    pushState()
    SetNuiFocus(true, true)
end

function CloseRadio()
    if not Radio.open then return end
    Radio.open = false
    propOff()
    pushState()
    if not MDTOpen then SetNuiFocus(false, false) end
end

exports('useRadio', function() if Radio.open then CloseRadio() else OpenRadio() end end)

RegisterCommand(Config.Radio.command, function() if Radio.open then CloseRadio() else OpenRadio() end end, false)
RegisterKeyMapping(Config.Radio.command, 'Polizei: Funkgerät bedienen', 'keyboard', Config.Radio.key)

---------------------------------------------------------------------
-- Bedienung aus der Oberfläche
---------------------------------------------------------------------
local lastStatusPress = 0
RegisterNUICallback('radio', function(data, cb)
    local a = data.action
    if a == 'close' then
        CloseRadio()
    elseif a == 'power' then
        RadioPower(not Radio.on)
    elseif not Radio.on and not (a == 'status' and data.mdt) then
        -- ausgeschaltet: nur der Ein-Knopf funktioniert
    elseif a == 'channel' then
        local ch = math.floor(tonumber(data.value) or Radio.channel)
        if data.delta then ch = Radio.channel + tonumber(data.delta) end
        ch = math.max(1, math.min(Config.Radio.maxChannel, ch))
        Radio.channel = ch
        joinChannel(ch)
        PlaySoundFrontend(-1, 'NAV_UP_DOWN', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
        pushState()
    elseif a == 'volume' then
        Radio.volume = math.max(0, math.min(100, Radio.volume + (tonumber(data.delta) or 0)))
        voice('setRadioVolume', Radio.volume)
        pushState()
    elseif a == 'status' then
        local s = tonumber(data.value)
        if not OnDuty then
            Nui('radioFlash', { text = 'NICHT ANGEMELDET', sub = 'Erst einstempeln' })
        elseif s and Config.FMS[s] and GetGameTimer() - lastStatusPress > 800 then
            lastStatusPress = GetGameTimer()
            TriggerServerEvent('ds_polizei:setStatus', s, StreetAt(GetEntityCoords(PlayerPedId())))
            PlaySoundFrontend(-1, 'SELECT', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
        end
    end
    cb({})
end)

RegisterNetEvent('ds_polizei:statusSet', function(status)
    Radio.status = status
    pushState()
    Nui('dispatchMe', { status = status })
end)

RegisterNetEvent('ds_polizei:radioMessage', function(code, text)
    PlaySoundFrontend(-1, 'Beep_Green', 'DLC_HEIST_HACKING_SNAKE_SOUNDS', true)
    Nui('radioFlash', { text = code, sub = text, hold = 6000 })
    Notify(('[%s] %s'):format(code, text), 'inform', 7000)
end)

AddEventHandler('ds_polizei:client:duty', function(state)
    if state then
        Radio.status = Config.DefaultStatus
        if hasRadio() and not Radio.on then RadioPower(true) end
    else
        Radio.status = 6
        if Config.Duty.radioOffOnClockOut and Radio.on then RadioPower(false) end
    end
    pushState()
end)

-- Funkgerät weg (abgegeben, verloren) → aus
CreateThread(function()
    while true do
        Wait(4000)
        if Radio.on and not hasRadio() then
            RadioPower(false)
            CloseRadio()
        end
    end
end)
