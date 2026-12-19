Config = {}

---------------------------------------------------------------------
-- ALLGEMEIN
---------------------------------------------------------------------
Config.Debug = false

-- Sprache / Language / Język (ab 5.1): 'en' = English, 'de' = Deutsch, 'pl' = Polski
-- Übersetzungen stehen in locales/en.json und locales/pl.json (Schlüssel = deutscher Text) und lassen sich dort anpassen.
Config.Locale = 'de'
-- Jeder Beamte kann im MDT unter Einstellungen seine eigene Sprache wählen (false = immer Config.Locale)
Config.AllowPlayerLocale = true

-- Jobs, die als Polizei zählen: [jobname] = Kurzbezeichnung
Config.Jobs = {
    police = 'POL',
}

-- Organisationsname (Desktop, Kopfzeilen, Funkgerät)
Config.OrgName  = 'Redwater County Police Department'
Config.OrgShort = 'RCPD'
-- Logo/Abzeichen (Startsequenz, Dock, Ausdrucke). Leer lassen = eingebautes Polizeistern-Logo.
-- Eigenes Bild nach html/img/ legen. Mitgeliefert: 'img/rcpd_abzeichen.svg' (Redwater County), 'img/acpd_abzeichen.svg' (Anova City), 'img/wappen.png' (Kreis Mühlheim)
Config.OrgLogo  = ''

-- Mindestränge (ESX job grade) für bestimmte Rechte
Config.Permissions = {
    deleteRecords   = 3,   -- Akten / Haftbefehle löschen
    viewAllDuty     = 3,   -- Dienstzeiten aller Beamten einsehen
    dispatchAnywhere = 2,  -- Einsätze zuweisen auch ohne am Leitstellen-PC zu sitzen
    closeAnyCall    = 1,   -- Einsätze abschließen
    manageStaff     = 4,   -- Personalverwaltung: einstellen, befördern, entlassen
    liveBodycam     = 2,   -- Bodycam live ansehen auch ohne Leitstellen-PC
    deleteBodycam   = 3,   -- Bodycam-Aufnahmen löschen
    postBoard       = 3,   -- Dienstanweisungen am Schwarzen Brett veröffentlichen
    viewStats       = 0,   -- Statistik ansehen
    manageFiles     = 4,   -- Dateiablage: Ordner anlegen/löschen, Schreibschutz und Sichtbarkeit ändern
    manageRadar     = 2,   -- Blitzer: feste Anlagen ein-/ausschalten, fremde mobile Blitzer abbauen
    trafficFines    = 0,   -- Verkehrsüberwachung: Messungen prüfen, Bußgeld erheben oder einstellen
    manageArmory    = 3,   -- Waffenkammer: Dienstwaffen anderer Beamter als zurückgegeben/verloren buchen
    manageFleet     = 3,   -- Fuhrpark: ausgeparkte Dienstfahrzeuge einziehen
    vehicleTrack    = 0,   -- Fahrzeugortung per Kennzeichen (GPS-Sender)
    jail            = 0,   -- Justizvollzug: Personen einliefern
    jailEdit        = 2,   -- Haftzeit eines Insassen ändern
    jailRelease     = 3,   -- vorzeitig entlassen
    jailOffline     = 3,   -- Person einliefern, die gerade nicht in der Stadt ist (wird beim Einloggen eingeliefert)
    manageTV        = 4,   -- Wachen-TV aufstellen und entfernen (/pdtv)
    jailZone        = 4,   -- Gefängnis-Zone abstecken (/jailzone)
    aktenSenden     = 0,   -- Aktenaustausch (ds_akten): Akten an DOJ/Krankenhaus senden, anfordern, Anfragen beantworten
}

-- Aktenaustausch mit DOJ und Krankenhaus (ab 5.2, braucht die Resource ds_akten). Im MDT: Programm „Aktenaustausch“.
Config.Akten = {
    requireDuty = false,          -- true = nur im Dienst
    takeType    = 'Ermittlung',   -- Aktenart, wenn eine eingegangene Akte als neue Polizeiakte übernommen wird
}

---------------------------------------------------------------------
-- ITEMS (ox_inventory) – Einträge siehe README
---------------------------------------------------------------------
Config.Items = {
    tablet    = 'mdt_tablet',        -- MDT-Tablet
    radio     = 'polizeifunk',       -- Handfunkgerät
    bagEmpty  = 'beweistuete',       -- leere Beweistüte
    bagFull   = 'beweistuete_voll',  -- gefüllte Beweistüte (Metadaten = Asservat)
    document  = 'pol_dokument',      -- Ausdruck (Bußgeldbescheid, Haftbefehl, Akte)
    fingerprintKit     = 'fingerabdruckset',     -- Daktyloskopie-Koffer: Fingerabdrücke an Fahrzeugen sichern
    fingerprintScanner = 'fingerabdruckscanner', -- mobiler Scanner: Person identifizieren + ins AFIS aufnehmen
    gsrKit             = 'schmauchtest',         -- Schmauchspuren-Abriebset (wird verbraucht)
    mobileRadar        = 'mobiler_blitzer',      -- mobiler Blitzer zum Aufstellen
    lidar              = 'laserpistole',         -- Laser-Geschwindigkeitsmesser (Lidar)
    gpsSender          = 'gps_sender',           -- GPS-Sender zum Einbauen in ein Fahrzeug (ab 4.4)
    -- ab 5.4 (Streifen-Paket, Einstellungen in config_streife.lua): alkoholtester, drogentest, nagelband
}

---------------------------------------------------------------------
-- MDT / TABLET
---------------------------------------------------------------------
Config.MDT = {
    requireItem   = true,       -- Tablet-Item nötig (sonst reicht /mdt bzw. die Taste)
    requireDuty   = true,       -- nur im Dienst nutzbar
    command       = 'mdt',
    key           = 'F6',       -- Standardtaste (jeder Spieler kann sie in den GTA-Einstellungen ändern)
    prop          = 'prop_cs_tablet',
    -- Hintergrundbild des Desktops (html/img/). Leer lassen = Polizeiblau. Jeder Beamte kann unter Einstellungen wechseln.
    wallpaper     = '',
    animDict      = 'amb@code_human_in_bus_passenger_idles@female@tablet@base',
    anim          = 'base',
}

---------------------------------------------------------------------
-- STEMPELUHR (Ein-/Ausstempeln)
---------------------------------------------------------------------
Config.Duty = {
    points = {
        { coords = vec3(220.6404, -434.0170, 45.3293), label = 'Stempeluhr Wache' },
    },
    radius = 1.5,

    -- Gehalt beim Ausstempeln (pro Stunde, nach Rang). Wird anteilig nach Minuten bezahlt.
    -- Wenn du das nutzt, setze in ESX das normale Job-Gehalt der Polizei auf 0, sonst wird doppelt bezahlt.
    paySalary   = true,
    salaryPerHour = { [0] = 1800, [1] = 2100, [2] = 2400, [3] = 2800, [4] = 3200, [5] = 3800 },
    minMinutes  = 5,            -- kürzere Schichten werden nicht bezahlt
    maxMinutes  = 600,          -- Kappung pro Schicht (10 h)

    -- Beim Ausstempeln automatisch Funkgerät aus und Status 6
    radioOffOnClockOut = true,
}

---------------------------------------------------------------------
-- ANBINDUNG ds_staatswirtschaft
---------------------------------------------------------------------
Config.Economy = {
    useStaatswirtschaft = true,           -- wird automatisch deaktiviert, wenn die Resource nicht läuft
    resource            = 'ds_staatswirtschaft',
    societyAccount      = 'society_police',  -- aus diesem Konto wird das Gehalt bezahlt (Wochenbudget vom Staat)
    salaryTaxCategory   = 'Income',       -- Lohnsteuer über exports.ds_staatswirtschaft:ApplyTax
    fineTarget          = 'staat',        -- 'staat' = Bußgelder in die Staatskasse | 'society' = aufs Polizeikonto
    fineAccount         = 'bank',         -- Bußgelder werden von diesem Konto des Bürgers abgebucht
}

---------------------------------------------------------------------
-- LEITSTELLE
---------------------------------------------------------------------
Config.Dispatch = {
    -- Leitstellen-PCs: dort öffnet sich der Desktop im Leitstellen-Modus mit vollen Rechten
    consoles = {
        { coords = vec3(232.8288, -421.5332, 47.9191), label = 'Leitstellen-Arbeitsplatz' },
    },
    consoleRadius = 1.2,
    -- false = Leitstellen-PC öffnet in Tablet-Größe (wie das MDT-Tablet), true = bildschirmfüllend
    consoleFullscreen = false,

    -- Notruf für alle Spieler
    emergencyCommand = '911',
    emergencyCooldown = 60,          -- Sekunden

    -- Automatische Meldung "Schüsse gefallen", wenn Zivilisten schießen
    shotsFired = {
        enabled  = true,
        chance   = 0.6,              -- 60 % Chance, dass ein "Anwohner" anruft
        cooldown = 90,               -- Sekunden pro Gebiet
        ignorePolice = true,
    },

    callBlipTime  = 120,             -- Sekunden, die ein neuer Einsatz auf der Karte blinkt
    autoWaypointOnAssign = true,
    maxClosedCalls = 25,             -- abgeschlossene Einsätze, die in der Liste bleiben
}

-- Austausch mit dem Rettungsdienst (ds_krankenhaus, ab 5.1.1):
-- Im Einsatz „Rettungsdienst anfordern“ → der Einsatz erscheint in der RD-Leitstelle, Notizen/Abschluss laufen in beide Richtungen.
Config.Partner = {
    enabled     = true,
    resource    = 'ds_krankenhaus',
    label       = 'Rettungsdienst',
    short       = 'RCMC',
    autoInjured = true,      -- Beamter verletzt (automatische Meldung) → Rettungsdienst automatisch mitalarmieren
}

-- FMS-Status (Funkmeldesystem) – Taste auf dem Funkgerät = Status
Config.FMS = {
    [0] = { label = 'Notruf / Dringender Sprechwunsch', short = 'NOTRUF',   color = '#ff2d55' },
    [1] = { label = 'Einsatzbereit über Funk',          short = 'FREI FUNK', color = '#30d158' },
    [2] = { label = 'Einsatzbereit auf Wache',          short = 'WACHE',     color = '#34c759' },
    [3] = { label = 'Einsatz übernommen',               short = 'ANFAHRT',   color = '#ffd60a' },
    [4] = { label = 'Am Einsatzort',                    short = 'VOR ORT',   color = '#ff9f0a' },
    [5] = { label = 'Sprechwunsch',                     short = 'SPRECHW.',  color = '#64d2ff' },
    [6] = { label = 'Nicht einsatzbereit',              short = 'N. E.-BER.', color = '#8e8e93' },
    [7] = { label = 'Gefangenentransport',              short = 'TRANSPORT', color = '#bf5af2' },
    [8] = { label = 'Am Zielort / Gewahrsam',           short = 'ZIELORT',   color = '#5e5ce6' },
    [9] = { label = 'Fremdanmeldung / Unterstützung',   short = 'UNTERST.',  color = '#0a84ff' },
}
Config.DefaultStatus = 2   -- Status nach dem Einstempeln

---------------------------------------------------------------------
-- FUNKGERÄT (pma-voice)
---------------------------------------------------------------------
Config.Radio = {
    requireItem = true,
    command     = 'funk',
    key         = 'F9',
    maxChannel  = 500,
    -- Diese Kanäle sind nur für Polizei im Dienst (pma-voice addChannelCheck)
    restrictedChannels = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 },
    -- Davon gemeinsam mit dem Rettungsdienst (ds_krankenhaus im Dienst darf ebenfalls hinein) / shared with EMS
    sharedChannels = { 10 },
    channelNames = {
        [1]  = 'RCPD Leitstelle',
        [2]  = 'RCPD Streife 1',
        [3]  = 'RCPD Streife 2',
        [4]  = 'RCPD Einsatz',
        [5]  = 'RCPD Detectives',
        [6]  = 'RCPD SWAT',
        [7]  = 'RCPD Traffic',
        [8]  = 'RCPD Ausbildung',
        [9]  = 'RCPD Führung',
        [10] = 'BOS Gemeinsam',
    },
    defaultChannel = 1,
}

---------------------------------------------------------------------
-- LIVE-MAP
---------------------------------------------------------------------
Config.LiveMap = {
    interval = 2000,     -- ms zwischen Positions-Updates
    blips    = true,     -- Kollegen auch ingame auf der Minimap anzeigen
    blipSprite = 1, blipScale = 0.8,
    -- Kartenbild: html/img/map.jpg (GTA-V-Kachelkarte, quadratisch). Die Werte beschreiben, welchen Weltbereich das Bild abdeckt.
    -- Für diese Karte sind sie fertig eingemessen – auch eine höher aufgelöste Version derselben Karte passt ohne Änderung.
    -- Eigene Karte? Mit dem Lineal-Knopf in der Live-Map über zwei Punkte neu kalibrieren.
    image  = 'img/map.jpg',
    -- Kachelkarte (scharf bei jedem Zoom, lädt nur den sichtbaren Ausschnitt): Ordner mit info.json.
    -- Erstellen aus einem großen Kartenbild mit tools/karte_kacheln.html. Fehlt der Ordner, wird image benutzt.
    tiles  = 'img/map',
    bounds = { minX = -5661.2, maxX = 6694.0, minY = -4058.5, maxY = 8429.3 },
}

---------------------------------------------------------------------
-- SPURENSICHERUNG & LABOR
---------------------------------------------------------------------
Config.Evidence = {
    flashlight = 'WEAPON_FLASHLIGHT',
    requireAiming = true,       -- Taschenlampe muss gezielt (angeschaltet) sein
    viewDistance  = 14.0,       -- Spuren werden im Lichtkegel bis zu dieser Distanz sichtbar
    pickupDistance = 1.6,
    pickupTime    = 3500,       -- ms
    lifetime      = 45,         -- Minuten, bis Spuren am Boden verschwinden (Regen/Reinigung)

    casings = {
        enabled  = true,
        interval = 1200,        -- max. eine Hülse pro x ms pro Spieler (gegen Spam)
        ignorePolice = false,   -- auch Polizeimunition hinterlässt Hülsen
    },
    blood = {
        enabled  = true,
        interval = 15000,
        minDamage = 5,
    },
}

Config.Lab = {
    locations = {
        { coords = vec3(474.6, -996.4, 26.27), label = 'Kriminaltechnisches Labor' },
    },
    -- Mehrere Arbeitsplätze möglich – einfach weitere Einträge in locations anlegen.
    radius = 2.0,
    -- Minuten Auswertungszeit je Spurenart
    duration = { casing = 5, projectile = 5, blood = 8, fingerprint = 6, paint = 6, gsr = 3 },
    -- Wahrscheinlichkeit, dass eine Blutspur verwertbar ist (DNA-Treffer)
    bloodMatchChance = 0.9,
    -- Wahrscheinlichkeit, dass ein Lacksplitter einem Fahrzeugmodell / Kennzeichen zugeordnet werden kann
    paintMatchChance = 0.85,
}

-- Asservatenkammer (ox_inventory-Lager)
Config.EvidenceLocker = {
    enabled = true,
    coords  = vec3(472.8, -990.2, 26.27),
    slots   = 300,
    weight  = 2000000,
    minGrade = 0,
}

---------------------------------------------------------------------
-- WEITERE SPUREN: Fingerabdrücke, Projektile, Lacksplitter, Schmauchspuren
---------------------------------------------------------------------
Config.Fingerprints = {
    enabled       = true,
    lifetime      = 120,     -- Minuten, die ein Abdruck am Fahrzeug haltbar bleibt
    maxPerVehicle = 10,
    overlayLoss   = 30,      -- fasst jemand dieselbe Stelle an, verlieren ältere Abdrücke dort so viel Qualität (0–100)
    minQuality    = 45,      -- darunter ist ein Abdruck im Labor nicht auswertbar (verwischt / überlagert)
    gloveMarks    = true,    -- mit Handschuhen entsteht eine Handschuhspur (keine Person, aber Hinweis "trug Handschuhe")
    ignorePolice  = false,   -- true = Beamte im Dienst hinterlassen keine Abdrücke
    liftTime      = 6000,    -- ms Einpinseln + Abziehen
    liftDistance  = 4.0,     -- so nah muss man am Fahrzeug stehen
    consumeKit    = false,   -- Daktyloskopie-Koffer beim Benutzen verbrauchen?
    -- AFIS (Fingerabdruck-Datenbank):
    --   'registered' = nur Personen, die mit dem Fingerabdruckscanner erfasst wurden (ED-Behandlung)
    --   'all'        = jeder Bürger ist bekannt
    afis          = 'registered',
    scanTime      = 4000,    -- ms Fingerabdruckscanner
    scanDistance  = 2.0,
}

-- Trägt der Spieler Handschuhe? Bei Freemode-Figuren entscheidet das Arm-Modell (Komponente 3).
-- Alle hier gelisteten Arm-Modelle sind NACKTE Hände. Kleidungspakete auf eurem Server können andere Nummern haben –
-- ingame /handschuhcheck zeigt die aktuelle Nummer an.
Config.BareHands = {
    male   = { 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,18,26,52,53,54,55,56,57,58,59,60,61,62,112,113,114,118,125,132 },
    female = { 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,19,59,60,61,62,63,64,65,66,67,68,69,70,71,129,130,131,135,142,149,153,157,161,165 },
}
function Config.HasGloves(ped)
    local model = GetEntityModel(ped)
    local list
    if model == GetHashKey('mp_m_freemode_01') then list = Config.BareHands.male
    elseif model == GetHashKey('mp_f_freemode_01') then list = Config.BareHands.female
    else return false end   -- andere Peds: keine Handschuhe
    local arms = GetPedDrawableVariation(ped, 3)
    for _, v in ipairs(list) do if v == arms then return false end end
    return true
end

Config.Projectiles = {
    enabled     = true,      -- Projektile/Einschüsse am Auftreffpunkt (gleicher Waffen-Abgleich wie Hülsen)
    maxDistance = 80.0,      -- weiter entfernte Einschläge werden nicht erfasst
}

Config.PaintChips = {
    enabled   = true,        -- Lacksplitter bei Unfällen (Unfallflucht!)
    minSpeed  = 30,          -- km/h vor dem Aufprall
    minDamage = 25,          -- Karosserieschaden (von 1000)
    interval  = 15000,       -- ms, max. ein Splitter pro Fahrzeug
}

Config.GSR = {
    enabled     = true,      -- Schmauchspuren an den Händen nach dem Schießen
    duration    = 45,        -- Minuten nachweisbar
    washOff     = true,      -- Schwimmen / Tauchen wäscht die Spuren ab
    testTime    = 5000,      -- ms Abrieb nehmen
    testDistance = 2.0,
}

---------------------------------------------------------------------
-- VERKEHRSÜBERWACHUNG: feste & mobile Blitzer, Laserpistole
---------------------------------------------------------------------
Config.Radar = {
    enabled     = true,
    tolerance   = 3,         -- km/h Messtoleranz (wird vom Messwert abgezogen)
    range       = 32.0,      -- Messbereich in Metern
    cone        = 40,        -- Öffnungswinkel der Messung in Grad (Richtung = Blickrichtung des Blitzers)
    cooldown    = 30,        -- Sekunden, bis dasselbe Fahrzeug an derselben Anlage erneut gemessen wird
    ignoreEmergency = true,  -- Einsatzfahrzeuge mit Blaulicht werden nicht geblitzt
    ignoreClasses = { [13] = true, [14] = true, [15] = true, [16] = true, [21] = true }, -- 13 Fahrrad, 14 Boot, 15 Heli, 16 Flugzeug, 21 Zug
    flash       = true,      -- Blitzlicht für alle in der Nähe sichtbar

    -- Bußgeld: true = sofort automatisch erheben (Bescheid an Fahrer bzw. Halter),
    --          false = Messung landet im MDT (Verkehrsüberwachung) und ein Beamter entscheidet
    autoFine       = true,
    identifyDriver = true,   -- Fahrer auf dem Blitzerfoto erkennen; false = Bescheid geht an den Halter
    -- Tatbestand je nach Überschreitung (nach Toleranzabzug) – die Beträge kommen aus dem Bußgeldkatalog unten
    fines = {
        { over = 1,  label = 'Geschwindigkeitsüberschreitung bis 20 km/h' },
        { over = 21, label = 'Geschwindigkeitsüberschreitung 21–50 km/h' },
        { over = 51, label = 'Geschwindigkeitsüberschreitung über 50 km/h' },
    },

    mobile = {
        model    = 'prop_tv_cam_02',  -- Stativ-Kamera; jedes Prop geht (Fallbacks unten, falls das Modell fehlt)
        fallback = { 'prop_cctv_cam_05a', 'prop_cs_cctv' },
        headingOffset = 0.0,  -- dreht nur das Prop, falls die Kamera bei eurem Modell in eine andere Richtung zeigt
        maxPerOfficer = 2,
        limits   = { 30, 50, 70, 80, 100, 120 },
        placeTime = 5000,
        keepDays  = 0,       -- 0 = bleiben bis zum Abbau (auch über Neustarts), sonst nach x Tagen automatisch weg
    },

    -- Feste Anlagen. Position ingame mit /blitzerpos ermitteln (in Fahrtrichtung der zu messenden Autos SCHAUEN,
    -- der Blitzer misst in Blickrichtung). prop = true stellt zusätzlich einen Mast auf.
    fixed = {
        -- { name = 'Vespucci Blvd stadteinwärts', coords = vec4(0.0, 0.0, 0.0, 0.0), limit = 80, prop = true },
    },
    fixedModel = 'prop_cctv_pole_04',   -- Fallback: Config.Radar.mobile.fallback

    lidar = {
        range    = 260.0,    -- Reichweite der Laserpistole
        prop     = 'w_pi_stungun',
        bone     = 28422,
        offset   = { 0.06, 0.0, -0.01, -90.0, 0.0, 0.0 },
        limits   = { 30, 50, 70, 80, 100, 120, 150 },
    },

    keepDays = 30,           -- Messungen im MDT so lange aufheben
}

---------------------------------------------------------------------
-- BUSSGELDKATALOG
---------------------------------------------------------------------
Config.Fines = {
    {
        category = 'Straßenverkehr',
        items = {
            { label = 'Geschwindigkeitsüberschreitung bis 20 km/h', amount = 150 },
            { label = 'Geschwindigkeitsüberschreitung 21–50 km/h', amount = 450 },
            { label = 'Geschwindigkeitsüberschreitung über 50 km/h', amount = 1200 },
            { label = 'Rotlichtverstoß', amount = 300 },
            { label = 'Fahren ohne Fahrerlaubnis', amount = 2500 },
            { label = 'Fahren unter Alkohol-/Drogeneinfluss', amount = 3500 },
            { label = 'Unfallflucht', amount = 4000 },
            { label = 'Falschparken / Behinderung', amount = 120 },
            { label = 'Fahrzeug nicht verkehrssicher', amount = 400 },
        },
    },
    {
        category = 'Ordnungswidrigkeiten',
        items = {
            { label = 'Ruhestörung', amount = 250 },
            { label = 'Beleidigung', amount = 800 },
            { label = 'Missachtung polizeilicher Anweisungen', amount = 1000 },
            { label = 'Verweigerung der Identitätsfeststellung', amount = 1200 },
            { label = 'Vermummung in der Öffentlichkeit', amount = 600 },
        },
    },
    {
        category = 'Straftaten',
        items = {
            { label = 'Diebstahl', amount = 2500 },
            { label = 'Sachbeschädigung', amount = 1800 },
            { label = 'Körperverletzung', amount = 5000 },
            { label = 'Widerstand gegen Vollstreckungsbeamte', amount = 6000 },
            { label = 'Unerlaubter Waffenbesitz', amount = 8000 },
            { label = 'Besitz von Betäubungsmitteln', amount = 4500 },
            { label = 'Raub', amount = 12000 },
            { label = 'Bewaffneter Raubüberfall', amount = 25000 },
        },
    },
}

---------------------------------------------------------------------
-- GESETZBUCH (ab 5.3)
-- Liest das Gesetzbuch von Redwater County – dieselbe Datei wie ds_doj und ds_stadtverwaltung.
-- Reihenfolge: ds_stadtverwaltung/shared/gesetze.lua, danach die eigene Kopie ds_polizei/data/gesetze.lua.
-- Neu einlesen ohne Neustart: in der Server-Konsole  ds_polizei_gesetze
---------------------------------------------------------------------
Config.Gesetzbuch = {
    enabled       = true,
    sources       = { 'ds_stadtverwaltung:shared/gesetze.lua', 'self:data/gesetze.lua' },
    -- Bußgeldkatalog aus dem Gesetzbuch: alle Tatbestände mit Geldstrafe, OHNE Haft und OHNE Staatsstraftat.
    -- Straftaten mit Haft bleiben Sache des DOJ (Anklage über ds_doj).
    finesFromLaws = true,
    -- Den eigenen Katalog oben (Config.Fines) zusätzlich anzeigen? Blitzer und Strafzettel nutzen ihn intern weiter.
    showOwnFines  = false,
    ownFinesFirst = true,
    maxFine       = 0,      -- Tatbestände mit Höchstbetrag darüber nicht als Bußgeld anbieten (0 = keine Grenze)
}

Config.RecordTypes = { 'Einsatzbericht', 'Festnahme', 'Verkehrsunfall', 'Ermittlung', 'Anzeige', 'Durchsuchung' }

---------------------------------------------------------------------
-- KENNZEICHENSCANNER (ANPR) + RADAR im Streifenwagen
---------------------------------------------------------------------
Config.ANPR = {
    enabled  = true,
    autoOn   = false,           -- beim Einsteigen automatisch an
    command  = 'anpr',         -- an/aus
    key      = 'F10',
    vehicleClasses = { [18] = true },   -- 18 = Einsatzfahrzeuge
    range    = 40.0,
    interval = 350,            -- ms zwischen zwei Scans
    alertCooldown = 90,        -- Sekunden, bis dasselbe Kennzeichen erneut Alarm gibt
    shareHits = true,          -- Treffer an alle Beamten im Dienst melden
}

---------------------------------------------------------------------
-- DIENST-CHAT im MDT
---------------------------------------------------------------------
Config.Chat = {
    maxMessages = 150,
    notifyWhenClosed = true,   -- kurze Benachrichtigung, wenn das MDT zu ist
}

-- "Person vor mir" / "Fahrzeug vor mir" im MDT
Config.Nearby = { personDistance = 3.0, vehicleDistance = 7.0 }

---------------------------------------------------------------------
-- BODYCAM
---------------------------------------------------------------------
Config.Bodycam = {
    enabled     = true,
    autoOnDuty  = false,       -- true = beim Einstempeln automatisch an; false = Beamter schaltet selbst ein (F11 / MDT-Taskleiste)
    command     = 'bodycam',
    key         = 'F11',
    markCommand = 'bcmarke',   -- setzt eine Markierung in der laufenden Aufnahme

    -- Aufnahmen speichern (braucht die Resource screenshot-basic). Es wird eine Bildfolge ohne Ton gespeichert.
    record      = true,
    interval    = 2500,        -- ms zwischen zwei Bildern
    quality     = 0.45,        -- JPG-Qualität (0.1–1.0), kleiner = weniger Speicher/Netzlast
    uploadRate  = 120000,      -- Bytes pro Sekunde beim Hochladen eines Bildes
    maxMinutes  = 30,          -- danach beginnt automatisch eine neue Aufnahme
    keepDays    = 14,          -- ältere Aufnahmen werden automatisch gelöscht

    -- Live-Zugriff: am Leitstellen-PC immer, sonst ab Rang Config.Permissions.liveBodycam
    notifyWatched = true,      -- Beamter sieht, wenn die Leitstelle zuschaut
    cullingRadius = 20000.0,   -- Sichtweite für den Live-Zugriff über die ganze Karte
    timecycle     = 'scanline_cam_cheap',   -- Kamera-Look, leer lassen für normales Bild
}

---------------------------------------------------------------------
-- GEWAHRSAM (Zellenbuch im MDT für die Zellen der Wache, ohne Teleport). Haft im Gefängnis: Config.Jail
---------------------------------------------------------------------
Config.Cells = { 'Zelle 1', 'Zelle 2', 'Zelle 3', 'Zelle 4', 'Zelle 5', 'Ausnüchterung', 'Vernehmung' }

---------------------------------------------------------------------
-- JUSTIZVOLLZUG / JAIL (ab 4.5.0)
-- Haft im Bolingbroke Penitentiary: Einlieferung über das MDT (Programm „Justizvollzug“) oder am Ped
-- der Einlieferung, Effekten werden eingezogen und bei der Entlassung zurückgegeben, Haftkleidung,
-- Arbeit verkürzt die Haft, Fluchtversuche werden erkannt. 1 Hafteinheit (HE) = unitSeconds Sekunden.
-- Andere Scripte (z. B. ds_doj): exports.ds_polizei:JailPlayer(src oder identifier, minuten, grund, von)
---------------------------------------------------------------------
Config.Jail = {
    enabled      = true,
    name         = 'Bolingbroke Penitentiary',   -- Name der Anstalt (HUD, Dokumente)
    unitSeconds  = 60,          -- Sekunden pro Hafteinheit (60 = 1 HE ist 1 Minute)
    maxUnits     = 600,         -- Höchststrafe pro Einlieferung
    requireDuty  = true,        -- Einliefern nur im Dienst
    targetRadius = 6.0,         -- so nah muss die festgenommene Person beim Beamten stehen
    offlineCounts = false,      -- true = Haftzeit läuft auch, wenn die Person nicht in der Stadt ist
    loginDelay   = 8,           -- Sekunden nach dem Einloggen, dann geht es zurück in die Zelle
    closeWarrants = true,       -- aktive Haftbefehle der Person beim Einliefern als vollstreckt schließen
    documents    = true,        -- Haftbescheid bei der Einlieferung, Entlassungsschein bei der Entlassung (Item pol_dokument)

    -- Effekten: Inventar wird eingezogen und bei der Entlassung zurückgegeben
    confiscate   = true,
    keepItems    = { 'id_card', 'driver_license' },   -- diese Items behält der Häftling

    -- Gefängnis: Mittelpunkt + Radius (Fluchterkennung), Plätze im Hof, Entlassungsort   (BITTE PRÜFEN)
    prison = {
        center  = vec3(1693.3, 2569.5, 45.55),
        radius  = 170.0,
        spawns  = { vec4(1661.0, 2524.7, 45.56, 260.0), vec4(1650.8, 2540.6, 45.56, 230.0), vec4(1655.0, 2545.5, 45.56, 230.0),
                    vec4(1697.1, 2525.6, 45.56, 187.0), vec4(1673.1, 2519.8, 45.56, 230.0) },
        release = vec4(1848.1, 2586.1, 45.67, 270.0),
        blip    = { sprite = 189, color = 47, scale = 0.8 },
    },

    -- Einlieferung am Ped: Beamter steht mit der festgenommenen Person am Ped und drückt [E]  (BITTE PRÜFEN)
    -- Liegt der Punkt nicht im Gefängnis (z. B. Wache), wird die Person direkt nach Bolingbroke überstellt.
    intake = {
        { label = 'Einlieferung Bolingbroke', coords = vec4(1840.2, 2579.6, 46.01, 0.0), ped = 's_m_m_prisguard_01' },
        { label = 'Zellentrakt Mission Row',  coords = vec4(464.6, -1002.0, 24.91, 90.0), ped = 's_m_y_cop_01' },
    },
    intakeRadius = 2.5,

    -- Gefängnis-Zone: Wer sie verlässt, flüchtet. Im Spiel genauer abstecken mit /jailzone (Polygon am Zaun entlang),
    -- sonst gilt der Kreis aus prison.center + prison.radius.
    -- Flucht: Wer die Zone verlässt, ist geflohen (kein Zurück-Teleport).
    --   'alarm'    = jedes Verlassen der Zone ist eine Flucht (Standard)
    --   'teleport' = nur nach einem gelungenen Ausbruch – sonst zurück in den Hof + penaltyUnits Zusatzzeit
    -- Bei einer Flucht: Einsatz Prio 1 mit Fluchtort, Meldung + Blip für alle Beamten im Dienst, automatischer Haftbefehl, Alarm am Wachen-TV.
    -- gps: Die Fußfessel sendet die Position des Geflohenen `seconds` Sekunden lang live an alle Beamten im Dienst
    --      (alle `interval` Sekunden), danach bleibt die letzte Position `lastSeconds` Sekunden auf der Karte.
    -- Zurück in den Hof geht es nur noch nach dem Aufwachen im Krankenhaus (Tod in Haft).
    escape = { mode = 'alarm', penaltyUnits = 10, notifyPolice = true, blipSeconds = 180,
               gps = { enabled = true, seconds = 60, interval = 3, lastSeconds = 180 } },

    -- Ausbruch (bewusst schwer): Werkzeug finden → an einer Schwachstelle mehrere schwere Geschicklichkeitstests + Fortschritt →
    -- danach bleiben `window` Sekunden, um die Zone zu verlassen (mit `exit` direkt auf die andere Seite der Mauer). Fehlschlag: Werkzeug bricht evtl., Zusatzzeit, Wachen werden aufmerksam.
    breakout = {
        enabled  = true,
        item     = 'feile', itemLabel = 'Feile',   -- Item in ox_inventory eintragen (README); fehlt es, wird intern gezählt
        findChanceWork = 0.03,   -- 3 % Chance pro erledigter Arbeit, Werkzeug zu finden
        searchChance   = 0.05,   -- 5 % Chance beim Durchsuchen einer Stelle
        searchCooldown = 900,    -- Sekunden, bis dieselbe Stelle wieder durchsucht werden kann
        search = {               -- unauffällige Stellen ohne Markierung
            { label = 'Mülltonne an der Kantine',  coords = vec3(1787.8466, 2548.8008, 45.6073) },
            { label = 'Werkzeugkiste Hausmeister', coords = vec3(1689.4824, 2552.1006, 45.5649) },
            { label = 'Matratze in der Zelle',     coords = vec3(1745.3054, 2573.8738, 45.6073) },
        },
        minPolice  = 2,          -- so viele Polizisten müssen im Dienst sein
        minServed  = 300,        -- Sekunden seit Einlieferung/Einloggen, bevor ein Ausbruch geht
        cooldown   = 900,        -- Sekunden zwischen zwei Versuchen
        checks     = { 'medium', 'hard', 'hard', 'hard', 'hard' },   -- ox_lib-Geschicklichkeitstests
        keys       = { 'w', 'a', 's', 'd' },
        duration   = 30000,      -- ms Fortschritt nach den Tests
        breakChance = 0.5,       -- Fehlschlag: Werkzeug bricht
        failPenaltyUnits = 5,    -- Fehlschlag: Zusatzzeit
        noticeChance = 0.25,     -- Wachen hören schon beim Versuch etwas (Meldung ohne Namen an die Polizei)
        noticeFailChance = 0.6,  -- Fehlschlag wird gemeldet (mit Namen)
        window     = 120,        -- Sekunden nach dem Ausbruch, um aus der Zone zu kommen (der Häftling landet direkt hinter der Mauer)
        points = {               -- Schwachstellen ohne Markierung. Ohne exit landet man automatisch 12 m hinter der Zonengrenze; exit = vec4(...) für einen festen Ausgang   (BITTE PRÜFEN)
            { label = 'Zaun am Sportplatz',     action = 'Zaun aufschneiden', coords = vec3(1646.0, 2534.0, 45.56) },
            { label = 'Lüftungsschacht Küche',  action = 'Gitter abschrauben', coords = vec3(1709.0, 2547.0, 45.56) },
            { label = 'Abwasserkanal Hof',      action = 'Gully aufbrechen',  coords = vec3(1683.0, 2512.0, 45.56), duration = 45000 },
        },
    },

    -- Arbeit im Gefängnis: jede erledigte Aufgabe verkürzt die Haft
    work = {
        enabled  = true,
        reduce   = 45,          -- Sekunden weniger Haft pro Aufgabe
        duration = 12000,       -- ms pro Aufgabe
        cooldown = 60,          -- Sekunden, bis dieselbe Stelle wieder geht
        spots = {               -- BITTE PRÜFEN
            { label = 'Hof fegen',          coords = vec3(1664.0, 2531.0, 45.56), scenario = 'WORLD_HUMAN_JANITOR' },
            { label = 'Unkraut jäten',      coords = vec3(1691.0, 2520.5, 45.56), scenario = 'WORLD_HUMAN_GARDENER_PLANT' },
            { label = 'Müll einsammeln',    coords = vec3(1705.0, 2540.0, 45.56), scenario = 'PROP_HUMAN_BUM_BIN' },
            { label = 'Wände schrubben',    coords = vec3(1650.5, 2548.5, 45.56), scenario = 'WORLD_HUMAN_MAID_CLEAN' },
        },
    },

    -- Haftkleidung (Kleidungsteile des Freemode-Peds: [Komponente] = { Modell, Textur })
    outfit = {
        male   = { [1] = { 0, 0 }, [3] = { 0, 0 }, [4] = { 3, 7 }, [5] = { 0, 0 }, [6] = { 12, 12 }, [7] = { 0, 0 }, [8] = { 15, 0 }, [9] = { 0, 0 }, [10] = { 0, 0 }, [11] = { 146, 0 } },
        female = { [1] = { 0, 0 }, [3] = { 2, 0 }, [4] = { 3, 15 }, [5] = { 0, 0 }, [6] = { 66, 5 }, [7] = { 0, 0 }, [8] = { 3, 0 }, [9] = { 0, 0 }, [10] = { 0, 0 }, [11] = { 38, 3 } },
    },

    -- Befehle (Polizei; Ziel muss in der Nähe stehen, Server-Admins überall)
    commands = { jail = 'jail', unjail = 'unjail', time = 'haftzeit', zone = 'jailzone' },
    adminGroups = { admin = true, superadmin = true },
}

---------------------------------------------------------------------
-- INTERAKTION MIT [ALT] (ab 4.7.0)
-- Im Dienst [ALT] halten, auf eine Person oder ein Fahrzeug schauen, Linksklick → Menü.
-- Person: Handschellen, Führen, Tragen, ins Fahrzeug setzen / herausholen, Durchsuchen, Bußgeld, Fingerabdruck, Schmauchspuren.
-- Fahrzeug: Abfrage, Strafzettel an den Halter (z. B. Falschparken), öffnen, Kofferraum durchsuchen, Person hineinsetzen, Insassen herausholen.
-- Läuft ox_target, erscheinen die Optionen dort (gleiches Auge, gleiche Taste) – sonst nutzt ds_polizei ein eigenes Auge.
-- Hinweis: Wenn ein anderes Script (z. B. Pluto Police Job) schon Handschellen/Durchsuchen hat, eins davon abschalten.
---------------------------------------------------------------------
Config.Interaction = {
    enabled         = true,
    key             = 'LMENU',     -- Standardtaste fürs eigene Auge (linke ALT-Taste; jeder kann sie in den GTA-Einstellungen ändern)
    useOxTarget     = true,        -- true = ox_target benutzen, wenn es läuft
    requireDuty     = true,
    personDistance  = 3.0,
    vehicleDistance = 5.0,
    cuffItem        = nil,         -- z. B. 'handschellen' – dann braucht man das Item (kommt beim Abnehmen zurück)
    escortNeedsCuffs = true,       -- Führen nur bei gefesselten oder bewusstlosen Personen
    cuffTime        = 2500,        -- ms
    searchTime      = 3000,
    ticketTime      = 4000,
    unlockTime      = 8000,        -- Fahrzeug öffnen
    ticketDocument  = true,        -- Bußgeldbescheid landet als Ausdruck im Inventar der Person (bei Strafzetteln: beim Halter, wenn er in der Stadt ist)
    parkingFine     = '§ 22 StVO – Unerlaubtes Parken',   -- beim Strafzettel am Fahrzeug schon ausgewählt (Name aus dem Bußgeldkatalog; eigener Katalog: 'Falschparken / Behinderung')
    -- Hände hoch für alle Spieler (Durchsuchen geht nur, wenn die Person gefesselt ist, die Hände oben hat oder am Boden liegt)
    releaseKey      = 'X',         -- Führen/Tragen beenden (geht immer, auch ohne die Person anzuvisieren)
    handsUp         = { enabled = true, key = 'X' },
}

---------------------------------------------------------------------
-- SKY PHONE: Notruf per Handy (ab 5.1)
-- Wer die Polizei-Nummer in Sky Phone anruft (z. B. 911), landet als Einsatz in der Leitstelle.
-- Beamte im Dienst werden automatisch für Firmenanrufe erreichbar; wer am Leitstellen-PC sitzt, klingelt zuerst.
-- Standort: nur ein ungefährer Bereich beim Anruf (Funkzelle) – kein Live-Tracking.
-- In sky_phone: Firma "police" mit ServiceLine.Number = "911" und CanCall = true (Phone configurator oder Config.Companies).
---------------------------------------------------------------------
Config.SkyPhone = {
    enabled          = true,
    resource         = 'sky_phone',
    company          = 'police',   -- Firmen-ID in sky_phone (Config.Companies.Definitions)
    number           = nil,        -- Anzeige im Einsatztitel; nil = Config.Dispatch.emergencyCommand
    autoAvailability = true,       -- Einstempeln = für Notrufe erreichbar, Ausstempeln = nicht mehr
    dispatcherPriority = true,     -- am Leitstellen-PC zuerst klingeln (Disponent)
    createCall       = true,       -- eingehender Anruf → Einsatz im MDT
    assignOnAnswer   = true,       -- wer abnimmt, wird dem Einsatz zugewiesen
    areaRadius       = 150,        -- Meter: Kreis auf der Karte (die echte Position liegt irgendwo darin)
    priority         = 2,
    missedPriority   = 1,          -- nicht angenommener Anruf: Priorität hochstufen (nil = unverändert)
    retrySeconds     = 60,         -- Beamte ohne Handy/SIM werden in diesem Abstand erneut angemeldet
}

---------------------------------------------------------------------
-- PULSMESSGERÄT (ab 5.1)
-- Item benutzen oder [ALT] → „Puls messen“: Vitalmonitor mit EKG, Puls, SpO2, Blutdruck, Atmung, Temperatur.
-- Erkennt Anstrengung (Rennen), Verletzungen/Blutverlust, Bewusstlosigkeit und Tod.
-- Die gemessene Person kann per Taste nervös reagieren (Rollenspiel bei der Vernehmung) – der Puls steigt sichtbar.
---------------------------------------------------------------------
Config.Pulse = {
    enabled       = true,
    item          = 'pulsoximeter',
    requireDuty   = true,          -- Polizei: nur im Dienst
    extraJobs     = { ambulance = true },   -- diese Jobs dürfen das Gerät ebenfalls benutzen (ohne Akte)
    distance      = 2.5,
    measureTime   = 4000,          -- ms zum Anlegen
    liveSeconds   = 45,            -- so lange läuft der Monitor
    readInterval  = 2000,          -- ms zwischen zwei Messungen
    resting       = { 58, 82 },    -- Ruhepuls-Bereich (jede Person hat ihren festen Wert darin)
    exertionBpm   = 55,            -- + Puls bei voller Anstrengung
    nervousKey    = 'G',           -- Taste der gemessenen Person (false = aus)
    nervousBpm    = 34,            -- + Puls bei voller Nervosität
    nervousDecay  = 14,            -- Sekunden, bis sich der Puls wieder beruhigt
    nervousCooldown = 8,
    deadFlatline  = true,          -- tot = Nulllinie (false = kaum tastbarer Puls)
    sound         = true,          -- Piepton pro Herzschlag
    saveToFile    = true,          -- [E] = Messung in der Personenakte vermerken
}

---------------------------------------------------------------------
-- BEAMTER AM BODEN (automatischer Notruf)
---------------------------------------------------------------------
Config.OfficerDown = {
    enabled  = true,
    cooldown = 120,            -- Sekunden bis zur nächsten automatischen Meldung desselben Beamten
}

---------------------------------------------------------------------
-- AUSDRUCKE
---------------------------------------------------------------------
Config.Documents = {
    authority = 'Redwater County Police Department',  -- Kopfzeile auf Ausdrucken
    address   = 'Police Headquarters, Redwater County',
    keepDays  = 60,            -- so lange bleiben Ausdrucke lesbar
}

---------------------------------------------------------------------
-- DATEIABLAGE (Ordner auf dem Desktop)
---------------------------------------------------------------------
-- Diese Ordner werden beim ersten Start angelegt. Danach verwaltet die Führung sie im MDT (Recht: manageFiles).
-- readGrade  = ab diesem Rang sichtbar
-- writeGrade = ab diesem Rang beschreibbar – darunter ist der Ordner SCHREIBGESCHÜTZT (nur lesen)
Config.Files = {
    maxFileSize = 60000,        -- Zeichen pro Dokument
    defaultFolders = {
        { name = 'Dienstvorschriften', icon = 'fa-solid fa-book', color = '#1d56a3', readGrade = 0, writeGrade = 4 },
        { name = 'Funkcodes',          icon = 'fa-solid fa-tower-broadcast', color = '#0e7c86', readGrade = 0, writeGrade = 4 },
        { name = 'Vorlagen',           icon = 'fa-solid fa-file-lines', color = '#6b4fbb', readGrade = 0, writeGrade = 3 },
        { name = 'Ablage',             icon = 'fa-solid fa-inbox', color = '#c27c0e', readGrade = 0, writeGrade = 0 },
        { name = 'Führungsebene',      icon = 'fa-solid fa-user-shield', color = '#c73a3f', readGrade = 4, writeGrade = 4 },
    },
}

---------------------------------------------------------------------
-- WAFFENKAMMER – Dienstwaffen mit Seriennummer (im MDT nachverfolgbar)
---------------------------------------------------------------------
-- Jede ausgegebene Waffe bekommt eine eigene Seriennummer und ist im Waffenregister des MDT auf den Beamten eingetragen
-- („Dienstwaffe RCPD – ausgegeben an A-12 Mike Volkov“). Rückgabe ebenfalls an der Waffenkammer.
Config.Armory = {
    enabled   = true,
    locations = {
        { coords = vec3(245.0169, -439.3015, 45.3293), label = 'Waffenkammer' },   -- Wache RCPD (/pol_coords zum Anpassen)
    },
    radius       = 1.5,
    serialPrefix = 'PD',          -- Seriennummer: PD-26-00042 (Präfix-Jahr-laufende Nummer)
    maxPerType   = 1,             -- so viele Waffen gleichen Typs darf ein Beamter gleichzeitig ausgegeben haben

    -- Dienstwaffen (mit Seriennummer). grade = Mindestrang
    weapons = {
        { name = 'WEAPON_STUNGUN',      label = 'Taser',                 grade = 0 },
        { name = 'WEAPON_COMBATPISTOL', label = 'Dienstpistole',         grade = 0 },
        { name = 'WEAPON_PUMPSHOTGUN',  label = 'Einsatz-Schrotflinte',  grade = 2 },
        { name = 'WEAPON_CARBINERIFLE', label = 'Maschinenkarabiner',    grade = 3 },
    },

    -- Ausrüstung ohne Seriennummer: wird bis zur angegebenen Menge aufgefüllt
    equipment = {
        { name = 'ammo-9',            label = 'Munition 9 mm',         count = 60, grade = 0 },
        { name = 'ammo-shotgun',      label = 'Munition Kaliber 12',   count = 24, grade = 2 },
        { name = 'ammo-rifle',        label = 'Munition 5,56 mm',      count = 90, grade = 3 },
        { name = 'WEAPON_NIGHTSTICK', label = 'Schlagstock',           count = 1,  grade = 0 },
        { name = 'WEAPON_FLASHLIGHT', label = 'Taschenlampe',          count = 1,  grade = 0 },
        { name = 'alkoholtester',     label = 'Atemalkohol-Messgerät', count = 1,  grade = 0 },
        { name = 'drogentest',        label = 'Drogenschnelltest',     count = 5,  grade = 0 },
        { name = 'nagelband',         label = 'Nagelband',             count = 2,  grade = 1 },
    },
}

---------------------------------------------------------------------
-- DIENSTGARAGE – Fahrzeuge des PD (ingame einstellbar mit /pdgarage)
---------------------------------------------------------------------
Config.Garage = {
    enabled = true,
    adminCommand = 'pdgarage',                      -- öffnet die Garagen-Einstellungen
    adminGroups  = { admin = true, superadmin = true },
    adminGrade   = false,                           -- zusätzlich: ab diesem Polizei-Rang darf man sie verwalten (false = nur Admins)

    platePrefix   = 'RCPD',                         -- Kennzeichen: RCPD 123 (max. 8 Zeichen gesamt)
    maxPerOfficer = 1,                              -- gleichzeitig ausgeparkte Fahrzeuge pro Beamter
    radius        = 2.0,                            -- Zugangspunkt (zu Fuß)
    parkRadius    = 8.0,                            -- Einparken (im Fahrzeug)
    giveKeys      = true,                           -- Schlüssel über ds_schluessel (falls installiert)
    fuel          = 100.0,

    -- Standard-Garage (weitere Garagen und Ausparkplätze ingame mit /pdgarage anlegen)
    locations = {
        { label = 'Garage Mission Row', coords = vec3(454.6, -1017.4, 28.4),
          spawns = { vec4(438.4, -1018.3, 27.7, 90.0), vec4(441.0, -1024.2, 28.3, 90.0), vec4(453.5, -1022.2, 28.0, 90.0), vec4(450.9, -1016.5, 28.1, 90.0) } },
    },

    -- Fahrzeuge beim ersten Start (danach nur noch über /pdgarage verwalten – stehen dann in der Datenbank)
    defaultVehicles = {
        { model = 'police',  label = 'Streifenwagen (Stanier)', grade = 0 },
        { model = 'police2', label = 'Streifenwagen (Buffalo)', grade = 0 },
        { model = 'police3', label = 'Streifenwagen (Interceptor)', grade = 1 },
        { model = 'policet', label = 'Transporter', grade = 0 },
        { model = 'policeb', label = 'Motorrad', grade = 2 },
        { model = 'fbi',     label = 'Zivilfahrzeug', grade = 3 },
    },
}

---------------------------------------------------------------------
-- SPRACHSYSTEM FÜR DAS FUNKGERÄT (ab 4.4)
---------------------------------------------------------------------
Config.Voice = {
    -- 'auto' erkennt selbst, was läuft (saltychat → yaca-voice → pma-voice).
    -- Fest einstellen: 'pma-voice', 'saltychat' oder 'yaca'
    system = 'auto',
    -- Name/Frequenz, unter der ein Kanal ans Sprachsystem geht. '%d' = nur die Zahl (Kanal 2 → "2").
    -- Beispiel für eigene Bereiche: 'pd-%d' (SaltyChat) oder '%d.0' (YaCA-Frequenzen)
    channelFormat = '%d',
    -- Abweichende Resource-Namen, z. B. { yaca = 'yaca' }
    resources = {},
}

---------------------------------------------------------------------
-- FAHRZEUGORTUNG / GPS-SENDER (ab 4.4)
-- Jedes Spielerfahrzeug (owned_vehicles) hat ab Werk einen GPS-Sender. Die Polizei ortet es im MDT
-- über die Fahrzeugabfrage. Wer den Sender ausbaut (/gpsausbauen), ist nicht mehr ortbar.
---------------------------------------------------------------------
Config.GPS = {
    enabled        = true,
    cooldown       = 20,       -- Sekunden zwischen zwei Ortungen pro Beamter
    followSeconds  = 120,      -- so lange wird das Fahrzeug nach einer Ortung auf der Karte mitverfolgt (0 = nur einmal)
    followInterval = 5000,     -- ms zwischen zwei Positionsupdates beim Verfolgen
    removeCommand  = 'gpsausbauen',
    removeTime     = 25000,    -- ms zum Ausbauen
    installTime    = 15000,    -- ms zum Einbauen (Item gps_sender benutzen)
    removeTool     = nil,      -- z. B. 'WEAPON_WRENCH' – dann braucht man Werkzeug zum Ausbauen (nil = ohne)
    giveSenderOnRemove = true, -- ausgebauter Sender landet als Item im Inventar
}

---------------------------------------------------------------------
-- PERSÖNLICHE SCHLIESSFÄCHER / SPINDE (ab 4.4)
-- Jeder Beamte hat sein eigenes Fach (ox_inventory-Lager pro Charakter).
---------------------------------------------------------------------
Config.Lockers = {
    enabled     = true,
    label       = 'Spind',
    slots       = 30,
    weight      = 60000,       -- Gramm
    radius      = 1.5,
    requireDuty = false,       -- true = nur im Dienst
    locations = {
        { coords = vec3(232.6238, -438.4630, 45.3293), label = 'Mein Spind' },
    },
}

---------------------------------------------------------------------
-- WACHEN-TV (ab 4.5.0): Lagebild auf einem Fernseher in der Wache
-- Zeigt im Wechsel: offene Einsätze + Einheiten mit FMS-Status, Haftbefehle + Fahndungen, Dienstanweisungen,
-- Justizvollzug und Wetter. Beamter in Not (Status 0) erscheint als rotes Band.
-- Aufstellen im Spiel: /pdtv (Führung ab Config.Permissions.manageTV oder Server-Admins) – Pfeiltasten, Mausrad, Enter.
-- Entfernen: /pdtv entfernen. Achtung: Der Bildschirm ist für alle sichtbar, die davorstehen – nicht im Besucherbereich aufstellen.
---------------------------------------------------------------------
Config.TV = {
    enabled     = true,
    command     = 'pdtv',
    distance    = 25.0,
    refresh     = 8,            -- Sekunden zwischen zwei Aktualisierungen
    pageSeconds = 12,
    resolution  = { 1280, 720 },
    -- Lesbarkeit: textScale vergrößert den Seiteninhalt (1.0 = wie bisher, 1.35 = deutlich größer). Passt eine Seite nicht,
    -- wird nur sie automatisch bis Normalgröße zurückgenommen – es wird nichts abgeschnitten.
    textScale   = 1.35,
    -- Nahansicht: Wer näher als `distance` Meter am Fernseher steht, drückt [E] und sieht den Bildschirm gestochen scharf
    -- als Vollbild in seiner Bildschirmauflösung. [←]/[→] blättern, [E]/[Backspace]/[ESC] schließt. hold = Seiten wechseln x-mal langsamer.
    closeView   = { enabled = true, distance = 4.0, hold = 3 },
    pages       = { lage = true, fahndung = true, brett = true, haft = true, wetter = true },
    weather     = { enabled = true, unit = 'C' },   -- 'C' = °C, 'F' = °F
    -- Katastrophen aus ds_naturgewalten: Alarm-Bildschirm über allem, solange die Lage läuft (Hinweise wie Manöver nur als Band)
    disasters   = true,
    alarmNote   = 'Alle Einheiten: Einsatzbereitschaft herstellen und Weisungen der Leitstelle abwarten.',
    escapeMinutes = 15,   -- so lange zeigt der Wachen-TV den Alarm „Gefängnisausbruch“ (oder bis die Person wieder eingeliefert ist)
    ticker      = { 'Eigensicherung geht vor', 'Jede Festnahme im MDT dokumentieren', 'Funkdisziplin einhalten' },
    adminGroups = { admin = true, superadmin = true },
    defaultModel = 'prop_tv_flat_01',
    models = {
        prop_tv_flat_01 = 'tvscreen', prop_tv_flat_02 = 'tvscreen', prop_tv_flat_michael = 'tvscreen',
        ex_prop_ex_tv_flat_01 = 'ex_tvscreen', v_ilev_cin_screen = 'cinscreen',
    },
    screens = {
        -- { coords = vec3(441.0, -978.0, 31.6), heading = 90.0, model = 'prop_tv_flat_01', label = 'Bereitschaftsraum' },
        -- { coords = vec3(441.0, -978.0, 31.6), model = 'prop_tv_flat_01', existing = true },   -- vorhandener Fernseher im MLO
    },
}
