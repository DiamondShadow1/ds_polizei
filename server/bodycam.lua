-- Bodycam: Aufnahme als Bildfolge (screenshot-basic) und Live-Zugriff für die Leitstelle

local RES = GetCurrentResourceName()
local BC = Config.Bodycam
local Active = {}      -- [src] = { recId, start, frames = {}, markers = {}, streets = {}, dirty = 0 }
local Watching = {}    -- [watcherSrc] = targetSrc

CreateThread(function()
    while not DS.Ready do Wait(200) end
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_bodycam` (
        `id` VARCHAR(16) NOT NULL, `identifier` VARCHAR(64) NOT NULL, `name` VARCHAR(100), `callsign` VARCHAR(16),
        `start` INT NOT NULL, `ende` INT DEFAULT NULL, `frames` LONGTEXT, `markers` LONGTEXT, `streets` LONGTEXT,
        PRIMARY KEY (`id`), KEY `identifier` (`identifier`))]])
    -- abgebrochene Aufnahmen (Serverabsturz) abschließen
    MySQL.update.await('UPDATE `ds_polizei_bodycam` SET `ende` = `start` WHERE `ende` IS NULL')
end)

local function newId()
    local chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
    local s = 'BC-'
    for _ = 1, 6 do local i = math.random(1, #chars) s = s .. chars:sub(i, i) end
    return s
end

local function framePath(recId, idx) return ('bodycam/%s_%04d.b64'):format(recId, idx) end

local function flush(rec, final)
    MySQL.update('UPDATE `ds_polizei_bodycam` SET `frames` = ?, `markers` = ?, `streets` = ?, `ende` = ? WHERE `id` = ?',
        { DS.Json(rec.frames), DS.Json(rec.markers), DS.Json(rec.streets), final and os.time() or nil, rec.recId })
    rec.dirty = 0
end

local function canRecord()
    return BC.record and GetResourceState('screenshot-basic') == 'started'
end

local function startRec(src)
    local unit = Units[src]
    local rec = { recId = newId(), start = os.time(), frames = {}, markers = {}, streets = {}, dirty = 0 }
    MySQL.insert.await('INSERT INTO `ds_polizei_bodycam` (`id`, `identifier`, `name`, `callsign`, `start`) VALUES (?, ?, ?, ?, ?)',
        { rec.recId, DS.GetIdentifier(src), DS.GetName(src), unit and unit.callsign or nil, rec.start })
    return rec
end

local function stopBodycam(src)
    local rec = Active[src]
    if not rec then return end
    Active[src] = nil
    if rec.recording then flush(rec, true) end
    -- wer zuschaut, wird getrennt
    for watcher, target in pairs(Watching) do
        if target == src then TriggerClientEvent('ds_polizei:bodycamLiveEnded', watcher, 'Die Bodycam wurde ausgeschaltet.') end
    end
    DS.TriggerOnDuty('ds_polizei:bodycamList')
end

function DS.BodycamStop(src) stopBodycam(src) end

-- Ein/Aus vom Beamten
lib.callback.register('ds_polizei:bodycamToggle', function(src, wantOn)
    if not BC.enabled then return false, 'Bodycams sind deaktiviert.' end
    if wantOn then
        if not Duty[src] then return false, 'Nur im Dienst.' end
        if Active[src] then return true, Active[src].recId, Active[src].recording end
        local rec = { start = os.time(), frames = {}, markers = {}, streets = {}, dirty = 0 }
        if canRecord() then
            rec = startRec(src)
            rec.recording = true
        end
        Active[src] = rec
        DS.TriggerOnDuty('ds_polizei:bodycamList')
        return true, rec.recId, rec.recording == true
    else
        stopBodycam(src)
        return true
    end
end)

-- Bild hochgeladen (latentes Event, da groß)
RegisterNetEvent('ds_polizei:bodycamFrame', function(recId, data, street)
    local src = source
    local rec = Active[src]
    if not rec or not rec.recording or rec.recId ~= recId then return end
    if type(data) ~= 'string' or #data > 600000 or not data:find('^data:image/') then return end
    local t = os.time() - rec.start
    local idx = #rec.frames + 1
    if SaveResourceFile(RES, framePath(recId, idx), data, -1) then
        rec.frames[idx] = t
        street = DS.Clean(street or '', 100)
        local last = rec.streets[#rec.streets]
        if street ~= '' and (not last or last[2] ~= street) then rec.streets[#rec.streets + 1] = { t, street } end
        rec.dirty = rec.dirty + 1
        if rec.dirty >= 10 then flush(rec) end
    end
    -- nach maxMinutes neue Aufnahme beginnen
    if t > BC.maxMinutes * 60 then
        flush(rec, true)
        local nrec = startRec(src)
        nrec.recording = true
        Active[src] = nrec
        TriggerClientEvent('ds_polizei:bodycamRecId', src, nrec.recId)
    end
end)

RegisterNetEvent('ds_polizei:bodycamMark', function(kind, label)
    local src = source
    local rec = Active[src]
    if not rec or not rec.recording then return end
    if #rec.markers > 300 then return end
    rec.markers[#rec.markers + 1] = { os.time() - rec.start, kind == 'shot' and 'shot' or 'mark', DS.Clean(label or '', 60) }
    rec.dirty = rec.dirty + 1
end)

AddEventHandler('playerDropped', function()
    local src = source
    stopBodycam(src)
    if Watching[src] then Watching[src] = nil end
end)

---------------------------------------------------------------------
-- MDT: Aufnahmen
---------------------------------------------------------------------
DS.Action('bodycamList', function(ctx, data)
    local q = DS.Clean(data.query or '', 40)
    local rows
    if #q >= 2 then
        rows = MySQL.query.await("SELECT id, name, callsign, start, ende, JSON_LENGTH(frames) AS n, markers FROM ds_polizei_bodycam WHERE name LIKE ? OR callsign LIKE ? OR id LIKE ? ORDER BY start DESC LIMIT 80",
            { '%' .. q .. '%', '%' .. q .. '%', '%' .. q .. '%' })
    else
        rows = MySQL.query.await('SELECT id, name, callsign, start, ende, JSON_LENGTH(frames) AS n, markers FROM ds_polizei_bodycam ORDER BY start DESC LIMIT 80')
    end
    for _, r in ipairs(rows or {}) do
        local m = DS.Decode(r.markers)
        r.shots = 0
        for _, mk in ipairs(m) do if mk[2] == 'shot' then r.shots = r.shots + 1 end end
        r.markers = nil
    end
    return rows or {}
end)

DS.Action('bodycamGet', function(ctx, data)
    local r = MySQL.single.await('SELECT * FROM ds_polizei_bodycam WHERE id = ?', { DS.Clean(data.id or '', 16) })
    if not r then return false, 'Aufnahme nicht gefunden.' end
    -- laufende Aufnahme: aktuellen Stand aus dem Speicher
    for _, rec in pairs(Active) do
        if rec.recId == r.id then r.frames, r.markers, r.streets, r.live = rec.frames, rec.markers, rec.streets, true end
    end
    if type(r.frames) == 'string' then r.frames = DS.Decode(r.frames) end
    if type(r.markers) == 'string' then r.markers = DS.Decode(r.markers) end
    if type(r.streets) == 'string' then r.streets = DS.Decode(r.streets) end
    r.frames, r.markers, r.streets = r.frames or {}, r.markers or {}, r.streets or {}
    return r
end)

DS.Action('bodycamDelete', { perm = 'deleteBodycam' }, function(ctx, data)
    local r = MySQL.single.await('SELECT id, frames FROM ds_polizei_bodycam WHERE id = ?', { DS.Clean(data.id or '', 16) })
    if not r then return false end
    for _, rec in pairs(Active) do if rec.recId == r.id then return false, 'Die Aufnahme läuft noch.' end end
    local n = #DS.Decode(r.frames)
    for i = 1, n do SaveResourceFile(RES, framePath(r.id, i), '', 0) end
    MySQL.update.await('DELETE FROM ds_polizei_bodycam WHERE id = ?', { r.id })
    return true
end)

-- Einzelbild an den Client (latent, damit große Bilder das Netz nicht verstopfen)
RegisterNetEvent('ds_polizei:bodycamReq', function(recId, idx, reqId)
    local src = source
    if not DS.Context(src) then return end
    recId = DS.Clean(recId or '', 16)
    if not recId:match('^BC%-%w+$') then return end
    local data = LoadResourceFile(RES, framePath(recId, tonumber(idx) or 0))
    TriggerLatentClientEvent('ds_polizei:bodycamData', src, 400000, reqId, data ~= '' and data or nil)
end)

-- Aufräumen: alte Aufnahmen löschen
CreateThread(function()
    while not DS.Ready do Wait(500) end
    Wait(30000)
    while true do
        local old = MySQL.query.await('SELECT id, frames FROM ds_polizei_bodycam WHERE start < ?', { os.time() - BC.keepDays * 86400 }) or {}
        for _, r in ipairs(old) do
            for i = 1, #DS.Decode(r.frames) do SaveResourceFile(RES, framePath(r.id, i), '', 0) end
            MySQL.update.await('DELETE FROM ds_polizei_bodycam WHERE id = ?', { r.id })
        end
        if #old > 0 then print(('^3[ds_polizei]^0 %d alte Bodycam-Aufnahme(n) gelöscht.'):format(#old)) end
        Wait(6 * 3600 * 1000)
    end
end)

---------------------------------------------------------------------
-- Live-Zugriff
---------------------------------------------------------------------
local function liveList()
    local list = {}
    for src, rec in pairs(Active) do
        local u = Units[src]
        list[#list + 1] = { src = src, callsign = u and u.callsign or ('ID ' .. src), name = u and u.name or DS.GetName(src), since = rec.start, recording = rec.recording == true, status = u and u.status }
    end
    table.sort(list, function(a, b) return a.callsign < b.callsign end)
    return list
end

DS.Action('bodycamActive', function() return liveList() end)

local function canLive(ctx) return ctx.dispatcher or DS.Can(ctx, 'liveBodycam') end

DS.Action('bodycamLive', function(ctx, data)
    if not canLive(ctx) then return false, 'Live-Zugriff nur am Leitstellen-PC.' end
    local target = tonumber(data.src)
    if not target or not Active[target] then return false, 'Diese Bodycam ist nicht aktiv.' end
    if target == ctx.src then return false, 'Das ist deine eigene Bodycam.' end
    local prev = Watching[ctx.src]
    if prev and prev ~= target then TriggerClientEvent('ds_polizei:bodycamWatched', prev, false) end
    Watching[ctx.src] = target
    SetPlayerCullingRadius(ctx.src, BC.cullingRadius + 0.0)
    if BC.notifyWatched then TriggerClientEvent('ds_polizei:bodycamWatched', target, true) end
    local u = Units[target]
    return { src = target, callsign = u and u.callsign or ('ID ' .. target), name = u and u.name or DS.GetName(target), list = liveList() }
end)

local function endWatch(src)
    local target = Watching[src]
    Watching[src] = nil
    SetPlayerCullingRadius(src, 0.0)
    if target then
        local still = false
        for _, t in pairs(Watching) do if t == target then still = true end end
        if not still and BC.notifyWatched then TriggerClientEvent('ds_polizei:bodycamWatched', target, false) end
    end
end

RegisterNetEvent('ds_polizei:bodycamLiveStop', function() endWatch(source) end)
AddEventHandler('playerDropped', function() if Watching[source] then endWatch(source) end end)

function DS.ExtraInit(ctx)
    return {
        bodycam = { enabled = BC.enabled, record = canRecord(), canLive = canLive(ctx), canDelete = DS.Can(ctx, 'deleteBodycam'), interval = BC.interval },
        canManageStaff = DS.Can(ctx, 'manageStaff'),
        cells = Config.Cells,
    }
end
