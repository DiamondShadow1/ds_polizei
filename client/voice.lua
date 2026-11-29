-- Sprach-Anbindung für das Funkgerät: pma-voice, SaltyChat oder YaCA
-- Welches System genutzt wird, steht in Config.Voice.system ('auto' erkennt es selbst).

Voice = { system = nil }

local RES = {
    ['pma-voice'] = 'pma-voice',
    saltychat     = 'saltychat',
    yaca          = 'yaca-voice',
}

local function resourceOf(system)
    local custom = Config.Voice.resources and Config.Voice.resources[system]
    return custom or RES[system]
end

local function detect()
    local wanted = Config.Voice.system or 'auto'
    if wanted ~= 'auto' then return wanted end
    for _, sys in ipairs({ 'saltychat', 'yaca', 'pma-voice' }) do
        if GetResourceState(resourceOf(sys)) == 'started' then return sys end
    end
    return nil
end

local function call(fn, ...)
    local sys = Voice.system
    if not sys then return end
    local res = resourceOf(sys)
    if GetResourceState(res) ~= 'started' then return end
    local ok, err = pcall(function(...) return exports[res][fn](exports[res], ...) end, ...)
    if not ok and Config.Debug then print(('[ds_polizei] %s:%s %s'):format(res, fn, err)) end
end

--- Kanalname/Frequenz, wie ihn das Sprachsystem bekommt
function Voice.ChannelName(ch)
    local fmt = Config.Voice.channelFormat or '%d'
    return fmt:format(ch)
end

--- Funkgerät an/aus (ohne Kanalwechsel)
function Voice.Enable(state)
    if Voice.system == 'pma-voice' then
        call('setVoiceProperty', 'radioEnabled', state)
    elseif Voice.system == 'yaca' then
        call('enableRadio', state)
    end
    -- SaltyChat kennt kein eigenes An/Aus – das Verlassen des Kanals reicht
end

--- Kanal betreten (0 = Kanal verlassen)
function Voice.SetChannel(ch)
    ch = tonumber(ch) or 0
    if Voice.system == 'pma-voice' then
        call('setRadioChannel', ch)
    elseif Voice.system == 'saltychat' then
        call('SetRadioChannel', ch > 0 and Voice.ChannelName(ch) or '', true)
    elseif Voice.system == 'yaca' then
        call('changeRadioFrequency', ch > 0 and Voice.ChannelName(ch) or '0')
    end
end

--- Lautstärke 0–100
function Voice.SetVolume(vol)
    vol = math.max(0, math.min(100, tonumber(vol) or 50))
    if Voice.system == 'pma-voice' then
        call('setRadioVolume', vol)
    elseif Voice.system == 'saltychat' then
        call('SetRadioVolume', vol / 100 * 1.6)            -- SaltyChat: 0.0 – 1.6
    elseif Voice.system == 'yaca' then
        local okCh, active = pcall(function() return exports[resourceOf('yaca')]:getActiveRadioChannel() end)
        call('changeRadioChannelVolumeRaw', okCh and active or 1, vol / 100)
    end
end

CreateThread(function()
    Wait(1500)
    Voice.system = detect()
    if not Voice.system then
        print('^3[ds_polizei] Kein Sprachsystem gefunden (pma-voice, saltychat, yaca-voice) – das Funkgerät bleibt stumm.^0')
    elseif Config.Debug then
        print('[ds_polizei] Sprachsystem: ' .. Voice.system)
    end
end)
