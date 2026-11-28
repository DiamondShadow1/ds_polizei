-- Funkzellenabfrage: Handys protokollieren, Antrag, Genehmigung durch Staatsanwalt, Auswertung

local FZ = Config.Ermittlung.Funkzelle
local inv = exports.ox_inventory
local Cur = {}       -- [src] = { row, cell, num, from, to }

CreateThread(function()
    while not DS.Ready do Wait(200) end
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_erm_funk` (
        `id` INT NOT NULL AUTO_INCREMENT, `nummer` VARCHAR(30) NOT NULL, `zelle` VARCHAR(20) NOT NULL,
        `von` INT NOT NULL, `bis` INT NOT NULL, PRIMARY KEY (`id`), KEY `zelle_zeit` (`zelle`, `von`, `bis`))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_erm_antraege` (
        `id` INT NOT NULL AUTO_INCREMENT, `tatort` VARCHAR(16), `ort` VARCHAR(120), `x` FLOAT, `y` FLOAT,
        `von` INT NOT NULL, `bis` INT NOT NULL, `grund` TEXT, `status` VARCHAR(16) NOT NULL DEFAULT 'beantragt',
        `beantragt_von` VARCHAR(100), `beantragt_am` INT, `entschieden_von` VARCHAR(100), `entschieden_am` INT,
        `entscheidung` TEXT, `ergebnis` LONGTEXT, PRIMARY KEY (`id`))]])
    MySQL.update.await('DELETE FROM `ds_erm_funk` WHERE `bis` < ?', { os.time() - FZ.keepDays * 86400 })
end)

local function cellOf(x, y)
    return ('%d:%d'):format(math.floor(x / FZ.cellSize), math.floor(y / FZ.cellSize))
end

local function hasPhone(src)
    if not FZ.requireItem then return true end
    for _, item in ipairs(FZ.phoneItems) do
        local ok, n = pcall(function() return inv:Search(src, 'count', item) end)
        if ok and (tonumber(n) or 0) > 0 then return true end
    end
    return false
end

local function close(src)
    local c = Cur[src]
    if not c then return end
    MySQL.update('UPDATE ds_erm_funk SET bis = ? WHERE id = ?', { c.to, c.row })
    Cur[src] = nil
end

-- Einbuchen in Funkzellen
CreateThread(function()
    if not FZ.enabled then return end
    while not DS.Ready do Wait(500) end
    local flushTick = 0
    while true do
        Wait(FZ.logEvery * 1000)
        local now = os.time()
        flushTick = flushTick + 1
        for _, s in ipairs(GetPlayers()) do
            local src = tonumber(s)
            local ped = GetPlayerPed(src)
            local num = ped ~= 0 and hasPhone(src) and Config.Ermittlung.GetPhoneNumber(src) or nil
            if not num then
                close(src)
            else
                local p = GetEntityCoords(ped)
                local cell = cellOf(p.x, p.y)
                local c = Cur[src]
                if c and c.cell == cell and c.num == num then
                    c.to = now
                    if flushTick % 4 == 0 then MySQL.update('UPDATE ds_erm_funk SET bis = ? WHERE id = ?', { now, c.row }) end
                else
                    close(src)
                    local row = MySQL.insert.await('INSERT INTO ds_erm_funk (nummer, zelle, von, bis) VALUES (?, ?, ?, ?)', { num, cell, now, now })
                    Cur[src] = { row = row, cell = cell, num = num, from = now, to = now }
                end
            end
        end
    end
end)

AddEventHandler('playerDropped', function() close(source) end)

---------------------------------------------------------------------
-- Wer darf genehmigen?
---------------------------------------------------------------------
local function approverInfo(src)
    local x = DS.GetPlayer(src)
    if not x or not x.job then return false end
    local min = FZ.approvers[x.job.name]
    if min and (x.job.grade or 0) >= min then return true, 'Staatsanwaltschaft' end
    local isPol, _, grade = DS.GetPoliceJob(src)
    if isPol and FZ.policeApproveGrade and grade >= FZ.policeApproveGrade then return true, 'Eilkompetenz Polizei' end
    return false
end

local function notifyApprovers(text)
    for _, x in pairs(ESX.GetExtendedPlayers()) do
        local ok = approverInfo(x.source)
        if ok then DS.Notify(x.source, text, 'warning', 9000) end
    end
end

---------------------------------------------------------------------
-- Auswertung
---------------------------------------------------------------------
local function cellsAround(x, y)
    local cells, seen = {}, {}
    local r = FZ.radius
    for cx = math.floor((x - r) / FZ.cellSize), math.floor((x + r) / FZ.cellSize) do
        for cy = math.floor((y - r) / FZ.cellSize), math.floor((y + r) / FZ.cellSize) do
            local k = ('%d:%d'):format(cx, cy)
            if not seen[k] then seen[k] = true cells[#cells + 1] = k end
        end
    end
    return cells
end

local function ownerOf(num)
    local ok, row = pcall(function()
        return MySQL.single.await('SELECT firstname, lastname, identifier FROM users WHERE phone_number = ? LIMIT 1', { num })
    end)
    if ok and row then return row end
    ok, row = pcall(function()
        return MySQL.single.await([[SELECT u.firstname, u.lastname, u.identifier FROM phone_phones p
            JOIN users u ON u.identifier = p.id WHERE p.phone_number = ? LIMIT 1]], { num })
    end)
    if ok and row then return row end
    return nil
end

local function evaluate(a)
    local cells = cellsAround(a.x, a.y)
    local rows = MySQL.query.await(('SELECT nummer, MIN(von) AS erst, MAX(bis) AS zuletzt FROM ds_erm_funk WHERE zelle IN (%s) AND von <= ? AND bis >= ? GROUP BY nummer ORDER BY erst'):format(
        string.rep('?', #cells, ',')), (function()
            local p = {}
            for _, c in ipairs(cells) do p[#p + 1] = c end
            p[#p + 1] = a.bis
            p[#p + 1] = a.von
            return p
        end)()) or {}
    local list = {}
    for _, r in ipairs(rows) do
        list[#list + 1] = { nummer = r.nummer, erst = math.max(r.erst, a.von), zuletzt = math.min(r.zuletzt, a.bis) }
    end
    return { cells = #cells, treffer = list, erstellt = os.time() }
end

local function decide(src, id, approve, reason)
    local ok, role = approverInfo(src)
    if not ok then return false, 'Keine Berechtigung.' end
    local a = MySQL.single.await('SELECT * FROM ds_erm_antraege WHERE id = ?', { tonumber(id) })
    if not a then return false, 'Antrag nicht gefunden.' end
    if a.status ~= 'beantragt' then return false, 'Der Antrag wurde bereits entschieden.' end
    local who = ('%s (%s)'):format(DS.GetName(src), role)
    local result = approve and DS.Json(evaluate(a)) or nil
    MySQL.update.await('UPDATE ds_erm_antraege SET status = ?, entschieden_von = ?, entschieden_am = ?, entscheidung = ?, ergebnis = ? WHERE id = ?',
        { approve and 'genehmigt' or 'abgelehnt', who, os.time(), DS.Clean(reason or '', 500), result, a.id })
    DS.TriggerOnDuty('ds_polizei:mdtToast', 'Funkzellenabfrage',
        ('Antrag #%d wurde %s (%s).'):format(a.id, approve and 'genehmigt – Ergebnis liegt vor' or 'abgelehnt', who), approve and 'success' or 'warning')
    return true
end

---------------------------------------------------------------------
-- MDT
---------------------------------------------------------------------
DS.Action('fzList', function(ctx)
    local rows = MySQL.query.await('SELECT id, tatort, ort, von, bis, grund, status, beantragt_von, beantragt_am, entschieden_von, entschieden_am, entscheidung FROM ds_erm_antraege ORDER BY id DESC LIMIT 60') or {}
    local can = approverInfo(ctx.src)
    return { list = rows, canApprove = can == true, maxWindow = FZ.maxWindow }
end)

DS.Action('fzRequest', function(ctx, data)
    if not FZ.enabled then return false, 'Funkzellenabfragen sind deaktiviert.' end
    local x, y, ort, tatort = tonumber(data.x), tonumber(data.y), DS.Clean(data.ort or '', 120), nil
    local zeit = tonumber(data.zeit) or os.time()
    if data.tatort and data.tatort ~= '' then
        local t = MySQL.single.await('SELECT id, ort, coords, zeit FROM ds_erm_tatorte WHERE id = ?', { DS.Clean(data.tatort, 16) })
        if not t then return false, 'Tatort nicht gefunden.' end
        local cx, cy = tostring(t.coords):match('([%-%d%.]+),%s*([%-%d%.]+)')
        x, y, ort, tatort, zeit = tonumber(cx), tonumber(cy), t.ort, t.id, t.zeit
    end
    if not x or not y then return false, 'Ort fehlt.' end
    local before = math.max(0, math.min(FZ.maxWindow, tonumber(data.vorher) or 15))
    local after = math.max(0, math.min(FZ.maxWindow - before, tonumber(data.nachher) or 15))
    local grund = DS.Clean(data.grund or '', 1000)
    if #grund < 10 then return false, 'Bitte begründe den Antrag (mindestens ein Satz).' end
    local id = MySQL.insert.await('INSERT INTO ds_erm_antraege (tatort, ort, x, y, von, bis, grund, beantragt_von, beantragt_am) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        { tatort, ort, x, y, zeit - before * 60, zeit + after * 60, grund, ctx.name, os.time() })
    notifyApprovers(('Neuer Antrag auf Funkzellenabfrage #%d (%s). Prüfen mit /%s'):format(id, ort ~= '' and ort or 'ohne Ortsangabe', FZ.approveCommand))
    return { id = id }
end)

DS.Action('fzGet', function(ctx, data)
    local a = MySQL.single.await('SELECT * FROM ds_erm_antraege WHERE id = ?', { tonumber(data.id) })
    if not a then return false, 'Antrag nicht gefunden.' end
    a.ergebnis = a.ergebnis and DS.Decode(a.ergebnis) or nil
    if a.ergebnis then
        -- Abgleich: Nummern, die auch in anderen genehmigten Abfragen auftauchen
        local others = MySQL.query.await("SELECT id, ort, ergebnis FROM ds_erm_antraege WHERE status = 'genehmigt' AND id <> ?", { a.id }) or {}
        local index = {}
        for _, o in ipairs(others) do
            for _, t in ipairs(DS.Decode(o.ergebnis).treffer or {}) do
                index[t.nummer] = index[t.nummer] or {}
                table.insert(index[t.nummer], { id = o.id, ort = o.ort })
            end
        end
        for _, t in ipairs(a.ergebnis.treffer or {}) do t.auch = index[t.nummer] end
    end
    a.canApprove = approverInfo(ctx.src) == true
    return a
end)

-- Bestandsdatenauskunft: Inhaber einer Nummer aus einer genehmigten Abfrage
DS.Action('fzOwner', function(ctx, data)
    local a = MySQL.single.await("SELECT ergebnis FROM ds_erm_antraege WHERE id = ? AND status = 'genehmigt'", { tonumber(data.id) })
    if not a then return false, 'Nur für genehmigte Abfragen.' end
    local num = tostring(data.nummer or '')
    local found = false
    for _, t in ipairs(DS.Decode(a.ergebnis).treffer or {}) do if t.nummer == num then found = true end end
    if not found then return false, 'Nummer ist nicht Teil dieser Abfrage.' end
    local o = ownerOf(num)
    if not o then return { name = nil } end
    return { name = ((o.firstname or '') .. ' ' .. (o.lastname or '')):gsub('^%s+', ''):gsub('%s+$', ''), identifier = o.identifier }
end)

DS.Action('fzDecide', { duty = false }, function(ctx, data)
    return decide(ctx.src, data.id, data.approve == true, data.reason)
end)

---------------------------------------------------------------------
-- Staatsanwaltschaft: /antraege
---------------------------------------------------------------------
RegisterCommand(FZ.approveCommand, function(src)
    if src == 0 then return end
    if not approverInfo(src) then return DS.Notify(src, 'Nur für die Staatsanwaltschaft.', 'error') end
    local rows = MySQL.query.await("SELECT id, tatort, ort, von, bis, grund, beantragt_von, beantragt_am FROM ds_erm_antraege WHERE status = 'beantragt' ORDER BY id") or {}
    TriggerClientEvent('ds_erm:approvals', src, rows)
end, false)

RegisterNetEvent('ds_erm:decide', function(id, approve, reason)
    local src = source
    local ok, err = decide(src, id, approve == true, reason)
    DS.Notify(src, ok and (approve and ('Antrag #%s genehmigt.'):format(id) or ('Antrag #%s abgelehnt.'):format(id)) or err, ok and 'success' or 'error')
end)
