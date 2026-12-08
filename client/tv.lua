-- Wachen-TV (Client, ab 4.5.0): Lagebild, Fahndung, Dienstanweisungen, Justizvollzug und Wetter auf einem Fernseher in der Wache
-- Die Seite html/tv.html wird als DUI geladen und auf das Rendertarget des Fernsehers gezeichnet.
local TV = Config.TV or {}
if TV.enabled == false then return end

local RES = GetCurrentResourceName()
local PFX = 'ds_pol'
local W, Hh = (TV.resolution or {})[1] or 1280, (TV.resolution or {})[2] or 720
local list = {}             -- alle Wachen-TVs vom Server
local spawned = {}          -- [id] = Objekt
local dui, txdName, txnName, txdN = nil, nil, 'screen', 0
local lastNear = 0
local rts = {}              -- [rendertarget] = renderId

local function rtName(model) return (TV.models or {})[model] or 'tvscreen' end

-- Nahansicht: derselbe Bildschirm gestochen scharf als Vollbild (eigene DUI in Bildschirmauflösung)
local view = nil            -- { dui, txd, tv }
local function duiUrl(s, z, hold) return ('nui://%s/html/tv.html?s=%s&z=%s&hold=%s&lang=%s'):format(RES, s, z, hold or 1, Locale.lang) end
local function sendAll(msg)
    local s = json.encode(msg)
    if dui then SendDuiMessage(dui, s) end
    if view and view.dui then SendDuiMessage(view.dui, s) end
end

AddEventHandler('ds_polizei:localeChanged', function(lang) sendAll({ action = 'lang', lang = lang }) end)

local function notify(text, typ) Notify(text, typ) end
local TVW = TV.weather or {}

---------------------------------------------------------------------
-- Wetter vom Server (wird von jedem Weather-Sync-Script an alle Spieler verteilt, daher hier im Client gelesen)
---------------------------------------------------------------------
local WX = {
    EXTRASUNNY = { 'Sonnig', 'sun', 27 },        CLEAR = { 'Klar', 'sun', 23 },              NEUTRAL = { 'Heiter', 'sun', 21 },
    CLOUDS = { 'Wolkig', 'cloud-sun', 19 },      OVERCAST = { 'Bedeckt', 'cloud', 16 },      CLEARING = { 'Aufklarend', 'cloud-sun-rain', 17 },
    RAIN = { 'Regen', 'rain', 13 },              THUNDER = { 'Gewitter', 'bolt', 12 },       SMOG = { 'Dunstig', 'fog', 21 },
    FOGGY = { 'Nebel', 'fog', 11 },              XMAS = { 'Schneefall', 'snow', -3 },        SNOW = { 'Schnee', 'snow', -2 },
    SNOWLIGHT = { 'Leichter Schnee', 'snow', 0 }, BLIZZARD = { 'Schneesturm', 'snow', -8 },  HALLOWEEN = { 'Nebel', 'fog', 9 },
    RAIN_HALLOWEEN = { 'Regen', 'rain', 10 },    SNOW_HALLOWEEN = { 'Schnee', 'snow', -2 },
}
local WXHASH = {}
for k in pairs(WX) do
    local hh = joaat(k)
    WXHASH[hh], WXHASH[hh & 0xFFFFFFFF] = k, k
    if hh > 0x7FFFFFFF then WXHASH[hh - 0x100000000] = k end
end
local function wxKey(h)
    h = tonumber(h)
    if not h then return nil end
    h = math.floor(h)
    return WXHASH[h] or WXHASH[h & 0xFFFFFFFF]
end

local function weatherNow()
    local a, b, p = GetWeatherTypeTransition()
    local cur = wxKey((p or 0) > 0.5 and b or a) or wxKey(GetPrevWeatherTypeHashName()) or 'CLEAR'
    local nxt = wxKey(GetNextWeatherTypeHashName()) or cur
    local h, m = GetClockHours(), GetClockMinutes()
    local w = WX[cur]
    local temp = w[3] + 4.5 * math.cos(((h + m / 60) - 15) / 24 * 2 * math.pi)
    local unit = (TVW and TVW.unit) or 'C'
    if unit == 'F' then temp = temp * 9 / 5 + 32 end
    local night = h < 6 or h >= 21
    return {
        key = cur, label = w[1], icon = (night and w[2] == 'sun') and 'moon' or w[2], temp = math.floor(temp + 0.5), unit = unit,
        wind = math.floor((GetWindSpeed() or 0) * 3.6 + 0.5), night = night,
        next = nxt ~= cur and { label = WX[nxt][1], icon = WX[nxt][2] } or nil,
        game = ('%02d:%02d'):format(h, m),
    }
end

---------------------------------------------------------------------
-- Katastrophen aus ds_naturgewalten (GlobalState.ng_disasters) → Alarm-Bildschirm
---------------------------------------------------------------------
local function ngAlerts()
    if TV.disasters == false or GetResourceState('ds_naturgewalten') ~= 'started' then return {} end
    local now = GetCloudTimeAsInt()
    local out = {}
    for _, d in ipairs(GlobalState.ng_disasters or {}) do
        if type(d) == 'table' and not d.silent and not d.parent then
            out[#out + 1] = { id = d.id, label = d.label, title = d.title, text = d.text, severity = d.severity, icon = d.icon, stufe = d.stufe, place = d.place,
                tips = d.tips, toActive = math.floor((d.start or now) + (d.warn or 0) - now), left = math.floor((d.ends or now) - now) }
        end
    end
    return out
end

local lastAlarm = nil
local function pushAlarm(force)
    if not dui and not view then return end
    local list = ngAlerts()
    local ids = {}
    for _, a in ipairs(list) do ids[#ids + 1] = ('%s:%s:%s'):format(a.id, a.severity, a.toActive > 0 and 'w' or 'a') end
    local key = table.concat(ids, ',')
    if not force and key == lastAlarm then return end
    lastAlarm = key
    sendAll({ action = 'alarm', data = list })
end
AddStateBagChangeHandler('ng_disasters', 'global', function() SetTimeout(500, function() pushAlarm(true) end) end)

-- Echte Temperatur und Wind aus ds_naturgewalten, wenn vorhanden
local function ngWeather(w)
    if GetResourceState('ds_naturgewalten') ~= 'started' then return w end
    local ok, d = pcall(function() return exports.ds_naturgewalten:GetWeatherData() end)
    if not ok or type(d) ~= 'table' then return w end
    local t = WX[d.type or ''] and d.type or w.key
    local h = GetClockHours()
    local night = h < 6 or h >= 21
    w.key, w.label = t, d.label or (WX[t] and WX[t][1]) or w.label
    w.icon = (night and WX[t] and WX[t][2] == 'sun') and 'moon' or (WX[t] and WX[t][2]) or w.icon
    if d.temp then w.temp = math.floor((w.unit == 'F' and (d.temp * 9 / 5 + 32) or d.temp) + 0.5) end
    if d.wind then w.wind = math.floor(d.wind * 3.6 + 0.5) end
    if d.next and d.next ~= t and WX[d.next] then w.next = { label = WX[d.next][1], icon = WX[d.next][2] } elseif d.next == t then w.next = nil end
    return w
end

local function pushWeather()
    if (dui or view) and TVW.enabled ~= false then sendAll({ action = 'weather', data = ngWeather(weatherNow()) }) end
end


RegisterNetEvent('ds_polizei:tvList', function(l) list = l or {} end)
CreateThread(function() Wait(4000) TriggerServerEvent('ds_polizei:tvRequest') end)

---------------------------------------------------------------------
-- Fernseher aufstellen (nur eigene Objekte, nicht vernetzt) und abbauen
---------------------------------------------------------------------
local function spawnTv(t)
    if t.existing or spawned[t.id] then return end
    local hash = joaat(t.model)
    if not IsModelInCdimage(hash) then return end
    lib.requestModel(hash, 5000)
    local o = CreateObjectNoOffset(hash, t.x, t.y, t.z, false, false, false)
    SetEntityHeading(o, t.heading or 0.0)
    FreezeEntityPosition(o, true)
    SetEntityInvincible(o, true)
    SetModelAsNoLongerNeeded(hash)
    spawned[t.id] = o
end

local function despawnTv(id)
    local o = spawned[id]
    if o and DoesEntityExist(o) then DeleteEntity(o) end
    spawned[id] = nil
end

---------------------------------------------------------------------
-- DUI
---------------------------------------------------------------------
local lastData, lastWx = 0, 0
local function pushData()
    lastData = GetGameTimer()
    local d = lib.callback.await('ds_polizei:tvData', false)
    if d and (dui or view) then sendAll({ action = 'data', data = d }) end
    pushWeather()
    pushAlarm(true)
end

local function ensureDui()
    if dui then return true end
    dui = CreateDui(duiUrl(TV.textScale or 1.35, 1), W, Hh)
    local t = GetGameTimer()
    while not IsDuiAvailable(dui) and GetGameTimer() - t < 8000 do Wait(50) end
    txdN = txdN + 1
    txdName = ('ds_pol_tv_%d'):format(txdN)
    local txd = CreateRuntimeTxd(txdName)
    CreateRuntimeTextureFromDuiHandle(txd, txnName, GetDuiHandle(dui))
    -- die Seite braucht einen Moment zum Laden: Daten nach dem Start noch zweimal schicken
    SetTimeout(1500, pushData)
    SetTimeout(5000, pushData)
    return true
end

local function destroyDui()
    if dui then DestroyDui(dui) dui = nil end
    for name in pairs(rts) do ReleaseNamedRendertarget(name) end
    rts = {}
end

local function renderId(name, model)
    if not rts[name] then
        if not IsNamedRendertargetRegistered(name) then RegisterNamedRendertarget(name, false) end
        rts[name] = true
    end
    if not IsNamedRendertargetLinked(joaat(model)) then LinkNamedRendertarget(joaat(model)) end
    return GetNamedRendertargetRenderId(name)
end


---------------------------------------------------------------------
-- Hauptschleife: nahe Fernseher zeichnen
---------------------------------------------------------------------
CreateThread(function()
    local dist = TV.distance or 25.0
    while true do
        local pos = GetEntityCoords(cache.ped)
        local near = {}
        for _, t in ipairs(list) do
            local d = #(pos - vector3(t.x, t.y, t.z))
            if d < 80.0 then spawnTv(t) elseif spawned[t.id] then despawnTv(t.id) end
            if d < dist then near[#near + 1] = t end
        end
        if #near == 0 then
            if dui and GetGameTimer() - lastNear > 60000 then destroyDui() end
            Wait(1000)
        else
            lastNear = GetGameTimer()
            ensureDui()
            if GetGameTimer() - lastData > (TV.refresh or 20) * 1000 then CreateThread(pushData)
            elseif GetGameTimer() - (lastWx or 0) > 10000 then lastWx = GetGameTimer() pushWeather() end
            pushAlarm(false)
            -- ein Rendertarget pro Modelltyp (alle Fernseher desselben Modells zeigen dasselbe Bild)
            local targets, seen = {}, {}
            for _, t in ipairs(near) do
                local name = rtName(t.model)
                if not seen[name] then seen[name] = true targets[#targets + 1] = { name = name, model = t.model } end
            end
            local untilT = GetGameTimer() + 1000
            while GetGameTimer() < untilT do
                for _, tg in ipairs(targets) do
                    local id = renderId(tg.name, tg.model)
                    if id and id ~= 0 then
                        SetTextRenderId(id)
                        SetScriptGfxDrawOrder(4)
                        SetScriptGfxDrawBehindPausemenu(true)
                        DrawSprite(txdName, txnName, 0.5, 0.5, 1.0, 1.0, 0.0, 255, 255, 255, 255)
                        SetTextRenderId(GetDefaultScriptRendertargetRenderId())
                    end
                end
                Wait(0)
            end
        end
    end
end)

---------------------------------------------------------------------
-- Nahansicht: [E] am Fernseher → Vollbild in Bildschirmauflösung, Pfeiltasten blättern
---------------------------------------------------------------------
local CV = TV.closeView or {}
local placing = false       -- /pdtv bzw. /dojtv läuft gerade
local function closeView()
    if not view then return end
    if view.dui then DestroyDui(view.dui) end
    view = nil
    lib.hideTextUI()
end

local function openView(t)
    if view then return end
    local _, sh = GetActiveScreenResolution()
    local z = math.min(2.0, math.max(1.0, (sh or 1080) / 720))
    local d = CreateDui(duiUrl(1, z, CV.hold or 3), math.floor(1280 * z), math.floor(720 * z))
    local t0 = GetGameTimer()
    while not IsDuiAvailable(d) and GetGameTimer() - t0 < 8000 do Wait(50) end
    txdN = txdN + 1
    local name = ('%s_tvview_%d'):format(PFX, txdN)
    local txd = CreateRuntimeTxd(name)
    CreateRuntimeTextureFromDuiHandle(txd, 'screen', GetDuiHandle(d))
    view = { dui = d, txd = name, tv = t }
    SetTimeout(700, function() CreateThread(pushData) end)
    SetTimeout(2500, function() CreateThread(pushData) end)
    lib.showTextUI('[←] [→] Seite wechseln  \n[E] schließen', { position = 'left-center', icon = 'tv' })
    CreateThread(function()
        local tpos = vector3(t.x, t.y, t.z)
        while view do
            DisableAllControlActions(0)
            EnableControlAction(0, 249, true)   -- Sprechen (pma-voice)
            HideHudAndRadarThisFrame()
            local a = GetAspectRatio(false)
            local w, h = 1.0, 1.0
            if a > 16 / 9 then w = (16 / 9) / a else h = a / (16 / 9) end
            SetScriptGfxDrawOrder(7)
            DrawRect(0.5, 0.5, 1.0, 1.0, 0, 0, 0, 235)
            DrawSprite(view.txd, 'screen', 0.5, 0.5, w, h, 0.0, 255, 255, 255, 255)
            if IsDisabledControlJustReleased(0, 174) then SendDuiMessage(view.dui, json.encode({ action = 'page', dir = -1 })) end
            if IsDisabledControlJustReleased(0, 175) then SendDuiMessage(view.dui, json.encode({ action = 'page', dir = 1 })) end
            if IsDisabledControlJustReleased(0, 38) or IsDisabledControlJustReleased(0, 177) or IsDisabledControlJustReleased(0, 194)
                or IsDisabledControlJustReleased(0, 200) or IsDisabledControlJustReleased(0, 322)
                or IsEntityDead(cache.ped) or #(GetEntityCoords(cache.ped) - tpos) > (CV.distance or 4.0) + 3.0 then
                if IsDisabledControlJustReleased(0, 200) or IsDisabledControlJustReleased(0, 322) then SetPauseMenuActive(false) end
                closeView()
            end
            Wait(0)
        end
    end)
end

if CV.enabled ~= false then
    CreateThread(function()
        local shown = false
        while true do
            local wait = 750
            if not view and not placing and #list > 0 then
                local pos, best, bd = GetEntityCoords(cache.ped), nil, CV.distance or 4.0
                for _, t in ipairs(list) do
                    local d = #(pos - vector3(t.x, t.y, t.z))
                    if d < bd then best, bd = t, d end
                end
                if best and not IsPedInAnyVehicle(cache.ped, false) then
                    wait = 0
                    if not shown then lib.showTextUI('[E] Bildschirm ansehen', { position = 'left-center', icon = 'tv' }) shown = true end
                    if IsControlJustReleased(0, 38) then lib.hideTextUI() shown = false openView(best) end
                elseif shown then lib.hideTextUI() shown = false end
            elseif shown and not view then lib.hideTextUI() shown = false end
            Wait(wait)
        end
    end)
end
AddEventHandler('onResourceStop', function(r) if r == RES then closeView() end end)

---------------------------------------------------------------------
-- /pdtv – Wachen-TV aufstellen (Führung / Server-Admins)
---------------------------------------------------------------------

local function modelMenu()
    local opts = {}
    for model, rt in pairs(TV.models or {}) do opts[#opts + 1] = { value = model, label = ('%s (%s)'):format(model, rt) } end
    table.sort(opts, function(a, b) return a.value == (TV.defaultModel or 'prop_tv_flat_01') or (b.value ~= (TV.defaultModel or 'prop_tv_flat_01') and a.value < b.value) end)
    local r = lib.inputDialog('Wachen-TV aufstellen', {
        { type = 'select', label = 'Modell', options = opts, default = TV.defaultModel or 'prop_tv_flat_01', required = true },
        { type = 'input', label = 'Bezeichnung (optional)', placeholder = 'z. B. Foyer' },
    })
    return r and r[1], r and r[2]
end

local function place()
    if placing then return end
    local model, label = modelMenu()
    if not model then return end
    local hash = joaat(model)
    if not IsModelInCdimage(hash) then return notify('Dieses Modell gibt es nicht.', 'error') end
    lib.requestModel(hash, 5000)
    local ped = cache.ped
    local fwd, height, rot = 1.4, 0.55, GetEntityHeading(ped) + 180.0
    local base = GetEntityCoords(ped)
    local o = CreateObjectNoOffset(hash, base.x, base.y, base.z, false, false, false)
    SetEntityAlpha(o, 190, false)
    SetEntityCollision(o, false, false)
    FreezeEntityPosition(o, true)
    placing = true
    lib.showTextUI('[←/→] drehen  [↑/↓] Höhe  [Mausrad] Abstand  [Shift] schneller  \n[Enter] aufstellen  [Backspace] abbrechen', { position = 'top-center', icon = 'tv' })
    local result
    while placing do
        local fast = IsControlPressed(0, 21) and 4.0 or 1.0
        for _, k in ipairs({ 14, 15, 16, 17, 24, 25, 172, 173, 174, 175, 177, 191, 194, 199, 200, 241, 242 }) do DisableControlAction(0, k, true) end
        if IsDisabledControlPressed(0, 174) then rot = rot + 1.2 * fast end
        if IsDisabledControlPressed(0, 175) then rot = rot - 1.2 * fast end
        if IsDisabledControlPressed(0, 172) then height = height + 0.006 * fast end
        if IsDisabledControlPressed(0, 173) then height = height - 0.006 * fast end
        if IsDisabledControlJustPressed(0, 241) then fwd = math.min(6.0, fwd + 0.08 * fast) end
        if IsDisabledControlJustPressed(0, 242) then fwd = math.max(0.4, fwd - 0.08 * fast) end
        local p = GetEntityCoords(ped)
        local h = math.rad(GetEntityHeading(ped))
        local pos = vector3(p.x - math.sin(h) * fwd, p.y + math.cos(h) * fwd, p.z + height)
        SetEntityCoordsNoOffset(o, pos.x, pos.y, pos.z, false, false, false)
        SetEntityHeading(o, rot)
        if IsDisabledControlJustPressed(0, 191) or IsDisabledControlJustPressed(0, 201) then
            result = { x = pos.x, y = pos.y, z = pos.z, heading = rot % 360.0, model = model, label = label }
            placing = false
        elseif IsDisabledControlJustPressed(0, 194) or IsDisabledControlJustPressed(0, 200) then
            placing = false
        end
        Wait(0)
    end
    lib.hideTextUI()
    DeleteEntity(o)
    SetModelAsNoLongerNeeded(hash)
    if not result then return notify('Abgebrochen.') end
    local ok, err = lib.callback.await('ds_polizei:tvAdd', false, result)
    notify(ok and 'Wachen-TV aufgestellt. Er zeigt ab sofort das Lagebild.' or (err or 'Fehler.'), ok and 'success' or 'error')
end

RegisterCommand(TV.command or 'dojtv', function(_, args)
    if not lib.callback.await('ds_polizei:tvCanPlace', false) then return notify('Nur für die Führung und Server-Admins.', 'error') end
    local sub = args[1] and args[1]:lower() or ''
    if sub == 'entfernen' or sub == 'remove' then
        local ok, err = lib.callback.await('ds_polizei:tvRemove', false)
        return notify(ok and 'Wachen-TV entfernt.' or (err or 'Fehler.'), ok and 'success' or 'error')
    end
    place()
end, false)
TriggerEvent('chat:addSuggestion', '/' .. (TV.command or 'pdtv'), 'Wachen-TV mit Lagebild aufstellen', { { name = 'entfernen', help = 'optional: nächsten Wachen-TV entfernen' } })

AddEventHandler('onResourceStop', function(res)
    if res ~= RES then return end
    for id in pairs(spawned) do despawnTv(id) end
    destroyDui()
    if placing then placing = false lib.hideTextUI() end
end)
