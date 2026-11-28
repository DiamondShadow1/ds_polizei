-- Dateiablage: Ordner (auf dem Desktop) mit Lese- und Schreibrechten nach Dienstgrad, Textdokumente
-- Schreibgeschützt = Rang des Beamten liegt unter write_grade des Ordners

local FC = Config.Files

local function seedText()
    local fms = {}
    for i = 0, 9 do
        local f = Config.FMS[i]
        if f then fms[#fms + 1] = ('Status %d – %s'):format(i, f.label) end
    end
    return {
        ['Dienstvorschriften'] = {
            { 'DV 1 – Grundsätze des Dienstes', [[Dienstvorschrift 1 – Grundsätze des Dienstes

1. Jeder Beamte handelt rechtmäßig, verhältnismäßig und respektvoll – gegenüber Bürgern wie Kollegen.
2. Vor Dienstbeginn wird an der Stempeluhr eingestempelt, Funkgerät und Bodycam sind einzuschalten.
3. Ein Einsatz wird über Funk mit Status 3 übernommen und am Ort mit Status 4 bestätigt.
4. Zwangsmaßnahmen (Festnahme, Durchsuchung, Gewahrsam) werden immer in einer Akte dokumentiert.
5. Beweismittel werden in Beweistüten gesichert und unverzüglich im Labor oder in der Asservatenkammer abgegeben.
6. Dienstwaffen und Ausrüstung verlassen die Wache nur im Dienst.

Verstöße werden von der Behördenleitung disziplinarisch verfolgt.]] },
            { 'DV 2 – Funkdisziplin', [[Dienstvorschrift 2 – Funkdisziplin

– Erst denken, dann drücken. Funksprüche kurz und klar halten.
– Rufname des Gerufenen zuerst, dann der eigene: „Leitstelle von ADAM-12, kommen.“
– Status über die FMS-Tasten des Funkgeräts setzen, nicht über Sprache.
– Status 0 (Notruf) nur bei Gefahr für Leib und Leben.
– Auf dem Kanal „BOS Gemeinsam“ nur Lagen, die andere Behörden betreffen.]] },
            { 'DV 3 – Festnahme und Gewahrsam', [[Dienstvorschrift 3 – Festnahme und Gewahrsam

1. Grund der Festnahme nennen und über die Rechte belehren (Schweigen, Anwalt).
2. Durchsuchung durch einen gleichgeschlechtlichen Beamten, wenn möglich.
3. Sichergestellte Gegenstände im Festnahmebericht auflisten.
4. Einlieferung im Gewahrsamsbuch des MDT mit Zelle und Frist eintragen.
5. Die Person ist spätestens mit Ablauf der Frist zu entlassen oder einem Richter vorzuführen.]] },
        },
        ['Funkcodes'] = {
            { 'FMS-Status', 'Funkmeldesystem – Status über die Tasten 0–9 des Funkgeräts\n\n' .. table.concat(fms, '\n') },
            { 'Sprechfunk-Kürzel', [[Gebräuchliche Kürzel im Sprechfunk

Code 1 – ohne Sonderrechte anfahren
Code 2 – zügig, Sonderrechte nach Bedarf
Code 3 – mit Blaulicht und Martinshorn
Code 4 – Lage unter Kontrolle, keine weitere Unterstützung
Code 6 – Einheit verlässt das Fahrzeug / ist vor Ort beschäftigt
Code 99 – Beamter in Not, alle verfügbaren Einheiten

10-4 – verstanden
10-20 – Standort
10-38 – Verkehrskontrolle
10-80 – Verfolgungsfahrt]] },
        },
        ['Vorlagen'] = {
            { 'Vorlage Einsatzbericht', 'Einsatzanlass:\n\nEintreffen vor Ort (Uhrzeit):\n\nLage bei Eintreffen:\n\nGetroffene Maßnahmen:\n\nErgebnis / Verbleib:\n' },
            { 'Vorlage Festnahmebericht', 'Festnahmegrund:\n\nOrt und Uhrzeit der Festnahme:\n\nBelehrung erfolgt (Uhrzeit, durch):\n\nDurchsuchung / sichergestellte Gegenstände:\n\nVerbleib der Person:\n' },
        },
        ['Ablage'] = {
            { 'Lies mich', 'Willkommen in der Dateiablage des ' .. Config.OrgName .. '.\n\nIn diesen Ordner darf jeder Beamte Dokumente legen und bearbeiten – zum Beispiel Übergaben an die nächste Schicht.\nOrdner mit Schloss sind schreibgeschützt: Du kannst sie lesen, aber nur die Führung kann sie ändern.' },
        },
        ['Führungsebene'] = {
            { 'Dienstplan', 'Dienstplan der Woche\n\nMontag:\nDienstag:\nMittwoch:\nDonnerstag:\nFreitag:\nSamstag:\nSonntag:\n' },
        },
    }
end

CreateThread(function()
    while not DS.Ready do Wait(200) end
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_ordner` (
        `id` INT NOT NULL AUTO_INCREMENT, `name` VARCHAR(60) NOT NULL, `icon` VARCHAR(40), `color` VARCHAR(10),
        `read_grade` INT NOT NULL DEFAULT 0, `write_grade` INT NOT NULL DEFAULT 0, `sort` INT NOT NULL DEFAULT 0,
        `erstellt_von` VARCHAR(100), `erstellt_am` INT, PRIMARY KEY (`id`))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `ds_polizei_dateien` (
        `id` INT NOT NULL AUTO_INCREMENT, `ordner` INT NOT NULL, `name` VARCHAR(80) NOT NULL, `inhalt` MEDIUMTEXT,
        `erstellt_von` VARCHAR(100), `erstellt_am` INT, `geaendert_von` VARCHAR(100), `geaendert_am` INT,
        PRIMARY KEY (`id`), KEY `ordner` (`ordner`))]])
    if (MySQL.scalar.await('SELECT COUNT(*) FROM ds_polizei_ordner') or 0) == 0 then
        local seeds, now = seedText(), os.time()
        for i, f in ipairs(FC.defaultFolders or {}) do
            local id = MySQL.insert.await('INSERT INTO ds_polizei_ordner (name, icon, color, read_grade, write_grade, sort, erstellt_von, erstellt_am) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
                { f.name, f.icon, f.color, f.readGrade or 0, f.writeGrade or 0, i, 'System', now })
            for _, doc in ipairs(seeds[f.name] or {}) do
                MySQL.insert.await('INSERT INTO ds_polizei_dateien (ordner, name, inhalt, erstellt_von, erstellt_am, geaendert_von, geaendert_am) VALUES (?, ?, ?, ?, ?, ?, ?)',
                    { id, doc[1], doc[2], 'System', now, 'System', now })
            end
        end
        print('^2[ds_polizei]^0 Dateiablage mit Standardordnern angelegt.')
    end
end)

local function folder(id)
    return MySQL.single.await('SELECT * FROM ds_polizei_ordner WHERE id = ?', { tonumber(id) })
end

local function canRead(ctx, f) return f and ctx.grade >= (f.read_grade or 0) end
local function canWrite(ctx, f) return f and ctx.grade >= (f.write_grade or 0) and canRead(ctx, f) end

local function folderDto(ctx, f, count)
    return { id = f.id, name = f.name, icon = f.icon, color = f.color, readGrade = f.read_grade, writeGrade = f.write_grade,
        canWrite = canWrite(ctx, f), count = count }
end

local function grades(job)
    return MySQL.query.await('SELECT grade, label FROM job_grades WHERE job_name = ? ORDER BY grade', { job }) or {}
end

DS.Action('filesTree', { duty = false }, function(ctx)
    local rows = MySQL.query.await([[SELECT o.*, (SELECT COUNT(*) FROM ds_polizei_dateien d WHERE d.ordner = o.id) AS anzahl
        FROM ds_polizei_ordner o WHERE o.read_grade <= ? ORDER BY o.sort, o.name]], { ctx.grade }) or {}
    local out = {}
    for _, f in ipairs(rows) do out[#out + 1] = folderDto(ctx, f, f.anzahl) end
    return { folders = out, canManage = DS.Can(ctx, 'manageFiles'), grades = grades(ctx.job), myGrade = ctx.grade }
end)

DS.Action('filesList', { duty = false }, function(ctx, data)
    local f = folder(data.folder)
    if not canRead(ctx, f) then return false, 'Ordner nicht gefunden.' end
    local files = MySQL.query.await('SELECT id, name, erstellt_von, erstellt_am, geaendert_von, geaendert_am, CHAR_LENGTH(inhalt) AS groesse FROM ds_polizei_dateien WHERE ordner = ? ORDER BY name', { f.id }) or {}
    return { folder = folderDto(ctx, f, #files), files = files }
end)

DS.Action('fileGet', { duty = false }, function(ctx, data)
    local d = MySQL.single.await('SELECT * FROM ds_polizei_dateien WHERE id = ?', { tonumber(data.id) })
    if not d then return false, 'Datei nicht gefunden.' end
    local f = folder(d.ordner)
    if not canRead(ctx, f) then return false, 'Datei nicht gefunden.' end
    d.folder = folderDto(ctx, f)
    return d
end)

DS.Action('fileSave', { duty = false }, function(ctx, data)
    local name = DS.Clean(data.name or '', 80):gsub('^%s+', ''):gsub('%s+$', '')
    if #name < 1 then return false, 'Bitte einen Dateinamen angeben.' end
    local inhalt = DS.Clean(data.inhalt or '', FC.maxFileSize)
    local now = os.time()
    if data.id then
        local d = MySQL.single.await('SELECT id, ordner FROM ds_polizei_dateien WHERE id = ?', { tonumber(data.id) })
        if not d then return false, 'Datei nicht gefunden.' end
        local f = folder(d.ordner)
        if not canWrite(ctx, f) then return false, ('Der Ordner „%s“ ist schreibgeschützt.'):format(f and f.name or '?') end
        MySQL.update.await('UPDATE ds_polizei_dateien SET name = ?, inhalt = ?, geaendert_von = ?, geaendert_am = ? WHERE id = ?', { name, inhalt, ctx.name, now, d.id })
        return { id = d.id }
    end
    local f = folder(data.folder)
    if not canWrite(ctx, f) then return false, ('Der Ordner „%s“ ist schreibgeschützt.'):format(f and f.name or '?') end
    local id = MySQL.insert.await('INSERT INTO ds_polizei_dateien (ordner, name, inhalt, erstellt_von, erstellt_am, geaendert_von, geaendert_am) VALUES (?, ?, ?, ?, ?, ?, ?)',
        { f.id, name, inhalt, ctx.name, now, ctx.name, now })
    return { id = id }
end)

DS.Action('fileDelete', { duty = false }, function(ctx, data)
    local d = MySQL.single.await('SELECT id, ordner FROM ds_polizei_dateien WHERE id = ?', { tonumber(data.id) })
    if not d then return false, 'Datei nicht gefunden.' end
    local f = folder(d.ordner)
    if not canWrite(ctx, f) then return false, 'Der Ordner ist schreibgeschützt.' end
    MySQL.update.await('DELETE FROM ds_polizei_dateien WHERE id = ?', { d.id })
    return true
end)

-- Ordner verwalten (Führung)
DS.Action('folderSave', { duty = false, perm = 'manageFiles' }, function(ctx, data)
    local name = DS.Clean(data.name or '', 60):gsub('^%s+', ''):gsub('%s+$', '')
    if #name < 2 then return false, 'Ordnername zu kurz.' end
    local color = tostring(data.color or ''):match('^#%x%x%x%x%x%x$') or '#5c6b7f'
    local icon = tostring(data.icon or ''):match('^fa%-[%w%- ]+$') or 'fa-solid fa-folder'
    local readGrade = math.max(0, math.floor(tonumber(data.readGrade) or 0))
    local writeGrade = math.max(0, math.floor(tonumber(data.writeGrade) or 0))
    if readGrade > ctx.grade then return false, 'Du kannst einen Ordner nicht über deinem eigenen Rang verstecken.' end
    if data.id then
        if not canRead(ctx, folder(data.id)) then return false, 'Ordner nicht gefunden.' end
        MySQL.update.await('UPDATE ds_polizei_ordner SET name = ?, icon = ?, color = ?, read_grade = ?, write_grade = ? WHERE id = ?',
            { name, icon, color, readGrade, writeGrade, tonumber(data.id) })
        return { id = tonumber(data.id) }
    end
    local sort = (MySQL.scalar.await('SELECT COALESCE(MAX(sort), 0) FROM ds_polizei_ordner') or 0) + 1
    local id = MySQL.insert.await('INSERT INTO ds_polizei_ordner (name, icon, color, read_grade, write_grade, sort, erstellt_von, erstellt_am) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        { name, icon, color, readGrade, writeGrade, sort, ctx.name, os.time() })
    return { id = id }
end)

DS.Action('folderDelete', { duty = false, perm = 'manageFiles' }, function(ctx, data)
    local f = folder(data.id)
    if not canRead(ctx, f) then return false, 'Ordner nicht gefunden.' end
    MySQL.update.await('DELETE FROM ds_polizei_dateien WHERE ordner = ?', { f.id })
    MySQL.update.await('DELETE FROM ds_polizei_ordner WHERE id = ?', { f.id })
    return true
end)

-- Zusätzliche Startdaten für das MDT
local baseInit = DS.ExtraInit
function DS.ExtraInit(ctx)
    local e = baseInit and baseInit(ctx) or {}
    e.canManageFiles = DS.Can(ctx, 'manageFiles')
    return e
end
