-- Fährtenhund: Laufwege aufzeichnen, Witterung aufnehmen, Drogensuche

local K9 = Config.Ermittlung.K9
local Trails = {}       -- [identifier] = { {t, x, y, z, v}, ... }
local Ids = {}          -- [src] = identifier
local inv = exports.ox_inventory

local function idOf(src)
    if not Ids[src] then Ids[src] = DS.GetIdentifier(src) end
    return Ids[src]
end
AddEventHandler('playerDropped', function() Ids[source] = nil end)

-- Laufwege aller Spieler (nur Position + ob im Fahrzeug)
CreateThread(function()
    if not K9.enabled then return end
    while true do
        Wait(K9.sampleEvery * 1000)
        local now = os.time()
        local limit = now - K9.keepMinutes * 60
        for _, s in ipairs(GetPlayers()) do
            local src = tonumber(s)
            local id = idOf(src)
            local ped = GetPlayerPed(src)
            if id and ped and ped ~= 0 then
                local c = GetEntityCoords(ped)
                local t = Trails[id]
                if not t then t = {} Trails[id] = t end
                local last = t[#t]
                local inVeh = GetVehiclePedIsIn(ped, false) ~= 0
                -- Stillstand nicht doppelt speichern
                if not last or inVeh ~= last[5] or (c.x - last[2]) ^ 2 + (c.y - last[3]) ^ 2 > 2.25 then
                    t[#t + 1] = { now, c.x, c.y, c.z, inVeh }
                else
                    last[1] = now
                end
                while t[1] and t[1][1] < limit do table.remove(t, 1) end
            end
        end
        for id, t in pairs(Trails) do
            if not t[1] or t[#t][1] < limit then Trails[id] = nil end
        end
    end
end)

local function canHandle(src)
    local ok, _, grade = DS.GetPoliceJob(src)
    return ok and Duty[src] and grade >= K9.minGrade
end

lib.callback.register('ds_erm:k9Allowed', function(src) return canHandle(src) == true end)

-- Witterung am Tatort aufnehmen
lib.callback.register('ds_erm:k9Scent', function(src, dogCoords, rain)
    if not canHandle(src) or type(dogCoords) ~= 'table' then return { error = 'Nicht berechtigt.' } end
    local here = vector3(tonumber(dogCoords.x) or 0, tonumber(dogCoords.y) or 0, tonumber(dogCoords.z) or 0)
    if #(here - GetEntityCoords(GetPlayerPed(src))) > 40.0 then return { error = 'Der Hund ist zu weit weg.' } end

    local crime, best = nil, K9.scentRadius
    for _, c in pairs(ErmCrimes or {}) do
        local d = #(here - vector3(c.coords.x, c.coords.y, c.coords.z))
        if d < best then crime, best = c, d end
    end
    if not crime then return { reason = 'none' } end

    local maxAge = K9.scentMinutes * 60 * (1.0 - 0.6 * math.min(1.0, math.max(0.0, tonumber(rain) or 0)))
    if os.time() - crime.time > maxAge then return { reason = 'old', crime = crime.id } end

    local trail = Trails[crime.perp]
    if not trail then return { reason = 'none', crime = crime.id } end

    local pts, reason = {}, 'live'
    local lastKept
    local prev
    for _, p in ipairs(trail) do
        if p[1] >= crime.time - 3 then
            if prev and ((p[2] - prev[2]) ^ 2 + (p[3] - prev[3]) ^ 2) > 70 * 70 then reason = 'lost' break end
            prev = p
            if not lastKept or ((p[2] - lastKept[2]) ^ 2 + (p[3] - lastKept[3]) ^ 2) > 36 then
                pts[#pts + 1] = { x = p[2], y = p[3], z = p[4] }
                lastKept = p
            end
            if p[5] then reason = 'vehicle' break end
        end
    end
    if #pts == 0 then return { reason = 'none', crime = crime.id } end
    -- Spur endet hinter der Frische-Grenze
    local tail = trail[#trail]
    if reason == 'live' and os.time() - tail[1] > 15 then reason = 'lost' end

    local target
    if reason == 'live' then
        for s, id in pairs(Ids) do if id == crime.perp and GetPlayerName(s) then target = s end end
    end
    return { reason = reason, crime = crime.id, points = pts, target = target }
end)

-- Drogensuche an Person oder Fahrzeug
local function hasDrugs(invId)
    for _, item in ipairs(K9.drugItems) do
        local ok, n = pcall(function() return inv:Search(invId, 'count', item) end)
        if ok and (tonumber(n) or 0) > 0 then return true end
    end
    return false
end

lib.callback.register('ds_erm:k9Sniff', function(src, kind, ref)
    if not canHandle(src) then return nil end
    if kind == 'player' then
        local target = tonumber(ref)
        if not target or not GetPlayerName(target) then return nil end
        if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(GetPlayerPed(target))) > 12.0 then return nil end
        return hasDrugs(target)
    elseif kind == 'vehicle' then
        local plate = tostring(ref or ''):gsub('^%s+', ''):gsub('%s+$', '')
        if plate == '' then return nil end
        return hasDrugs('trunk' .. plate) or hasDrugs('glove' .. plate)
    end
end)
