-- Ermittlungs-Paket: Zeugen & Phantombild, Fährtenhund, Funkzellenabfrage
Config.Ermittlung = {}

---------------------------------------------------------------------
-- TATORTE & ZEUGEN
---------------------------------------------------------------------
Config.Ermittlung.Zeugen = {
    enabled          = true,
    fromShots        = true,      -- Schüsse von Zivilisten erzeugen automatisch einen Tatort
    ignorePolice     = true,      -- Schüsse von Polizisten im Dienst zählen nicht
    mergeMinutes     = 5,         -- weitere Schüsse desselben Täters in der Nähe gehören zum selben Tatort
    mergeDistance    = 150.0,
    witnessesDay     = { 1, 3 },  -- Anzahl Zeugen tagsüber (min, max)
    witnessesNight   = { 0, 2 },  -- nachts (22–5 Uhr)
    witnessDistance  = { 8, 55 }, -- wie weit die Zeugen das Geschehen entfernt beobachtet haben (Meter)
    placeRadius      = 90.0,      -- Zeugen erscheinen, sobald ein Beamter so nah am Tatort ist
    lifetime         = 45,        -- Minuten, bis unbefragte Zeugen nach Hause gehen
    halfLife         = 60,        -- nach so vielen Minuten ist die Erinnerung nur noch halb so gut
    unreliable       = 0.15,      -- Anteil der Zeugen, die sich in einem Detail irren
    refuses          = 0.08,      -- Anteil der Zeugen, die nichts sagen wollen
    flightDelay      = 25,        -- Sekunden nach der Tat wird die Fluchtrichtung festgestellt
    models = {
        'a_m_m_business_01', 'a_m_y_hipster_01', 'a_f_y_hipster_02', 'a_m_m_eastsa_01', 'a_f_m_bevhills_02',
        'a_m_y_business_02', 'a_f_y_business_01', 'a_m_m_genfat_01', 'a_f_m_tourist_01', 'a_m_y_runner_01',
        'a_m_o_genstreet_01', 'a_f_o_genstreet_01', 'a_m_y_vinewood_01', 'a_f_y_scdressy_01',
    },
    scenarios = { 'WORLD_HUMAN_SMOKING', 'WORLD_HUMAN_STAND_MOBILE', 'WORLD_HUMAN_HANG_OUT_STREET', 'WORLD_HUMAN_STAND_IMPATIENT', 'WORLD_HUMAN_DRINKING' },
    blip = true,                  -- Zeugen für Polizisten auf der Minimap markieren
}

-- Gegenüberstellungsraum für das Phantombild (GTA-Charaktererstellung unter dem Mission Row PD)
Config.Ermittlung.Phantombild = {
    ped    = vec4(402.86, -996.6, -100.0, 180.0),
    cam    = vec3(402.86, -999.9, -98.8),
    lookAt = vec3(402.86, -996.6, -99.1),
    fov    = 38.0,
}

---------------------------------------------------------------------
-- FÄHRTENHUND
---------------------------------------------------------------------
Config.Ermittlung.K9 = {
    enabled      = true,
    model        = 'a_c_shepherd',
    minGrade     = 0,             -- ab diesem Rang darf man einen Hund führen
    command      = 'k9',
    key          = 'F3',          -- Hundemenü
    sampleEvery  = 3,             -- Sekunden zwischen zwei Punkten der Laufwege
    keepMinutes  = 25,            -- so lange werden Laufwege gespeichert
    scentMinutes = 20,            -- so lange ist eine Spur frisch genug (Regen verkürzt das bis um 60 %)
    scentRadius  = 25.0,          -- so nah muss der Hund am Tatort sein, um Witterung aufzunehmen
    leashDistance = 30.0,         -- läuft der Hundeführer weiter weg, wartet der Hund
    drugItems    = { 'weed', 'cocaine', 'meth', 'joint', 'weed_bag', 'coke_bag', 'meth_bag', 'heroin', 'lsd', 'ecstasy' },
}

---------------------------------------------------------------------
-- FUNKZELLENABFRAGE
---------------------------------------------------------------------
Config.Ermittlung.Funkzelle = {
    enabled     = true,
    cellSize    = 350.0,          -- Größe einer Funkzelle in Metern
    logEvery    = 30,             -- Sekunden zwischen zwei Prüfungen
    keepDays    = 7,
    requireItem = true,           -- nur wer ein Handy dabei hat, wird erfasst
    phoneItems  = { 'phone' },    -- LB-Phone nutzt standardmäßig das Item 'phone'
    maxWindow   = 60,             -- maximal abfragbarer Zeitraum in Minuten
    radius      = 250.0,          -- Umkreis um den Tatort, dessen Funkzellen abgefragt werden

    -- Wer genehmigt? Jobs (mit Mindestrang). Die Genehmigung läuft über /antraege.
    approvers   = { doj = 0, justiz = 0, staatsanwaltschaft = 0 },
    -- Eilkompetenz: Polizisten ab diesem Rang dürfen selbst genehmigen (z. B. nachts ohne Staatsanwalt). nil = aus
    policeApproveGrade = 5,
    approveCommand = 'antraege',
}

-- Telefonnummer eines Spielers. Standard: LB-Phone, sonst die ESX-Spalte users.phone_number
Config.Ermittlung.GetPhoneNumber = function(src)
    if GetResourceState('lb-phone') == 'started' then
        local ok, num = pcall(function() return exports['lb-phone']:GetEquippedPhoneNumber(src) end)
        if ok and num then return tostring(num) end
    end
    local x = ESX.GetPlayerFromId(src)
    if not x then return nil end
    local num = x.get('phoneNumber') or x.get('phone_number')
    if num then return tostring(num) end
    return nil
end
