-- Sprach-Anbindung (Server): Polizei-Funkkanäle nur für Beamte im Dienst
-- pma-voice: Kanalprüfung · YaCA: gesicherte Frequenzen · SaltyChat: Kanal beim Ausstempeln entziehen

local RES = { ['pma-voice'] = 'pma-voice', saltychat = 'saltychat', yaca = 'yaca-voice' }
local system

local function resourceOf(sys)
    return (Config.Voice.resources and Config.Voice.resources[sys]) or RES[sys]
end

local function channelName(ch)
    return (Config.Voice.channelFormat or '%d'):format(ch)
end

local function detect()
    local wanted = Config.Voice.system or 'auto'
    if wanted ~= 'auto' then return wanted end
    for _, sys in ipairs({ 'saltychat', 'yaca', 'pma-voice' }) do
        if GetResourceState(resourceOf(sys)) == 'started' then return sys end
    end
end

local function try(fn)
    local ok, err = pcall(fn)
    if not ok then print(('^3[ds_polizei] Sprachsystem %s: %s^0'):format(system or '?', err)) end
    return ok
end

--- Wird beim Ein-/Ausstempeln aufgerufen
function DS.VoiceDuty(src, onDuty)
    if not system then return end
    local res = resourceOf(system)
    if GetResourceState(res) ~= 'started' then return end
    if system == 'yaca' then
        for _, ch in ipairs(Config.Radio.restrictedChannels) do
            try(function() exports[res]:setPermitRadioFrequency(src, onDuty, channelName(ch)) end)
        end
    elseif system == 'saltychat' and not onDuty then
        -- SaltyChat hat keine Kanalprüfung: beim Ausstempeln aus allen Polizeikanälen nehmen
        for _, ch in ipairs(Config.Radio.restrictedChannels) do
            try(function() exports[res]:RemovePlayerRadioChannel(src, channelName(ch)) end)
        end
    end
end

-- Gemeinsame Kanäle (z. B. „BOS Gemeinsam“): auch der Rettungsdienst im Dienst darf hinein (ab 5.1.1)
local shared = {}
for _, ch in ipairs(Config.Radio.sharedChannels or {}) do shared[ch] = true end
function DS.RadioAllowed(src, ch)
    if Duty[src] ~= nil then return true end
    if shared[ch] and Config.Partner and Config.Partner.enabled ~= false and GetResourceState(Config.Partner.resource or '') == 'started' then
        local ok, on = pcall(function() return exports[Config.Partner.resource]:IsOnDuty(src) end)
        return ok and on == true
    end
    return false
end

CreateThread(function()
    Wait(1000)
    system = detect()
    if not system then
        print('^3[ds_polizei] Kein Sprachsystem gefunden – Funkkanäle werden nicht geschützt.^0')
        return
    end
    local res = resourceOf(system)
    if GetResourceState(res) ~= 'started' then
        print(('^3[ds_polizei] %s läuft nicht – Funkkanäle werden nicht geschützt.^0'):format(res))
        return
    end

    if system == 'pma-voice' then
        for _, ch in ipairs(Config.Radio.restrictedChannels) do
            try(function() exports[res]:addChannelCheck(ch, function(src) return DS.RadioAllowed(src, ch) end) end)
        end
    elseif system == 'yaca' then
        for _, ch in ipairs(Config.Radio.restrictedChannels) do
            try(function() exports[res]:setSecuredRadioFrequency(true, channelName(ch)) end)
        end
        -- Beamte, die schon im Dienst sind (Neustart der Resource)
        for src in pairs(Duty) do DS.VoiceDuty(src, true) end
    end
    print(('[ds_polizei] Funk über %s'):format(system))
end)
