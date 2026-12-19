---------------------------------------------------------------------
-- STREIFEN-PAKET (ab 5.4.0)
-- Jede Funktion lässt sich einzeln abschalten (enabled = false), z. B. wenn Pluto Police das schon hat.
---------------------------------------------------------------------
Config.Streife = {}

-- 1) ALKOHOL- UND DROGENTEST  ([ALT] an der Person)
-- Werte kommen aus ds_krankenhaus (Labor: Alkohol/Drogen, die die Person konsumiert hat).
Config.Streife.Test = {
    enabled       = true,
    alcoholItem   = 'alkoholtester',   -- Atemalkohol-Messgerät (bleibt im Inventar)
    drugItem      = 'drogentest',      -- Drogenschnelltest (wird verbraucht)
    askConsent    = true,              -- Person muss zustimmen (sonst: "Test verweigert")
    consentTime   = 15,                -- Sekunden zum Antworten
    limit         = 0.5,               -- ab diesem Wert (Promille) gilt es im Verkehr als Verstoß
    -- Drogen im Schnelltest (Grenzwert in ng/ml wie im Labor von ds_krankenhaus)
    drugs = {
        thc    = { label = 'THC (Cannabis)',    cutoff = 1.0 },
        kokain = { label = 'Kokain',            cutoff = 25 },
        meth   = { label = 'Methamphetamin',    cutoff = 25 },
        opiat  = { label = 'Opiate',            cutoff = 10 },
        mdma   = { label = 'MDMA (Ecstasy)',    cutoff = 25 },
        benzo  = { label = 'Benzodiazepine',    cutoff = 10 },
    },
}

-- 2) NAGELBAND  (Item benutzen → wird vor dir ausgelegt, [E] daneben = einsammeln)
Config.Streife.Spikes = {
    enabled     = true,
    item        = 'nagelband',
    prop        = 'p_ld_stinger_s',
    length      = 4.0,       -- Länge in Metern (prop ist ~4 m)
    maxPerOfficer = 2,
    autoRemove  = 10,        -- Minuten, danach verschwindet ein vergessenes Nagelband
    onlyPolice  = true,      -- nur Polizei darf auslegen
}

-- 3) ABSPERRUNGEN  (/absperren – Menü mit Pylonen, Barrieren, Baken …)
Config.Streife.Barriers = {
    enabled     = true,
    command     = 'absperren',
    maxPerOfficer = 30,
    slowRadius  = 25.0,      -- KI-Verkehr fährt in diesem Umkreis langsam bzw. weicht aus
    slowSpeed   = 4.0,       -- m/s (ca. 15 km/h); 0 = KI hält an
    autoRemove  = 60,        -- Minuten
    objects = {
        { label = 'Pylone',            model = 'prop_roadcone02a',    icon = 'triangle-exclamation' },
        { label = 'Große Pylone',      model = 'prop_roadcone01a',    icon = 'triangle-exclamation' },
        { label = 'Leitbake',          model = 'prop_barrier_wat_03b', icon = 'road-barrier' },
        { label = 'Absperrgitter',     model = 'prop_barrier_work05', icon = 'road-barrier' },
        { label = 'Polizei-Barriere',  model = 'prop_barrier_work06a', icon = 'road-barrier' },
        { label = 'Absperrung "Polizei"', model = 'prop_barrier_work01a', icon = 'shield-halved' },
        { label = 'Blinklicht-Bake',   model = 'prop_air_conelight',  icon = 'lightbulb' },
        { label = 'Scheinwerfer',      model = 'prop_worklight_03b',  icon = 'sun' },
        { label = 'Schild: Unfall',    model = 'prop_sign_road_03e',  icon = 'car-burst' },
    },
}

-- 4) PUNKTE-SYSTEM FÜR DEN FÜHRERSCHEIN
-- Bei jedem Bußgeld wird der Grund mit den Regeln verglichen. Ab "limit" Punkten wird der Führerschein entzogen.
Config.Streife.Points = {
    enabled      = true,
    limit        = 8,
    expireDays   = 30,                  -- Punkte verfallen nach so vielen (echten) Tagen
    licenses     = { 'drive', 'drive_bike', 'drive_truck' },   -- ESX-Lizenzen (user_licenses), die entzogen werden
    -- Regeln: steht das Muster im Bußgeld-Grund, gibt es die Punkte (kleingeschrieben, Lua-Muster erlaubt)
    rules = {
        { pattern = 'alkohol',                 points = 3 },
        { pattern = 'drogen',                  points = 3 },
        { pattern = 'rotlicht',                points = 2 },
        { pattern = 'ohne fahrerlaubnis',      points = 3 },
        { pattern = 'fahrerflucht',            points = 3 },
        { pattern = 'unfallflucht',            points = 3 },
        { pattern = 'gefährdung',              points = 2 },
        { pattern = 'rennen',                  points = 3 },
        { pattern = 'nicht verkehrssicher',    points = 1 },
        { pattern = 'handy',                   points = 1 },
    },
    -- Geschwindigkeit (Blitzer/Laser): "… (85 km/h statt 50 …)" → Punkte nach Überschreitung
    speed = { { over = 21, points = 1 }, { over = 41, points = 2 }, { over = 61, points = 3 } },
}

-- 5) FAHRZEUGE SICHERSTELLEN / VERWAHRUNG  ([ALT] am Fahrzeug → "Sicherstellen")
Config.Streife.Impound = {
    enabled     = true,
    time        = 8000,              -- ms Abschlepp-Fortschritt
    fee         = 750,               -- Standard-Gebühr für die Herausgabe (geht in die Staatskasse)
    feeMax      = 25000,
    lot = {                          -- Verwahrstelle: hier holen Besitzer ihr Fahrzeug ab
        label  = 'Polizei-Verwahrstelle',
        coords = vec3(409.25, -1623.0, 29.29),
        spawn  = vec4(401.9, -1631.6, 29.29, 230.0),
        blip   = { sprite = 68, color = 38, scale = 0.8 },
    },
    -- Spalten in owned_vehicles (ESX-Standard). Solange verwahrt: stored = 0 (nicht in der Garage).
    storedColumn = 'stored',
}

-- 6) DASHCAM  (Bodycam aus dem Streifenwagen)
Config.Streife.Dashcam = {
    enabled       = true,
    liveInVehicle = true,   -- Live-Ansicht der Leitstelle schaltet im Fahrzeug auf die Frontkamera
    autoOnSiren   = true,   -- Blaulicht an → Aufnahme startet automatisch mit Markierung
    offset        = vec3(0.0, 0.55, 0.62),  -- Kameraposition relativ zur Fahrzeugmitte (vorne, Höhe)
}

-- 7) HUBSCHRAUBER-KAMERA  (im Polizeihubschrauber [E])
Config.Streife.Heli = {
    enabled   = true,
    key       = 'E',          -- Kamera an/aus (Keymapping, ändert jeder selbst in den GTA-Einstellungen)
    models    = { 'polmav', 'maverick', 'buzzard2', 'annihilator' },
    seats     = { -1, 0, 1, 2 }, -- Pilot (-1), Copilot (0) und hinten dürfen die Kamera nutzen
    fovMin    = 4.0, fovMax = 70.0,
    spotlight = true,         -- [H] Suchscheinwerfer (sehen alle Spieler in der Nähe)
    lehrgang  = nil,          -- z. B. 'heli' = nur mit bestandenem Lehrgang der Akademie
}

-- 8) FAHNDUNGSPLAKATE  (MDT → Streifendienst → Plakate; an den Brettern [E] ansehen)
Config.Streife.Posters = {
    enabled    = true,
    news       = true,        -- neues Plakat erscheint auch als Artikel in Redwater News (ds_news)
    newsTv     = false,       -- zusätzlich als Eilmeldung im TV
    maxActive  = 12,
    boards = {
        { label = 'Legion Square',        coords = vec3(195.2, -934.0, 30.69) },
        { label = 'Mission Row PD',       coords = vec3(433.9, -985.6, 30.71) },
        { label = 'Rathaus',              coords = vec3(-544.8, -204.6, 38.22) },
        { label = 'Sandy Shores',         coords = vec3(1853.9, 3686.5, 34.27) },
        { label = 'Paleto Bay',           coords = vec3(-446.0, 6012.5, 31.72) },
    },
    prop = 'prop_notice_board_03',      -- Brett, das an den Punkten steht ('' = keins)
}

-- 9) METALLDETEKTOR  (Eingänge von Gericht, Rathaus, Wache …)
Config.Streife.Detector = {
    enabled   = true,
    prop      = 'ch_prop_ch_metal_detector_01a',  -- '' = kein Rahmen
    radius    = 0.9,
    cooldown  = 8,          -- Sekunden pro Person
    alarmPolice = true,     -- Polizei im Dienst bekommt eine Meldung
    -- Items, die zusätzlich zu Waffen piepen
    metalItems = { 'lockpick', 'feile', 'handcuffs', 'phone', 'repairkit', 'advancedrepairkit', 'gold', 'goldbar', 'drill' },
    gates = {
        { label = 'Rathaus Eingang',      coords = vec3(-544.86, -204.52, 38.22), heading = 120.0 },
        { label = 'Mission Row PD Lobby', coords = vec3(441.2, -981.9, 30.69),   heading = 90.0 },
    },
}

-- 10) POLIZEI-AKADEMIE  (Theorie, Schießstand, Fahrprüfung → Lehrgänge in der Personalverwaltung)
Config.Streife.Academy = {
    enabled   = true,
    point     = vec3(441.0, -975.6, 30.69),       -- hier startet man die Prüfungen ([E] Akademie)
    grantPerm = 'manageStaff',                    -- wer Lehrgänge von Hand eintragen/entziehen darf
    courses = {
        { id = 'grund',   label = 'Grundausbildung',   parts = { 'theorie', 'schiessen', 'fahren' } },
        { id = 'verkehr', label = 'Verkehrsdienst',    parts = { 'theorie_verkehr' } },
        { id = 'heli',    label = 'Luftstaffel',       parts = {} },   -- nur von Hand durch die Leitung
    },
    theory = { questions = 10, pass = 0.8 },      -- 10 zufällige Fragen, 80 % zum Bestehen
    shooting = {
        start   = vec4(1724.0, 3300.0, 41.22, 285.0),  -- Schießstand (offenes Gelände)
        targets = 15, showTime = 1.8, pass = 10,        -- 15 Ziele, je 1,8 s, 10 Treffer zum Bestehen
        weapon  = 'WEAPON_PISTOL', ammo = 60,
        prop    = 'prop_range_target_01',
    },
    driving = {
        vehicle = 'police', start = vec4(1730.0, 3310.0, 41.22, 105.0),
        timeLimit = 75, maxDamage = 120,                -- Sekunden, Karosserieschaden
        -- Kurs relativ zum Start (vorwärts, rechts) in Metern – auf freier Fläche einfach anpassen
        course = { { 60, 0 }, { 110, 20 }, { 140, 70 }, { 110, 120 }, { 50, 130 }, { 10, 90 }, { 30, 40 }, { 0, 0 } },
    },
}

-- Fragen der Theorieprüfung: q = Frage, a = Antworten, c = Nummer der richtigen Antwort, t = Teil
Config.Streife.Questions = {
    { t = 'theorie', q = 'Wann dürfen Handschellen angelegt werden?', a = { 'Immer bei einer Kontrolle', 'Bei Festnahme, Fluchtgefahr oder Eigengefährdung', 'Nur mit Haftbefehl' }, c = 2 },
    { t = 'theorie', q = 'Was ist vor einer Durchsuchung ohne Festnahme nötig?', a = { 'Ein Grund (Verdacht) oder Einverständnis', 'Nichts', 'Ein Richterbeschluss in jedem Fall' }, c = 1 },
    { t = 'theorie', q = 'Wer entscheidet über Haftstrafen mit Gerichtsverfahren?', a = { 'Der Streifenbeamte', 'Das DOJ / Gericht', 'Der Bürgermeister' }, c = 2 },
    { t = 'theorie', q = 'Status 5 im Funk bedeutet …', a = { 'Sprechwunsch', 'Einsatz beendet', 'Außer Dienst' }, c = 1 },
    { t = 'theorie', q = 'Wann ist Schusswaffengebrauch erlaubt?', a = { 'Bei jeder Flucht', 'Als letztes Mittel bei Gefahr für Leib und Leben', 'Wenn der Verdächtige beleidigt' }, c = 2 },
    { t = 'theorie', q = 'Was gehört in eine Asservatenkette?', a = { 'Wer, wann, wo gesichert und übergeben hat', 'Nur das Foto', 'Nichts, die Tüte reicht' }, c = 1 },
    { t = 'theorie', q = 'Eine Person verweigert den Atemalkoholtest. Was tun?', a = { 'Gewalt anwenden', 'Blutprobe im Krankenhaus veranlassen', 'Laufen lassen' }, c = 2 },
    { t = 'theorie', q = 'Was sind Miranda-/Belehrungsrechte?', a = { 'Recht zu schweigen und auf einen Anwalt', 'Recht auf ein Telefonat mit dem Chef', 'Recht auf Kaution sofort' }, c = 1 },
    { t = 'theorie', q = 'Wann darf das Nagelband eingesetzt werden?', a = { 'Bei jeder Verkehrskontrolle', 'Bei Verfolgungen, wenn Unbeteiligte nicht gefährdet sind', 'Nie' }, c = 2 },
    { t = 'theorie', q = 'Was macht man zuerst am Tatort?', a = { 'Spuren einsammeln', 'Absichern und Erste Hilfe', 'Fotos für Social Media' }, c = 2 },
    { t = 'theorie', q = 'Wer darf Haftbefehle im MDT anlegen?', a = { 'Jeder Bürger', 'Beamte nach den Regeln der Dienststelle / DOJ', 'Nur Admins' }, c = 2 },
    { t = 'theorie', q = 'Was ist bei einem Bodycam-Einsatz wichtig?', a = { 'Rechtzeitig einschalten und Vorfälle markieren', 'Ausschalten bei Problemen', 'Nur bei Feierabend nutzen' }, c = 1 },
    { t = 'theorie_verkehr', q = 'Ab wie viel Promille liegt im Verkehr ein Verstoß vor (Standard)?', a = { '0,1 ‰', '0,5 ‰', '1,5 ‰' }, c = 2 },
    { t = 'theorie_verkehr', q = 'Wie viele Punkte führen zum Entzug des Führerscheins (Standard)?', a = { '4', '8', '20' }, c = 2 },
    { t = 'theorie_verkehr', q = 'Was passiert mit einem sichergestellten Fahrzeug?', a = { 'Es kommt in die Verwahrstelle, Abholung gegen Gebühr', 'Es wird verschrottet', 'Der Beamte darf es behalten' }, c = 1 },
    { t = 'theorie_verkehr', q = 'Wo stellt man bei einer Unfallstelle die erste Absicherung auf?', a = { 'Direkt am Unfallfahrzeug', 'Mit Abstand vor der Unfallstelle im Anfahrtsweg', 'Gar nicht' }, c = 2 },
    { t = 'theorie_verkehr', q = 'Was zeigt die Laserpistole an?', a = { 'Geschwindigkeit, Entfernung und Kennzeichen', 'Den Namen des Fahrers', 'Den Kontostand' }, c = 1 },
    { t = 'theorie_verkehr', q = 'Ein Fahrzeug steht auf der Fahndungsliste. Was tun?', a = { 'Sofort rammen', 'Leitstelle informieren, Verstärkung anfordern, sicher anhalten', 'Ignorieren' }, c = 2 },
}
