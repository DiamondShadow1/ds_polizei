-- Pulsmessgerät: Puls und Vitalwerte einer Person messen (Erste Hilfe, Vernehmung)
-- Der Beamte legt das Gerät an, der Monitor zeigt die Werte live. Die gemessene Person
-- kann mit einer Taste nervös reagieren (Rollenspiel bei der Vernehmung) – der Puls steigt.

local C = Config.Pulse or {}
if C.enabled == false then return end

local inv = exports.ox_inventory
local sessions = {}   -- [beamter] = { target, ends, last, saved }
local nervous = {}    -- [ziel] = { level, at }
local nervousCd = {}

local function hasItem(src, name)
    if not name then return true end
    local ok, n = pcall(function() return inv:Search(src, 'count', name) end)
    return ok and (n or 0) > 0
end

local function canUse(src)
    if DS.Context(src) then
        if C.requireDuty ~= false and not Duty[src] then return false, 'Du musst im Dienst sein.' end
        return true
    end
    local x = DS.GetPlayer(src)
    if x and x.job and C.extraJobs and C.extraJobs[x.job.name] then return true end
    return false, 'Mit dem Pulsmessgerät kannst du nichts anfangen.'
end

local function dist(a, b) return #(GetEntityCoords(GetPlayerPed(a)) - GetEntityCoords(GetPlayerPed(b))) end

-- Ruhepuls: für jede Person gleichbleibend
local function resting(src)
    local id = DS.GetIdentifier(src) or tostring(src)
    local h = 7
    for i = 1, #id do h = (h * 31 + id:byte(i)) % 1000003 end
    local lo, hi = (C.resting or { 58, 82 })[1], (C.resting or { 58, 82 })[2]
    return lo + h % (hi - lo + 1)
end

local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
local function jitter(n) return (math.random() * 2 - 1) * n end

---------------------------------------------------------------------
-- Werte berechnen
---------------------------------------------------------------------
function DS.ComputeVitals(target, v)
    v = type(v) == 'table' and v or {}
    local r = { rest = resting(target), hints = {} }
    local hp = clamp(tonumber(v.health) or 1.0, 0.0, 1.0)
    local ex = clamp(tonumber(v.exertion) or 0.0, 0.0, 1.0)
    local st = Player(target).state

    if v.dead then
        if C.deadFlatline ~= false then
            r.hr, r.spo2, r.sys, r.dia, r.rr = 0, 0, 0, 0, 0
            r.rhythm, r.conscious, r.level = 'Asystolie', 'keine Vitalzeichen', 'crit'
            r.hints[#r.hints + 1] = 'Keine Vitalzeichen – sofort Reanimation einleiten und Rettungsdienst alarmieren!'
        else
            r.hr, r.spo2, r.sys, r.dia, r.rr = math.random(22, 34), math.random(62, 74), math.random(55, 68), math.random(28, 38), math.random(3, 6)
            r.rhythm, r.conscious, r.level = 'kaum tastbar', 'bewusstlos', 'crit'
            r.hints[#r.hints + 1] = 'Puls kaum tastbar – lebensbedrohlicher Zustand, Rettungsdienst sofort!'
        end
        r.temp = 35.2 + math.random() * 0.6
        return r
    end

    local hr = r.rest
    local stress = 0
    hr = hr + ex * (C.exertionBpm or 55)
    if st.ds_cuffed then stress = stress + 12 end
    if DS.LastShotAt then
        local t = DS.LastShotAt(target)
        if t and os.time() - t < 600 then stress = stress + 18 * (1 - (os.time() - t) / 600) end
    end
    local nv = nervous[target]
    if nv then
        local age = os.time() - nv.at
        local lvl = nv.level * math.max(0, 1 - age / (C.nervousDecay or 14))
        if lvl <= 0.01 then nervous[target] = nil else stress = stress + lvl * (C.nervousBpm or 34) end
    end
    hr = hr + stress

    local spo2 = 97 + math.random(0, 2)
    local sys, dia = 116 + (hr - r.rest) * 0.35, 75 + (hr - r.rest) * 0.15
    if hp < 0.6 then   -- Blutverlust / Schock
        local loss = 0.6 - hp
        hr = hr + loss * 95
        spo2 = spo2 - loss * 15
        sys, dia = sys - loss * 75, dia - loss * 40
    end
    if v.underwater then spo2 = spo2 - 9 end
    local conscious = 'wach, ansprechbar'
    if v.down then
        hr = clamp(hr * 0.78, 40, 150)
        conscious = 'bewusstlos'
        r.hints[#r.hints + 1] = 'Person nicht ansprechbar – Atemwege freihalten, stabile Seitenlage, Rettungsdienst anfordern.'
    elseif hp < 0.3 or v.drunk then
        conscious = 'benommen'
    end

    r.hr = math.floor(clamp(hr + jitter(2), 30, 210) + 0.5)
    r.spo2 = math.floor(clamp(spo2 + jitter(0.6), 60, 100) + 0.5)
    r.sys = math.floor(clamp(sys + jitter(3), 50, 210) + 0.5)
    r.dia = math.floor(clamp(dia + jitter(2), 30, 130) + 0.5)
    r.rr = math.floor(clamp(14 + ex * 12 + stress * 0.12 + (hp < 0.5 and 6 or 0) + jitter(1), 6, 40) + 0.5)
    r.temp = math.floor((36.5 + ex * 0.6 + math.random() * 0.3) * 10 + 0.5) / 10
    r.conscious = conscious
    r.rhythm = r.hr > 100 and 'Sinustachykardie' or (r.hr < 55 and 'Sinusbradykardie' or 'Sinusrhythmus')

    if ex > 0.4 then r.hints[#r.hints + 1] = 'Deutliche körperliche Anstrengung (schnelle Atmung, schwitzt).' end
    if stress >= 18 and ex < 0.25 and not v.down then
        r.hints[#r.hints + 1] = 'Puls ohne körperliche Ursache erhöht – Person wirkt angespannt oder nervös.'
    end
    if hp < 0.5 then r.hints[#r.hints + 1] = 'Hinweis auf Blutverlust bzw. Schock – Rettungsdienst anfordern.' end
    if v.drunk then r.hints[#r.hints + 1] = 'Verlangsamte Reaktion, Alkoholgeruch möglich.' end
    if v.underwater then r.hints[#r.hints + 1] = 'Sauerstoffmangel – Person sofort aus dem Wasser holen.' end

    r.level = (v.down or hp < 0.35 or r.spo2 < 88 or r.hr > 150 or r.sys < 85) and 'crit'
        or ((hp < 0.5 or r.hr > 110 or r.spo2 < 94 or r.sys > 150) and 'warn' or 'ok')
    return r
end

local function read(src, s)
    local ok, v = pcall(function() return lib.callback.await('ds_polizei:pulseVitals', s.target) end)
    local r = DS.ComputeVitals(s.target, ok and v or nil)
    r.left = math.max(0, s.ends - os.time())
    s.last = r
    return r
end

local function stop(src, reason)
    local s = sessions[src]
    if not s then return end
    sessions[src] = nil
    if GetPlayerName(s.target) then TriggerClientEvent('ds_polizei:pulseDetached', s.target) end
    if reason and GetPlayerName(src) then TriggerClientEvent('ds_polizei:pulseEnded', src, reason) end
end

lib.callback.register('ds_polizei:pulseStart', function(src, target)
    local ok, err = canUse(src)
    if not ok then return false, err end
    if not hasItem(src, C.item) then return false, 'Du hast kein Pulsmessgerät dabei.' end
    target = tonumber(target)
    if not target or target == src or not GetPlayerName(target) then return false, 'Keine Person gefunden.' end
    if dist(src, target) > (C.distance or 2.5) + 1.5 then return false, 'Die Person ist zu weit weg.' end
    for o, s in pairs(sessions) do
        if s.target == target and o ~= src then return false, 'An dieser Person misst bereits jemand.' end
    end
    stop(src)
    local s = { target = target, ends = os.time() + (C.liveSeconds or 45) }
    sessions[src] = s
    TriggerClientEvent('ds_polizei:pulseAttached', target, C.liveSeconds or 45)
    return true, read(src, s)
end)

lib.callback.register('ds_polizei:pulseRead', function(src)
    local s = sessions[src]
    if not s then return false, 'Keine Messung aktiv.' end
    if not GetPlayerName(s.target) then stop(src) return false, 'Die Person ist weg.' end
    if os.time() > s.ends then stop(src) return false, 'Messung beendet.' end
    if dist(src, s.target) > (C.distance or 2.5) + 2.5 then stop(src) return false, 'Kabel abgerissen – die Person ist zu weit weg.' end
    return true, read(src, s)
end)

RegisterNetEvent('ds_polizei:pulseStop', function() stop(source) end)

-- Gemessene Person reagiert nervös (Rollenspiel-Taste)
RegisterNetEvent('ds_polizei:pulseNervous', function()
    local src = source
    local measured = false
    for _, s in pairs(sessions) do if s.target == src then measured = true break end end
    if not measured then return end
    if nervousCd[src] and os.time() - nervousCd[src] < (C.nervousCooldown or 8) then return end
    nervousCd[src] = os.time()
    local nv = nervous[src]
    local cur = 0
    if nv then cur = nv.level * math.max(0, 1 - (os.time() - nv.at) / (C.nervousDecay or 14)) end
    nervous[src] = { level = math.min(1.0, cur + 0.6), at = os.time() }
end)

-- Messung in der Personenakte vermerken (Werte vom Server, nicht vom Client)
lib.callback.register('ds_polizei:pulseSave', function(src)
    local s = sessions[src]
    if C.saveToFile == false then return false, 'In dieser Stadt werden Messungen nicht gespeichert.' end
    if not s or not s.last then return false, 'Keine Messung aktiv.' end
    if not DS.Context(src) then return false, 'Nur Polizeibeamte können in Akten schreiben.' end
    if s.saved then return false, 'Diese Messung ist bereits vermerkt.' end
    local id = DS.GetIdentifier(s.target)
    if not id then return false, 'Person nicht gefunden.' end
    local r = s.last
    local who = Units[src] and Units[src].callsign or DS.GetName(src)
    local line = ('[%s] Vitalwerte (%s): Puls %d/min, SpO2 %d %%, RR %d/%d mmHg, AF %d/min, %.1f °C – %s, %s'):format(
        os.date('%d.%m.%Y %H:%M'), who, r.hr, r.spo2, r.sys, r.dia, r.rr or 0, r.temp or 0, r.conscious or '', r.rhythm or '')
    local old = MySQL.scalar.await('SELECT notizen FROM ds_polizei_personen WHERE identifier = ?', { id })
    local text = ((old and old ~= '') and (old .. '\n') or '') .. line
    MySQL.insert.await([[INSERT INTO ds_polizei_personen (identifier, notizen) VALUES (?, ?)
        ON DUPLICATE KEY UPDATE notizen = VALUES(notizen)]], { id, text:sub(-60000) })
    s.saved = true
    return true, 'Messung in der Personenakte vermerkt.'
end)

AddEventHandler('playerDropped', function()
    local src = source
    stop(src)
    for o, s in pairs(sessions) do if s.target == src then stop(o, 'Die Person ist weg.') end end
    nervous[src], nervousCd[src] = nil, nil
end)
