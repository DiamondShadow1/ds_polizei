-- Verkehrsüberwachung: feste und mobile Blitzer, Laserpistole, Messungen im MDT

local inv = exports.ox_inventory
local R = Config.Radar
local Radars = {}            -- [id] = { id, typ, name, x, y, z, h, limit, active, prop, by, byId, created }
local cooldown = {}

local function normPlate(p) return (tostring(p or ''):upper():gsub('%s+', '')) end

---------------------------------------------------------------------
-- Datenbank
---------------------------------------------------------------------
local fineIndex = {}
for _, cat in ipairs(Config.Fines) do
    for _, item in ipairs(cat.items) do fineIndex[item.label] = item.amount end
end

local function fineFor(over)
    local pick
    for _, t in ipairs(R.fines) do if over >= t.over then pick = t end end
    if not pick then return nil end
    return pick.label, fineIndex[pick.label] or 0
end

local function sync()
    local list = {}
    for _, r in pairs(Radars) do
        list[#list + 1] = { id = r.id, typ = r.typ, name = r.name, x = r.x, y = r.y, z = r.z, h = r.h, limit = r.limit, active = r.active, prop = r.prop }
    end
    GlobalState.dsRadars = list
end

CreateThread(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_blitzer` (
        `id` INT NOT NULL AUTO_INCREMENT, `name` VARCHAR(80), `x` FLOAT NOT NULL, `y` FLOAT NOT NULL, `z` FLOAT NOT NULL, `h` FLOAT NOT NULL,
        `tempo` INT NOT NULL, `aufgestellt_von` VARCHAR(100), `identifier` VARCHAR(64), `erstellt_am` INT NOT NULL, PRIMARY KEY (`id`))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_messungen` (
        `id` INT NOT NULL AUTO_INCREMENT, `anlage` VARCHAR(16), `anlage_name` VARCHAR(80), `art` VARCHAR(12) NOT NULL DEFAULT 'blitzer',
        `ort` VARCHAR(120), `kennzeichen` VARCHAR(12), `modell` VARCHAR(60), `farbe` VARCHAR(30),
        `fahrer` VARCHAR(64), `fahrer_name` VARCHAR(100), `halter` VARCHAR(64), `halter_name` VARCHAR(100),
        `tempo` INT NOT NULL, `erlaubt` INT NOT NULL, `ueber` INT NOT NULL, `zeit` INT NOT NULL,
        `status` VARCHAR(12) NOT NULL DEFAULT 'offen', `betrag` INT DEFAULT NULL, `tatbestand` VARCHAR(150), `bearbeitet_von` VARCHAR(100),
        `seed` INT DEFAULT 0, PRIMARY KEY (`id`), KEY `zeit` (`zeit`), KEY `kennzeichen` (`kennzeichen`))]])

    for i, f in ipairs(R.fixed or {}) do
        local id = 'F' .. i
        Radars[id] = { id = id, typ = 'fest', name = f.name or ('Blitzer ' .. i), x = f.coords.x, y = f.coords.y, z = f.coords.z, h = f.coords.w or 0.0,
            limit = f.limit or 50, active = f.active ~= false, prop = f.prop == true }
    end
    if (R.mobile.keepDays or 0) > 0 then
        MySQL.update.await('DELETE FROM ds_polizei_blitzer WHERE erstellt_am < ?', { os.time() - R.mobile.keepDays * 86400 })
    end
    for _, row in ipairs(MySQL.query.await('SELECT * FROM ds_polizei_blitzer') or {}) do
        local id = 'M' .. row.id
        Radars[id] = { id = id, typ = 'mobil', dbId = row.id, name = row.name, x = row.x, y = row.y, z = row.z, h = row.h, limit = row.tempo,
            active = true, prop = true, by = row.aufgestellt_von, byId = row.identifier, created = row.erstellt_am }
    end
    MySQL.update.await('DELETE FROM ds_polizei_messungen WHERE zeit < ?', { os.time() - (R.keepDays or 30) * 86400 })
    sync()
end)

local function ownerOf(plate)
    local v = MySQL.single.await([[SELECT v.owner, u.firstname, u.lastname FROM owned_vehicles v LEFT JOIN users u ON u.identifier = v.owner
        WHERE REPLACE(v.plate, ' ', '') = ? LIMIT 1]], { plate })
    if not v then return nil, nil end
    local n = ((v.firstname or '') .. ' ' .. (v.lastname or '')):gsub('^%s+', ''):gsub('%s+$', '')
    return v.owner, n ~= '' and n or v.owner
end

local function speedOf(veh)
    local ok, v = pcall(GetEntityVelocity, veh)
    if not ok or not v then return 0 end
    return #v * 3.6
end

local function flashNear(x, y, z)
    if not R.flash then return end
    local c = vector3(x, y, z)
    for _, p in ipairs(GetPlayers()) do
        local ped = GetPlayerPed(p)
        if ped ~= 0 and #(GetEntityCoords(ped) - c) < 150.0 then TriggerClientEvent('ds_polizei:radarFlash', p, { x = x, y = y, z = z }) end
    end
end

-- Messung speichern und ggf. sofort Bußgeld erheben
local function storeCapture(c)
    c.seed = math.random(1, 2147483646)
    local label, amount = fineFor(c.ueber)
    c.status, c.betrag, c.tatbestand = 'offen', nil, label
    local auto = c.art == 'blitzer' and R.autoFine and label and amount > 0
    local target, targetName
    if auto then
        if R.identifyDriver and c.fahrer then target, targetName = c.fahrer, c.fahrer_name
        else target, targetName = c.halter or c.fahrer, c.halter_name or c.fahrer_name end
    end
    if auto and target then
        local reason = ('%s (%d km/h statt %d, %s, %s)'):format(label, c.tempo, c.erlaubt, c.anlage_name, os.date('%d.%m. %H:%M', c.zeit))
        DS.IssueFine(target, targetName or '', amount, reason, 'Verkehrsüberwachung')
        c.status, c.betrag, c.bearbeitet_von = 'bussgeld', amount, 'automatisch'
    end
    c.id = MySQL.insert.await([[INSERT INTO ds_polizei_messungen (anlage, anlage_name, art, ort, kennzeichen, modell, farbe, fahrer, fahrer_name, halter, halter_name,
        tempo, erlaubt, ueber, zeit, status, betrag, tatbestand, bearbeitet_von, seed) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)]],
        { c.anlage, c.anlage_name, c.art, c.ort, c.kennzeichen, c.modell, c.farbe, c.fahrer, c.fahrer_name, c.halter, c.halter_name,
          c.tempo, c.erlaubt, c.ueber, c.zeit, c.status, c.betrag, c.tatbestand, c.bearbeitet_von, c.seed })
    DS.TriggerOnDuty('ds_polizei:radarCapture', { id = c.id, plate = c.kennzeichen, speed = c.tempo, limit = c.erlaubt, radar = c.anlage_name, art = c.art })
    return c
end

---------------------------------------------------------------------
-- Blitzer löst aus (Client meldet, Server prüft)
---------------------------------------------------------------------
RegisterNetEvent('ds_polizei:radarHit', function(radarId, reported, street, info)
    local src = source
    local r = Radars[radarId]
    if not R.enabled or not r or not r.active then return end
    local ped = GetPlayerPed(src)
    local veh = GetVehiclePedIsIn(ped, false)
    if not veh or veh == 0 or GetPedInVehicleSeat(veh, -1) ~= ped then return end
    if #(GetEntityCoords(veh) - vector3(r.x, r.y, r.z)) > R.range + 25.0 then return end

    local plate = normPlate(GetVehicleNumberPlateText(veh))
    local key = radarId .. ':' .. plate
    local now = os.time()
    if cooldown[key] and now - cooldown[key] < R.cooldown then return end

    local speed = math.min(tonumber(reported) or 0, 450)
    local server = speedOf(veh)
    if server > 5 then speed = math.min(speed, server * 1.25 + 10) end
    local measured = math.floor(speed) - R.tolerance
    if measured <= r.limit then return end
    cooldown[key] = now

    info = type(info) == 'table' and info or {}
    local owner, ownerName = ownerOf(plate)
    local c = storeCapture({
        anlage = r.id, anlage_name = r.name, art = 'blitzer', ort = DS.Clean(street or '', 120), kennzeichen = plate,
        modell = DS.Clean(info.model or '', 60), farbe = DS.Clean(info.color or '', 30),
        fahrer = DS.GetIdentifier(src), fahrer_name = DS.GetName(src), halter = owner, halter_name = ownerName,
        tempo = measured, erlaubt = r.limit, ueber = measured - r.limit, zeit = now,
    })
    flashNear(r.x, r.y, r.z)
    DS.Notify(src, ('Geblitzt: %d km/h bei erlaubten %d km/h (nach Abzug der Toleranz).'):format(measured, r.limit), 'warning', 8000)
    DS.Log('Blitzer', r.name, plate, measured, c.status)
end)

CreateThread(function()
    while true do
        Wait(120000)
        local limit = os.time() - R.cooldown
        for k, t in pairs(cooldown) do if t < limit then cooldown[k] = nil end end
    end
end)

---------------------------------------------------------------------
-- Mobile Blitzer aufstellen / bedienen / abbauen
---------------------------------------------------------------------
local function limitAllowed(v, list)
    for _, l in ipairs(list) do if l == v then return true end end
    return false
end

lib.callback.register('ds_polizei:radarPlace', function(src, coords, heading, limit, name, street)
    if not R.enabled then return false, 'Blitzer sind deaktiviert.' end
    if not Duty[src] then return false, 'Du musst im Dienst sein.' end
    if (inv:Search(src, 'count', Config.Items.mobileRadar) or 0) < 1 then return false, 'Du hast keinen mobilen Blitzer dabei.' end
    limit = tonumber(limit)
    if not limit or not limitAllowed(limit, R.mobile.limits) then return false, 'Ungültiges Tempolimit.' end
    if type(coords) ~= 'vector3' and type(coords) ~= 'table' then return false, 'Ungültige Position.' end
    local c = vector3(tonumber(coords.x) or 0.0, tonumber(coords.y) or 0.0, tonumber(coords.z) or 0.0)
    if #(GetEntityCoords(GetPlayerPed(src)) - c) > 8.0 then return false, 'Zu weit entfernt.' end

    local identifier, mine = DS.GetIdentifier(src), 0
    for _, r in pairs(Radars) do if r.typ == 'mobil' and r.byId == identifier then mine = mine + 1 end end
    if mine >= R.mobile.maxPerOfficer then return false, ('Du hast schon %d Blitzer aufgestellt.'):format(mine) end
    if not inv:RemoveItem(src, Config.Items.mobileRadar, 1) then return false, 'Blitzer konnte nicht aufgestellt werden.' end

    name = DS.Clean(name or '', 60)
    if name == '' then name = 'Mobil ' .. (DS.Clean(street or '', 50):match('^[^,/]+') or 'Messstelle') end
    local officer, now = DS.GetName(src), os.time()
    local h = (tonumber(heading) or 0.0) % 360.0
    local dbId = MySQL.insert.await('INSERT INTO ds_polizei_blitzer (name, x, y, z, h, tempo, aufgestellt_von, identifier, erstellt_am) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        { name, c.x, c.y, c.z, h, limit, officer, identifier, now })
    local id = 'M' .. dbId
    Radars[id] = { id = id, typ = 'mobil', dbId = dbId, name = name, x = c.x, y = c.y, z = c.z, h = h, limit = limit, active = true, prop = true,
        by = officer, byId = identifier, created = now }
    sync()
    return true, ('„%s“ aufgestellt – misst ab %d km/h (+%d Toleranz).'):format(name, limit, R.tolerance)
end)

local function canControl(src, r)
    local ctx = DS.Context(src)
    if not ctx or not ctx.onDuty then return false end
    if r.typ == 'mobil' and r.byId == ctx.identifier then return true end
    return DS.Can(ctx, 'manageRadar')
end

lib.callback.register('ds_polizei:radarInfo', function(src, id)
    local r = Radars[id]
    if not r or not Duty[src] then return nil end
    local since = os.time() - 86400
    local last = MySQL.query.await('SELECT kennzeichen, tempo, erlaubt, zeit, status FROM ds_polizei_messungen WHERE anlage = ? ORDER BY id DESC LIMIT 6', { r.id }) or {}
    for _, m in ipairs(last) do m.t = os.date('%H:%M', m.zeit) end
    return {
        id = r.id, typ = r.typ, name = r.name, limit = r.limit, active = r.active, by = r.by, created = r.created,
        canControl = canControl(src, r), limits = r.typ == 'mobil' and R.mobile.limits or nil,
        today = MySQL.scalar.await('SELECT COUNT(*) FROM ds_polizei_messungen WHERE anlage = ? AND zeit >= ?', { r.id, since }) or 0,
        last = last,
    }
end)

local function removeMobile(r)
    Radars[r.id] = nil
    MySQL.update.await('DELETE FROM ds_polizei_blitzer WHERE id = ?', { r.dbId })
    sync()
end

lib.callback.register('ds_polizei:radarControl', function(src, id, action, value)
    local r = Radars[id]
    if not r then return false, 'Blitzer nicht gefunden.' end
    if not canControl(src, r) then return false, 'Dafür hast du keine Berechtigung.' end
    if #(GetEntityCoords(GetPlayerPed(src)) - vector3(r.x, r.y, r.z)) > 6.0 then return false, 'Zu weit entfernt.' end
    if action == 'limit' then
        local v = tonumber(value)
        local list = r.typ == 'mobil' and R.mobile.limits or R.lidar.limits
        if not v or not limitAllowed(v, list) then return false, 'Ungültiges Tempolimit.' end
        r.limit = v
        if r.typ == 'mobil' then MySQL.update.await('UPDATE ds_polizei_blitzer SET tempo = ? WHERE id = ?', { v, r.dbId }) end
        sync()
        return true, ('Tempolimit auf %d km/h gesetzt.'):format(v)
    elseif action == 'toggle' then
        r.active = not r.active
        sync()
        return true, r.active and 'Messung eingeschaltet.' or 'Messung ausgeschaltet.'
    elseif action == 'remove' then
        if r.typ ~= 'mobil' then return false, 'Feste Anlagen lassen sich nicht abbauen.' end
        if not inv:CanCarryItem(src, Config.Items.mobileRadar, 1) then return false, 'Dein Inventar ist voll.' end
        removeMobile(r)
        inv:AddItem(src, Config.Items.mobileRadar, 1)
        return true, ('„%s“ abgebaut.'):format(r.name)
    end
    return false, 'Unbekannte Aktion.'
end)

---------------------------------------------------------------------
-- Laserpistole: Messung speichern
---------------------------------------------------------------------
lib.callback.register('ds_polizei:lidarSave', function(src, m)
    if not Duty[src] then return false, 'Du musst im Dienst sein.' end
    if (inv:Search(src, 'count', Config.Items.lidar) or 0) < 1 then return false, 'Du hast keine Laserpistole dabei.' end
    if type(m) ~= 'table' then return false, 'Ungültige Messung.' end
    local limit = tonumber(m.limit)
    if not limit or not limitAllowed(limit, R.lidar.limits) then return false, 'Ungültiges Tempolimit.' end
    local speed = math.min(math.floor(tonumber(m.speed) or 0), 450) - R.tolerance
    local plate = normPlate(DS.Clean(m.plate or '', 12))
    if plate == '' then return false, 'Kein Kennzeichen erfasst.' end

    -- Fahrer prüfen: sitzt der genannte Spieler wirklich am Steuer dieses Fahrzeugs in Reichweite?
    local driver, driverName
    local d = tonumber(m.driver)
    if d and GetPlayerName(d) then
        local dped = GetPlayerPed(d)
        local veh = GetVehiclePedIsIn(dped, false)
        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == dped and normPlate(GetVehicleNumberPlateText(veh)) == plate
            and #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(veh)) <= R.lidar.range + 40.0 then
            local server = speedOf(veh)
            if server > 5 then speed = math.min(speed, math.floor(server * 1.25 + 10)) end
            driver, driverName = DS.GetIdentifier(d), DS.GetName(d)
        end
    end
    local owner, ownerName = ownerOf(plate)
    local officer = DS.GetName(src)
    local c = storeCapture({
        anlage = 'L', anlage_name = 'Laser – ' .. officer, art = 'laser', ort = DS.Clean(m.street or '', 120), kennzeichen = plate,
        modell = DS.Clean(m.model or '', 60), farbe = DS.Clean(m.color or '', 30),
        fahrer = driver, fahrer_name = driverName, halter = owner, halter_name = ownerName,
        tempo = math.max(0, speed), erlaubt = limit, ueber = math.max(0, speed - limit), zeit = os.time(),
    })
    return true, ('Messung #%d gespeichert: %s, %d km/h bei %d.'):format(c.id, plate, c.tempo, limit)
end)

---------------------------------------------------------------------
-- MDT: Verkehrsüberwachung
---------------------------------------------------------------------
local function radarList()
    local since = os.time() - 86400
    local counts = {}
    for _, row in ipairs(MySQL.query.await('SELECT anlage, COUNT(*) AS n FROM ds_polizei_messungen WHERE zeit >= ? GROUP BY anlage', { since }) or {}) do
        counts[row.anlage] = row.n
    end
    local list = {}
    for _, r in pairs(Radars) do
        list[#list + 1] = { id = r.id, typ = r.typ, name = r.name, x = r.x, y = r.y, limit = r.limit, active = r.active, by = r.by, created = r.created, today = counts[r.id] or 0 }
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

DS.Action('radarList', function() return radarList() end)

DS.Action('radarOverview', function(ctx, data)
    local where, args = {}, {}
    local st = DS.Clean(data.status or '', 12)
    if st ~= '' and st ~= 'alle' then where[#where + 1] = 'status = ?'; args[#args + 1] = st end
    local q = DS.Clean(data.query or '', 40):gsub('[%%_]', '')
    if #q >= 2 then
        where[#where + 1] = '(kennzeichen LIKE ? OR fahrer_name LIKE ? OR halter_name LIKE ? OR anlage_name LIKE ?)'
        for _ = 1, 4 do args[#args + 1] = '%' .. q .. '%' end
    end
    local sql = 'SELECT * FROM ds_polizei_messungen' .. (#where > 0 and (' WHERE ' .. table.concat(where, ' AND ')) or '') .. ' ORDER BY id DESC LIMIT 120'
    local since = os.time() - 86400
    local stats = MySQL.single.await([[SELECT COUNT(*) AS n, COALESCE(AVG(ueber), 0) AS avg_over, COALESCE(MAX(tempo), 0) AS max_speed,
        COALESCE(SUM(CASE WHEN status = 'bussgeld' THEN betrag ELSE 0 END), 0) AS fines,
        COALESCE(SUM(CASE WHEN status = 'offen' THEN 1 ELSE 0 END), 0) AS open FROM ds_polizei_messungen WHERE zeit >= ?]], { since }) or {}
    local hours = MySQL.query.await('SELECT FLOOR((zeit - ?) / 3600) AS h, COUNT(*) AS n FROM ds_polizei_messungen WHERE zeit >= ? GROUP BY h', { since, since }) or {}
    return {
        captures = MySQL.query.await(sql, args) or {},
        radars = R.enabled and radarList() or {},
        stats = stats, hours = hours, now = os.time(),
        tolerance = R.tolerance, autoFine = R.autoFine,
        canFine = DS.Can(ctx, 'trafficFines'), canManage = DS.Can(ctx, 'manageRadar'),
        tiers = (function()
            local t = {}
            for _, f in ipairs(R.fines) do t[#t + 1] = { over = f.over, label = f.label, amount = fineIndex[f.label] or 0 } end
            return t
        end)(),
    }
end)

DS.Action('radarFine', { perm = 'trafficFines' }, function(ctx, data)
    local c = MySQL.single.await('SELECT * FROM ds_polizei_messungen WHERE id = ?', { tonumber(data.id) or 0 })
    if not c then return false, 'Messung nicht gefunden.' end
    if c.status ~= 'offen' then return false, 'Diese Messung ist schon bearbeitet.' end
    local label, amount = fineFor(c.ueber)
    if not label or amount <= 0 then return false, 'Für diese Überschreitung ist kein Tatbestand hinterlegt.' end
    local target, name
    if data.to == 'halter' then target, name = c.halter, c.halter_name else target, name = c.fahrer, c.fahrer_name end
    if not target then return false, data.to == 'halter' and 'Kein Halter bekannt.' or 'Fahrer unbekannt – Bescheid an den Halter schicken.' end
    local reason = ('%s (%d km/h statt %d, %s, %s)'):format(label, c.tempo, c.erlaubt, c.anlage_name, os.date('%d.%m. %H:%M', c.zeit))
    local _, paid = DS.IssueFine(target, name or '', amount, reason, ctx.name)
    MySQL.update.await("UPDATE ds_polizei_messungen SET status = 'bussgeld', betrag = ?, tatbestand = ?, bearbeitet_von = ? WHERE id = ?", { amount, label, ctx.name, c.id })
    return { amount = amount, paid = paid, name = name }
end)

DS.Action('radarDismiss', { perm = 'trafficFines' }, function(ctx, data)
    local id = tonumber(data.id) or 0
    local reason = DS.Clean(data.reason or '', 100)
    local n = MySQL.update.await("UPDATE ds_polizei_messungen SET status = 'eingestellt', tatbestand = ?, bearbeitet_von = ? WHERE id = ? AND status = 'offen'",
        { reason ~= '' and ('Eingestellt: ' .. reason) or 'Eingestellt', ctx.name, id })
    if (n or 0) < 1 then return false, 'Messung nicht gefunden oder schon bearbeitet.' end
    return true
end)

DS.Action('radarToggle', { perm = 'manageRadar' }, function(ctx, data)
    local r = Radars[DS.Clean(data.id or '', 16)]
    if not r then return false, 'Blitzer nicht gefunden.' end
    r.active = not r.active
    sync()
    return { active = r.active }
end)

DS.Action('radarRemote', { perm = 'manageRadar' }, function(ctx, data)
    local r = Radars[DS.Clean(data.id or '', 16)]
    if not r or r.typ ~= 'mobil' then return false, 'Nur mobile Blitzer lassen sich einziehen.' end
    removeMobile(r)
    return true
end)
