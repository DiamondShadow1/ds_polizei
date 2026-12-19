-- Interaktion mit [ALT]: auf eine Person oder ein Fahrzeug schauen, Linksklick → Menü
-- Läuft ox_target, hängen sich die Optionen dort ein (gleiche Taste, gleiches Auge) – sonst eigenes Auge.
local I = Config.Interaction or {}
if I.enabled == false then return end

local myId = GetPlayerServerId(PlayerId())
local inv = OXI
local UNARMED = joaat('WEAPON_UNARMED')

local function sid(ped) local p = NetworkGetPlayerIndexFromPed(ped) return p ~= -1 and GetPlayerServerId(p) or nil end
local function pst(s) return s and Player(s).state or {} end
local function hasItem(name) if not name then return true end local ok, n = pcall(function() return inv:Search('count', name) end) return ok and (n or 0) > 0 end
local function anim(dict) if HasAnimDictLoaded(dict) then return true end RequestAnimDict(dict) local t = GetGameTimer() while not HasAnimDictLoaded(dict) and GetGameTimer() - t < 3000 do Wait(10) end return HasAnimDictLoaded(dict) end
local function plate(veh) return (GetVehicleNumberPlateText(veh) or ''):gsub('^%s+', ''):gsub('%s+$', '') end

local function isDown(ped)
    if IsPedDeadOrDying(ped, true) or IsPedFatallyInjured(ped) then return true end
    local st = pst(sid(ped))
    return st.ds_down == true or st.isDead == true or st.dead == true
end
local function handsUp(ped)
    return pst(sid(ped)).ds_handsup == true or IsEntityPlayingAnim(ped, 'missminuteman_1ig_2', 'handsup_base', 3)
        or IsEntityPlayingAnim(ped, 'random@mugging3', 'handsup_standing_base', 3) or IsEntityPlayingAnim(ped, 'mp_am_hold_up', 'handsup_base', 3)
end

local function nearestVehicle(coords, maxDist)
    local v = lib.getClosestVehicle(coords, maxDist or 6.0, false)
    return v
end

local function cb(name, ...)
    local ok, msg, a, b = lib.callback.await(name, false, ...)
    if msg then Notify(msg, ok and 'success' or 'error') end
    return ok, a, b
end

local function progress(label, ms, dict, clip, flag)
    return lib.progressBar({ duration = ms, label = label, canCancel = true, disable = { move = true, car = true, combat = true },
        anim = dict and { dict = dict, clip = clip, flag = flag or 49 } or nil })
end

---------------------------------------------------------------------
-- Bußgeld-Dialog (Tatbestände aus Config.Fines und – ab 5.3 – aus dem Gesetzbuch)
---------------------------------------------------------------------
local fineCat, fineCatAt = nil, 0
local function fineCatalog()
    if not fineCat or GetGameTimer() - fineCatAt > 300000 then
        local c = lib.callback.await('ds_polizei:fineCatalog', false)
        if type(c) == 'table' and #c > 0 then fineCat, fineCatAt = c, GetGameTimer() end
    end
    return fineCat or Config.Fines
end

local function fmtMoney(n) return tostring(math.floor(n or 0)):reverse():gsub('(%d%d%d)', '%1.'):reverse():gsub('^%.', '') end

local function fineDialog(title, preselect)
    local opts, byLabel = {}, {}
    for _, cat in ipairs(fineCatalog()) do
        for _, it in ipairs(cat.items) do
            byLabel[it.label] = it
            local amt = it.min and (it.min > 0 and ('%s–%s $'):format(fmtMoney(it.min), fmtMoney(it.max)) or ('bis %s $'):format(fmtMoney(it.max))) or (fmtMoney(it.amount) .. ' $')
            opts[#opts + 1] = { value = it.label, label = ('%s · %s'):format(it.label, amt) }
        end
    end
    local pre = {}
    for _, l in ipairs(preselect or {}) do if byLabel[l] then pre[#pre + 1] = l end end
    local r = lib.inputDialog(title, {
        { type = 'multi-select', label = 'Tatbestände', options = opts, required = true, searchable = true, default = #pre > 0 and pre or nil },
        { type = 'input', label = 'Ergänzung (optional)', placeholder = 'z. B. Ort, Uhrzeit, Verhalten', max = 200 },
    })
    if not r or not r[1] or #r[1] == 0 then return nil end
    -- Tatbestände mit Spanne (z. B. „bis zu 10.000 $“): Betrag festlegen
    local ranged, rows = {}, {}
    for _, label in ipairs(r[1]) do
        local it = byLabel[label]
        if it and it.min then
            ranged[#ranged + 1] = it
            rows[#rows + 1] = { type = 'number', label = it.label, description = ('Rahmen %s–%s $'):format(fmtMoney(math.max(1, it.min)), fmtMoney(it.max)), min = math.max(1, it.min), max = it.max, default = it.max, required = true }
        end
    end
    local amounts = {}
    if #ranged > 0 then
        local a = lib.inputDialog('Betrag im Strafrahmen', rows)
        if not a then return nil end
        for i, it in ipairs(ranged) do amounts[it.label] = tonumber(a[i]) or it.max end
    end
    return r[1], r[2], amounts
end

---------------------------------------------------------------------
-- Aktionen an Personen
---------------------------------------------------------------------
local P = {
    { name = 'cuff', label = 'Handschellen anlegen', icon = 'handcuffs',
        show = function(ped) return not pst(sid(ped)).ds_cuffed end,
        run = function(ped)
            if I.cuffItem and not hasItem(I.cuffItem) then return Notify('Du hast keine Handschellen dabei.', 'error') end
            if not progress('Handschellen anlegen …', I.cuffTime or 2500, 'mp_arresting', 'a_uncuff') then return end
            ClearPedTasks(cache.ped)
            cb('ds_polizei:intCuff', sid(ped))
        end },
    { name = 'uncuff', label = 'Handschellen abnehmen', icon = 'unlock',
        show = function(ped) return pst(sid(ped)).ds_cuffed == true end,
        run = function(ped)
            if not progress('Handschellen abnehmen …', I.cuffTime or 2500, 'mp_arresting', 'a_uncuff') then return end
            ClearPedTasks(cache.ped)
            cb('ds_polizei:intCuff', sid(ped))
        end },
    { name = 'escort', label = 'Führen', icon = 'person-walking-arrow-right',
        show = function(ped) local st = pst(sid(ped)) return (st.ds_cuffed or isDown(ped)) and not st.ds_escort and not IsPedInAnyVehicle(ped, false) end,
        run = function(ped) cb('ds_polizei:intEscort', sid(ped), isDown(ped)) end },
    { name = 'unescort', label = 'Loslassen', icon = 'hand',
        show = function(ped) return pst(sid(ped)).ds_escort == myId end,
        run = function() cb('ds_polizei:intRelease') end },
    { name = 'carry', label = 'Tragen', icon = 'people-carry-box',
        show = function(ped) local st = pst(sid(ped)) return (st.ds_cuffed or isDown(ped)) and not st.ds_carry and not IsPedInAnyVehicle(ped, false) end,
        run = function(ped) cb('ds_polizei:intCarry', sid(ped), isDown(ped)) end },
    { name = 'uncarry', label = 'Absetzen', icon = 'person-arrow-down-to-line',
        show = function(ped) return pst(sid(ped)).ds_carry == myId end,
        run = function() cb('ds_polizei:intRelease') end },
    { name = 'seat', label = 'Ins Fahrzeug setzen', icon = 'car-side',
        show = function(ped) local st = pst(sid(ped)) return (st.ds_cuffed or isDown(ped) or st.ds_escort == myId or st.ds_carry == myId) and not IsPedInAnyVehicle(ped, false)
            and nearestVehicle(GetEntityCoords(cache.ped), 6.0) ~= nil end,
        run = function(ped)
            local veh = nearestVehicle(GetEntityCoords(cache.ped), 6.0)
            if not veh then return Notify('Kein Fahrzeug in der Nähe.', 'error') end
            cb('ds_polizei:intSeat', sid(ped), VehToNet(veh), isDown(ped))
        end },
    { name = 'unseat', label = 'Aus dem Fahrzeug holen', icon = 'right-from-bracket',
        show = function(ped) return IsPedInAnyVehicle(ped, false) end,
        run = function(ped) cb('ds_polizei:intUnseat', sid(ped)) end },
    { name = 'search', label = 'Durchsuchen', icon = 'magnifying-glass',
        show = function(ped) return pst(sid(ped)).ds_cuffed == true or handsUp(ped) or isDown(ped) end,
        run = function(ped)
            if not progress('Durchsuchen …', I.searchTime or 3000, 'anim@gangops@facility@servers@bodysearch@', 'player_search') then return end
            ClearPedTasks(cache.ped)
            local ok, msg = lib.callback.await('ds_polizei:intSearch', false, sid(ped), handsUp(ped), isDown(ped))
            if not ok and msg then Notify(msg, 'error') end
        end },
    { name = 'ticket', label = 'Bußgeld ausstellen', icon = 'file-invoice-dollar',
        show = function() return true end,
        run = function(ped)
            local items, note, amounts = fineDialog('Bußgeld vor Ort')
            if not items then return end
            cb('ds_polizei:intTicket', sid(ped), items, note, amounts)
        end },
    { name = 'fingerprint', label = 'Fingerabdruck nehmen', icon = 'fingerprint',
        show = function() return ForensikScan ~= nil and hasItem(Config.Items.fingerprintScanner) end,
        run = function(ped) ForensikScan(sid(ped)) end },
    { name = 'gsr', label = 'Schmauchspurentest', icon = 'vial',
        show = function() return ForensikGsr ~= nil and hasItem(Config.Items.gsrKit) end,
        run = function(ped) ForensikGsr(sid(ped)) end },
    { name = 'pulse', label = 'Puls messen', icon = 'heart-pulse',
        show = function() return PulseMeasure ~= nil and Config.Pulse and Config.Pulse.enabled ~= false and hasItem(Config.Pulse.item) end,
        run = function(ped) PulseMeasure(sid(ped)) end },
}

---------------------------------------------------------------------
-- Aktionen an Fahrzeugen
---------------------------------------------------------------------
local V = {
    { name = 'vinfo', label = 'Fahrzeugabfrage', icon = 'car',
        show = function() return true end,
        run = function(veh)
            local p = plate(veh)
            local ok, d = lib.callback.await('ds_polizei:intVehInfo', false, p)
            if not ok then return Notify(d or 'Fehler.', 'error') end
            local model = GetLabelText(GetDisplayNameFromVehicleModel(GetEntityModel(veh)))
            local lines = { ('**Kennzeichen:** %s'):format(p), ('**Modell:** %s'):format(model ~= 'NULL' and model or GetDisplayNameFromVehicleModel(GetEntityModel(veh))) }
            if d.unregistered then lines[#lines + 1] = '⚠ **Nicht zugelassen** – kein Halter im Register'
            else
                lines[#lines + 1] = ('**Halter:** %s'):format(d.owner or '?')
                if d.stolen then lines[#lines + 1] = '⚠ **Als gestohlen gemeldet**' end
                if d.bolo then lines[#lines + 1] = '⚠ **Fahndung aktiv**' end
                if (d.warrants or 0) > 0 then lines[#lines + 1] = ('⚠ Halter hat **%d offene(n) Haftbefehl(e)**'):format(d.warrants) end
                if d.notes and d.notes ~= '' then lines[#lines + 1] = ('Vermerk: %s'):format(d.notes) end
            end
            lines[#lines + 1] = ('Türen: %s'):format(GetVehicleDoorLockStatus(veh) >= 2 and 'verschlossen' or 'offen')
            lib.alertDialog({ header = 'Fahrzeugabfrage', content = table.concat(lines, '  \n'), centered = true })
        end },
    { name = 'vticket', label = 'Strafzettel (an den Halter)', icon = 'receipt',
        show = function(veh) return GetPedInVehicleSeat(veh, -1) == 0 end,
        run = function(veh)
            local items, note, amounts = fineDialog(('Strafzettel %s'):format(plate(veh)), I.parkingFine and { I.parkingFine } or nil)
            if not items then return end
            if not progress('Strafzettel schreiben …', I.ticketTime or 4000, 'missheistdockssetup1clipboard@base', 'base') then return end
            ClearPedTasks(cache.ped)
            cb('ds_polizei:intVehTicket', plate(veh), items, note, amounts)
        end },
    { name = 'vunlock', label = 'Fahrzeug öffnen', icon = 'key',
        show = function(veh) return GetVehicleDoorLockStatus(veh) >= 2 end,
        run = function(veh)
            if not progress('Fahrzeug öffnen …', I.unlockTime or 8000, 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@', 'machinic_loop_mechandplayer') then return end
            ClearPedTasks(cache.ped)
            if cb('ds_polizei:intVehUnlock', VehToNet(veh)) then SetVehicleDoorsLocked(veh, 1) end
        end },
    { name = 'vtrunk', label = 'Kofferraum durchsuchen', icon = 'box-open',
        show = function(veh) return GetVehicleDoorLockStatus(veh) < 2 and GetEntityBoneIndexByName(veh, 'boot') ~= -1 end,
        run = function(veh)
            if not progress('Kofferraum durchsuchen …', I.searchTime or 3000) then return end
            SetVehicleDoorOpen(veh, 5, false, false)
            inv:openInventory('trunk', { id = 'trunk' .. plate(veh), netid = VehToNet(veh) })
        end },
    { name = 'vseat', label = 'Person hineinsetzen', icon = 'car-side',
        show = function()
            for _, id in ipairs(GetActivePlayers()) do
                local st = pst(GetPlayerServerId(id))
                if st.ds_escort == myId or st.ds_carry == myId then return true end
            end
            return false
        end,
        run = function(veh)
            for _, id in ipairs(GetActivePlayers()) do
                local s = GetPlayerServerId(id)
                local st = pst(s)
                if st.ds_escort == myId or st.ds_carry == myId then cb('ds_polizei:intSeat', s, VehToNet(veh)) return end
            end
        end },
    { name = 'vout', label = 'Insassen herausholen', icon = 'right-from-bracket',
        show = function(veh)
            for seat = -1, GetVehicleMaxNumberOfPassengers(veh) - 1 do local p = GetPedInVehicleSeat(veh, seat) if p ~= 0 and IsPedAPlayer(p) and p ~= cache.ped then return true end end
            return false
        end,
        run = function(veh)
            if GetVehicleDoorLockStatus(veh) >= 2 then return Notify('Das Fahrzeug ist verschlossen – erst öffnen.', 'error') end
            for seat = -1, GetVehicleMaxNumberOfPassengers(veh) - 1 do
                local p = GetPedInVehicleSeat(veh, seat)
                if p ~= 0 and IsPedAPlayer(p) and p ~= cache.ped then cb('ds_polizei:intUnseat', sid(p)) end
            end
        end },
}

-- Weitere Einträge aus anderen Teilen des Scripts (z. B. Streifen-Paket): IARegister('person'|'vehicle', { name, label, icon, show, run })
function IARegister(kind, entry) table.insert(kind == 'vehicle' and V or P, entry) end

---------------------------------------------------------------------
-- Menü öffnen (eigenes Auge)
---------------------------------------------------------------------
local function openMenu(ent)
    local isVeh = GetEntityType(ent) == 2
    local list = isVeh and V or P
    local opts = {}
    for _, a in ipairs(list) do
        if a.show(ent) then opts[#opts + 1] = { title = a.label, icon = a.icon, onSelect = function() CreateThread(function() a.run(ent) end) end } end
    end
    if #opts == 0 then return end
    local title = isVeh and ('Fahrzeug %s'):format(plate(ent)) or 'Person'
    if not isVeh then
        local st = pst(sid(ent))
        local tags = {}
        if st.ds_cuffed then tags[#tags + 1] = 'gefesselt' end
        if handsUp(ent) then tags[#tags + 1] = 'Hände oben' end
        if isDown(ent) then tags[#tags + 1] = 'am Boden' end
        if #tags > 0 then title = ('Person (%s)'):format(table.concat(tags, ', ')) end
    end
    lib.registerContext({ id = 'ds_pol_int', title = title, options = opts })
    lib.showContext('ds_pol_int')
end

local function valid(ent)
    if not ent or ent == 0 or not DoesEntityExist(ent) or ent == cache.ped then return nil end
    local t = GetEntityType(ent)
    local d = #(GetEntityCoords(cache.ped) - GetEntityCoords(ent))
    if t == 1 and IsPedAPlayer(ent) and d <= (I.personDistance or 3.0) then return ent end
    if t == 2 and d <= (I.vehicleDistance or 5.0) then return ent end
    return nil
end

local function aim()
    local hit, ent = lib.raycast.cam(1 | 2 | 4 | 8 | 16, 7, 8.0)
    if hit and valid(ent) then return ent end
    -- großzügig: Spieler direkt vor einem (Kegel ~30°) zählt auch
    local cam, fwd = GetGameplayCamCoord(), nil
    local rot = GetGameplayCamRot(2)
    local rx, rz = math.rad(rot.x), math.rad(rot.z)
    fwd = vector3(-math.sin(rz) * math.abs(math.cos(rx)), math.cos(rz) * math.abs(math.cos(rx)), math.sin(rx))
    local best, bestDot
    for _, id in ipairs(GetActivePlayers()) do
        local p = GetPlayerPed(id)
        if p ~= cache.ped and #(GetEntityCoords(cache.ped) - GetEntityCoords(p)) <= (I.personDistance or 3.0) then
            local dir = GetEntityCoords(p) - cam
            local dot = (dir.x * fwd.x + dir.y * fwd.y + dir.z * fwd.z) / #dir
            if dot > 0.87 and (not bestDot or dot > bestDot) then best, bestDot = p, dot end
        end
    end
    return best
end

local function outline(ent, on)
    if not ent or not DoesEntityExist(ent) then return end
    SetEntityDrawOutline(ent, on)
    if on then SetEntityDrawOutlineColor(255, 70, 80, 255) end
end

local useOx = I.useOxTarget ~= false and GetResourceState('ox_target') == 'started'
local active = false

if not useOx then
    RegisterCommand('+ds_pol_int', function()
        if active or not OnDuty or IsNuiFocused() or IsPauseMenuActive() or IsPedInAnyVehicle(cache.ped, false) then return end
        active = true
        CreateThread(function()
            local last, shownTxt
            while active do
                DisablePlayerFiring(cache.playerId, true)
                for _, c in ipairs({ 24, 25, 140, 141, 142, 257 }) do DisableControlAction(0, c, true) end
                DrawRect(0.5, 0.5, 0.004, 0.007, 255, 255, 255, 200)
                local ent = aim()
                if ent ~= last then outline(last, false) outline(ent, true) last = ent end
                local txt = ent and (GetEntityType(ent) == 2 and ('[Linksklick] Fahrzeug %s'):format(plate(ent)) or '[Linksklick] Person') or nil
                if txt ~= shownTxt then
                    if txt then lib.showTextUI(txt, { position = 'right-center', icon = GetEntityType(ent) == 2 and 'car' or 'user' }) else lib.hideTextUI() end
                    shownTxt = txt
                end
                if ent and IsDisabledControlJustPressed(0, 24) then
                    active = false
                    outline(ent, false)
                    lib.hideTextUI()
                    openMenu(ent)
                    return
                end
                Wait(0)
            end
            outline(last, false)
            if shownTxt then lib.hideTextUI() end
        end)
    end, false)
    RegisterCommand('-ds_pol_int', function() active = false end, false)
    RegisterKeyMapping('+ds_pol_int', 'Polizei: Interaktion (halten + Linksklick)', 'keyboard', I.key or 'LMENU')
else
    -- ox_target: gleiche Optionen am Auge von ox_target
    local function toOx(list, prefix)
        local out = {}
        for _, a in ipairs(list) do
            out[#out + 1] = { name = prefix .. a.name, label = a.label, icon = 'fa-solid fa-' .. a.icon, distance = prefix == 'ds_pol_p_' and (I.personDistance or 3.0) or (I.vehicleDistance or 5.0),
                canInteract = function(entity) return OnDuty and a.show(entity) end,
                onSelect = function(data) CreateThread(function() a.run(data.entity) end) end }
        end
        return out
    end
    exports.ox_target:addGlobalPlayer(toOx(P, 'ds_pol_p_'))
    exports.ox_target:addGlobalVehicle(toOx(V, 'ds_pol_v_'))
    AddEventHandler('onResourceStop', function(r)
        if r ~= GetCurrentResourceName() then return end
        local names = {}
        for _, a in ipairs(P) do names[#names + 1] = 'ds_pol_p_' .. a.name end
        pcall(function() exports.ox_target:removeGlobalPlayer(names) end)
        names = {}
        for _, a in ipairs(V) do names[#names + 1] = 'ds_pol_v_' .. a.name end
        pcall(function() exports.ox_target:removeGlobalVehicle(names) end)
    end)
end

---------------------------------------------------------------------
-- Betroffene Person: Handschellen, Führen, Tragen, Fahrzeug
---------------------------------------------------------------------
local cuffed, escortBy, carryBy = false, nil, nil

local function cuffLoop()
    while cuffed do
        local ped = cache.ped
        for _, c in ipairs({ 21, 22, 24, 25, 37, 44, 45, 47, 58, 140, 141, 142, 143, 257, 263, 264, 75, 23 }) do DisableControlAction(0, c, true) end
        if IsPedInAnyVehicle(ped, false) then EnableControlAction(0, 23, true) end
        if not carryBy and not IsPedInAnyVehicle(ped, false) and not IsEntityPlayingAnim(ped, 'mp_arresting', 'idle', 3) and anim('mp_arresting') then
            TaskPlayAnim(ped, 'mp_arresting', 'idle', 8.0, -8.0, -1, 49, 0, false, false, false)
        end
        if GetSelectedPedWeapon(ped) ~= UNARMED then SetCurrentPedWeapon(ped, UNARMED, true) end
        Wait(0)
    end
end

local function setCuffed(on)
    on = on == true
    if on == cuffed then return end
    cuffed = on
    local ped = cache.ped
    LocalPlayer.state:set('invBusy', on, false)
    SetEnableHandcuffs(ped, on)
    if on then
        SetCurrentPedWeapon(ped, UNARMED, true)
        Notify('Dir wurden Handschellen angelegt.', 'error')
        CreateThread(cuffLoop)
    else
        StopAnimTask(ped, 'mp_arresting', 'idle', 1.0)
        Notify('Die Handschellen wurden abgenommen.', 'success')
    end
end

local function detach()
    local ped = cache.ped
    if IsEntityAttached(ped) then DetachEntity(ped, true, false) end
    StopAnimTask(ped, 'nm', 'firemans_carry', 1.0)
end

local function follow(officerSid, carry)
    CreateThread(function()
        local ped = cache.ped
        while (carry and carryBy == officerSid) or (not carry and escortBy == officerSid) do
            local pl = GetPlayerFromServerId(officerSid)
            local op = pl ~= -1 and GetPlayerPed(pl) or 0
            if op == 0 or not DoesEntityExist(op) then break end
            if not IsEntityAttachedToEntity(ped, op) then
                if carry then
                    if anim('nm') then TaskPlayAnim(ped, 'nm', 'firemans_carry', 8.0, -8.0, -1, 33, 0, false, false, false) end
                    AttachEntityToEntity(ped, op, 0, 0.27, 0.15, 0.63, 0.5, 0.5, 180.0, false, false, false, false, 2, false)
                else
                    AttachEntityToEntity(ped, op, 11816, 0.38, 0.4, 0.0, 0.0, 0.0, 0.0, false, false, false, false, 2, true)
                end
            elseif carry and not IsEntityPlayingAnim(ped, 'nm', 'firemans_carry', 3) and anim('nm') then
                TaskPlayAnim(ped, 'nm', 'firemans_carry', 8.0, -8.0, -1, 33, 0, false, false, false)
            end
            Wait(250)
        end
        detach()
    end)
end

local me = ('player:%s'):format(myId)
AddStateBagChangeHandler('ds_cuffed', me, function(_, _, v) setCuffed(v) end)
AddStateBagChangeHandler('ds_escort', me, function(_, _, v) escortBy = v or nil if v then follow(v, false) end end)
AddStateBagChangeHandler('ds_carry', me, function(_, _, v) carryBy = v or nil if v then follow(v, true) end end)
CreateThread(function()
    Wait(1500)
    local st = LocalPlayer.state
    if st.ds_cuffed then setCuffed(true) end
end)

RegisterNetEvent('ds_polizei:intEnterVeh', function(netId)
    local veh = NetToVeh(netId)
    if not veh or veh == 0 then return end
    escortBy, carryBy = nil, nil
    detach()
    local ped = cache.ped
    ClearPedTasksImmediately(ped)
    for _, seat in ipairs({ 1, 2, 0, 3, 4 }) do
        if seat < GetVehicleMaxNumberOfPassengers(veh) and IsVehicleSeatFree(veh, seat) then
            TaskWarpPedIntoVehicle(ped, veh, seat)
            return
        end
    end
    Notify('Kein freier Platz im Fahrzeug.', 'error')
end)

RegisterNetEvent('ds_polizei:intLeaveVeh', function(near)
    local ped = cache.ped
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then return end
    TaskLeaveVehicle(ped, veh, 16)
    Wait(400)
    if near then SetEntityCoords(ped, near.x + 0.8, near.y + 0.8, near.z - 0.95, false, false, false, false) end
end)

-- Beamter: Trage-Animation
local carrying = false
RegisterNetEvent('ds_polizei:intCarrier', function(on)
    carrying = on == true
    if not carrying then StopAnimTask(cache.ped, 'missfinale_c2mcs_1', 'fin_c2_mcs_1_camman', 1.0) return end
    CreateThread(function()
        while carrying do
            if not IsEntityPlayingAnim(cache.ped, 'missfinale_c2mcs_1', 'fin_c2_mcs_1_camman', 3) and anim('missfinale_c2mcs_1') then
                TaskPlayAnim(cache.ped, 'missfinale_c2mcs_1', 'fin_c2_mcs_1_camman', 8.0, -8.0, -1, 49, 0, false, false, false)
            end
            DisableControlAction(0, 21, true) DisableControlAction(0, 22, true) DisableControlAction(0, 24, true) DisableControlAction(0, 23, true)
            Wait(0)
        end
    end)
end)

---------------------------------------------------------------------
-- Führen / Tragen beenden mit [X] (ab 5.1.2) – geht immer, auch wenn man die Person nicht anvisieren kann
---------------------------------------------------------------------
local lastRelease = 0
local function myCaptive()
    for _, id in ipairs(GetActivePlayers()) do
        local s = GetPlayerServerId(id)
        local st = pst(s)
        if st.ds_escort == myId then return s, 'escort' end
        if st.ds_carry == myId then return s, 'carry' end
    end
end
Holding = false   -- wird vom Server gesetzt (ds_polizei:intHolding), falls die Person außer Sichtweite ist
RegisterNetEvent('ds_polizei:intHolding', function(on) Holding = on == true end)
function IsHoldingPerson() return Holding or myCaptive() ~= nil end

RegisterCommand('ds_pol_loslassen', function()
    if not IsHoldingPerson() then return end
    lastRelease = GetGameTimer()
    CreateThread(function() cb('ds_polizei:intRelease') end)
end, false)
RegisterKeyMapping('ds_pol_loslassen', 'Polizei: geführte/getragene Person loslassen', 'keyboard', I.releaseKey or 'X')
local function justReleased() return IsHoldingPerson() or GetGameTimer() - lastRelease < 800 end

---------------------------------------------------------------------
-- Hände hoch (alle Spieler) – Voraussetzung fürs Durchsuchen ohne Handschellen
---------------------------------------------------------------------
local HU = I.handsUp or {}
if HU.enabled ~= false then
    local up = false
    RegisterCommand('ds_handsup', function()
        local ped = cache.ped
        if cuffed or IsPedInAnyVehicle(ped, false) or IsEntityDead(ped) or IsNuiFocused() then return end
        if not up and (I.releaseKey or 'X') == (HU.key or 'X') and justReleased() then return end   -- [X] hat gerade losgelassen
        up = not up
        if up then
            if not anim('missminuteman_1ig_2') then up = false return end
            TaskPlayAnim(ped, 'missminuteman_1ig_2', 'handsup_base', 8.0, -8.0, -1, 49, 0, false, false, false)
            CreateThread(function()
                while up do
                    DisableControlAction(0, 24, true) DisableControlAction(0, 25, true) DisablePlayerFiring(cache.playerId, true)
                    if not IsEntityPlayingAnim(cache.ped, 'missminuteman_1ig_2', 'handsup_base', 3) then up = false break end
                    Wait(0)
                end
                TriggerServerEvent('ds_polizei:intHandsUp', false)
            end)
        else
            StopAnimTask(ped, 'missminuteman_1ig_2', 'handsup_base', 1.0)
        end
        TriggerServerEvent('ds_polizei:intHandsUp', up)
    end, false)
    RegisterKeyMapping('ds_handsup', 'Hände hoch', 'keyboard', HU.key or 'X')
end

exports('IsCuffed', function() return cuffed end)
