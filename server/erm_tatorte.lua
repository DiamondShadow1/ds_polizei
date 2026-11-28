-- Ermittlung: Tatorte, Zeugen, Vernehmung, Phantombild

local CFG = Config.Ermittlung.Zeugen
ErmCrimes = {}            -- [id] = Tatort (nur die aktiven der letzten Stunden, für Zeugen & Fährtenhund)
local Witnesses = {}      -- [wid] = Zeuge
local Looks = {}          -- [src] = letzter Aussehens-Schnappschuss
local seq = 0

CreateThread(function()
    while not DS.Ready do Wait(200) end
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_erm_tatorte` (
        `id` VARCHAR(16) NOT NULL, `art` VARCHAR(60), `ort` VARCHAR(120), `coords` VARCHAR(80), `zeit` INT NOT NULL,
        `daten` LONGTEXT, PRIMARY KEY (`id`), KEY `zeit` (`zeit`))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_erm_aussagen` (
        `id` VARCHAR(16) NOT NULL, `tatort` VARCHAR(16) NOT NULL, `name` VARCHAR(100), `aussage` LONGTEXT, `bekannt` LONGTEXT,
        `befragt_von` VARCHAR(100), `befragt_am` INT, PRIMARY KEY (`id`), KEY `tatort` (`tatort`))]])
end)

local function rnd(a, b) return a + math.random() * (b - a) end
local function pick(t) return t[math.random(1, #t)] end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

local function newId(prefix)
    local chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
    local s = prefix
    for _ = 1, 5 do local i = math.random(1, #chars) s = s .. chars:sub(i, i) end
    return s
end

---------------------------------------------------------------------
-- Aussehen der Spieler (vom Client, nur bei Änderung)
---------------------------------------------------------------------
RegisterNetEvent('ds_erm:look', function(look)
    if type(look) ~= 'table' then return end
    Looks[source] = look
end)
AddEventHandler('playerDropped', function() Looks[source] = nil end)

local function copy(t)
    if type(t) ~= 'table' then return t end
    local c = {}
    for k, v in pairs(t) do c[k] = copy(v) end
    return c
end

---------------------------------------------------------------------
-- Zeugen an alle Clients
---------------------------------------------------------------------
local function syncWitnesses()
    local list = {}
    for _, w in pairs(Witnesses) do
        if not w.gone then
            local c = ErmCrimes[w.crime]
            list[#list + 1] = { id = w.id, crime = w.crime, model = w.model, scenario = w.scenario, coords = w.coords,
                crimeCoords = c and c.coords, dist = w.dist, questioned = w.questioned }
        end
    end
    TriggerClientEvent('ds_erm:witnesses', -1, list)
end

RegisterNetEvent('ds_erm:requestWitnesses', function()
    local list = {}
    for _, w in pairs(Witnesses) do
        if not w.gone then
            local c = ErmCrimes[w.crime]
            list[#list + 1] = { id = w.id, crime = w.crime, model = w.model, scenario = w.scenario, coords = w.coords, crimeCoords = c and c.coords, dist = w.dist, questioned = w.questioned }
        end
    end
    TriggerClientEvent('ds_erm:witnesses', source, list)
end)

---------------------------------------------------------------------
-- Tatort anlegen
---------------------------------------------------------------------
local function weaponKind(info)
    if not info then return nil end
    local c, l = info.caliber or '', info.label or ''
    if c:find('Kaliber 12') then return 'Schrotflinte' end
    if l:find('MP') or l:find('PDW') or l:find('Gusenberg') then return 'Maschinenpistole' end
    if c:find('×') or c:find('BMG') then return 'Gewehr' end
    if l:find('Revolver') then return 'Revolver' end
    return 'Pistole'
end

local function persist(crime)
    MySQL.insert('INSERT INTO ds_erm_tatorte (id, art, ort, coords, zeit, daten) VALUES (?, ?, ?, ?, ?, ?) ON DUPLICATE KEY UPDATE ort = VALUES(ort), daten = VALUES(daten)',
        { crime.id, crime.art, crime.street, ('%.1f, %.1f, %.1f'):format(crime.coords.x, crime.coords.y, crime.coords.z), crime.time,
          DS.Json({ look = crime.look, weapon = crime.weapon, flight = crime.flight, perp = crime.perp, shots = crime.shots, vehicle = crime.vehicle }) })
end

local function bearing(dx, dy)
    local a = (math.deg(math.atan(dx, dy)) + 360) % 360
    local names = { 'Norden', 'Nordosten', 'Osten', 'Südosten', 'Süden', 'Südwesten', 'Westen', 'Nordwesten' }
    return names[math.floor((a + 22.5) / 45) % 8 + 1]
end

local function determineFlight(crime, src)
    SetTimeout(CFG.flightDelay * 1000, function()
        if not GetPlayerName(src) then return end
        CreateThread(function()
            local ped = GetPlayerPed(src)
            local p = GetEntityCoords(ped)
            local dx, dy = p.x - crime.coords.x, p.y - crime.coords.y
            local moved = math.sqrt(dx * dx + dy * dy)
            local info = lib.callback.await('ds_erm:locate', src) or {}
            crime.flight = {
                dir = moved > 15 and bearing(dx, dy) or nil,
                street = DS.Clean(info.street or '', 100),
                byVehicle = info.veh ~= nil,
                stayed = moved <= 15,
            }
            if info.veh and not crime.vehicle then crime.vehicle = info.veh end
            persist(crime)
        end)
    end)
end

local function createWitnesses(crime)
    local hour = crime.look and crime.look.hour or 12
    local night = hour >= 22 or hour < 5
    local range = night and CFG.witnessesNight or CFG.witnessesDay
    local n = math.random(range[1], range[2])
    for _ = 1, n do
        seq = seq + 1
        local w = {
            id = newId('Z-'), crime = crime.id, model = pick(CFG.models), scenario = pick(CFG.scenarios),
            dist = rnd(CFG.witnessDistance[1], CFG.witnessDistance[2]),
            reliable = math.random() > CFG.unreliable, refuses = math.random() < CFG.refuses,
            created = os.time(),
        }
        Witnesses[w.id] = w
    end
    if n > 0 then syncWitnesses() end
end

--- Tatort melden. Für andere Scripte: exports.ds_polizei:ReportCrime(source, 'Raubüberfall', coords?, street?)
function DS.ReportCrime(src, art, coords, street, weapon)
    if not CFG.enabled or not GetPlayerName(src) then return nil end
    local perp = DS.GetIdentifier(src)
    if not perp then return nil end
    coords = coords or GetEntityCoords(GetPlayerPed(src))
    local now = os.time()

    -- zum bestehenden Tatort desselben Täters?
    for _, c in pairs(ErmCrimes) do
        if c.perp == perp and now - c.last < CFG.mergeMinutes * 60 and #(vector3(c.coords.x, c.coords.y, c.coords.z) - vector3(coords.x, coords.y, coords.z)) < CFG.mergeDistance then
            c.last = now
            c.shots = (c.shots or 0) + (art == 'Schüsse' and 1 or 0)
            return c.id
        end
    end

    local look = copy(Looks[src])
    local crime = {
        id = newId('T-'), art = art or 'Straftat', street = DS.Clean(street or '', 120),
        coords = { x = coords.x, y = coords.y, z = coords.z }, time = now, last = now,
        perp = perp, perpSrc = src, look = look, weapon = weapon,
        vehicle = look and look.veh or nil, shots = art == 'Schüsse' and 1 or 0,
    }
    ErmCrimes[crime.id] = crime
    persist(crime)
    createWitnesses(crime)
    determineFlight(crime, src)
    DS.Log('Tatort', crime.id, crime.art)
    return crime.id
end
exports('ReportCrime', function(src, art, coords, street) return DS.ReportCrime(src, art, coords, street) end)

-- Aufruf aus evidence.lua bei jedem Schuss
function DS.CrimeFromShot(src, coords, street, info)
    if not CFG.fromShots then return end
    if CFG.ignorePolice and Duty[src] then return end
    if info and info.name == 'WEAPON_STUNGUN' then return end
    DS.ReportCrime(src, 'Schüsse', coords, street, weaponKind(info))
end

---------------------------------------------------------------------
-- Zeugen platzieren (erster Beamter in der Nähe sucht freie Stellen)
---------------------------------------------------------------------
RegisterNetEvent('ds_erm:place', function(wid, coords)
    local src = source
    local w = Witnesses[wid]
    if not w or w.coords or not Duty[src] or type(coords) ~= 'table' then return end
    local c = ErmCrimes[w.crime]
    if not c then return end
    local pos = vector3(tonumber(coords.x) or 0, tonumber(coords.y) or 0, tonumber(coords.z) or 0)
    if #(pos - vector3(c.coords.x, c.coords.y, c.coords.z)) > 90.0 then return end
    w.coords = { x = pos.x, y = pos.y, z = pos.z, h = tonumber(coords.h) or 0.0 }
    syncWitnesses()
end)

-- Zeugen gehen nach Hause
CreateThread(function()
    while true do
        Wait(30000)
        local now, changed = os.time(), false
        for id, w in pairs(Witnesses) do
            if not w.questioned and now - w.created > CFG.lifetime * 60 then
                Witnesses[id] = nil
                changed = true
            elseif w.questioned and now - w.questioned > 120 then
                Witnesses[id] = nil
                changed = true
            end
        end
        for id, c in pairs(ErmCrimes) do
            if now - c.last > 3 * 3600 then ErmCrimes[id] = nil end
        end
        if changed then syncWitnesses() end
    end
end)

---------------------------------------------------------------------
-- Aussage erzeugen
---------------------------------------------------------------------
local FIRST = { 'Anna', 'Peter', 'Sabine', 'Thomas', 'Julia', 'Markus', 'Claudia', 'Stefan', 'Monika', 'Jens', 'Petra', 'Uwe', 'Lena', 'Kevin', 'Sandra', 'Frank', 'Nadine', 'Holger', 'Birgit', 'Dennis' }
local LAST = { 'Becker', 'Schulz', 'Hoffmann', 'Koch', 'Richter', 'Klein', 'Wolf', 'Schröder', 'Neumann', 'Schwarz', 'Braun', 'Zimmermann', 'Krüger', 'Hartmann', 'Lange', 'Werner', 'Krause', 'Lehmann', 'Köhler', 'Maier' }
local VCOLORS = { 'schwarz', 'weiß', 'silber', 'grau', 'rot', 'blau', 'grün', 'gelb', 'orange', 'braun' }
local VMODELS = { 'Sultan', 'Buffalo', 'Kuruma', 'Felon', 'Oracle', 'Tailgater', 'Baller', 'Granger', 'Schafter', 'Primo' }

local function adjColor(word)
    local m = { schwarz = 'schwarzes', ['weiß'] = 'weißes', silber = 'silbernes', grau = 'graues', rot = 'rotes', blau = 'blaues', ['grün'] = 'grünes',
        gelb = 'gelbes', orange = 'oranges', braun = 'braunes', beige = 'beiges', lila = 'lilafarbenes', pink = 'pinkes', gold = 'goldenes' }
    return m[word] or (word .. 'farbenes')
end

local function lightFactor(hour)
    if hour >= 7 and hour < 20 then return 1.0 end
    if hour >= 20 and hour < 22 or hour >= 5 and hour < 7 then return 0.75 end
    return 0.5
end

local function hasProp(look, id) return look and look.p and look.p[tostring(id)] and look.p[tostring(id)][1] ~= -1 end
local function masked(look) return look and look.c and look.c['1'] and look.c['1'][1] ~= 0 end

local function buildStatement(w, crime, minutes)
    local look = crime.look or {}
    local hour = look.hour or 12
    local q = clamp(1 - w.dist / 70, 0.15, 1.0) * lightFactor(hour) * (0.5 ^ (minutes / CFG.halfLife))
    local function remembers(weight) return math.random() < clamp(q * weight, 0.03, 0.97) end

    local known = {}
    local masks = masked(look)
    if look.fm and remembers(0.95) then known.gender = look.fm end
    if masks and remembers(1.05) then known.mask = true end
    if hasProp(look, 0) and remembers(0.75) then known.hat = true end
    if hasProp(look, 1) and not masks and remembers(0.45) then known.glasses = true end
    if look.fm and not masks and not hasProp(look, 0) and remembers(0.55) then known.hair = true end
    if look.fm and remembers(0.8) then known.top = true end
    if look.fm and remembers(0.55) then known.legs = true end
    if look.fm and remembers(0.28) then known.shoes = true end
    if crime.weapon and remembers(0.75) then known.weapon = crime.weapon end
    local veh = crime.vehicle
    if veh then
        if remembers(0.75) then known.vehicle = veh.label end
        if remembers(0.9) then known.vcolor = veh.color end
        if veh.plate and remembers(0.18) then known.plate = veh.plate:sub(1, math.random(2, 3)) end
    end
    if crime.flight and not crime.flight.stayed and remembers(0.85) then known.flight = true end

    -- unzuverlässiger Zeuge: ein Detail ist falsch
    local wrong
    if not w.reliable then
        if known.vcolor then
            repeat known.vcolor = pick(VCOLORS) until known.vcolor ~= veh.color
            wrong = 'vcolor'
        elseif known.vehicle then
            known.vehicle = pick(VMODELS); wrong = 'vehicle'
        elseif known.gender then
            known.gender = known.gender == 'm' and 'f' or 'm'; wrong = 'gender'
        end
    end

    local er = known.gender == 'f' and 'sie' or 'er'
    local Er = known.gender == 'f' and 'Sie' or 'Er'
    local person = known.gender == 'f' and 'eine Frau' or known.gender == 'm' and 'einen Mann' or 'eine Person'
    local rel = known.gender == 'm' and 'der' or 'die'
    local dark = lightFactor(hour) < 1
    local lines = {}

    -- 1. Was haben Sie gesehen?
    local seen
    if crime.art == 'Schüsse' then
        local n = crime.shots or 1
        if n > 3 then seen = ('Es hat mehrmals hintereinander geknallt, bestimmt %d Schüsse. '):format(n)
        elseif n > 1 then seen = 'Ich habe Schüsse gehört, zwei oder drei. '
        else seen = 'Ich habe einen lauten Knall gehört, wie ein Schuss. ' end
    else
        seen = ('Ich habe gesehen, wie es hier zu einem %s kam. '):format(crime.art)
    end
    seen = seen .. (q > 0.45 and ('Dann habe ich %s gesehen, %s sich schnell entfernt hat.'):format(person, rel)
        or ('Ich habe %s nur ganz kurz gesehen%s.'):format(person, dark and ', es war ja dunkel' or ''))
    lines[#lines + 1] = { 'Was haben Sie gesehen?', seen }

    -- 2. Beschreibung
    local d = {}
    if known.gender then d[#d + 1] = known.gender == 'f' and 'Es war eine Frau.' or 'Es war ein Mann.' end
    if known.mask then d[#d + 1] = ('%s war maskiert, das Gesicht konnte ich nicht sehen.'):format(Er) end
    if known.hat then d[#d + 1] = ('%s hatte etwas auf dem Kopf, eine Mütze oder Kappe.'):format(Er) end
    if known.glasses then d[#d + 1] = ('%s trug eine Brille.'):format(Er) end
    if known.hair then d[#d + 1] = 'Die Haare konnte ich gut erkennen.' end
    local clothes = {}
    if known.top then clothes[#clothes + 1] = 'das Oberteil' end
    if known.legs then clothes[#clothes + 1] = 'die Hose' end
    if known.shoes then clothes[#clothes + 1] = 'die Schuhe' end
    if #clothes > 0 then
        d[#d + 1] = ('An %s erinnere ich mich genau, das würde ich wiedererkennen.'):format(table.concat(clothes, ', '):gsub(', ([^,]+)$', ' und %1'))
    end
    if #d == 0 then d[1] = dark and 'Nein, dafür war es zu dunkel und zu weit weg.' or 'Nein, das ging alles viel zu schnell.' end
    lines[#lines + 1] = { 'Können Sie die Person beschreiben?', table.concat(d, ' ') }

    -- 3. Waffe
    if crime.weapon or crime.art == 'Schüsse' then
        lines[#lines + 1] = { 'Haben Sie eine Waffe gesehen?', known.weapon
            and ('Ja, %s hatte %s in der Hand.'):format(er, known.weapon == 'Gewehr' and 'ein Gewehr' or known.weapon == 'Schrotflinte' and 'eine Schrotflinte' or 'eine ' .. known.weapon)
            or 'Gesehen nicht, nur gehört.' }
    end

    -- 4. Fahrzeug
    local v
    if veh and (known.vehicle or known.vcolor) then
        v = ('Ja, %s %s.'):format(known.vcolor and ('ein ' .. adjColor(known.vcolor)) or 'ein', known.vehicle or 'Auto')
        if known.plate then v = v .. (' Das Kennzeichen fing mit „%s“ an, glaube ich.'):format(known.plate) end
    elseif veh then
        v = 'Da war ein Auto, aber was für eins, kann ich nicht sagen.'
    else
        v = known.flight and ('Nein, %s war zu Fuß unterwegs.'):format(er) or 'Ein Auto habe ich nicht gesehen.'
    end
    lines[#lines + 1] = { 'War ein Fahrzeug beteiligt?', v }

    -- 5. Flucht
    local f = crime.flight
    local flight
    if known.flight and f then
        flight = ('%s ist Richtung %s %s'):format(Er, f.dir or 'unbekannt', f.byVehicle and 'weggefahren' or 'weggerannt')
        if f.street and f.street ~= '' and q > 0.35 then flight = flight .. (', ungefähr Richtung %s'):format(f.street) end
        flight = flight .. '.'
    elseif f and f.stayed then
        flight = 'Ich glaube, die Person ist noch hier in der Gegend.'
    else
        flight = 'Das habe ich nicht mehr gesehen, ich habe mich weggeduckt.'
    end
    lines[#lines + 1] = { 'Wohin ist die Person geflüchtet?', flight }

    return lines, known, wrong, q
end

lib.callback.register('ds_erm:question', function(src, wid)
    local w = Witnesses[wid]
    if not w or not Duty[src] or not w.coords then return nil end
    local p = GetEntityCoords(GetPlayerPed(src))
    if #(p - vector3(w.coords.x, w.coords.y, w.coords.z)) > 5.0 then return nil end
    local crime = ErmCrimes[w.crime]
    if not crime then return nil end

    if not w.statement then
        w.name = pick(FIRST) .. ' ' .. pick(LAST)
        if w.refuses then
            w.statement = { { 'Was haben Sie gesehen?', 'Ich habe nichts gesehen und ich will da auch nicht reingezogen werden. Lassen Sie mich in Ruhe.' } }
            w.known = {}
        else
            local minutes = (os.time() - crime.time) / 60
            w.statement, w.known, w.wrong, w.quality = buildStatement(w, crime, minutes)
        end
        w.questioned = os.time()
        w.by = DS.GetName(src)
        MySQL.insert('INSERT INTO ds_erm_aussagen (id, tatort, name, aussage, bekannt, befragt_von, befragt_am) VALUES (?, ?, ?, ?, ?, ?, ?)',
            { w.id, crime.id, w.name, DS.Json(w.statement), DS.Json({ known = w.known, wrong = w.wrong, q = w.quality }), w.by, w.questioned })
        syncWitnesses()
    end
    return { id = w.id, name = w.name, crime = crime.id, art = crime.art, street = crime.street, lines = w.statement, refused = w.refuses }
end)

---------------------------------------------------------------------
-- MDT: Tatorte, Aussagen, Phantombild
---------------------------------------------------------------------
DS.Action('ermCrimes', function()
    local rows = MySQL.query.await([[SELECT t.id, t.art, t.ort, t.coords, t.zeit,
            (SELECT COUNT(*) FROM ds_erm_aussagen a WHERE a.tatort = t.id) AS aussagen
        FROM ds_erm_tatorte t ORDER BY t.zeit DESC LIMIT 60]]) or {}
    local now = os.time()
    for _, r in ipairs(rows) do
        local live = ErmCrimes[r.id]
        r.zeugenWarten = 0
        if live then
            for _, w in pairs(Witnesses) do if w.crime == r.id and not w.questioned then r.zeugenWarten = r.zeugenWarten + 1 end end
        end
        r.scentLeft = math.max(0, math.floor((Config.Ermittlung.K9.scentMinutes * 60 - (now - r.zeit)) / 60))
    end
    return rows
end)

DS.Action('ermCrime', function(ctx, data)
    local id = DS.Clean(data.id or '', 16)
    local r = MySQL.single.await('SELECT id, art, ort, coords, zeit, daten FROM ds_erm_tatorte WHERE id = ?', { id })
    if not r then return false, 'Tatort nicht gefunden.' end
    local d = DS.Decode(r.daten)
    r.daten = nil
    r.flight = d.flight and { dir = d.flight.dir, byVehicle = d.flight.byVehicle } or nil
    r.statements = MySQL.query.await('SELECT id, name, aussage, bekannt, befragt_von, befragt_am FROM ds_erm_aussagen WHERE tatort = ? ORDER BY befragt_am', { id }) or {}
    local anyKnown = false
    for _, s in ipairs(r.statements) do
        s.aussage = DS.Decode(s.aussage)
        local b = DS.Decode(s.bekannt)
        s.known = b.known or {}
        s.bekannt = nil
        if next(s.known) then anyKnown = true end
    end
    r.phantom = anyKnown
    local waiting = 0
    for _, w in pairs(Witnesses) do if w.crime == id and not w.questioned then waiting = waiting + 1 end end
    r.zeugenWarten = waiting
    r.scentLeft = math.max(0, math.floor((Config.Ermittlung.K9.scentMinutes * 60 - (os.time() - r.zeit)) / 60))
    return r
end)

-- Phantombild: nur die Teile, an die sich mindestens ein Zeuge erinnert
lib.callback.register('ds_erm:phantom', function(src, id)
    if not Duty[src] then return nil end
    id = DS.Clean(id or '', 16)
    local r = MySQL.single.await('SELECT daten FROM ds_erm_tatorte WHERE id = ?', { id })
    if not r then return nil end
    local look = DS.Decode(r.daten).look or {}
    local known = {}
    for _, s in ipairs(MySQL.query.await('SELECT bekannt FROM ds_erm_aussagen WHERE tatort = ?', { id }) or {}) do
        for k, v in pairs(DS.Decode(s.bekannt).known or {}) do
            if known[k] == nil then known[k] = v end
        end
    end
    local out = { id = id, known = {}, fm = known.gender or nil, comps = {}, props = {} }
    local function put(ids, key)
        for _, cid in ipairs(ids) do
            local c = look.c and look.c[tostring(cid)]
            if c then out.comps[tostring(cid)] = c end
        end
        out.known[key] = true
    end
    if look.fm then
        if known.mask then put({ 1 }, 'mask') end
        if known.hair then put({ 2 }, 'hair'); out.hair = look.hair end
        if known.top then put({ 3, 8, 11 }, 'top') end
        if known.legs then put({ 4 }, 'legs') end
        if known.shoes then put({ 6 }, 'shoes') end
        if known.hat and look.p and look.p['0'] then out.props['0'] = look.p['0']; out.known.hat = true end
        if known.glasses and look.p and look.p['1'] then out.props['1'] = look.p['1']; out.known.glasses = true end
    end
    if known.gender then out.known.gender = true end
    return out
end)

AddEventHandler('playerDropped', function()
    local src = source
    for _, c in pairs(ErmCrimes) do if c.perpSrc == src then c.perpSrc = nil end end
end)
