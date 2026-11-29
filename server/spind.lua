-- Persönliche Schließfächer (Spinde): jeder Beamte hat sein eigenes ox_inventory-Lager

local L = Config.Lockers
if not L or not L.enabled then return end

local STASH = 'ds_polizei_spind'

CreateThread(function()
    local groups = {}
    for job in pairs(Config.Jobs) do groups[job] = 0 end
    local coords = {}
    for _, l in ipairs(L.locations) do coords[#coords + 1] = l.coords end
    -- owner = true: ox_inventory legt für jeden Charakter ein eigenes Fach an
    exports.ox_inventory:RegisterStash(STASH, L.label or 'Spind', L.slots or 30, L.weight or 60000, true, groups, coords)
end)
