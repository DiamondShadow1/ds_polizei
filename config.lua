Config = {}

---------------------------------------------------------------------
-- ALLGEMEIN
---------------------------------------------------------------------
Config.Debug = false

-- Jobs, die als Polizei zählen: [jobname] = Kurzbezeichnung
Config.Jobs = {
    police = 'POL',
}

-- Organisationsname (Desktop, Kopfzeilen, Funkgerät)
Config.OrgName  = 'Police Department'
Config.OrgShort = 'PD'
-- Logo/Abzeichen (Startsequenz, Dock, Gutachten, Ausdrucke). Leer lassen = eingebautes Polizeistern-Logo.
-- Eigenes Bild nach html/img/ legen, z. B. 'img/logo.png'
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
    -- Hintergrundbild des Desktops (html/img/), z. B. 'img/hintergrund.jpg'. Leer lassen = Polizeiblau.
    -- Jeder Beamte kann unter Einstellungen wechseln.
    wallpaper     = '',
    animDict      = 'amb@code_human_in_bus_passenger_idles@female@tablet@base',
    anim          = 'base',
}

---------------------------------------------------------------------
-- STEMPELUHR (Ein-/Ausstempeln)
---------------------------------------------------------------------
Config.Duty = {
    points = {
        { coords = vec3(441.1, -981.9, 30.69), label = 'Stempeluhr Wache' },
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
-- WIRTSCHAFT (optional: Staatskasse/Steuern über ein externes Script, z. B. ds_staatswirtschaft)
-- Ohne ein solches Script gehen Bußgelder aufs Polizeikonto und Gehälter werden ohne Steuer gezahlt.
-- Eigene Anbindung: Funktionen DS.BookFine / DS.ApplyIncomeTax in server/bridge.lua anpassen.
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
        { coords = vec3(440.3, -978.8, 30.69), label = 'Leitstellen-Arbeitsplatz' },
    },
    consoleRadius = 1.2,
    -- false = Leitstellen-PC öffnet in Tablet-Größe (wie das MDT-Tablet), true = bildschirmfüllend
    consoleFullscreen = false,

    -- Notruf für alle Spieler
    emergencyCommand = '110',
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
    channelNames = {
        [1]  = 'PD Leitstelle',
        [2]  = 'PD Streife 1',
        [3]  = 'PD Streife 2',
        [4]  = 'PD Einsatz',
        [5]  = 'PD Detectives',
        [6]  = 'PD SWAT',
        [7]  = 'PD Traffic',
        [8]  = 'PD Ausbildung',
        [9]  = 'PD Führung',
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
    -- Kartenbild: html/img/map.jpg (eigenes Bild, siehe README). Die Werte beschreiben, welchen Weltbereich das Bild abdeckt.
    -- Voreingestellt für die verbreitete quadratische GTA-V-Kachelkarte (Leaflet-Atlas/Satellit, jede Auflösung).
    -- Andere Karte? Mit dem Lineal-Knopf in der Live-Map über zwei Punkte kalibrieren.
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

Config.RecordTypes = { 'Einsatzbericht', 'Festnahme', 'Verkehrsunfall', 'Ermittlung', 'Anzeige', 'Durchsuchung' }

---------------------------------------------------------------------
-- KENNZEICHENSCANNER (ANPR) + RADAR im Streifenwagen
---------------------------------------------------------------------
Config.ANPR = {
    enabled  = true,
    autoOn   = true,           -- beim Einsteigen automatisch an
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
-- GEWAHRSAM (Zellenbuch im MDT, ohne Teleport – verträgt sich mit eurem Jail-Script)
---------------------------------------------------------------------
Config.Cells = { 'Zelle 1', 'Zelle 2', 'Zelle 3', 'Zelle 4', 'Zelle 5', 'Ausnüchterung', 'Vernehmung' }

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
    authority = 'Police Department',  -- Kopfzeile auf Ausdrucken
    address   = 'Mission Row Police Station',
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
-- („Dienstwaffe PD – ausgegeben an A-12 Max Muster“). Rückgabe ebenfalls an der Waffenkammer.
Config.Armory = {
    enabled   = true,
    locations = {
        { coords = vec3(451.7, -980.1, 30.69), label = 'Waffenkammer' },   -- Mission Row – auf deinen Raum anpassen (/pol_coords)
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

    platePrefix   = 'PD',                           -- Kennzeichen: PD 12345 (max. 8 Zeichen gesamt)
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
        { coords = vec3(452.6, -992.8, 30.69), label = 'Mein Spind' },
    },
}
