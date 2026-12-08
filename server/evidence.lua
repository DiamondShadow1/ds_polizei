-- Spurensicherung: Patronenhülsen, Projektile, Blutspuren, Lacksplitter, Beweistüten, Labor, Asservatenkammer
-- (Fingerabdrücke, Schmauchspuren und Lacksplitter-Erzeugung: server/forensik.lua)

local World = {}          -- [id] = { id, type, coords, street, created, data }
local lastShot, lastBleed = {}, {}
local inv = exports.ox_inventory

local TYPE_LABEL = {
    casing = 'Patronenhülse', projectile = 'Projektil', blood = 'Blutspur',
    fingerprint = 'Fingerabdruck', paint = 'Lacksplitter', gsr = 'Schmauchspuren-Abrieb',
}
DS.EvidenceLabel = TYPE_LABEL
DS.LabBuilders = DS.LabBuilders or {}

local function genId()
    local chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
    while true do
        local s = 'B-'
        for _ = 1, 5 do
            local i = math.random(1, #chars)
            s = s .. chars:sub(i, i)
        end
        if not World[s] then return s end
    end
end

local function public(ev)
    local extra = ev.data.caliber and (' (' .. ev.data.caliber .. ')') or (ev.data.colorName and (' (' .. ev.data.colorName .. ')') or '')
    return { id = ev.id, type = ev.type, coords = ev.coords, rgb = ev.data.rgb, label = (TYPE_LABEL[ev.type] or 'Spur') .. extra }
end

local function addWorld(evType, coords, street, data)
    local id = genId()
    local ev = {
        id = id, type = evType, street = DS.Clean(street or '', 120), created = os.time(), data = data,
        coords = { x = coords.x, y = coords.y, z = coords.z },
    }
    World[id] = ev
    DS.TriggerOnDuty('ds_polizei:evidenceAdd', public(ev))
    return ev
end
DS.AddWorldEvidence = addWorld

--- Für andere Scripte (z. B. ds_einsaetze): Spur in die Welt legen, die Beamte mit der Taschenlampe finden und sichern.
--- evType: 'casing', 'projectile', 'blood', 'paint' … · data wie bei den eigenen Spuren (blood: dna/name/dob, casing: weapon/caliber/fingerprint, paint: rgb/colorName/plate/model)
local TRACE_OK = { casing = true, projectile = true, blood = true, paint = true }
exports('AddEvidence', function(evType, coords, street, data)
    if not TRACE_OK[evType] or (type(coords) ~= 'vector3' and type(coords) ~= 'table') then return nil end
    coords = vector3(tonumber(coords.x) or 0.0, tonumber(coords.y) or 0.0, tonumber(coords.z) or 0.0)
    local ev = addWorld(evType, coords, type(street) == 'string' and street or '', type(data) == 'table' and data or {})
    return ev and ev.id
end)

--- Neues Asservat direkt in eine Beweistüte packen (Fingerabdruck, Schmauchtest …) und registrieren.
--- needBag = true verbraucht eine leere Beweistüte. Gibt id oder nil, Fehlertext zurück.
function DS.StoreEvidenceBag(src, evType, street, coords, data, needBag)
    if needBag and (inv:Search(src, 'count', Config.Items.bagEmpty) or 0) < 1 then
        return nil, 'Du hast keine leere Beweistüte dabei.'
    end
    if not inv:CanCarryItem(src, Config.Items.bagFull, 1) then return nil, 'Dein Inventar ist voll.' end
    local id = genId()
    while MySQL.scalar.await('SELECT 1 FROM ds_polizei_beweise WHERE id = ?', { id }) do id = genId() end
    local now, officer = os.time(), DS.GetName(src)
    street = DS.Clean(street or '', 120)
    if needBag then inv:RemoveItem(src, Config.Items.bagEmpty, 1) end
    inv:AddItem(src, Config.Items.bagFull, 1, {
        label = T('Beweistüte – ' .. (TYPE_LABEL[evType] or 'Spur')),
        description = T(('Asservat %s\nFundort: %s\nGesichert: %s, %s'):format(id, street ~= '' and street or 'unbekannt', officer, os.date('%d.%m.%Y %H:%M', now))),
        evidence = id,
        evtype = evType,
    })
    MySQL.insert.await('INSERT INTO ds_polizei_beweise (id, typ, ort, coords, daten, status, gesichert_von, gesichert_am) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        { id, evType, street, ('%.1f, %.1f, %.1f'):format(coords.x, coords.y, coords.z), DS.Json(data), 'gesichert', officer, now })
    return id
end

function DS.SendEvidenceSnapshot(src)
    local list = {}
    for _, ev in pairs(World) do list[#list + 1] = public(ev) end
    TriggerClientEvent('ds_polizei:evidenceSnapshot', src, list)
end

-- Spuren verschwinden nach einiger Zeit
CreateThread(function()
    while true do
        Wait(60000)
        local limit = os.time() - Config.Evidence.lifetime * 60
        for id, ev in pairs(World) do
            if ev.created < limit then
                World[id] = nil
                DS.TriggerOnDuty('ds_polizei:evidenceRemove', id)
            end
        end
    end
end)

local function nearPlayer(src, coords, maxDist)
    local p = GetEntityCoords(GetPlayerPed(src))
    return #(p - vector3(coords.x, coords.y, coords.z)) <= maxDist
end

---------------------------------------------------------------------
-- Schüsse → Hülsen
---------------------------------------------------------------------
RegisterNetEvent('ds_polizei:shot', function(coords, street, weaponHash, impact, impactStreet)
    local src = source
    if type(coords) ~= 'vector3' and type(coords) ~= 'table' then return end
    coords = vector3(tonumber(coords.x) or 0.0, tonumber(coords.y) or 0.0, tonumber(coords.z) or 0.0)
    if not nearPlayer(src, coords, 12.0) then return end

    local now = GetGameTimer()
    if lastShot[src] and now - lastShot[src] < Config.Evidence.casings.interval then return end
    lastShot[src] = now

    -- Waffe aus ox_inventory lesen (Seriennummer / registriert auf)
    local weapon
    local ok, w = pcall(function() return inv:GetCurrentWeapon(src) end)
    if ok and type(w) == 'table' then weapon = w end

    local info = GetWeaponInfo(weapon and weapon.name or weaponHash)
    local meta = weapon and weapon.metadata or {}

    local ballistic = {
        weapon = info.name, weaponLabel = info.label, caliber = info.caliber,
        serial = meta.serial, registered = meta.registered,
        shooter = DS.GetIdentifier(src),
        -- "Waffen-Fingerabdruck" für den Ballistik-Abgleich: Seriennummer, sonst Schütze + Waffentyp
        fingerprint = meta.serial and ('S:' .. meta.serial) or ('U:' .. tostring(DS.GetIdentifier(src)) .. ':' .. info.name),
    }
    local skipPolice = Config.Evidence.casings.ignorePolice and Duty[src]
    if Config.Evidence.casings.enabled and not skipPolice and info.name ~= 'WEAPON_STUNGUN' then
        addWorld('casing', coords, street, ballistic)
    end
    -- Projektil am Einschlagpunkt
    if Config.Projectiles and Config.Projectiles.enabled and not skipPolice and info.name ~= 'WEAPON_STUNGUN' and (type(impact) == 'vector3' or type(impact) == 'table') then
        local ip = vector3(tonumber(impact.x) or 0.0, tonumber(impact.y) or 0.0, tonumber(impact.z) or 0.0)
        if ip ~= vector3(0.0, 0.0, 0.0) and #(ip - coords) <= Config.Projectiles.maxDistance then
            local d = {}
            for k, v in pairs(ballistic) do d[k] = v end
            d.deformation = ({ 'leicht gestaucht', 'pilzförmig aufgeweitet', 'stark deformiert', 'fragmentiert' })[math.random(1, 4)]
            addWorld('projectile', ip, type(impactStreet) == 'string' and impactStreet or street, d)
        end
    end
    if info.name ~= 'WEAPON_STUNGUN' then
        if DS.OnShotFired then DS.OnShotFired(src) end
        DS.ShotsFired(src, coords, street, info.label)
        if DS.CrimeFromShot then DS.CrimeFromShot(src, coords, street, info) end
    end
end)

---------------------------------------------------------------------
-- Verletzung → Blutspur
---------------------------------------------------------------------
RegisterNetEvent('ds_polizei:bleed', function(coords, street)
    local src = source
    if not Config.Evidence.blood.enabled then return end
    coords = vector3(tonumber(coords.x) or 0.0, tonumber(coords.y) or 0.0, tonumber(coords.z) or 0.0)
    if not nearPlayer(src, coords, 6.0) then return end
    local now = GetGameTimer()
    if lastBleed[src] and now - lastBleed[src] < Config.Evidence.blood.interval then return end
    lastBleed[src] = now

    local x = DS.GetPlayer(src)
    addWorld('blood', coords, street, {
        dna = x and x.identifier, name = DS.GetName(src), dob = x and x.get('dateofbirth') or nil,
    })
end)

AddEventHandler('playerDropped', function()
    lastShot[source], lastBleed[source] = nil, nil
end)

---------------------------------------------------------------------
-- Einsammeln in Beweistüte
---------------------------------------------------------------------
lib.callback.register('ds_polizei:collectEvidence', function(src, id)
    local ev = World[id]
    if not Duty[src] then return false, 'Du musst im Dienst sein.' end
    if not ev then return false, 'Diese Spur ist nicht mehr da.' end
    if not nearPlayer(src, ev.coords, Config.Evidence.pickupDistance + 2.0) then return false, 'Zu weit entfernt.' end
    if (inv:Search(src, 'count', Config.Items.bagEmpty) or 0) < 1 then
        return false, 'Du hast keine leere Beweistüte dabei.'
    end
    if not inv:CanCarryItem(src, Config.Items.bagFull, 1) then return false, 'Dein Inventar ist voll.' end

    World[id] = nil
    DS.TriggerOnDuty('ds_polizei:evidenceRemove', id)

    local now, officer = os.time(), DS.GetName(src)
    inv:RemoveItem(src, Config.Items.bagEmpty, 1)
    inv:AddItem(src, Config.Items.bagFull, 1, {
        label = T('Beweistüte – ' .. (TYPE_LABEL[ev.type] or 'Spur')),
        description = T(('Asservat %s\nFundort: %s\nGesichert: %s, %s'):format(id, ev.street ~= '' and ev.street or 'unbekannt', officer, os.date('%d.%m.%Y %H:%M', now))),
        evidence = id,
        evtype = ev.type,
    })

    MySQL.insert.await('INSERT INTO ds_polizei_beweise (id, typ, ort, coords, daten, status, gesichert_von, gesichert_am) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        { id, ev.type, ev.street, ('%.1f, %.1f, %.1f'):format(ev.coords.x, ev.coords.y, ev.coords.z), DS.Json(ev.data), 'gesichert', officer, now })
    return true, ('%s als Asservat %s gesichert.'):format(TYPE_LABEL[ev.type] or 'Spur', id)
end)

---------------------------------------------------------------------
-- Labor
---------------------------------------------------------------------
local function atLab(src)
    for _, l in ipairs(Config.Lab.locations) do
        if nearPlayer(src, l.coords, Config.Lab.radius + 3.0) then return true end
    end
    return false
end

-- Liegengebliebene Klemmbretter am Labor wegräumen (alte Versionen nutzten ein GTA-Szenario,
-- das sein Klemmbrett beim Beenden fallen ließ). Nur lose Objekte, nie ein gehaltenes.
local CLIPBOARD_MODELS = { [GetHashKey('p_amb_clipboard_01')] = true, [GetHashKey('prop_pencil_01')] = true }
local function cleanupLabProps()
    local removed = 0
    for _, obj in ipairs(GetAllObjects()) do
        if CLIPBOARD_MODELS[GetEntityModel(obj)] and GetEntityAttachedTo(obj) == 0 then
            local c = GetEntityCoords(obj)
            for _, l in ipairs(Config.Lab.locations) do
                if #(c - l.coords) < 25.0 then
                    DeleteEntity(obj)
                    removed = removed + 1
                    break
                end
            end
        end
    end
    if removed > 0 and Config.Debug then print(('[ds_polizei] Labor: %d lose Klemmbretter entfernt'):format(removed)) end
    return removed
end
DS.CleanupLabProps = cleanupLabProps

CreateThread(function()
    Wait(5000)
    while true do
        pcall(cleanupLabProps)
        Wait(120000)
    end
end)

lib.callback.register('ds_polizei:labOverview', function(src)
    if not Duty[src] or not atLab(src) then return nil end
    pcall(cleanupLabProps)
    local bags = {}
    for _, slot in ipairs(inv:Search(src, 'slots', Config.Items.bagFull) or {}) do
        if slot.metadata and slot.metadata.evidence then
            local row = MySQL.single.await('SELECT typ, ort, status, gesichert_von, gesichert_am FROM ds_polizei_beweise WHERE id = ?', { slot.metadata.evidence }) or {}
            bags[#bags + 1] = { slot = slot.slot, id = slot.metadata.evidence, label = slot.metadata.label or 'Beweistüte',
                typ = row.typ or slot.metadata.evtype, ort = row.ort, status = row.status, by = row.gesichert_von, at = row.gesichert_am }
        end
    end
    local lab = MySQL.query.await([[SELECT id, typ, ort, status, labor_start, labor_fertig, ergebnis FROM ds_polizei_beweise
        WHERE status IN ('labor', 'ausgewertet') ORDER BY labor_start DESC LIMIT 30]]) or {}
    for _, l in ipairs(lab) do
        local r = l.ergebnis and DS.Decode(l.ergebnis) or nil
        l.ergebnis = nil
        if r then l.title, l.match, l.res = r.title, r.match, r end
    end
    local org = { name = Config.OrgName, logo = Config.OrgLogo }
    return { bags = bags, lab = lab, now = os.time(), officer = DS.GetName(src), org = org, duration = Config.Lab.duration }
end)

lib.callback.register('ds_polizei:labSubmit', function(src, slotId)
    if not Duty[src] or not atLab(src) then return false, 'Nicht am Labor.' end
    local slot = inv:GetSlot(src, tonumber(slotId))
    if not slot or slot.name ~= Config.Items.bagFull or not slot.metadata or not slot.metadata.evidence then
        return false, 'Beweistüte nicht gefunden.'
    end
    local id = slot.metadata.evidence
    local row = MySQL.single.await('SELECT typ, status FROM ds_polizei_beweise WHERE id = ?', { id })
    if not row then return false, 'Asservat ist nicht registriert.' end
    if row.status == 'labor' then return false, 'Wird bereits ausgewertet.' end
    if row.status == 'ausgewertet' or row.status == 'abgeholt' then return false, 'Wurde bereits ausgewertet – Ergebnis steht im MDT.' end

    if not inv:RemoveItem(src, Config.Items.bagFull, 1, nil, slot.slot) then return false, 'Konnte Tüte nicht abgeben.' end
    local now = os.time()
    local minutes = Config.Lab.duration[row.typ] or 5
    MySQL.update.await("UPDATE ds_polizei_beweise SET status = 'labor', labor_start = ?, labor_fertig = ? WHERE id = ?",
        { now, now + minutes * 60, id })
    return true, ('Asservat %s an das Labor übergeben. Ergebnis in ca. %d Minuten im MDT.'):format(id, minutes)
end)

-- Gleiche Person bzw. gleiche Waffe ergibt immer dasselbe Profil (für die Darstellung im Gutachten)
local function hash(s)
    local h = 5381
    s = tostring(s or '')
    for i = 1, #s do h = (h * 33 + s:byte(i)) % 2147483647 end
    return h
end

local LOCI = { { 'D3S1358', 12, 19 }, { 'vWA', 13, 21 }, { 'FGA', 18, 27 }, { 'D8S1179', 8, 17 }, { 'D21S11', 27, 34 }, { 'D18S51', 11, 22 },
    { 'D5S818', 8, 14 }, { 'D13S317', 8, 15 }, { 'D7S820', 7, 14 }, { 'TH01', 5, 10 }, { 'TPOX', 6, 12 }, { 'CSF1PO', 8, 14 } }

local function strProfile(seed, partial)
    local h = hash(seed)
    local out = {}
    for _, l in ipairs(LOCI) do
        h = (h * 1103515245 + 12345) % 2147483648
        local a = l[2] + h % (l[3] - l[2] + 1)
        h = (h * 1103515245 + 12345) % 2147483648
        local b = l[2] + h % (l[3] - l[2] + 1)
        if a > b then a, b = b, a end
        local lost = partial and (h // 256) % 3 == 0
        out[#out + 1] = { l[1], lost and 0 or a, lost and 0 or b }
    end
    return out
end

local ANALYSTS = { 'Dr. Lena Hartmann', 'Dr. Jonas Weber', 'Mira Albrecht, Dipl.-Chem.', 'Dr. Samuel Okafor', 'Dr. Clara Vogt' }
DS.LabHash = hash

local function buildResult(row)
    local d = DS.Decode(row.daten)
    local base = {
        nr = ('KT-%s-%s'):format(os.date('%Y'), (tostring(row.id):gsub('^B%-', ''))),
        analyst = ANALYSTS[hash(row.id) % #ANALYSTS + 1],
        fertig = os.time(),
    }
    if DS.LabBuilders[row.typ] then return DS.LabBuilders[row.typ](row, d, base) end
    if row.typ == 'casing' or row.typ == 'projectile' then
        local proj = row.typ == 'projectile'
        local lines = {
            { 'Spurenart', proj and 'Projektil (Geschoss)' or 'Patronenhülse' },
            { 'Kaliber', d.caliber or 'unbekannt' },
            { 'Waffentyp (Ballistik)', d.weaponLabel or 'unbekannt' },
        }
        if proj then lines[#lines + 1] = { 'Zustand', 'Geschoss ' .. (d.deformation or 'deformiert') .. ', Felder- und Zügeleindrücke auswertbar' } end
        if d.serial then
            lines[#lines + 1] = { 'Seriennummer (Abgleich Waffenregister)', d.serial }
            lines[#lines + 1] = { 'Registriert auf', d.registered or 'kein Eintrag' }
        else
            lines[#lines + 1] = { 'Seriennummer', 'Kein Treffer – Waffe nicht registriert oder Nummer entfernt' }
        end
        base.title, base.lines, base.match = proj and 'Ballistisches Gutachten (Projektil)' or 'Ballistisches Gutachten', lines, d.serial ~= nil
        base.method = proj
            and 'Vergleichsmikroskopie der Felder- und Zügeleindrücke am Geschossmantel, Drallrichtung und -länge, Kaliberbestimmung, Abgleich mit dem Waffenregister'
            or 'Vergleichsmikroskopie der Hülsenboden- und Auswerferspuren, Kaliberbestimmung, Abgleich mit dem Waffenregister'
        base.seed = hash(d.fingerprint or row.id)   -- Riefenbild der Waffe
        base.caliber = d.caliber
        return base
    else
        local hit = d.name and math.random() <= Config.Lab.bloodMatchChance
        local lines = { { 'Spurenart', 'Blutspur' }, { 'DNA-Profil', hit and 'vollständig (12 von 12 Merkmalen)' or 'unvollständig / verunreinigt' } }
        if hit then
            lines[#lines + 1] = { 'Treffer DNA-Datenbank', d.name }
            if d.dob then lines[#lines + 1] = { 'Geburtsdatum', d.dob } end
        else
            lines[#lines + 1] = { 'Treffer DNA-Datenbank', 'Kein verwertbarer Treffer' }
        end
        base.title, base.lines, base.match, base.identifier = 'DNA-Gutachten', lines, hit, hit and d.dna or nil
        base.method = 'DNA-Extraktion, PCR-Amplifikation von 12 STR-Systemen, Kapillarelektrophorese, Abgleich mit der DNA-Analyse-Datei'
        base.profile = strProfile(hit and d.dna or row.id, not hit)
        return base
    end
end

-- Fertige Auswertungen abschließen
CreateThread(function()
    while true do
        Wait(20000)
        if DS.Ready then
            local due = MySQL.query.await("SELECT id, typ, daten FROM ds_polizei_beweise WHERE status = 'labor' AND labor_fertig <= ?", { os.time() }) or {}
            for _, row in ipairs(due) do
                local res = buildResult(row)
                MySQL.update.await("UPDATE ds_polizei_beweise SET status = 'ausgewertet', ergebnis = ? WHERE id = ?", { DS.Json(res), row.id })
                DS.TriggerOnDuty('ds_polizei:mdtToast', 'Labor', ('Ergebnis für Asservat %s liegt vor (%s).'):format(row.id, res.title), 'success')
            end
        end
    end
end)

lib.callback.register('ds_polizei:labRetrieve', function(src, id)
    if not Duty[src] or not atLab(src) then return false, 'Nicht am Labor.' end
    local row = MySQL.single.await("SELECT * FROM ds_polizei_beweise WHERE id = ? AND status = 'ausgewertet'", { id })
    if not row then return false, 'Keine fertige Auswertung.' end
    if not inv:CanCarryItem(src, Config.Items.bagFull, 1) then return false, 'Dein Inventar ist voll.' end
    local res = DS.Decode(row.ergebnis)
    local summary = {}
    for _, l in ipairs(res.lines or {}) do summary[#summary + 1] = l[1] .. ': ' .. l[2] end
    inv:AddItem(src, Config.Items.bagFull, 1, {
        label = T('Beweistüte – ' .. (TYPE_LABEL[row.typ] or 'Spur') .. ' (ausgewertet)'),
        description = T(('Asservat %s\n%s'):format(id, table.concat(summary, '\n'))),
        evidence = id, evtype = row.typ,
    })
    MySQL.update.await("UPDATE ds_polizei_beweise SET status = 'abgeholt' WHERE id = ?", { id })
    return true, ('Asservat %s abgeholt.'):format(id)
end)

---------------------------------------------------------------------
-- MDT: Beweismittel-App
---------------------------------------------------------------------
DS.Action('listEvidence', function(ctx, data)
    local q = DS.Clean(data.query or '', 40)
    if #q >= 2 then
        return MySQL.query.await('SELECT id, typ, ort, status, gesichert_von, gesichert_am, labor_fertig, akte FROM ds_polizei_beweise WHERE id LIKE ? OR ort LIKE ? OR gesichert_von LIKE ? ORDER BY gesichert_am DESC LIMIT 80',
            { '%' .. q .. '%', '%' .. q .. '%', '%' .. q .. '%' }) or {}
    end
    return MySQL.query.await('SELECT id, typ, ort, status, gesichert_von, gesichert_am, labor_fertig, akte FROM ds_polizei_beweise ORDER BY gesichert_am DESC LIMIT 80') or {}
end)

local ANALYZED = { ausgewertet = true, abgeholt = true }

local function parseCoords(s)
    local x, y, z = tostring(s or ''):match('([%-%d%.]+),%s*([%-%d%.]+),%s*([%-%d%.]+)')
    if not x then return nil end
    return tonumber(x), tonumber(y), tonumber(z)
end

local function likeEscape(s) return (s:gsub('[%%_\\]', '\\%0')) end

DS.Action('getEvidence', function(ctx, data)
    local row = MySQL.single.await('SELECT id, typ, ort, coords, daten, status, gesichert_von, gesichert_am, labor_start, labor_fertig, ergebnis, akte FROM ds_polizei_beweise WHERE id = ?',
        { DS.Clean(data.id or '', 16) })
    if not row then return false, 'Asservat nicht gefunden.' end
    local d = DS.Decode(row.daten)
    row.daten = nil
    row.ergebnis = row.ergebnis and DS.Decode(row.ergebnis) or nil
    row.now = os.time()
    -- Kaliber steht auf dem Hülsenboden und ist auch ohne Labor lesbar
    if row.typ == 'casing' or row.typ == 'projectile' then row.caliber = d.caliber end
    if row.typ == 'paint' then row.rgb, row.colorName = d.rgb, d.colorName end

    -- Ballistik-Abgleich: andere ausgewertete Hülsen/Projektile aus derselben Waffe
    if (row.typ == 'casing' or row.typ == 'projectile') and ANALYZED[row.status] and d.fingerprint then
        local pattern = '%"fingerprint":"' .. likeEscape(d.fingerprint) .. '"%'
        row.matches = MySQL.query.await([[SELECT id, typ, ort, gesichert_am, akte FROM ds_polizei_beweise
            WHERE typ IN ('casing', 'projectile') AND id <> ? AND status IN ('ausgewertet', 'abgeholt') AND daten LIKE ?
            ORDER BY gesichert_am DESC LIMIT 25]], { row.id, pattern }) or {}
    end
    return row
end)

-- Alle Spuren im Umkreis eines Asservats (für die 3D-Tatortansicht)
DS.Action('evidenceScene', function(ctx, data)
    local center = MySQL.single.await('SELECT id, coords, gesichert_am FROM ds_polizei_beweise WHERE id = ?', { DS.Clean(data.id or '', 16) })
    if not center then return false, 'Asservat nicht gefunden.' end
    local cx, cy, cz = parseCoords(center.coords)
    if not cx then return false, 'Für dieses Asservat sind keine Koordinaten gespeichert.' end

    local radius = 45.0
    local window = 6 * 3600  -- Spuren aus ±6 Stunden gehören zum selben Tatort
    local rows = MySQL.query.await('SELECT id, typ, coords, status, gesichert_von, gesichert_am FROM ds_polizei_beweise WHERE gesichert_am BETWEEN ? AND ?',
        { (center.gesichert_am or 0) - window, (center.gesichert_am or 0) + window }) or {}

    local items = {}
    for _, r in ipairs(rows) do
        local x, y, z = parseCoords(r.coords)
        if x and math.abs(x - cx) <= radius and math.abs(y - cy) <= radius then
            items[#items + 1] = { id = r.id, typ = r.typ, status = r.status, by = r.gesichert_von, at = r.gesichert_am, x = x - cx, y = y - cy, z = z - cz }
        end
    end
    table.sort(items, function(a, b) return (a.at or 0) < (b.at or 0) end)
    return { center = center.id, items = items }
end)

---------------------------------------------------------------------
-- Asservatenkammer
---------------------------------------------------------------------
CreateThread(function()
    if not Config.EvidenceLocker.enabled then return end
    while GetResourceState('ox_inventory') ~= 'started' do Wait(500) end
    local groups = {}
    for job in pairs(Config.Jobs) do groups[job] = Config.EvidenceLocker.minGrade end
    inv:RegisterStash('ds_polizei_asservate', 'Asservatenkammer', Config.EvidenceLocker.slots, Config.EvidenceLocker.weight, false, groups)
end)
