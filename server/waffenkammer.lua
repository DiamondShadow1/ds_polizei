-- Waffenkammer: Dienstwaffen mit Seriennummer ausgeben/zurücknehmen, Ausgabebuch im MDT

local A = Config.Armory
if not A or not A.enabled then return end

CreateThread(function()
    while not DS.Ready do Wait(200) end
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_waffenkammer` (
        `id` INT NOT NULL AUTO_INCREMENT, `serial` VARCHAR(32) DEFAULT NULL, `waffe` VARCHAR(50) NOT NULL, `label` VARCHAR(80),
        `identifier` VARCHAR(64) NOT NULL, `name` VARCHAR(100), `callsign` VARCHAR(16),
        `ausgegeben` INT NOT NULL, `zurueck` INT DEFAULT NULL, `status` VARCHAR(16) NOT NULL DEFAULT 'ausgegeben', `vermerk` VARCHAR(255) DEFAULT NULL,
        PRIMARY KEY (`id`), UNIQUE KEY `serial` (`serial`), KEY `identifier` (`identifier`), KEY `status` (`status`))]])
end)

local WEAPON, EQUIP = {}, {}
for _, w in ipairs(A.weapons) do WEAPON[w.name:upper()] = w end
for _, e in ipairs(A.equipment or {}) do EQUIP[e.name] = e end

local function nearArmory(src)
    local c = GetEntityCoords(GetPlayerPed(src))
    for _, l in ipairs(A.locations) do
        if #(c - l.coords) <= A.radius + 3.0 then return true end
    end
    return false
end

local function checkOfficer(src)
    local ctx = DS.Context(src)
    if not ctx then return nil, 'Nur für Polizeibeamte.' end
    if not ctx.onDuty then return nil, 'Du musst im Dienst sein.' end
    if not nearArmory(src) then return nil, 'Du bist nicht an der Waffenkammer.' end
    return ctx
end

local function holderLabel(ctx)
    local cs = DS.GetCallsign(ctx.identifier)
    return ('%s %s'):format(cs or '', ctx.name):gsub('^%s+', ''), cs
end

--- Slot einer Dienstwaffe im Inventar des Beamten (nach Seriennummer)
local function findSlot(src, weapon, serial)
    local ok, slots = pcall(function() return exports.ox_inventory:Search(src, 'slots', weapon, { serial = serial }) end)
    if ok and type(slots) == 'table' then
        for _, s in pairs(slots) do if type(s) == 'table' and s.slot then return s.slot end end
    end
    return nil
end

local function countItem(src, name)
    local ok, n = pcall(function() return exports.ox_inventory:Search(src, 'count', name) end)
    return ok and (tonumber(n) or 0) or 0
end

---------------------------------------------------------------------
-- Zustand für das Waffenkammer-Menü
---------------------------------------------------------------------
lib.callback.register('ds_polizei:armoryState', function(src)
    local ctx, err = checkOfficer(src)
    if not ctx then return { error = err } end
    local issued = MySQL.query.await("SELECT id, serial, waffe, ausgegeben FROM ds_polizei_waffenkammer WHERE identifier = ? AND status = 'ausgegeben'",
        { ctx.identifier }) or {}
    local byWeapon = {}
    for _, r in ipairs(issued) do
        r.inInventory = findSlot(src, r.waffe, r.serial) ~= nil
        r.when = os.date('%d.%m. %H:%M', r.ausgegeben)
        byWeapon[r.waffe] = byWeapon[r.waffe] or {}
        table.insert(byWeapon[r.waffe], r)
    end
    local weapons = {}
    for _, w in ipairs(A.weapons) do
        local name = w.name:upper()
        weapons[#weapons + 1] = { name = name, label = w.label or GetWeaponInfo(name).label, grade = w.grade or 0,
            allowed = ctx.grade >= (w.grade or 0), issued = byWeapon[name] or {} }
    end
    local equipment = {}
    for _, e in ipairs(A.equipment or {}) do
        equipment[#equipment + 1] = { name = e.name, label = e.label, count = e.count, grade = e.grade or 0,
            allowed = ctx.grade >= (e.grade or 0), have = countItem(src, e.name) }
    end
    return { weapons = weapons, equipment = equipment, grade = ctx.grade, org = Config.OrgShort }
end)

---------------------------------------------------------------------
-- Ausgabe
---------------------------------------------------------------------
lib.callback.register('ds_polizei:armoryIssue', function(src, weapon)
    local ctx, err = checkOfficer(src)
    if not ctx then return false, err end
    weapon = tostring(weapon or ''):upper()
    local w = WEAPON[weapon]
    if not w then return false, 'Diese Waffe gibt es in der Waffenkammer nicht.' end
    if ctx.grade < (w.grade or 0) then return false, 'Dein Rang reicht dafür nicht aus.' end
    local open = MySQL.query.await("SELECT serial FROM ds_polizei_waffenkammer WHERE identifier = ? AND waffe = ? AND status = 'ausgegeben'",
        { ctx.identifier, weapon }) or {}
    if #open >= (A.maxPerType or 1) then
        return false, ('Du hast schon eine %s ausgegeben (%s). Erst zurückgeben oder als verloren melden.'):format(w.label, open[1].serial)
    end
    if not exports.ox_inventory:CanCarryItem(src, weapon, 1) then return false, 'Kein Platz im Inventar.' end

    local holder, cs = holderLabel(ctx)
    local id = MySQL.insert.await([[INSERT INTO ds_polizei_waffenkammer (waffe, label, identifier, name, callsign, ausgegeben)
        VALUES (?, ?, ?, ?, ?, ?)]], { weapon, w.label, ctx.identifier, ctx.name, cs, os.time() })
    if not id then return false, 'Datenbankfehler.' end
    local serial = ('%s-%s-%05d'):format(A.serialPrefix or 'PD', os.date('%y'), id)
    MySQL.update.await('UPDATE ds_polizei_waffenkammer SET serial = ? WHERE id = ?', { serial, id })

    local ok = exports.ox_inventory:AddItem(src, weapon, 1, {
        serial = serial,
        registered = ('%s · %s'):format(Config.OrgShort, holder),
        description = T(('Dienstwaffe %s – ausgegeben an %s'):format(Config.OrgShort, holder)),
        durability = 100, ammo = 0,
    })
    if not ok then
        MySQL.update.await('DELETE FROM ds_polizei_waffenkammer WHERE id = ?', { id })
        return false, 'Ausgabe fehlgeschlagen.'
    end
    DS.Log(('Waffenkammer: %s → %s (%s)'):format(serial, ctx.name, weapon))
    return true, serial
end)

---------------------------------------------------------------------
-- Rückgabe / verloren
---------------------------------------------------------------------
local function returnOne(src, ctx, row)
    local slot = findSlot(src, row.waffe, row.serial)
    if not slot then return false end
    if not exports.ox_inventory:RemoveItem(src, row.waffe, 1, nil, slot) then return false end
    MySQL.update.await("UPDATE ds_polizei_waffenkammer SET status = 'zurueck', zurueck = ? WHERE id = ?", { os.time(), row.id })
    return true
end

lib.callback.register('ds_polizei:armoryReturn', function(src, serial)
    local ctx, err = checkOfficer(src)
    if not ctx then return false, err end
    local q = "SELECT id, serial, waffe FROM ds_polizei_waffenkammer WHERE identifier = ? AND status = 'ausgegeben'"
    local rows = MySQL.query.await(q .. (serial and ' AND serial = ?' or ''), serial and { ctx.identifier, tostring(serial) } or { ctx.identifier }) or {}
    local done, missing = 0, {}
    for _, r in ipairs(rows) do
        if returnOne(src, ctx, r) then done = done + 1 else missing[#missing + 1] = r.serial end
    end
    return true, { returned = done, missing = missing }
end)

lib.callback.register('ds_polizei:armoryLost', function(src, serial)
    local ctx = DS.Context(src)
    if not ctx then return false end
    local n = MySQL.update.await([[UPDATE ds_polizei_waffenkammer SET status = 'verloren', zurueck = ?, vermerk = ?
        WHERE serial = ? AND identifier = ? AND status = 'ausgegeben']], { os.time(), 'Als verloren gemeldet von ' .. ctx.name, tostring(serial or ''), ctx.identifier })
    return (n or 0) > 0
end)

-- Ausrüstung auffüllen (ohne Seriennummer)
lib.callback.register('ds_polizei:armoryEquip', function(src, name)
    local ctx, err = checkOfficer(src)
    if not ctx then return false, err end
    local e = EQUIP[name]
    if not e then return false, 'Unbekannte Ausrüstung.' end
    if ctx.grade < (e.grade or 0) then return false, 'Dein Rang reicht dafür nicht aus.' end
    local need = (e.count or 1) - countItem(src, e.name)
    if need <= 0 then return false, ('Du hast schon genug %s dabei.'):format(e.label) end
    if not exports.ox_inventory:CanCarryItem(src, e.name, need) then return false, 'Kein Platz im Inventar.' end
    exports.ox_inventory:AddItem(src, e.name, need)
    return true, need
end)

---------------------------------------------------------------------
-- MDT: Ausgabebuch
---------------------------------------------------------------------
DS.Action('armoryList', function(ctx, data)
    local filter = data.filter
    local where, args = {}, {}
    if filter == 'ausgegeben' or filter == 'verloren' or filter == 'zurueck' then where[#where + 1] = 'status = ?' args[#args + 1] = filter end
    if data.mine then where[#where + 1] = 'identifier = ?' args[#args + 1] = ctx.identifier end
    local q = DS.Clean(data.query or '', 40)
    if q ~= '' then
        where[#where + 1] = '(serial LIKE ? OR name LIKE ? OR callsign LIKE ?)'
        local l = '%' .. q:gsub('[%%_]', '') .. '%'
        args[#args + 1], args[#args + 2], args[#args + 3] = l, l, l
    end
    local sql = 'SELECT * FROM ds_polizei_waffenkammer' .. (#where > 0 and (' WHERE ' .. table.concat(where, ' AND ')) or '') .. ' ORDER BY ausgegeben DESC LIMIT 150'
    local rows = MySQL.query.await(sql, args) or {}
    local counts = MySQL.query.await('SELECT status, COUNT(*) AS n FROM ds_polizei_waffenkammer GROUP BY status') or {}
    local c = {}
    for _, r in ipairs(counts) do c[r.status] = r.n end
    return { rows = rows, counts = c, canManage = DS.Can(ctx, 'manageArmory'), me = ctx.identifier }
end)

DS.Action('armorySetStatus', function(ctx, data)
    local serial = DS.Clean(data.serial or '', 32)
    local status = data.status
    if status ~= 'zurueck' and status ~= 'verloren' and status ~= 'ausgegeben' then return false end
    local row = MySQL.single.await('SELECT * FROM ds_polizei_waffenkammer WHERE serial = ?', { serial })
    if not row then return false, 'Seriennummer unbekannt.' end
    local own = row.identifier == ctx.identifier
    if not DS.Can(ctx, 'manageArmory') and not (own and status == 'verloren') then return false, 'Dein Rang reicht dafür nicht aus.' end
    MySQL.update.await('UPDATE ds_polizei_waffenkammer SET status = ?, zurueck = ?, vermerk = ? WHERE id = ?', {
        status, status == 'ausgegeben' and nil or os.time(), ('%s durch %s'):format(status == 'verloren' and 'Verlustmeldung' or 'Buchung', ctx.name), row.id })
    return true
end)

-- Für das Waffenregister: Dienstwaffen zu einer Suche
function DS.ArmoryLookup(q)
    local l = '%' .. tostring(q or ''):gsub('[%%_]', '') .. '%'
    return MySQL.query.await([[SELECT * FROM ds_polizei_waffenkammer WHERE serial LIKE ? OR name LIKE ? OR callsign LIKE ?
        ORDER BY ausgegeben DESC LIMIT 30]], { l, l, l }) or {}
end
