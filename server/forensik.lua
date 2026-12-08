-- Erweiterte Forensik: Fingerabdrücke an Fahrzeugen, AFIS + Fingerabdruckscanner, Schmauchspuren, Lacksplitter
-- Die Spuren laufen über dieselbe Kette wie Hülsen/Blut: sichern → Beweistüte → Labor → Gutachten im MDT

local inv = exports.ox_inventory
local FP = Config.Fingerprints

MySQL.ready(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_afis` (
        `identifier` VARCHAR(64) NOT NULL, `name` VARCHAR(100), `erfasst_von` VARCHAR(100), `erfasst_am` INT NOT NULL,
        `anzahl` INT NOT NULL DEFAULT 1, PRIMARY KEY (`identifier`))]])
end)

local function normPlate(p) return (tostring(p or ''):upper():gsub('%s+', '')) end
local function near(src, coords, maxDist)
    local p = GetEntityCoords(GetPlayerPed(src))
    return #(p - vector3(coords.x, coords.y, coords.z)) <= maxDist
end
local function vec(c)
    if type(c) ~= 'vector3' and type(c) ~= 'table' then return nil end
    return vector3(tonumber(c.x) or 0.0, tonumber(c.y) or 0.0, tonumber(c.z) or 0.0)
end
local function hasItem(src, name) return (inv:Search(src, 'count', name) or 0) > 0 end

---------------------------------------------------------------------
-- FINGERABDRÜCKE AN FAHRZEUGEN
---------------------------------------------------------------------
local SPOTS = {
    door_dside_f = { label = 'Fahrertür, Außengriff', q = { 55, 100 }, finger = 'rechte Hand, Zeige- bis Ringfinger' },
    door_pside_f = { label = 'Beifahrertür, Außengriff', q = { 55, 100 }, finger = 'rechte Hand, Zeige- bis Ringfinger' },
    door_dside_r = { label = 'Tür hinten links, Außengriff', q = { 55, 100 }, finger = 'rechte Hand, Mittelfinger' },
    door_pside_r = { label = 'Tür hinten rechts, Außengriff', q = { 55, 100 }, finger = 'rechte Hand, Mittelfinger' },
    wheel        = { label = 'Lenkrad', q = { 65, 95 }, finger = 'linke Hand, Daumen' },
    boot         = { label = 'Kofferraumdeckel', q = { 50, 90 }, finger = 'rechte Hand, Handballen und Finger' },
}

local Prints = {}            -- [plate] = { { id, identifier, name, spot, quality, created, gloves } }
local touchThrottle = {}
local printSeq = 0

local function cleanupPrints(list)
    local limit = os.time() - FP.lifetime * 60
    for i = #list, 1, -1 do
        if list[i].created < limit or list[i].quality <= 10 then table.remove(list, i) end
    end
end

RegisterNetEvent('ds_polizei:fpTouch', function(netId, spot, gloves)
    local src = source
    if not FP.enabled or not SPOTS[spot] then return end
    if FP.ignorePolice and Duty[src] then return end
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return end
    local ped = GetPlayerPed(src)
    if #(GetEntityCoords(ped) - GetEntityCoords(veh)) > 8.0 then return end
    local plate = normPlate(GetVehicleNumberPlateText(veh))
    if plate == '' then return end

    local key = src .. ':' .. plate .. ':' .. spot
    local now = os.time()
    if touchThrottle[key] and now - touchThrottle[key] < 20 then return end
    touchThrottle[key] = now

    -- Handschuhe lieber serverseitig prüfen (Client-Angabe nur als Rückfall)
    local ok, g = pcall(Config.HasGloves, ped)
    if ok then gloves = g else gloves = gloves == true end
    if gloves and not FP.gloveMarks then return end

    local identifier = DS.GetIdentifier(src)
    if not identifier then return end
    local list = Prints[plate] or {}
    Prints[plate] = list
    cleanupPrints(list)

    -- Neue Berührung verwischt ältere Abdrücke an derselben Stelle
    local own
    for _, p in ipairs(list) do
        if p.spot == spot then
            if p.identifier == identifier and p.gloves == gloves then own = p
            else p.quality = p.quality - FP.overlayLoss end
        end
    end
    local q = SPOTS[spot].q
    local quality = math.random(q[1], q[2])
    if own then
        own.quality, own.created = math.max(own.quality, quality), now
    else
        printSeq = printSeq + 1
        list[#list + 1] = { id = printSeq, identifier = identifier, name = DS.GetName(src), spot = spot, quality = quality, created = now, gloves = gloves }
        while #list > FP.maxPerVehicle do table.remove(list, 1) end
    end
    cleanupPrints(list)
end)

AddEventHandler('playerDropped', function()
    local prefix = source .. ':'
    for k in pairs(touchThrottle) do if k:sub(1, #prefix) == prefix then touchThrottle[k] = nil end end
end)

CreateThread(function()
    while true do
        Wait(300000)
        for plate, list in pairs(Prints) do
            cleanupPrints(list)
            if #list == 0 then Prints[plate] = nil end
        end
        local limit = os.time() - 60
        for k, t in pairs(touchThrottle) do if t < limit then touchThrottle[k] = nil end end
    end
end)

local function qualityWord(q)
    if q >= 80 then return 'sehr gut' elseif q >= 60 then return 'gut' elseif q >= FP.minQuality then return 'mäßig' end
    return 'verwischt'
end
local function ageWord(sec)
    if sec < 600 then return 'frisch' elseif sec < 3600 then return 'unter 1 Stunde' end
    return ('ca. %d Std.'):format(math.floor(sec / 3600 + 0.5))
end

local function vehicleFromNet(src, netId)
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return nil, 'Fahrzeug nicht gefunden.' end
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(veh)) > FP.liftDistance + 2.0 then return nil, 'Zu weit vom Fahrzeug entfernt.' end
    return veh
end

-- Fahrzeug einpinseln: welche Abdrücke sind sichtbar?
lib.callback.register('ds_polizei:fpList', function(src, netId)
    if not Duty[src] then return false, 'Du musst im Dienst sein.' end
    if not hasItem(src, Config.Items.fingerprintKit) then return false, 'Du hast keinen Daktyloskopie-Koffer dabei.' end
    local veh, err = vehicleFromNet(src, netId)
    if not veh then return false, err end
    local plate = normPlate(GetVehicleNumberPlateText(veh))
    local list = Prints[plate] or {}
    cleanupPrints(list)
    local now, out = os.time(), {}
    for _, p in ipairs(list) do
        out[#out + 1] = {
            id = p.id, spot = SPOTS[p.spot].label, age = ageWord(now - p.created),
            quality = p.gloves and 'Handschuhstruktur' or qualityWord(p.quality), gloves = p.gloves,
            usable = not p.gloves and p.quality >= FP.minQuality,
        }
    end
    table.sort(out, function(a, b) return a.id > b.id end)
    return true, { plate = plate, prints = out }
end)

lib.callback.register('ds_polizei:fpLift', function(src, netId, printId, street, vehLabel)
    if not Duty[src] then return false, 'Du musst im Dienst sein.' end
    if not hasItem(src, Config.Items.fingerprintKit) then return false, 'Du hast keinen Daktyloskopie-Koffer dabei.' end
    local veh, err = vehicleFromNet(src, netId)
    if not veh then return false, err end
    local plate = normPlate(GetVehicleNumberPlateText(veh))
    local list, idx = Prints[plate] or {}, nil
    for i, p in ipairs(list) do if p.id == tonumber(printId) then idx = i break end end
    if not idx then return false, 'Dieser Abdruck ist nicht mehr da.' end
    local p = list[idx]

    local data = {
        identifier = p.identifier, name = p.name, quality = p.quality, gloves = p.gloves,
        spot = p.spot, spotLabel = SPOTS[p.spot].label, finger = SPOTS[p.spot].finger,
        plate = plate, vehicle = DS.Clean(vehLabel or '', 60), created = p.created,
    }
    local id, e = DS.StoreEvidenceBag(src, 'fingerprint', street, GetEntityCoords(veh), data, true)
    if not id then return false, e end
    table.remove(list, idx)
    if FP.consumeKit then inv:RemoveItem(src, Config.Items.fingerprintKit, 1) end
    return true, ('Abdruck (%s) mit Folie abgezogen – Asservat %s.'):format(SPOTS[p.spot].label, id)
end)

---------------------------------------------------------------------
-- FINGERABDRUCKSCANNER (Identität + AFIS-Erfassung)
---------------------------------------------------------------------
lib.callback.register('ds_polizei:fpScan', function(src, target)
    if not Duty[src] then return false, 'Du musst im Dienst sein.' end
    if not hasItem(src, Config.Items.fingerprintScanner) then return false, 'Du hast keinen Fingerabdruckscanner dabei.' end
    target = tonumber(target)
    if not target or target == src or not GetPlayerName(target) then return false, 'Keine Person gefunden.' end
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(GetPlayerPed(target))) > FP.scanDistance + 1.5 then return false, 'Person ist zu weit weg.' end
    local x = DS.GetPlayer(target)
    if not x then return false, 'Person nicht gefunden.' end

    local name = DS.GetName(target)
    local existed = MySQL.scalar.await('SELECT 1 FROM ds_polizei_afis WHERE identifier = ?', { x.identifier })
    MySQL.query.await([[INSERT INTO ds_polizei_afis (identifier, name, erfasst_von, erfasst_am) VALUES (?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE name = VALUES(name), erfasst_von = VALUES(erfasst_von), erfasst_am = VALUES(erfasst_am), anzahl = anzahl + 1]],
        { x.identifier, name, DS.GetName(src), os.time() })
    local warrants = MySQL.scalar.await('SELECT COUNT(*) FROM ds_polizei_haftbefehle WHERE identifier = ? AND aktiv = 1', { x.identifier }) or 0
    local fines = MySQL.scalar.await('SELECT COUNT(*) FROM ds_polizei_bussgelder WHERE identifier = ? AND bezahlt = 0', { x.identifier }) or 0
    DS.Notify(target, 'Deine Fingerabdrücke wurden von der Polizei erfasst.', 'inform', 6000)
    return true, {
        name = name, dob = x.get('dateofbirth'), sex = x.get('sex'), identifier = x.identifier,
        warrants = warrants, fines = fines, known = existed ~= nil,
    }
end)

---------------------------------------------------------------------
-- SCHMAUCHSPUREN
---------------------------------------------------------------------
local GSR = {}   -- [identifier] = os.time() des letzten Schusses
function DS.LastShotAt(src) local id = DS.GetIdentifier(src) return id and GSR[id] or nil end   -- für das Pulsmessgerät

function DS.OnShotFired(src)
    if not Config.GSR.enabled then return end
    local id = DS.GetIdentifier(src)
    if id then GSR[id] = os.time() end
end

RegisterNetEvent('ds_polizei:gsrWash', function()
    local id = DS.GetIdentifier(source)
    if id and Config.GSR.washOff then GSR[id] = nil end
end)

CreateThread(function()
    while true do
        Wait(600000)
        local limit = os.time() - Config.GSR.duration * 60
        for id, t in pairs(GSR) do if t < limit then GSR[id] = nil end end
    end
end)

lib.callback.register('ds_polizei:gsrTest', function(src, target, street)
    if not Duty[src] then return false, 'Du musst im Dienst sein.' end
    if not hasItem(src, Config.Items.gsrKit) then return false, 'Du hast kein Schmauchspuren-Set dabei.' end
    target = tonumber(target)
    if not target or target == src or not GetPlayerName(target) then return false, 'Keine Person gefunden.' end
    local tPed = GetPlayerPed(target)
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(tPed)) > Config.GSR.testDistance + 1.5 then return false, 'Person ist zu weit weg.' end
    local identifier = DS.GetIdentifier(target)
    if not identifier then return false, 'Person nicht gefunden.' end

    local data = { identifier = identifier, name = DS.GetName(target), lastShot = GSR[identifier], taken = os.time(), officer = DS.GetName(src) }
    if not inv:RemoveItem(src, Config.Items.gsrKit, 1) then return false, 'Set konnte nicht benutzt werden.' end
    local id, e = DS.StoreEvidenceBag(src, 'gsr', street, GetEntityCoords(tPed), data, false)
    if not id then
        inv:AddItem(src, Config.Items.gsrKit, 1)
        return false, e
    end
    DS.Notify(target, 'Die Polizei hat einen Abrieb deiner Hände genommen (Schmauchspuren-Test).', 'inform', 6000)
    return true, ('Abrieb von %s genommen – Asservat %s. Auswertung im Labor.'):format(data.name, id)
end)

---------------------------------------------------------------------
-- LACKSPLITTER bei Unfällen
---------------------------------------------------------------------
local lastPaint = {}
RegisterNetEvent('ds_polizei:paint', function(pos, street, info)
    local src = source
    if not Config.PaintChips.enabled then return end
    pos = vec(pos)
    if not pos or type(info) ~= 'table' or not near(src, pos, 15.0) then return end
    local now = GetGameTimer()
    if lastPaint[src] and now - lastPaint[src] < Config.PaintChips.interval then return end
    lastPaint[src] = now

    local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
    if not veh or veh == 0 then return end
    local plate = normPlate(GetVehicleNumberPlateText(veh))
    local rgb = type(info.rgb) == 'table' and { math.floor(tonumber(info.rgb[1]) or 0) % 256, math.floor(tonumber(info.rgb[2]) or 0) % 256, math.floor(tonumber(info.rgb[3]) or 0) % 256 } or nil
    DS.AddWorldEvidence('paint', pos, street, {
        plate = plate, model = DS.Clean(info.model or '', 60), colorName = DS.Clean(info.colorName or '', 30), rgb = rgb,
        driver = DS.GetIdentifier(src),
    })
end)
AddEventHandler('playerDropped', function() lastPaint[source] = nil end)

---------------------------------------------------------------------
-- LABOR-AUSWERTUNG der neuen Spurenarten
---------------------------------------------------------------------
local PATTERNS = { 'Schleife (ulnar)', 'Schleife (radial)', 'Wirbel', 'Bogen', 'Doppelschleife' }

DS.LabBuilders.fingerprint = function(row, d, base)
    local hash = DS.LabHash
    base.title = 'Daktyloskopisches Gutachten'
    base.method = 'Sichtbarmachung mit Rußpulver, Sicherung mit Folie, Klassifizierung des Grundmusters, Minutienanalyse, Recherche im AFIS'
    local lines = {
        { 'Spurenart', d.gloves and 'Handschuhabdruck' or 'Fingerabdruck (Papillarleistenspur)' },
        { 'Spurenträger', ('%s%s, Kennz. %s'):format(d.vehicle ~= '' and d.vehicle .. ' – ' or '', d.spotLabel or 'Fahrzeug', d.plate or '?') },
    }
    if d.gloves then
        lines[#lines + 1] = { 'Befund', 'Gewebe-/Lederstruktur eines Handschuhs, keine Papillarleisten' }
        lines[#lines + 1] = { 'AFIS-Recherche', 'nicht möglich' }
        base.lines, base.match, base.glove = lines, false, true
        base.fp = { seed = hash(row.id), glove = true, quality = 0, minutiae = 0 }
        return base
    end
    local q = d.quality or 0
    local usable = q >= FP.minQuality
    local minutiae = usable and math.floor(8 + q / 100 * 22 + 0.5) or math.floor(q / 100 * 10)
    local pIdx = hash(d.identifier) % #PATTERNS + 1
    local inAfis = FP.afis == 'all' or MySQL.scalar.await('SELECT 1 FROM ds_polizei_afis WHERE identifier = ?', { d.identifier }) ~= nil
    local hit = usable and inAfis and minutiae >= 12

    lines[#lines + 1] = { 'Spurenqualität', ('%d %% – %s'):format(math.max(0, q), qualityWord(q)) }
    lines[#lines + 1] = { 'Grundmuster', usable and PATTERNS[pIdx] or 'nicht bestimmbar' }
    lines[#lines + 1] = { 'Minutien', ('%d erkannt (für Identifizierung mind. 12)'):format(minutiae) }
    if d.finger and usable then lines[#lines + 1] = { 'Vermutlicher Finger', d.finger } end
    if hit then
        local dob = MySQL.scalar.await('SELECT dateofbirth FROM users WHERE identifier = ?', { d.identifier })
        lines[#lines + 1] = { 'AFIS-Treffer', d.name or 'unbekannt' }
        if dob then lines[#lines + 1] = { 'Geburtsdatum', dob } end
    elseif usable and not inAfis then
        lines[#lines + 1] = { 'AFIS-Recherche', 'Kein Treffer – Spurenverursacher ist nicht erfasst. Spur bleibt gespeichert.' }
    else
        lines[#lines + 1] = { 'AFIS-Recherche', 'nicht recherchierbar – Spur zu schwach oder überlagert' }
    end
    base.lines, base.match, base.identifier = lines, hit, hit and d.identifier or nil
    base.fp = { seed = hash(d.identifier), pattern = pIdx, quality = q, minutiae = minutiae, match = hit, usable = usable }
    -- für spätere AFIS-Nachrecherche merken
    base.afisKey = (usable and not hit) and d.identifier or nil
    return base
end

DS.LabBuilders.paint = function(row, d, base)
    base.title = 'Lack- und Materialgutachten'
    base.method = 'Mikroskopische Schichtfolgeanalyse am Querschliff, FTIR-Spektroskopie der Bindemittel, Abgleich mit der Lackdatenbank'
    local hit = math.random() <= (Config.Lab.paintMatchChance or 0.85)
    local lines = {
        { 'Spurenart', 'Lacksplitter (Fahrzeuglack)' },
        { 'Farbton', d.colorName ~= '' and d.colorName or 'unbestimmt' },
        { 'Schichtaufbau', 'Klarlack · Basislack · Füller · KTL-Grundierung' },
    }
    local owner
    if hit then
        lines[#lines + 1] = { 'Fahrzeugmodell (Lackdatenbank)', d.model ~= '' and d.model or 'unbekannt' }
        lines[#lines + 1] = { 'Kennzeichen-Abgleich', d.plate or '–' }
        local v = d.plate and MySQL.single.await([[SELECT v.owner, u.firstname, u.lastname FROM owned_vehicles v LEFT JOIN users u ON u.identifier = v.owner
            WHERE REPLACE(v.plate, ' ', '') = ?]], { d.plate })
        if v then
            owner = v.owner
            local n = ((v.firstname or '') .. ' ' .. (v.lastname or '')):gsub('^%s+', '')
            lines[#lines + 1] = { 'Halter', n ~= '' and n or v.owner }
        else
            lines[#lines + 1] = { 'Halter', 'kein Eintrag (nicht zugelassen / Fremdfahrzeug)' }
        end
    else
        lines[#lines + 1] = { 'Fahrzeugmodell', 'nicht eindeutig – Farbton passt zu mehreren Herstellern' }
    end
    base.lines, base.match, base.identifier, base.plate = lines, hit, owner, hit and d.plate or nil
    base.paint = { rgb = d.rgb or { 90, 90, 90 }, seed = DS.LabHash(row.id) }
    return base
end

DS.LabBuilders.gsr = function(row, d, base)
    base.title = 'Gutachten Schmauchspuren'
    base.method = 'Rasterelektronenmikroskopie mit energiedispersiver Röntgenanalyse (REM/EDX) der Klebestempel beider Hände'
    local dur = Config.GSR.duration * 60
    local age = d.lastShot and (d.taken - d.lastShot) or nil
    local positive = age ~= nil and age >= 0 and age <= dur
    local particles = positive and math.floor(40 + 160 * (1 - age / dur) + math.random(0, 25)) or math.random(0, 2)
    local lines = {
        { 'Probe', 'Klebestempel, Handrücken und Innenflächen beider Hände' },
        { 'Person', d.name or 'unbekannt' },
        { 'Entnahme', os.date('%d.%m.%Y %H:%M', d.taken or os.time()) .. (d.officer and (' durch ' .. d.officer) or '') },
        { 'Partikel (Pb-Ba-Sb)', ('%d charakteristische Partikel'):format(particles) },
        { 'Bewertung', positive and 'POSITIV – kürzliche Schussabgabe oder enger Kontakt mit Schussrückständen' or 'negativ – keine charakteristischen Rückstände' },
    }
    if positive then
        lines[#lines + 1] = { 'Geschätzter Zeitraum', age < 600 and 'weniger als 10 Minuten vor der Probe' or ('ca. %d Minuten vor der Probe'):format(math.floor(age / 300 + 0.5) * 5) }
    end
    base.lines, base.match, base.identifier = lines, positive, d.identifier
    base.gsr = { positive = positive, particles = particles, seed = DS.LabHash(row.id) }
    return base
end

---------------------------------------------------------------------
-- MDT
---------------------------------------------------------------------
function DS.GetAfis(identifier)
    return MySQL.single.await('SELECT erfasst_von, erfasst_am, anzahl FROM ds_polizei_afis WHERE identifier = ?', { identifier })
end
