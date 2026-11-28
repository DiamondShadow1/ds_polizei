-- MDT-Daten: Personen, Fahrzeuge, Akten, Haftbefehle, Fahndung, Bußgelder

local function like(s) return '%' .. DS.Clean(s or '', 60):gsub('[%%_]', '') .. '%' end

local function fullName(row)
    local n = ((row.firstname or '') .. ' ' .. (row.lastname or '')):gsub('^%s+', ''):gsub('%s+$', '')
    return n
end

local function vehicleModel(json)
    local v = DS.Decode(json)
    return v.model
end

---------------------------------------------------------------------
-- PERSONEN
---------------------------------------------------------------------
DS.Action('searchPersons', function(ctx, data)
    local q = data.query or ''
    if #q < 2 then return {} end
    local rows = MySQL.query.await([[SELECT u.identifier, u.firstname, u.lastname, u.dateofbirth, u.sex,
            p.foto, p.gefaehrlich,
            (SELECT COUNT(*) FROM ds_polizei_haftbefehle h WHERE h.identifier = u.identifier AND h.aktiv = 1) AS haftbefehle
        FROM users u LEFT JOIN ds_polizei_personen p ON p.identifier = u.identifier
        WHERE CONCAT(u.firstname, ' ', u.lastname) LIKE ? OR u.dateofbirth LIKE ?
        ORDER BY u.lastname LIMIT 30]], { like(q), like(q) }) or {}
    for _, r in ipairs(rows) do r.name = fullName(r) end
    return rows
end)

DS.Action('getPerson', function(ctx, data)
    local id = DS.Clean(data.identifier or '', 64)
    local u = MySQL.single.await('SELECT * FROM users WHERE identifier = ?', { id })
    if not u then return false, 'Person nicht gefunden.' end

    local profile = MySQL.single.await('SELECT * FROM ds_polizei_personen WHERE identifier = ?', { id }) or {}
    local okLic, licenses = pcall(function()
        return MySQL.query.await('SELECT COALESCE(l.label, ul.type) AS label FROM user_licenses ul LEFT JOIN licenses l ON l.type = ul.type WHERE ul.owner = ?', { id })
    end)
    local vehicles = MySQL.query.await('SELECT plate, vehicle FROM owned_vehicles WHERE owner = ?', { id }) or {}
    for _, v in ipairs(vehicles) do v.model = vehicleModel(v.vehicle); v.vehicle = nil end

    return {
        identifier = id,
        name = fullName(u),
        dateofbirth = u.dateofbirth, sex = u.sex, height = u.height,
        phone = u.phone_number,
        job = u.job,
        notes = profile.notizen or '', photo = profile.foto or '', dangerous = profile.gefaehrlich == 1,
        licenses = okLic and licenses or {},
        vehicles = vehicles,
        warrants = MySQL.query.await('SELECT * FROM ds_polizei_haftbefehle WHERE identifier = ? ORDER BY aktiv DESC, id DESC LIMIT 20', { id }) or {},
        fines = MySQL.query.await('SELECT * FROM ds_polizei_bussgelder WHERE identifier = ? ORDER BY id DESC LIMIT 25', { id }) or {},
        records = MySQL.query.await('SELECT id, titel, typ, erstellt_am FROM ds_polizei_akten WHERE personen LIKE ? ORDER BY id DESC LIMIT 25',
            { '%"' .. id .. '"%' }) or {},
        afis = DS.GetAfis and DS.GetAfis(id) or nil,
    }
end)

DS.Action('savePerson', function(ctx, data)
    local id = DS.Clean(data.identifier or '', 64)
    if id == '' then return false end
    local photo = DS.Clean(data.photo or '', 255)
    if photo ~= '' and not photo:match('^https://') then return false, 'Foto-Link muss mit https:// beginnen.' end
    MySQL.insert.await([[INSERT INTO ds_polizei_personen (identifier, notizen, foto, gefaehrlich) VALUES (?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE notizen = VALUES(notizen), foto = VALUES(foto), gefaehrlich = VALUES(gefaehrlich)]],
        { id, DS.Clean(data.notes or '', 5000), photo, data.dangerous and 1 or 0 })
    return true
end)

---------------------------------------------------------------------
-- FAHRZEUGE
---------------------------------------------------------------------
DS.Action('searchVehicles', function(ctx, data)
    local q = data.query or ''
    if #q < 2 then return {} end
    local rows = MySQL.query.await([[SELECT v.plate, v.vehicle, v.owner, u.firstname, u.lastname, f.gestohlen,
            (SELECT COUNT(*) FROM ds_polizei_fahndung b WHERE b.typ = 'fahrzeug' AND b.aktiv = 1 AND b.bezug = v.plate) AS fahndung
        FROM owned_vehicles v
        LEFT JOIN users u ON u.identifier = v.owner
        LEFT JOIN ds_polizei_fahrzeuge f ON f.plate = v.plate
        WHERE v.plate LIKE ? OR CONCAT(u.firstname, ' ', u.lastname) LIKE ?
        LIMIT 30]], { like(q), like(q) }) or {}
    for _, r in ipairs(rows) do
        r.model = vehicleModel(r.vehicle); r.vehicle = nil
        r.ownerName = fullName(r); r.firstname, r.lastname = nil, nil
    end
    -- ausgeparkte Dienstfahrzeuge
    if DS.FleetSearch then
        for _, f in ipairs(DS.FleetSearch(q)) do
            rows[#rows + 1] = { plate = f.plate, model = GetHashKey(f.model or ''), ownerName = ('%s · %s %s'):format(Config.OrgShort, f.callsign or '', f.name or ''), pd = true }
        end
    end
    return rows
end)

DS.Action('getVehicle', function(ctx, data)
    local plate = DS.Clean(data.plate or '', 12)
    local v = MySQL.single.await([[SELECT v.plate, v.vehicle, v.owner, v.stored, u.firstname, u.lastname
        FROM owned_vehicles v LEFT JOIN users u ON u.identifier = v.owner WHERE v.plate = ?]], { plate })
    if not v then
        local f = DS.FleetLookup and DS.FleetLookup(plate)
        if f then
            return { plate = f.plate, model = GetHashKey(f.model or ''), ownerName = Config.OrgName, pd = f, notes = '', stolen = false, stored = false, bolos = {} }
        end
        return false, 'Kennzeichen nicht registriert.'
    end
    local extra = MySQL.single.await('SELECT * FROM ds_polizei_fahrzeuge WHERE plate = ?', { plate }) or {}
    return {
        plate = v.plate, model = vehicleModel(v.vehicle), owner = v.owner, ownerName = fullName(v),
        stored = v.stored == 1 or v.stored == true,
        notes = extra.notizen or '', stolen = extra.gestohlen == 1,
        bolos = MySQL.query.await("SELECT * FROM ds_polizei_fahndung WHERE typ = 'fahrzeug' AND bezug = ? ORDER BY id DESC LIMIT 10", { plate }) or {},
    }
end)

DS.Action('saveVehicle', function(ctx, data)
    local plate = DS.Clean(data.plate or '', 12)
    if plate == '' then return false end
    MySQL.insert.await([[INSERT INTO ds_polizei_fahrzeuge (plate, notizen, gestohlen) VALUES (?, ?, ?)
        ON DUPLICATE KEY UPDATE notizen = VALUES(notizen), gestohlen = VALUES(gestohlen)]],
        { plate, DS.Clean(data.notes or '', 3000), data.stolen and 1 or 0 })
    DS.RefreshPlates()
    return true
end)

---------------------------------------------------------------------
-- AKTEN
---------------------------------------------------------------------
DS.Action('listRecords', function(ctx, data)
    local q = data.query or ''
    if #q >= 2 then
        return MySQL.query.await('SELECT id, titel, typ, erstellt_von, erstellt_am FROM ds_polizei_akten WHERE titel LIKE ? OR inhalt LIKE ? OR personen LIKE ? ORDER BY id DESC LIMIT 60',
            { like(q), like(q), like(q) }) or {}
    end
    return MySQL.query.await('SELECT id, titel, typ, erstellt_von, erstellt_am FROM ds_polizei_akten ORDER BY id DESC LIMIT 60') or {}
end)

DS.Action('getRecord', function(ctx, data)
    local r = MySQL.single.await('SELECT * FROM ds_polizei_akten WHERE id = ?', { tonumber(data.id) })
    if not r then return false, 'Akte nicht gefunden.' end
    r.personen, r.beamte, r.beweise = DS.Decode(r.personen), DS.Decode(r.beamte), DS.Decode(r.beweise)
    return r
end)

DS.Action('saveRecord', function(ctx, data)
    local titel = DS.Clean(data.titel or '', 150)
    if #titel < 3 then return false, 'Bitte einen Titel angeben.' end
    local typ = DS.Clean(data.typ or Config.RecordTypes[1], 40)
    local inhalt = DS.Clean(data.inhalt or '', 60000)

    local personen, beamte, beweise = {}, {}, {}
    for _, p in ipairs(type(data.personen) == 'table' and data.personen or {}) do
        personen[#personen + 1] = { identifier = DS.Clean(p.identifier, 64), name = DS.Clean(p.name, 100) }
    end
    for _, b in ipairs(type(data.beamte) == 'table' and data.beamte or {}) do beamte[#beamte + 1] = DS.Clean(b, 60) end
    for _, e in ipairs(type(data.beweise) == 'table' and data.beweise or {}) do beweise[#beweise + 1] = DS.Clean(e, 16) end

    local now = os.time()
    local id = tonumber(data.id)
    if id then
        MySQL.update.await('UPDATE ds_polizei_akten SET titel = ?, typ = ?, inhalt = ?, personen = ?, beamte = ?, beweise = ?, geaendert_am = ? WHERE id = ?',
            { titel, typ, inhalt, DS.Json(personen), DS.Json(beamte), DS.Json(beweise), now, id })
    else
        id = MySQL.insert.await('INSERT INTO ds_polizei_akten (titel, typ, inhalt, personen, beamte, beweise, erstellt_von, erstellt_am, geaendert_am) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
            { titel, typ, inhalt, DS.Json(personen), DS.Json(beamte), DS.Json(beweise), ctx.name, now, now })
    end
    for _, evId in ipairs(beweise) do
        MySQL.update('UPDATE ds_polizei_beweise SET akte = ? WHERE id = ?', { id, evId })
    end
    return { id = id }
end)

DS.Action('deleteRecord', { perm = 'deleteRecords' }, function(ctx, data)
    MySQL.update.await('DELETE FROM ds_polizei_akten WHERE id = ?', { tonumber(data.id) })
    return true
end)

---------------------------------------------------------------------
-- HAFTBEFEHLE & FAHNDUNG
---------------------------------------------------------------------
DS.Action('listWanted', function()
    return {
        warrants = MySQL.query.await('SELECT * FROM ds_polizei_haftbefehle ORDER BY aktiv DESC, id DESC LIMIT 80') or {},
        bolos = MySQL.query.await('SELECT * FROM ds_polizei_fahndung ORDER BY aktiv DESC, id DESC LIMIT 80') or {},
    }
end)

DS.Action('createWarrant', function(ctx, data)
    local id = DS.Clean(data.identifier or '', 64)
    local grund = DS.Clean(data.grund or '', 2000)
    if id == '' or #grund < 3 then return false, 'Person und Grund angeben.' end
    MySQL.insert.await('INSERT INTO ds_polizei_haftbefehle (identifier, name, grund, erstellt_von, erstellt_am) VALUES (?, ?, ?, ?, ?)',
        { id, DS.Clean(data.name or '', 100), grund, ctx.name, os.time() })
    DS.TriggerOnDuty('ds_polizei:mdtToast', 'Haftbefehl', ('Neuer Haftbefehl gegen %s'):format(DS.Clean(data.name or '', 100)), 'warning')
    return true
end)

DS.Action('setWarrant', function(ctx, data)
    MySQL.update.await('UPDATE ds_polizei_haftbefehle SET aktiv = ? WHERE id = ?', { data.aktiv and 1 or 0, tonumber(data.id) })
    return true
end)

DS.Action('deleteWarrant', { perm = 'deleteRecords' }, function(ctx, data)
    MySQL.update.await('DELETE FROM ds_polizei_haftbefehle WHERE id = ?', { tonumber(data.id) })
    return true
end)

DS.Action('createBolo', function(ctx, data)
    local typ = data.typ == 'person' and 'person' or 'fahrzeug'
    local bezug = DS.Clean(data.bezug or '', 100)
    if typ == 'fahrzeug' then bezug = bezug:upper() end
    if #bezug < 2 then return false, 'Kennzeichen bzw. Person angeben.' end
    MySQL.insert.await('INSERT INTO ds_polizei_fahndung (typ, bezug, beschreibung, erstellt_von, erstellt_am) VALUES (?, ?, ?, ?, ?)',
        { typ, bezug, DS.Clean(data.beschreibung or '', 2000), ctx.name, os.time() })
    DS.TriggerOnDuty('ds_polizei:mdtToast', 'Fahndung', ('Neue Fahndung: %s'):format(bezug), 'warning')
    DS.RefreshPlates()
    return true
end)

DS.Action('setBolo', function(ctx, data)
    MySQL.update.await('UPDATE ds_polizei_fahndung SET aktiv = ? WHERE id = ?', { data.aktiv and 1 or 0, tonumber(data.id) })
    DS.RefreshPlates()
    return true
end)

---------------------------------------------------------------------
-- BUSSGELDER
---------------------------------------------------------------------
-- Erlaubte Tatbestände aus der Config (Beträge kommen nie vom Client)
local fineIndex = {}
for _, cat in ipairs(Config.Fines) do
    for _, item in ipairs(cat.items) do fineIndex[item.label] = item.amount end
end

local function collectFine(xTarget, amount, reason)
    local src = xTarget.source
    if DS.RemoveMoney(src, Config.Economy.fineAccount, amount, 'Bußgeld ' .. Config.OrgShort) then
        DS.BookFine(amount, reason)
        return true
    end
    return false
end

--- Bußgeld ausstellen (auch für andere Teile des Scripts, z. B. Blitzer).
--- Zieht sofort ein, wenn die Person online ist und genug Geld hat, sonst beim nächsten Login.
function DS.IssueFine(identifier, name, total, reason, issuer)
    local paid = false
    local xTarget = DS.GetPlayerFromIdentifier(identifier)
    if xTarget then
        paid = collectFine(xTarget, total, reason)
        DS.Notify(xTarget.source, paid
            and ('Bußgeld über %s $ wurde von deinem Konto abgebucht: %s'):format(total, reason)
            or ('Bußgeld über %s $ offen – dein Kontostand reicht nicht. Es wird beim nächsten Login eingezogen.'):format(total),
            paid and 'inform' or 'warning', 10000)
    end
    local fineId = MySQL.insert.await('INSERT INTO ds_polizei_bussgelder (identifier, name, betrag, grund, bezahlt, erstellt_von, erstellt_am) VALUES (?, ?, ?, ?, ?, ?, ?)',
        { identifier, name, total, reason, paid and 1 or 0, issuer, os.time() })
    return fineId, paid, xTarget ~= nil
end

DS.Action('issueFine', function(ctx, data)
    local id = DS.Clean(data.identifier or '', 64)
    if id == '' then return false, 'Keine Person ausgewählt.' end
    local total, labels = 0, {}
    for _, label in ipairs(type(data.items) == 'table' and data.items or {}) do
        local amount = fineIndex[label]
        if amount then total = total + amount; labels[#labels + 1] = label end
    end
    if total <= 0 then return false, 'Keine Tatbestände ausgewählt.' end
    local note = DS.Clean(data.note or '', 300)
    local reason = table.concat(labels, ', ') .. (note ~= '' and (' – ' .. note) or '')
    local name = DS.Clean(data.name or '', 100)

    local fineId, paid, online = DS.IssueFine(id, name, total, reason, ctx.name)
    return { id = fineId, total = total, paid = paid, online = online }
end)

DS.Action('listFines', function()
    return MySQL.query.await('SELECT * FROM ds_polizei_bussgelder ORDER BY id DESC LIMIT 50') or {}
end)

-- Offene Bußgelder beim Login einziehen
AddEventHandler('esx:playerLoaded', function(src, xPlayer)
    SetTimeout(15000, function()
        if not GetPlayerName(src) then return end
        local open = MySQL.query.await('SELECT id, betrag, grund FROM ds_polizei_bussgelder WHERE identifier = ? AND bezahlt = 0', { xPlayer.identifier }) or {}
        for _, f in ipairs(open) do
            if collectFine(xPlayer, f.betrag, f.grund) then
                MySQL.update('UPDATE ds_polizei_bussgelder SET bezahlt = 1 WHERE id = ?', { f.id })
                DS.Notify(src, ('Offenes Bußgeld über %s $ wurde eingezogen.'):format(f.betrag), 'inform', 8000)
            end
        end
    end)
end)
