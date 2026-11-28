-- Fährtenhund (Client): Hund rufen, Kommandos, Fährte verfolgen, Drogensuche

local K9 = Config.Ermittlung.K9
local dog = nil
local mode = 'follow'       -- follow | stay | track
local trackSession = 0

local function msg(text, t) Notify(text, t or 'inform', 6000) end

local function anim(dict, name, flag, dur)
    pcall(function()
        lib.requestAnimDict(dict, 3000)
        TaskPlayAnim(dog, dict, name, 8.0, -8.0, dur or -1, flag or 1, 0.0, false, false, false)
    end)
end

local function bark(times)
    CreateThread(function()
        for _ = 1, times or 2 do
            if not dog or not DoesEntityExist(dog) then return end
            pcall(function() PlayAnimalVocalization(dog, 3, 'BARK') end)
            anim('creatures@rottweiler@amb@world_dog_barking@idle_a', 'idle_a', 0, 1500)
            Wait(900)
        end
    end)
end

local function sit()
    anim('creatures@rottweiler@amb@world_dog_sitting@base', 'base', 1)
end

local function followMe()
    if not dog then return end
    mode = 'follow'
    trackSession = trackSession + 1
    ClearPedTasks(dog)
    TaskFollowToOffsetOfEntity(dog, PlayerPedId(), 0.6, -0.8, 0.0, 5.0, -1, 1.2, true)
end

local function spawnDog()
    if dog and DoesEntityExist(dog) then return end
    local model = lib.requestModel(K9.model, 5000)
    local ped = PlayerPedId()
    local pos = GetOffsetFromEntityInWorldCoords(ped, 0.0, -1.5, 0.0)
    dog = CreatePed(28, model, pos.x, pos.y, pos.z, GetEntityHeading(ped), true, true)
    SetModelAsNoLongerNeeded(model)
    SetEntityAsMissionEntity(dog, true, true)
    SetBlockingOfNonTemporaryEvents(dog, true)
    SetPedFleeAttributes(dog, 0, false)
    SetPedRelationshipGroupHash(dog, GetPedRelationshipGroupHash(ped))
    SetEntityMaxHealth(dog, 400)
    SetEntityHealth(dog, 400)
    local blip = AddBlipForEntity(dog)
    SetBlipSprite(blip, 442)
    SetBlipColour(blip, 3)
    SetBlipScale(blip, 0.7)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName('Diensthund')
    EndTextCommandSetBlipName(blip)
    followMe()
    msg('Diensthund ist bei dir.', 'success')
end

local function dismissDog()
    trackSession = trackSession + 1
    if dog and DoesEntityExist(dog) then DeleteEntity(dog) end
    dog = nil
end

---------------------------------------------------------------------
-- Fährte verfolgen
---------------------------------------------------------------------
local REASONS = {
    vehicle = 'Die Spur endet hier – die Person ist vermutlich in ein Fahrzeug gestiegen.',
    lost = 'Der Hund hat die Spur verloren.',
    old = 'Die Spur ist zu alt, der Hund findet keine Witterung mehr.',
    none = 'Der Hund findet hier keine verwertbare Spur.',
}

local function track()
    if not dog or not DoesEntityExist(dog) then return msg('Du hast keinen Hund dabei.', 'error') end
    trackSession = trackSession + 1
    local session = trackSession
    mode = 'track'
    ClearPedTasks(dog)
    anim('creatures@rottweiler@indication@', 'indicate_low', 0, 2500)
    Wait(2500)

    local rain = GetRainLevel()
    local res = lib.callback.await('ds_erm:k9Scent', false, GetEntityCoords(dog), rain)
    if session ~= trackSession then return end
    if not res or res.error then followMe() return msg(res and res.error or 'Keine Antwort.', 'error') end
    if not res.points then
        sit()
        mode = 'stay'
        return msg(REASONS[res.reason] or REASONS.none, 'inform')
    end

    msg(('Der Hund hat Witterung aufgenommen (Tatort %s). Folge ihm!'):format(res.crime or '?'), 'success')
    bark(1)
    local handler = PlayerPedId()
    for i, p in ipairs(res.points) do
        if session ~= trackSession or not DoesEntityExist(dog) then return end
        local target = vector3(p.x, p.y, p.z)
        TaskFollowNavMeshToCoord(dog, p.x, p.y, p.z, 2.0, -1, 1.5, true, 0)
        local t = GetGameTimer()
        while #(GetEntityCoords(dog) - target) > 3.0 and GetGameTimer() - t < 12000 do
            if session ~= trackSession then return end
            if IsEntityInWater(dog) then
                ClearPedTasks(dog)
                msg('Die Spur führt ins Wasser – der Hund verliert die Witterung.', 'inform')
                return followMe()
            end
            -- Hundeführer zu weit weg: warten
            if #(GetEntityCoords(handler) - GetEntityCoords(dog)) > K9.leashDistance then
                ClearPedTasks(dog)
                sit()
                while #(GetEntityCoords(handler) - GetEntityCoords(dog)) > K9.leashDistance * 0.6 do
                    if session ~= trackSession then return end
                    Wait(500)
                end
                TaskFollowNavMeshToCoord(dog, p.x, p.y, p.z, 2.0, -1, 1.5, true, 0)
            end
            Wait(200)
        end
    end
    if session ~= trackSession then return end

    -- Ende der Fährte
    if res.reason == 'live' and res.target then
        local player = GetPlayerFromServerId(res.target)
        local tp = player ~= -1 and GetPlayerPed(player) or 0
        if tp ~= 0 and #(GetEntityCoords(tp) - GetEntityCoords(dog)) < 25.0 then
            TaskGoToEntity(dog, tp, -1, 1.5, 3.0, 0, 0)
            Wait(2500)
            ClearPedTasks(dog)
            TaskTurnPedToFaceEntity(dog, tp, 1000)
            Wait(800)
            bark(4)
            mode = 'stay'
            return msg('Der Hund zeigt eine Person an!', 'warning')
        end
        res.reason = 'lost'
    end
    sit()
    mode = 'stay'
    msg(REASONS[res.reason] or REASONS.lost, 'inform')
end

---------------------------------------------------------------------
-- Drogensuche
---------------------------------------------------------------------
local function sniff()
    if not dog or not DoesEntityExist(dog) then return msg('Du hast keinen Hund dabei.', 'error') end
    trackSession = trackSession + 1
    local dpos = GetEntityCoords(dog)
    -- nächster Spieler oder Fahrzeug in der Nähe des Hundes
    local bestP, bestPD = nil, 4.0
    for _, pid in ipairs(GetActivePlayers()) do
        if pid ~= PlayerId() then
            local d = #(GetEntityCoords(GetPlayerPed(pid)) - dpos)
            if d < bestPD then bestP, bestPD = pid, d end
        end
    end
    local veh = lib.getClosestVehicle(dpos, 5.0, true)
    local kind, ref, ent
    if bestP then
        kind, ref, ent = 'player', GetPlayerServerId(bestP), GetPlayerPed(bestP)
    elseif veh then
        kind, ref, ent = 'vehicle', GetVehicleNumberPlateText(veh), veh
    else
        return msg('Bring den Hund an eine Person oder ein Fahrzeug heran.', 'error')
    end
    ClearPedTasks(dog)
    TaskGoToEntity(dog, ent, 4000, 1.0, 1.5, 0, 0)
    Wait(2000)
    anim('creatures@rottweiler@indication@', 'indicate_low', 0, 3000)
    Wait(3000)
    local found = lib.callback.await('ds_erm:k9Sniff', false, kind, ref)
    if found then
        sit()
        bark(3)
        mode = 'stay'
        msg('Der Hund setzt sich und bellt – er zeigt Betäubungsmittel an.', 'warning')
    else
        msg('Der Hund zeigt nichts an.', 'inform')
        followMe()
    end
end

---------------------------------------------------------------------
-- Menü
---------------------------------------------------------------------
local function menu()
    if not OnDuty then return msg('Nur im Dienst.', 'error') end
    if not lib.callback.await('ds_erm:k9Allowed', false) then return msg('Du bist kein Hundeführer.', 'error') end
    local has = dog and DoesEntityExist(dog)
    local opts = {}
    if not has then
        opts[#opts + 1] = { title = 'Hund rufen', icon = 'dog', onSelect = spawnDog }
    else
        opts[#opts + 1] = { title = 'Fährte am Tatort aufnehmen', description = 'Der Hund folgt dem Weg, den der Täter gelaufen ist.', icon = 'shoe-prints', onSelect = function() CreateThread(track) end }
        opts[#opts + 1] = { title = 'Nach Drogen suchen', description = 'An der nächsten Person oder dem nächsten Fahrzeug.', icon = 'magnifying-glass', onSelect = function() CreateThread(sniff) end }
        opts[#opts + 1] = { title = 'Fuß', description = 'Hund folgt dir.', icon = 'person-walking', onSelect = followMe }
        opts[#opts + 1] = { title = 'Sitz / Platz', icon = 'hand', onSelect = function() trackSession = trackSession + 1 mode = 'stay' ClearPedTasks(dog) sit() end }
        opts[#opts + 1] = { title = 'Hund wegschicken', icon = 'xmark', onSelect = dismissDog }
    end
    lib.registerContext({ id = 'ds_erm_k9', title = 'Diensthund', options = opts })
    lib.showContext('ds_erm_k9')
end

RegisterCommand(K9.command, menu, false)
if K9.key and K9.key ~= '' then RegisterKeyMapping(K9.command, 'Polizei: Diensthund-Menü', 'keyboard', K9.key) end

-- Hund steigt mit ins Fahrzeug / wieder aus
CreateThread(function()
    while true do
        Wait(1000)
        if dog and DoesEntityExist(dog) then
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 and not IsPedInVehicle(dog, veh, false) and mode == 'follow' then
                for seat = 2, 0, -1 do
                    if IsVehicleSeatFree(veh, seat) then
                        TaskEnterVehicle(dog, veh, 5000, seat, 2.0, 16, 0)
                        Wait(3000)
                        if not IsPedInVehicle(dog, veh, false) then SetPedIntoVehicle(dog, veh, seat) end
                        break
                    end
                end
            elseif veh == 0 and IsPedInAnyVehicle(dog, false) then
                TaskLeaveVehicle(dog, GetVehiclePedIsIn(dog, false), 0)
                Wait(1500)
                followMe()
            end
            if IsEntityDead(dog) then msg('Dein Diensthund ist verletzt.', 'error') dismissDog() end
        end
        if dog and not OnDuty then dismissDog() end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then dismissDog() end
end)
