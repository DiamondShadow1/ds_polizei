-- Persönliche Schließfächer (Spinde) an der Wache

local L = Config.Lockers
if not L or not L.enabled then return end

local shown = false
for _, l in ipairs(L.locations) do
    lib.points.new({
        coords = l.coords, distance = 8.0,
        nearby = function(self)
            if not IsPolice() then return end
            DrawMarker(27, self.coords.x, self.coords.y, self.coords.z - 0.97, 0, 0, 0, 0, 0, 0, 0.9, 0.9, 0.9, 40, 120, 255, 140, false, false, 2, true, nil, nil, false)
            if self.currentDistance <= (L.radius or 1.5) and (OnDuty or not L.requireDuty) then
                if not shown then lib.showTextUI('[E] ' .. (l.label or 'Mein Spind'), { position = 'left-center', icon = 'box-archive' }) shown = true end
                if IsControlJustReleased(0, 38) then
                    lib.hideTextUI() shown = false
                    exports.ox_inventory:openInventory('stash', 'ds_polizei_spind')
                end
            elseif shown and self.isClosest then
                lib.hideTextUI() shown = false
            end
        end,
        onExit = function() if shown then lib.hideTextUI() shown = false end end,
    })
end
