---------------------------------------------------------------------
-- Gesetzbuch (ab 5.3)
-- Liest dieselbe Datei wie ds_doj und ds_stadtverwaltung:
--   1. ds_stadtverwaltung/shared/gesetze.lua   (eine Quelle für alle Scripte)
--   2. ds_polizei/data/gesetze.lua             (eigene Kopie, falls ds_stadtverwaltung fehlt)
-- Daraus entstehen das MDT-Programm „Gesetzbuch“ und – wenn eingeschaltet – der Bußgeldkatalog.
---------------------------------------------------------------------
local GB = Config.Gesetzbuch or {}
local Laws = { book = nil, list = nil, fines = {}, fineIndex = {}, source = nil }
DS.Laws = Laws

local function num(v) v = tonumber(v) return v and math.floor(v) or nil end

local function readFile()
    local tries = {}
    for _, s in ipairs(GB.sources or { 'ds_stadtverwaltung:shared/gesetze.lua', GetCurrentResourceName() .. ':data/gesetze.lua' }) do
        local res, path = s:match('^([^:]+):(.+)$')
        if res then
            if res == 'self' then res = GetCurrentResourceName() end
            local code = LoadResourceFile(res, path)
            if code then return code, res .. '/' .. path end
            tries[#tries + 1] = res .. '/' .. path
        end
    end
    return nil, table.concat(tries, ', ')
end

-- Ein Tatbestand landet im Bußgeldkatalog, wenn er eine Geldstrafe hat, keine Haft vorsieht und keine Staatsstraftat ist.
local function fineItem(g, p)
    if type(p.geld) ~= 'table' or p.haft then return nil end
    if p.hinweis and tostring(p.hinweis):find('Staatsstraftat') then return nil end
    local lo, hi = num(p.geld[1]) or 0, num(p.geld[2]) or num(p.geld[1]) or 0
    if hi <= 0 then return nil end
    if lo > hi then lo, hi = hi, lo end
    local maxFine = GB.maxFine or 0
    if maxFine > 0 and hi > maxFine then return nil end
    local label = ('%s %s – %s'):format(p.nr, g.kurz, p.titel or '')
    local it = { label = label, amount = hi, law = g.kurz, nr = p.nr }
    if lo ~= hi then it.min, it.max = lo, hi end   -- min 0 = „bis zu …“ (mindestens 1 $)
    if p.fs then it.fs = true end
    if p.ws then it.ws = true end
    return it
end

function Laws.Load()
    local code, src = readFile()
    Laws.list, Laws.book, Laws.fines, Laws.fineIndex = nil, nil, {}, {}
    if not code then
        print(('^3[ds_polizei] Gesetzbuch nicht gefunden (%s) – Programm „Gesetzbuch“ bleibt leer.^0'):format(src))
        return false
    end
    local env = {}
    local fn, err = load(code, '@' .. src, 't', env)
    if not fn then print(('^1[ds_polizei] Gesetzbuch fehlerhaft: %s^0'):format(err)) return false end
    local ok, e = pcall(fn)
    if not ok or type(env.Gesetze) ~= 'table' then print(('^1[ds_polizei] Gesetzbuch fehlerhaft: %s^0'):format(e or 'Gesetze fehlt')) return false end

    local list, count = {}, 0
    for _, g in ipairs(env.Gesetze) do
        local law = { kurz = g.kurz, name = g.name, vorwort = g.vorwort, waehlbar = g.waehlbar ~= false, abschnitte = {} }
        local cat = { category = ('%s – %s'):format(g.kurz, g.name), law = g.kurz, items = {} }
        for _, a in ipairs(g.abschnitte or {}) do
            local sec = { titel = a.titel, paragraphen = {} }
            for _, p in ipairs(a.paragraphen or {}) do
                count = count + 1
                local fi = law.waehlbar and fineItem(g, p) or nil
                sec.paragraphen[#sec.paragraphen + 1] = {
                    nr = p.nr, titel = p.titel, text = p.text, haft = p.haft, geld = p.geld, fs = p.fs, ws = p.ws, hinweis = p.hinweis,
                    fine = fi and fi.label or nil,
                }
                if fi then
                    cat.items[#cat.items + 1] = fi
                    Laws.fineIndex[fi.label] = fi
                end
            end
            law.abschnitte[#law.abschnitte + 1] = sec
        end
        list[#list + 1] = law
        if #cat.items > 0 then Laws.fines[#Laws.fines + 1] = cat end
    end
    Laws.list, Laws.source = list, src
    Laws.book = { titel = env.Gesetzbuch and env.Gesetzbuch.titel or 'Gesetzbuch', stand = env.Gesetzbuch and env.Gesetzbuch.stand, vorwort = env.Gesetzbuch and env.Gesetzbuch.vorwort }
    local nf = 0
    for _ in pairs(Laws.fineIndex) do nf = nf + 1 end
    print(('[ds_polizei] Gesetzbuch geladen: %d Gesetze, %d Paragraphen, %d Bußgeld-Tatbestände (%s)'):format(#list, count, nf, src))
    return true
end

--- Bußgeldkatalog für MDT und Vor-Ort-Dialog
function DS.FineCatalog()
    local out = {}
    if GB.enabled ~= false and GB.finesFromLaws ~= false then
        for _, c in ipairs(Laws.fines) do out[#out + 1] = c end
    end
    if #out == 0 or GB.showOwnFines ~= false then
        for i, c in ipairs(Config.Fines or {}) do table.insert(out, GB.ownFinesFirst ~= false and i or #out + 1, c) end
    end
    return out
end

local ownIndex = {}
for _, cat in ipairs(Config.Fines or {}) do for _, it in ipairs(cat.items) do ownIndex[it.label] = it.amount end end

--- Betrag eines Tatbestands (eigener Katalog oder Gesetzbuch). wish = gewünschter Betrag bei Spannen, wird begrenzt.
function DS.FineAmount(label, wish)
    if ownIndex[label] then return ownIndex[label] end
    local it = Laws.fineIndex[label]
    if not it or GB.finesFromLaws == false then return nil end
    if it.min == nil then return it.amount end
    wish = num(wish) or it.max
    return math.max(math.max(1, it.min), math.min(it.max, wish))
end

--- Summe + Begründung für eine Liste von Tatbeständen
function DS.FineSum(items, amounts, note, noteMax)
    local total, labels = 0, {}
    amounts = type(amounts) == 'table' and amounts or {}
    for _, label in ipairs(type(items) == 'table' and items or {}) do
        if type(label) == 'string' then
            local a = DS.FineAmount(label, amounts[label])
            if a then
                total = total + a
                local it = Laws.fineIndex[label]
                labels[#labels + 1] = (it and it.min ~= nil) and ('%s (%s $)'):format(label, a) or label
            end
        end
    end
    note = DS.Clean(note or '', noteMax or 300)
    return total, table.concat(labels, ', ') .. (note ~= '' and (' – ' .. note) or ''), #labels
end

DS.Action('laws', { duty = false }, function()
    if not Laws.list then Laws.Load() end
    return { book = Laws.book, laws = Laws.list or {}, source = Laws.source }
end)

lib.callback.register('ds_polizei:fineCatalog', function(src)
    if not DS.Context(src) then return {} end
    return DS.FineCatalog()
end)

CreateThread(function()
    if GB.enabled == false then return end
    Laws.Load()
end)

-- Gesetzbuch neu einlesen, wenn ds_stadtverwaltung (neu) startet – oder per Konsole: ds_polizei_gesetze
AddEventHandler('onResourceStart', function(res)
    if res == 'ds_stadtverwaltung' and GB.enabled ~= false then SetTimeout(500, Laws.Load) end
end)
RegisterCommand('ds_polizei_gesetze', function(src)
    if src ~= 0 then return end
    Laws.Load()
end, true)
