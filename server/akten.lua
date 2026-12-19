-- Aktenaustausch mit DOJ und Krankenhaus (über die Resource ds_akten)
-- Liefert Ermittlungsakten, Personendossiers und Laborgutachten (DNA/Ballistik) als Momentaufnahme.

local AK = Config.Akten or {}
local function names(list)
    local t = {}
    for _, p in ipairs(list or {}) do t[#t + 1] = type(p) == 'table' and (p.name or p.identifier) or tostring(p) end
    return table.concat(t, ', ')
end
local function d(ts) return ts and os.date('%d.%m.%Y %H:%M', ts) or '–' end
local function fullName(u) return (((u.firstname or '') .. ' ' .. (u.lastname or '')):gsub('^%s+', ''):gsub('%s+$', '')) end

exports('AktenPerson', function(src)
    local ctx = DS.Context(src)
    if not ctx then return nil end
    if AK.requireDuty and not ctx.onDuty then return nil end
    return { name = ctx.name, rank = ctx.gradeLabel or 'Polizei', identifier = ctx.identifier,
        send = DS.Can(ctx, 'aktenSenden'), answer = DS.Can(ctx, 'aktenSenden') }
end)

---------------------------------------------------------------------
-- Liste
---------------------------------------------------------------------
exports('AktenListe', function(src, q, forOrg)
    q = tostring(q or '')
    local like = '%' .. q:gsub('[%%_]', '') .. '%'
    local has = #q >= 2
    local out = {}
    for _, r in ipairs(MySQL.query.await(('SELECT id, titel, typ, personen, erstellt_von, erstellt_am FROM ds_polizei_akten %s ORDER BY id DESC LIMIT 40')
        :format(has and 'WHERE titel LIKE ? OR personen LIKE ? OR typ LIKE ?' or ''), has and { like, like, like } or {}) or {}) do
        out[#out + 1] = { typ = 'akte', typLabel = r.typ or 'Akte', id = r.id, ref = ('PA-%05d'):format(r.id), titel = r.titel, person = names(DS.Decode(r.personen)),
            datum = r.erstellt_am, autor = r.erstellt_von }
    end
    if has then
        for _, u in ipairs(MySQL.query.await("SELECT identifier, firstname, lastname, dateofbirth FROM users WHERE CONCAT(firstname, ' ', lastname) LIKE ? ORDER BY lastname LIMIT 10", { like }) or {}) do
            out[#out + 1] = { typ = 'person', typLabel = 'Personenakte', id = u.identifier, ref = u.dateofbirth, titel = ('Personenakte %s'):format(fullName(u)), person = fullName(u), datum = os.time() }
        end
    end
    for _, r in ipairs(MySQL.query.await(("SELECT id, typ, ergebnis, gesichert_von, labor_fertig FROM ds_polizei_beweise WHERE status = 'ausgewertet' %s ORDER BY labor_fertig DESC LIMIT 25")
        :format(has and 'AND (id LIKE ? OR ergebnis LIKE ?)' or ''), has and { like, like } or {}) or {}) do
        local e = DS.Decode(r.ergebnis)
        out[#out + 1] = { typ = 'gutachten', typLabel = 'Laborgutachten', id = r.id, ref = r.id, titel = e.title or 'Laborgutachten', person = e.identifier and e.name or '', datum = r.labor_fertig, autor = r.gesichert_von }
    end
    return out
end)

---------------------------------------------------------------------
-- Momentaufnahmen
---------------------------------------------------------------------
local B = {}

local function evidenceRows(ids)
    local rows = {}
    for _, id in ipairs(ids or {}) do
        local e = MySQL.single.await('SELECT id, typ, ort, status, ergebnis FROM ds_polizei_beweise WHERE id = ?', { tostring(id) })
        if e then
            local res = DS.Decode(e.ergebnis)
            rows[#rows + 1] = { e.id, e.typ or '', e.ort or '', e.status == 'ausgewertet' and (res.title or 'ausgewertet') or e.status }
        end
    end
    return rows
end

B.akte = function(id)
    local r = MySQL.single.await('SELECT * FROM ds_polizei_akten WHERE id = ?', { tonumber(id) })
    if not r then return nil end
    local personen, beamte = DS.Decode(r.personen), DS.Decode(r.beamte)
    local abs = { { titel = 'Sachverhalt', text = r.inhalt or '' } }
    local ev = evidenceRows(DS.Decode(r.beweise))
    if #ev > 0 then abs[#abs + 1] = { titel = 'Asservate', tabelle = { kopf = { 'Nr.', 'Art', 'Fundort', 'Stand' }, zeilen = ev } } end
    local felder = { { 'Art', r.typ }, { 'Beteiligte', names(personen) }, { 'Beamte', names(beamte) } }
    if r.geaendert_am and r.geaendert_am ~= r.erstellt_am then felder[#felder + 1] = { 'Zuletzt geändert', d(r.geaendert_am) } end
    return { typ = 'akte', typLabel = r.typ or 'Akte', id = r.id, ref = ('PA-%05d'):format(r.id), titel = r.titel, person = names(personen),
        datum = r.erstellt_am, autor = r.erstellt_von, felder = felder, abschnitte = abs }
end

B.person = function(identifier)
    local u = MySQL.single.await('SELECT identifier, firstname, lastname, dateofbirth, sex, height, job FROM users WHERE identifier = ?', { tostring(identifier) })
    if not u then return nil end
    local id = u.identifier
    local p = MySQL.single.await('SELECT * FROM ds_polizei_personen WHERE identifier = ?', { id }) or {}
    local abs = {}
    if p.gefaehrlich == 1 then abs[#abs + 1] = { titel = 'Warnhinweis', text = 'Als gefährlich eingestuft.', warn = true } end
    if p.notizen and p.notizen ~= '' then abs[#abs + 1] = { titel = 'Vermerke', text = p.notizen } end
    local w = {}
    for _, h in ipairs(MySQL.query.await('SELECT * FROM ds_polizei_haftbefehle WHERE identifier = ? ORDER BY aktiv DESC, id DESC LIMIT 20', { id }) or {}) do
        w[#w + 1] = { d(h.erstellt_am), h.grund or '', h.aktiv == 1 and 'AKTIV' or 'erledigt', h.erstellt_von or '' }
    end
    if #w > 0 then abs[#abs + 1] = { titel = 'Haftbefehle', tabelle = { kopf = { 'Datum', 'Grund', 'Status', 'Von' }, zeilen = w }, warn = w[1][3] == 'AKTIV' } end
    local f = {}
    for _, b in ipairs(MySQL.query.await('SELECT * FROM ds_polizei_bussgelder WHERE identifier = ? ORDER BY id DESC LIMIT 25', { id }) or {}) do
        f[#f + 1] = { d(b.erstellt_am), b.grund or '', ('$%s'):format(b.betrag or 0), b.bezahlt == 1 and 'bezahlt' or 'offen' }
    end
    if #f > 0 then abs[#abs + 1] = { titel = 'Bußgelder', tabelle = { kopf = { 'Datum', 'Grund', 'Betrag', 'Status' }, zeilen = f } } end
    local okH, haft = pcall(MySQL.query.await, 'SELECT * FROM ds_polizei_haft WHERE identifier = ? ORDER BY id DESC LIMIT 15', { id })
    local hz = {}
    for _, h in ipairs(okH and haft or {}) do hz[#hz + 1] = { d(h.eingeliefert_am), h.grund or '', ('%s Einheiten'):format(h.einheiten or 0), h.status == 'haft' and 'in Haft' or ('entlassen ' .. d(h.entlassen_am)) } end
    if #hz > 0 then abs[#abs + 1] = { titel = 'Haft', tabelle = { kopf = { 'Eingeliefert', 'Grund', 'Strafmaß', 'Status' }, zeilen = hz } } end
    local ak = {}
    for _, r in ipairs(MySQL.query.await('SELECT id, titel, typ, erstellt_am FROM ds_polizei_akten WHERE personen LIKE ? ORDER BY id DESC LIMIT 25', { '%"' .. id .. '"%' }) or {}) do
        ak[#ak + 1] = { ('PA-%05d'):format(r.id), r.typ or '', r.titel or '', d(r.erstellt_am) }
    end
    if #ak > 0 then abs[#abs + 1] = { titel = 'Ermittlungsakten', tabelle = { kopf = { 'Nr.', 'Art', 'Titel', 'Datum' }, zeilen = ak } } end
    if #abs == 0 then abs[1] = { titel = 'Einträge', text = 'Keine polizeilichen Einträge.' } end
    return { typ = 'person', typLabel = 'Personenakte', id = id, ref = u.dateofbirth, titel = ('Personenakte %s'):format(fullName(u)), person = fullName(u), datum = os.time(),
        felder = { { 'Name', fullName(u) }, { 'Geburtsdatum', u.dateofbirth or '–' }, { 'Geschlecht', u.sex == 'f' and 'weiblich' or u.sex == 'm' and 'männlich' or (u.sex or '–') },
            { 'Größe', u.height and (u.height .. ' cm') or '–' } }, abschnitte = abs }
end

B.gutachten = function(id)
    local r = MySQL.single.await("SELECT * FROM ds_polizei_beweise WHERE id = ? AND status = 'ausgewertet'", { tostring(id) })
    if not r then return nil end
    local e = DS.Decode(r.ergebnis)
    local rows = {}
    for _, l in ipairs(e.lines or {}) do rows[#rows + 1] = { l[1], l[2] } end
    local abs = { { titel = 'Ergebnis', tabelle = { kopf = {}, zeilen = rows }, warn = e.match } }
    if e.method then abs[#abs + 1] = { titel = 'Methode', text = e.method } end
    return { typ = 'gutachten', typLabel = 'Laborgutachten', id = r.id, ref = r.id, titel = e.title or 'Laborgutachten', person = '', datum = r.labor_fertig, autor = r.gesichert_von,
        felder = { { 'Asservat', r.id }, { 'Fundort', r.ort or '–' }, { 'Gesichert', ('%s · %s'):format(d(r.gesichert_am), r.gesichert_von or '') }, { 'Akte', r.akte and ('PA-%05d'):format(r.akte) or '–' } },
        abschnitte = abs }
end

exports('AktenHolen', function(src, typ, id, forOrg)
    local f = B[typ]
    return f and f(id) or nil
end)

---------------------------------------------------------------------
-- Übernehmen: neue Ermittlungsakte mit dem Inhalt der fremden Akte
---------------------------------------------------------------------
local function asText(a)
    local t = { ('Eingegangen von: %s (%s)'):format(a.vonOrgLabel or a.vonOrg or '?', a.vonName or '') }
    if a.notiz and a.notiz ~= '' then t[#t + 1] = 'Notiz: ' .. a.notiz end
    t[#t + 1] = ('%s %s – %s'):format(a.typLabel or '', a.ref or '', a.titel or '')
    t[#t + 1] = ''
    for _, f in ipairs(a.felder or {}) do t[#t + 1] = ('%s: %s'):format(f[1], f[2]) end
    for _, p in ipairs(a.abschnitte or {}) do
        t[#t + 1] = ''
        t[#t + 1] = ('== %s =='):format(p.titel or '')
        if p.text then t[#t + 1] = p.text end
        for _, x in ipairs(p.liste or {}) do t[#t + 1] = '- ' .. x end
        if p.tabelle then for _, r in ipairs(p.tabelle.zeilen or {}) do t[#t + 1] = table.concat(r, ' | ') end end
    end
    return table.concat(t, '\n')
end

exports('AktenUebernehmen', function(src, akte, ziel)
    local ctx = DS.Context(src)
    if not ctx then return false, 'Kein Zugang.' end
    local zid = tonumber((tostring(ziel or '')):match('(%d+)'))
    local text = asText(akte)
    if zid then
        local r = MySQL.single.await('SELECT id, inhalt FROM ds_polizei_akten WHERE id = ?', { zid })
        if not r then return false, ('Akte PA-%05d gibt es nicht.'):format(zid) end
        MySQL.update.await('UPDATE ds_polizei_akten SET inhalt = ?, geaendert_am = ? WHERE id = ?',
            { ((r.inhalt or '') .. '\n\n────────── Anlage ──────────\n' .. text):sub(1, 60000), os.time(), zid })
        return true, ('An Akte PA-%05d angehängt.'):format(zid)
    end
    local personen = {}
    if akte.person and akte.person ~= '' then
        local u = MySQL.single.await("SELECT identifier FROM users WHERE CONCAT(firstname, ' ', lastname) = ? LIMIT 1", { akte.person })
        personen[1] = { identifier = u and u.identifier or '', name = akte.person }
    end
    local id = MySQL.insert.await('INSERT INTO ds_polizei_akten (titel, typ, inhalt, personen, beamte, beweise, erstellt_von, erstellt_am, geaendert_am) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        { ('%s: %s'):format(akte.vonOrgLabel or 'Eingang', akte.titel or ''):sub(1, 150), AK.takeType or 'Ermittlung', text:sub(1, 60000), DS.Json(personen), DS.Json({ ctx.name }), '[]', ctx.name, os.time(), os.time() })
    return true, ('Als Akte PA-%05d gespeichert.'):format(id)
end)
