-- Wachen-TV (ab 4.5.0): Lagebild der Leitstelle, Fahndung, Dienstanweisungen, Justizvollzug und Wetter auf einem Fernseher in der Wache
-- Aufstellen im Spiel mit /pdtv (Führung / Server-Admins), feste Fernseher in Config.TV.screens

local TV = Config.TV
if not TV or TV.enabled == false then return end

local TVs = {}

CreateThread(function()
    while not DS.Ready do Wait(200) end
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_tvs` (
        `id` INT NOT NULL AUTO_INCREMENT, `label` VARCHAR(60), `model` VARCHAR(50) NOT NULL, `x` DOUBLE NOT NULL, `y` DOUBLE NOT NULL, `z` DOUBLE NOT NULL,
        `heading` DOUBLE NOT NULL DEFAULT 0, `erstellt_von` VARCHAR(100), PRIMARY KEY (`id`))]])
    DS.LoadTVs()
end)

function DS.LoadTVs()
    TVs = {}
    for i, s in ipairs(TV.screens or {}) do
        TVs[#TVs + 1] = { id = 'cfg' .. i, label = s.label, model = s.model or TV.defaultModel or 'prop_tv_flat_01', x = s.coords.x, y = s.coords.y, z = s.coords.z,
            heading = s.heading or 0.0, existing = s.existing == true }
    end
    for _, r in ipairs(MySQL.query.await('SELECT * FROM ds_polizei_tvs ORDER BY id') or {}) do
        TVs[#TVs + 1] = { id = 'db' .. r.id, dbId = r.id, label = r.label, model = r.model, x = r.x, y = r.y, z = r.z, heading = r.heading }
    end
    TriggerClientEvent('ds_polizei:tvList', -1, TVs)
end

RegisterNetEvent('ds_polizei:tvRequest', function() TriggerClientEvent('ds_polizei:tvList', source, TVs) end)
AddEventHandler('esx:playerLoaded', function(src) src = tonumber(src) if src then TriggerClientEvent('ds_polizei:tvList', src, TVs) end end)

local function nearTv(src)
    local pos = GetEntityCoords(GetPlayerPed(src))
    for _, t in ipairs(TVs) do
        if #(pos - vector3(t.x, t.y, t.z)) <= (TV.distance or 25.0) + 15.0 then return true end
    end
    return false
end

---------------------------------------------------------------------
-- Daten für den Bildschirm
---------------------------------------------------------------------
local cache, cacheT = nil, 0
local function tvData()
    if cache and os.time() - cacheT < 4 then return cache end
    local P = TV.pages or {}
    local snap = DS.DispatchSnapshot()
    local calls, units = {}, {}
    local now = os.time()
    for _, c in ipairs(snap.calls or {}) do
        if c.status ~= 'abgeschlossen' then
            calls[#calls + 1] = { id = c.id, title = c.title, street = c.street, priority = c.priority, units = #(c.units or {}), age = now - (c.created or now), origin = c.origin }
        end
    end
    table.sort(calls, function(a, b) if a.priority ~= b.priority then return a.priority < b.priority end return a.id > b.id end)
    for _, u in ipairs(snap.units or {}) do
        local f = Config.FMS[u.status] or {}
        units[#units + 1] = { callsign = u.callsign, name = u.name, grade = u.grade, status = u.status, short = f.short, color = f.color, call = u.call }
    end
    local warrants, bolos, board, haft = {}, {}, {}, {}
    if P.fahndung ~= false then
        for _, w in ipairs(MySQL.query.await([[SELECT h.id, h.identifier, h.name, h.grund, h.erstellt_am, p.foto FROM ds_polizei_haftbefehle h
            LEFT JOIN ds_polizei_personen p ON p.identifier = h.identifier WHERE h.aktiv = 1 ORDER BY h.id DESC LIMIT 6]]) or {}) do
            warrants[#warrants + 1] = { nr = ('HB-%05d'):format(w.id), name = w.name, grund = DS.Clean(w.grund or '', 140), seit = os.date('%d.%m.%Y', w.erstellt_am), foto = w.foto }
        end
        for _, b in ipairs(MySQL.query.await('SELECT typ, bezug, beschreibung, erstellt_am FROM ds_polizei_fahndung WHERE aktiv = 1 ORDER BY id DESC LIMIT 8') or {}) do
            bolos[#bolos + 1] = { typ = b.typ, bezug = b.bezug, text = DS.Clean(b.beschreibung or '', 120), seit = os.date('%d.%m. %H:%M', b.erstellt_am) }
        end
    end
    if P.brett ~= false then
        for _, b in ipairs(MySQL.query.await('SELECT titel, text, wichtig, autor, erstellt_am FROM ds_polizei_aushang ORDER BY wichtig DESC, id DESC LIMIT 6') or {}) do
            board[#board + 1] = { titel = b.titel, text = DS.Clean(b.text or '', 600), wichtig = b.wichtig == 1, autor = b.autor, datum = os.date('%d.%m.%Y', b.erstellt_am) }
        end
    end
    if P.haft ~= false and Config.Jail and Config.Jail.enabled and Jailed then
        local live = {}
        for _, j in pairs(Jailed) do if j.id then live[j.id] = j end end
        for _, r in ipairs(MySQL.query.await("SELECT id, name, einheiten, rest, eingeliefert_am FROM ds_polizei_haft WHERE status = 'haft' ORDER BY eingeliefert_am DESC LIMIT 10") or {}) do
            local j = live[r.id]
            haft[#haft + 1] = { name = r.name, einheiten = r.einheiten, rest = math.max(0, math.floor(j and j.rest or r.rest)), online = j ~= nil, seit = os.date('%d.%m. %H:%M', r.eingeliefert_am) }
        end
    end
    local flucht = {}
    if Config.Jail and Config.Jail.enabled then
        for _, r in ipairs(MySQL.query.await([[SELECT h.id, h.identifier, h.name, h.rest, h.grund, h.zuletzt, p.foto FROM ds_polizei_haft h
            LEFT JOIN ds_polizei_personen p ON p.identifier = h.identifier WHERE h.status = 'geflohen' AND h.zuletzt >= ? ORDER BY h.zuletzt DESC LIMIT 4]],
            { now - (TV.escapeMinutes or 15) * 60 }) or {}) do
            local e = Jail and Jail.escapes and Jail.escapes[r.id] or {}
            flucht[#flucht + 1] = { name = r.name, foto = r.foto, rest = math.ceil((r.rest or 0) / ((Config.Jail.unitSeconds or 60))), grund = DS.Clean(r.grund or '', 120),
                seit = now - (r.zuletzt or now), ort = e.place }
        end
    end
    cache = { flucht = flucht, org = Config.OrgName, short = Config.OrgShort, logo = Config.OrgLogo, calls = calls, units = units, warrants = warrants, bolos = bolos, board = board,
        haft = haft, jailName = Config.Jail and Config.Jail.name or nil, unit = Config.Jail and Config.Jail.unitSeconds or 60,
        pages = P, pageSeconds = TV.pageSeconds or 12, ticker = TV.ticker, alarmNote = TV.alarmNote, heute = os.date('%d.%m.%Y', now) }
    cacheT = os.time()
    return cache
end

lib.callback.register('ds_polizei:tvData', function(src)
    if not nearTv(src) then return nil end
    return tvData()
end)

---------------------------------------------------------------------
-- Aufstellen / entfernen
---------------------------------------------------------------------
local function canPlace(src)
    local x = DS.GetPlayer(src)
    if x and TV.adminGroups and TV.adminGroups[x.getGroup()] then return true end
    local ctx = DS.Context(src)
    return ctx ~= nil and DS.Can(ctx, 'manageTV')
end

lib.callback.register('ds_polizei:tvCanPlace', function(src) return canPlace(src) end)

lib.callback.register('ds_polizei:tvAdd', function(src, d)
    if not canPlace(src) then return false, 'Keine Berechtigung.' end
    d = type(d) == 'table' and d or {}
    if not (TV.models or {})[tostring(d.model or '')] then return false, 'Unbekanntes Modell.' end
    local x, y, z = tonumber(d.x), tonumber(d.y), tonumber(d.z)
    if not x or not y or not z then return false, 'Position fehlt.' end
    if #(GetEntityCoords(GetPlayerPed(src)) - vector3(x, y, z)) > 15.0 then return false, 'Zu weit entfernt.' end
    MySQL.insert.await('INSERT INTO ds_polizei_tvs (label, model, x, y, z, heading, erstellt_von) VALUES (?, ?, ?, ?, ?, ?, ?)',
        { DS.Clean(d.label or '', 60), d.model, x, y, z, tonumber(d.heading) or 0.0, DS.GetName(src) })
    DS.LoadTVs()
    return true
end)

lib.callback.register('ds_polizei:tvRemove', function(src)
    if not canPlace(src) then return false, 'Keine Berechtigung.' end
    local pos = GetEntityCoords(GetPlayerPed(src))
    local best, bd
    for _, t in ipairs(TVs) do
        if t.dbId then
            local d = #(pos - vector3(t.x, t.y, t.z))
            if d < 6.0 and (not bd or d < bd) then best, bd = t, d end
        end
    end
    if not best then return false, 'Kein aufgestellter Wachen-TV in der Nähe (feste TVs stehen in der config.lua).' end
    MySQL.update.await('DELETE FROM ds_polizei_tvs WHERE id = ?', { best.dbId })
    DS.LoadTVs()
    return true
end)
