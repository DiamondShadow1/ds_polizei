-- Funkzellenabfrage (Client): Genehmigung durch die Staatsanwaltschaft per /antraege

RegisterNetEvent('ds_erm:approvals', function(rows)
    local opts = {}
    if #rows == 0 then
        opts[1] = { title = 'Keine offenen Anträge', icon = 'check', disabled = true }
    end
    for _, a in ipairs(rows) do
        local von, bis = a.von, a.bis
        opts[#opts + 1] = {
            title = ('#%d – %s'):format(a.id, a.ort ~= '' and a.ort or 'ohne Ort'),
            description = ('%s, beantragt von %s\nZeitraum: %d Minuten'):format(a.grund, a.beantragt_von or '?', math.floor((bis - von) / 60)),
            icon = 'tower-cell',
            onSelect = function()
                local input = lib.inputDialog(('Antrag #%d entscheiden'):format(a.id), {
                    { type = 'select', label = 'Entscheidung', required = true, options = {
                        { value = 'ja', label = 'Genehmigen' }, { value = 'nein', label = 'Ablehnen' } } },
                    { type = 'textarea', label = 'Begründung (optional)', max = 500 },
                })
                if not input then return end
                TriggerServerEvent('ds_erm:decide', a.id, input[1] == 'ja', input[2] or '')
            end,
        }
    end
    lib.registerContext({ id = 'ds_erm_antraege', title = 'Anträge auf Funkzellenabfrage', options = opts })
    lib.showContext('ds_erm_antraege')
end)
