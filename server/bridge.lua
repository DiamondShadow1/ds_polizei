-- ESX- und Wirtschafts-Anbindung (alles Framework-Spezifische steckt hier)
ESX = exports['es_extended']:getSharedObject()
DS = DS or {}

function DS.Log(...)
    if Config.Debug then print('^3[ds_polizei]^0', ...) end
end

-- Benachrichtigung an einen Spieler (wird beim Spieler in seine Sprache übersetzt, siehe client/bridge.lua)
function DS.Notify(src, msg, ntype, duration)
    TriggerClientEvent('ds_polizei:notify', src, msg, ntype or 'inform', duration or 5000)
end

function DS.GetPlayer(src) return ESX.GetPlayerFromId(src) end

function DS.GetIdentifier(src)
    local x = ESX.GetPlayerFromId(src)
    return x and x.identifier
end

function DS.GetName(src)
    local x = ESX.GetPlayerFromId(src)
    if not x then return GetPlayerName(src) or ('ID ' .. src) end
    local first, last = x.get('firstName'), x.get('lastName')
    if first and last then return first .. ' ' .. last end
    return x.getName and x.getName() or GetPlayerName(src)
end

-- Gibt (istPolizei, jobName, grade, gradeLabel) zurück
function DS.GetPoliceJob(src)
    local x = ESX.GetPlayerFromId(src)
    if not x or not x.job then return false end
    if Config.Jobs[x.job.name] then
        return true, x.job.name, x.job.grade or 0, x.job.grade_label or ''
    end
    return false
end

function DS.GetPlayerFromIdentifier(identifier)
    return ESX.GetPlayerFromIdentifier(identifier)
end

function DS.AddBank(src, amount, reason)
    local x = ESX.GetPlayerFromId(src)
    if not x then return false end
    x.addAccountMoney('bank', amount, reason)
    return true
end

function DS.RemoveMoney(src, account, amount, reason)
    local x = ESX.GetPlayerFromId(src)
    if not x then return false end
    local acc = x.getAccount(account)
    if not acc or acc.money < amount then return false end
    x.removeAccountMoney(account, amount, reason)
    return true
end

---------------------------------------------------------------------
-- Society-Konto (esx_addonaccount)
---------------------------------------------------------------------
local function withSociety(cb)
    local done, result = false, nil
    TriggerEvent('esx_addonaccount:getSharedAccount', Config.Economy.societyAccount, function(account)
        result = cb(account)
        done = true
    end)
    local t = GetGameTimer()
    while not done and GetGameTimer() - t < 2000 do Wait(0) end
    return result
end

function DS.SocietyRemove(amount)
    return withSociety(function(acc)
        if not acc or acc.money < amount then return false end
        acc.removeMoney(amount)
        return true
    end) == true
end

function DS.SocietyAdd(amount)
    return withSociety(function(acc)
        if not acc then return false end
        acc.addMoney(amount)
        return true
    end) == true
end

---------------------------------------------------------------------
-- ds_staatswirtschaft
---------------------------------------------------------------------
local function staatAktiv()
    return Config.Economy.useStaatswirtschaft and GetResourceState(Config.Economy.resource) == 'started'
end

-- Bußgeld verbuchen
function DS.BookFine(amount, reason)
    if Config.Economy.fineTarget == 'staat' and staatAktiv() then
        local ok = pcall(function()
            exports[Config.Economy.resource]:AddStateMoney(amount, 'Bußgeld: ' .. reason)
        end)
        if ok then return true end
        print('^1[ds_polizei] AddStateMoney fehlgeschlagen – Bußgeld geht aufs Polizeikonto.^0')
    end
    return DS.SocietyAdd(amount)
end

-- Lohnsteuer abziehen; gibt netto, steuer zurück
function DS.ApplyIncomeTax(gross)
    if staatAktiv() then
        local ok, net, tax = pcall(function()
            return exports[Config.Economy.resource]:ApplyTax(gross, Config.Economy.salaryTaxCategory)
        end)
        if ok and net then return net, tax or 0 end
    end
    return gross, 0
end
