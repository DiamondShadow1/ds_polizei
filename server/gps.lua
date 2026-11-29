-- Fahrzeugortung: Jedes Spielerfahrzeug hat ab Werk einen GPS-Sender.
-- Die Polizei ortet per Kennzeichen im MDT. Der Sender kann ausgebaut (Signal weg) und wieder eingebaut werden.

local G = Config.GPS
if not G or not G.enabled then return end

CreateThread(function()
    while not DS.Ready do Wait(200) end
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_gps` (
        `plate` VARCHAR(12) NOT NULL, `ausgebaut` TINYINT(1) NOT NULL DEFAULT 0, `ausgebaut_am` INT DEFAULT NULL,
        `ausgebaut_von` VARCHAR(64) DEFAULT NULL, `eingebaut_am` INT DEFAULT NULL,
        PRIMARY KEY (`plate`))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_gps_log` (
        `id` INT NOT NULL AUTO_INCREMENT, `plate` VARCHAR(12) NOT NULL, `identifier` VARCHAR(64) NOT NULL,
        `name` VARCHAR(100), `zeit` INT NOT NULL, `ergebnis` VARCHAR(20) NOT NULL,
        PRIMARY KEY (`id`), KEY `plate` (`plate`))]])
end)

local function trim(p) return (tostring(p or ''):gsub('^%s+', ''):gsub('%s+$', '')):upper() end

local function isOwned(plate)
    return MySQL.scalar.await('SELECT 1 FROM owned_vehicles WHERE plate = ?', { plate }) ~= nil
end

--- Status des Senders: 'aktiv', 'ausgebaut' oder 'keiner' (kein Spielerfahrzeug)
local function senderState(plate)
    if not isOwned(plate) then return 'keiner' end
    local r = MySQL.single.await('SELECT ausgebaut, ausgebaut_am FROM ds_polizei_gps WHERE plate = ?', { plate })
    if r and (r.ausgebaut == 1 or r.ausgebaut == true) then return 'ausgebaut', r.ausgebaut_am end
    return 'aktiv'
end
DS.GpsState = senderState

--- Fahrzeug in der Welt finden (OneSync)
local function findVehicle(plate)
    for _, veh in ipairs(GetAllVehicles()) do
        if DoesEntityExist(veh) and trim(GetVehicleNumberPlateText(veh)) == plate then return veh end
    end
end

---------------------------------------------------------------------
-- MDT: Ortung
---------------------------------------------------------------------
local lastLocate, following = {}, {}

local function log(ctx, plate, result)
    MySQL.insert('INSERT INTO ds_polizei_gps_log (plate, identifier, name, zeit, ergebnis) VALUES (?, ?, ?, ?, ?)',
        { plate, ctx.identifier, ctx.name, os.time(), result })
end

DS.Action('gpsLocate', function(ctx, data)
    if not DS.Can(ctx, 'vehicleTrack') then return false, 'Dein Rang reicht für eine Fahrzeugortung nicht aus.' end
    local plate = trim(DS.Clean(data.plate or '', 12))
    if plate == '' then return false, 'Kein Kennzeichen.' end
    local now = os.time()
    -- Verfolgen nur für das zuletzt geortete Fahrzeug und nur in der eingestellten Zeit
    if data.follow then
        local f = following[ctx.src]
        if not f or f.plate ~= plate or now > f.untilTime then return { found = false, ended = true, reason = 'Verfolgung beendet.' } end
    end
    if not data.follow and lastLocate[ctx.src] and now - lastLocate[ctx.src] < (G.cooldown or 0) then
        return false, ('Bitte %d Sekunden warten.'):format((G.cooldown or 0) - (now - lastLocate[ctx.src]))
    end
    if not data.follow then lastLocate[ctx.src] = now end

    local state, since = senderState(plate)
    if state == 'keiner' then
        if not data.follow then log(ctx, plate, 'kein_sender') end
        return { found = false, reason = 'Für dieses Kennzeichen ist kein GPS-Sender registriert.' }
    end
    if state == 'ausgebaut' then
        if not data.follow then log(ctx, plate, 'ausgebaut') end
        return { found = false, removed = true, since = since,
            reason = 'Kein Signal – der GPS-Sender wurde ausgebaut.' }
    end
    local veh = findVehicle(plate)
    if not veh then
        if not data.follow then log(ctx, plate, 'kein_signal') end
        return { found = false, reason = 'Kein Signal – das Fahrzeug ist abgestellt oder nicht unterwegs.' }
    end
    local c = GetEntityCoords(veh)
    local speed = math.floor(GetEntitySpeed(veh) * 3.6 + 0.5)
    if not data.follow then
        log(ctx, plate, 'geortet')
        following[ctx.src] = { plate = plate, untilTime = now + (G.followSeconds or 0) }
    end
    return { found = true, plate = plate, x = c.x, y = c.y, z = c.z, speed = speed, time = now, follow = G.followSeconds or 0 }
end)

-- Für die Fahrzeugabfrage: Status des Senders
DS.Action('gpsInfo', function(ctx, data)
    local plate = trim(DS.Clean(data.plate or '', 12))
    local state, since = senderState(plate)
    local last = MySQL.single.await('SELECT name, zeit, ergebnis FROM ds_polizei_gps_log WHERE plate = ? ORDER BY id DESC LIMIT 1', { plate })
    return { state = state, since = since, canTrack = DS.Can(ctx, 'vehicleTrack'), last = last }
end)

---------------------------------------------------------------------
-- Sender aus- und einbauen (alle Spieler)
---------------------------------------------------------------------
local function nearVehicle(src, netId)
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if not veh or veh == 0 or not DoesEntityExist(veh) or GetEntityType(veh) ~= 2 then return nil end
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(veh)) > 4.0 then return nil end
    return veh, trim(GetVehicleNumberPlateText(veh))
end

lib.callback.register('ds_polizei:gpsCheck', function(src, netId)
    local veh, plate = nearVehicle(src, netId)
    if not veh then return nil end
    local state = senderState(plate)
    local hasTool = not G.removeTool or (exports.ox_inventory:Search(src, 'count', G.removeTool) or 0) > 0
    local hasSender = (exports.ox_inventory:Search(src, 'count', Config.Items.gpsSender) or 0) > 0
    return { plate = plate, state = state, hasTool = hasTool, hasSender = hasSender }
end)

lib.callback.register('ds_polizei:gpsRemove', function(src, netId)
    local veh, plate = nearVehicle(src, netId)
    if not veh then return false, 'Kein Fahrzeug in der Nähe.' end
    if senderState(plate) ~= 'aktiv' then return false, 'In diesem Fahrzeug ist kein GPS-Sender verbaut.' end
    if G.removeTool and (exports.ox_inventory:Search(src, 'count', G.removeTool) or 0) < 1 then
        return false, 'Dafür brauchst du Werkzeug.'
    end
    local x = ESX.GetPlayerFromId(src)
    MySQL.insert.await([[INSERT INTO ds_polizei_gps (plate, ausgebaut, ausgebaut_am, ausgebaut_von) VALUES (?, 1, ?, ?)
        ON DUPLICATE KEY UPDATE ausgebaut = 1, ausgebaut_am = VALUES(ausgebaut_am), ausgebaut_von = VALUES(ausgebaut_von)]],
        { plate, os.time(), x and x.identifier or '' })
    if G.giveSenderOnRemove and exports.ox_inventory:CanCarryItem(src, Config.Items.gpsSender, 1) then
        exports.ox_inventory:AddItem(src, Config.Items.gpsSender, 1)
    end
    return true, plate
end)

lib.callback.register('ds_polizei:gpsInstall', function(src, netId)
    local veh, plate = nearVehicle(src, netId)
    if not veh then return false, 'Kein Fahrzeug in der Nähe.' end
    local state = senderState(plate)
    if state == 'keiner' then return false, 'Das Fahrzeug ist nicht zugelassen – kein Sender möglich.' end
    if state == 'aktiv' then return false, 'Das Fahrzeug hat bereits einen GPS-Sender.' end
    if not exports.ox_inventory:RemoveItem(src, Config.Items.gpsSender, 1) then return false, 'Du hast keinen GPS-Sender dabei.' end
    MySQL.update.await('UPDATE ds_polizei_gps SET ausgebaut = 0, eingebaut_am = ? WHERE plate = ?', { os.time(), plate })
    return true, plate
end)

AddEventHandler('playerDropped', function() lastLocate[source], following[source] = nil, nil end)
