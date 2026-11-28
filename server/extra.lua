-- Kennzeichenscanner, Personenabfrage vor Ort, Dienst-Chat

local function normPlate(p) return (tostring(p or ''):upper():gsub('%s+', '')) end

---------------------------------------------------------------------
-- Gesuchte Kennzeichen (gestohlen + aktive Fahrzeugfahndung)
---------------------------------------------------------------------
local Flagged = {}

function DS.RefreshPlates()
    local map = {}
    for _, r in ipairs(MySQL.query.await('SELECT plate, notizen FROM ds_polizei_fahrzeuge WHERE gestohlen = 1') or {}) do
        map[normPlate(r.plate)] = { plate = r.plate, reason = 'Als gestohlen gemeldet' }
    end
    for _, r in ipairs(MySQL.query.await("SELECT bezug, beschreibung FROM ds_polizei_fahndung WHERE typ = 'fahrzeug' AND aktiv = 1") or {}) do
        local key = normPlate(r.bezug)
        local reason = 'Fahndung: ' .. (r.beschreibung ~= '' and r.beschreibung or 'ohne Angabe')
        map[key] = map[key] and { plate = r.bezug, reason = map[key].reason .. ' / ' .. reason } or { plate = r.bezug, reason = reason }
    end
    Flagged = map
    DS.TriggerOnDuty('ds_polizei:flaggedPlates', Flagged)
end

function DS.SendPlates(src) TriggerClientEvent('ds_polizei:flaggedPlates', src, Flagged) end

CreateThread(function()
    while not DS.Ready do Wait(500) end
    DS.RefreshPlates()
end)

local lastHit = {}
RegisterNetEvent('ds_polizei:anprHit', function(plate, street)
    local src = source
    local unit = Units[src]
    local key = normPlate(plate)
    local flag = Flagged[key]
    if not unit or not flag or not Config.ANPR.shareHits then return end
    if lastHit[key] and os.time() - lastHit[key] < Config.ANPR.alertCooldown then return end
    lastHit[key] = os.time()
    local text = ('%s hat %s erfasst (%s) – %s'):format(unit.callsign, flag.plate, flag.reason, DS.Clean(street or '', 100))
    DS.TriggerOnDuty('ds_polizei:mdtToast', 'Kennzeichenscanner', text, 'warning')
    DS.ChatSystem(text)
end)

---------------------------------------------------------------------
-- Person vor mir identifizieren (Ausweiskontrolle)
---------------------------------------------------------------------
DS.Action('identifyPlayer', function(ctx, data)
    local target = tonumber(data.target)
    if not target or target == ctx.src or not GetPlayerName(target) then return false, 'Niemand in der Nähe.' end
    local a, b = GetEntityCoords(GetPlayerPed(ctx.src)), GetEntityCoords(GetPlayerPed(target))
    if #(a - b) > Config.Nearby.personDistance + 1.5 then return false, 'Die Person ist zu weit entfernt.' end
    local x = DS.GetPlayer(target)
    if not x then return false, 'Person nicht gefunden.' end
    return { identifier = x.identifier, name = DS.GetName(target) }
end)

---------------------------------------------------------------------
-- Dienst-Chat
---------------------------------------------------------------------
local Chat, chatId = {}, 0

local function push(msg)
    chatId = chatId + 1
    msg.id, msg.time = chatId, os.time()
    Chat[#Chat + 1] = msg
    while #Chat > Config.Chat.maxMessages do table.remove(Chat, 1) end
    DS.TriggerOnDuty('ds_polizei:chat', msg)
end

function DS.ChatSystem(text) push({ system = true, text = text }) end

DS.Action('chatList', function() return Chat end)

local lastChat = {}
DS.Action('chatSend', function(ctx, data)
    local text = DS.Clean(data.text or '', 400)
    if #text < 1 then return false, 'Leere Nachricht.' end
    if lastChat[ctx.src] and GetGameTimer() - lastChat[ctx.src] < 700 then return false, 'Nicht so schnell.' end
    lastChat[ctx.src] = GetGameTimer()
    local unit = Units[ctx.src]
    push({ src = ctx.src, author = ctx.name, callsign = unit and unit.callsign or nil, text = text })
    return true
end)
