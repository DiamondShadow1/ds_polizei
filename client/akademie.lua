-- Polizei-Akademie (5.4.0): Theorieprüfung, Schießstand, Fahrprüfung
local AC = (Config.Streife or {}).Academy or {}
if AC.enabled == false then return end

local busy = false
local stage = nil          -- 'shoot' | 'drive' (Weg zum Startpunkt)

local function loadModel(m)
    local h = type(m) == 'number' and m or joaat(m)
    if not IsModelInCdimage(h) then return nil end
    RequestModel(h)
    local t = GetGameTimer()
    while not HasModelLoaded(h) and GetGameTimer() - t < 5000 do Wait(10) end
    return HasModelLoaded(h) and h or nil
end
local function txt(x, y, s, scale)
    SetTextFont(4) SetTextScale(scale or 0.5, scale or 0.5) SetTextColour(255, 255, 255, 235) SetTextOutline() SetTextCentre(true)
    BeginTextCommandDisplayText('STRING') AddTextComponentSubstringPlayerName(s) EndTextCommandDisplayText(x, y)
end
local function rel(start, fwd, right)
    local h = math.rad(start.w)
    local fx, fy = -math.sin(h), math.cos(h)
    local rx, ry = math.cos(h), math.sin(h)
    return vector3(start.x + fx * fwd + rx * right, start.y + fy * fwd + ry * right, start.z)
end

---------------------------------------------------------------------
-- Theorie
---------------------------------------------------------------------
local function theory(course, part)
    local qs = lib.callback.await('ds_polizei:stTheoryStart', false, course, part)
    if not qs or #qs == 0 then return Notify('Für diesen Teil gibt es keine Fragen.', 'error') end
    local answers = {}
    for i, q in ipairs(qs) do
        local opts = {}
        for n, a in ipairs(q.a) do opts[#opts + 1] = { value = n, label = a } end
        local r = lib.inputDialog(('Frage %d von %d'):format(i, #qs), {
            { type = 'select', label = q.q, options = opts, required = true },
        })
        if not r then return Notify('Prüfung abgebrochen.', 'error') end
        answers[i] = r[1]
    end
    local ok, passed, right, total = lib.callback.await('ds_polizei:stTheoryDone', false, answers)
    if not ok then return end
    lib.alertDialog({ header = passed and 'Bestanden!' or 'Nicht bestanden', centered = true,
        content = ('Du hast **%d von %d** Fragen richtig beantwortet.%s'):format(right, total, passed and '' or '\n\nDu kannst die Prüfung jederzeit wiederholen.') })
end

---------------------------------------------------------------------
-- Schießstand
---------------------------------------------------------------------
local function shooting()
    local sh = AC.shooting
    busy = true
    if not lib.callback.await('ds_polizei:stShootStart', false) then busy = false return end
    local h = loadModel(sh.prop or 'prop_range_target_01')
    local ped = PlayerPedId()
    SetCurrentPedWeapon(ped, joaat(sh.weapon), true)
    Notify(('Schießstand: %d Ziele, je %.1f Sekunden. Bereit machen!'):format(sh.targets, sh.showTime), 'inform', 5000)
    for i = 3, 1, -1 do
        local t = GetGameTimer()
        while GetGameTimer() - t < 1000 do txt(0.5, 0.4, tostring(i), 1.2) Wait(0) end
    end
    local hits = 0
    for n = 1, sh.targets do
        local pos = rel(sh.start, math.random(10, 24), math.random(-8, 8))
        local _, gz = GetGroundZFor_3dCoord(pos.x, pos.y, pos.z + 5.0, false)
        local obj = h and CreateObject(h, pos.x, pos.y, (gz or pos.z), false, false, false) or nil
        if obj then SetEntityHeading(obj, sh.start.w + 180.0) FreezeEntityPosition(obj, true) end
        local base = obj and GetEntityCoords(obj) or vector3(pos.x, pos.y, gz or pos.z)
        local hit = false
        local t = GetGameTimer()
        while GetGameTimer() - t < sh.showTime * 1000 and not hit do
            if not obj then DrawMarker(28, base.x, base.y, base.z + 1.2, 0, 0, 0, 0, 0, 0, 0.4, 0.4, 0.4, 255, 60, 60, 200, false, false, 2, false, nil, nil, false) end
            if IsPedShooting(ped) then
                local ok, ic = GetPedLastWeaponImpactCoord(ped)
                if ok and #(vector3(ic.x, ic.y, 0) - vector3(base.x, base.y, 0)) < 0.55 and ic.z > base.z and ic.z < base.z + 2.2 then hit = true end
            end
            txt(0.5, 0.06, ('Ziel %d/%d  ·  Treffer %d'):format(n, sh.targets, hits), 0.55)
            Wait(0)
        end
        if hit then hits = hits + 1 PlaySoundFrontend(-1, 'HACKING_SUCCESS', 'HUD_MINI_GAME_SOUNDSET', true) end
        if obj then DeleteEntity(obj) end
        Wait(250)
    end
    local ok, passed = lib.callback.await('ds_polizei:stShootDone', false, hits)
    busy = false
    if ok then
        lib.alertDialog({ header = passed and 'Schießstand bestanden!' or 'Schießstand nicht bestanden', centered = true,
            content = ('**%d von %d** Treffern (nötig: %d).'):format(hits, sh.targets, sh.pass) })
    end
end

---------------------------------------------------------------------
-- Fahrprüfung
---------------------------------------------------------------------
local function driving()
    local dr = AC.driving
    local h = loadModel(dr.vehicle or 'police')
    if not h then return Notify('Prüfungsfahrzeug fehlt.', 'error') end
    busy = true
    local s = dr.start
    local veh = CreateVehicle(h, s.x, s.y, s.z, s.w, true, false)
    SetVehicleOnGroundProperly(veh)
    SetVehicleNumberPlateText(veh, 'AKADEMIE')
    SetEntityAsMissionEntity(veh, true, true)
    TaskWarpPedIntoVehicle(PlayerPedId(), veh, -1)
    local points = {}
    for _, p in ipairs(dr.course) do points[#points + 1] = rel(s, p[1], p[2]) end
    local startHealth = GetVehicleBodyHealth(veh)
    local startT = GetGameTimer()
    local idx, ok, outSince = 1, false, nil
    local cp, blip
    local function setCp()
        if cp then DeleteCheckpoint(cp) end
        if blip then RemoveBlip(blip) end
        local p, nxt = points[idx], points[idx + 1] or points[idx]
        local _, gz = GetGroundZFor_3dCoord(p.x, p.y, p.z + 5.0, false)
        cp = CreateCheckpoint(idx == #points and 4 or 0, p.x, p.y, (gz or p.z) + 1.0, nxt.x, nxt.y, nxt.z, 6.0, 255, 200, 40, 150, 0)
        blip = AddBlipForCoord(p.x, p.y, p.z)
        SetBlipRoute(blip, true)
    end
    setCp()
    Notify(('Fahrprüfung: %d Checkpoints, %d Sekunden, möglichst ohne Schaden.'):format(#points, dr.timeLimit), 'inform', 6000)
    while true do
        local ped = PlayerPedId()
        if not DoesEntityExist(veh) or IsEntityDead(veh) then break end
        if GetVehiclePedIsIn(ped, false) ~= veh then
            outSince = outSince or GetGameTimer()
            if GetGameTimer() - outSince > 10000 then break end
        else outSince = nil end
        local secs = (GetGameTimer() - startT) / 1000
        local dmg = math.max(0, startHealth - GetVehicleBodyHealth(veh))
        txt(0.5, 0.06, ('Checkpoint %d/%d  ·  %d s / %d s  ·  Schaden %d / %d'):format(idx, #points, math.floor(secs), dr.timeLimit, math.floor(dmg), dr.maxDamage), 0.5)
        if #(GetEntityCoords(veh) - points[idx]) < 7.0 then
            PlaySoundFrontend(-1, 'CHECKPOINT_NORMAL', 'HUD_MINI_GAME_SOUNDSET', true)
            idx = idx + 1
            if idx > #points then ok = true break end
            setCp()
        end
        if secs > dr.timeLimit * 2 then break end
        Wait(0)
    end
    if cp then DeleteCheckpoint(cp) end
    if blip then RemoveBlip(blip) end
    local secs = math.floor((GetGameTimer() - startT) / 1000)
    local dmg = DoesEntityExist(veh) and math.floor(math.max(0, startHealth - GetVehicleBodyHealth(veh))) or 9999
    if DoesEntityExist(veh) then
        TaskLeaveVehicle(PlayerPedId(), veh, 0)
        Wait(1500)
        DeleteEntity(veh)
    end
    local r, passed = lib.callback.await('ds_polizei:stDriveDone', false, ok, secs, dmg)
    busy = false
    if r then
        lib.alertDialog({ header = passed and 'Fahrprüfung bestanden!' or 'Fahrprüfung nicht bestanden', centered = true,
            content = ok and ('Zeit **%d s** (max. %d) · Schaden **%d** (max. %d)'):format(secs, dr.timeLimit, dmg, dr.maxDamage) or 'Die Prüfung wurde abgebrochen.' })
    end
end

---------------------------------------------------------------------
-- Menü an der Akademie
---------------------------------------------------------------------
local function menu()
    local list = lib.callback.await('ds_polizei:stAcademy', false)
    if not list then return Notify('Nur für Polizeibeamte.', 'error') end
    local opts = {}
    for _, c in ipairs(list) do
        opts[#opts + 1] = { title = c.label, icon = c.done and 'circle-check' or 'graduation-cap', disabled = true,
            description = c.done and 'Bestanden' or (#c.parts == 0 and 'Wird von der Leitung eingetragen' or nil) }
        for _, p in ipairs(c.parts) do
            local label = ('   %s %s'):format(p.ok and '✔' or '•', p.label)
            opts[#opts + 1] = { title = label, description = p.ok and 'bestanden – erneut ablegen' or 'starten',
                onSelect = function()
                    if p.id:find('^theorie') then CreateThread(function() theory(c.id, p.id) end)
                    elseif p.id == 'schiessen' then
                        stage = 'shoot' SetNewWaypoint(AC.shooting.start.x, AC.shooting.start.y)
                        Notify('Fahre zum Schießstand (Wegpunkt) und drücke dort [E].', 'inform', 7000)
                    elseif p.id == 'fahren' then
                        stage = 'drive' SetNewWaypoint(AC.driving.start.x, AC.driving.start.y)
                        Notify('Fahre zum Prüfungsgelände (Wegpunkt) und drücke dort [E].', 'inform', 7000)
                    end
                end }
        end
    end
    lib.registerContext({ id = 'ds_pol_academy', title = 'Polizei-Akademie', options = opts })
    lib.showContext('ds_pol_academy')
end

CreateThread(function()
    local shown
    local function ui(key, t)
        if t then if shown ~= key then lib.showTextUI(t, { position = 'left-center' }) shown = key end
        elseif key and shown == key then lib.hideTextUI() shown = nil end
    end
    while true do
        local wait = 1000
        if OnDuty and not busy then
            local pc = GetEntityCoords(PlayerPedId())
            local dA = #(pc - AC.point)
            local dS = stage == 'shoot' and #(pc - vector3(AC.shooting.start.x, AC.shooting.start.y, AC.shooting.start.z)) or 999
            local dD = stage == 'drive' and #(pc - vector3(AC.driving.start.x, AC.driving.start.y, AC.driving.start.z)) or 999
            if dA < 15.0 or dS < 25.0 or dD < 25.0 then wait = 0 end
            if dA < 1.8 then
                ui('a', '[E] Polizei-Akademie')
                if IsControlJustPressed(0, 38) then menu() end
            elseif dS < 3.0 then
                ui('s', '[E] Schießstand starten')
                if IsControlJustPressed(0, 38) and not IsPedInAnyVehicle(PlayerPedId(), false) then stage = nil ui('s', nil) CreateThread(shooting) end
            elseif dD < 8.0 then
                ui('d', '[E] Fahrprüfung starten')
                if IsControlJustPressed(0, 38) then stage = nil ui('d', nil) CreateThread(driving) end
            else
                ui(shown, nil)
            end
            if dS < 25.0 then local c = AC.shooting.start DrawMarker(1, c.x, c.y, c.z - 1.0, 0, 0, 0, 0, 0, 0, 1.2, 1.2, 0.4, 60, 140, 255, 140, false, false, 2, false, nil, nil, false) end
            if dD < 25.0 then local c = AC.driving.start DrawMarker(1, c.x, c.y, c.z - 1.0, 0, 0, 0, 0, 0, 0, 3.0, 3.0, 0.4, 255, 200, 40, 140, false, false, 2, false, nil, nil, false) end
        elseif shown then ui(shown, nil) end
        Wait(wait)
    end
end)
