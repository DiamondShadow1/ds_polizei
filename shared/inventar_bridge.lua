-- Inventar-Brücke: OXI:Funktion(...) statt exports.ox_inventory:Funktion(...)
-- Läuft ox_inventory, geht alles direkt dorthin. Ohne ox_inventory (z. B. HEX Inventory / ESX-Inventar)
-- wird die Resource ds_inventar benutzt, falls vorhanden.

local function useOx()
    local m = GlobalState.ds_inventar_ox
    if m == nil then return GetResourceState('ox_inventory') == 'started' end
    return m
end

OXI = setmetatable({}, {
    __index = function(t, k)
        local f = function(_, ...)
            local ex = useOx() and exports.ox_inventory or exports.ds_inventar
            return ex[k](ex, ...)
        end
        rawset(t, k, f)
        return f
    end,
})

-- Ist ein Inventar bereit? (ersetzt GetResourceState('ox_inventory') == 'started')
function OXI.ready()
    return GetResourceState('ox_inventory') == 'started' or GetResourceState('ds_inventar') == 'started'
end

function OXI.isOx() return useOx() end
