-- Sky Phone: Anrufe bei der Polizei-Firma (z. B. 911) landen als Einsatz in der Leitstelle.
-- Beamte im Dienst werden automatisch für Firmenanrufe erreichbar, der Leitstellen-PC klingelt zuerst.
-- Standort: nur ein ungefährer Bereich zum Zeitpunkt des Anrufs – kein Live-Tracking.
-- Schnittstelle: sky_phone/integrations/CALL_API.md (GetApiCapabilities, SetCallAvailabilityForSource, callChanged)

local P = Config.SkyPhone or {}
DS.PhoneDuty = function() end
DS.PhoneDispatcher = function() end
if P.enabled == false then return end

local RES = P.resource or 'sky_phone'
local phoneCalls = {}      -- [callId] = { dispatch = einsatzId, answeredBy = src, created = os.time() }
local availability = {}    -- [src] = { ok = bool, dispatcher = bool, warned = bool }

local function phone() return exports[RES] end

-- Ist sky_phone gestartet und bietet die Anruf-Schnittstelle?
local function apiReady()
    if GetResourceState(RES) ~= 'started' then return false end
    local ok, caps = pcall(function() return phone():GetApiCapabilities() end)
    if not ok or type(caps) ~= 'table' then return false end
    local f = caps.features and caps.features.calls
    return caps.ready == true and type(f) == 'table' and f.externalControl == true
end

local REASON = {
    no_sim = 'Lege eine registrierte SIM-Karte in dein Handy, um Notrufe anzunehmen.',
    anonymous_sim = 'Mit einer anonymen SIM-Karte kannst du keine Notrufe annehmen.',
    not_authorized = 'Sky Phone kennt dich nicht als Mitglied der Polizei-Firma (Rang zu niedrig oder anderer Job).',
    no_device = 'Du hast kein Handy dabei – Notrufe über Sky Phone erreichen dich nicht.',
}

local function setAvailable(src, on, quiet)
    if not P.autoAvailability or not apiReady() then return false end
    local dispatcher = on and P.dispatcherPriority ~= false and Dispatchers[src] == true or false
    local ok, res = pcall(function() return phone():SetCallAvailabilityForSource(src, { available = on, dispatcher = dispatcher }) end)
    local success = ok and type(res) == 'table' and res.success == true
    if not on then availability[src] = nil return success end
    local st = availability[src] or {}
    st.ok, st.dispatcher = success, dispatcher
    if not success and not quiet and not st.warned then
        st.warned = true
        local err = ok and type(res) == 'table' and res.error or 'unavailable'
        DS.Notify(src, REASON[err] or ('Sky Phone: Notrufe können dich gerade nicht erreichen (%s).'):format(tostring(err)), 'warning', 9000)
    elseif success and st.warned then
        st.warned = false
        DS.Notify(src, 'Sky Phone: Du bist jetzt für Notrufe erreichbar.', 'success')
    end
    availability[src] = st
    return success
end

-- Aufgerufen von duty.lua (Ein-/Ausstempeln) und main.lua (Leitstellen-PC)
function DS.PhoneDuty(src, on) setAvailable(src, on) end
function DS.PhoneDispatcher(src)
    if Duty[src] and availability[src] then setAvailable(src, true, true) end
end

-- Wer beim Einstempeln kein Handy/keine SIM hatte, wird regelmäßig erneut angemeldet
CreateThread(function()
    while true do
        Wait((P.retrySeconds or 60) * 1000)
        if P.autoAvailability and apiReady() then
            for src in pairs(Duty) do
                local st = availability[src]
                if not st or not st.ok then setAvailable(src, true, st ~= nil) end
            end
        end
    end
end)

AddEventHandler('playerDropped', function() availability[source] = nil end)

-- sky_phone neu gestartet → alle Beamten im Dienst wieder anmelden
AddEventHandler('onResourceStart', function(res)
    if res ~= RES then return end
    SetTimeout(5000, function()
        for src in pairs(Duty) do setAvailable(src, true, true) end
    end)
end)

---------------------------------------------------------------------
-- Eingehende Anrufe → Einsatz
---------------------------------------------------------------------
local function approxArea(coords)
    local r = P.areaRadius or 150
    local a, d = math.random() * math.pi * 2, math.random() * r * 0.6
    return vector3(coords.x + math.cos(a) * d, coords.y + math.sin(a) * d, coords.z)
end

local function fmtDuration(sec)
    sec = math.max(0, math.floor(sec or 0))
    return ('%d:%02d'):format(sec // 60, sec % 60)
end

local function callerSource(snap)
    if snap.direction == 'outgoing' then return nil end
    local ok, full = pcall(function() return phone():GetActiveCallById(snap.id) end)
    return ok and type(full) == 'table' and full.caller and tonumber(full.caller.source) or nil
end

local function createFromPhone(snap, callerSrc)
    local anonymous = snap.anonymous == true
    local number = (not anonymous) and snap.caller and snap.caller.number or nil
    if number == '' then number = nil end
    local coords, street = nil, nil
    if callerSrc and GetPlayerName(callerSrc) then
        local exact = GetEntityCoords(GetPlayerPed(callerSrc))
        if exact and (exact.x ~= 0.0 or exact.y ~= 0.0) then
            coords = approxArea(exact)
            local ok, s = pcall(function() return lib.callback.await('ds_polizei:streetAt', callerSrc, { x = coords.x, y = coords.y, z = coords.z }) end)
            street = ok and type(s) == 'string' and s ~= '' and s or nil
        end
    end
    local line = P.number or Config.Dispatch.emergencyCommand or '911'
    local id = DS.CreateCall({
        title = ('Notruf %s (Telefon)'):format(line),
        description = number and ('Eingehender Notruf von %s. Der Anruf klingelt bei den Beamten im Dienst.'):format(number)
            or 'Eingehender Notruf mit unterdrückter Nummer. Der Anruf klingelt bei den Beamten im Dienst.',
        coords = coords,
        street = street or (coords and 'Funkzellenbereich' or 'Standort unbekannt'),
        priority = P.priority or 2,
        origin = 'telefon',
        caller = number or 'Unterdrückte Nummer',
        area = coords and (P.areaRadius or 150) or nil,
    })
    return id
end

local function note(callId, text, author)
    local call = Calls[callId]
    if not call then return end
    call.notes[#call.notes + 1] = { time = os.time(), author = author or 'Sky Phone', text = text }
    DS.BroadcastDispatch()
end

AddEventHandler('sky_phone:server:callChanged', function(src, snap)
    if P.createCall == false or type(snap) ~= 'table' or type(snap.id) ~= 'string' then return end
    if snap.companyId ~= (P.company or 'police') or snap.serviceCall ~= true then return end
    local entry = phoneCalls[snap.id]
    local state = snap.state

    if state == 'ringing' and not entry then
        entry = { created = os.time() }
        phoneCalls[snap.id] = entry
        local callerSrc = snap.direction == 'outgoing' and tonumber(src) or callerSource(snap)
        entry.caller = callerSrc
        entry.dispatch = createFromPhone(snap, callerSrc)
        return
    end
    if not entry or not entry.dispatch then return end

    if state == 'connected' and snap.direction == 'incoming' and not entry.answeredBy then
        entry.answeredBy, entry.answeredAt = tonumber(src), os.time()
        local unit = Units[entry.answeredBy]
        local who = unit and unit.callsign or DS.GetName(entry.answeredBy)
        note(entry.dispatch, ('Anruf angenommen von %s'):format(who))
        local call = Calls[entry.dispatch]
        if unit and call and call.status == 'offen' and P.assignOnAnswer ~= false then
            local found = false
            for _, s in ipairs(call.units) do if s == entry.answeredBy then found = true end end
            if not found then
                call.units[#call.units + 1] = entry.answeredBy
                if unit.call and unit.call ~= call.id then DS.UnassignUnit(entry.answeredBy, unit.call) end
                unit.call = call.id
            end
            DS.BroadcastDispatch()
        end
        return
    end

    -- Anrufer hat aufgelegt / Anruf beendet (Endzustand aus Sicht des Anrufers)
    if snap.direction == 'outgoing' and state ~= 'ringing' and state ~= 'connected' then
        if entry.answeredBy then
            note(entry.dispatch, ('Anruf beendet (Dauer %s)'):format(fmtDuration(os.time() - (entry.answeredAt or entry.created))))
        else
            note(entry.dispatch, 'Anruf nicht angenommen – bitte zurückrufen oder Streife entsenden.')
            local call = Calls[entry.dispatch]
            if call and call.status == 'offen' and P.missedPriority then
                call.priority = math.min(call.priority, P.missedPriority)
                DS.BroadcastDispatch()
            end
        end
        phoneCalls[snap.id] = nil
    end
end)

-- Aufräumen: Einträge älter als 2 Stunden
CreateThread(function()
    while true do
        Wait(600000)
        local cut = os.time() - 7200
        for id, e in pairs(phoneCalls) do if e.created < cut then phoneCalls[id] = nil end end
    end
end)
