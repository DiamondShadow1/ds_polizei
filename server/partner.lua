-- Austausch zwischen den Leitstellen (Rettungsdienst ↔ Polizei)
-- Einsatz → „Polizei anfordern“ bzw. „Rettungsdienst anfordern“: Der Einsatz wird bei der anderen Leitstelle angelegt
-- und mit diesem verknüpft. Alarmierungen, Notizen und der Abschluss erscheinen danach im Protokoll beider Seiten.
-- Gleiche Datei in ds_polizei (ab 5.1.1) und ds_krankenhaus. Einstellungen: Config.Partner

local P = Config.Partner or {}
local ME = GetCurrentResourceName()

local function partnerUp()
    return P.enabled ~= false and type(P.resource) == 'string' and P.resource ~= ME and GetResourceState(P.resource) == 'started'
end
DS.PartnerUp = partnerUp

-- Verknüpfung aus fremden Daten prüfen (kommt per Export von der anderen Resource)
function DS.CleanLink(l)
    if type(l) ~= 'table' or type(l.res) ~= 'string' or not tonumber(l.id) then return nil end
    return { res = DS.Clean(l.res, 40), id = math.floor(tonumber(l.id)), org = DS.Clean(l.org or '', 16), label = DS.Clean(l.label or '', 40) }
end

local function addNote(call, author, text)
    call.notes[#call.notes + 1] = { time = os.time(), author = author, text = text, partner = true }
end

-- Notiz in den verknüpften Einsatz der anderen Leitstelle schreiben
function DS.PartnerNotify(call, text)
    if not call or not call.link or call.link.res ~= P.resource or not partnerUp() then return end
    local ok = pcall(function() return exports[P.resource]:PartnerNote(call.link.id, text, Config.OrgShort) end)
    if not ok then DS.Log('PartnerNote fehlgeschlagen', call.id) end
end

-- Von der anderen Leitstelle aufgerufen
exports('PartnerNote', function(id, text, org)
    local call = Calls[tonumber(id) or -1]
    if not call then return false end
    addNote(call, DS.Clean(tostring(org or 'Partner'), 16), DS.Clean(tostring(text or ''), 300))
    DS.BroadcastDispatch()
    return true
end)

exports('PartnerInfo', function()
    local n = 0
    for _ in pairs(Duty) do n = n + 1 end
    return { org = Config.OrgShort, name = Config.OrgName, onDuty = n }
end)

--- Einsatz bei der Partner-Leitstelle anlegen. Gibt die fremde Einsatznummer zurück.
function DS.PartnerRequest(call, text, priority, by)
    if not partnerUp() then return false, ('%s ist nicht erreichbar.'):format(P.label or 'Partner-Leitstelle') end
    if not call or call.status ~= 'offen' then return false, 'Einsatz nicht gefunden.' end
    if call.link then return false, ('%s ist bereits informiert (Einsatz #%d).'):format(call.link.org ~= '' and call.link.org or (P.label or ''), call.link.id) end
    local desc = call.description or ''
    if text and text ~= '' then desc = text .. (desc ~= '' and ('\n\nUrsprüngliche Meldung: ' .. desc) or '') end
    local ok, id = pcall(function()
        return exports[P.resource]:CreateCall({
            title = call.title, description = desc, street = call.street,
            coords = call.coords and { x = call.coords.x, y = call.coords.y, z = call.coords.z } or nil,
            priority = tonumber(priority) or call.priority, origin = 'partner',
            caller = ('%s #%d%s'):format(Config.OrgShort, call.id, by and (' · ' .. by) or ''), area = call.area,
            link = { res = ME, id = call.id, org = Config.OrgShort, label = Config.OrgName },
        })
    end)
    if not ok or not tonumber(id) then return false, 'Anforderung fehlgeschlagen.' end
    call.link = { res = P.resource, id = math.floor(tonumber(id)), org = P.short or '', label = P.label or '' }
    addNote(call, by or Config.OrgShort, ('%s angefordert – dort Einsatz #%d'):format(P.label or 'Partner', call.link.id))
    DS.BroadcastDispatch()
    return call.link.id
end

DS.Action('partnerRequest', function(ctx, data)
    local call = Calls[tonumber(data.call) or -1]
    local by = Units[ctx.src] and Units[ctx.src].callsign or ctx.name
    local id, err = DS.PartnerRequest(call, DS.Clean(data.text or '', 400), data.priority, by)
    if not id then return false, err end
    return { id = id }
end)
