-- Justizvollzug (Client): Haft, Haftkleidung, Arbeit im Hof, Fluchterkennung, Einlieferung am Ped

local J = Config.Jail
if not J or not J.enabled then return end

local P = J.prison
local inJail = nil          -- { rest, total, grund, arbeit }
local saved = nil           -- Kleidung vor der Haft
local lastDeath, startedAt = 0, 0

local function v3(v) return vector3(v.x, v.y, v.z) end
local B = J.breakout or {}
local tools, breakUntil = 0, 0

---------------------------------------------------------------------
-- Gefängnis-Zone (Polygon aus /jailzone oder Kreis aus der Config)
---------------------------------------------------------------------
local function zonePts() local z = GlobalState.ds_pol_jailzone return type(z) == 'table' and #z >= 3 and z or nil end
local function inPoly(x, y, pts)
    local inside, j = false, #pts
    for i = 1, #pts do
        local xi, yi, xj, yj = pts[i].x, pts[i].y, pts[j].x, pts[j].y
        if ((yi > y) ~= (yj > y)) and (x < (xj - xi) * (y - yi) / ((yj - yi) ~= 0 and (yj - yi) or 1e-9) + xi) then inside = not inside end
        j = i
    end
    return inside
end
local function edgeDist(x, y, pts)
    local best = math.huge
    for i = 1, #pts do
        local a, b = pts[i], pts[i % #pts + 1]
        local dx, dy = b.x - a.x, b.y - a.y
        local l = dx * dx + dy * dy
        local tt = l > 0 and math.max(0, math.min(1, ((x - a.x) * dx + (y - a.y) * dy) / l)) or 0
        local px, py = a.x + tt * dx, a.y + tt * dy
        best = math.min(best, math.sqrt((x - px) ^ 2 + (y - py) ^ 2))
    end
    return best
end
--- inside?, Abstand zur Grenze
local function zoneState(pos)
    local pts = zonePts()
    if pts then return inPoly(pos.x, pos.y, pts), edgeDist(pos.x, pos.y, pts) end
    local d = #(pos - v3(P.center))
    return d <= P.radius, math.abs(P.radius - d)
end
local function streetAt(c)
    local s1, s2 = GetStreetNameAtCoord(c.x, c.y, c.z)
    local a, b = GetStreetNameFromHashKey(s1), s2 ~= 0 and GetStreetNameFromHashKey(s2) or nil
    local zone = GetLabelText(GetNameOfZone(c.x, c.y, c.z))
    return ('%s%s%s'):format(a or '', b and (' / ' .. b) or '', (zone and zone ~= 'NULL') and (', ' .. zone) or '')
end

---------------------------------------------------------------------
-- Kleidung
---------------------------------------------------------------------
local function isFemale(ped) return GetEntityModel(ped) == joaat('mp_f_freemode_01') end

local function applyOutfit()
    local ped = cache.ped
    local m = GetEntityModel(ped)
    if m ~= joaat('mp_m_freemode_01') and m ~= joaat('mp_f_freemode_01') then return end
    local o = isFemale(ped) and J.outfit.female or J.outfit.male
    if not saved then
        saved = {}
        for comp in pairs(o) do saved[comp] = { GetPedDrawableVariation(ped, comp), GetPedTextureVariation(ped, comp), GetPedPaletteVariation(ped, comp) } end
        saved.hat = { GetPedPropIndex(ped, 0), GetPedPropTextureIndex(ped, 0) }
        saved.glasses = { GetPedPropIndex(ped, 1), GetPedPropTextureIndex(ped, 1) }
    end
    for comp, v in pairs(o) do SetPedComponentVariation(ped, comp, v[1], v[2], 0) end
    ClearPedProp(ped, 0)
end

local function restoreOutfit()
    if not saved then return end
    local ped = cache.ped
    for comp, v in pairs(saved) do
        if type(comp) == 'number' then SetPedComponentVariation(ped, comp, v[1], v[2], v[3] or 0) end
    end
    if saved.hat and saved.hat[1] >= 0 then SetPedPropIndex(ped, 0, saved.hat[1], saved.hat[2], true) end
    if saved.glasses and saved.glasses[1] >= 0 then SetPedPropIndex(ped, 1, saved.glasses[1], saved.glasses[2], true) end
    saved = nil
end

---------------------------------------------------------------------
-- Teleport
---------------------------------------------------------------------
local function teleport(c)
    local ped = cache.ped
    DoScreenFadeOut(400)
    while not IsScreenFadedOut() do Wait(10) end
    if IsPedInAnyVehicle(ped, false) then TaskLeaveVehicle(ped, GetVehiclePedIsIn(ped, false), 16) Wait(200) end
    RequestCollisionAtCoord(c.x, c.y, c.z)
    SetEntityCoords(ped, c.x, c.y, c.z - 0.98, false, false, false, false)
    SetEntityHeading(ped, c.w or 0.0)
    local t = GetGameTimer()
    while not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() - t < 3000 do Wait(10) end
    if c.ground then
        local ok, gz = GetGroundZFor_3dCoord(c.x, c.y, c.z + 50.0, false)
        if ok then SetEntityCoords(ped, c.x, c.y, gz, false, false, false, false) end
    end
    Wait(250)
    DoScreenFadeIn(600)
end

local function toYard()
    local s = P.spawns[math.random(1, #P.spawns)]
    teleport(s)
    startedAt = GetGameTimer()
end

local function hud() Nui('jail', inJail and { rest = inJail.rest, total = inJail.total, grund = inJail.grund, arbeit = inJail.arbeit, name = inJail.name, unit = inJail.unit } or false) end

---------------------------------------------------------------------
-- Ereignisse vom Server
---------------------------------------------------------------------
RegisterNetEvent('ds_polizei:jailStart', function(d, resume)
    local first = inJail == nil
    inJail = d
    breakUntil = 0
    if MDTOpen and CloseMDT then CloseMDT() end
    if not resume or #(GetEntityCoords(cache.ped) - v3(P.center)) > P.radius then toYard() end
    if first then saved = nil end
    applyOutfit()
    hud()
end)

RegisterNetEvent('ds_polizei:jailUpdate', function(d)
    if not inJail then return end
    inJail = d
    hud()
end)

RegisterNetEvent('ds_polizei:jailReturn', function(penalty)
    if not inJail then return end
    toYard()
    applyOutfit()
    if penalty then PlaySoundFrontend(-1, 'Beep_Red', 'DLC_HEIST_HACKING_SNAKE_SOUNDS', true) end
end)

RegisterNetEvent('ds_polizei:jailEnd', function(_, escaped)
    inJail = nil
    breakUntil = 0
    hud()
    lib.hideTextUI()
    if escaped then
        lib.notify({ title = J.name, description = 'Du bist draußen! Der Alarm läuft – die Polizei sucht dich jetzt.', type = 'error', duration = 12000 })
        PlaySoundFrontend(-1, 'TIMER_STOP', 'HUD_MINI_GAME_SOUNDSET', true)
        return
    end
    teleport(P.release)
    restoreOutfit()
end)

-- Nach dem Respawn (Krankenhaus) wieder Haftkleidung und zurück in den Hof
local function afterSpawn()
    if not inJail then return end
    SetTimeout(2500, function()
        if not inJail then return end
        if #(GetEntityCoords(cache.ped) - v3(P.center)) > P.radius then toYard() end
        applyOutfit()
    end)
end
AddEventHandler('playerSpawned', afterSpawn)
RegisterNetEvent('esx:onPlayerSpawn', afterSpawn)

---------------------------------------------------------------------
-- Haft: Fluchterkennung und lokale Restzeit
---------------------------------------------------------------------
CreateThread(function()
    local warned = false
    while true do
        if inJail then
            local ped = cache.ped
            if IsEntityDead(ped) then lastDeath = GetGameTimer() end
            local pos = GetEntityCoords(ped)
            local inside, edge = zoneState(pos)
            if not inside then
                -- nur nach dem Aufwachen im Krankenhaus bzw. direkt nach der Einlieferung zurück in den Hof – sonst ist es eine Flucht
                local grace = GetGameTimer() - lastDeath < 180000 or GetGameTimer() - startedAt < 15000
                if breakUntil > GetGameTimer() then
                    TriggerServerEvent('ds_polizei:jailEscape', streetAt(pos))
                    Wait(3000)
                elseif grace then
                    toYard()
                    applyOutfit()
                else
                    TriggerServerEvent('ds_polizei:jailEscape', streetAt(pos))
                    Wait(3000)
                end
                warned = false
            elseif edge < 15.0 and not warned and breakUntil <= GetGameTimer() then
                lib.notify({ title = J.name, description = (J.escape or {}).mode == 'teleport' and 'Du näherst dich dem Zaun. Wer ohne Ausbruch flieht, bekommt mehr Haft.' or 'Du näherst dich dem Zaun. Wer das Gelände verlässt, flieht – die Polizei wird sofort alarmiert.', type = 'warning' })
                warned = true
            elseif edge > 30.0 then
                warned = false
            end
            Wait(1000)
        else
            Wait(2000)
        end
    end
end)

-- Häftlinge: keine Waffen
CreateThread(function()
    while true do
        if inJail then
            DisablePlayerFiring(cache.playerId, true)
            DisableControlAction(0, 37, true)   -- Waffenrad
            Wait(0)
        else
            Wait(1000)
        end
    end
end)

---------------------------------------------------------------------
-- Arbeit im Hof
---------------------------------------------------------------------
local W = J.work or {}
local cooldown = {}
local busy = false
local shown = nil
local function hide() if shown then lib.hideTextUI() shown = nil end end

if W.enabled ~= false then
    for i, s in ipairs(W.spots or {}) do
        lib.points.new({
            coords = s.coords, distance = 25.0,
            nearby = function(self)
                if not inJail or busy then return end
                local ready = (cooldown[i] or 0) <= GetGameTimer()
                DrawMarker(2, s.coords.x, s.coords.y, s.coords.z + 0.15, 0, 0, 0, 0, 180.0, 0, 0.35, 0.35, 0.35, ready and 255 or 120, ready and 170 or 120, ready and 60 or 120, 180, true, true, 2, false, nil, nil, false)
                if self.currentDistance < 1.8 and ready then
                    local t = ('[E] %s (−%d Sek. Haft)'):format(s.label, W.reduce or 45)
                    if shown ~= t then lib.showTextUI(t, { position = 'left-center', icon = 'broom' }) shown = t end
                    if IsControlJustReleased(0, 38) then
                        hide()
                        busy = true
                        local ok = lib.progressBar({ duration = W.duration or 12000, label = s.label, useWhileDead = false, canCancel = true,
                            disable = { move = true, car = true, combat = true }, anim = s.scenario and { scenario = s.scenario } or nil })
                        ClearPedTasks(cache.ped)
                        busy = false
                        if ok and inJail then
                            cooldown[i] = GetGameTimer() + (W.cooldown or 60) * 1000
                            TriggerServerEvent('ds_polizei:jailWork', i)
                        end
                    end
                elseif self.isClosest then hide() end
            end,
            onExit = hide,
        })
    end
end

---------------------------------------------------------------------
-- Ausbruch: Werkzeug suchen, an einer Schwachstelle ausbrechen
---------------------------------------------------------------------
RegisterNetEvent('ds_polizei:jailTool', function(n) tools = tonumber(n) or 0 end)

RegisterNetEvent('ds_polizei:jailBreakOpen', function(d)
    breakUntil = GetGameTimer() + (d.seconds or 120) * 1000
    if d.exit then teleport(d.exit)
    elseif d.from then
        -- ohne festen Ausgang: von der Schwachstelle aus nach außen bis hinter die Zonengrenze (+12 m)
        local pts = zonePts()
        local cx, cy = P.center.x, P.center.y
        if pts then cx, cy = 0, 0 for _, q in ipairs(pts) do cx, cy = cx + q.x, cy + q.y end cx, cy = cx / #pts, cy / #pts end
        local dx, dy = d.from.x - cx, d.from.y - cy
        local len = math.sqrt(dx * dx + dy * dy)
        if len < 1 then dx, dy, len = 1, 0, 1 end
        dx, dy = dx / len, dy / len
        local x, y = d.from.x, d.from.y
        for _ = 1, 200 do
            x, y = x + dx * 2, y + dy * 2
            if not zoneState(vector3(x, y, d.from.z)) then break end
        end
        local h = (math.deg(math.atan(dy, dx)) - 90.0) % 360
        teleport({ x = x + dx * 12, y = y + dy * 12, z = d.from.z, w = h, ground = true })
    end
    PlaySoundFrontend(-1, 'Hack_Success', 'DLC_HEIST_BIOLAB_PREP_HACKING_SOUNDS', true)
    CreateThread(function()
        while inJail and breakUntil > GetGameTimer() do
            local left = math.ceil((breakUntil - GetGameTimer()) / 1000)
            lib.showTextUI(('Ausbruch: noch %d Sek. – raus aus dem Gelände!'):format(left), { position = 'top-center', icon = 'person-running' })
            Wait(500)
        end
        lib.hideTextUI()
    end)
end)

local function attempt(i, p)
    busy = true
    local ok, res = lib.callback.await('ds_polizei:jailBreakStart', false, i)
    if not ok then busy = false return Notify(res or 'Nicht möglich.', 'error', 7000) end
    local passed = lib.skillCheck(res.checks or { 'medium', 'hard', 'hard', 'hard' }, res.keys or { 'w', 'a', 's', 'd' })
    if passed then
        passed = lib.progressBar({ duration = res.duration, label = res.label or 'Ausbrechen …', canCancel = true, useWhileDead = false,
            disable = { move = true, car = true, combat = true }, anim = { dict = 'mini@repair', clip = 'fixing_a_ped' } })
        ClearPedTasks(cache.ped)
    end
    TriggerServerEvent('ds_polizei:jailBreakResult', res.token, passed and true or false)
    busy = false
end

if B.enabled then
    for i, p in ipairs(B.points or {}) do
        lib.points.new({
            coords = p.coords, distance = 6.0,
            nearby = function(self)
                if not inJail or busy or tools < 1 or breakUntil > GetGameTimer() then if self.isClosest then hide() end return end
                if self.currentDistance < 1.6 then
                    local txt = ('[E] %s'):format(p.action or 'Ausbrechen')
                    if shown ~= txt then lib.showTextUI(txt, { position = 'left-center', icon = 'screwdriver-wrench' }) shown = txt end
                    if IsControlJustReleased(0, 38) then hide() attempt(i, p) end
                elseif self.isClosest then hide() end
            end,
            onExit = hide,
        })
    end
    for i, s in ipairs(B.search or {}) do
        lib.points.new({
            coords = s.coords, distance = 5.0,
            nearby = function(self)
                if not inJail or busy then return end
                if self.currentDistance < 1.4 then
                    local txt = ('[E] %s durchsuchen'):format(s.label)
                    if shown ~= txt then lib.showTextUI(txt, { position = 'left-center', icon = 'magnifying-glass' }) shown = txt end
                    if IsControlJustReleased(0, 38) then
                        hide()
                        busy = true
                        local done = lib.progressBar({ duration = 6000, label = 'Durchsuchen …', canCancel = true, disable = { move = true, combat = true },
                            anim = { dict = 'amb@prop_human_bum_bin@idle_b', clip = 'idle_d' } })
                        ClearPedTasks(cache.ped)
                        busy = false
                        if done then
                            local ok, msg = lib.callback.await('ds_polizei:jailSearch', false, i)
                            if msg then Notify(msg, ok and 'success' or 'inform', 7000) end
                        end
                    end
                elseif self.isClosest then hide() end
            end,
            onExit = hide,
        })
    end
end

---------------------------------------------------------------------
-- Polizei: Alarm bei einem Ausbruch (Meldung, Ton, Blip am Fluchtort)
---------------------------------------------------------------------
RegisterNetEvent('ds_polizei:jailAlarm', function(d)
    lib.notify({ title = 'GEFÄNGNISAUSBRUCH', description = ('%s ist aus der %s geflohen%s. Resthaft %d HE – Haftbefehl erlassen.'):format(d.name or '?', d.anstalt or J.name,
        d.place and d.place ~= '' and (' – zuletzt ' .. d.place) or '', d.rest or 0), type = 'error', duration = 15000, icon = 'person-running' })
    PlaySoundFrontend(-1, 'TIMER_STOP', 'HUD_MINI_GAME_SOUNDSET', true)
    if not d.coords then return end
    local area = AddBlipForRadius(d.coords.x, d.coords.y, d.coords.z, 150.0)
    SetBlipColour(area, 1) SetBlipAlpha(area, 110) SetBlipFlashes(area, true)
    local b = AddBlipForCoord(d.coords.x, d.coords.y, d.coords.z)
    SetBlipSprite(b, 188) SetBlipColour(b, 1) SetBlipScale(b, 1.0) SetBlipFlashes(b, true)
    BeginTextCommandSetBlipName('STRING') AddTextComponentSubstringPlayerName('Ausbruch: ' .. (d.name or '?')) EndTextCommandSetBlipName(b)
    SetTimeout((d.seconds or 180) * 1000, function() RemoveBlip(area) RemoveBlip(b) end)
end)

-- GPS der Fußfessel eines Geflohenen (live für Beamte im Dienst, danach letzte Position)
local gpsBlips = {}
RegisterNetEvent('ds_polizei:jailGps', function(d)
    local b = gpsBlips[d.id]
    if d.left and d.left > 0 then
        if not b or not DoesBlipExist(b) then
            b = AddBlipForCoord(d.x, d.y, d.z)
            SetBlipSprite(b, 458) SetBlipColour(b, 1) SetBlipScale(b, 1.1) SetBlipFlashes(b, true) SetBlipCategory(b, 7)
            BeginTextCommandSetBlipName('STRING') AddTextComponentSubstringPlayerName('GPS Fußfessel: ' .. (d.name or '?')) EndTextCommandSetBlipName(b)
            gpsBlips[d.id] = b
        else
            SetBlipCoords(b, d.x, d.y, d.z)
        end
        return
    end
    if not b or not DoesBlipExist(b) then return end
    SetBlipCoords(b, d.x, d.y, d.z) SetBlipFlashes(b, false) SetBlipColour(b, 40) SetBlipAlpha(b, 180)
    BeginTextCommandSetBlipName('STRING') AddTextComponentSubstringPlayerName('Letzte GPS-Position: ' .. (d.name or '?')) EndTextCommandSetBlipName(b)
    lib.notify({ title = 'GPS Fußfessel', description = ('Signal von %s verloren – letzte Position ist markiert.'):format(d.name or '?'), type = 'warning', duration = 8000 })
    SetTimeout(((J.escape or {}).gps or {}).lastSeconds and J.escape.gps.lastSeconds * 1000 or 180000, function()
        if gpsBlips[d.id] == b then RemoveBlip(b) gpsBlips[d.id] = nil end
    end)
end)

---------------------------------------------------------------------
-- /jailzone – Gefängnis-Zone im Spiel abstecken (Führung / Server-Admins)
---------------------------------------------------------------------
local editing = false
local function drawZone(pts, z, r, g, b)
    for i = 1, #pts do
        local a, c = pts[i], pts[i % #pts + 1]
        DrawLine(a.x, a.y, z, c.x, c.y, z, r, g, b, 255)
        DrawLine(a.x, a.y, z - 1.0, c.x, c.y, z - 1.0, r, g, b, 160)
        DrawMarker(1, a.x, a.y, z - 2.0, 0, 0, 0, 0, 0, 0, 0.4, 0.4, 4.0, r, g, b, 160, false, false, 2, false, nil, nil, false)
    end
end

RegisterCommand((J.commands or {}).zone or 'jailzone', function(_, args)
    if editing then return end
    if not lib.callback.await('ds_polizei:jailZoneCan', false) then return Notify('Nur für die Führung und Server-Admins.', 'error') end
    if args[1] == 'reset' then
        local ok, err = lib.callback.await('ds_polizei:jailZoneReset', false)
        return Notify(ok and 'Zone gelöscht – es gilt wieder der Kreis aus der config.lua.' or (err or 'Fehler.'), ok and 'success' or 'error')
    end
    editing = true
    local pts = {}
    local old = zonePts()
    lib.showTextUI('Zone abstecken: am Zaun entlanggehen\n[E] Ecke setzen · [Backspace] letzte löschen\n[Enter] speichern · [X] abbrechen', { position = 'top-center', icon = 'draw-polygon' })
    while editing do
        local c = GetEntityCoords(cache.ped)
        for _, k in ipairs({ 38, 177, 191, 194, 73, 200 }) do DisableControlAction(0, k, true) end
        if old then drawZone(old, c.z + 1.0, 120, 120, 120) end
        if #pts > 0 then
            drawZone(#pts >= 3 and pts or pts, c.z + 1.5, 255, 200, 40)
            DrawLine(pts[#pts].x, pts[#pts].y, c.z + 1.5, c.x, c.y, c.z + 1.5, 255, 255, 255, 200)
        end
        if IsDisabledControlJustPressed(0, 38) then pts[#pts + 1] = { x = c.x, y = c.y } PlaySoundFrontend(-1, 'SELECT', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true) end
        if IsDisabledControlJustPressed(0, 177) or IsDisabledControlJustPressed(0, 194) then pts[#pts] = nil end
        if IsDisabledControlJustPressed(0, 191) then
            if #pts < 3 then Notify('Mindestens 3 Ecken.', 'error')
            else
                local ok, err = lib.callback.await('ds_polizei:jailZoneSave', false, pts)
                Notify(ok and ('Zone mit %d Ecken gespeichert.'):format(#pts) or (err or 'Fehler.'), ok and 'success' or 'error')
                if ok then editing = false end
            end
        end
        if IsDisabledControlJustPressed(0, 73) or IsDisabledControlJustPressed(0, 200) then editing = false Notify('Abgebrochen.') end
        Wait(0)
    end
    lib.hideTextUI()
end, false)
TriggerEvent('chat:addSuggestion', '/' .. ((J.commands or {}).zone or 'jailzone'), 'Gefängnis-Zone abstecken (Ausbruch/Flucht)', { { name = 'reset', help = 'optional: Zone löschen' } })

---------------------------------------------------------------------
-- Blip Gefängnis
---------------------------------------------------------------------
CreateThread(function()
    if not P.blip then return end
    local b = AddBlipForCoord(P.center.x, P.center.y, P.center.z)
    SetBlipSprite(b, P.blip.sprite or 189)
    SetBlipColour(b, P.blip.color or 47)
    SetBlipScale(b, P.blip.scale or 0.8)
    SetBlipAsShortRange(b, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(J.name)
    EndTextCommandSetBlipName(b)
end)

---------------------------------------------------------------------
-- Einlieferung am Ped (Polizei)
---------------------------------------------------------------------
local function intake(idx, point)
    local near = lib.getNearbyPlayers(GetEntityCoords(cache.ped), (J.targetRadius or 6.0), false)
    local ids = {}
    for _, p in ipairs(near) do ids[#ids + 1] = GetPlayerServerId(p.id) end
    local r = lib.callback.await('ds_polizei:jailNearby', false, ids)
    if not r or r.error then return Notify(r and r.error or 'Nicht möglich.', 'error') end
    local opts = {}
    for _, p in ipairs(r.rows) do
        opts[#opts + 1] = {
            title = p.name, description = p.jailed and 'sitzt bereits in Haft' or ('ID %d – einliefern'):format(p.src), icon = 'user-lock', disabled = p.jailed,
            onSelect = function()
                local inp = lib.inputDialog(('Einlieferung: %s'):format(p.name), {
                    { type = 'number', label = 'Haftzeit (HE)', description = ('1 HE = %d Sekunden, höchstens %d HE'):format(r.unit, r.max), min = 1, max = r.max, default = 10, required = true },
                    { type = 'textarea', label = 'Grund / Tatvorwürfe', required = true, min = 3, autosize = true },
                    { type = 'number', label = 'Akte (Nr., optional)', min = 1 },
                })
                if not inp then return end
                local ok, res = lib.callback.await('ds_polizei:jailIntakePed', false, idx, p.src, inp[1], inp[2], inp[3])
                Notify(ok and ('%s eingeliefert (%d HE).'):format(p.name, inp[1]) or (res or 'Einlieferung fehlgeschlagen.'), ok and 'success' or 'error', 7000)
            end,
        }
    end
    if #opts == 0 then opts[1] = { title = 'Niemand bei dir', description = ('Die festgenommene Person muss neben dir stehen (%d m).'):format(math.floor(J.targetRadius or 6)), icon = 'circle-info', readOnly = true } end
    lib.registerContext({ id = 'ds_pol_jail_intake', title = point.label or 'Einlieferung', options = opts })
    lib.showContext('ds_pol_jail_intake')
end

for idx, point in ipairs(J.intake or {}) do
    local c = point.coords
    local ped
    lib.points.new({
        coords = vector3(c.x, c.y, c.z), distance = 40.0,
        onEnter = function()
            if not point.ped then return end
            local hash = joaat(point.ped)
            if not IsModelInCdimage(hash) then return end
            lib.requestModel(hash)
            ped = CreatePed(4, hash, c.x, c.y, c.z - 1.0, c.w or 0.0, false, true)
            FreezeEntityPosition(ped, true)
            SetEntityInvincible(ped, true)
            SetBlockingOfNonTemporaryEvents(ped, true)
            TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_CLIPBOARD', 0, true)
            SetModelAsNoLongerNeeded(hash)
        end,
        onExit = function()
            if ped and DoesEntityExist(ped) then DeleteEntity(ped) end
            ped = nil
            hide()
        end,
        nearby = function(self)
            if not IsPolice() or inJail then return end
            if self.currentDistance <= (J.intakeRadius or 2.5) then
                local t = '[E] ' .. (point.label or 'Einlieferung')
                if shown ~= t then lib.showTextUI(t, { position = 'left-center', icon = 'user-lock' }) shown = t end
                if IsControlJustReleased(0, 38) then hide() intake(idx, point) end
            elseif self.isClosest then hide() end
        end,
    })
end

exports('IsJailed', function() return inJail ~= nil end)
