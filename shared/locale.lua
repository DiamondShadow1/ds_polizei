-- Sprachsystem (ab 5.1): English (Standard), Deutsch, Polski
-- Die Texte stehen im Code auf Deutsch und werden beim Anzeigen übersetzt.
-- Wörterbücher: locales/en.json und locales/pl.json – Schlüssel = deutscher Text, {0} {1} … = Platzhalter.
-- Eigene Übersetzungen: einfach den Wert in der JSON-Datei ändern. Fehlt ein Eintrag, erscheint der deutsche Text.

Locale = { lang = 'de', dicts = {}, memo = {} }
Locale.Languages = {
    { code = 'en', label = 'English' },
    { code = 'de', label = 'Deutsch' },
    { code = 'pl', label = 'Polski' },
}
local VALID = { en = true, de = true, pl = true }
local RES = GetCurrentResourceName()

local function escapePattern(s) return (s:gsub('([%^%$%(%)%%%.%[%]%*%+%-%?])', '%%%1')) end

function Locale.Load(lang)
    if Locale.dicts[lang] then return Locale.dicts[lang] end
    local d = { exact = {}, patterns = {}, raw = {} }
    Locale.dicts[lang] = d
    if lang == 'de' then return d end
    local raw = LoadResourceFile(RES, ('locales/%s.json'):format(lang))
    local ok, t = pcall(json.decode, raw or '{}')
    if not ok or type(t) ~= 'table' then
        print(('^1[ds_polizei] locales/%s.json konnte nicht gelesen werden.^0'):format(lang))
        return d
    end
    d.raw = t
    for k, v in pairs(t) do
        if type(k) == 'string' and type(v) == 'string' and v ~= '' and k:sub(1, 1) ~= '_' then
            if k:find('{%d+}') then
                local order = {}
                for n in k:gmatch('{(%d+)}') do order[#order + 1] = tonumber(n) end
                local pat = '^' .. escapePattern(k):gsub('{%d+}', '(.-)') .. '$'
                d.patterns[#d.patterns + 1] = { pat = pat, out = v, order = order, len = #(k:gsub('{%d+}', '')) }
            else
                d.exact[k] = v
            end
        end
    end
    table.sort(d.patterns, function(a, b) return a.len > b.len end)
    return d
end

function Locale.Set(lang)
    if not VALID[lang] then lang = 'en' end
    Locale.lang = lang
    Locale.memo = {}
    Locale.Load(lang)
end

local trLine
function trLine(s, d, depth)
    local e = d.exact[s]
    if e then return e end
    local pre, core, post = s:match('^(%s*)(.-)(%s*)$')
    if core ~= s then
        e = d.exact[core]
        if e then return pre .. e .. post end
    end
    if #core < 2 or not core:find('%a') then return s end
    for _, p in ipairs(d.patterns) do
        local caps = { core:match(p.pat) }
        if caps[1] ~= nil then
            local out = p.out:gsub('{(%d+)}', function(n)
                n = tonumber(n)
                for i, o in ipairs(p.order) do
                    if o == n then
                        local c = caps[i] or ''
                        if depth < 1 and c ~= '' then return trLine(c, d, depth + 1) end
                        return c
                    end
                end
                return ''
            end)
            return pre .. out .. post
        end
    end
    if depth > 0 then return s end
    -- Zusammengesetzte Texte: „#12 Titel“, „Teil – Teil“, „Teil · Teil“
    local num, rest = core:match('^(#%d+%s+)(.+)$')
    if num then
        local r = trLine(rest, d, 1)
        if r ~= rest then return pre .. num .. r .. post end
    end
    for _, sep in ipairs({ ' – ', ' · ', ' | ' }) do
        if core:find(sep, 1, true) then
            local parts, changed = {}, false
            for part in (core .. sep):gmatch('(.-)' .. escapePattern(sep)) do
                local r = trLine(part, d, 1)
                if r ~= part then changed = true end
                parts[#parts + 1] = r
            end
            if changed then return pre .. table.concat(parts, sep) .. post end
        end
    end
    return s
end

-- Übersetzt einen fertigen Text (auch mehrzeilig) in die aktuelle Sprache
function Locale.Translate(s, lang)
    if type(s) ~= 'string' or s == '' then return s end
    lang = lang or Locale.lang
    if lang == 'de' then return s end
    local d = Locale.dicts[lang] or Locale.Load(lang)
    local memo = lang == Locale.lang and Locale.memo or nil
    if memo and memo[s] then return memo[s] end
    local out
    if s:find('\n') then
        local parts = {}
        for line in (s .. '\n'):gmatch('(.-)\n') do parts[#parts + 1] = trLine(line, d, 0) end
        out = table.concat(parts, '\n')
    else
        out = trLine(s, d, 0)
    end
    if memo then memo[s] = out end
    return out
end

-- Kurzform: T('Text') bzw. T('Hallo %s', name) – formatiert nach der Übersetzung
function T(s, ...)
    if select('#', ...) > 0 then
        local args = { ... }
        local ok, res = pcall(function() return Locale.Translate(s):format(table.unpack(args)) end)
        if ok then return res end
        return s:format(...)
    end
    return Locale.Translate(s)
end

local serverLang = Config.Locale or 'en'
Locale.Set(serverLang)

if IsDuplicityVersion() then
    -- Server: Befehls-Hilfen in der Server-Sprache
    if lib and lib.addCommand then
        local addCommand = lib.addCommand
        lib.addCommand = function(name, params, cb)
            if type(params) == 'table' then
                params.help = params.help and T(params.help) or nil
                for _, p in ipairs(params.params or {}) do if p.help then p.help = T(p.help) end end
            end
            return addCommand(name, params, cb)
        end
    end
    return
end

---------------------------------------------------------------------
-- Client: eigene Sprache pro Spieler (MDT → Einstellungen)
---------------------------------------------------------------------
local saved = Config.AllowPlayerLocale ~= false and GetResourceKvpString('ds_pol_lang') or nil
if saved and VALID[saved] then Locale.Set(saved) end

function Locale.SetPlayer(lang)
    if not VALID[lang] then return end
    SetResourceKvp('ds_pol_lang', lang)
    Locale.Set(lang)
    TriggerEvent('ds_polizei:localeChanged', lang)
end

local tr = Locale.Translate

-- ox_lib-Oberflächen dieser Resource automatisch übersetzen
local function trOpts(list)
    if type(list) ~= 'table' then return end
    for _, o in pairs(list) do
        if type(o) == 'table' then
            if o.title then o.title = tr(o.title) end
            if o.description then o.description = tr(o.description) end
            if o.label then o.label = tr(o.label) end
            if type(o.metadata) == 'table' then
                for i, m in pairs(o.metadata) do
                    if type(m) == 'string' then o.metadata[i] = tr(m)
                    elseif type(m) == 'table' then
                        if m.label then m.label = tr(m.label) end
                        if type(m.value) == 'string' then m.value = tr(m.value) end
                    end
                end
            end
        end
    end
end

local wrap = {
    notify = function(f) return function(data)
        if type(data) == 'table' then data.title = data.title and tr(data.title); data.description = data.description and tr(data.description) end
        return f(data)
    end end,
    showTextUI = function(f) return function(text, opts) return f(tr(text), opts) end end,
    progressBar = function(f) return function(data) if type(data) == 'table' and data.label then data.label = tr(data.label) end return f(data) end end,
    progressCircle = function(f) return function(data) if type(data) == 'table' and data.label then data.label = tr(data.label) end return f(data) end end,
    alertDialog = function(f) return function(data)
        if type(data) == 'table' then
            data.header = data.header and tr(data.header)
            if type(data.content) == 'string' then
                data.content = data.content:gsub('[^\n]+', function(line)
                    local body, tail = line:match('^(.-)(%s*)$')
                    return tr(body) .. tail
                end)
            end
            if type(data.labels) == 'table' then for k, v in pairs(data.labels) do data.labels[k] = tr(v) end end
        end
        return f(data)
    end end,
    registerContext = function(f) return function(ctx)
        local list = ctx and ctx.id and { ctx } or ctx
        for _, c in pairs(type(list) == 'table' and list or {}) do
            if type(c) == 'table' then
                if c.title then c.title = tr(c.title) end
                trOpts(c.options)
            end
        end
        return f(ctx)
    end end,
    inputDialog = function(f) return function(heading, rows, opts)
        for _, r in ipairs(type(rows) == 'table' and rows or {}) do
            if type(r) == 'table' then
                if r.label then r.label = tr(r.label) end
                if r.description then r.description = tr(r.description) end
                if r.placeholder then r.placeholder = tr(r.placeholder) end
                if type(r.options) == 'table' then for _, o in ipairs(r.options) do if o.label then o.label = tr(o.label) end end end
            elseif type(r) == 'string' then
                rows[_] = tr(r)
            end
        end
        if type(opts) == 'table' and type(opts.labels) == 'table' then
            for k, v in pairs(opts.labels) do opts.labels[k] = tr(v) end
        end
        return f(tr(heading), rows, opts)
    end end,
}
for name, mk in pairs(wrap) do
    local f = lib[name]
    if f then lib[name] = mk(f) end
end

-- Blip-Namen, Hilfetexte, 3D-Texte
for _, native in ipairs({ 'AddTextComponentSubstringPlayerName', 'AddTextComponentString' }) do
    local orig = _G[native]
    if orig then _G[native] = function(s, ...) return orig(tr(s), ...) end end
end

-- Chat-Vorschläge und Tastenbelegungen
local triggerEvent = TriggerEvent
TriggerEvent = function(name, ...)
    if name == 'chat:addSuggestion' then
        local cmd, help, params = ...
        if type(params) == 'table' then for _, p in ipairs(params) do if p.help then p.help = tr(p.help) end end end
        return triggerEvent(name, cmd, help and tr(help), params)
    end
    return triggerEvent(name, ...)
end
local registerKeyMapping = RegisterKeyMapping
RegisterKeyMapping = function(cmd, desc, ...) return registerKeyMapping(cmd, tr(desc), ...) end
