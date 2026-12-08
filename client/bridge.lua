-- Client-Brücke (offen editierbar): Framework und Benachrichtigungen
-- Für ein anderes Framework oder Notify-System nur diese Datei anpassen.

ESX = exports['es_extended']:getSharedObject()
PlayerData = ESX.GetPlayerData() or {}

-- Ist der Spieler Polizist? (Jobs aus Config.Jobs)
function IsPolice()
    return PlayerData.job and Config.Jobs[PlayerData.job.name] ~= nil
end

-- Benachrichtigung (Standard: ox_lib)
function Notify(msg, ntype, duration)
    lib.notify({ title = Config.OrgShort, description = msg, type = ntype or 'inform', duration = duration or 5000 })
end

-- Nachrichten vom Server (DS.Notify)
RegisterNetEvent('ds_polizei:notify', function(msg, ntype, duration) Notify(msg, ntype, duration) end)

RegisterNetEvent('esx:playerLoaded', function(xPlayer) PlayerData = xPlayer end)
RegisterNetEvent('esx:setJob', function(job)
    PlayerData.job = job
    if not IsPolice() and MDTOpen and CloseMDT then CloseMDT() end
end)
