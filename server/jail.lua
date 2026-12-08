-- Justizvollzug (ab 4.5.0): Haft im Gefängnis, Effekten, Haftzeit, Arbeit, Fluchtversuche, Entlassung
-- Einlieferung über das MDT (Programm „Justizvollzug“), am Ped der Einlieferung, per Befehl oder über den Export JailPlayer.

local J = Config.Jail
if not J or not J.enabled then return end

local inv = exports.ox_inventory
local UNIT = J.unitSeconds or 60
Jailed = {}   -- [src] = { id, identifier, name, rest, total, grund, last, saveT, arbeit, cd = {}, lastWork }

CreateThread(function()
    while not DS.Ready do Wait(200) end
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_haft` (
        `id` INT NOT NULL AUTO_INCREMENT, `identifier` VARCHAR(64) NOT NULL, `name` VARCHAR(100),
        `einheiten` INT NOT NULL DEFAULT 0, `rest` INT NOT NULL DEFAULT 0, `arbeit` INT NOT NULL DEFAULT 0, `fluchtversuche` INT NOT NULL DEFAULT 0,
        `grund` TEXT, `akte` INT DEFAULT NULL, `status` VARCHAR(16) NOT NULL DEFAULT 'haft', `inventar` LONGTEXT,
        `eingeliefert_von` VARCHAR(100), `eingeliefert_am` INT NOT NULL, `zuletzt` INT DEFAULT NULL,
        `entlassen_am` INT DEFAULT NULL, `entlassen_von` VARCHAR(100), `vermerk` VARCHAR(255),
        PRIMARY KEY (`id`), KEY `identifier` (`identifier`), KEY `status` (`status`))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_jailzone` (
        `id` INT NOT NULL, `punkte` LONGTEXT, `von` VARCHAR(100), `zeit` INT, PRIMARY KEY (`id`))]])
    Jail.loadZone()
    -- nach einem Neustart: alle, die gerade in der Stadt sind, wieder einliefern
    Wait(3000)
    for _, id in ipairs(GetPlayers()) do Jail.restore(tonumber(id)) end
end)

Jail = {}
Jail.escapes = {}   -- [haft-id] = { place, time, coords } – für Wachen-TV und Leitstelle

---------------------------------------------------------------------
-- Gefängnis-Zone: Polygon aus /jailzone (Datenbank), sonst Kreis aus Config.Jail.prison
---------------------------------------------------------------------
local Zone = { pts = nil, center = J.prison.center, radius = J.prison.radius }

local function inPoly(x, y, pts)
    local inside, j = false, #pts
    for i = 1, #pts do
        local xi, yi, xj, yj = pts[i].x, pts[i].y, pts[j].x, pts[j].y
        if ((yi > y) ~= (yj > y)) and (x < (xj - xi) * (y - yi) / ((yj - yi) ~= 0 and (yj - yi) or 1e-9) + xi) then inside = not inside end
        j = i
    end
    return inside
end

function Jail.inside(pos)
    if Zone.pts and #Zone.pts >= 3 then return inPoly(pos.x, pos.y, Zone.pts) end
    return #(vector3(pos.x, pos.y, pos.z) - J.prison.center) <= J.prison.radius
end

function Jail.loadZone()
    local raw = MySQL.scalar.await('SELECT punkte FROM ds_polizei_jailzone WHERE id = 1')
    local pts = raw and DS.Decode(raw) or {}
    if #pts >= 3 then
        local cx, cy, z = 0, 0, J.prison.center.z
        for _, p in ipairs(pts) do cx, cy = cx + p.x, cy + p.y end
        cx, cy = cx / #pts, cy / #pts
        local r = 0
        for _, p in ipairs(pts) do r = math.max(r, math.sqrt((p.x - cx) ^ 2 + (p.y - cy) ^ 2)) end
        Zone.pts, Zone.center, Zone.radius = pts, vector3(cx, cy, z), r
    else
        Zone.pts, Zone.center, Zone.radius = nil, J.prison.center, J.prison.radius
    end
    GlobalState.ds_pol_jailzone = Zone.pts or false
end

---------------------------------------------------------------------
-- Ausbruchswerkzeug (Item aus Config.Jail.breakout.item, sonst intern gezählt)
---------------------------------------------------------------------
local B = J.breakout or {}
local itemOk = nil
local function useItem()
    if itemOk == nil and B.item then
        local ok, it = pcall(function() return inv:Items(B.item) end)
        itemOk = ok and it ~= nil
        if not itemOk then print(('^3[ds_polizei] Item „%s“ fehlt in ox_inventory – Ausbruchswerkzeug wird intern gezählt.^0'):format(B.item)) end
    end
    return itemOk == true
end
local function toolCount(src, j)
    if useItem() then local ok, n = pcall(function() return inv:Search(src, 'count', B.item) end) return ok and (tonumber(n) or 0) or 0 end
    return j and j.tools or 0
end
local function pushTools(src, j) TriggerClientEvent('ds_polizei:jailTool', src, toolCount(src, j)) end
local function giveTool(src, j)
    if useItem() then
        if not inv:CanCarryItem(src, B.item, 1) then return false end
        inv:AddItem(src, B.item, 1)
    else
        j.tools = (j.tools or 0) + 1
    end
    pushTools(src, j)
    return true
end
local function takeTool(src, j, all)
    if useItem() then
        local n = toolCount(src, j)
        if n > 0 then inv:RemoveItem(src, B.item, all and n or 1) end
    else
        j.tools = all and 0 or math.max(0, (j.tools or 0) - 1)
    end
    pushTools(src, j)
end
Jail.takeTools = function(src, j) takeTool(src, j or {}, true) end

local function set(list) local s = {} for _, v in ipairs(list or {}) do s[v] = true end return s end
local KEEP = set(J.keepItems)
local function units(sec) return math.ceil(math.max(0, sec) / UNIT) end

local function payload(j)
    return { rest = j.rest, total = j.total, grund = j.grund, arbeit = j.arbeit, name = J.name, unit = UNIT, breakout = j.breakout and j.breakout > os.time() or nil }
end

local function save(j)
    MySQL.update.await('UPDATE ds_polizei_haft SET rest = ?, arbeit = ?, fluchtversuche = ?, zuletzt = ? WHERE id = ?',
        { math.max(0, math.floor(j.rest)), j.arbeit or 0, j.flucht or 0, os.time(), j.id })
    j.saveT = os.time()
end

---------------------------------------------------------------------
-- Effekten (Inventar) einziehen und zurückgeben
---------------------------------------------------------------------
local function confiscate(src)
    if J.confiscate == false then return {} end
    local ok, items = pcall(function() return inv:GetInventoryItems(src) end)
    local out = {}
    if not ok or type(items) ~= 'table' then return out end
    for _, it in pairs(items) do
        if type(it) == 'table' and it.name and (it.count or 0) > 0 and not KEEP[it.name] then
            if inv:RemoveItem(src, it.name, it.count, nil, it.slot) then
                out[#out + 1] = { name = it.name, count = it.count, metadata = it.metadata }
            end
        end
    end
    return out
end

local function giveBack(src, list)
    local rest = {}
    for _, it in ipairs(list or {}) do
        local ok = inv:CanCarryItem(src, it.name, it.count) and inv:AddItem(src, it.name, it.count, it.metadata)
        if not ok then rest[#rest + 1] = { it.name, it.count, it.metadata } end
    end
    if #rest > 0 then
        local ped = GetPlayerPed(src)
        local c = GetEntityCoords(ped)
        pcall(function() inv:CustomDrop('Effekten', rest, c) end)
        DS.Notify(src, 'Nicht alles passte in deine Taschen – der Rest liegt neben dir.', 'warning', 8000)
    end
    return #list
end

---------------------------------------------------------------------
-- Dokumente (Haftbescheid / Entlassungsschein) als pol_dokument
---------------------------------------------------------------------
local function docId()
    local chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
    local s = 'D-'
    for _ = 1, 6 do local i = math.random(1, #chars) s = s .. chars:sub(i, i) end
    return s
end

local function giveDoc(src, doc)
    if not J.documents or not src then return end
    if not inv:CanCarryItem(src, Config.Items.document, 1) then return end
    local id, now = docId(), os.time()
    doc.gedruckt, doc.gedrucktVon = now, J.name
    MySQL.insert.await('INSERT INTO ds_polizei_dokumente (id, typ, titel, daten, erstellt_von, erstellt_am) VALUES (?, ?, ?, ?, ?, ?)',
        { id, doc.typ, DS.Clean(doc.titel or '', 150), DS.Json(doc), doc.aussteller or J.name, now })
    inv:AddItem(src, Config.Items.document, 1, { label = ('%s %s'):format(T(doc.typ), doc.nr), description = T(('Für: %s\n%s'):format(doc.empfaenger or '', os.date('%d.%m.%Y %H:%M', now))), docId = id })
end

local function nr(id) return ('JV-%05d'):format(id) end

---------------------------------------------------------------------
-- Einliefern / fortsetzen / entlassen
---------------------------------------------------------------------
local function activate(src, row, opts)
    opts = opts or {}
    local items = confiscate(src)
    -- Effekten aus einer früheren Haft, aus der die Person geflohen ist, kommen dazu
    local fled = MySQL.single.await("SELECT id, inventar FROM ds_polizei_haft WHERE identifier = ? AND status = 'geflohen' AND inventar IS NOT NULL ORDER BY id DESC LIMIT 1", { row.identifier })
    if fled then
        for _, it in ipairs(DS.Decode(fled.inventar)) do items[#items + 1] = it end
        MySQL.update.await('UPDATE ds_polizei_haft SET inventar = NULL WHERE id = ?', { fled.id })
    end
    for _, r in ipairs(MySQL.query.await("SELECT id FROM ds_polizei_haft WHERE identifier = ? AND status = 'geflohen'", { row.identifier }) or {}) do
        Jail.escapes[r.id] = nil
    end
    MySQL.update.await("UPDATE ds_polizei_haft SET status = 'gefasst' WHERE identifier = ? AND status = 'geflohen'", { row.identifier })
    local stored = DS.Decode(row.inventar)
    for _, it in ipairs(items) do stored[#stored + 1] = it end
    MySQL.update.await("UPDATE ds_polizei_haft SET status = 'haft', inventar = ?, zuletzt = ? WHERE id = ?", { #stored > 0 and DS.Json(stored) or nil, os.time(), row.id })
    local j = { id = row.id, identifier = row.identifier, name = row.name, rest = row.rest, total = (row.einheiten or 0) * UNIT, startedAt = os.time(), grund = row.grund,
        arbeit = row.arbeit or 0, flucht = row.fluchtversuche or 0, last = os.time(), saveT = os.time(), cd = {} }
    Jailed[src] = j
    TriggerClientEvent('ds_polizei:jailStart', src, payload(j), false)
    if B.enabled then pushTools(src, j) end
    if J.closeWarrants then
        MySQL.update.await('UPDATE ds_polizei_haftbefehle SET aktiv = 0 WHERE identifier = ? AND aktiv = 1', { row.identifier })
    end
    giveDoc(src, { typ = 'Haftbescheid', nr = nr(row.id), titel = 'Haftbescheid', empfaenger = row.name, datum = os.time(), aussteller = row.eingeliefert_von,
        haft = { einheiten = row.einheiten, anstalt = J.name, grund = row.grund, effekten = #stored, unit = UNIT } })
    DS.Notify(src, ('Du wurdest in die %s eingeliefert: %d HE. Arbeit im Hof verkürzt deine Haft.'):format(J.name, row.einheiten or 0), 'error', 10000)
    if DS.ChatSystem then DS.ChatSystem(('%s in die %s eingeliefert (%d HE) – %s.'):format(row.name or '?', J.name, row.einheiten or 0, row.eingeliefert_von or '')) end
    DS.Log('Haft', row.name, row.einheiten, row.eingeliefert_von)
    return j
end

--- Neue Haft. target = Spieler-ID (online) oder identifier (offline → wird beim Einloggen eingeliefert)
function Jail.start(target, einheiten, grund, von, akte)
    einheiten = math.floor(tonumber(einheiten) or 0)
    if einheiten < 1 then return false, 'Bitte die Haftzeit angeben.' end
    einheiten = math.min(einheiten, J.maxUnits or 600)
    grund = DS.Clean(grund or '', 1000)
    von = DS.Clean(von or J.name, 100)
    local src = tonumber(target)
    local identifier, name
    if src and GetPlayerName(src) then
        if Jailed[src] then return false, 'Die Person sitzt bereits in Haft.' end
        identifier, name = DS.GetIdentifier(src), DS.GetName(src)
    else
        src = nil
        identifier = tostring(target or '')
        local p = DS.GetPlayerFromIdentifier(identifier)
        if p then return Jail.start(p.source, einheiten, grund, von, akte) end
        local r = MySQL.single.await('SELECT firstname, lastname FROM users WHERE identifier = ?', { identifier })
        if not r then return false, 'Person nicht gefunden.' end
        name = ('%s %s'):format(r.firstname or '', r.lastname or '')
    end
    if not identifier or identifier == '' then return false, 'Person nicht gefunden.' end
    if (MySQL.scalar.await("SELECT COUNT(*) FROM ds_polizei_haft WHERE identifier = ? AND status IN ('haft','wartet')", { identifier }) or 0) > 0 then
        return false, 'Für diese Person läuft bereits eine Haft.'
    end
    local now = os.time()
    local id = MySQL.insert.await([[INSERT INTO ds_polizei_haft (identifier, name, einheiten, rest, grund, akte, status, eingeliefert_von, eingeliefert_am, zuletzt)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)]], { identifier, name, einheiten, einheiten * UNIT, grund, tonumber(akte), src and 'haft' or 'wartet', von, now, now })
    local row = MySQL.single.await('SELECT * FROM ds_polizei_haft WHERE id = ?', { id })
    if src then activate(src, row) end
    return true, { id = id, online = src ~= nil, name = name }
end

--- Entlassen (online sofort, offline beim nächsten Einloggen)
function Jail.release(id, von, early)
    local row = MySQL.single.await('SELECT * FROM ds_polizei_haft WHERE id = ?', { tonumber(id) or 0 })
    if not row or (row.status ~= 'haft' and row.status ~= 'wartet') then return false, 'Keine laufende Haft.' end
    local src
    for s, j in pairs(Jailed) do if j.id == row.id then src = s end end
    local now = os.time()
    local vermerk = early and ('Vorzeitig entlassen durch %s'):format(von or '?') or 'Haftzeit verbüßt'
    if row.status == 'wartet' then
        MySQL.update.await("UPDATE ds_polizei_haft SET status = 'aufgehoben', rest = 0, entlassen_am = ?, entlassen_von = ?, vermerk = ? WHERE id = ?", { now, von, 'Vor der Einlieferung aufgehoben', row.id })
        return true
    end
    if not src then
        -- offline: Effekten und Entlassung beim nächsten Einloggen
        MySQL.update.await("UPDATE ds_polizei_haft SET status = 'freigabe', rest = 0, entlassen_am = ?, entlassen_von = ?, vermerk = ? WHERE id = ?", { now, von, vermerk, row.id })
        return true
    end
    local j = Jailed[src]
    Jailed[src] = nil
    if B.item then pcall(takeTool, src, j, true) end
    MySQL.update.await("UPDATE ds_polizei_haft SET status = 'entlassen', rest = 0, arbeit = ?, inventar = NULL, entlassen_am = ?, entlassen_von = ?, vermerk = ? WHERE id = ?",
        { j.arbeit or 0, now, von, vermerk, row.id })
    TriggerClientEvent('ds_polizei:jailEnd', src)
    SetTimeout(1500, function()
        local n = giveBack(src, DS.Decode(row.inventar))
        DS.Notify(src, ('Du bist entlassen%s.%s'):format(early and ' (vorzeitig)' or '', n > 0 and ' Deine Sachen hast du zurückbekommen.' or ''), 'success', 9000)
        giveDoc(src, { typ = 'Entlassungsschein', nr = nr(row.id), titel = 'Entlassungsschein', empfaenger = row.name, datum = now, aussteller = von or J.name,
            haft = { einheiten = row.einheiten, anstalt = J.name, grund = row.grund, seit = row.eingeliefert_am, bis = now, arbeit = j.arbeit or 0, vermerk = vermerk, unit = UNIT } })
    end)
    if DS.ChatSystem then DS.ChatSystem(('%s aus der %s entlassen (%s).'):format(row.name or '?', J.name, vermerk)) end
    return true
end

--- Beim Einloggen / nach einem Neustart: Haft fortsetzen, wartende Einlieferung, offene Entlassung
function Jail.restore(src)
    if not src or Jailed[src] then return end
    local identifier = DS.GetIdentifier(src)
    if not identifier then return end
    local row = MySQL.single.await("SELECT * FROM ds_polizei_haft WHERE identifier = ? AND status IN ('haft','wartet','freigabe') ORDER BY id DESC LIMIT 1", { identifier })
    if not row then return end
    if row.status == 'freigabe' then
        MySQL.update.await("UPDATE ds_polizei_haft SET status = 'entlassen', inventar = NULL WHERE id = ?", { row.id })
        TriggerClientEvent('ds_polizei:jailEnd', src, true)
        SetTimeout(1500, function()
            giveBack(src, DS.Decode(row.inventar))
            DS.Notify(src, 'Du wurdest entlassen, während du weg warst. Deine Sachen hast du zurückbekommen.', 'success', 9000)
        end)
        return
    end
    if row.status == 'wartet' then activate(src, row) return end
    local rest = row.rest
    if J.offlineCounts and row.zuletzt then rest = rest - (os.time() - row.zuletzt) end
    if rest <= 0 then
        Jailed[src] = { id = row.id, arbeit = row.arbeit, cd = {} }
        Jail.release(row.id, J.name, false)
        return
    end
    local j = { id = row.id, identifier = identifier, name = row.name, rest = rest, total = (row.einheiten or 0) * UNIT, startedAt = os.time(), grund = row.grund,
        arbeit = row.arbeit or 0, flucht = row.fluchtversuche or 0, last = os.time(), saveT = os.time(), cd = {} }
    Jailed[src] = j
    TriggerClientEvent('ds_polizei:jailStart', src, payload(j), true)
    if B.enabled then pushTools(src, j) end
    DS.Notify(src, ('Du sitzt noch %d HE in der %s.'):format(units(rest), J.name), 'error', 8000)
end

AddEventHandler('esx:playerLoaded', function(src)
    src = tonumber(src)
    if src then SetTimeout((J.loginDelay or 8) * 1000, function() if GetPlayerName(src) then Jail.restore(src) end end) end
end)

AddEventHandler('playerDropped', function()
    local j = Jailed[source]
    if j and j.identifier then save(j) end
    Jailed[source] = nil
end)

---------------------------------------------------------------------
-- Haftzeit läuft (nur in der Stadt), Speichern, Fluchtkontrolle
---------------------------------------------------------------------
CreateThread(function()
    local center = J.prison.center
    local tick = 0
    while true do
        Wait(5000)
        tick = tick + 1
        local now = os.time()
        for src, j in pairs(Jailed) do
            if j.identifier then
                j.rest = j.rest - (now - j.last)
                j.last = now
                if j.rest <= 0 then
                    Jail.release(j.id, J.name, false)
                else
                    if now - j.saveT >= 30 then save(j) end
                    if tick % 12 == 0 then TriggerClientEvent('ds_polizei:jailUpdate', src, payload(j)) end
                    -- Server-Kontrolle: weit außerhalb (z. B. nach dem Respawn im Krankenhaus) → zurück in den Hof
                    if tick % 6 == 0 then
                        local ped = GetPlayerPed(src)
                        if ped and ped ~= 0 and not (j.breakout and j.breakout >= now) and #(GetEntityCoords(ped) - Zone.center) > Zone.radius + 120.0 then
                            TriggerClientEvent('ds_polizei:jailReturn', src, false)
                        end
                    end
                end
            end
        end
    end
end)

---------------------------------------------------------------------
-- Arbeit und Fluchtversuch (vom Häftling)
---------------------------------------------------------------------
RegisterNetEvent('ds_polizei:jailWork', function(i)
    local src = source
    local j = Jailed[src]
    local W = J.work or {}
    local spot = W.spots and W.spots[tonumber(i) or 0]
    if not j or not spot or W.enabled == false then return end
    local now = os.time()
    if #(GetEntityCoords(GetPlayerPed(src)) - spot.coords) > 4.0 then return end
    if (j.cd[i] or 0) > now then return end
    if j.lastWork and now - j.lastWork < math.floor((W.duration or 12000) / 1000) - 2 then return end
    j.cd[i] = now + (W.cooldown or 60)
    j.lastWork = now
    local red = math.min(W.reduce or 45, math.max(0, j.rest))
    j.rest = j.rest - red
    j.arbeit = (j.arbeit or 0) + red
    TriggerClientEvent('ds_polizei:jailUpdate', src, payload(j))
    DS.Notify(src, ('Gute Arbeit: %d Sekunden weniger Haft.'):format(red), 'success')
    if B.enabled and math.random() < (B.findChanceWork or 0.03) and giveTool(src, j) then
        DS.Notify(src, ('Beim Arbeiten hast du etwas gefunden und eingesteckt: %s. Lass dich nicht erwischen.'):format(B.itemLabel or 'Werkzeug'), 'warning', 10000)
    end
end)

local function escaped(src, j, pos, place)
    Jailed[src] = nil
    local now = os.time()
    place = DS.Clean(place or '', 100)
    MySQL.update.await("UPDATE ds_polizei_haft SET status = 'geflohen', rest = ?, arbeit = ?, fluchtversuche = ?, zuletzt = ?, vermerk = ? WHERE id = ?",
        { math.floor(j.rest), j.arbeit or 0, j.flucht or 0, now, ('Geflohen am %s%s'):format(os.date('%d.%m.%Y %H:%M', now), place ~= '' and (' – ' .. place) or ''), j.id })
    Jail.escapes[j.id] = { place = place, time = now, coords = { x = pos.x, y = pos.y, z = pos.z } }
    TriggerClientEvent('ds_polizei:jailEnd', src, false, true)
    local E = J.escape or {}
    DS.CreateCall({ title = 'Gefängnisausbruch', description = ('%s ist aus der %s geflohen (Resthaft %d HE).%s'):format(j.name or '?', J.name, units(j.rest), place ~= '' and (' Zuletzt: ' .. place) or ''),
        street = place ~= '' and place or J.name, coords = pos, priority = 1, origin = 'system', caller = J.name })
    MySQL.insert.await('INSERT INTO ds_polizei_haftbefehle (identifier, name, grund, aktiv, erstellt_von, erstellt_am) VALUES (?, ?, ?, 1, ?, ?)',
        { j.identifier, j.name, ('Flucht aus dem Strafvollzug (%s), Resthaft %d HE. Ursprünglicher Grund: %s'):format(J.name, units(j.rest), j.grund or '–'), J.name, now })
    if E.notifyPolice ~= false then
        DS.TriggerOnDuty('ds_polizei:jailAlarm', { name = j.name, place = place, coords = { x = pos.x, y = pos.y, z = pos.z }, rest = units(j.rest), seconds = E.blipSeconds or 180, anstalt = J.name })
    end
    if DS.ChatSystem then DS.ChatSystem(('ALARM: %s ist aus der %s geflohen%s. Haftbefehl erlassen.'):format(j.name or '?', J.name, place ~= '' and (' (' .. place .. ')') or '')) end
    DS.Log('Flucht', j.name, J.name, place)
    -- GPS der Häftlings-Fußfessel: Position für kurze Zeit live an alle Beamten im Dienst
    local G = E.gps or {}
    if G.enabled ~= false then
        local secs, step = G.seconds or 60, math.max(1, G.interval or 3)
        DS.Notify(src, ('Deine Fußfessel sendet noch %d Sekunden dein GPS-Signal an die Polizei.'):format(secs), 'error', 10000)
        CreateThread(function()
            local stop, last = os.time() + secs, pos
            while os.time() < stop do
                local ped = GetPlayerPed(src)
                if not ped or ped == 0 or Jailed[src] then break end   -- offline oder schon wieder in Haft
                local c = GetEntityCoords(ped)
                last = c
                DS.TriggerOnDuty('ds_polizei:jailGps', { id = j.id, name = j.name, x = c.x, y = c.y, z = c.z, left = stop - os.time() })
                if Jail.escapes[j.id] then Jail.escapes[j.id].coords = { x = c.x, y = c.y, z = c.z } end
                Wait(step * 1000)
            end
            DS.TriggerOnDuty('ds_polizei:jailGps', { id = j.id, name = j.name, x = last.x, y = last.y, z = last.z, left = 0 })
            if GetPlayerPed(src) ~= 0 and not Jailed[src] then DS.Notify(src, 'Das GPS-Signal deiner Fußfessel ist weg.', 'inform', 6000) end
        end)
    end
end

RegisterNetEvent('ds_polizei:jailEscape', function(place)
    local src = source
    local j = Jailed[src]
    if not j or not j.identifier then return end
    local pos = GetEntityCoords(GetPlayerPed(src))
    if Jail.inside(pos) then return end
    local E = J.escape or {}
    j.flucht = (j.flucht or 0) + 1
    if E.mode ~= 'teleport' or (j.breakout and j.breakout >= os.time() - 5) then
        return escaped(src, j, pos, place)
    end
    -- nur mit mode = 'teleport': zurück in den Hof und Zusatzzeit
    local pen = (E.penaltyUnits or 10) * UNIT
    j.rest = j.rest + pen
    save(j)
    TriggerClientEvent('ds_polizei:jailReturn', src, true)
    TriggerClientEvent('ds_polizei:jailUpdate', src, payload(j))
    DS.Notify(src, ('Fluchtversuch! Deine Haft verlängert sich um %d HE.'):format(E.penaltyUnits or 10), 'error', 9000)
    if E.notifyPolice ~= false then
        DS.TriggerOnDuty('ds_polizei:mdtToast', J.name, ('Fluchtversuch von %s – vereitelt (+%d HE).'):format(j.name or '?', E.penaltyUnits or 10), 'warning')
    end
end)

---------------------------------------------------------------------
-- Ausbruch: Werkzeug finden, an einer Schwachstelle ausbrechen (schwer), dann aus der Zone flüchten
---------------------------------------------------------------------
local function onDutyCount() local n = 0 for _ in pairs(Duty or {}) do n = n + 1 end return n end

lib.callback.register('ds_polizei:jailSearch', function(src, i)
    local j = Jailed[src]
    local s = B.search and B.search[tonumber(i) or 0]
    if not j or not s or not B.enabled then return false end
    if #(GetEntityCoords(GetPlayerPed(src)) - s.coords) > 3.0 then return false end
    j.scd = j.scd or {}
    local now = os.time()
    if (j.scd[i] or 0) > now then return false, 'Hier hast du vor Kurzem schon nachgesehen.' end
    j.scd[i] = now + (B.searchCooldown or 900)
    if math.random() < (B.searchChance or 0.05) and giveTool(src, j) then
        return true, ('Gefunden: %s. Versteck es gut.'):format(B.itemLabel or 'Werkzeug')
    end
    return false, 'Nichts Brauchbares.'
end)

lib.callback.register('ds_polizei:jailBreakStart', function(src, i)
    local j = Jailed[src]
    local p = B.points and B.points[tonumber(i) or 0]
    if not j or not p or not B.enabled then return false, 'Nicht möglich.' end
    if #(GetEntityCoords(GetPlayerPed(src)) - p.coords) > 3.0 then return false, 'Zu weit weg.' end
    local now = os.time()
    if toolCount(src, j) < 1 then return false, ('Dafür brauchst du Werkzeug (%s).'):format(B.itemLabel or 'Werkzeug') end
    if (j.nextBreak or 0) > now then return false, ('Zu riskant – die Wachen sind noch aufmerksam (%d Min.).'):format(math.ceil((j.nextBreak - now) / 60)) end
    if now - (j.startedAt or 0) < (B.minServed or 300) then return false, 'Du bist noch zu frisch hier – die Wachen beobachten dich genau.' end
    if onDutyCount() < (B.minPolice or 2) then return false, ('Gerade ist es zu ruhig draußen (mindestens %d Polizisten im Dienst).'):format(B.minPolice or 2) end
    j.breakToken = ('%d-%d'):format(src, math.random(100000, 999999))
    j.breakIdx, j.breakAt = i, now
    if math.random() < (B.noticeChance or 0.25) then
        DS.TriggerOnDuty('ds_polizei:mdtToast', J.name, ('Verdächtige Geräusche: %s.'):format(p.label), 'warning')
    end
    return true, { token = j.breakToken, checks = p.checks or B.checks, keys = B.keys, duration = p.duration or B.duration or 30000, label = p.action or 'Ausbrechen' }
end)

RegisterNetEvent('ds_polizei:jailBreakResult', function(token, ok)
    local src = source
    local j = Jailed[src]
    if not j or not j.breakToken or j.breakToken ~= token then return end
    local p = B.points[j.breakIdx]
    j.breakToken = nil
    local now = os.time()
    j.nextBreak = now + (B.cooldown or 900)
    if not p or #(GetEntityCoords(GetPlayerPed(src)) - p.coords) > 4.0 then ok = false end
    if ok and now - (j.breakAt or now) < math.floor((p.duration or B.duration or 30000) / 1000) - 3 then ok = false end
    if ok then
        takeTool(src, j)
        j.breakout = now + (B.window or 120)
        TriggerClientEvent('ds_polizei:jailBreakOpen', src, { seconds = B.window or 120, exit = p.exit, from = { x = p.coords.x, y = p.coords.y, z = p.coords.z } })
        DS.Notify(src, 'Geschafft – du bist durch! Sobald du draußen bist, geht der Alarm los. Lauf!', 'success', 12000)
        DS.Log('Ausbruch', j.name, p.label)
        return
    end
    -- Fehlschlag
    local broke = math.random() < (B.breakChance or 0.5)
    if broke then takeTool(src, j) end
    j.rest = j.rest + (B.failPenaltyUnits or 5) * UNIT
    save(j)
    TriggerClientEvent('ds_polizei:jailUpdate', src, payload(j))
    DS.Notify(src, ('Fehlgeschlagen%s. +%d HE.'):format(broke and ' – dein Werkzeug ist abgebrochen' or '', B.failPenaltyUnits or 5), 'error', 9000)
    if math.random() < (B.noticeFailChance or 0.6) then
        DS.TriggerOnDuty('ds_polizei:mdtToast', J.name, ('Ausbruchsversuch von %s an „%s“ vereitelt.'):format(j.name or '?', p and p.label or '?'), 'warning')
    end
end)

-- Zone im Spiel festlegen: /jailzone (Führung ab Recht jailZone oder Server-Admins)
local function zoneAdmin(src)
    local x = DS.GetPlayer(src)
    if x and J.adminGroups and J.adminGroups[x.getGroup()] then return true end
    local ctx = DS.Context(src)
    return ctx ~= nil and DS.Can(ctx, 'jailZone')
end
lib.callback.register('ds_polizei:jailZoneCan', function(src) return zoneAdmin(src) end)
lib.callback.register('ds_polizei:jailZoneSave', function(src, pts)
    if not zoneAdmin(src) then return false, 'Keine Berechtigung.' end
    if type(pts) ~= 'table' or #pts < 3 or #pts > 64 then return false, 'Mindestens 3 Ecken (höchstens 64).' end
    local clean = {}
    for _, p in ipairs(pts) do
        local x, y = tonumber(p.x), tonumber(p.y)
        if not x or not y then return false, 'Ungültige Punkte.' end
        clean[#clean + 1] = { x = math.floor(x * 10 + 0.5) / 10, y = math.floor(y * 10 + 0.5) / 10 }
    end
    local data = DS.Json(clean)
    if (MySQL.update.await('UPDATE ds_polizei_jailzone SET punkte = ?, von = ?, zeit = ? WHERE id = 1', { data, DS.GetName(src), os.time() }) or 0) == 0 then
        MySQL.insert.await('INSERT INTO ds_polizei_jailzone (id, punkte, von, zeit) VALUES (1, ?, ?, ?)', { data, DS.GetName(src), os.time() })
    end
    Jail.loadZone()
    return true
end)
lib.callback.register('ds_polizei:jailZoneReset', function(src)
    if not zoneAdmin(src) then return false, 'Keine Berechtigung.' end
    MySQL.update.await('DELETE FROM ds_polizei_jailzone WHERE id = 1')
    Jail.loadZone()
    return true
end)

---------------------------------------------------------------------
-- Einlieferung am Ped
---------------------------------------------------------------------
local function officer(src)
    local ctx = DS.Context(src)
    if not ctx then return nil, 'Nur für Polizeibeamte.' end
    if J.requireDuty and not ctx.onDuty then return nil, 'Du bist nicht im Dienst.' end
    if not DS.Can(ctx, 'jail') then return nil, 'Dein Rang reicht dafür nicht aus.' end
    return ctx
end

local function near(a, b, r) return #(GetEntityCoords(GetPlayerPed(a)) - GetEntityCoords(GetPlayerPed(b))) <= r end

lib.callback.register('ds_polizei:jailNearby', function(src, ids)
    local ctx, err = officer(src)
    if not ctx then return { error = err } end
    local out = {}
    for _, id in ipairs(type(ids) == 'table' and ids or {}) do
        id = tonumber(id)
        if id and id ~= src and GetPlayerName(id) and near(src, id, (J.targetRadius or 6.0) + 2.0) then
            out[#out + 1] = { src = id, name = DS.GetName(id), jailed = Jailed[id] ~= nil }
        end
    end
    return { rows = out, max = J.maxUnits or 600, unit = UNIT }
end)

lib.callback.register('ds_polizei:jailIntakePed', function(src, idx, target, einheiten, grund, akte)
    local ctx, err = officer(src)
    if not ctx then return false, err end
    local p = J.intake and J.intake[tonumber(idx) or 0]
    if not p then return false, 'Unbekannter Ort.' end
    if #(GetEntityCoords(GetPlayerPed(src)) - vector3(p.coords.x, p.coords.y, p.coords.z)) > (J.intakeRadius or 2.5) + 3.0 then return false, 'Du bist nicht an der Einlieferung.' end
    target = tonumber(target)
    if not target or not GetPlayerName(target) or not near(src, target, (J.targetRadius or 6.0) + 2.0) then return false, 'Die Person ist nicht bei dir.' end
    return Jail.start(target, einheiten, grund, ('%s %s'):format(DS.GetCallsign(ctx.identifier) or '', ctx.name):gsub('^%s+', ''), akte)
end)

---------------------------------------------------------------------
-- MDT: Programm „Justizvollzug“
---------------------------------------------------------------------
DS.Action('jailList', function(ctx)
    local active = MySQL.query.await("SELECT id, identifier, name, einheiten, rest, arbeit, fluchtversuche, grund, akte, status, eingeliefert_von, eingeliefert_am, zuletzt FROM ds_polizei_haft WHERE status IN ('haft','wartet','freigabe') ORDER BY eingeliefert_am DESC") or {}
    local byId = {}
    for _, j in pairs(Jailed) do byId[j.id] = j end
    for _, r in ipairs(active) do
        local j = byId[r.id]
        r.online = j ~= nil
        if j then r.rest, r.arbeit = math.max(0, math.floor(j.rest)), j.arbeit or 0 end
    end
    local recent = MySQL.query.await("SELECT id, identifier, name, einheiten, arbeit, fluchtversuche, grund, status, eingeliefert_von, eingeliefert_am, entlassen_am, entlassen_von, vermerk FROM ds_polizei_haft WHERE status IN ('entlassen','geflohen','gefasst','aufgehoben') ORDER BY COALESCE(entlassen_am, zuletzt, eingeliefert_am) DESC LIMIT 60") or {}
    return { active = active, recent = recent, now = os.time(), unit = UNIT, name = J.name, max = J.maxUnits or 600,
        canEdit = DS.Can(ctx, 'jailEdit'), canRelease = DS.Can(ctx, 'jailRelease'), canOffline = DS.Can(ctx, 'jailOffline'), canJail = DS.Can(ctx, 'jail') }
end)

DS.Action('jailIntake', { perm = 'jail' }, function(ctx, data)
    local ident = DS.Clean(data.identifier or '', 64)
    local p = DS.GetPlayerFromIdentifier(ident)
    local von = ('%s %s'):format(DS.GetCallsign(ctx.identifier) or '', ctx.name):gsub('^%s+', '')
    if p then
        if not near(ctx.src, p.source, (J.targetRadius or 6.0) + 4.0) then
            return false, ('%s ist nicht bei dir. Zum Einliefern muss die Person neben dir stehen.'):format(DS.GetName(p.source))
        end
        local ok, res = Jail.start(p.source, data.einheiten, data.grund, von, data.akte)
        if not ok then return false, res end
        return res
    end
    if not DS.Can(ctx, 'jailOffline') then return false, 'Die Person ist nicht in der Stadt. Einliefern ohne die Person darf erst die Führung.' end
    local ok, res = Jail.start(ident, data.einheiten, data.grund, von, data.akte)
    if not ok then return false, res end
    return res
end)

DS.Action('jailEdit', { perm = 'jailEdit' }, function(ctx, data)
    local delta = math.floor(tonumber(data.einheiten) or 0)
    if delta == 0 then return false, 'Keine Änderung.' end
    local row = MySQL.single.await("SELECT * FROM ds_polizei_haft WHERE id = ? AND status IN ('haft','wartet')", { tonumber(data.id) or 0 })
    if not row then return false, 'Keine laufende Haft.' end
    for src, j in pairs(Jailed) do
        if j.id == row.id then
            j.rest = math.max(0, j.rest + delta * UNIT)
            save(j)
            TriggerClientEvent('ds_polizei:jailUpdate', src, payload(j))
            DS.Notify(src, ('Deine Haft wurde um %d HE %s.'):format(math.abs(delta), delta > 0 and 'verlängert' or 'verkürzt'), delta > 0 and 'error' or 'success')
        end
    end
    MySQL.update.await('UPDATE ds_polizei_haft SET einheiten = GREATEST(0, einheiten + ?), rest = GREATEST(0, rest + ?), vermerk = ? WHERE id = ? AND status = ?',
        { delta, row.status == 'wartet' and delta * UNIT or 0, ('Haftzeit %+d HE durch %s'):format(delta, ctx.name), row.id, row.status })
    return true
end)

DS.Action('jailRelease', { perm = 'jailRelease' }, function(ctx, data)
    return Jail.release(data.id, ctx.name, true)
end)

local base = DS.ExtraInit
function DS.ExtraInit(ctx)
    local e = base and base(ctx) or {}
    e.jail = { name = J.name, unit = UNIT, canJail = DS.Can(ctx, 'jail') }
    return e
end

---------------------------------------------------------------------
-- Befehle
---------------------------------------------------------------------
local function isAdmin(src)
    local x = DS.GetPlayer(src)
    return x and J.adminGroups and J.adminGroups[x.getGroup()] == true
end

local C = J.commands or {}
if C.jail then
    RegisterCommand(C.jail, function(src, args)
        if src == 0 then
            local ok, r = Jail.start(tonumber(args[1]), tonumber(args[2]), table.concat(args, ' ', 3), 'Server-Konsole')
            return print(ok and 'eingeliefert' or tostring(r))
        end
        local admin = isAdmin(src)
        local ctx, err = officer(src)
        if not ctx and not admin then return DS.Notify(src, err or 'Keine Berechtigung.', 'error') end
        local target, he = tonumber(args[1]), tonumber(args[2])
        if not target or not he then return DS.Notify(src, ('/%s [ID] [HE] [Grund]'):format(C.jail), 'error') end
        if not GetPlayerName(target) then return DS.Notify(src, 'Spieler nicht gefunden.', 'error') end
        if not admin and not near(src, target, (J.targetRadius or 6.0) + 2.0) then return DS.Notify(src, 'Die Person muss neben dir stehen.', 'error') end
        local ok, r = Jail.start(target, he, table.concat(args, ' ', 3), ctx and ctx.name or ('Admin ' .. DS.GetName(src)))
        DS.Notify(src, ok and ('%s eingeliefert (%d HE).'):format(r.name, he) or r, ok and 'success' or 'error')
    end, false)
end
if C.unjail then
    RegisterCommand(C.unjail, function(src, args)
        local target = tonumber(args[1])
        local ctx = src ~= 0 and DS.Context(src)
        if src ~= 0 and not isAdmin(src) and not (ctx and DS.Can(ctx, 'jailRelease')) then return DS.Notify(src, 'Keine Berechtigung.', 'error') end
        local j = target and Jailed[target]
        if not j then
            if src == 0 then return print('nicht in Haft') end
            return DS.Notify(src, 'Diese Person ist nicht in Haft.', 'error')
        end
        Jail.release(j.id, src == 0 and 'Server-Konsole' or DS.GetName(src), true)
        if src ~= 0 then DS.Notify(src, 'Entlassen.', 'success') end
    end, false)
end
if C.time then
    RegisterCommand(C.time, function(src)
        local j = Jailed[src]
        DS.Notify(src, j and ('Restzeit: %d HE (%s). Arbeit bisher: %d Sek. weniger.'):format(units(j.rest), os.date('!%H:%M:%S', math.max(0, j.rest)), j.arbeit or 0)
            or 'Du bist nicht in Haft.', 'inform', 7000)
    end, false)
end

---------------------------------------------------------------------
-- Exporte für andere Scripte (z. B. ds_doj: Urteil mit Haft)
---------------------------------------------------------------------
exports('JailPlayer', function(target, einheiten, grund, von, akte)
    local ok, r = Jail.start(target, einheiten, grund, von, akte)
    return ok, r
end)
exports('UnjailPlayer', function(target, von)
    local j = Jailed[tonumber(target) or -1]
    if j then return Jail.release(j.id, von or 'System', true) end
    local id = MySQL.scalar.await("SELECT id FROM ds_polizei_haft WHERE identifier = ? AND status IN ('haft','wartet') ORDER BY id DESC LIMIT 1", { tostring(target) })
    if id then return Jail.release(id, von or 'System', true) end
    return false
end)
exports('IsJailed', function(src) return Jailed[tonumber(src) or -1] ~= nil end)
exports('GetJailTime', function(src) local j = Jailed[tonumber(src) or -1] return j and math.max(0, j.rest) or 0 end)
