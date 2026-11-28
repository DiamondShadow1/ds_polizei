-- Stempeluhr, Einheiten, Gehalt, Live-Positionen, Funkkanal-Schutz

local function setDutyState(src, state)
    Player(src).state:set('ds_duty', state, true)
end

local function startDuty(src)
    local ctx = DS.Context(src)
    if not ctx then return false, 'Du bist kein Polizeibeamter.' end
    if Duty[src] then return false, 'Du bist bereits eingestempelt.' end

    local now = os.time()
    local logId = MySQL.insert.await('INSERT INTO `ds_polizei_dienstzeiten` (`identifier`, `name`, `start`) VALUES (?, ?, ?)',
        { ctx.identifier, ctx.name, now })

    Duty[src] = { identifier = ctx.identifier, name = ctx.name, start = now, logId = logId }
    Units[src] = {
        src = src, identifier = ctx.identifier, name = ctx.name,
        callsign = DS.GetCallsign(ctx.identifier) or ('%s-%d'):format(Config.Jobs[ctx.job] or 'POL', src),
        grade = ctx.grade, gradeLabel = ctx.gradeLabel,
        status = Config.DefaultStatus, call = nil, since = now,
    }
    setDutyState(src, true)
    DS.Notify(src, ('Eingestempelt um %s Uhr. Gute Schicht!'):format(os.date('%H:%M', now)), 'success')
    TriggerClientEvent('ds_polizei:dutyChanged', src, true, now)
    DS.BroadcastDispatch()
    DS.SendEvidenceSnapshot(src)
    if DS.SendPlates then DS.SendPlates(src) end
    return true
end

local function endDuty(src, silent)
    local d = Duty[src]
    if not d then return false, 'Du bist nicht eingestempelt.' end

    local now = os.time()
    local minutes = math.floor((now - d.start) / 60)
    local paid = 0

    if Config.Duty.paySalary and minutes >= Config.Duty.minMinutes and not silent then
        local _, _, grade = DS.GetPoliceJob(src)
        local perHour = Config.Duty.salaryPerHour[grade or 0] or Config.Duty.salaryPerHour[0] or 0
        local gross = math.floor(math.min(minutes, Config.Duty.maxMinutes) / 60 * perHour)
        if gross > 0 then
            if DS.SocietyRemove(gross) then
                local net, tax = DS.ApplyIncomeTax(gross)
                DS.AddBank(src, net, 'Gehalt Polizei')
                paid = net
                DS.Notify(src, ('Schicht beendet: %d Min. – Gehalt %s $ netto (Lohnsteuer %s $).'):format(minutes, net, tax), 'success', 8000)
            else
                DS.Notify(src, 'Das Polizeikonto ist leer – für diese Schicht konnte kein Gehalt gezahlt werden.', 'error', 8000)
            end
        end
    elseif not silent then
        DS.Notify(src, ('Ausgestempelt. Schichtdauer: %d Minuten.'):format(minutes), 'inform')
    end

    MySQL.update('UPDATE `ds_polizei_dienstzeiten` SET `ende` = ?, `minuten` = ?, `gehalt` = ? WHERE `id` = ?',
        { now, minutes, paid, d.logId })

    -- aus Einsätzen austragen
    local unit = Units[src]
    if unit and unit.call then DS.UnassignUnit(src, unit.call) end

    if DS.BodycamStop then DS.BodycamStop(src) end
    Duty[src], Units[src], Dispatchers[src] = nil, nil, nil
    if GetPlayerName(src) then
        setDutyState(src, false)
        TriggerClientEvent('ds_polizei:dutyChanged', src, false)
    end
    DS.BroadcastDispatch()
    return true
end

DS.StartDuty, DS.EndDuty = startDuty, endDuty

RegisterNetEvent('ds_polizei:toggleDuty', function(pointIndex)
    local src = source
    local point = Config.Duty.points[tonumber(pointIndex) or 0]
    if not point then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - point.coords) > Config.Duty.radius + 3.0 then return end

    local ok, err
    if Duty[src] then ok, err = endDuty(src) else ok, err = startDuty(src) end
    if not ok then DS.Notify(src, err, 'error') end
end)

AddEventHandler('playerDropped', function()
    local src = source
    if Duty[src] then endDuty(src, true) end
end)

-- Jobwechsel: wer kein Polizist mehr ist, wird ausgestempelt
AddEventHandler('esx:setJob', function(src, job)
    if Duty[src] and not Config.Jobs[job.name] then endDuty(src, true) end
end)

---------------------------------------------------------------------
-- FMS-Status vom Funkgerät
---------------------------------------------------------------------
local lastStatus = {}
RegisterNetEvent('ds_polizei:setStatus', function(status, street)
    local src = source
    status = tonumber(status)
    local unit = Units[src]
    if not unit or not status or not Config.FMS[status] then return end
    if lastStatus[src] and GetGameTimer() - lastStatus[src] < 800 then return end
    lastStatus[src] = GetGameTimer()

    if status == 0 then
        if unit.status == 0 then
            status = 1                -- zweites Drücken hebt den Notruf auf
        else
            DS.CreateEmergency(src, DS.Clean(street, 120))
        end
    end
    unit.status = status
    unit.since = os.time()
    unit.speakRequest = (status == 5 or status == 0) or nil
    TriggerClientEvent('ds_polizei:statusSet', src, status)
    DS.BroadcastDispatch()
end)

-- Leitstelle setzt Status oder gibt Sprechaufforderung (J)
DS.Action('setUnitStatus', { dispatch = true }, function(ctx, data)
    local target = tonumber(data.src)
    local status = tonumber(data.status)
    local unit = target and Units[target]
    if not unit or not status or not Config.FMS[status] or status == 0 then return false, 'Ungültig' end
    unit.status, unit.since, unit.speakRequest = status, os.time(), nil
    TriggerClientEvent('ds_polizei:statusSet', target, status)
    DS.BroadcastDispatch()
    return true
end)

DS.Action('speakPermission', { dispatch = true }, function(ctx, data)
    local target = tonumber(data.src)
    local unit = target and Units[target]
    if not unit then return false, 'Einheit nicht gefunden' end
    unit.speakRequest = nil
    TriggerClientEvent('ds_polizei:radioMessage', target, 'J', 'Sprechaufforderung von ' .. (Units[ctx.src] and Units[ctx.src].callsign or 'Leitstelle'))
    DS.BroadcastDispatch()
    return true
end)

---------------------------------------------------------------------
-- Live-Positionen (OneSync, serverseitig)
---------------------------------------------------------------------
CreateThread(function()
    while true do
        Wait(Config.LiveMap.interval)
        if next(Units) then
            local list = {}
            for src, u in pairs(Units) do
                local ped = GetPlayerPed(src)
                if ped and ped ~= 0 then
                    local c = GetEntityCoords(ped)
                    local veh = GetVehiclePedIsIn(ped, false)
                    list[#list + 1] = {
                        src = src, callsign = u.callsign, name = u.name, status = u.status,
                        x = math.floor(c.x * 10) / 10, y = math.floor(c.y * 10) / 10,
                        h = math.floor(GetEntityHeading(ped)), veh = veh ~= 0,
                    }
                end
            end
            DS.TriggerOnDuty('ds_polizei:positions', list)
        end
    end
end)

---------------------------------------------------------------------
-- pma-voice: Polizeikanäle schützen
---------------------------------------------------------------------
CreateThread(function()
    Wait(1000)
    if GetResourceState('pma-voice') ~= 'started' then
        print('^3[ds_polizei] pma-voice läuft nicht – Funkkanäle werden nicht geschützt.^0')
        return
    end
    for _, ch in ipairs(Config.Radio.restrictedChannels) do
        exports['pma-voice']:addChannelCheck(ch, function(src)
            return Duty[src] ~= nil
        end)
    end
end)

---------------------------------------------------------------------
-- Dienstzeiten-App
---------------------------------------------------------------------
DS.Action('dutyOverview', { duty = false }, function(ctx)
    local result = {
        current = Duty[ctx.src] and Duty[ctx.src].start or nil,
        mine = MySQL.query.await('SELECT `start`, `ende`, `minuten`, `gehalt` FROM `ds_polizei_dienstzeiten` WHERE `identifier` = ? AND `ende` IS NOT NULL ORDER BY `id` DESC LIMIT 30',
            { ctx.identifier }) or {},
        week = MySQL.scalar.await('SELECT COALESCE(SUM(`minuten`),0) FROM `ds_polizei_dienstzeiten` WHERE `identifier` = ? AND `start` > ?',
            { ctx.identifier, os.time() - 7 * 86400 }) or 0,
    }
    if DS.Can(ctx, 'viewAllDuty') then
        local online = {}
        for src, d in pairs(Duty) do
            local u = Units[src]
            online[#online + 1] = { name = d.name, callsign = u and u.callsign, start = d.start, grade = u and u.gradeLabel }
        end
        result.online = online
        result.all = MySQL.query.await([[SELECT `name`, SUM(`minuten`) AS minuten, COUNT(*) AS schichten, SUM(`gehalt`) AS gehalt
            FROM `ds_polizei_dienstzeiten` WHERE `start` > ? GROUP BY `identifier`, `name` ORDER BY minuten DESC LIMIT 100]],
            { os.time() - 7 * 86400 }) or {}
    end
    return result
end)
