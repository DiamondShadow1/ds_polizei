-- Ausdrucke lesen (für alle Spieler) und "Beamter am Boden" erkennen

local docOpen = false

local function openDoc(id)
    local doc = lib.callback.await('ds_polizei:getDoc', false, id)
    if not doc then return Notify('Dieses Dokument kannst du nicht lesen.', 'error') end
    if doc.missing then return Notify('Das Dokument ist unleserlich geworden (zu alt).', 'error') end
    docOpen = true
    Nui('document', doc)
    SetNuiFocus(true, true)
end

-- ox_inventory: client = { export = 'ds_polizei.useDocument' }
exports('useDocument', function(data, slot)
    local meta = slot and slot.metadata or (data and data.metadata) or {}
    if not meta.docId then return Notify('Leeres Blatt.', 'inform') end
    openDoc(meta.docId)
end)

RegisterNUICallback('closeDocument', function(_, cb)
    docOpen = false
    if not MDTOpen and not (Radio and Radio.open) then SetNuiFocus(false, false) end
    cb({})
end)

---------------------------------------------------------------------
-- Beamter am Boden
---------------------------------------------------------------------
CreateThread(function()
    if not Config.OfficerDown.enabled then return end
    local down = false
    while true do
        Wait(1000)
        if OnDuty then
            local ped = PlayerPedId()
            local isDown = IsEntityDead(ped) or IsPedDeadOrDying(ped, true) or LocalPlayer.state.isDead == true or LocalPlayer.state.dead == true
            if isDown and not down then
                down = true
                TriggerServerEvent('ds_polizei:officerDown', StreetAt(GetEntityCoords(ped)))
            elseif not isDown and down then
                down = false
                TriggerServerEvent('ds_polizei:officerUp')
            end
        else
            down = false
        end
    end
end)
