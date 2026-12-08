# ds_polizei

**Komplettes Polizei-System für FiveM (ESX Legacy)** – Desktop-MDT im Tablet, Leitstelle mit FMS-Status, Handfunkgerät,
Spurensicherung mit Kriminaltechnischem Labor, Ermittlungen, Verkehrsüberwachung, Waffenkammer mit Seriennummern,
eine ingame einstellbare Dienstgarage, Fahrzeugortung per GPS-Sender, persönliche Spinde, Justizvollzug mit Ausbruch, Wachen-TV, Interaktion mit [ALT] (Handschellen, Durchsuchen, Strafzettel …), Notruf per Sky Phone und ein Pulsmessgerät mit Vitalmonitor.

**English · Deutsch · Polski** – every officer picks their own language in the MDT (default: English).

![Version](https://img.shields.io/badge/Version-5.1.0-2f7bff) ![ESX Legacy](https://img.shields.io/badge/Framework-ESX%20Legacy-1f2a3a) ![ox](https://img.shields.io/badge/ox__lib%20%7C%20ox__inventory%20%7C%20oxmysql-required-1f2a3a) ![Lizenz](https://img.shields.io/badge/Lizenz-GPL--3.0-1f9d61) ![Sprache](https://img.shields.io/badge/Sprache-English%20%7C%20Deutsch%20%7C%20Polski-555)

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
- [Neu in Version 5.1](#neu-in-version-51--sprachen-sky-phone-notruf-pulsmessgerät-neue-symbole)
- [Interaktion mit [ALT]](#interaktion-mit-alt-ab-470)
- [Justizvollzug / Jail](#justizvollzug--jail-ab-450)
- [Wachen-TV](#wachen-tv-ab-450)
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
| **Programme** | Leitstelle, Live-Map, Bodycam, Dienst-Chat, Personenauskunft, Fahrzeugabfrage, Waffenregister, Akten & Berichte, Haftbefehle & Fahndung, Bußgeldkatalog, Verkehrsüberwachung, Gewahrsamsbuch, Justizvollzug, Asservate & Labor, Ermittlungen, Waffenkammer, Fuhrpark, Personalverwaltung, Dienstzeiten, Schwarzes Brett, Statistik, Dateiablage, Notizblock, Einstellungen. |
| **Leitstelle** | Einsätze mit Prio 1–3, Einheiten mit FMS-Status, Alarmieren, Übernehmen, Lagemeldungen, Navigation, Sprechaufforderung **J** bei Status 5, Textnachricht aufs Funkgerät. |
| **Notruf 110** | Jeder Spieler: `/110 Text` (ohne Text öffnet sich ein Eingabefeld). Landet sofort in der Leitstelle. |
| **Schüsse gemeldet** | Schießt ein Zivilist, ruft mit 60 % Chance ein „Anwohner“ an (pro Gebiet mit Abklingzeit). |
| **Spurensicherung** | Jeder Schuss wirft eine Hülse aus, Verletzungen hinterlassen Blut. Mit **Taschenlampe ausrüsten + zielen** leuchten Spuren im Lichtkegel auf, **E** sichert sie in eine leere Beweistüte. |
| **Labor** | Gefüllte Beweistüten im Labor abgeben. Nach der Auswertung (Hülse 5 Min., Blut 8 Min.) steht das Gutachten im MDT: Kaliber, Waffentyp, **Seriennummer und registrierter Besitzer** (aus ox_inventory) bzw. DNA-Treffer. Danach kann die Tüte abgeholt werden. |
| **Asservatenkammer** | ox_inventory-Lager in der Wache. |
| **Wachen-TV** | Ab 4.5.0: Fernseher in der Wache mit Lagebild (Einsätze, Einheiten, FMS), Fahndung, Dienstanweisungen, Justizvollzug und Wetter vom Server. Aufstellen mit `/pdtv`. |
| **Justizvollzug (Jail)** | Ab 4.5.0: Haft im Bolingbroke Penitentiary. Einliefern über das MDT, am Ped oder mit `/jail`, Effekten einziehen und zurückgeben, Haftkleidung, Haftanzeige, Arbeit verkürzt die Haft, Haftbescheid und Entlassungsschein. Ab 4.6: Gefängnis-Zone, schwerer Ausbruch, Fluchtalarm mit Haftbefehl und 60 Sek. GPS-Fußfessel. |
| **Sprachen** | Ab 5.1.0: English (Standard), Deutsch, Polski. Jeder Beamte wählt seine Sprache im MDT; Übersetzungen in `locales/*.json`. |
| **Sky-Phone-Notruf** | Ab 5.1.0: Anruf bei der Polizei-Nummer in Sky Phone → Einsatz mit ungefährem Bereich (kein Live-Tracking), Beamte im Dienst automatisch erreichbar, Leitstellen-PC klingelt zuerst. |
| **Pulsmessgerät** | Ab 5.1.0: Item `pulsoximeter` oder [ALT] → „Puls messen“. Vitalmonitor mit EKG, SpO₂, Blutdruck; erkennt Anstrengung, Schock, Bewusstlosigkeit, Tod. Nervöse Reaktion per [G] für Vernehmungen. |
| **Interaktion mit [ALT]** | Ab 4.7.0: [ALT] halten, auf Person oder Fahrzeug schauen, Linksklick (oder ox_target). Handschellen, Führen, Tragen, ins Fahrzeug setzen, Durchsuchen, Bußgeld, Fingerabdruck, Schmauchspuren; am Fahrzeug Abfrage, Strafzettel an den Halter, öffnen, Kofferraum. Hände hoch mit **X**. |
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
| ![Notruf per Sky Phone](docs/screenshots/leitstelle_telefon.jpg) **Notruf per Sky Phone** – Einsatz mit ungefährem Bereich (English) | ![Pulsmessgerät](docs/screenshots/pulsmessgeraet.jpg) **Pulsmessgerät** – Vitalmonitor mit EKG |
| ![Sprachen](docs/screenshots/sprachen.jpg) **Sprachen** – English, Deutsch, Polski pro Beamtem | |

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

## Neu in Version 5.1 – Sprachen, Sky-Phone-Notruf, Pulsmessgerät, neue Symbole

### Sprachen: English · Deutsch · Polski
- **Standard ist English** (`Config.Locale = 'en'`), umstellbar auf `'de'` oder `'pl'`.
- **Jeder Beamte wählt seine eigene Sprache** im MDT unter *Einstellungen → Sprache · Language · Język* (wird pro Spieler gespeichert). Abschalten mit `Config.AllowPlayerLocale = false`.
- Übersetzt wird alles, was der Spieler sieht: MDT, Leitstelle, Funkgerät, Labor, Ausdrucke, Wachen-TV, Benachrichtigungen, Menüs ([ALT], ox_lib-Dialoge, Fortschrittsbalken), Blip-Namen, Chat-Hilfen und Tastenbelegungen.
- Die Übersetzungen liegen in `locales/en.json` und `locales/pl.json`. **Schlüssel = deutscher Text**, Wert = Übersetzung, `{0} {1}` sind Platzhalter. Einfach Werte ändern – fehlt ein Eintrag, erscheint der deutsche Text.
- Zahlen, Geld und Datum folgen der Sprache (English: `$1,250`, `12/08/2026`).

### Sky Phone: Notruf per Handy (911)
- Ruft jemand in **Sky Phone** die Polizei-Nummer an (Firma `police`, Nummer z. B. `911`), entsteht sofort ein **Einsatz „Notruf 911 (Telefon)“** in der Leitstelle – mit Nummer (oder „Unterdrückte Nummer“), Straße und einem **ungefähren Bereich** (Kreis ca. 150 m, Stand beim Anruf, **kein Live-Tracking**). Auf der Live-Map und als Blip erscheint der Kreis.
- **Einstempeln = für Notrufe erreichbar**, Ausstempeln = nicht mehr. Wer am **Leitstellen-PC** sitzt, klingelt zuerst (Disponent).
- Nimmt ein Beamter ab, wird er dem Einsatz automatisch zugewiesen; Annahme, Dauer und verpasste Anrufe stehen im Einsatzprotokoll. Nicht angenommene Notrufe werden auf **Prio 1** hochgestuft.
- Wer beim Einstempeln kein Handy oder keine registrierte SIM hat, bekommt einen Hinweis und wird jede Minute erneut angemeldet.
- Einstellungen: `Config.SkyPhone`. In Sky Phone muss die Firma `police` (Job `police`) mit `ServiceLine.Number = "911"` und `CanCall = true` existieren (Standard in Sky Phone).

### Pulsmessgerät (Item `pulsoximeter`)
- Item benutzen oder **[ALT] → „Puls messen“** an einer Person: Nach dem Anlegen öffnet sich ein **Vitalmonitor** mit laufendem **EKG**, Pulswelle, **Puls, SpO₂, Blutdruck, Atmung und Temperatur**, Rhythmus und Bewusstsein – mit Piepton pro Herzschlag und Alarm.
- Erkennt **körperliche Anstrengung** (gerade gerannt), **Verletzungen/Blutverlust** (Schock-Hinweis), **Bewusstlosigkeit** und **Tod** (Nulllinie).
- **Vernehmung:** Die gemessene Person kann mit **[G]** nervös reagieren – der Puls steigt sichtbar und beruhigt sich wieder. Handschellen und kürzliches Schießen erhöhen den Puls ebenfalls. Der Monitor zeigt dann „Puls ohne körperliche Ursache erhöht – Person wirkt angespannt oder nervös“.
- **[E]** vermerkt die Messung in der Personenakte (Werte kommen vom Server), **[⌫]** nimmt das Gerät ab. Der Rettungsdienst (`extraJobs`) darf das Gerät ebenfalls benutzen.
- Einstellungen: `Config.Pulse`.

```lua
['pulsoximeter'] = {
    label = 'Pulsoximeter', weight = 150, stack = false, close = true,
    description = 'Misst Puls, Sauerstoff und Blutdruck',
    client = { export = 'ds_polizei.usePulse' },
},
```

### Neue Programm-Symbole
- Alle 24 Programme haben **eigene, gezeichnete Symbole** im gleichen Stil: leuchtende Kacheln mit Tiefe, Glanz und Lichtschweif beim Überfahren – auf dem Desktop, im Dock, im Startmenü und in der Fensterleiste. Das Desktop-Design bleibt wie es ist.

## Interaktion mit [ALT] (ab 4.7.0)
Im Dienst **[ALT] halten**, auf eine Person oder ein Fahrzeug schauen (rot umrandet) und **Linksklick** → Menü. Läuft **ox_target**, hängen sich die Optionen dort ein (gleiches Auge, gleiche Taste).

| Person | Fahrzeug |
|---|---|
| Handschellen anlegen / abnehmen | Fahrzeugabfrage (Halter, gestohlen, Fahndung, Haftbefehle des Halters) |
| Führen / Loslassen (gefesselt oder bewusstlos) | Strafzettel an den Halter (z. B. Falschparken) – Bußgeldbescheid landet beim Halter |
| Tragen / Absetzen | Fahrzeug öffnen (verschlossen) |
| Ins Fahrzeug setzen / Aus dem Fahrzeug holen | Kofferraum durchsuchen (ox_inventory) |
| Durchsuchen (gefesselt, Hände oben oder am Boden) | Geführte Person hineinsetzen |
| Bußgeld vor Ort (Bußgeldbescheid ins Inventar) | Insassen herausholen |
| Fingerabdruck nehmen (Scanner), Schmauchspurentest (Set) | |

- Gefesselte Personen: kein Sprinten, Springen, Schießen, keine Waffen, kein Inventar, nicht selbst aus dem Fahrzeug.
- **Hände hoch** für alle Spieler mit **[X]** (abschaltbar) – dann darf die Polizei auch ohne Handschellen durchsuchen.
- Bußgelder laufen über das normale Bußgeldsystem (Tatbestände und Beträge aus `Config.Fines`, Recht `trafficFines`).
- Einstellungen in `Config.Interaction` (Taste, Abstände, Zeiten, optionales Handschellen-Item `cuffItem`).
- Exporte: Server `exports.ds_polizei:IsCuffed(src)`, `SetCuffed(src, true/false)`; Client `exports.ds_polizei:IsCuffed()`.
- **Achtung:** Hat ein anderes Script schon Handschellen/Durchsuchen (z. B. Pluto Police Job), nur eins von beiden benutzen – sonst doppelt im Menü. Abschalten: `Config.Interaction.enabled = false`.

## Justizvollzug / Jail (ab 4.5.0)

Eigenes Jail-System im **Bolingbroke Penitentiary**. Einstellungen in `Config.Jail`, Rechte in `Config.Permissions` (`jail`, `jailEdit`, `jailRelease`, `jailOffline`, `jailZone`).

**Einliefern – drei Wege**
1. **MDT → Justizvollzug → „Person einliefern“:** Person suchen, Haftzeit in HE, Grund, optional Akte. Die Person muss **neben dem Beamten** stehen. Ist sie nicht in der Stadt, darf ab Rang `jailOffline` trotzdem eingeliefert werden – sie landet beim nächsten Einloggen in Haft.
2. **Am Ped der Einlieferung** (`Config.Jail.intake`, vorbereitet: Tor von Bolingbroke und Zellentrakt Mission Row): mit der festgenommenen Person zum Ped, **[E]**, Person wählen, Haftzeit und Grund eintragen. Von der Wache aus wird direkt nach Bolingbroke überstellt.
3. **Befehl** `/jail [ID] [HE] [Grund]` (Person in der Nähe; Server-Admins überall), `/unjail [ID]`, für Häftlinge `/haftzeit`.

**Was beim Einliefern passiert**
- Die Person kommt in den Gefängnishof und bekommt **Haftkleidung** (`Config.Jail.outfit`).
- Ihre **Effekten** (das ganze Inventar außer `keepItems`) werden eingezogen und bei der Entlassung vollständig zurückgegeben.
- Sie bekommt einen **Haftbescheid** als Dokument, aktive Haftbefehle werden als vollstreckt geschlossen, der Dienst-Chat meldet die Einlieferung.
- Oben im Bild läuft die **Haftanzeige** mit Restzeit.

**In Haft**
- 1 HE = `unitSeconds` Sekunden (Standard 60). Die Zeit läuft nur, solange die Person in der Stadt ist (`offlineCounts = false`). Beim Einloggen geht es automatisch zurück in die Zelle.
- **Arbeit im Hof:** gelbe Markierungen (Hof fegen, Unkraut jäten, Müll einsammeln, Wände schrubben) – jede Aufgabe verkürzt die Haft um 45 Sekunden.
- **Flucht und Ausbruch:** siehe „Ausbruch und Gefängnis-Zone“ weiter unten (ab 4.6.0).
- Wer im Gefängnis stirbt und im Krankenhaus aufwacht, wird ohne Strafe zurückgebracht.

**Entlassung:** automatisch, wenn die Zeit abgelaufen ist – Teleport vor das Tor, eigene Kleidung, Effekten zurück, **Entlassungsschein** als Dokument. Vorzeitig: MDT (ab Rang `jailRelease`) oder `/unjail`. Ist die Person offline, passiert alles beim nächsten Einloggen.

**MDT-Programm Justizvollzug:** alle Insassen mit Restzeit (live), Status (in der Stadt / Zeit ruht / wartet auf Einlieferung), Grund, Akte, Arbeit, Fluchtversuche; Haftzeit ändern (ab `jailEdit`), entlassen; **Haftbuch** mit allen abgeschlossenen Haftstrafen.

**Ausbruch und Gefängnis-Zone (ab 4.6.0)**
- **Zone abstecken:** `/jailzone` (Recht `jailZone` oder Server-Admin) → am Zaun entlanggehen, **[E]** Ecke setzen, **[Backspace]** letzte löschen, **[Enter]** speichern, **[X]** abbrechen. Die Zone wird als gelbe Linie gezeigt, die alte grau. `/jailzone reset` löscht sie, dann gilt wieder der Kreis aus `prison.center`/`prison.radius`.
- **Ausbruch (bewusst schwer):** Zuerst braucht der Häftling Werkzeug (Item `feile`). Er findet es nur mit Glück: 3 % pro erledigter Arbeit, 5 % beim Durchsuchen unauffälliger Stellen (Mülltonne, Werkzeugkiste, Matratze – ohne Markierung, jede Stelle nur alle 15 Min.). Mit Werkzeug gibt es an versteckten **Schwachstellen** (Zaun am Sportplatz, Lüftungsschacht, Abwasserkanal) ein **[E]**. Dann: 5 Geschicklichkeitstests (1× mittel, 4× schwer) und 30–45 Sekunden Fortschritt ohne Bewegung.
- **Bedingungen:** mindestens 2 Polizisten im Dienst, mindestens 5 Minuten seit Einlieferung/Einloggen, 15 Minuten Pause zwischen zwei Versuchen. Mit 25 % Wahrscheinlichkeit hören die Wachen schon beim Versuch etwas (Meldung ohne Namen an die Polizei).
- **Fehlschlag:** +5 HE, das Werkzeug bricht mit 50 %, mit 60 % wird der Versuch mit Namen an die Polizei gemeldet.
- **Gelungen:** Der Häftling landet direkt hinter der Mauer (12 m hinter der Zonengrenze, oder fester Ausgang mit `exit`) – damit ist er draußen und die Flucht läuft.
- **Jedes Verlassen der Zone ist eine Flucht** – es gibt keinen Zurück-Teleport mehr (nur wer in Haft stirbt und im Krankenhaus aufwacht, wird zurückgebracht). Wer es über den Zaun schafft, ist also auch ohne Werkzeug draußen; der Ausbruch ist der Weg durch die Mauer.
- **GPS-Fußfessel:** Nach der Flucht sendet die Fußfessel **60 Sekunden** lang die Position des Geflohenen live an alle Beamten im Dienst (Blip, alle 3 Sekunden aktualisiert). Danach bleibt die letzte Position 3 Minuten grau auf der Karte. Einstellbar unter `escape.gps`.
- **Bei der Flucht außerdem:** Einsatz **Prio 1 „Gefängnisausbruch“** mit Straßenname als Fluchtort, **Meldung + Ton + blinkender Blip** (3 Minuten) für alle Beamten im Dienst, automatischer **Haftbefehl** mit der Resthaft, und am **Wachen-TV** ein roter Vollbild-Alarm (Foto, Name, „flüchtig seit“, zuletzt gesehen, Resthaft) für 15 Minuten oder bis die Person wieder eingeliefert ist. Im Haftbuch steht „GEFLOHEN“, nach der Festnahme „geflohen – wieder gefasst“.
- Wer das alte Verhalten will (ohne Ausbruch zurück in den Hof + 10 HE): `escape.mode = 'teleport'`.
- Einstellungen in `Config.Jail.escape` und `Config.Jail.breakout`. Schwachstellen und Suchstellen sind fürs normale Bolingbroke gesetzt (`BITTE PRÜFEN`).

**Item für den Ausbruch** in `ox_inventory/data/items.lua`:
```lua
['feile'] = { label = 'Feile', weight = 150, stack = true, close = true, description = 'Klein, aber scharf. Besser nicht erwischen lassen.' },
```
Ohne das Item zählt das Script das Werkzeug intern mit. Beim Entlassen wird es abgenommen.

**Koordinaten bitte prüfen** (`BITTE PRÜFEN` in der config.lua): Hof-Plätze, Entlassungsort, Ped-Standorte und Arbeitsstellen sind für das normale Bolingbroke gesetzt. Mit einem Gefängnis-MLO müsst ihr sie anpassen.

**Für andere Scripte (z. B. ds_doj – Urteil mit Haft):**
```lua
exports.ds_polizei:JailPlayer(source_oder_identifier, he, 'Grund', 'Superior Court')  -- offline: beim nächsten Einloggen
exports.ds_polizei:UnjailPlayer(source_oder_identifier, 'Wer')
exports.ds_polizei:IsJailed(source)      -- true/false (auch clientseitig: exports.ds_polizei:IsJailed())
exports.ds_polizei:GetJailTime(source)   -- Restzeit in Sekunden
```
Das Gewahrsamsbuch (kurzer Gewahrsam in den Zellen der Wache) bleibt wie bisher ein reines Zellenbuch.

## Wachen-TV (ab 4.5.0)

Ein Fernseher in der Wache zeigt das **Lagebild** im Wechsel:
- **Lagebild Leitstelle:** offene Einsätze nach Priorität (Prio 1 blinkt rot), Einheiten im Dienst mit FMS-Status, Zähler (offen, Prio 1, im Dienst, einsatzbereit)
- **Fahndung:** aktive Haftbefehle (mit Foto aus der Personenakte) und Fahrzeug-/Personenfahndungen
- **Dienstanweisungen** vom Schwarzen Brett
- **Justizvollzug:** Insassen mit laufender Restzeit
- **Wetter vom Server:** Temperatur, Wind, Aussichten und ein Hinweis für die Streife (auch oben neben der Uhr und im Laufband). Funktioniert mit jedem Weather-Sync-Script; die Temperatur wird aus Wetter und Tageszeit geschätzt (`Config.TV.weather.unit = 'F'` für Fahrenheit).
- Ein Beamter mit **Status 0 (Notruf)** erscheint als rot blinkendes Band über allem.
- **Katastrophen-Alarm (ds_naturgewalten):** Wird eine Katastrophe ausgelöst, zeigt der Wachen-TV sofort einen Alarm-Bildschirm über dem Lagebild – Art, Stufe, Ort, Countdown bis zum Eintreffen bzw. Restdauer, Warntext, Verhaltenshinweise und `Config.TV.alarmNote` („Alle Einheiten: Einsatzbereitschaft herstellen …“). Reine Hinweise (Manöver, Sonnenfinsternis) nur als blaues Band, stille Lagen gar nicht. Temperatur und Wind kommen dann ebenfalls aus ds_naturgewalten. Abschalten: `Config.TV.disasters = false`.

**Aufstellen:** `/pdtv` (ab Rang `Config.Permissions.manageTV` oder Server-Admins) → Modell wählen → **Pfeiltasten** drehen/Höhe, **Mausrad** Abstand, **Shift** schneller, **Enter** aufstellen. Entfernen: `/pdtv entfernen`. Feste Fernseher oder einen Fernseher, der schon im MLO hängt: `Config.TV.screens` (`existing = true`).
Das Bild wird nur gezeichnet, wenn jemand in der Nähe ist (`Config.TV.distance`), die Daten bekommt nur, wer vor einem Wachen-TV steht. **Nicht im Besucherbereich aufstellen** – dort sieht jeder das Lagebild. Seiten abschalten: `Config.TV.pages`.


**Lesbarkeit (ab 4.6.2):** Großschrift für den Seiteninhalt (`Config.TV.textScale`, Standard 1.35 – volle Seiten werden automatisch bis Normalgröße zurückgenommen). Und die **Nahansicht**: bis 4 m vor dem Fernseher **[E] Bildschirm ansehen** → Vollbild in deiner Bildschirmauflösung, gestochen scharf. **[←]/[→]** blättern, **[E]/[Backspace]/[ESC]** schließen (`Config.TV.closeView`).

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
- Das Gewahrsamsbuch dokumentiert nur den Gewahrsam in der Wache. Für Haftstrafen gibt es ab 4.5.0 den eingebauten Justizvollzug.

## Geplant

| Version | Funktion |
|---|---|
| **5.1** (voraussichtlich) | **Notruf über das Handy** statt `/110` – auf jeden Fall mit SkyPhone, direkt an das LSPD und an eine deutsche Polizeibehörde. |
| **5.1** (voraussichtlich) | **Pulsgerät**: Item, das der Beamte mitnimmt und benutzt – die Leitstelle sieht, ob es ihm gut geht. |
| später | Weitere Sprachen: **Englisch** und **Polnisch**. |

Das Jail-System ist früher als geplant mit 4.5.0 gekommen. Planungsstand 07.12.2026, Änderungen vorbehalten.

## Lizenz

ds_polizei steht unter der **GNU General Public License v3.0** – siehe [`LICENSE`](LICENSE).

Du darfst das Script kostenlos nutzen, anpassen und weitergeben. Wer eine veränderte Version weitergibt, muss sie ebenfalls
unter der GPL-3.0 und mit Quellcode veröffentlichen. Ein verschlüsselter Weiterverkauf (z. B. per Escrow) ist damit nicht erlaubt.

Mitgelieferte Fremdbestandteile behalten ihre eigenen Lizenzen: three.js (MIT, `html/vendor/three/LICENSE`),
Font Awesome Free (`html/vendor/fontawesome/LICENSE.txt`), Schriften Barlow / Barlow Condensed (SIL Open Font License,
`html/vendor/fonts/OFL-*.txt`).

---

Erstellt von **DiamondShadow** – hauptsächlich mit Hilfe einer KI.
