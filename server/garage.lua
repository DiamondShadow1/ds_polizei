-- Dienstgarage: PD-Fahrzeuge (ingame über /pdgarage einstellbar), Ausparken/Einparken, Fuhrpark im MDT

local G = Config.Garage
if not G or not G.enabled then return end

local Vehicles = {}   -- Liste aus der Datenbank: { id, model, label, grade, livery, extras = {}, garage }
local Garages  = {}   -- { id, label, coords = vec3, spawns = { vec4 }, builtin }
local Out      = {}   -- [plate] = { netId, model, label, identifier, name, callsign, src, since, garage }
local Tokens   = {}   -- [src] = { token, model, plate, garage, t }

local function v3(t) return t and vector3(tonumber(t.x) or 0.0, tonumber(t.y) or 0.0, tonumber(t.z) or 0.0) end
local function v4(t) return t and vector4(tonumber(t.x) or 0.0, tonumber(t.y) or 0.0, tonumber(t.z) or 0.0, tonumber(t.w or t.h) or 0.0) end
local function tbl3(v) return { x = v.x, y = v.y, z = v.z } end
local function tbl4(v) return { x = v.x, y = v.y, z = v.z, w = v.w } end

---------------------------------------------------------------------
-- Laden / Speichern
---------------------------------------------------------------------
local function loadAll()
    Vehicles = {}
    for _, r in ipairs(MySQL.query.await('SELECT * FROM ds_polizei_garage_fahrzeuge ORDER BY sortierung, id') or {}) do
        Vehicles[#Vehicles + 1] = { id = r.id, model = r.model, label = r.label, grade = r.grade or 0, livery = r.livery,
            extras = DS.Decode(r.extras), garage = r.garage }
    end
    Garages = {}
    for i, g in ipairs(G.locations or {}) do
        local spawns = {}
        for _, s in ipairs(g.spawns or {}) do spawns[#spawns + 1] = s end
        Garages[#Garages + 1] = { id = 'cfg' .. i, label = g.label, coords = g.coords, spawns = spawns, builtin = true }
    end
    for _, r in ipairs(MySQL.query.await('SELECT * FROM ds_polizei_garagen ORDER BY id') or {}) do
        local spawns = {}
        for _, s in ipairs(DS.Decode(r.spawns)) do spawns[#spawns + 1] = v4(s) end
        Garages[#Garages + 1] = { id = 'db' .. r.id, dbId = r.id, label = r.label, coords = v3(DS.Decode(r.coords)), spawns = spawns }
    end
end

local function clientGarages()
    local out = {}
    for _, g in ipairs(Garages) do
        local sp = {}
        for _, s in ipairs(g.spawns) do sp[#sp + 1] = tbl4(s) end
        out[#out + 1] = { id = g.id, label = g.label, coords = tbl3(g.coords), spawns = sp, builtin = g.builtin }
    end
    return out
end

local function broadcast() TriggerClientEvent('ds_polizei:garageData', -1, clientGarages()) end

CreateThread(function()
    while not DS.Ready do Wait(200) end
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_garage_fahrzeuge` (
        `id` INT NOT NULL AUTO_INCREMENT, `model` VARCHAR(50) NOT NULL, `label` VARCHAR(80), `grade` INT NOT NULL DEFAULT 0,
        `livery` INT DEFAULT NULL, `extras` VARCHAR(120) DEFAULT NULL, `garage` VARCHAR(16) DEFAULT NULL, `sortierung` INT NOT NULL DEFAULT 0,
        PRIMARY KEY (`id`))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_garagen` (
        `id` INT NOT NULL AUTO_INCREMENT, `label` VARCHAR(80) NOT NULL, `coords` VARCHAR(120) NOT NULL, `spawns` TEXT, `erstellt_von` VARCHAR(100),
        PRIMARY KEY (`id`))]])
    -- Beim allerersten Start die Standard-Fahrzeuge übernehmen
    if (MySQL.scalar.await('SELECT COUNT(*) FROM ds_polizei_garage_fahrzeuge') or 0) == 0 then
        for i, v in ipairs(G.defaultVehicles or {}) do
            MySQL.insert.await('INSERT INTO ds_polizei_garage_fahrzeuge (model, label, grade, sortierung) VALUES (?, ?, ?, ?)', { v.model, v.label, v.grade or 0, i })
        end
    end
    loadAll()
    broadcast()
end)

RegisterNetEvent('ds_polizei:garageRequest', function()
    TriggerClientEvent('ds_polizei:garageData', source, clientGarages())
end)

local function garageById(id) for _, g in ipairs(Garages) do if g.id == id then return g end end end
local function vehicleById(id) for _, v in ipairs(Vehicles) do if v.id == tonumber(id) then return v end end end

local function isAdmin(src)
    local x = DS.GetPlayer(src)
    if x and G.adminGroups[x.getGroup()] then return true end
    if G.adminGrade then
        local ctx = DS.Context(src)
        if ctx and ctx.grade >= G.adminGrade then return true end
    end
    return false
end

---------------------------------------------------------------------
-- Ausparken
---------------------------------------------------------------------
local function cleanupOut()
    for plate, o in pairs(Out) do
        local e = NetworkGetEntityFromNetworkId(o.netId or 0)
        if not o.netId or e == 0 or not DoesEntityExist(e) then
            if not o.pending or os.time() - o.since > 60 then Out[plate] = nil end
        end
    end
end

local function newPlate()
    local pre = (G.platePrefix or 'PD'):upper():gsub('[^%w]', ''):sub(1, 6)
    local digits = math.max(1, 8 - #pre - 1)
    for _ = 1, 60 do
        local num = tostring(math.random(math.floor(10 ^ (digits - 1)), math.floor(10 ^ digits) - 1))
        local plate = (#pre + 1 + #num <= 8) and (pre .. ' ' .. num) or (pre .. num):sub(1, 8)
        if not Out[plate] then return plate end
    end
    return (pre .. tostring(math.random(10, 99))):sub(1, 8)
end

lib.callback.register('ds_polizei:garageList', function(src, garageId)
    local ctx = DS.Context(src)
    if not ctx then return nil end
    cleanupOut()
    local list = {}
    for _, v in ipairs(Vehicles) do
        if not v.garage or v.garage == '' or v.garage == garageId then
            list[#list + 1] = { id = v.id, model = v.model, label = v.label, grade = v.grade, allowed = ctx.grade >= v.grade }
        end
    end
    local mine = {}
    for plate, o in pairs(Out) do if o.identifier == ctx.identifier then mine[#mine + 1] = { plate = plate, label = o.label } end end
    return { vehicles = list, mine = mine, onDuty = ctx.onDuty, admin = isAdmin(src) }
end)

lib.callback.register('ds_polizei:garageTake', function(src, garageId, vehId)
    local ctx = DS.Context(src)
    if not ctx then return false, 'Nur für Polizeibeamte.' end
    if not ctx.onDuty then return false, 'Du musst im Dienst sein.' end
    local g, v = garageById(garageId), vehicleById(vehId)
    if not g or not v then return false, 'Fahrzeug nicht gefunden.' end
    if #(GetEntityCoords(GetPlayerPed(src)) - g.coords) > G.radius + 5.0 then return false, 'Du bist nicht an der Garage.' end
    if ctx.grade < v.grade then return false, 'Dein Rang reicht dafür nicht aus.' end
    if #g.spawns == 0 then return false, 'Für diese Garage ist noch kein Ausparkplatz eingerichtet (/' .. G.adminCommand .. ').' end
    cleanupOut()
    local n = 0
    for _, o in pairs(Out) do if o.identifier == ctx.identifier then n = n + 1 end end
    if n >= (G.maxPerOfficer or 1) then return false, 'Du hast schon ein Dienstfahrzeug draußen. Erst einparken oder zurückgeben.' end
    local plate = newPlate()
    local token = ('%d-%d'):format(src, math.random(100000, 999999))
    Tokens[src] = { token = token, plate = plate, veh = v, garage = g, t = os.time() }
    local cs = DS.GetCallsign(ctx.identifier)
    Out[plate] = { model = v.model, label = v.label, identifier = ctx.identifier, name = ctx.name, callsign = cs, src = src,
        since = os.time(), garage = g.label, pending = true }
    local spawns = {}
    for _, s in ipairs(g.spawns) do spawns[#spawns + 1] = tbl4(s) end
    return true, { token = token, plate = plate, model = v.model, livery = v.livery, extras = v.extras, spawns = spawns, fuel = G.fuel }
end)

RegisterNetEvent('ds_polizei:garageSpawned', function(token, netId)
    local src = source
    local t = Tokens[src]
    if not t or t.token ~= token then return end
    Tokens[src] = nil
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    local o = Out[t.plate]
    if not o or veh == 0 or not DoesEntityExist(veh) then if o then Out[t.plate] = nil end return end
    o.netId, o.pending = tonumber(netId), nil
    Entity(veh).state:set('ds_pdvehicle', { plate = t.plate, by = o.name }, true)
    if G.fuel then Entity(veh).state:set('fuel', G.fuel, true) end
    if G.giveKeys and GetResourceState('ds_schluessel') == 'started' then
        pcall(function() exports.ds_schluessel:GiveTempKey(src, t.plate) end)
    end
end)

RegisterNetEvent('ds_polizei:garageFailed', function(token)
    local src = source
    local t = Tokens[src]
    if t and t.token == token then Out[t.plate] = nil Tokens[src] = nil end
end)

---------------------------------------------------------------------
-- Einparken / zurückgeben
---------------------------------------------------------------------
local function despawn(plate)
    local o = Out[plate]
    if not o then return false end
    local veh = o.netId and NetworkGetEntityFromNetworkId(o.netId)
    if veh and veh ~= 0 and DoesEntityExist(veh) then
        for seat = -1, 6 do
            local ped = GetPedInVehicleSeat(veh, seat)
            if ped ~= 0 and not IsPedAPlayer(ped) then DeleteEntity(ped) end
        end
        DeleteEntity(veh)
    end
    Out[plate] = nil
    return true
end

local function plateOf(veh) return (GetVehicleNumberPlateText(veh) or ''):gsub('^%s+', ''):gsub('%s+$', '') end

lib.callback.register('ds_polizei:garageStore', function(src, netId)
    local ctx = DS.Context(src)
    if not ctx then return false end
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if veh == 0 or not DoesEntityExist(veh) then return false, 'Kein Fahrzeug.' end
    local near = false
    for _, g in ipairs(Garages) do
        if #(GetEntityCoords(veh) - g.coords) <= G.parkRadius + 6.0 then near = true break end
    end
    if not near then return false, 'Du bist nicht an einer Dienstgarage.' end
    local plate = plateOf(veh)
    if not Out[plate] then return false, 'Das ist kein ausgeparktes Dienstfahrzeug.' end
    for seat = 0, 6 do
        local ped = GetPedInVehicleSeat(veh, seat)
        if ped ~= 0 and IsPedAPlayer(ped) then return false, 'Erst müssen alle aussteigen.' end
    end
    return despawn(plate)
end)

lib.callback.register('ds_polizei:garageReturnMine', function(src)
    local ctx = DS.Context(src)
    if not ctx then return false end
    local n = 0
    for plate, o in pairs(Out) do
        if o.identifier == ctx.identifier then
            local veh = o.netId and NetworkGetEntityFromNetworkId(o.netId)
            local occupied = false
            if veh and veh ~= 0 and DoesEntityExist(veh) then
                for seat = -1, 6 do if GetPedInVehicleSeat(veh, seat) ~= 0 then occupied = true end end
            end
            if not occupied and despawn(plate) then n = n + 1 end
        end
    end
    return n > 0, n
end)

---------------------------------------------------------------------
-- MDT: Fuhrpark + Kennzeichen-Abfrage
---------------------------------------------------------------------
DS.Action('fleetList', function(ctx)
    cleanupOut()
    local out = {}
    for plate, o in pairs(Out) do
        if not o.pending then
            out[#out + 1] = { plate = plate, label = o.label, model = o.model, name = o.name, callsign = o.callsign, since = o.since, garage = o.garage }
        end
    end
    table.sort(out, function(a, b) return a.since > b.since end)
    local vehicles = {}
    for _, v in ipairs(Vehicles) do vehicles[#vehicles + 1] = { model = v.model, label = v.label, grade = v.grade } end
    return { out = out, vehicles = vehicles, canManage = DS.Can(ctx, 'manageFleet') }
end)

DS.Action('fleetRecall', { perm = 'manageFleet' }, function(ctx, data)
    local plate = DS.Clean(data.plate or '', 12)
    local o = Out[plate]
    if not o then return false, 'Fahrzeug nicht gefunden.' end
    local veh = o.netId and NetworkGetEntityFromNetworkId(o.netId)
    if veh and veh ~= 0 and DoesEntityExist(veh) then
        for seat = -1, 6 do
            local ped = GetPedInVehicleSeat(veh, seat)
            if ped ~= 0 and IsPedAPlayer(ped) then return false, 'In dem Fahrzeug sitzt gerade jemand.' end
        end
    end
    despawn(plate)
    return true
end)

--- Für die Fahrzeugabfrage: ist das ein ausgeparktes Dienstfahrzeug?
function DS.FleetLookup(plate)
    plate = tostring(plate or ''):gsub('^%s+', ''):gsub('%s+$', ''):upper()
    local o = Out[plate]
    if not o or o.pending then return nil end
    return { plate = plate, label = o.label, model = o.model, name = o.name, callsign = o.callsign, since = o.since, garage = o.garage }
end
function DS.FleetSearch(q)
    q = tostring(q or ''):upper()
    local out = {}
    for plate, o in pairs(Out) do
        if not o.pending and (plate:find(q, 1, true) or (o.name or ''):upper():find(q, 1, true)) then
            out[#out + 1] = { plate = plate, label = o.label, name = o.name, callsign = o.callsign }
        end
    end
    return out
end

---------------------------------------------------------------------
-- Admin: /pdgarage
---------------------------------------------------------------------
lib.addCommand(G.adminCommand, { help = 'Dienstgarage einstellen (Fahrzeuge, Garagen, Ausparkplätze)' }, function(src)
    if not isAdmin(src) then return DS.Notify(src, 'Keine Berechtigung.', 'error') end
    TriggerClientEvent('ds_polizei:garageAdmin', src)
end)

lib.callback.register('ds_polizei:garageAdminData', function(src)
    if not isAdmin(src) then return nil end
    cleanupOut()
    local out = {}
    for plate, o in pairs(Out) do if not o.pending then out[#out + 1] = { plate = plate, label = o.label, name = o.name, callsign = o.callsign } end end
    return { vehicles = Vehicles, garages = clientGarages(), out = out }
end)

local function cleanModel(s) return (tostring(s or ''):lower():gsub('[^%w_%-]', '')):sub(1, 50) end
local function parseExtras(s)
    local out = {}
    for n in tostring(s or ''):gmatch('%d+') do
        local x = tonumber(n)
        if x and x >= 1 and x <= 20 and #out < 20 then out[#out + 1] = x end
    end
    return out
end

lib.callback.register('ds_polizei:garageAdminSave', function(src, action, data)
    if not isAdmin(src) then return false, 'Keine Berechtigung.' end
    data = type(data) == 'table' and data or {}
    local who = DS.GetName(src)
    if action == 'vehicleSave' then
        local model = cleanModel(data.model)
        if model == '' then return false, 'Spawnname fehlt.' end
        local label = DS.Clean(data.label or '', 80)
        if label == '' then label = model end
        local grade = math.max(0, math.floor(tonumber(data.grade) or 0))
        local livery = tonumber(data.livery)
        if livery and livery < 0 then livery = nil end
        local extras = json.encode(parseExtras(data.extras))
        local garage = data.garage and data.garage ~= 'all' and DS.Clean(data.garage, 16) or nil
        if data.id then
            MySQL.update.await('UPDATE ds_polizei_garage_fahrzeuge SET model = ?, label = ?, grade = ?, livery = ?, extras = ?, garage = ? WHERE id = ?',
                { model, label, grade, livery, extras, garage, tonumber(data.id) })
        else
            local sort = (MySQL.scalar.await('SELECT COALESCE(MAX(sortierung), 0) FROM ds_polizei_garage_fahrzeuge') or 0) + 1
            MySQL.insert.await('INSERT INTO ds_polizei_garage_fahrzeuge (model, label, grade, livery, extras, garage, sortierung) VALUES (?, ?, ?, ?, ?, ?, ?)',
                { model, label, grade, livery, extras, garage, sort })
        end
        DS.Log(('%s: Dienstfahrzeug %s (%s) gespeichert'):format(who, label, model))
    elseif action == 'vehicleDelete' then
        MySQL.update.await('DELETE FROM ds_polizei_garage_fahrzeuge WHERE id = ?', { tonumber(data.id) or 0 })
    elseif action == 'vehicleMove' then
        local list = MySQL.query.await('SELECT id FROM ds_polizei_garage_fahrzeuge ORDER BY sortierung, id') or {}
        local idx
        for i, r in ipairs(list) do if r.id == tonumber(data.id) then idx = i end end
        local to = idx and idx + (data.dir == 'up' and -1 or 1)
        if idx and to >= 1 and to <= #list then
            list[idx], list[to] = list[to], list[idx]
            for i, r in ipairs(list) do MySQL.update.await('UPDATE ds_polizei_garage_fahrzeuge SET sortierung = ? WHERE id = ?', { i, r.id }) end
        end
    elseif action == 'garageCreate' then
        local c = GetEntityCoords(GetPlayerPed(src))
        local label = DS.Clean(data.label or '', 80)
        if label == '' then label = 'Dienstgarage' end
        MySQL.insert.await('INSERT INTO ds_polizei_garagen (label, coords, spawns, erstellt_von) VALUES (?, ?, ?, ?)',
            { label, json.encode(tbl3(c)), '[]', who })
    elseif action == 'garageMove' or action == 'garageAddSpawn' or action == 'garageClearSpawns' or action == 'garageRename' or action == 'garageDelete' then
        local g = garageById(data.id)
        if not g then return false, 'Garage nicht gefunden.' end
        if g.builtin then return false, 'Diese Garage steht in der config.lua (Config.Garage.locations) – dort ändern.' end
        if action == 'garageMove' then
            MySQL.update.await('UPDATE ds_polizei_garagen SET coords = ? WHERE id = ?', { json.encode(tbl3(GetEntityCoords(GetPlayerPed(src)))), g.dbId })
        elseif action == 'garageAddSpawn' then
            local ped = GetPlayerPed(src)
            local veh = GetVehiclePedIsIn(ped, false)
            local e = veh ~= 0 and veh or ped
            local c = GetEntityCoords(e)
            local spawns = {}
            for _, s in ipairs(g.spawns) do spawns[#spawns + 1] = tbl4(s) end
            spawns[#spawns + 1] = { x = c.x, y = c.y, z = c.z, w = GetEntityHeading(e) }
            if #spawns > 12 then return false, 'Maximal 12 Ausparkplätze pro Garage.' end
            MySQL.update.await('UPDATE ds_polizei_garagen SET spawns = ? WHERE id = ?', { json.encode(spawns), g.dbId })
        elseif action == 'garageClearSpawns' then
            MySQL.update.await("UPDATE ds_polizei_garagen SET spawns = '[]' WHERE id = ?", { g.dbId })
        elseif action == 'garageRename' then
            local label = DS.Clean(data.label or '', 80)
            if label == '' then return false end
            MySQL.update.await('UPDATE ds_polizei_garagen SET label = ? WHERE id = ?', { label, g.dbId })
        elseif action == 'garageDelete' then
            MySQL.update.await('DELETE FROM ds_polizei_garagen WHERE id = ?', { g.dbId })
        end
    elseif action == 'recall' then
        despawn(DS.Clean(data.plate or '', 12))
    else
        return false
    end
    loadAll()
    broadcast()
    return true
end)

AddEventHandler('playerDropped', function() Tokens[source] = nil end)
