-- Ausdrucke (Inventar-Dokumente), Schwarzes Brett, Statistik, Beamter am Boden

local inv = OXI

CreateThread(function()
    while not DS.Ready do Wait(200) end
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_dokumente` (
        `id` VARCHAR(16) NOT NULL, `typ` VARCHAR(40) NOT NULL, `titel` VARCHAR(150), `daten` LONGTEXT,
        `erstellt_von` VARCHAR(100), `erstellt_am` INT NOT NULL, PRIMARY KEY (`id`))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_aushang` (
        `id` INT NOT NULL AUTO_INCREMENT, `titel` VARCHAR(150) NOT NULL, `text` TEXT, `wichtig` TINYINT(1) DEFAULT 0,
        `autor` VARCHAR(100), `erstellt_am` INT NOT NULL, PRIMARY KEY (`id`))]])
    MySQL.update.await('DELETE FROM `ds_polizei_dokumente` WHERE `erstellt_am` < ?', { os.time() - Config.Documents.keepDays * 86400 })
end)

local base = DS.ExtraInit
function DS.ExtraInit(ctx)
    local e = base and base(ctx) or {}
    e.canPostBoard = DS.Can(ctx, 'postBoard')
    e.canViewStats = DS.Can(ctx, 'viewStats')
    return e
end

---------------------------------------------------------------------
-- AUSDRUCKE
---------------------------------------------------------------------
local function docId()
    local chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
    local s = 'D-'
    for _ = 1, 6 do local i = math.random(1, #chars) s = s .. chars:sub(i, i) end
    return s
end

local builders = {}

local fineAmounts = {}
for _, cat in ipairs(Config.Fines) do
    for _, item in ipairs(cat.items) do fineAmounts[item.label] = item.amount end
end

builders.bussgeld = function(id)
    local r = MySQL.single.await('SELECT * FROM ds_polizei_bussgelder WHERE id = ?', { id })
    if not r then return nil end
    -- "Tatbestand A, Tatbestand B – Ergänzung" wieder in Einzelposten zerlegen
    local grund, note = tostring(r.grund or ''), nil
    local cut = grund:find(' – ', 1, true)
    if cut then note, grund = grund:sub(cut + #' – '), grund:sub(1, cut - 1) end
    local posten = {}
    for label in (grund .. ', '):gmatch('(.-), ') do
        if label ~= '' then posten[#posten + 1] = { label, fineAmounts[label] } end
    end
    return {
        postenListe = posten, ergaenzung = note,
        typ = 'Bußgeldbescheid', nr = ('BG-%05d'):format(r.id), titel = 'Bußgeldbescheid',
        empfaenger = r.name, datum = r.erstellt_am, aussteller = r.erstellt_von,
        posten = r.grund, betrag = r.betrag, bezahlt = r.bezahlt == 1,
        hinweis = r.bezahlt == 1 and 'Der Betrag wurde bereits von Ihrem Konto eingezogen.'
            or 'Der Betrag wird automatisch von Ihrem Konto eingezogen, sobald es gedeckt ist.',
    }
end

builders.haftbefehl = function(id)
    local r = MySQL.single.await('SELECT * FROM ds_polizei_haftbefehle WHERE id = ?', { id })
    if not r then return nil end
    return {
        typ = 'Haftbefehl', nr = ('HB-%05d'):format(r.id), titel = 'Haftbefehl',
        empfaenger = r.name, datum = r.erstellt_am, aussteller = r.erstellt_von,
        text = r.grund, aktiv = r.aktiv == 1,
    }
end

builders.akte = function(id)
    local r = MySQL.single.await('SELECT * FROM ds_polizei_akten WHERE id = ?', { id })
    if not r then return nil end
    local personen = {}
    for _, p in ipairs(DS.Decode(r.personen)) do personen[#personen + 1] = p.name end
    return {
        typ = r.typ, nr = ('AK-%05d'):format(r.id), titel = r.titel,
        datum = r.erstellt_am, aussteller = r.erstellt_von, text = r.inhalt,
        personen = personen, beamte = DS.Decode(r.beamte), beweise = DS.Decode(r.beweise),
    }
end

--- Ausdruck erzeugen und einer Person ins Inventar legen (MDT-Ausdruck, Strafzettel vor Ort …)
function DS.GiveDocument(target, kind, refId, byName)
    local build = builders[kind]
    local doc = build and build(tonumber(refId))
    if not doc then return false, 'Vorgang nicht gefunden.' end
    if not inv:CanCarryItem(target, Config.Items.document, 1) then return false, 'Das Inventar ist voll.' end
    local id = docId()
    local now = os.time()
    doc.gedruckt = now
    doc.gedrucktVon = byName
    MySQL.insert.await('INSERT INTO ds_polizei_dokumente (id, typ, titel, daten, erstellt_von, erstellt_am) VALUES (?, ?, ?, ?, ?, ?)',
        { id, doc.typ, DS.Clean(doc.titel or '', 150), DS.Json(doc), byName, now })
    inv:AddItem(target, Config.Items.document, 1, {
        label = ('%s %s'):format(T(doc.typ), doc.nr),
        description = T(('%s%s\nAusgedruckt %s'):format(doc.empfaenger and ('Für: ' .. doc.empfaenger .. '\n') or '', doc.titel ~= doc.typ and doc.titel or '', os.date('%d.%m.%Y %H:%M', now))),
        docId = id,
    })
    return id
end

DS.Action('printDoc', function(ctx, data)
    local id, err = DS.GiveDocument(ctx.src, data.kind, data.id, ctx.name)
    if not id then return false, err == 'Das Inventar ist voll.' and 'Dein Inventar ist voll.' or err end
    return { id = id }
end)

-- Lesen darf jeder, der das Dokument im Inventar hat (auch Bürger)
lib.callback.register('ds_polizei:getDoc', function(src, id)
    id = DS.Clean(id or '', 16)
    local has = false
    for _, slot in ipairs(inv:Search(src, 'slots', Config.Items.document) or {}) do
        if slot.metadata and slot.metadata.docId == id then has = true break end
    end
    if not has then return nil end
    local r = MySQL.single.await('SELECT daten FROM ds_polizei_dokumente WHERE id = ?', { id })
    if not r then return { missing = true } end
    local doc = DS.Decode(r.daten)
    doc.id = id
    doc.authority, doc.address, doc.org, doc.logo = Config.Documents.authority, Config.Documents.address, Config.OrgName, Config.OrgLogo
    return doc
end)

---------------------------------------------------------------------
-- SCHWARZES BRETT
---------------------------------------------------------------------
DS.Action('boardList', function()
    return MySQL.query.await('SELECT * FROM ds_polizei_aushang ORDER BY wichtig DESC, id DESC LIMIT 40') or {}
end)

DS.Action('boardPost', { perm = 'postBoard', duty = false }, function(ctx, data)
    local titel = DS.Clean(data.titel or '', 150)
    if #titel < 3 then return false, 'Bitte einen Titel angeben.' end
    local id = MySQL.insert.await('INSERT INTO ds_polizei_aushang (titel, text, wichtig, autor, erstellt_am) VALUES (?, ?, ?, ?, ?)',
        { titel, DS.Clean(data.text or '', 4000), data.wichtig and 1 or 0, ctx.name, os.time() })
    DS.TriggerOnDuty('ds_polizei:mdtToast', 'Schwarzes Brett', (data.wichtig and 'Wichtige Dienstanweisung: ' or 'Neue Dienstanweisung: ') .. titel, data.wichtig and 'warning' or 'info')
    return { id = id }
end)

DS.Action('boardDelete', { perm = 'postBoard', duty = false }, function(ctx, data)
    MySQL.update.await('DELETE FROM ds_polizei_aushang WHERE id = ?', { tonumber(data.id) })
    return true
end)

---------------------------------------------------------------------
-- STATISTIK
---------------------------------------------------------------------
DS.Action('stats', { perm = 'viewStats' }, function()
    local now = os.time()
    local from = now - 7 * 86400
    local days, index = {}, {}
    for i = 6, 0, -1 do
        local ts = now - i * 86400
        local key = os.date('%Y-%m-%d', ts)
        days[#days + 1] = { key = key, label = os.date('%d.%m.', ts), calls = 0, fines = 0 }
        index[key] = days[#days]
    end
    local function bucket(ts) return index[os.date('%Y-%m-%d', ts)] end

    for _, r in ipairs(MySQL.query.await('SELECT erstellt_am FROM ds_polizei_einsatzlog WHERE erstellt_am > ?', { from }) or {}) do
        local d = bucket(r.erstellt_am)
        if d then d.calls = d.calls + 1 end
    end
    local open = 0
    for _, c in pairs(Calls or {}) do
        if c.status == 'offen' then open = open + 1 end
        local d = c.status == 'offen' and bucket(c.created)
        if d then d.calls = d.calls + 1 end
    end

    local fineSum, fineCount, fineOpen = 0, 0, 0
    for _, r in ipairs(MySQL.query.await('SELECT betrag, bezahlt, erstellt_am FROM ds_polizei_bussgelder WHERE erstellt_am > ?', { from }) or {}) do
        fineSum, fineCount = fineSum + r.betrag, fineCount + 1
        if r.bezahlt == 0 then fineOpen = fineOpen + r.betrag end
        local d = bucket(r.erstellt_am)
        if d then d.fines = d.fines + r.betrag end
    end

    local function count(q, p) return MySQL.scalar.await(q, p or {}) or 0 end
    return {
        days = days,
        openCalls = open,
        fineSum = fineSum, fineCount = fineCount, fineOpen = fineOpen,
        warrants = count('SELECT COUNT(*) FROM ds_polizei_haftbefehle WHERE aktiv = 1'),
        bolos = count('SELECT COUNT(*) FROM ds_polizei_fahndung WHERE aktiv = 1'),
        arrests = count("SELECT COUNT(*) FROM ds_polizei_akten WHERE typ = 'Festnahme' AND erstellt_am > ?", { from }),
        custody = count('SELECT COUNT(*) FROM ds_polizei_gewahrsam WHERE beginn > ?', { from }),
        evidence = count('SELECT COUNT(*) FROM ds_polizei_beweise WHERE gesichert_am > ?', { from }),
        records = count('SELECT COUNT(*) FROM ds_polizei_akten WHERE erstellt_am > ?', { from }),
        top = MySQL.query.await('SELECT name, SUM(minuten) AS minuten FROM ds_polizei_dienstzeiten WHERE start > ? GROUP BY identifier, name ORDER BY minuten DESC LIMIT 5', { from }) or {},
    }
end)

---------------------------------------------------------------------
-- BEAMTER AM BODEN
---------------------------------------------------------------------
local lastDown = {}
RegisterNetEvent('ds_polizei:officerDown', function(street)
    local src = source
    local unit = Units[src]
    if not Config.OfficerDown.enabled or not unit then return end
    if lastDown[src] and os.time() - lastDown[src] < Config.OfficerDown.cooldown then return end
    lastDown[src] = os.time()

    local c = GetEntityCoords(GetPlayerPed(src))
    local callId = DS.CreateCall({
        title = ('BEAMTER VERLETZT – %s'):format(unit.callsign),
        description = ('%s ist kampfunfähig und reagiert nicht mehr. Rettungsdienst nachfordern!'):format(unit.name),
        coords = c, street = DS.Clean(street or '', 120), priority = 1, origin = 'beamter_verletzt',
    })
    -- ab 5.1.1: Rettungsdienst (ds_krankenhaus) automatisch mitalarmieren
    if Config.Partner and Config.Partner.autoInjured and DS.PartnerRequest and DS.PartnerUp and DS.PartnerUp() then
        DS.PartnerRequest(Calls[callId], ('%s ist verletzt und reagiert nicht mehr (automatische Meldung).'):format(unit.callsign), 1, 'System')
    end
    unit.prevStatus = unit.status ~= 0 and unit.status or unit.prevStatus
    unit.status, unit.since = 0, os.time()
    TriggerClientEvent('ds_polizei:statusSet', src, 0)
    DS.TriggerOnDuty('ds_polizei:officerEmergency', unit.callsign, { x = c.x, y = c.y, z = c.z })
    DS.ChatSystem(('%s ist verletzt und reagiert nicht – Standort: %s'):format(unit.callsign, DS.Clean(street or 'unbekannt', 120)))
    DS.BroadcastDispatch()
end)

RegisterNetEvent('ds_polizei:officerUp', function()
    local src = source
    local unit = Units[src]
    if not unit or unit.status ~= 0 then return end
    unit.status, unit.since = unit.prevStatus or 6, os.time()
    TriggerClientEvent('ds_polizei:statusSet', src, unit.status)
    DS.BroadcastDispatch()
end)

AddEventHandler('playerDropped', function() lastDown[source] = nil end)
