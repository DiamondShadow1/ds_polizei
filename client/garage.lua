-- Dienstgarage (Client): Ausparken, Einparken, Admin-Einstellungen (/pdgarage)

local G = Config.Garage
if not G or not G.enabled then return end

local Garages = {}
local points = {}
local showSpawnsUntil = 0
local shown = nil

local function hideText() if shown then lib.hideTextUI() shown = nil end end
local function showText(t, icon) if shown ~= t then lib.showTextUI(t, { position = 'left-center', icon = icon or 'warehouse' }) shown = t end end

---------------------------------------------------------------------
-- Ausparken
---------------------------------------------------------------------
local function freeSpawn(spawns)
    for _, s in ipairs(spawns) do
        if not IsAnyVehicleNearPoint(s.x, s.y, s.z, 2.8) then return s end
    end
end

local function takeVehicle(garage, v)
    local ok, res = lib.callback.await('ds_polizei:garageTake', false, garage.id, v.id)
    if not ok then return Notify(res or 'Ausparken nicht möglich.', 'error') end
    local spot = freeSpawn(res.spawns)
    if not spot then
        TriggerServerEvent('ds_polizei:garageFailed', res.token)
        return Notify('Alle Ausparkplätze sind belegt.', 'error')
    end
    local hash = GetHashKey(res.model)
    if not IsModelInCdimage(hash) or not pcall(lib.requestModel, hash, 8000) then
        TriggerServerEvent('ds_polizei:garageFailed', res.token)
        return Notify(('Fahrzeugmodell „%s“ gibt es nicht – bitte einem Admin melden.'):format(res.model), 'error')
    end
    local veh = CreateVehicle(hash, spot.x, spot.y, spot.z, spot.w, true, false)
    SetModelAsNoLongerNeeded(hash)
    if not veh or veh == 0 then
        TriggerServerEvent('ds_polizei:garageFailed', res.token)
        return Notify('Fahrzeug konnte nicht erstellt werden.', 'error')
    end
    local t = GetGameTimer()
    while not NetworkGetEntityIsNetworked(veh) and GetGameTimer() - t < 3000 do Wait(0) end
    SetVehicleNumberPlateText(veh, res.plate)
    SetVehicleOnGroundProperly(veh)
    SetVehicleDirtLevel(veh, 0.0)
    SetVehicleModKit(veh, 0)
    if res.livery then
        SetVehicleLivery(veh, res.livery)
        if GetVehicleLiveryCount(veh) <= 0 and GetNumVehicleMods(veh, 48) > 0 then SetVehicleMod(veh, 48, res.livery, false) end
    end
    if type(res.extras) == 'table' and #res.extras > 0 then
        local on = {}
        for _, x in ipairs(res.extras) do on[x] = true end
        for i = 1, 20 do
            if DoesExtraExist(veh, i) then SetVehicleExtra(veh, i, not on[i]) end
        end
    end
    if res.fuel then SetVehicleFuelLevel(veh, res.fuel + 0.0) end
    if GetResourceState('LegacyFuel') == 'started' then pcall(function() exports.LegacyFuel:SetFuel(veh, res.fuel or 100.0) end) end
    SetEntityAsMissionEntity(veh, true, true)
    TaskWarpPedIntoVehicle(cache.ped, veh, -1)
    TriggerServerEvent('ds_polizei:garageSpawned', res.token, NetworkGetNetworkIdFromEntity(veh))
    Notify(('%s ausgeparkt – Kennzeichen %s.'):format(v.label, res.plate), 'success')
end

local openAdmin

local function openGarage(garage)
    local data = lib.callback.await('ds_polizei:garageList', false, garage.id)
    if not data then return end
    local opts = {}
    if not data.onDuty then
        opts[#opts + 1] = { title = 'Du bist nicht im Dienst', description = 'Erst einstempeln, dann ausparken.', icon = 'circle-info', readOnly = true }
    end
    for _, v in ipairs(data.vehicles) do
        opts[#opts + 1] = {
            title = v.label, icon = 'car', disabled = not v.allowed or not data.onDuty,
            description = v.allowed and v.model or ('Erst ab Rang %d'):format(v.grade),
            onSelect = function() takeVehicle(garage, v) end,
        }
    end
    if #data.vehicles == 0 then
        opts[#opts + 1] = { title = 'Keine Fahrzeuge eingestellt', description = ('Ein Admin legt sie mit /%s an.'):format(G.adminCommand), icon = 'circle-info', readOnly = true }
    end
    if #data.mine > 0 then
        local plates = {}
        for _, m in ipairs(data.mine) do plates[#plates + 1] = m.plate end
        opts[#opts + 1] = {
            title = 'Mein Dienstfahrzeug zurückgeben', icon = 'rotate-left', description = table.concat(plates, ', ') .. ' (muss leer sein)',
            onSelect = function()
                local ok = lib.callback.await('ds_polizei:garageReturnMine', false)
                Notify(ok and 'Dienstfahrzeug zurückgegeben.' or 'Nicht möglich – sitzt noch jemand drin?', ok and 'success' or 'error')
            end,
        }
    end
    if data.admin then
        opts[#opts + 1] = { title = 'Garage einstellen', icon = 'gear', description = 'Fahrzeuge, Garagen, Ausparkplätze', onSelect = function() openAdmin() end }
    end
    lib.registerContext({ id = 'ds_pol_garage', title = garage.label, options = opts })
    lib.showContext('ds_pol_garage')
end

local function storeVehicle(veh)
    local ok, err = lib.callback.await('ds_polizei:garageStore', false, NetworkGetNetworkIdFromEntity(veh))
    if ok then Notify('Dienstfahrzeug eingeparkt.', 'success') else Notify(err or 'Einparken nicht möglich.', 'error') end
end

---------------------------------------------------------------------
-- Punkte (werden neu gebaut, wenn ein Admin etwas ändert)
---------------------------------------------------------------------
local function rebuild()
    for _, p in ipairs(points) do p:remove() end
    points = {}
    hideText()
    for _, g in ipairs(Garages) do
        local c = vector3(g.coords.x, g.coords.y, g.coords.z)
        points[#points + 1] = lib.points.new({
            coords = c, distance = math.max(15.0, G.parkRadius + 6.0),
            nearby = function(self)
                if not IsPolice() then return end
                local veh = cache.vehicle
                if veh then
                    if self.currentDistance <= G.parkRadius and cache.seat == -1 and Entity(veh).state.ds_pdvehicle then
                        DrawMarker(36, c.x, c.y, c.z + 0.2, 0, 0, 0, 0, 0, 0, 1.2, 1.2, 1.2, 40, 120, 255, 160, true, false, 2, true, nil, nil, false)
                        showText('[E] Dienstfahrzeug einparken', 'square-parking')
                        if IsControlJustReleased(0, 38) then hideText() storeVehicle(veh) end
                    elseif self.isClosest then hideText() end
                    return
                end
                DrawMarker(36, c.x, c.y, c.z - 0.3, 0, 0, 0, 0, 0, 0, 0.9, 0.9, 0.9, 40, 120, 255, 160, true, false, 2, true, nil, nil, false)
                if self.currentDistance <= G.radius then
                    showText('[E] ' .. g.label)
                    if IsControlJustReleased(0, 38) then hideText() openGarage(g) end
                elseif self.isClosest then hideText() end
            end,
            onExit = function() hideText() end,
        })
    end
end

RegisterNetEvent('ds_polizei:garageData', function(list)
    Garages = list or {}
    rebuild()
end)
CreateThread(function() Wait(1500) TriggerServerEvent('ds_polizei:garageRequest') end)

-- Ausparkplätze anzeigen (Admin)
CreateThread(function()
    while true do
        if GetGameTimer() < showSpawnsUntil then
            for _, g in ipairs(Garages) do
                for i, s in ipairs(g.spawns) do
                    DrawMarker(43, s.x, s.y, s.z - 0.9, 0, 0, 0, 0, 0, s.w, 2.2, 4.6, 0.6, 47, 191, 113, 90, false, false, 2, false, nil, nil, false)
                    DrawMarker(2, s.x, s.y, s.z + 1.2, 0, 0, 0, 180.0, 0, 0, 0.5, 0.5, 0.5, 255, 255, 255, 200, true, true, 2, false, nil, nil, false)
                end
            end
            Wait(0)
        else
            Wait(500)
        end
    end
end)

---------------------------------------------------------------------
-- Admin: /pdgarage
---------------------------------------------------------------------
local function save(action, data)
    local ok, err = lib.callback.await('ds_polizei:garageAdminSave', false, action, data)
    if not ok then Notify(err or 'Speichern fehlgeschlagen.', 'error') end
    return ok
end

local function garageOptions(garages)
    local o = { { value = 'all', label = 'Alle Garagen' } }
    for _, g in ipairs(garages) do o[#o + 1] = { value = g.id, label = g.label } end
    return o
end

local function vehicleDialog(data, v)
    local input = lib.inputDialog(v and 'Dienstfahrzeug bearbeiten' or 'Dienstfahrzeug hinzufügen', {
        { type = 'input', label = 'Spawnname', description = 'Modellname wie beim Spawnen, z. B. police3 oder mein_addon', required = true, default = v and v.model or nil },
        { type = 'input', label = 'Anzeigename', default = v and v.label or nil, placeholder = 'z. B. Streifenwagen' },
        { type = 'number', label = 'Mindestrang', default = v and v.grade or 0, min = 0, max = 20 },
        { type = 'number', label = 'Lackierung / Livery', description = 'leer lassen = Standard', default = v and v.livery or nil, min = 0, max = 50 },
        { type = 'input', label = 'Extras einschalten', description = 'z. B. 1,2,5 – leer lassen = wie ab Werk', default = v and v.extras and table.concat(v.extras, ',') or nil },
        { type = 'select', label = 'Garage', options = garageOptions(data.garages), default = v and v.garage or 'all' },
    })
    if not input then return openAdmin('vehicles') end
    local model = (input[1] or ''):lower():gsub('%s', '')
    local hash = GetHashKey(model)
    if not IsModelInCdimage(hash) or not IsModelAVehicle(hash) then
        Notify(('Spawnname „%s“ nicht gefunden. Ist das Fahrzeug gestreamt und gestartet (ensure)?'):format(model), 'error', 8000)
        return vehicleDialog(data, { id = v and v.id, model = model, label = input[2], grade = input[3], livery = input[4], extras = {}, garage = input[6] })
    end
    if save('vehicleSave', { id = v and v.id, model = model, label = input[2], grade = input[3], livery = input[4], extras = input[5], garage = input[6] }) then
        Notify(('%s gespeichert.'):format(input[2] ~= '' and input[2] or model), 'success')
    end
    openAdmin('vehicles')
end

openAdmin = function(page, focus)
    local data = lib.callback.await('ds_polizei:garageAdminData', false)
    if not data then return Notify('Keine Berechtigung.', 'error') end
    local gName = {}
    for _, g in ipairs(data.garages) do gName[g.id] = g.label end

    if page == 'vehicles' then
        local opts = { { title = 'Fahrzeug hinzufügen', icon = 'plus', description = 'Spawnname, Name, Mindestrang, Lackierung, Extras', onSelect = function() vehicleDialog(data) end } }
        for i, v in ipairs(data.vehicles) do
            opts[#opts + 1] = {
                title = v.label, icon = 'car', arrow = true,
                description = ('%s · ab Rang %d · %s'):format(v.model, v.grade, v.garage and gName[v.garage] or 'alle Garagen'),
                onSelect = function()
                    lib.registerContext({ id = 'ds_pol_gadm_v', title = v.label, menu = 'ds_pol_gadm_list', options = {
                        { title = 'Bearbeiten', icon = 'pen', onSelect = function() vehicleDialog(data, v) end },
                        { title = 'Nach oben', icon = 'arrow-up', disabled = i == 1, onSelect = function() save('vehicleMove', { id = v.id, dir = 'up' }) openAdmin('vehicles') end },
                        { title = 'Nach unten', icon = 'arrow-down', disabled = i == #data.vehicles, onSelect = function() save('vehicleMove', { id = v.id, dir = 'down' }) openAdmin('vehicles') end },
                        { title = 'Entfernen', icon = 'trash', iconColor = '#e5484d', onSelect = function()
                            if lib.alertDialog({ header = 'Fahrzeug entfernen?', content = ('**%s** (%s) wird aus der Dienstgarage entfernt.'):format(v.label, v.model), centered = true, cancel = true }) == 'confirm' then
                                save('vehicleDelete', { id = v.id })
                            end
                            openAdmin('vehicles')
                        end },
                    } })
                    lib.showContext('ds_pol_gadm_v')
                end,
            }
        end
        lib.registerContext({ id = 'ds_pol_gadm_list', title = ('Dienstfahrzeuge (%d)'):format(#data.vehicles), menu = 'ds_pol_gadm', options = opts })
        return lib.showContext('ds_pol_gadm_list')
    end

    if page == 'garage' then
        local g
        for _, x in ipairs(data.garages) do if x.id == focus then g = x end end
        if not g then return openAdmin('garages') end
        local ro = g.builtin
        local why = ro and 'Steht in der config.lua – dort ändern' or nil
        lib.registerContext({ id = 'ds_pol_gadm_g', title = g.label, menu = 'ds_pol_gadm_glist', options = {
            { title = 'Ausparkplatz hier hinzufügen', icon = 'square-plus', disabled = ro, description = why or 'Stell dich (oder ein Fahrzeug) hin – Blickrichtung = Ausfahrtrichtung',
              onSelect = function() if save('garageAddSpawn', { id = g.id }) then Notify('Ausparkplatz gespeichert.', 'success') showSpawnsUntil = GetGameTimer() + 120000 end openAdmin('garage', g.id) end },
            { title = ('Ausparkplätze anzeigen (%d)'):format(#g.spawns), icon = 'eye', onSelect = function() showSpawnsUntil = GetGameTimer() + 120000 Notify('Ausparkplätze werden 2 Minuten angezeigt.', 'inform') end },
            { title = 'Ausparkplätze löschen', icon = 'eraser', disabled = ro or #g.spawns == 0, description = why,
              onSelect = function() save('garageClearSpawns', { id = g.id }) openAdmin('garage', g.id) end },
            { title = 'Zugangspunkt hierher verschieben', icon = 'location-crosshairs', disabled = ro, description = why or 'Da, wo man [E] drückt',
              onSelect = function() save('garageMove', { id = g.id }) openAdmin('garage', g.id) end },
            { title = 'Umbenennen', icon = 'pen', disabled = ro, description = why, onSelect = function()
                local i = lib.inputDialog('Garage umbenennen', { { type = 'input', label = 'Name', required = true, default = g.label } })
                if i then save('garageRename', { id = g.id, label = i[1] }) end
                openAdmin('garage', g.id)
            end },
            { title = 'Navi hierher', icon = 'route', onSelect = function() SetNewWaypoint(g.coords.x, g.coords.y) end },
            { title = 'Garage löschen', icon = 'trash', iconColor = '#e5484d', disabled = ro, description = why, onSelect = function()
                if lib.alertDialog({ header = 'Garage löschen?', content = ('**%s** wird gelöscht.'):format(g.label), centered = true, cancel = true }) == 'confirm' then
                    save('garageDelete', { id = g.id })
                end
                openAdmin('garages')
            end },
        } })
        return lib.showContext('ds_pol_gadm_g')
    end

    if page == 'garages' then
        local opts = { { title = 'Neue Garage hier', icon = 'plus', description = 'Deine Position wird der Zugangspunkt', onSelect = function()
            local i = lib.inputDialog('Neue Dienstgarage', { { type = 'input', label = 'Name', required = true, placeholder = 'z. B. Garage Sandy Shores' } })
            if i and save('garageCreate', { label = i[1] }) then Notify('Garage angelegt – jetzt Ausparkplätze hinzufügen.', 'success') end
            openAdmin('garages')
        end } }
        for _, g in ipairs(data.garages) do
            opts[#opts + 1] = { title = g.label, icon = g.builtin and 'lock' or 'warehouse', arrow = true,
                description = ('%d Ausparkplätze%s'):format(#g.spawns, g.builtin and ' · aus config.lua' or ''),
                onSelect = function() openAdmin('garage', g.id) end }
        end
        lib.registerContext({ id = 'ds_pol_gadm_glist', title = 'Garagen', menu = 'ds_pol_gadm', options = opts })
        return lib.showContext('ds_pol_gadm_glist')
    end

    if page == 'out' then
        local opts = {}
        for _, o in ipairs(data.out) do
            opts[#opts + 1] = { title = ('%s · %s'):format(o.plate, o.label), icon = 'car-side', description = ('%s %s – zum Einziehen anklicken'):format(o.callsign or '', o.name or ''),
                onSelect = function() save('recall', { plate = o.plate }) openAdmin('out') end }
        end
        if #opts == 0 then opts[1] = { title = 'Keine Dienstfahrzeuge draußen', readOnly = true } end
        lib.registerContext({ id = 'ds_pol_gadm_out', title = 'Ausgeparkte Fahrzeuge', menu = 'ds_pol_gadm', options = opts })
        return lib.showContext('ds_pol_gadm_out')
    end

    lib.registerContext({ id = 'ds_pol_gadm', title = 'Dienstgarage einstellen', options = {
        { title = ('Fahrzeuge (%d)'):format(#data.vehicles), icon = 'car', arrow = true, description = 'Welche Fahrzeuge dem PD gehören – Spawnnamen eintragen', onSelect = function() openAdmin('vehicles') end },
        { title = ('Garagen (%d)'):format(#data.garages), icon = 'warehouse', arrow = true, description = 'Standorte und Ausparkplätze', onSelect = function() openAdmin('garages') end },
        { title = ('Ausgeparkte Fahrzeuge (%d)'):format(#data.out), icon = 'car-side', arrow = true, onSelect = function() openAdmin('out') end },
    } })
    lib.showContext('ds_pol_gadm')
end

RegisterNetEvent('ds_polizei:garageAdmin', function() openAdmin() end)

AddEventHandler('onResourceStop', function(res) if res == GetCurrentResourceName() then hideText() end end)
