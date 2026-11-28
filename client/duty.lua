-- Interaktionspunkte: Stempeluhr, Leitstellen-PC, Labor, Asservatenkammer

local shownText = nil
local function showText(text)
    if shownText == text then return end
    shownText = text
    lib.showTextUI(text, { position = 'left-center', icon = 'shield-halved' })
end
local function hideText()
    if shownText then lib.hideTextUI() shownText = nil end
end

local function marker(coords)
    DrawMarker(27, coords.x, coords.y, coords.z - 0.97, 0, 0, 0, 0, 0, 0, 0.9, 0.9, 0.9, 40, 120, 255, 140, false, false, 2, true, nil, nil, false)
end

local function addPoint(coords, radius, getText, onUse)
    lib.points.new({
        coords = coords,
        distance = 8.0,
        nearby = function(self)
            if not IsPolice() then return end
            marker(self.coords)
            if self.currentDistance <= radius then
                local text = getText()
                if text then
                    showText(text)
                    if IsControlJustReleased(0, 38) then onUse() end
                end
            elseif self.isClosest then
                hideText()
            end
        end,
        onExit = function() hideText() end,
    })
end

CreateThread(function()
    for i, p in ipairs(Config.Duty.points) do
        addPoint(p.coords, Config.Duty.radius,
            function() return OnDuty and '[E] Ausstempeln' or '[E] Einstempeln' end,
            function()
                if lib.progressCircle({ duration = 1500, label = OnDuty and 'Ausstempeln …' or 'Einstempeln …', position = 'bottom', canCancel = true,
                    disable = { move = true, combat = true }, anim = { dict = 'mp_common', clip = 'givetake1_a' } }) then
                    TriggerServerEvent('ds_polizei:toggleDuty', i)
                end
            end)
    end

    for i, c in ipairs(Config.Dispatch.consoles) do
        addPoint(c.coords, Config.Dispatch.consoleRadius,
            function() return MDTOpen and nil or '[E] ' .. c.label end,
            function() hideText() OpenMDT(i) end)
    end

    for _, l in ipairs(Config.Lab.locations) do
        addPoint(l.coords, Config.Lab.radius,
            function() return OnDuty and ('[E] ' .. l.label) or nil end,
            function() hideText() OpenLab() end)
    end

    if Config.EvidenceLocker.enabled then
        addPoint(Config.EvidenceLocker.coords, 1.5,
            function() return OnDuty and '[E] Asservatenkammer' or nil end,
            function() exports.ox_inventory:openInventory('stash', 'ds_polizei_asservate') end)
    end
end)
