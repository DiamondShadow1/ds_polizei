-- Kern: Datenbank, gemeinsamer Zustand, Rechte, MDT-Aktionsregister
DS = DS or {}
if not Locale then
    -- shared/locale.lua wurde nicht geladen (meist: neue Version eingespielt, aber kein "refresh" in der Server-Konsole)
    print('^1[ds_polizei] shared/locale.lua wurde nicht geladen. In der Server-Konsole "refresh" und danach "ensure ds_polizei" eingeben (oder Server neu starten). Bis dahin laufen alle Texte auf Deutsch.^0')
    Locale = { lang = 'de', dicts = {}, memo = {}, Languages = { { code = 'de', label = 'Deutsch' } } }
    function Locale.Load(l) Locale.dicts[l] = Locale.dicts[l] or { exact = {}, patterns = {}, raw = {} } return Locale.dicts[l] end
    function Locale.Translate(s) return s end
    function Locale.Set() end
    function Locale.SetPlayer() end
    T = T or function(s, ...) if select('#', ...) > 0 then return s:format(...) end return s end
end

Duty        = {}   -- [src] = { identifier, name, start, logId }
Units       = {}   -- [src] = { src, identifier, name, callsign, grade, gradeLabel, status, call }
Dispatchers = {}   -- [src] = true, solange am Leitstellen-PC

local tables = {
    [[CREATE TABLE IF NOT EXISTS `ds_polizei_beamte` (`identifier` VARCHAR(64) NOT NULL, `callsign` VARCHAR(16) DEFAULT NULL, PRIMARY KEY (`identifier`))]],
    [[CREATE TABLE IF NOT EXISTS `ds_polizei_dienstzeiten` (`id` INT NOT NULL AUTO_INCREMENT, `identifier` VARCHAR(64) NOT NULL, `name` VARCHAR(100) NOT NULL, `start` INT NOT NULL, `ende` INT DEFAULT NULL, `minuten` INT DEFAULT 0, `gehalt` INT DEFAULT 0, PRIMARY KEY (`id`), KEY `identifier` (`identifier`))]],
    [[CREATE TABLE IF NOT EXISTS `ds_polizei_personen` (`identifier` VARCHAR(64) NOT NULL, `notizen` TEXT, `foto` VARCHAR(255) DEFAULT NULL, `gefaehrlich` TINYINT(1) DEFAULT 0, PRIMARY KEY (`identifier`))]],
    [[CREATE TABLE IF NOT EXISTS `ds_polizei_fahrzeuge` (`plate` VARCHAR(12) NOT NULL, `notizen` TEXT, `gestohlen` TINYINT(1) DEFAULT 0, PRIMARY KEY (`plate`))]],
    [[CREATE TABLE IF NOT EXISTS `ds_polizei_akten` (`id` INT NOT NULL AUTO_INCREMENT, `titel` VARCHAR(150) NOT NULL, `typ` VARCHAR(40) NOT NULL, `inhalt` MEDIUMTEXT, `personen` LONGTEXT, `beamte` LONGTEXT, `beweise` LONGTEXT, `erstellt_von` VARCHAR(100), `erstellt_am` INT NOT NULL, `geaendert_am` INT NOT NULL, PRIMARY KEY (`id`))]],
    [[CREATE TABLE IF NOT EXISTS `ds_polizei_haftbefehle` (`id` INT NOT NULL AUTO_INCREMENT, `identifier` VARCHAR(64) NOT NULL, `name` VARCHAR(100) NOT NULL, `grund` TEXT, `aktiv` TINYINT(1) DEFAULT 1, `erstellt_von` VARCHAR(100), `erstellt_am` INT NOT NULL, PRIMARY KEY (`id`), KEY `identifier` (`identifier`))]],
    [[CREATE TABLE IF NOT EXISTS `ds_polizei_fahndung` (`id` INT NOT NULL AUTO_INCREMENT, `typ` VARCHAR(16) NOT NULL, `bezug` VARCHAR(100) NOT NULL, `beschreibung` TEXT, `aktiv` TINYINT(1) DEFAULT 1, `erstellt_von` VARCHAR(100), `erstellt_am` INT NOT NULL, PRIMARY KEY (`id`))]],
    [[CREATE TABLE IF NOT EXISTS `ds_polizei_bussgelder` (`id` INT NOT NULL AUTO_INCREMENT, `identifier` VARCHAR(64) NOT NULL, `name` VARCHAR(100) NOT NULL, `betrag` INT NOT NULL, `grund` TEXT, `bezahlt` TINYINT(1) DEFAULT 0, `erstellt_von` VARCHAR(100), `erstellt_am` INT NOT NULL, PRIMARY KEY (`id`), KEY `identifier` (`identifier`))]],
    [[CREATE TABLE IF NOT EXISTS `ds_polizei_beweise` (`id` VARCHAR(16) NOT NULL, `typ` VARCHAR(16) NOT NULL, `ort` VARCHAR(120), `coords` VARCHAR(80), `daten` LONGTEXT, `status` VARCHAR(16) NOT NULL DEFAULT 'gesichert', `gesichert_von` VARCHAR(100), `gesichert_am` INT, `labor_start` INT DEFAULT NULL, `labor_fertig` INT DEFAULT NULL, `ergebnis` LONGTEXT, `akte` INT DEFAULT NULL, PRIMARY KEY (`id`))]],
    [[CREATE TABLE IF NOT EXISTS `ds_polizei_einsatzlog` (`id` INT NOT NULL AUTO_INCREMENT, `einsatz` INT NOT NULL, `titel` VARCHAR(150), `ort` VARCHAR(120), `daten` LONGTEXT, `erstellt_am` INT NOT NULL, `beendet_am` INT, PRIMARY KEY (`id`))]],
}

DS.Ready = false
CreateThread(function()
    for _, q in ipairs(tables) do MySQL.query.await(q) end
    -- Offene Schichten nach einem Absturz sauber abschließen (ohne Gehalt)
    MySQL.update.await('UPDATE `ds_polizei_dienstzeiten` SET `ende` = `start`, `minuten` = 0 WHERE `ende` IS NULL')
    DS.Ready = true
    print('^2[ds_polizei]^0 Gestartet – MDT, Leitstelle, Spurensicherung bereit.')
end)

---------------------------------------------------------------------
-- Hilfsfunktionen
---------------------------------------------------------------------
function DS.Json(v) return json.encode(v or {}) end
function DS.Decode(s)
    if type(s) ~= 'string' or s == '' then return {} end
    local ok, v = pcall(json.decode, s)
    return ok and v or {}
end

function DS.Clean(s, max)
    if type(s) ~= 'string' then return '' end
    s = s:gsub('[%c]', function(c) return (c == '\n' or c == '\t') and c or '' end)
    return s:sub(1, max or 255)
end

function DS.IsOnDuty(src) return Duty[src] ~= nil end

function DS.Context(src)
    local isPol, job, grade, gradeLabel = DS.GetPoliceJob(src)
    if not isPol then return nil end
    return {
        src = src,
        identifier = DS.GetIdentifier(src),
        name = DS.GetName(src),
        job = job, grade = grade, gradeLabel = gradeLabel,
        onDuty = Duty[src] ~= nil,
        dispatcher = Dispatchers[src] == true,
    }
end

function DS.Can(ctx, perm)
    if not ctx then return false end
    local min = Config.Permissions[perm]
    return min == nil or ctx.grade >= min
end

function DS.CanDispatch(ctx)
    return ctx and (ctx.dispatcher or DS.Can(ctx, 'dispatchAnywhere'))
end

-- Alle Polizisten im Dienst
function DS.ForEachOnDuty(fn)
    for src in pairs(Duty) do fn(src) end
end

function DS.TriggerOnDuty(event, ...)
    for src in pairs(Duty) do TriggerClientEvent(event, src, ...) end
end

---------------------------------------------------------------------
-- MDT-Aktionsregister: jede NUI-Aktion läuft über genau einen Callback
---------------------------------------------------------------------
local Actions = {}

--- opts.duty (Standard true), opts.perm, opts.dispatch
function DS.Action(name, opts, fn)
    if type(opts) == 'function' then fn, opts = opts, {} end
    Actions[name] = { fn = fn, opts = opts }
end

lib.callback.register('ds_polizei:action', function(src, name, data)
    local action = Actions[name]
    if not action then return { ok = false, error = 'Unbekannte Aktion' } end

    local ctx = DS.Context(src)
    if not ctx then return { ok = false, error = 'Kein Zugriff – nur für Polizeibeamte.' } end
    local needDuty = action.opts.duty
    if needDuty == nil then needDuty = Config.MDT.requireDuty end
    if needDuty and not ctx.onDuty then return { ok = false, error = 'Du bist nicht im Dienst.' } end
    if action.opts.perm and not DS.Can(ctx, action.opts.perm) then
        return { ok = false, error = 'Dein Rang reicht dafür nicht aus.' }
    end
    if action.opts.dispatch and not DS.CanDispatch(ctx) then
        return { ok = false, error = 'Nur über den Leitstellen-Arbeitsplatz möglich.' }
    end

    local ok, result, err = pcall(action.fn, ctx, type(data) == 'table' and data or {})
    if not ok then
        print(('^1[ds_polizei] Fehler in Aktion %s: %s^0'):format(name, result))
        return { ok = false, error = 'Interner Fehler – siehe Server-Konsole.' }
    end
    if result == false then return { ok = false, error = err or 'Fehlgeschlagen' } end
    return { ok = true, data = result }
end)

-- Startdaten für das MDT
DS.Action('init', { duty = false }, function(ctx)
    local fms = {}
    for k, v in pairs(Config.FMS) do fms[tostring(k)] = v end
    local unit = Units[ctx.src]
    return {
        me = {
            src = ctx.src, identifier = ctx.identifier, name = ctx.name, grade = ctx.grade, gradeLabel = ctx.gradeLabel,
            onDuty = ctx.onDuty, dispatcher = ctx.dispatcher, canDispatch = DS.CanDispatch(ctx),
            callsign = unit and unit.callsign or DS.GetCallsign(ctx.identifier),
            status = unit and unit.status or 6,
            canDelete = DS.Can(ctx, 'deleteRecords'),
            canViewAllDuty = DS.Can(ctx, 'viewAllDuty'),
        },
        partner = (Config.Partner and Config.Partner.enabled ~= false and GetResourceState(Config.Partner.resource or '') == 'started') and { label = Config.Partner.label, short = Config.Partner.short } or nil,
        org = { name = Config.OrgName, short = Config.OrgShort, logo = Config.OrgLogo, wallpaper = Config.MDT.wallpaper, emergency = Config.Dispatch.emergencyCommand },
        fms = fms,
        fines = DS.FineCatalog and DS.FineCatalog() or Config.Fines,
        recordTypes = Config.RecordTypes,
        map = { image = Config.LiveMap.image, bounds = Config.LiveMap.bounds, tiles = Config.LiveMap.tiles },
        dutyStart = Duty[ctx.src] and Duty[ctx.src].start or nil,
        extra = DS.ExtraInit and DS.ExtraInit(ctx) or {},
        serverTime = os.time(),
    }
end)

-- Rufnamen
local callsignCache = {}
function DS.GetCallsign(identifier)
    if callsignCache[identifier] ~= nil then return callsignCache[identifier] or nil end
    local cs = MySQL.scalar.await('SELECT `callsign` FROM `ds_polizei_beamte` WHERE `identifier` = ?', { identifier })
    callsignCache[identifier] = cs or false
    return cs
end

DS.Action('setCallsign', { duty = false }, function(ctx, data)
    local cs = DS.Clean(data.callsign or '', 16):upper():gsub('[^%w%-/ ]', '')
    if #cs < 2 then return false, 'Rufname zu kurz.' end
    MySQL.insert.await('INSERT INTO `ds_polizei_beamte` (`identifier`, `callsign`) VALUES (?, ?) ON DUPLICATE KEY UPDATE `callsign` = VALUES(`callsign`)',
        { ctx.identifier, cs })
    callsignCache[ctx.identifier] = cs
    if Units[ctx.src] then
        Units[ctx.src].callsign = cs
        DS.BroadcastDispatch()
    end
    return { callsign = cs }
end)

-- MDT geöffnet/geschlossen (für Leitstellen-Modus)
RegisterNetEvent('ds_polizei:mdtState', function(open, consoleIndex)
    local src = source
    if open and consoleIndex then
        local console = Config.Dispatch.consoles[tonumber(consoleIndex) or 0]
        local ped = GetPlayerPed(src)
        if console and DS.Context(src) and #(GetEntityCoords(ped) - console.coords) < Config.Dispatch.consoleRadius + 3.0 then
            if not Dispatchers[src] then Dispatchers[src] = true if DS.PhoneDispatcher then DS.PhoneDispatcher(src) end end
            return
        end
    end
    if Dispatchers[src] then Dispatchers[src] = nil if DS.PhoneDispatcher then DS.PhoneDispatcher(src) end end
end)

AddEventHandler('playerDropped', function()
    local src = source
    Dispatchers[src] = nil
end)

-- Koordinaten-Hilfe für Admins
lib.addCommand('pol_coords', { help = 'Aktuelle Position kopieren (ds_polizei)', restricted = 'group.admin' }, function(src)
    TriggerClientEvent('ds_polizei:copyCoords', src)
end)
