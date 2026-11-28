-- Waffenkammer (Client): Punkt an der Wache, Menü zum Ausgeben/Zurückgeben

local A = Config.Armory
if not A or not A.enabled then return end

local openMenu

local function issue(w)
    local ok, res = lib.callback.await('ds_polizei:armoryIssue', false, w.name)
    if ok then
        Notify(('%s ausgegeben – Seriennummer %s. Im MDT auf dich eingetragen.'):format(w.label, res), 'success', 7000)
    else
        Notify(res or 'Ausgabe nicht möglich.', 'error')
    end
    openMenu()
end

local function giveBack(serial, label)
    local ok, res = lib.callback.await('ds_polizei:armoryReturn', false, serial)
    if not ok then return Notify(res or 'Rückgabe nicht möglich.', 'error') end
    if res.returned > 0 then
        Notify(serial and ('%s (%s) zurückgegeben.'):format(label or 'Waffe', serial) or ('%d Dienstwaffe(n) zurückgegeben.'):format(res.returned), 'success')
    end
    if #res.missing > 0 then
        Notify(('Nicht bei dir: %s – liegt sie woanders? Sonst als verloren melden.'):format(table.concat(res.missing, ', ')), 'error', 8000)
    end
    openMenu()
end

local function reportLost(serial)
    local c = lib.alertDialog({ header = 'Dienstwaffe verloren?', content = ('Die Waffe **%s** wird im Waffenregister als verloren markiert. Taucht sie wieder auf, sieht man das bei jeder Abfrage.'):format(serial),
        centered = true, cancel = true, labels = { confirm = 'Verlust melden', cancel = 'Abbrechen' } })
    if c ~= 'confirm' then return openMenu() end
    if lib.callback.await('ds_polizei:armoryLost', false, serial) then Notify('Verlust gemeldet.', 'inform') end
    openMenu()
end

openMenu = function()
    local st = lib.callback.await('ds_polizei:armoryState', false)
    if not st or st.error then return Notify(st and st.error or 'Waffenkammer nicht erreichbar.', 'error') end
    local opts = {}
    local anyIssued = false
    for _, w in ipairs(st.weapons) do
        if #w.issued > 0 then
            for _, r in ipairs(w.issued) do
                anyIssued = true
                opts[#opts + 1] = {
                    title = ('%s  ·  %s'):format(w.label, r.serial), icon = 'gun', iconColor = '#2f7bff',
                    description = r.inInventory and 'Bei dir – zum Zurückgeben anklicken' or 'Nicht in deinem Inventar',
                    metadata = { { label = 'Ausgegeben', value = r.when or '' }, { label = 'Seriennummer', value = r.serial } },
                    onSelect = function()
                        if r.inInventory then giveBack(r.serial, w.label) else reportLost(r.serial) end
                    end,
                }
            end
        else
            opts[#opts + 1] = {
                title = w.label, icon = 'gun', disabled = not w.allowed,
                description = w.allowed and 'Ausgeben – bekommt eine eigene Seriennummer' or ('Erst ab Rang %d'):format(w.grade),
                onSelect = function() issue(w) end,
            }
        end
    end
    if anyIssued then
        opts[#opts + 1] = { title = 'Alle Dienstwaffen zurückgeben', icon = 'box-archive', onSelect = function() giveBack(nil) end }
    end
    for _, e in ipairs(st.equipment) do
        local full = e.have >= e.count
        opts[#opts + 1] = {
            title = e.label, icon = 'box-open', disabled = not e.allowed or full,
            description = not e.allowed and ('Erst ab Rang %d'):format(e.grade) or (full and ('Voll (%d)'):format(e.have) or ('Auffüllen auf %d (hast %d)'):format(e.count, e.have)),
            onSelect = function()
                local ok, res = lib.callback.await('ds_polizei:armoryEquip', false, e.name)
                Notify(ok and ('%dx %s erhalten.'):format(res, e.label) or (res or 'Nicht möglich.'), ok and 'success' or 'error')
                openMenu()
            end,
        }
    end
    lib.registerContext({ id = 'ds_pol_armory', title = ('Waffenkammer – %s'):format(st.org), options = opts })
    lib.showContext('ds_pol_armory')
end

-- Punkte an der Wache
local shown = false
for _, l in ipairs(A.locations) do
    lib.points.new({
        coords = l.coords, distance = 8.0,
        nearby = function(self)
            if not IsPolice() then return end
            DrawMarker(27, self.coords.x, self.coords.y, self.coords.z - 0.97, 0, 0, 0, 0, 0, 0, 0.9, 0.9, 0.9, 40, 120, 255, 140, false, false, 2, true, nil, nil, false)
            if self.currentDistance <= A.radius and OnDuty then
                if not shown then lib.showTextUI('[E] ' .. (l.label or 'Waffenkammer'), { position = 'left-center', icon = 'gun' }) shown = true end
                if IsControlJustReleased(0, 38) then lib.hideTextUI() shown = false openMenu() end
            elseif shown and self.isClosest then
                lib.hideTextUI() shown = false
            end
        end,
        onExit = function() if shown then lib.hideTextUI() shown = false end end,
    })
end
