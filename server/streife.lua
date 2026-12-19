-- Streifen-Paket (5.4.0): Alkohol-/Drogentest, Nagelband, Absperrungen, Punkte, Verwahrung,
-- Heli-Scheinwerfer, Fahndungsplakate, Metalldetektor, Polizei-Akademie
local S = Config.Streife or {}
local function on(k) return S[k] and S[k].enabled ~= false end
local function now() return os.time() end

local function near(src, coords, dist)
    if not coords then return false end
    local p = GetEntityCoords(GetPlayerPed(src))
    return #(p - vector3(coords.x, coords.y, coords.z)) <= dist
end

local function playersNear(a, b, dist)
    local pa, pb = GetPlayerPed(a), GetPlayerPed(b)
    if not pa or pa == 0 or not pb or pb == 0 then return false end
    return #(GetEntityCoords(pa) - GetEntityCoords(pb)) <= dist
end

local function hasItem(src, item)
    if not item then return true end
    local ok, n = pcall(function() return OXI:Search(src, 'count', item) end)
    return ok and (tonumber(n) or 0) > 0
end

local function officer(src)
    local ctx = DS.Context(src)
    if not ctx or not ctx.onDuty then return nil end
    return ctx
end

local function callsign(src) return (Units and Units[src] and Units[src].callsign) or DS.GetName(src) end

-- Vermerk in der Personenakte
function DS.AddPersonNote(identifier, line)
    if not identifier or identifier == '' then return end
    local old = MySQL.scalar.await('SELECT notizen FROM ds_polizei_personen WHERE identifier = ?', { identifier })
    local text = ((old and old ~= '') and (old .. '\n') or '') .. line
    MySQL.insert.await([[INSERT INTO ds_polizei_personen (identifier, notizen) VALUES (?, ?)
        ON DUPLICATE KEY UPDATE notizen = VALUES(notizen)]], { identifier, text:sub(-60000) })
end

MySQL.ready(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_punkte` (`id` INT NOT NULL AUTO_INCREMENT, `identifier` VARCHAR(64) NOT NULL,
        `name` VARCHAR(100), `punkte` INT NOT NULL DEFAULT 0, `grund` TEXT, `von` VARCHAR(100), `zeit` INT NOT NULL, PRIMARY KEY (`id`), KEY `identifier` (`identifier`))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_verwahrung` (`id` INT NOT NULL AUTO_INCREMENT, `plate` VARCHAR(12) NOT NULL,
        `model` VARCHAR(60), `owner` VARCHAR(64), `name` VARCHAR(100), `grund` TEXT, `gebuehr` INT DEFAULT 0, `von` VARCHAR(100), `zeit` INT NOT NULL,
        `status` VARCHAR(16) NOT NULL DEFAULT 'verwahrt', `abgeholt` INT DEFAULT NULL, PRIMARY KEY (`id`), KEY `owner` (`owner`), KEY `plate` (`plate`))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_plakate` (`id` INT NOT NULL AUTO_INCREMENT, `identifier` VARCHAR(64),
        `name` VARCHAR(100) NOT NULL, `foto` VARCHAR(255), `grund` TEXT, `belohnung` INT DEFAULT 0, `gefaehrlich` TINYINT(1) DEFAULT 0,
        `aktiv` TINYINT(1) DEFAULT 1, `von` VARCHAR(100), `zeit` INT NOT NULL, PRIMARY KEY (`id`))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_lehrgaenge` (`id` INT NOT NULL AUTO_INCREMENT, `identifier` VARCHAR(64) NOT NULL,
        `name` VARCHAR(100), `lehrgang` VARCHAR(30) NOT NULL, `teil` VARCHAR(30) NOT NULL, `ergebnis` VARCHAR(120), `bestanden` TINYINT(1) DEFAULT 0,
        `pruefer` VARCHAR(100), `zeit` INT NOT NULL, PRIMARY KEY (`id`), KEY `identifier` (`identifier`))]])
end)

-- Zustand für neu verbundene Spieler (Nagelbänder, Absperrungen)
local SPIKES, BARR, nextId = {}, {}, 0
local function newId() nextId = nextId + 1 return nextId end
local function vec(c)
    if type(c) == 'vector3' then return c end
    if type(c) == 'table' and tonumber(c.x) and tonumber(c.y) and tonumber(c.z) then return vector3(c.x + 0.0, c.y + 0.0, c.z + 0.0) end
    return nil
end
lib.callback.register('ds_polizei:stState', function()
    return { spikes = SPIKES, barriers = BARR }
end)

---------------------------------------------------------------------
-- 1) ALKOHOL- UND DROGENTEST
---------------------------------------------------------------------
local T = S.Test or {}
local LastTest = {}

local function substances(target)
    if GetResourceState('ds_krankenhaus') ~= 'started' then return {} end
    local ok, s = pcall(function() return exports.ds_krankenhaus:GetSubstances(target) end)
    return ok and type(s) == 'table' and s or {}
end

lib.callback.register('ds_polizei:stTest', function(src, target, kind)
    if not on('Test') then return false, 'Diese Funktion ist abgeschaltet.' end
    target = tonumber(target)
    if not officer(src) then return false, 'Nur im Dienst.' end
    if not target or target == src or not DS.GetPlayer(target) then return false, 'Keine Person gefunden.' end
    if not playersNear(src, target, 3.0) then return false, 'Die Person ist zu weit weg.' end
    local item = kind == 'drug' and T.drugItem or T.alcoholItem
    if not hasItem(src, item) then return false, kind == 'drug' and 'Du hast keinen Drogenschnelltest dabei.' or 'Du hast kein Atemalkohol-Messgerät dabei.' end

    if T.askConsent ~= false then
        local st = Player(target).state
        local forced = st.ds_cuffed == true
        if not forced then
            local ok, agree = pcall(function()
                return lib.callback.await('ds_polizei:stConsent', target, kind, callsign(src), T.consentTime or 15)
            end)
            if not ok or not agree then
                LastTest[src] = { target = target, kind = kind, refused = true, t = now() }
                return true, nil, { refused = true, kind = kind, name = DS.GetName(target) }
            end
        end
    end

    local lv = substances(target)
    local res = { kind = kind, name = DS.GetName(target), t = now() }
    if kind == 'drug' then
        pcall(function() OXI:RemoveItem(src, T.drugItem, 1) end)
        local pos = {}
        for key, d in pairs(T.drugs or {}) do
            if (tonumber(lv[key]) or 0) >= (d.cutoff or 1) then pos[#pos + 1] = d.label end
        end
        table.sort(pos)
        res.positive = pos
    else
        local a = math.max(0, (tonumber(lv.alcohol) or 0) + (math.random() - 0.5) * 0.04)
        res.value = math.floor(a * 100 + 0.5) / 100
        res.over = res.value >= (T.limit or 0.5)
        res.limit = T.limit or 0.5
    end
    LastTest[src] = { target = target, kind = kind, res = res, t = now() }
    return true, nil, res
end)

lib.callback.register('ds_polizei:stTestSave', function(src)
    local l = LastTest[src]
    if not l or now() - l.t > 300 then return false, 'Kein Test zum Vermerken.' end
    if l.saved then return false, 'Schon vermerkt.' end
    if not officer(src) then return false, 'Nur im Dienst.' end
    local id = DS.GetIdentifier(l.target)
    if not id then return false, 'Person nicht mehr da.' end
    local line
    if l.refused then
        line = ('[%s] %s verweigert (%s)'):format(os.date('%d.%m.%Y %H:%M'), l.kind == 'drug' and 'Drogenschnelltest' or 'Atemalkoholtest', callsign(src))
    elseif l.kind == 'drug' then
        line = ('[%s] Drogenschnelltest (%s): %s'):format(os.date('%d.%m.%Y %H:%M'), callsign(src),
            #l.res.positive > 0 and ('POSITIV – ' .. table.concat(l.res.positive, ', ')) or 'negativ')
    else
        line = ('[%s] Atemalkoholtest (%s): %.2f ‰%s'):format(os.date('%d.%m.%Y %H:%M'), callsign(src), l.res.value, l.res.over and ' – über dem Grenzwert' or '')
    end
    DS.AddPersonNote(id, line)
    l.saved = true
    return true, 'In der Personenakte vermerkt.'
end)

---------------------------------------------------------------------
-- 2) NAGELBAND
---------------------------------------------------------------------
local SP = S.Spikes or {}

RegisterNetEvent('ds_polizei:stSpikePlace', function(coords, heading)
    local src = source
    coords = vec(coords)
    if not on('Spikes') or not coords then return end
    if SP.onlyPolice ~= false and not officer(src) then return DS.Notify(src, 'Nur im Dienst.', 'error') end
    if not near(src, coords, 6.0) then return end
    local mine = 0
    for _, s in pairs(SPIKES) do if s.owner == src then mine = mine + 1 end end
    if mine >= (SP.maxPerOfficer or 2) then return DS.Notify(src, 'Du hast schon genug Nagelbänder ausgelegt.', 'error') end
    if not OXI:RemoveItem(src, SP.item, 1) then return DS.Notify(src, 'Du hast kein Nagelband dabei.', 'error') end
    local id = newId()
    SPIKES[id] = { id = id, coords = coords, heading = tonumber(heading) or 0.0, owner = src, t = now() }
    TriggerClientEvent('ds_polizei:stSpikeAdd', -1, SPIKES[id])
end)

RegisterNetEvent('ds_polizei:stSpikeTake', function(id)
    local src = source
    local s = SPIKES[tonumber(id)]
    if not s or not near(src, s.coords, 4.0) then return end
    if SP.onlyPolice ~= false and not officer(src) then return DS.Notify(src, 'Nur die Polizei darf das Nagelband einsammeln.', 'error') end
    SPIKES[s.id] = nil
    TriggerClientEvent('ds_polizei:stSpikeDel', -1, s.id)
    OXI:AddItem(src, SP.item, 1)
end)

---------------------------------------------------------------------
-- 3) ABSPERRUNGEN
---------------------------------------------------------------------
local BA = S.Barriers or {}

RegisterNetEvent('ds_polizei:stBarrierPlace', function(index, coords, heading)
    local src = source
    coords = vec(coords)
    if not on('Barriers') or not coords then return end
    if not officer(src) then return DS.Notify(src, 'Nur im Dienst.', 'error') end
    local obj = (BA.objects or {})[tonumber(index) or 0]
    if not obj or not near(src, coords, 8.0) then return end
    local mine = 0
    for _, b in pairs(BARR) do if b.owner == src then mine = mine + 1 end end
    if mine >= (BA.maxPerOfficer or 30) then return DS.Notify(src, 'Du hast schon zu viele Absperrungen aufgestellt.', 'error') end
    local id = newId()
    BARR[id] = { id = id, model = obj.model, coords = coords, heading = tonumber(heading) or 0.0, owner = src, t = now() }
    TriggerClientEvent('ds_polizei:stBarrierAdd', -1, BARR[id])
end)

RegisterNetEvent('ds_polizei:stBarrierDel', function(id)
    local src = source
    if not officer(src) then return end
    local b = BARR[tonumber(id)]
    if not b or not near(src, b.coords, 4.0) then return end
    BARR[b.id] = nil
    TriggerClientEvent('ds_polizei:stBarrierDel', -1, b.id)
end)

RegisterNetEvent('ds_polizei:stBarrierClearMine', function()
    local src = source
    for id, b in pairs(BARR) do
        if b.owner == src then BARR[id] = nil TriggerClientEvent('ds_polizei:stBarrierDel', -1, id) end
    end
end)

-- vergessene Nagelbänder/Absperrungen aufräumen
CreateThread(function()
    while true do
        Wait(60000)
        local t = now()
        for id, s in pairs(SPIKES) do
            if t - s.t > (SP.autoRemove or 10) * 60 or not GetPlayerName(s.owner) then
                SPIKES[id] = nil
                TriggerClientEvent('ds_polizei:stSpikeDel', -1, id)
            end
        end
        for id, b in pairs(BARR) do
            if t - b.t > (BA.autoRemove or 60) * 60 then
                BARR[id] = nil
                TriggerClientEvent('ds_polizei:stBarrierDel', -1, id)
            end
        end
    end
end)

---------------------------------------------------------------------
-- 4) PUNKTE-SYSTEM
---------------------------------------------------------------------
local PT = S.Points or {}

local function pointsFor(reason)
    local r = tostring(reason or ''):lower()
    local p = 0
    for _, rule in ipairs(PT.rules or {}) do
        if r:find(rule.pattern) then p = p + (rule.points or 0) end
    end
    for v, lim in r:gmatch('(%d+) km/h statt (%d+)') do
        local over = tonumber(v) - tonumber(lim)
        local add = 0
        for _, s in ipairs(PT.speed or {}) do if over >= s.over then add = s.points end end
        p = p + add
    end
    return p
end
DS.PointsFor = pointsFor

local function pointsTotal(identifier)
    local since = now() - (PT.expireDays or 30) * 86400
    return tonumber(MySQL.scalar.await('SELECT COALESCE(SUM(punkte), 0) FROM ds_polizei_punkte WHERE identifier = ? AND zeit >= ?', { identifier, since })) or 0
end

local function hasLicense(identifier)
    local lic = PT.licenses or { 'drive' }
    local ok, n = pcall(function()
        return MySQL.scalar.await(('SELECT COUNT(*) FROM user_licenses WHERE owner = ? AND type IN (%s)'):format(('?,'):rep(#lic):sub(1, -2)),
            { identifier, table.unpack(lic) })
    end)
    return ok and (tonumber(n) or 0) > 0
end

local function revoke(identifier, name, total)
    local lic = PT.licenses or { 'drive' }
    pcall(function()
        MySQL.update.await(('DELETE FROM user_licenses WHERE owner = ? AND type IN (%s)'):format(('?,'):rep(#lic):sub(1, -2)), { identifier, table.unpack(lic) })
    end)
    DS.AddPersonNote(identifier, ('[%s] Führerschein entzogen – %d Punkte (Grenze %d)'):format(os.date('%d.%m.%Y %H:%M'), total, PT.limit or 8))
    local x = DS.GetPlayerFromIdentifier(identifier)
    if x then DS.Notify(x.source, ('Dein Führerschein wurde entzogen (%d Punkte).'):format(total), 'error', 12000) end
    DS.TriggerOnDuty('ds_polizei:mdtToast', 'Führerschein entzogen', ('%s hat %d Punkte erreicht.'):format(name or identifier, total), 'warning')
end

function DS.AddPoints(identifier, name, points, reason, by)
    points = math.floor(tonumber(points) or 0)
    if not on('Points') or points == 0 or not identifier then return end
    MySQL.insert.await('INSERT INTO ds_polizei_punkte (identifier, name, punkte, grund, von, zeit) VALUES (?, ?, ?, ?, ?, ?)',
        { identifier, name or '', points, DS.Clean(reason or '', 500), by or '', now() })
    local total = pointsTotal(identifier)
    local x = DS.GetPlayerFromIdentifier(identifier)
    if x and points > 0 then DS.Notify(x.source, ('+%d Punkte im Fahreignungsregister (gesamt %d von %d).'):format(points, total, PT.limit or 8), 'warning', 9000) end
    if total >= (PT.limit or 8) and hasLicense(identifier) then revoke(identifier, name, total) end
    return total
end

local baseIssueFine = DS.IssueFine
function DS.IssueFine(identifier, name, total, reason, issuer)
    local a, b, c = baseIssueFine(identifier, name, total, reason, issuer)
    if on('Points') then
        local p = pointsFor(reason)
        if p > 0 then CreateThread(function() DS.AddPoints(identifier, name, p, reason, issuer) end) end
    end
    return a, b, c
end

DS.Action('stPoints', function(ctx, data)
    local id = DS.Clean(data.identifier or '', 64)
    if id == '' then return false, 'Keine Person gewählt.' end
    local since = now() - (PT.expireDays or 30) * 86400
    return {
        list = MySQL.query.await('SELECT * FROM ds_polizei_punkte WHERE identifier = ? ORDER BY id DESC LIMIT 60', { id }) or {},
        total = pointsTotal(id), limit = PT.limit or 8, since = since, license = hasLicense(id),
        canEdit = DS.Can(ctx, 'deleteRecords'),
    }
end)

DS.Action('stPointsAdd', { perm = 'trafficFines' }, function(ctx, data)
    local id = DS.Clean(data.identifier or '', 64)
    local p = math.floor(tonumber(data.points) or 0)
    if id == '' or p == 0 or math.abs(p) > 10 then return false, 'Ungültige Punkte.' end
    DS.AddPoints(id, DS.Clean(data.name or '', 100), p, DS.Clean(data.grund or 'Manuell', 300), ctx.name)
    return true
end)

DS.Action('stPointsDelete', { perm = 'deleteRecords' }, function(ctx, data)
    MySQL.update.await('DELETE FROM ds_polizei_punkte WHERE id = ?', { tonumber(data.id) })
    return true
end)

---------------------------------------------------------------------
-- 5) VERWAHRUNG
---------------------------------------------------------------------
local IM = S.Impound or {}

lib.callback.register('ds_polizei:stImpound', function(src, netId, plate, modelLabel, reason, fee)
    if not on('Impound') then return false, 'Abgeschaltet.' end
    local ctx = officer(src)
    if not ctx then return false, 'Nur im Dienst.' end
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return false, 'Fahrzeug nicht gefunden.' end
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(veh)) > 8.0 then return false, 'Zu weit weg.' end
    plate = DS.Clean(GetVehicleNumberPlateText(veh) or plate or '', 12):gsub('^%s+', ''):gsub('%s+$', '')
    fee = math.max(0, math.min(IM.feeMax or 25000, math.floor(tonumber(fee) or IM.fee or 750)))
    local row = MySQL.single.await('SELECT owner FROM owned_vehicles WHERE TRIM(plate) = ?', { plate })
    local owner = row and row.owner or nil
    local ownerName
    if owner then
        local u = MySQL.single.await('SELECT firstname, lastname FROM users WHERE identifier = ?', { owner })
        ownerName = u and ((u.firstname or '') .. ' ' .. (u.lastname or '')) or nil
    end
    -- Insassen raus, dann löschen
    for seat = -1, 6 do
        local p = GetPedInVehicleSeat(veh, seat)
        if p and p ~= 0 then TaskLeaveVehicle(p, veh, 16) end
    end
    Wait(600)
    if DoesEntityExist(veh) then DeleteEntity(veh) end
    local id = MySQL.insert.await('INSERT INTO ds_polizei_verwahrung (plate, model, owner, name, grund, gebuehr, von, zeit) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        { plate, DS.Clean(modelLabel or '', 60), owner, ownerName, DS.Clean(reason or '', 500), fee, ctx.name, now() })
    if owner then
        pcall(function() MySQL.update.await(('UPDATE owned_vehicles SET `%s` = 0 WHERE TRIM(plate) = ?'):format(IM.storedColumn or 'stored'), { plate }) end)
        local x = DS.GetPlayerFromIdentifier(owner)
        if x then DS.Notify(x.source, ('Dein Fahrzeug %s wurde von der Polizei sichergestellt. Abholung an der %s (%s $).'):format(plate, IM.lot.label, fee), 'warning', 12000) end
    end
    return true, ('Fahrzeug %s sichergestellt (Nr. %d).'):format(plate, id)
end)

-- Besitzer an der Verwahrstelle
lib.callback.register('ds_polizei:stImpoundMine', function(src)
    local id = DS.GetIdentifier(src)
    if not id or not near(src, IM.lot.coords, 6.0) then return {} end
    return MySQL.query.await("SELECT id, plate, model, grund, gebuehr, zeit, status FROM ds_polizei_verwahrung WHERE owner = ? AND status IN ('verwahrt','freigegeben') ORDER BY id DESC", { id }) or {}
end)

lib.callback.register('ds_polizei:stImpoundRelease', function(src, rid)
    local id = DS.GetIdentifier(src)
    local r = MySQL.single.await("SELECT * FROM ds_polizei_verwahrung WHERE id = ? AND owner = ? AND status IN ('verwahrt','freigegeben')", { tonumber(rid), id })
    if not r then return false, 'Nicht gefunden.' end
    if not near(src, IM.lot.coords, 6.0) then return false, 'Zu weit weg.' end
    local fee = r.status == 'freigegeben' and 0 or (tonumber(r.gebuehr) or 0)
    if fee > 0 then
        if not (DS.RemoveMoney(src, 'money', fee, 'Verwahrgebühr') or DS.RemoveMoney(src, 'bank', fee, 'Verwahrgebühr')) then
            return false, ('Die Gebühr beträgt %d $ – du hast nicht genug Geld.'):format(fee)
        end
        DS.BookFine(fee, 'Verwahrgebühr ' .. r.plate)
    end
    local v = MySQL.single.await('SELECT vehicle FROM owned_vehicles WHERE TRIM(plate) = ?', { r.plate })
    MySQL.update.await("UPDATE ds_polizei_verwahrung SET status = 'abgeholt', abgeholt = ? WHERE id = ?", { now(), r.id })
    return true, nil, { plate = r.plate, props = v and DS.Decode(v.vehicle) or {}, spawn = IM.lot.spawn }
end)

DS.Action('stImpoundList', function()
    return MySQL.query.await('SELECT * FROM ds_polizei_verwahrung ORDER BY (status = "abgeholt"), id DESC LIMIT 80') or {}
end)

DS.Action('stImpoundSet', function(ctx, data)
    local st = data.status == 'freigegeben' and 'freigegeben' or 'verwahrt'
    MySQL.update.await("UPDATE ds_polizei_verwahrung SET status = ? WHERE id = ? AND status <> 'abgeholt'", { st, tonumber(data.id) })
    return true
end)

---------------------------------------------------------------------
-- 7) HUBSCHRAUBER-SCHEINWERFER (an alle in der Nähe weitergeben)
---------------------------------------------------------------------
RegisterNetEvent('ds_polizei:stHeliLight', function(netHeli, state, target)
    local src = source
    if not on('Heli') then return end
    local p = GetEntityCoords(GetPlayerPed(src))
    for _, id in ipairs(GetPlayers()) do
        local o = tonumber(id)
        if o ~= src and #(GetEntityCoords(GetPlayerPed(o)) - p) < 600.0 then
            TriggerClientEvent('ds_polizei:stHeliLight', o, src, netHeli, state, target)
        end
    end
end)

lib.callback.register('ds_polizei:stPlateCheck', function(src, plate)
    if not officer(src) then return nil end
    plate = DS.Clean(plate or '', 12):upper():gsub('^%s+', ''):gsub('%s+$', '')
    local bolo = MySQL.single.await('SELECT beschreibung FROM ds_polizei_fahndung WHERE aktiv = 1 AND typ = "fahrzeug" AND bezug = ?', { plate })
    local v = MySQL.single.await('SELECT gestohlen FROM ds_polizei_fahrzeuge WHERE plate = ?', { plate })
    local o = MySQL.single.await('SELECT u.firstname, u.lastname FROM owned_vehicles ov LEFT JOIN users u ON u.identifier = ov.owner WHERE TRIM(ov.plate) = ?', { plate })
    return { plate = plate, bolo = bolo and (bolo.beschreibung or 'Fahndung') or nil, stolen = v and v.gestohlen == 1,
        owner = o and o.firstname and (o.firstname .. ' ' .. (o.lastname or '')) or nil }
end)

lib.callback.register('ds_polizei:stHasCourse', function(src, course)
    if not course then return true end
    local id = DS.GetIdentifier(src)
    return id and DS.HasCourse and DS.HasCourse(id, course) or false
end)

---------------------------------------------------------------------
-- 8) FAHNDUNGSPLAKATE
---------------------------------------------------------------------
local PO = S.Posters or {}

local function publicPosters()
    return MySQL.query.await('SELECT id, name, foto, grund, belohnung, gefaehrlich, zeit FROM ds_polizei_plakate WHERE aktiv = 1 ORDER BY id DESC LIMIT ?', { PO.maxActive or 12 }) or {}
end

local function pushPosters()
    local list = publicPosters()
    TriggerClientEvent('ds_polizei:stPosterCount', -1, #list)
end

lib.callback.register('ds_polizei:stPostersPublic', function(src, board)
    local b = (PO.boards or {})[tonumber(board) or 0]
    if not b or not near(src, b.coords, 6.0) then return nil end
    return { list = publicPosters(), org = Config.OrgName, logo = Config.OrgLogo, board = b.label }
end)

lib.callback.register('ds_polizei:stPosterCount', function() return #publicPosters() end)

DS.Action('stPosters', function()
    return MySQL.query.await('SELECT * FROM ds_polizei_plakate ORDER BY aktiv DESC, id DESC LIMIT 60') or {}
end)

local function validFoto(url)
    url = tostring(url or '')
    if url:match('^https://[%w%.%-]+/[^%s"\'<>]*$') then return url:sub(1, 255) end
    return ''
end

DS.Action('stPosterCreate', function(ctx, data)
    local name = DS.Clean(data.name or '', 100)
    local grund = DS.Clean(data.grund or '', 800)
    if #name < 2 or #grund < 3 then return false, 'Name und Grund angeben.' end
    local id = DS.Clean(data.identifier or '', 64)
    local foto = validFoto(data.foto)
    if foto == '' and id ~= '' then
        foto = validFoto(MySQL.scalar.await('SELECT foto FROM ds_polizei_personen WHERE identifier = ?', { id }))
    end
    local reward = math.max(0, math.min(1000000, math.floor(tonumber(data.belohnung) or 0)))
    local gef = data.gefaehrlich and 1 or 0
    local pid = MySQL.insert.await('INSERT INTO ds_polizei_plakate (identifier, name, foto, grund, belohnung, gefaehrlich, von, zeit) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        { id ~= '' and id or nil, name, foto, grund, reward, gef, ctx.name, now() })
    pushPosters()
    -- Redwater News
    if PO.news ~= false and GetResourceState('ds_news') == 'started' then
        pcall(function()
            local body = ('Das %s sucht nach **%s**.\n\n%s'):format(Config.OrgName or 'Police Department', name, grund)
            if reward > 0 then body = body .. ('\n\nFür Hinweise, die zur Festnahme führen, ist eine Belohnung von **%s $** ausgesetzt.'):format(reward) end
            if gef == 1 then body = body .. '\n\n> Die Person gilt als gefährlich. Nicht selbst ansprechen – sofort den Notruf wählen!' end
            body = body .. '\n\nHinweise nimmt jede Polizeidienststelle entgegen.'
            exports.ds_news:PublishArticle({ title = 'GESUCHT: ' .. name, subtitle = grund:sub(1, 150), category = 'Polizei & Justiz',
                body = body, image = foto, author = Config.OrgShort or 'Polizei', pinned = gef == 1 })
            if PO.newsTv then exports.ds_news:Breaking(('Fahndung: %s – %s'):format(name, grund:sub(1, 90))) end
        end)
    end
    DS.TriggerOnDuty('ds_polizei:mdtToast', 'Fahndungsplakat', ('Neues Plakat: %s'):format(name), 'warning')
    return { id = pid }
end)

DS.Action('stPosterSet', function(ctx, data)
    MySQL.update.await('UPDATE ds_polizei_plakate SET aktiv = ? WHERE id = ?', { data.aktiv and 1 or 0, tonumber(data.id) })
    pushPosters()
    return true
end)

DS.Action('stPosterDelete', { perm = 'deleteRecords' }, function(ctx, data)
    MySQL.update.await('DELETE FROM ds_polizei_plakate WHERE id = ?', { tonumber(data.id) })
    pushPosters()
    return true
end)

---------------------------------------------------------------------
-- 9) METALLDETEKTOR (Prüfung auf dem Server)
---------------------------------------------------------------------
local DE = S.Detector or {}
local lastBeep = {}

local function carriesMetal(src)
    local found = {}
    local ok, list = pcall(function() return OXI:GetInventoryItems(src) end)
    local metal = {}
    for _, n in ipairs(DE.metalItems or {}) do metal[n] = true end
    for _, it in pairs(ok and list or {}) do
        if type(it) == 'table' and it.name and (it.count or 0) > 0 then
            if tostring(it.name):upper():find('^WEAPON_') and it.name:upper() ~= 'WEAPON_UNARMED' then
                found[#found + 1] = 'Waffe'
            elseif metal[it.name] then
                found[#found + 1] = it.label or it.name
            end
        end
    end
    return found
end

RegisterNetEvent('ds_polizei:stDetector', function(gate)
    local src = source
    if not on('Detector') then return end
    local g = (DE.gates or {})[tonumber(gate) or 0]
    if not g or not near(src, g.coords, 3.0) then return end
    if lastBeep[src] and now() - lastBeep[src] < (DE.cooldown or 8) then return end
    lastBeep[src] = now()
    local found = carriesMetal(src)
    local alarm = #found > 0
    TriggerClientEvent('ds_polizei:stDetectorFx', -1, gate, alarm)
    if alarm and DE.alarmPolice ~= false then
        DS.TriggerOnDuty('ds_polizei:mdtToast', 'Metalldetektor', ('Alarm am %s'):format(g.label), 'warning')
    end
end)

---------------------------------------------------------------------
-- 10) AKADEMIE
---------------------------------------------------------------------
local AC = S.Academy or {}
local COURSE = {}
for _, c in ipairs(AC.courses or {}) do COURSE[c.id] = c end
local PARTLABEL = { theorie = 'Theorie', theorie_verkehr = 'Theorie Verkehr', schiessen = 'Schießstand', fahren = 'Fahrprüfung', manuell = 'Eingetragen' }

local function passedParts(identifier)
    local out = {}
    for _, r in ipairs(MySQL.query.await('SELECT lehrgang, teil FROM ds_polizei_lehrgaenge WHERE identifier = ? AND bestanden = 1', { identifier }) or {}) do
        out[r.lehrgang .. ':' .. r.teil] = true
    end
    return out
end

function DS.HasCourse(identifier, course)
    local c = COURSE[course]
    if not c then return false end
    local p = passedParts(identifier)
    if p[course .. ':manuell'] then return true end
    if #c.parts == 0 then return false end
    for _, part in ipairs(c.parts) do if not p[course .. ':' .. part] then return false end end
    return true
end

local function courseStatus(identifier)
    local p = passedParts(identifier)
    local out = {}
    for _, c in ipairs(AC.courses or {}) do
        local parts = {}
        for _, part in ipairs(c.parts) do parts[#parts + 1] = { id = part, label = PARTLABEL[part] or part, ok = p[c.id .. ':' .. part] == true } end
        out[#out + 1] = { id = c.id, label = c.label, parts = parts, done = DS.HasCourse(identifier, c.id) }
    end
    return out
end

local function record(src, course, part, result, passed)
    local id = DS.GetIdentifier(src)
    MySQL.insert.await('INSERT INTO ds_polizei_lehrgaenge (identifier, name, lehrgang, teil, ergebnis, bestanden, pruefer, zeit) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        { id, DS.GetName(src), course, part, result, passed and 1 or 0, 'Akademie', now() })
    if passed and DS.HasCourse(id, course) then
        DS.Notify(src, ('Lehrgang „%s“ bestanden!'):format(COURSE[course].label), 'success', 9000)
        DS.TriggerOnDuty('ds_polizei:mdtToast', 'Akademie', ('%s hat „%s“ bestanden.'):format(DS.GetName(src), COURSE[course].label), 'success')
    end
end

local function partOf(course, part)
    local c = COURSE[course]
    if not c then return false end
    for _, p in ipairs(c.parts) do if p == part then return true end end
    return false
end

lib.callback.register('ds_polizei:stAcademy', function(src)
    if not on('Academy') or not DS.Context(src) then return nil end
    if not near(src, AC.point, 6.0) then return nil end
    return courseStatus(DS.GetIdentifier(src))
end)

local Exams = {}

lib.callback.register('ds_polizei:stTheoryStart', function(src, course, part)
    if not DS.Context(src) or not partOf(course, part) or not near(src, AC.point, 6.0) then return nil end
    local pool = {}
    for i, q in ipairs(S.Questions or {}) do if q.t == part then pool[#pool + 1] = i end end
    for i = #pool, 2, -1 do local j = math.random(i) pool[i], pool[j] = pool[j], pool[i] end
    local n = math.min(#pool, (AC.theory and AC.theory.questions) or 10)
    local qs, ids = {}, {}
    for i = 1, n do
        local q = S.Questions[pool[i]]
        ids[i] = pool[i]
        qs[i] = { q = q.q, a = q.a }
    end
    Exams[src] = { course = course, part = part, ids = ids, t = now() }
    return qs
end)

lib.callback.register('ds_polizei:stTheoryDone', function(src, answers)
    local e = Exams[src]
    Exams[src] = nil
    if not e or type(answers) ~= 'table' then return false end
    local right = 0
    for i, qi in ipairs(e.ids) do
        if tonumber(answers[i]) == S.Questions[qi].c then right = right + 1 end
    end
    local quota = #e.ids > 0 and right / #e.ids or 0
    local passed = quota >= ((AC.theory and AC.theory.pass) or 0.8)
    record(src, e.course, e.part, ('%d von %d richtig'):format(right, #e.ids), passed)
    return true, passed, right, #e.ids
end)

local Shooting = {}
lib.callback.register('ds_polizei:stShootStart', function(src)
    if not DS.Context(src) then return false end
    local sh = AC.shooting
    local given = false
    if OXI:Search(src, 'count', sh.weapon) < 1 then
        given = OXI:AddItem(src, sh.weapon, 1, { ammo = sh.ammo, serial = 'AKADEMIE' }) and true or false
    end
    Shooting[src] = { given = given, t = now() }
    return true
end)

lib.callback.register('ds_polizei:stShootDone', function(src, hits)
    local s = Shooting[src]
    Shooting[src] = nil
    if not s then return false end
    if s.given then pcall(function() OXI:RemoveItem(src, AC.shooting.weapon, 1) end) end
    hits = math.max(0, math.min(AC.shooting.targets, math.floor(tonumber(hits) or 0)))
    local passed = hits >= AC.shooting.pass
    record(src, 'grund', 'schiessen', ('%d von %d Treffern'):format(hits, AC.shooting.targets), passed)
    return true, passed
end)

lib.callback.register('ds_polizei:stDriveDone', function(src, ok, seconds, damage)
    if not DS.Context(src) then return false end
    seconds = math.floor(tonumber(seconds) or 0)
    damage = math.floor(tonumber(damage) or 0)
    local passed = ok == true and seconds <= AC.driving.timeLimit and damage <= AC.driving.maxDamage
    record(src, 'grund', 'fahren', ok and ('%d s, Schaden %d'):format(seconds, damage) or 'abgebrochen', passed)
    return true, passed
end)

DS.Action('stAcademyList', function(ctx)
    local jobs = {}
    for j in pairs(Config.Jobs) do jobs[#jobs + 1] = j end
    local users = MySQL.query.await(('SELECT identifier, firstname, lastname, job_grade FROM users WHERE job IN (%s) ORDER BY job_grade DESC LIMIT 150')
        :format(('?,'):rep(#jobs):sub(1, -2)), jobs) or {}
    local out = {}
    for _, u in ipairs(users) do
        out[#out + 1] = { identifier = u.identifier, name = (u.firstname or '') .. ' ' .. (u.lastname or ''), grade = u.job_grade,
            courses = courseStatus(u.identifier) }
    end
    return { list = out, courses = AC.courses, canGrant = DS.Can(ctx, AC.grantPerm or 'manageStaff') }
end)

DS.Action('stAcademyGrant', function(ctx, data)
    if not DS.Can(ctx, AC.grantPerm or 'manageStaff') then return false, 'Dein Rang reicht dafür nicht aus.' end
    local id, course = DS.Clean(data.identifier or '', 64), tostring(data.course or '')
    if id == '' or not COURSE[course] then return false, 'Ungültig.' end
    if data.grant then
        MySQL.insert.await('INSERT INTO ds_polizei_lehrgaenge (identifier, name, lehrgang, teil, ergebnis, bestanden, pruefer, zeit) VALUES (?, ?, ?, ?, ?, 1, ?, ?)',
            { id, DS.Clean(data.name or '', 100), course, 'manuell', 'von der Leitung eingetragen', ctx.name, now() })
    else
        MySQL.update.await('DELETE FROM ds_polizei_lehrgaenge WHERE identifier = ? AND lehrgang = ?', { id, course })
    end
    return true
end)

AddEventHandler('playerDropped', function()
    local src = source
    LastTest[src], Exams[src], lastBeep[src] = nil, nil, nil
    if Shooting[src] then Shooting[src] = nil end
    for id, b in pairs(BARR) do if b.owner == src then BARR[id] = nil TriggerClientEvent('ds_polizei:stBarrierDel', -1, id) end end
end)

-- Startdaten fürs MDT (Programm Streifendienst)
local baseInit = DS.ExtraInit
function DS.ExtraInit(ctx)
    local e = baseInit and baseInit(ctx) or {}
    e.streife = {
        impound = on('Impound'), points = on('Points'), posters = on('Posters'), academy = on('Academy'),
        pointsLimit = (S.Points or {}).limit or 8, fee = (S.Impound or {}).fee or 750,
    }
    return e
end
