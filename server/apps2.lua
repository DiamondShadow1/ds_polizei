-- Weitere Programme: Waffenregister, Gewahrsamsbuch, Personalverwaltung

CreateThread(function()
    while not DS.Ready do Wait(200) end
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_gewahrsam` (
        `id` INT NOT NULL AUTO_INCREMENT, `identifier` VARCHAR(64) NOT NULL, `name` VARCHAR(100), `zelle` VARCHAR(40),
        `grund` TEXT, `beginn` INT NOT NULL, `ende_geplant` INT, `entlassen` INT DEFAULT NULL, `erstellt_von` VARCHAR(100),
        PRIMARY KEY (`id`), KEY `identifier` (`identifier`))]])
end)

local function fullName(r)
    return ((r.firstname or '') .. ' ' .. (r.lastname or '')):gsub('^%s+', ''):gsub('%s+$', '')
end

---------------------------------------------------------------------
-- WAFFENREGISTER (Seriennummern aus ox_inventory)
---------------------------------------------------------------------
local function weaponsIn(items)
    local out = {}
    for _, it in pairs(type(items) == 'table' and items or {}) do
        if type(it) == 'table' and type(it.name) == 'string' and it.name:upper():find('^WEAPON_') then
            local info = GetWeaponInfo(it.name)
            local meta = type(it.metadata) == 'table' and it.metadata or {}
            out[#out + 1] = { weapon = it.name:upper(), label = info.label, caliber = info.caliber, serial = meta.serial, registered = meta.registered }
        end
    end
    return out
end

DS.Action('weaponSearch', function(ctx, data)
    local q = DS.Clean(data.query or '', 40)
    if #q < 3 then return false, 'Mindestens 3 Zeichen eingeben.' end
    local like = '%' .. q:gsub('[%%_]', '') .. '%'
    local results, seen = {}, {}

    -- Waffen bei Personen (Seriennummer oder Name des Besitzers)
    local rows = MySQL.query.await([[SELECT identifier, firstname, lastname, inventory FROM users
        WHERE inventory LIKE ? OR CONCAT(firstname, ' ', lastname) LIKE ? LIMIT 60]], { like, like }) or {}
    local ql = q:lower()
    for _, r in ipairs(rows) do
        local name = fullName(r)
        local byName = name:lower():find(ql, 1, true) ~= nil
        for _, w in ipairs(weaponsIn(DS.Decode(r.inventory))) do
            if byName or (w.serial and w.serial:lower():find(ql, 1, true)) or (w.registered and w.registered:lower():find(ql, 1, true)) then
                local key = (w.serial or '?') .. r.identifier
                if not seen[key] then
                    seen[key] = true
                    w.holder, w.holderId, w.place = name, r.identifier, 'Inventar'
                    results[#results + 1] = w
                end
            end
        end
    end

    -- Waffen mit Seriennummer bei HEX/ESX (Zusatzdaten liegen in ds_inventar)
    local okm, metas = pcall(function()
        return MySQL.query.await([[SELECT m.owner, m.item, m.data, u.identifier, u.firstname, u.lastname FROM ds_inventar_meta m
            LEFT JOIN users u ON u.identifier = SUBSTRING(m.owner, 3)
            WHERE m.item LIKE 'WEAPON%' AND (m.data LIKE ? OR CONCAT(u.firstname, ' ', u.lastname) LIKE ?) LIMIT 60]], { like, like })
    end)
    for _, r in ipairs(okm and metas or {}) do
        local meta = DS.Decode(r.data) or {}
        local name = r.firstname and fullName(r) or '?'
        local byName = name:lower():find(ql, 1, true) ~= nil
        if byName or (meta.serial and tostring(meta.serial):lower():find(ql, 1, true)) or (meta.registered and tostring(meta.registered):lower():find(ql, 1, true)) then
            local key = tostring(meta.serial or '?') .. tostring(r.identifier)
            if not seen[key] then
                seen[key] = true
                local info = GetWeaponInfo(r.item)
                results[#results + 1] = { weapon = r.item:upper(), label = info.label, caliber = info.caliber, serial = meta.serial, registered = meta.registered,
                    holder = name, holderId = r.identifier, place = 'Inventar' }
            end
        end
    end

    -- Waffen in Lagern / Kofferräumen (ox_inventory-Tabelle)
    local ok, stashes = pcall(function()
        return MySQL.query.await('SELECT owner, name, data FROM ox_inventory WHERE data LIKE ? LIMIT 40', { like })
    end)
    -- dazu die Lager von ds_inventar (Spinde, Asservatenkammer) bei HEX/ESX
    local ok2, lager = pcall(function()
        return MySQL.query.await('SELECT id AS name, data FROM ds_inventar_lager WHERE data LIKE ? LIMIT 40', { like })
    end)
    stashes = (ok and stashes) or {}
    ok = true
    for _, l in ipairs(ok2 and lager or {}) do stashes[#stashes + 1] = { owner = nil, name = l.name, data = l.data } end
    for _, s in ipairs(ok and stashes or {}) do
        for _, w in ipairs(weaponsIn(DS.Decode(s.data))) do
            if w.serial and w.serial:lower():find(ql, 1, true) then
                w.holder, w.place = nil, 'Lager: ' .. tostring(s.name)
                results[#results + 1] = w
            end
        end
    end

    -- Dienstwaffen aus der Waffenkammer (ausgegeben an Beamte)
    if DS.ArmoryLookup then
        local bySerial = {}
        for _, w in ipairs(results) do if w.serial then bySerial[w.serial] = w end end
        for _, r in ipairs(DS.ArmoryLookup(q)) do
            local pd = { name = r.name, callsign = r.callsign, since = r.ausgegeben, status = r.status, back = r.zurueck, note = r.vermerk }
            local w = r.serial and bySerial[r.serial]
            if w then
                w.pd = pd
            else
                local info = GetWeaponInfo(r.waffe)
                results[#results + 1] = { weapon = r.waffe, label = r.label or info.label, caliber = info.caliber, serial = r.serial,
                    registered = ('%s · %s %s'):format(Config.OrgShort, r.callsign or '', r.name or ''), place = r.status == 'zurueck' and 'Waffenkammer' or nil, pd = pd }
            end
        end
    end

    -- Verknüpfte Hülsen aus der Spurensicherung
    for _, w in ipairs(results) do
        if w.serial then
            w.casings = MySQL.query.await([[SELECT id, ort, gesichert_am, status FROM ds_polizei_beweise
                WHERE typ = 'casing' AND daten LIKE ? ORDER BY gesichert_am DESC LIMIT 10]], { '%"serial":"' .. w.serial:gsub('[%%_]', '') .. '"%' }) or {}
        end
    end
    return results
end)

---------------------------------------------------------------------
-- GEWAHRSAMSBUCH
---------------------------------------------------------------------
DS.Action('custodyList', function()
    return {
        active = MySQL.query.await('SELECT * FROM ds_polizei_gewahrsam WHERE entlassen IS NULL ORDER BY beginn DESC') or {},
        recent = MySQL.query.await('SELECT * FROM ds_polizei_gewahrsam WHERE entlassen IS NOT NULL ORDER BY entlassen DESC LIMIT 40') or {},
        now = os.time(),
    }
end)

DS.Action('custodyCreate', function(ctx, data)
    local id = DS.Clean(data.identifier or '', 64)
    local zelle = DS.Clean(data.zelle or '', 40)
    local minuten = math.max(0, math.min(24 * 60, tonumber(data.minuten) or 0))
    if id == '' or zelle == '' then return false, 'Person und Zelle angeben.' end
    local busy = MySQL.scalar.await('SELECT COUNT(*) FROM ds_polizei_gewahrsam WHERE zelle = ? AND entlassen IS NULL', { zelle })
    if (busy or 0) > 0 and not data.force then return false, zelle .. ' ist belegt.' end
    local now = os.time()
    MySQL.insert.await('INSERT INTO ds_polizei_gewahrsam (identifier, name, zelle, grund, beginn, ende_geplant, erstellt_von) VALUES (?, ?, ?, ?, ?, ?, ?)',
        { id, DS.Clean(data.name or '', 100), zelle, DS.Clean(data.grund or '', 1000), now, minuten > 0 and (now + minuten * 60) or nil, ctx.name })
    DS.ChatSystem(('%s in %s eingeliefert (%s).'):format(DS.Clean(data.name or '', 100), zelle, minuten > 0 and (minuten .. ' Min.') or 'ohne Frist'))
    return true
end)

DS.Action('custodyRelease', function(ctx, data)
    MySQL.update.await('UPDATE ds_polizei_gewahrsam SET entlassen = ? WHERE id = ? AND entlassen IS NULL', { os.time(), tonumber(data.id) })
    return true
end)

---------------------------------------------------------------------
-- PERSONALVERWALTUNG
---------------------------------------------------------------------
local function jobNames()
    local list = {}
    for job in pairs(Config.Jobs) do list[#list + 1] = job end
    return list
end

local function grades(job)
    return MySQL.query.await('SELECT grade, label FROM job_grades WHERE job_name = ? ORDER BY grade', { job }) or {}
end

DS.Action('staffList', function(ctx)
    local jobs = jobNames()
    local rows = MySQL.query.await(('SELECT identifier, firstname, lastname, job, job_grade FROM users WHERE job IN (%s) ORDER BY job_grade DESC, lastname'):format(
        string.rep('?', #jobs, ',')), jobs) or {}
    local gradeLabels = {}
    for _, job in ipairs(jobs) do
        for _, g in ipairs(grades(job)) do gradeLabels[job .. ':' .. g.grade] = g.label end
    end
    local onDutyById = {}
    for src, d in pairs(Duty) do onDutyById[d.identifier] = src end
    local week = {}
    for _, r in ipairs(MySQL.query.await('SELECT identifier, SUM(minuten) AS m, MAX(ende) AS last FROM ds_polizei_dienstzeiten WHERE start > ? GROUP BY identifier', { os.time() - 30 * 86400 }) or {}) do
        week[r.identifier] = r
    end
    local list = {}
    for _, r in ipairs(rows) do
        local w = week[r.identifier] or {}
        list[#list + 1] = {
            identifier = r.identifier, name = fullName(r), job = r.job, grade = r.job_grade,
            gradeLabel = gradeLabels[r.job .. ':' .. r.job_grade] or tostring(r.job_grade),
            callsign = DS.GetCallsign(r.identifier), onDuty = onDutyById[r.identifier] ~= nil,
            online = DS.GetPlayerFromIdentifier(r.identifier) ~= nil,
            minutes30 = tonumber(w.m) or 0, lastDuty = w.last,
        }
    end
    return { staff = list, grades = grades(ctx.job), myGrade = ctx.grade, canManage = DS.Can(ctx, 'manageStaff') }
end)

local function setJob(identifier, job, grade)
    local x = DS.GetPlayerFromIdentifier(identifier)
    if x then
        x.setJob(job, grade)
    else
        MySQL.update.await('UPDATE users SET job = ?, job_grade = ? WHERE identifier = ?', { job, grade, identifier })
    end
    return x
end

local function targetGrade(identifier)
    local r = MySQL.single.await('SELECT job, job_grade FROM users WHERE identifier = ?', { identifier })
    return r
end

DS.Action('staffSetGrade', { perm = 'manageStaff' }, function(ctx, data)
    local id = DS.Clean(data.identifier or '', 64)
    local grade = math.floor(tonumber(data.grade) or -1)
    if id == ctx.identifier then return false, 'Deinen eigenen Rang kannst du nicht ändern.' end
    local t = targetGrade(id)
    if not t or not Config.Jobs[t.job] then return false, 'Person ist nicht bei der Polizei.' end
    if t.job_grade >= ctx.grade then return false, 'Du kannst nur Beamte mit niedrigerem Rang bearbeiten.' end
    if grade < 0 or grade >= ctx.grade then return false, 'Du kannst höchstens bis unter deinen eigenen Rang befördern.' end
    local exists = MySQL.scalar.await('SELECT COUNT(*) FROM job_grades WHERE job_name = ? AND grade = ?', { t.job, grade })
    if (exists or 0) == 0 then return false, 'Diesen Rang gibt es nicht.' end
    local x = setJob(id, t.job, grade)
    if x then DS.Notify(x.source, ('Dein Dienstgrad wurde von %s geändert.'):format(ctx.name), 'inform', 8000) end
    return true
end)

DS.Action('staffFire', { perm = 'manageStaff' }, function(ctx, data)
    local id = DS.Clean(data.identifier or '', 64)
    if id == ctx.identifier then return false, 'Du kannst dich nicht selbst entlassen.' end
    local t = targetGrade(id)
    if not t or not Config.Jobs[t.job] then return false, 'Person ist nicht bei der Polizei.' end
    if t.job_grade >= ctx.grade then return false, 'Du kannst nur Beamte mit niedrigerem Rang entlassen.' end
    local x = DS.GetPlayerFromIdentifier(id)
    if x and Duty[x.source] then DS.EndDuty(x.source, true) end
    setJob(id, 'unemployed', 0)
    if x then DS.Notify(x.source, 'Du wurdest aus dem Polizeidienst entlassen.', 'error', 10000) end
    return true
end)

DS.Action('staffHire', { perm = 'manageStaff' }, function(ctx, data)
    local id = DS.Clean(data.identifier or '', 64)
    local t = targetGrade(id)
    if not t then return false, 'Person nicht gefunden.' end
    if Config.Jobs[t.job] then return false, 'Die Person ist bereits bei der Polizei.' end
    local x = setJob(id, ctx.job, 0)
    if x then DS.Notify(x.source, ('Willkommen bei der %s! Eingestellt von %s.'):format(Config.OrgName, ctx.name), 'success', 10000) end
    return true
end)
