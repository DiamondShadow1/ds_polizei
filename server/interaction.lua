-- Interaktion mit [ALT]: Handschellen, Führen, Tragen, Fahrzeug, Durchsuchen, Strafzettel, Fingerabdruck, Schmauchspuren
-- Zustand über State Bags: Player(src).state.ds_cuffed / ds_escort / ds_carry (für alle Clients sichtbar)
local I = Config.Interaction or {}
if I.enabled == false then return end
local inv = OXI

local Escorting, Carrying = {}, {}   -- [beamter] = ziel

local function ped(src) return GetPlayerPed(src) end
local function dist(a, b)
    local pa, pb = ped(a), ped(b)
    if not pa or pa == 0 or not pb or pb == 0 then return 999 end
    return #(GetEntityCoords(pa) - GetEntityCoords(pb))
end

--- Darf src Polizei-Interaktionen? (Job, ggf. Dienst, ggf. Recht)
local function officer(src, perm)
    local ctx = DS.Context(src)
    if not ctx then return nil, 'Nur für die Polizei.' end
    if I.requireDuty ~= false and not ctx.onDuty then return nil, 'Du bist nicht im Dienst.' end
    if perm and not DS.Can(ctx, perm) then return nil, 'Dein Rang reicht dafür nicht aus.' end
    return ctx
end

local function near(src, target, max)
    target = tonumber(target)
    if not target or target == src or not GetPlayerName(target) then return nil, 'Person nicht gefunden.' end
    if dist(src, target) > (max or 3.5) then return nil, 'Die Person ist zu weit weg.' end
    return target
end

local function state(t) return Player(t).state end

local function release(officerSrc)
    if (Escorting[officerSrc] or Carrying[officerSrc]) and GetPlayerName(officerSrc) then TriggerClientEvent('ds_polizei:intHolding', officerSrc, false) end
    local t = Escorting[officerSrc]
    if t then Escorting[officerSrc] = nil if GetPlayerName(t) then state(t):set('ds_escort', false, true) end end
    t = Carrying[officerSrc]
    if t then
        Carrying[officerSrc] = nil
        if GetPlayerName(t) then state(t):set('ds_carry', false, true) end
        TriggerClientEvent('ds_polizei:intCarrier', officerSrc, false)
    end
end

local function freeTarget(t)
    for o, x in pairs(Escorting) do if x == t then release(o) end end
    for o, x in pairs(Carrying) do if x == t then release(o) end end
end

AddEventHandler('playerDropped', function()
    local src = source
    release(src)
    freeTarget(src)
end)

-- Loslassen / Absetzen geht immer (auch außer Dienst oder ohne Sicht auf die Person) – [X] oder Menü
DS.IntRelease = release
lib.callback.register('ds_polizei:intRelease', function(src)
    if Carrying[src] then release(src) return true, 'Abgesetzt.' end
    if Escorting[src] then release(src) return true, 'Losgelassen.' end
    TriggerClientEvent('ds_polizei:intHolding', src, false)
    return false, 'Du führst oder trägst niemanden.'
end)

---------------------------------------------------------------------
-- Handschellen
---------------------------------------------------------------------
lib.callback.register('ds_polizei:intCuff', function(src, target)
    local ctx, err = officer(src)
    if not ctx then return false, err end
    target, err = near(src, target, 2.5)
    if not target then return false, err end
    local st = state(target)
    if st.ds_cuffed then
        st:set('ds_cuffed', false, true)
        freeTarget(target)
        if I.cuffItem and I.returnCuffs ~= false then inv:AddItem(src, I.cuffItem, 1) end
        DS.Log('Handschellen ab', ctx.name, DS.GetName(target))
        return true, 'Handschellen abgenommen.', false
    end
    if I.cuffItem and not inv:RemoveItem(src, I.cuffItem, 1) then return false, 'Du hast keine Handschellen dabei.' end
    st:set('ds_cuffed', true, true)
    DS.Log('Handschellen an', ctx.name, DS.GetName(target))
    return true, 'Handschellen angelegt.', true
end)

---------------------------------------------------------------------
-- Führen / Tragen
---------------------------------------------------------------------
lib.callback.register('ds_polizei:intEscort', function(src, target, down)
    local ctx, err = officer(src)
    if not ctx then return false, err end
    if Escorting[src] then local t = Escorting[src] release(src) return true, 'Losgelassen.', false, t end
    target, err = near(src, target, 3.0)
    if not target then return false, err end
    if I.escortNeedsCuffs ~= false and not state(target).ds_cuffed and not down then return false, 'Nur gefesselte oder bewusstlose Personen führen.' end
    freeTarget(target)
    release(src)
    Escorting[src] = target
    state(target):set('ds_escort', src, true)
    TriggerClientEvent('ds_polizei:intHolding', src, true)
    return true, ('Du führst die Person – mit [%s] loslassen.'):format(I.releaseKey or 'X'), true
end)

lib.callback.register('ds_polizei:intCarry', function(src, target, down)
    local ctx, err = officer(src)
    if not ctx then return false, err end
    if Carrying[src] then release(src) return true, 'Abgesetzt.', false end
    target, err = near(src, target, 2.5)
    if not target then return false, err end
    if not (state(target).ds_cuffed or down) then return false, 'Tragen geht nur bei gefesselten oder bewusstlosen Personen.' end
    freeTarget(target)
    release(src)
    Carrying[src] = target
    state(target):set('ds_carry', src, true)
    TriggerClientEvent('ds_polizei:intCarrier', src, true)
    TriggerClientEvent('ds_polizei:intHolding', src, true)
    return true, ('Du trägst die Person – mit [%s] absetzen.'):format(I.releaseKey or 'X'), true
end)

---------------------------------------------------------------------
-- Fahrzeug: hineinsetzen / herausholen
---------------------------------------------------------------------
lib.callback.register('ds_polizei:intSeat', function(src, target, netId, down)
    local ctx, err = officer(src)
    if not ctx then return false, err end
    target = tonumber(target) or Escorting[src] or Carrying[src]
    target, err = near(src, target, 6.0)
    if not target then return false, err end
    local st = state(target)
    if not (st.ds_cuffed or down or Escorting[src] == target or Carrying[src] == target) then return false, 'Nur gefesselte, geführte oder bewusstlose Personen.' end
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return false, 'Kein Fahrzeug.' end
    if #(GetEntityCoords(ped(src)) - GetEntityCoords(veh)) > 7.0 then return false, 'Das Fahrzeug ist zu weit weg.' end
    freeTarget(target)
    TriggerClientEvent('ds_polizei:intEnterVeh', target, netId)
    return true, 'Person ins Fahrzeug gesetzt.'
end)

lib.callback.register('ds_polizei:intUnseat', function(src, target)
    local ctx, err = officer(src)
    if not ctx then return false, err end
    target, err = near(src, target, 8.0)
    if not target then return false, err end
    if GetVehiclePedIsIn(ped(target), false) == 0 then return false, 'Die Person sitzt in keinem Fahrzeug.' end
    TriggerClientEvent('ds_polizei:intLeaveVeh', target, GetEntityCoords(ped(src)))
    return true, 'Person aus dem Fahrzeug geholt.'
end)

---------------------------------------------------------------------
-- Durchsuchen (ox_inventory)
---------------------------------------------------------------------
lib.callback.register('ds_polizei:intSearch', function(src, target, handsUp, down)
    local ctx, err = officer(src)
    if not ctx then return false, err end
    target, err = near(src, target, 2.5)
    if not target then return false, err end
    local st = state(target)
    if not (st.ds_cuffed or st.ds_handsup or handsUp or down) then return false, 'Die Person muss gefesselt sein, die Hände oben haben oder am Boden liegen.' end
    inv:forceOpenInventory(src, 'player', target)
    DS.Log('Durchsuchung', ctx.name, DS.GetName(target))
    DS.Notify(target, 'Du wirst durchsucht.', 'inform')
    return true
end)

---------------------------------------------------------------------
-- Strafzettel / Bußgeld an eine Person
---------------------------------------------------------------------
-- Tatbestände aus Config.Fines und dem Gesetzbuch (server/gesetze.lua)
local function fineFrom(items, note, amounts)
    return DS.FineSum(items, amounts, note, 200)
end

lib.callback.register('ds_polizei:intTicket', function(src, target, items, note, amounts)
    local ctx, err = officer(src, 'trafficFines')
    if not ctx then return false, err end
    target, err = near(src, target, 4.0)
    if not target then return false, err end
    local total, reason, n = fineFrom(items, note, amounts)
    if n == 0 then return false, 'Kein Tatbestand ausgewählt.' end
    local identifier, name = DS.GetIdentifier(target), DS.GetName(target)
    local fineId, paid = DS.IssueFine(identifier, name, total, reason, ctx.name)
    if I.ticketDocument ~= false and DS.GiveDocument then DS.GiveDocument(target, 'bussgeld', fineId, ctx.name) end
    DS.Log('Bußgeld vor Ort', ctx.name, name, total, reason)
    return true, ('Bußgeld über %s $ an %s%s.'):format(total, name, paid and ' – sofort bezahlt' or ' – offen, wird eingezogen')
end)

---------------------------------------------------------------------
-- Fahrzeug: Abfrage, Strafzettel an den Halter, öffnen
---------------------------------------------------------------------
local function trimPlate(p) return (tostring(p or ''):gsub('^%s+', ''):gsub('%s+$', '')) end

lib.callback.register('ds_polizei:intVehInfo', function(src, plate)
    local ctx, err = officer(src)
    if not ctx then return false, err end
    plate = trimPlate(plate)
    local v = MySQL.single.await([[SELECT v.owner, u.firstname, u.lastname, f.gestohlen, f.notizen,
            (SELECT COUNT(*) FROM ds_polizei_fahndung b WHERE b.typ = 'fahrzeug' AND b.aktiv = 1 AND b.bezug = v.plate) AS fahndung,
            (SELECT COUNT(*) FROM ds_polizei_haftbefehle h WHERE h.identifier = v.owner AND h.aktiv = 1) AS haftbefehle
        FROM owned_vehicles v LEFT JOIN users u ON u.identifier = v.owner LEFT JOIN ds_polizei_fahrzeuge f ON f.plate = v.plate
        WHERE TRIM(v.plate) = ? LIMIT 1]], { plate })
    if not v then
        local f = DS.FleetLookup and DS.FleetLookup(plate)
        if f then return true, { plate = plate, owner = Config.OrgName, pd = true } end
        return true, { plate = plate, unregistered = true }
    end
    return true, { plate = plate, owner = ((v.firstname or '') .. ' ' .. (v.lastname or '')):gsub('^%s+', ''), stolen = v.gestohlen == 1,
        notes = v.notizen, bolo = (v.fahndung or 0) > 0, warrants = v.haftbefehle or 0 }
end)

lib.callback.register('ds_polizei:intVehTicket', function(src, plate, items, note, amounts)
    local ctx, err = officer(src, 'trafficFines')
    if not ctx then return false, err end
    plate = trimPlate(plate)
    local v = MySQL.single.await([[SELECT v.owner, u.firstname, u.lastname FROM owned_vehicles v LEFT JOIN users u ON u.identifier = v.owner WHERE TRIM(v.plate) = ? LIMIT 1]], { plate })
    if not v then return false, 'Das Kennzeichen ist nicht zugelassen – kein Halter für den Strafzettel.' end
    local total, reason, n = fineFrom(items, note, amounts)
    if n == 0 then return false, 'Kein Tatbestand ausgewählt.' end
    local name = ((v.firstname or '') .. ' ' .. (v.lastname or '')):gsub('^%s+', '')
    local fineId, paid, online = DS.IssueFine(v.owner, name, total, ('%s (Kennzeichen %s)'):format(reason, plate), ctx.name)
    if online and I.ticketDocument ~= false and DS.GiveDocument then
        local x = DS.GetPlayerFromIdentifier(v.owner)
        if x then DS.GiveDocument(x.source, 'bussgeld', fineId, ctx.name) end
    end
    DS.Log('Strafzettel', ctx.name, plate, name, total, reason)
    return true, ('Strafzettel über %s $ an den Halter %s%s.'):format(total, name, online and (paid and ' (bezahlt)' or ' (offen)') or ' (nicht in der Stadt – wird beim Login eingezogen)')
end)

lib.callback.register('ds_polizei:intVehUnlock', function(src, netId)
    local ctx, err = officer(src)
    if not ctx then return false, err end
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return false, 'Kein Fahrzeug.' end
    if #(GetEntityCoords(ped(src)) - GetEntityCoords(veh)) > 5.0 then return false, 'Zu weit weg.' end
    SetVehicleDoorsLocked(veh, 1)
    Entity(veh).state:set('ds_unlocked', true, true)
    DS.Log('Fahrzeug geöffnet', ctx.name, GetVehicleNumberPlateText(veh))
    return true, 'Fahrzeug geöffnet.'
end)

---------------------------------------------------------------------
-- Hände hoch (alle Spieler) – damit die Polizei durchsuchen darf
---------------------------------------------------------------------
RegisterNetEvent('ds_polizei:intHandsUp', function(on)
    Player(source).state:set('ds_handsup', on == true, true)
end)
RegisterNetEvent('ds_polizei:intDown', function(on)
    Player(source).state:set('ds_down', on == true, true)
end)

-- Andere Scripte
exports('IsCuffed', function(src) return Player(src).state.ds_cuffed == true end)
exports('SetCuffed', function(src, on) Player(src).state:set('ds_cuffed', on == true, true) if not on then freeTarget(src) end end)
