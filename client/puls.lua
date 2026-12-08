-- Pulsmessgerät (Client): Gerät anlegen, Vitalmonitor anzeigen, gemessene Person kann nervös reagieren
local C = Config.Pulse or {}
if C.enabled == false then return end

local inv = exports.ox_inventory
local mon = nil          -- laufende Messung (Beamter)
local attached = false   -- ich werde gerade gemessen

local function hasItem(name)
    if not name then return true end
    local ok, n = pcall(function() return inv:Search('count', name) end)
    return ok and (n or 0) > 0
end

---------------------------------------------------------------------
-- Jeder Client: körperliche Anstrengung mitzählen (für den Puls)
---------------------------------------------------------------------
local exertion = 0.0
CreateThread(function()
    while true do
        Wait(500)
        local ped = cache.ped
        if IsPedSprinting(ped) or IsPedSwimmingUnderWater(ped) or IsPedClimbing(ped) then
            exertion = math.min(1.0, exertion + 0.045)
        elseif IsPedRunning(ped) or IsPedSwimming(ped) or IsPedInMeleeCombat(ped) then
            exertion = math.min(1.0, exertion + 0.02)
        else
            exertion = math.max(0.0, exertion - 0.009)
        end
    end
end)

lib.callback.register('ds_polizei:pulseVitals', function()
    local ped = cache.ped
    local st = LocalPlayer.state
    local maxH, hp = GetEntityMaxHealth(ped), GetEntityHealth(ped)
    local frac = maxH > 100 and (hp - 100) / (maxH - 100) or hp / math.max(1, maxH)
    local dead = IsEntityDead(ped) or IsPedFatallyInjured(ped) or st.isDead == true or st.dead == true
    return {
        dead = dead,
        down = not dead and (st.ds_down == true or IsPedDeadOrDying(ped, true) or (IsPedRagdoll(ped) and frac < 0.15)),
        health = math.max(0.0, math.min(1.0, frac)),
        exertion = exertion,
        underwater = IsPedSwimmingUnderWater(ped),
        drunk = GetPedConfigFlag(ped, 100, true) or st.drunk == true,
    }
end)

---------------------------------------------------------------------
-- Gemessene Person: Rollenspiel-Taste „nervös reagieren“
---------------------------------------------------------------------
RegisterCommand('ds_pol_nervous', function()
    if attached then
        TriggerServerEvent('ds_polizei:pulseNervous')
        Notify('Dein Herz rast …', 'inform', 2000)
    end
end, false)
RegisterKeyMapping('ds_pol_nervous', 'Pulsmessung: nervös reagieren', 'keyboard', C.nervousKey or 'G')

RegisterNetEvent('ds_polizei:pulseAttached', function(seconds)
    attached = true
    Notify('Ein Pulsmessgerät wurde an deinen Finger geklemmt.', 'inform', 6000)
    if C.nervousKey ~= false then
        lib.showTextUI(('[%s] Nervös reagieren – dein Puls steigt'):format(C.nervousKey or 'G'), { position = 'left-center', icon = 'heart-pulse' })
    end
    local token = GetGameTimer()
    attached = token
    SetTimeout((seconds or 45) * 1000 + 3000, function()
        if attached == token then attached = false lib.hideTextUI() end
    end)
end)

RegisterNetEvent('ds_polizei:pulseDetached', function()
    if attached then attached = false lib.hideTextUI() end
    Notify('Das Pulsmessgerät wurde abgenommen.', 'inform', 3000)
end)

---------------------------------------------------------------------
-- Beamter: messen
---------------------------------------------------------------------
local function closeMonitor(sendStop)
    if not mon then return end
    mon = nil
    Nui('pulse', { show = false })
    if sendStop then TriggerServerEvent('ds_polizei:pulseStop') end
    ClearPedTasks(cache.ped)
end

RegisterNetEvent('ds_polizei:pulseEnded', function(reason)
    if mon then
        if reason then Notify(reason, 'inform') end
        closeMonitor(false)
    end
end)

local function targetDown(target)
    local p = GetPlayerFromServerId(target)
    if p == -1 then return false end
    local ped = GetPlayerPed(p)
    local st = Player(target).state
    return IsPedDeadOrDying(ped, true) or IsPedFatallyInjured(ped) or st.ds_down == true or st.isDead == true or st.dead == true
end

function PulseMeasure(target)
    if mon then return closeMonitor(true) end
    if not hasItem(C.item) then return Notify('Du hast kein Pulsmessgerät dabei.', 'error') end
    if not target then
        local pid = lib.getClosestPlayer(GetEntityCoords(cache.ped), C.distance or 2.5, false)
        target = pid and GetPlayerServerId(pid) or nil
    end
    if not target then return Notify('Niemand in der Nähe.', 'error') end
    local down = targetDown(target)
    local done = lib.progressBar({
        duration = C.measureTime or 4000, label = 'Pulsmessgerät anlegen …', canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = down and { dict = 'amb@medic@standing@tendtodead@idle_a', clip = 'idle_a', flag = 1 }
            or { dict = 'mp_arresting', clip = 'a_uncuff', flag = 49 },
    })
    if not done then return end
    local ok, r = lib.callback.await('ds_polizei:pulseStart', false, target)
    if not ok then ClearPedTasks(cache.ped) return Notify(r or 'Messung fehlgeschlagen.', 'error') end
    PlaySoundFrontend(-1, 'Beep_Green', 'DLC_HEIST_HACKING_SNAKE_SOUNDS', true)
    local token = {}
    mon = token
    Nui('pulse', { show = true, reading = r, total = C.liveSeconds or 45, sound = C.sound ~= false, canSave = C.saveToFile ~= false and IsPolice() })

    -- Werte regelmäßig abholen
    CreateThread(function()
        while mon == token do
            Wait(C.readInterval or 2000)
            if mon ~= token then break end
            local ok2, r2 = lib.callback.await('ds_polizei:pulseRead', false)
            if mon ~= token then break end
            if not ok2 then
                if r2 then Notify(r2, 'inform') end
                closeMonitor(false)
                break
            end
            Nui('pulse', { reading = r2 })
        end
    end)

    -- Tasten: [E] in Akte vermerken, [Backspace]/[Esc] abnehmen
    CreateThread(function()
        while mon == token do
            Wait(0)
            DisableControlAction(0, 200, true)
            if IsControlJustPressed(0, 38) and C.saveToFile ~= false and IsPolice() then
                local ok3, msg = lib.callback.await('ds_polizei:pulseSave', false)
                Notify(msg or (ok3 and 'Gespeichert.' or 'Fehlgeschlagen.'), ok3 and 'success' or 'error')
                if ok3 then Nui('pulse', { saved = true }) end
            elseif IsControlJustPressed(0, 177) or IsDisabledControlJustPressed(0, 200) then
                closeMonitor(true)
            elseif IsPedRagdoll(cache.ped) or IsPedInAnyVehicle(cache.ped, false) then
                closeMonitor(true)
            end
        end
    end)
end

exports('usePulse', function() CreateThread(function() PulseMeasure() end) end)
