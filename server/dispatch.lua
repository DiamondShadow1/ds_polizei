-- Leitstelle: Einsätze, Zuweisung, Notrufe, Schussmeldungen

Calls = {}          -- [id] = call
local nextCallId = 1
local closedOrder = {}

local function vecToTable(c)
    if not c then return nil end
    return { x = math.floor(c.x * 10) / 10, y = math.floor(c.y * 10) / 10, z = math.floor((c.z or 0) * 10) / 10 }
end

---------------------------------------------------------------------
-- Snapshot an alle Beamten im Dienst (gebündelt)
---------------------------------------------------------------------
local pending = false
function DS.DispatchSnapshot()
    local calls, units = {}, {}
    for _, c in pairs(Calls) do calls[#calls + 1] = c end
    table.sort(calls, function(a, b) return a.id > b.id end)
    for src, u in pairs(Units) do
        units[#units + 1] = {
            src = src, callsign = u.callsign, name = u.name, grade = u.gradeLabel,
            status = u.status, call = u.call, since = u.since, speak = u.speakRequest,
            dispatcher = Dispatchers[src] or nil,
        }
    end
    table.sort(units, function(a, b) return (a.callsign or '') < (b.callsign or '') end)
    return { calls = calls, units = units, time = os.time() }
end

function DS.BroadcastDispatch()
    if pending then return end
    pending = true
    SetTimeout(150, function()
        pending = false
        DS.TriggerOnDuty('ds_polizei:dispatch', DS.DispatchSnapshot())
    end)
end

DS.Action('dispatchSnapshot', function() return DS.DispatchSnapshot() end)

---------------------------------------------------------------------
-- Einsätze anlegen
---------------------------------------------------------------------
function DS.CreateCall(data)
    local id = nextCallId
    nextCallId = nextCallId + 1
    local call = {
        id = id,
        title = DS.Clean(data.title or 'Einsatz', 120),
        description = DS.Clean(data.description or '', 1000),
        street = DS.Clean(data.street or 'Unbekannter Ort', 120),
        coords = vecToTable(data.coords),
        priority = math.max(1, math.min(3, tonumber(data.priority) or 2)),
        origin = data.origin or 'system',
        caller = data.caller and DS.Clean(data.caller, 80) or nil,
        area = tonumber(data.area) and math.floor(tonumber(data.area)) or nil,   -- ungefährer Bereich (Meter), z. B. Telefon-Notruf
        link = DS.CleanLink and DS.CleanLink(data.link) or nil,                   -- verknüpfter Einsatz des Rettungsdienstes (ab 5.1.1)
        created = os.time(),
        status = 'offen',
        units = {},
        notes = {},
    }
    Calls[id] = call
    DS.TriggerOnDuty('ds_polizei:newCall', call)
    DS.BroadcastDispatch()
    DS.Log('Neuer Einsatz', id, call.title)
    return id
end

exports('CreateCall', function(data) return DS.CreateCall(data or {}) end)
exports('GetOnDutyCount', function() local n = 0 for _ in pairs(Duty) do n = n + 1 end return n end)
exports('IsOnDuty', function(src) return Duty[src] ~= nil end)

function DS.CreateEmergency(src, street)
    local unit = Units[src]
    if not unit then return end
    local c = GetEntityCoords(GetPlayerPed(src))
    DS.CreateCall({
        title = ('NOTRUF BEAMTER – %s'):format(unit.callsign),
        description = ('%s hat den Notrufknopf am Funkgerät ausgelöst. Sofortige Unterstützung!'):format(unit.name),
        coords = c, street = street ~= '' and street or nil, priority = 1, origin = 'notruf_beamter',
    })
    DS.TriggerOnDuty('ds_polizei:officerEmergency', unit.callsign, vecToTable(c))
end

DS.Action('createCall', function(ctx, data)
    if not data.title or #data.title < 3 then return false, 'Titel fehlt.' end
    local c = data.coords
    if type(c) ~= 'table' or not tonumber(c.x) then c = GetEntityCoords(GetPlayerPed(ctx.src)) end
    local id = DS.CreateCall({
        title = data.title, description = data.description, street = data.street,
        coords = vector3(tonumber(c.x) + 0.0, tonumber(c.y) + 0.0, tonumber(c.z or 0) + 0.0),
        priority = data.priority, origin = 'leitstelle', caller = ctx.name,
    })
    return { id = id }
end)

---------------------------------------------------------------------
-- Zuweisung
---------------------------------------------------------------------
function DS.UnassignUnit(src, callId)
    local call = Calls[callId]
    if call then
        for i = #call.units, 1, -1 do
            if call.units[i] == src then table.remove(call.units, i) end
        end
    end
    if Units[src] and Units[src].call == callId then Units[src].call = nil end
end

local function assign(src, callId, by)
    local call, unit = Calls[callId], Units[src]
    if not call or not unit then return false, 'Einsatz oder Einheit nicht gefunden.' end
    if call.status ~= 'offen' then return false, 'Einsatz ist bereits abgeschlossen.' end
    if unit.call and unit.call ~= callId then DS.UnassignUnit(src, unit.call) end
    for _, s in ipairs(call.units) do if s == src then return true end end

    call.units[#call.units + 1] = src
    unit.call = callId
    call.notes[#call.notes + 1] = { time = os.time(), author = by, text = unit.callsign .. ' zugewiesen' }
    TriggerClientEvent('ds_polizei:assigned', src, call)
    if DS.PartnerNotify then DS.PartnerNotify(call, unit.callsign .. ' alarmiert') end
    return true
end

DS.Action('assignUnit', function(ctx, data)
    local target = tonumber(data.src) or ctx.src
    if target ~= ctx.src and not DS.CanDispatch(ctx) then
        return false, 'Andere Einheiten kann nur die Leitstelle zuweisen.'
    end
    local ok, err = assign(target, tonumber(data.call), Units[ctx.src] and Units[ctx.src].callsign or ctx.name)
    if not ok then return false, err end
    if target == ctx.src and Units[target] then
        Units[target].status, Units[target].since = 3, os.time()
        TriggerClientEvent('ds_polizei:statusSet', target, 3)
    end
    DS.BroadcastDispatch()
    return true
end)

DS.Action('unassignUnit', function(ctx, data)
    local target = tonumber(data.src) or ctx.src
    if target ~= ctx.src and not DS.CanDispatch(ctx) then return false, 'Keine Berechtigung.' end
    DS.UnassignUnit(target, tonumber(data.call))
    DS.BroadcastDispatch()
    return true
end)

DS.Action('addCallNote', function(ctx, data)
    local call = Calls[tonumber(data.call)]
    local text = DS.Clean(data.text or '', 500)
    if not call or #text < 1 then return false, 'Leere Notiz.' end
    call.notes[#call.notes + 1] = { time = os.time(), author = Units[ctx.src] and Units[ctx.src].callsign or ctx.name, text = text }
    DS.BroadcastDispatch()
    return true
end)

DS.Action('setCallPriority', { dispatch = true }, function(ctx, data)
    local call = Calls[tonumber(data.call)]
    if not call then return false end
    call.priority = math.max(1, math.min(3, tonumber(data.priority) or 2))
    DS.BroadcastDispatch()
    return true
end)

DS.Action('closeCall', function(ctx, data)
    local call = Calls[tonumber(data.call)]
    if not call then return false, 'Einsatz nicht gefunden.' end
    if not (DS.CanDispatch(ctx) or DS.Can(ctx, 'closeAnyCall')) then return false, 'Keine Berechtigung.' end
    if call.status ~= 'offen' then return true end

    call.status = 'abgeschlossen'
    call.closed = os.time()
    call.notes[#call.notes + 1] = { time = call.closed, author = Units[ctx.src] and Units[ctx.src].callsign or ctx.name, text = 'Einsatz abgeschlossen' }
    for _, s in ipairs(call.units) do
        if Units[s] and Units[s].call == call.id then Units[s].call = nil end
    end
    if DS.PartnerNotify then DS.PartnerNotify(call, 'Einsatz abgeschlossen') end
    MySQL.insert('INSERT INTO `ds_polizei_einsatzlog` (`einsatz`, `titel`, `ort`, `daten`, `erstellt_am`, `beendet_am`) VALUES (?, ?, ?, ?, ?, ?)',
        { call.id, call.title, call.street, DS.Json(call), call.created, call.closed })

    closedOrder[#closedOrder + 1] = call.id
    while #closedOrder > Config.Dispatch.maxClosedCalls do
        Calls[table.remove(closedOrder, 1)] = nil
    end
    DS.BroadcastDispatch()
    return true
end)

DS.Action('unitMessage', { dispatch = true }, function(ctx, data)
    local target = tonumber(data.src)
    local text = DS.Clean(data.text or '', 80)
    if not target or not Units[target] or #text < 1 then return false end
    TriggerClientEvent('ds_polizei:radioMessage', target, 'LST', text)
    return true
end)

---------------------------------------------------------------------
-- Notruf 110 für alle Spieler
---------------------------------------------------------------------
local lastEmergency = {}
RegisterNetEvent('ds_polizei:emergencyCall', function(text, street)
    local src = source
    text = DS.Clean(text or '', 300)
    if #text < 3 then return DS.Notify(src, 'Bitte beschreibe kurz, was passiert ist: /' .. Config.Dispatch.emergencyCommand .. ' [Text]', 'error') end
    if lastEmergency[src] and os.time() - lastEmergency[src] < Config.Dispatch.emergencyCooldown then
        return DS.Notify(src, 'Du hast gerade erst den Notruf gewählt.', 'error')
    end
    lastEmergency[src] = os.time()

    local onDuty = 0
    for _ in pairs(Duty) do onDuty = onDuty + 1 end
    DS.CreateCall({
        title = 'Notruf ' .. Config.Dispatch.emergencyCommand, description = text, street = street,
        coords = GetEntityCoords(GetPlayerPed(src)), priority = 2, origin = 'notruf', caller = DS.GetName(src),
    })
    if onDuty > 0 then
        DS.Notify(src, ('Notruf %s: Ihr Anruf wurde an die Leitstelle weitergeleitet. Bleiben Sie, wo Sie sind.'):format(Config.Dispatch.emergencyCommand), 'success', 7000)
    else
        DS.Notify(src, ('Notruf %s: Ihr Anruf wurde aufgenommen, derzeit ist aber keine Streife im Dienst.'):format(Config.Dispatch.emergencyCommand), 'warning', 7000)
    end
end)

---------------------------------------------------------------------
-- Schüsse gemeldet (wird von evidence.lua aufgerufen)
---------------------------------------------------------------------
local areaCooldown = {}
function DS.ShotsFired(src, coords, street, weaponLabel)
    local cfg = Config.Dispatch.shotsFired
    if not cfg.enabled then return end
    if cfg.ignorePolice and Duty[src] then return end
    local cell = ('%d:%d'):format(math.floor(coords.x / 250), math.floor(coords.y / 250))
    if areaCooldown[cell] and os.time() - areaCooldown[cell] < cfg.cooldown then return end
    areaCooldown[cell] = os.time()
    if math.random() > cfg.chance then return end

    local fuzz = vector3(coords.x + math.random(-35, 35), coords.y + math.random(-35, 35), coords.z)
    DS.CreateCall({
        title = 'Schüsse gemeldet',
        description = ('Anwohner melden Schussgeräusche (%s). Täterbeschreibung liegt nicht vor.'):format(
            (weaponLabel and weaponLabel:find('Schrot')) and 'laute, dumpfe Knalle' or 'mehrere Schüsse'),
        coords = fuzz, street = street, priority = 1, origin = 'system',
    })
end
