# ds_polizei

**Komplettes Polizei-System für FiveM (ESX Legacy)** – Desktop-MDT im Tablet, Leitstelle mit FMS-Status, Handfunkgerät,
Spurensicherung mit Kriminaltechnischem Labor, Ermittlungen, Verkehrsüberwachung, Waffenkammer mit Seriennummern,
eine ingame einstellbare Dienstgarage, Fahrzeugortung per GPS-Sender und persönliche Spinde.

![Version](https://img.shields.io/badge/Version-4.4.0-2f7bff) ![ESX Legacy](https://img.shields.io/badge/Framework-ESX%20Legacy-1f2a3a) ![ox](https://img.shields.io/badge/ox__lib%20%7C%20ox__inventory%20%7C%20oxmysql-required-1f2a3a) ![Lizenz](https://img.shields.io/badge/Lizenz-GPL--3.0-1f9d61) ![Sprache](https://img.shields.io/badge/Sprache-Deutsch-555)

![Desktop](docs/screenshots/desktop.jpg)

> **Kostenlos und frei verwendbar** unter der GPL-3.0 – ds_polizei wird nicht verkauft. Freie Verwendung geplant ab **15.12.2026**.
>
> **Entstehung:** Dieses Script wurde hauptsächlich mit Hilfe einer KI erstellt. Idee, Vorgaben und Weiterentwicklung: **DiamondShadow**.

Ausführliche Dokumentation mit Bildern: [`docs/ds_polizei_Dokumentation.pdf`](docs/ds_polizei_Dokumentation.pdf) · Alle Änderungen: [`CHANGELOG.md`](CHANGELOG.md)

---

## Inhalt

- [Funktionen](#funktionen)
- [Bilder](#bilder)
- [Voraussetzungen](#voraussetzungen)
- [Installation](#installation)
- [Items](#items)
- [Was du anpassen musst](#was-du-anpassen-musst)
- [Waffenkammer & Dienstgarage](#waffenkammer--dienstgarage)
- [Fahrzeugortung, Spinde & Funk](#fahrzeugortung-spinde--funk)
- [Kartenbild für die Live-Map](#kartenbild-für-die-live-map)
- [Für andere Scripte](#für-andere-scripte)
- [FMS-Status](#fms-status)
- [Performance](#performance)
- [Geplant](#geplant)
- [Lizenz](#lizenz)

---

## Funktionen

| Teil | Kurz erklärt |
|---|---|
| **MDT-Tablet** | Item `mdt_tablet` oder **F6** / `/mdt`. Der Beamte hält ein Tablet-Prop in der Hand. Oberfläche wie ein Desktop mit Programmen, Fenstern, Taskleiste und Startmenü. |
| **Leitstellen-PC** | An der Leitstelle in der Wache **E** drücken: der Desktop öffnet sich bildschirmfüllend mit der Leitstelle, ohne Tablet, mit Rechten zum Zuweisen. |
| **Programme** | Leitstelle, Live-Map, Bodycam, Dienst-Chat, Personenauskunft, Fahrzeugabfrage, Waffenregister, Akten & Berichte, Haftbefehle & Fahndung, Bußgeldkatalog, Verkehrsüberwachung, Gewahrsamsbuch, Asservate & Labor, Ermittlungen, Waffenkammer, Fuhrpark, Personalverwaltung, Dienstzeiten, Schwarzes Brett, Statistik, Dateiablage, Notizblock, Einstellungen. |
| **Leitstelle** | Einsätze mit Prio 1–3, Einheiten mit FMS-Status, Alarmieren, Übernehmen, Lagemeldungen, Navigation, Sprechaufforderung **J** bei Status 5, Textnachricht aufs Funkgerät. |
| **Notruf 110** | Jeder Spieler: `/110 Text` (ohne Text öffnet sich ein Eingabefeld). Landet sofort in der Leitstelle. |
| **Schüsse gemeldet** | Schießt ein Zivilist, ruft mit 60 % Chance ein „Anwohner“ an (pro Gebiet mit Abklingzeit). |
| **Spurensicherung** | Jeder Schuss wirft eine Hülse aus, Verletzungen hinterlassen Blut. Mit **Taschenlampe ausrüsten + zielen** leuchten Spuren im Lichtkegel auf, **E** sichert sie in eine leere Beweistüte. |
| **Labor** | Gefüllte Beweistüten im Labor abgeben. Nach der Auswertung (Hülse 5 Min., Blut 8 Min.) steht das Gutachten im MDT: Kaliber, Waffentyp, **Seriennummer und registrierter Besitzer** (aus ox_inventory) bzw. DNA-Treffer. Danach kann die Tüte abgeholt werden. |
| **Asservatenkammer** | ox_inventory-Lager in der Wache. |
| **Stempeluhr** | **E** an der Stempeluhr: ein-/ausstempeln. Beim Ausstempeln Gehalt nach Rang und Minuten aus `society_police`, Lohnsteuer optional über ein Steuer-Script (siehe `Config.Economy`). |
| **Bodycam** | **F11** / `/bodycam`. Live-Zugriff der Leitstelle, Aufnahmen als Bildfolge (braucht screenshot-basic). |
| **Funkgerät** | Item `polizeifunk` oder **F9** / `/funk`. Tasten **1–9 = Status**, **0 / roter NOT-Knopf = Notruf** (zweimal drücken hebt ihn auf), Pfeile = Kanal/Lautstärke, `*` Kanal direkt eingeben + `#`. Kanäle 1–10 sind nur im Dienst nutzbar. Weggesteckt zeigt eine kleine Anzeige Kanal und Status. |
| **Live-Map** | Alle Beamten im Dienst mit Status-Farbe, Blickrichtung, Fahrzeug-Symbol und offene Einsätze. Kollegen erscheinen zusätzlich ingame auf der Minimap. |
| **3D-Asservate** | In „Asservate“ ist jedes Beweisstück als drehbares 3D-Objekt zu sehen: Hülse (Pistole, Gewehr oder Schrot – je nach Kaliber, mit Bodenprägung und Maßstab) bzw. Blutspur auf dem Spurenträger. |
| **Tatort 3D** | Zweiter Reiter im Asservat: alle Spuren im Umkreis von 45 m (±6 Std.) mit nummerierten Spurentafeln, Absperrband und Nordpfeil. Klick auf eine Tafel öffnet das Asservat. |
| **Ballistik-Abgleich** | Ausgewertete Hülsen werden automatisch verglichen. Stammt eine Hülse aus derselben Waffe wie Hülsen von anderen Tatorten, listet das Gutachten diese auf – auch bei Waffen ohne Seriennummer. |
| **Kennzeichenscanner + Radar** | Im Einsatzfahrzeug (Fahrzeugklasse 18) liest der Scanner automatisch die Kennzeichen vor und hinter dir und misst deren Geschwindigkeit. Gestohlene oder zur Fahndung ausgeschriebene Fahrzeuge lösen Alarm aus und werden allen Kollegen gemeldet. An/aus: **F10** / `/anpr`. |
| **Person / Fahrzeug vor mir** | Knopf in „Personen“ öffnet die Akte der Person direkt vor dir (Ausweiskontrolle, max. 3 m), Knopf in „Fahrzeuge“ fragt das nächste Fahrzeug ab. |
| **Dienst-Chat** | Textchat für alle Beamten im Dienst, inklusive automatischer Meldungen des Kennzeichenscanners. |
| **Lagebild** | Auf dem Desktop: offene Einsätze, freie Einheiten, Einheiten im Einsatz, neuester Einsatz und ausgelöste Notrufe. |
| **Bußgelder** | Katalog in der `config.lua`. Wird direkt vom Bankkonto abgebucht und geht in die **Staatskasse** (mit Steuer-Script) bzw. aufs Polizeikonto. Nicht gedeckt oder offline: wird beim nächsten Login eingezogen. |
| **Ermittlungen** | Zeugen mit realistischem Gedächtnis und Phantombild, Fährtenhund (K9) auf dem echten Laufweg des Täters, Funkzellenabfrage mit Genehmigung durch die Staatsanwaltschaft. |
| **Weitere Spuren** | Fingerabdrücke an Fahrzeugen mit AFIS, Projektile, Lacksplitter bei Unfällen, Schmauchspuren – alle mit eigenem Gutachten im Labor. |
| **Verkehrsüberwachung** | Mobile und feste Blitzer mit Blitzerfoto, Laserpistole (Lidar), Bußgeld an Fahrer oder Halter. |
| **Desktop wie am PC** | Alle Programme als Symbole, Dock, Startmenü mit Suche, Rechtsklick-Menüs, zwei Designs, eigenes Logo und Hintergrund. |
| **Dateiablage** | Ordner mit Dokumenten, Sicht- und Schreibrechte nach Dienstgrad – geprüft auf dem Server. |
| **Verwaltung** | Personalverwaltung (einstellen, befördern, entlassen), Dienstzeiten, Schwarzes Brett, Statistik, Gewahrsamsbuch, Ausdrucke als Item. |
| **Waffenkammer** | Dienstwaffen mit eigener Seriennummer, im MDT auf den Beamten eingetragen. |
| **Dienstgarage** | Fahrzeuge, Garagen und Ausparkplätze ingame per `/pdgarage` einstellen, Fuhrpark im MDT. |
| **Fahrzeugortung** | Jedes Spielerfahrzeug hat einen GPS-Sender – im MDT per Kennzeichen orten und kurz verfolgen. Täter können den Sender ausbauen. |
| **Spinde** | Jeder Beamte hat sein eigenes Schließfach in der Wache. |
| **Funk** | Läuft mit pma-voice, SaltyChat oder YaCA – wird automatisch erkannt. |

Die ausführliche Beschreibung jeder Funktion steht im [CHANGELOG](CHANGELOG.md) bei der Version, in der sie dazukam.

## Bilder

| | |
|---|---|
| ![Waffenkammer](docs/screenshots/waffenkammer.jpg) **Waffenkammer** – Ausgabebuch mit Seriennummern | ![Waffenregister](docs/screenshots/waffenregister.jpg) **Waffenregister** – Dienstwaffen und Warnung bei verlorener Waffe |
| ![Fuhrpark](docs/screenshots/fuhrpark.jpg) **Fuhrpark** – Dienstfahrzeuge im Einsatz | ![Live-Map](docs/screenshots/livemap.jpg) **Live-Map** – Einheiten, Einsätze, Blitzer (Kartenbild selbst einfügen) |
| ![Labor](docs/screenshots/labor.jpg) **Labor** – Probeneingang, Auswertung, Gutachten | ![Fingerabdruck](docs/screenshots/fingerabdruck.jpg) **Gutachten** – Fingerabdruck mit AFIS-Vergleich |
| ![Blitzer](docs/screenshots/blitzer.jpg) **Verkehrsüberwachung** – Blitzerfoto | ![Lidar](docs/screenshots/lidar.jpg) **Laserpistole** – Anzeige beim Messen |

Alle Bilder mit Beispieldaten. Behördenname, Kürzel, Logo und Hintergrund stellst du in der `config.lua` ein.

## Voraussetzungen

| Resource | | Hinweis |
|---|---|---|
| FiveM-Server | Pflicht | Aktuelles empfohlenes Artifact, **OneSync** aktiv |
| [es_extended](https://github.com/esx-framework/esx_core) | Pflicht | ESX Legacy, mindestens 1.9 empfohlen |
| [ox_lib](https://github.com/overextended/ox_lib) | Pflicht | Version 3.x |
| [ox_inventory](https://github.com/overextended/ox_inventory) | Pflicht | Version 2.x |
| [oxmysql](https://github.com/overextended/oxmysql) | Pflicht | Version 2.x |
| Sprachsystem | Pflicht (eins davon) | [pma-voice](https://github.com/AvarianKnight/pma-voice), [SaltyChat](https://github.com/v10networkscom/saltychat-fivem) oder [YaCA](https://github.com/yaca-systems/fivem-yaca-typescript) – siehe `Config.Voice` |
| screenshot-basic | optional | nur für Bodycam-**Aufnahmen** (Live-Zugriff geht ohne) |
| ds_schluessel | optional | Schlüssel für ausgeparkte Dienstfahrzeuge |
| LegacyFuel / ox_fuel | optional | voller Tank beim Ausparken |
| LB-Phone | optional | Rufnummern für die Funkzellenabfrage (sonst `users.phone_number`) |
| Steuer-/Staatskassen-Script | optional | z. B. ds_staatswirtschaft (Exports `AddStateMoney`, `ApplyTax`) |

QBCore/Qbox werden nicht direkt unterstützt. Alles Framework-Spezifische steckt in `server/bridge.lua` und `client/bridge.lua` – dort lässt sich eine Anbindung ergänzen.

## Installation

1. Repository herunterladen (**Code → Download ZIP**) oder klonen.
2. Den Ordner nach `resources/` legen und **in `ds_polizei` umbenennen** (bei GitHub-Downloads heißt er sonst z. B. `ds_polizei-main`). Der Name ist wichtig, weil die Item-Exports darauf verweisen.
3. In die `server.cfg` **nach** `oxmysql`, `ox_lib`, `es_extended`, `ox_inventory` und deinem Sprachsystem (pma-voice / saltychat / yaca-voice, ggf. Steuer-Script):
   ```
   ensure ds_polizei
   ```
4. Items eintragen (siehe [Items](#items)).
5. Server starten. Die Datenbanktabellen legt das Script beim ersten Start selbst an (`sql/install.sql` nur, wenn du es lieber von Hand machst).
6. In der `config.lua` Behörde, Job-Namen, Ränge und Koordinaten einstellen. Dienstfahrzeuge ingame mit `/pdgarage` anlegen.

## Items

In `ox_inventory/data/items.lua` eintragen:

```lua
['mdt_tablet'] = {
    label = 'MDT-Tablet', weight = 800, stack = false, close = true,
    description = 'Dienst-Tablet der Polizei',
    client = { export = 'ds_polizei.useTablet' },
},
['polizeifunk'] = {
    label = 'Funkgerät', weight = 400, stack = false, close = true,
    description = 'Digitales Handfunkgerät (BOS)',
    client = { export = 'ds_polizei.useRadio' },
},
['pol_dokument'] = {
    label = 'Dokument', weight = 10, stack = false, close = true,
    description = 'Amtliches Schreiben der Polizei',
    client = { export = 'ds_polizei.useDocument' },
},
['beweistuete'] = {
    label = 'Beweistüte (leer)', weight = 20, stack = true, close = true,
    description = 'Zum Sichern von Spuren',
},
['beweistuete_voll'] = {
    label = 'Beweistüte', weight = 50, stack = false, close = true,
    description = 'Gesichertes Asservat',
},
-- ab Version 4.1
['fingerabdruckset'] = {
    label = 'Daktyloskopie-Koffer', weight = 900, stack = false, close = true,
    description = 'Rußpulver, Pinsel und Folien zum Sichern von Fingerabdrücken',
    client = { export = 'ds_polizei.useFingerprintKit' },
},
['fingerabdruckscanner'] = {
    label = 'Fingerabdruckscanner', weight = 300, stack = false, close = true,
    description = 'Mobiler AFIS-Scanner',
    client = { export = 'ds_polizei.useFingerprintScanner' },
},
['schmauchtest'] = {
    label = 'Schmauchspuren-Set', weight = 50, stack = true, close = true,
    description = 'Klebestempel für einen Abrieb von den Händen',
    client = { export = 'ds_polizei.useGsrKit' },
},
['mobiler_blitzer'] = {
    label = 'Mobiler Blitzer', weight = 6000, stack = false, close = true,
    description = 'Radarmessgerät mit Stativ',
    client = { export = 'ds_polizei.useMobileRadar' },
},
['laserpistole'] = {
    label = 'Laserpistole', weight = 700, stack = false, close = true,
    description = 'Lidar-Geschwindigkeitsmesser',
    client = { export = 'ds_polizei.useLidar' },
},
-- ab Version 4.4
['gps_sender'] = {
    label = 'GPS-Sender', weight = 150, stack = true, close = true,
    description = 'Ortungssender für Fahrzeuge',
    client = { export = 'ds_polizei.useGpsSender' },
},
```

Bilder (optional) als `<itemname>.png` nach `ox_inventory/web/images/`. Die Item-Namen lassen sich in `Config.Items` ändern.

| Item | So kommt es ins Spiel |
|---|---|
| `beweistuete_voll` | entsteht automatisch beim Sichern einer Spur |
| `pol_dokument` | entsteht beim Drucken im MDT |
| `gps_sender` | entsteht beim Ausbauen aus einem Fahrzeug (`/gpsausbauen`); zum Wiedereinbauen benutzen |
| alle anderen | Polizei-Shop **oder direkt an der Waffenkammer** über `Config.Armory.equipment`, z. B. `{ name = 'mdt_tablet', label = 'MDT-Tablet', count = 1 }` |
| Waffen, Munition, Taschenlampe | normale ox_inventory-Items (`WEAPON_COMBATPISTOL`, `ammo-9`, `WEAPON_FLASHLIGHT` …), Ausgabe an der Waffenkammer |

## Was du anpassen musst

- **Koordinaten** in der `config.lua` (Stempeluhr, Leitstellen-PC, Labor, Asservatenkammer) sind Beispielwerte für Mission Row.
  Ingame hinstellen und als Admin `/pol_coords` eingeben – die Position landet in der Zwischenablage.
- **ESX-Gehalt:** Wenn das Gehalt über die Stempeluhr laufen soll (`Config.Duty.paySalary = true`), setze das normale Job-Gehalt der Polizei in der Datenbank (`job_grades.salary`) auf 0, sonst wird doppelt bezahlt.
- **Rufnamen:** jeder Beamte stellt seinen im MDT unter Einstellungen ein (z. B. „ADAM-12“).
- **Ränge** für Löschen, Leitstellen-Rechte und Dienstzeit-Übersicht unter `Config.Permissions`.
- **Waffenkammer und Dienstgarage** stehen in der Mission Row. Andere Wache? Koordinaten in `Config.Armory.locations` und `Config.Garage.locations` ändern bzw. Garagen ingame mit `/pdgarage` anlegen.
- Nutzt ihr noch die Waffenkammer/Garage aus `esx_policejob`, diese abschalten – sonst gibt es beides doppelt.

## Waffenkammer & Dienstgarage

**Waffenkammer** (`Config.Armory`) – Marker an der Wache, **E** öffnet das Menü (nur im Dienst):
- Jede Dienstwaffe bekommt eine eigene Seriennummer, z. B. `PD-26-00042`, und ist auf den Beamten eingetragen („Dienstwaffe PD – ausgegeben an A-12 Max Muster“).
- Rückgabe einzeln oder alle; fehlt eine Waffe, wird sie als **verloren** gemeldet. Taucht sie später bei jemandem auf, warnt das Waffenregister.
- Ausrüstung ohne Seriennummer (Munition, Schlagstock, Taschenlampe, eigene Items) wird bis zur Sollmenge aufgefüllt.
- MDT-Programm **Waffenkammer**: Ausgabebuch mit Suche. Umbuchen ab Rang `manageArmory`.

**Dienstgarage** (`Config.Garage`) – Marker + **E** zum Ausparken, mit dem Fahrzeug zurück an die Garage + **E** zum Einparken:
- **`/pdgarage`** (ESX-Gruppen `admin`/`superadmin`) öffnet die Einstellungen: Fahrzeuge mit **Spawnname**, Anzeigename, Mindestrang, Livery, Extras und Garage; Garagen und Ausparkplätze dort anlegen, wo man steht; ausgeparkte Fahrzeuge einziehen. Alles landet in der Datenbank, kein Neustart nötig.
- Kennzeichen automatisch (`PD 123`), voller Tank, Schlüssel über ds_schluessel (falls installiert).
- MDT-Programm **Fuhrpark** zeigt, wer welches Fahrzeug seit wann hat. Die **Fahrzeugabfrage** erkennt Dienstfahrzeuge.

## Fahrzeugortung, Spinde & Funk

**Fahrzeugortung** (`Config.GPS`) – jedes Fahrzeug aus `owned_vehicles` hat ab Werk einen GPS-Sender:
- MDT → **Fahrzeugabfrage** → **„Fahrzeug orten“**: blinkender Punkt auf der Karte, Wegpunkt, 2 Minuten Verfolgung (alle 5 s), Straße und Tempo im MDT. Jede Ortung wird protokolliert.
- Kein Signal, wenn das Fahrzeug abgestellt ist oder der Sender ausgebaut wurde.
- **`/gpsausbauen`** am Fahrzeug baut den Sender aus (optional nur mit Werkzeug, `removeTool`). Mit dem Item **`gps_sender`** wird er wieder eingebaut. `/gpsende` blendet die Ortung aus.
- Recht: `Config.Permissions.vehicleTrack`.

**Spinde** (`Config.Lockers`) – jeder Beamte hat sein eigenes ox_inventory-Lager (pro Charakter). Marker + **E** in der Wache.

**Funk** (`Config.Voice`) – `system = 'auto'` erkennt SaltyChat, YaCA oder pma-voice. Polizeikanäle bleiben geschützt:
pma-voice per Kanalprüfung, YaCA über gesicherte Frequenzen (Freigabe beim Einstempeln), SaltyChat entzieht die Kanäle beim Ausstempeln.
Mit `channelFormat` lassen sich Kanalnamen/Frequenzen an euer System anpassen.

**Bodycam** – schaltet der Beamte selbst ein: **F11** oder Knopf in der MDT-Taskleiste. Automatisch beim Einstempeln nur mit `Config.Bodycam.autoOnDuty = true`.

**Leitstellen-PC** – öffnet in Tablet-Größe; bildschirmfüllend mit `Config.Dispatch.consoleFullscreen = true`.

## Kartenbild für die Live-Map

Die Live-Map lädt die Karte als **Kacheln** wie Google Maps: Es wird nur der sichtbare Ausschnitt in der passenden
Auflösung geladen. Das spart Speicher und bleibt beim Reinzoomen so scharf, wie das Ausgangsbild es hergibt.

Ein GTA-Kartenbild ist nicht dabei (Rockstar-Material). **Wie scharf es wird, hängt nur von deinem Bild ab:**

1. Ein großes GTA-V-Kartenbild besorgen (Satellit oder Atlas, **8192 × 8192 px**, die verbreitete quadratische GTA-V-Kachelkarte –
   dann passen die voreingestellten `bounds` ohne Kalibrieren).
2. `tools/karte_kacheln.html` im Browser öffnen (Doppelklick), Bild auswählen, „Kacheln erstellen“.
3. Aus der heruntergeladenen `map_kacheln.zip` den Ordner `map` nach `html/img/` kopieren (alten `map`-Ordner ersetzen).
4. Ressource neu starten. Bei einem anderen Kartenausschnitt einmal mit dem Lineal-Knopf kalibrieren.

Ohne `html/img/map/` (oder mit `tiles = false` in `Config.LiveMap`) nutzt die Live-Map wie früher das einzelne Bild
`html/img/map.jpg`. Reinzoomen ist auf die Auflösung der Karte begrenzt, damit man nicht in Pixelmatsch landet.

Ohne jedes Kartenbild zeigt die Live-Map ein Raster – Positionen funktionieren trotzdem.

## Für andere Scripte

```lua
-- Einsatz anlegen (serverseitig), z. B. bei einem Ladenüberfall
exports.ds_polizei:CreateCall({
    title = 'Ladenüberfall', description = 'Stiller Alarm 24/7 Innocence Blvd',
    coords = vector3(25.7, -1347.3, 29.5), street = 'Innocence Blvd', priority = 1,
})

exports.ds_polizei:GetOnDutyCount()   -- Anzahl Beamte im Dienst
exports.ds_polizei:IsOnDuty(source)   -- true/false

-- Spur in die Welt legen (ab 4.1.1) – Beamte finden sie mit der Taschenlampe, Auswertung im Labor
exports.ds_polizei:AddEvidence('blood', vector3(25.7, -1347.3, 29.5), 'Innocence Blvd', { dna = 'NPC-1234', name = 'Max Muster', dob = '01.02.1990' })
```

Clientseitig: `exports.ds_polizei:OpenMDT()`, `exports.ds_polizei:IsOnDuty()`.

LoveRP Emergency Dispatch kann parallel weiterlaufen. Wenn ihr komplett umstellt, einfach die Notruf-Scripte auf
`exports.ds_polizei:CreateCall` umbiegen.

## FMS-Status

| Taste | Bedeutung |
|---|---|
| 0 | Notruf / dringender Sprechwunsch (löst Einsatz „NOTRUF BEAMTER“ aus) |
| 1 | Einsatzbereit über Funk |
| 2 | Einsatzbereit auf Wache |
| 3 | Einsatz übernommen |
| 4 | Am Einsatzort |
| 5 | Sprechwunsch (Leitstelle gibt mit **J** frei) |
| 6 | Nicht einsatzbereit |
| 7 | Gefangenentransport |
| 8 | Am Zielort / Gewahrsam |
| 9 | Fremdanmeldung / Unterstützung |

Texte und Farben stehen in `Config.FMS`.

## Performance

- Im Leerlauf (zu Fuß, unbewaffnet) läuft **kein Code pro Frame** – alle Hintergrundprüfungen schlafen 0,4–4 Sekunden.
- Pro Frame wird nur gearbeitet, wenn es einen Anlass gibt: Waffe in der Hand (Hülsen), Marker in der Nähe (ox_lib-Points, ca. 8 m), Taschenlampe auf Spuren, Lidar, Blitzer aufstellen.
- Live-Map-Positionen alle 2 s nur an Beamte im Dienst, Kartenkacheln nur für den sichtbaren Ausschnitt, Bodycam-Upload gedrosselt.
- Rechte, Positionen und Messwerte werden auf dem Server geprüft.
- Fahrzeugortung sucht nur auf Knopfdruck (und beim Verfolgen alle 5 s für ein Fahrzeug), Labor-Aufräumen alle 2 Minuten.
- Nicht genutzte Module (Blitzer, Lacksplitter, K9, Bodycam, GPS, Spinde …) lassen sich in der Config abschalten. Eigene Werte im Spiel mit `resmon 1` messen.

## Hinweise

- Der Abgleich funktioniert nur für Hülsen, die nach dem Update auf diese Version gesichert wurden (ältere Asservate haben noch keinen Waffen-Fingerabdruck).
- Bodycam-Aufnahmen landen im Ordner `bodycam/` der Resource und werden nach `Config.Bodycam.keepDays` Tagen gelöscht.
- Das Gewahrsamsbuch dokumentiert nur – für das Einsperren bleibt bis zum eigenen Jail-System (siehe unten) euer Jail-Script zuständig.

## Geplant

| Version | Funktion |
|---|---|
| **4.9.0** | Eigenes **Jail-System**: Tatverdächtige über das MDT oder an einem Ped in der Wache in die Zellen bringen. |
| **5.1** (voraussichtlich) | **Notruf über das Handy** statt `/110` – auf jeden Fall mit SkyPhone, direkt an das LSPD und an eine deutsche Polizeibehörde. |
| **5.1** (voraussichtlich) | **Pulsgerät**: Item, das der Beamte mitnimmt und benutzt – die Leitstelle sieht, ob es ihm gut geht. |
| später | Weitere Sprachen: **Englisch** und **Polnisch**. |

Planungsstand 28.11.2026, Änderungen vorbehalten.

## Lizenz

ds_polizei steht unter der **GNU General Public License v3.0** – siehe [`LICENSE`](LICENSE).

Du darfst das Script kostenlos nutzen, anpassen und weitergeben. Wer eine veränderte Version weitergibt, muss sie ebenfalls
unter der GPL-3.0 und mit Quellcode veröffentlichen. Ein verschlüsselter Weiterverkauf (z. B. per Escrow) ist damit nicht erlaubt.

Mitgelieferte Fremdbestandteile behalten ihre eigenen Lizenzen: three.js (MIT, `html/vendor/three/LICENSE`),
Font Awesome Free (`html/vendor/fontawesome/LICENSE.txt`), Schriften Barlow / Barlow Condensed (SIL Open Font License,
`html/vendor/fonts/OFL-*.txt`).

---

Erstellt von **DiamondShadow** – hauptsächlich mit Hilfe einer KI.
