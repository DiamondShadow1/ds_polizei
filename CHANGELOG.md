# Changelog

Alle Änderungen an ds_polizei. Die neueste Version steht oben.

## [5.4.0] – Streifen-Paket: 10 neue Funktionen (19.12.2026)
Alle Einstellungen in der neuen `config_streife.lua`, jede Funktion einzeln abschaltbar (`enabled = false`). Neues MDT-Programm **Streifendienst** (Verwahrung, Punkte, Fahndungsplakate, Akademie). Neue Items: `alkoholtester`, `drogentest`, `nagelband`.
- **Atemalkohol- und Drogenschnelltest** ([ALT] an der Person): Zustimmung oder Verweigerung, Werte aus dem Labor von `ds_krankenhaus`, Vermerk in der Personenakte.
- **Nagelband**: auslegen und einsammeln, platzt nur die Reifen, die das Band berühren.
- **Absperrungen** (`/absperren`): Pylonen, Baken, Barrieren, Blinklicht, Scheinwerfer, Schild – mit Vorschau und Drehen; KI-Verkehr fährt im Umkreis langsam.
- **Punkte-System**: Bußgelder geben automatisch Punkte (Regeln + Geschwindigkeit), ab 8 Punkten Führerschein-Entzug (`user_licenses`), Verfall nach 30 Tagen.
- **Fahrzeuge sicherstellen / Verwahrstelle**: Abholung gegen Gebühr (Staatskasse), Freigabe im MDT.
- **Dashcam**: Live-Ansicht im Fahrzeug von der Frontkamera, Blaulicht startet die Aufnahme mit Markierung.
- **Hubschrauber-Kamera**: Zoom, Nacht-/Wärmebild, Ziel verfolgen, Suchscheinwerfer (für alle sichtbar), Kennzeichen-Abfrage.
- **Fahndungsplakate** an Brettern in der Stadt, automatisch als Artikel in `ds_news` (optional TV-Eilmeldung).
- **Metalldetektor** an Eingängen, Prüfung auf dem Server, Meldung an die Polizei.
- **Polizei-Akademie**: Theorie, Schießstand, Fahrprüfung, Lehrgänge in der Personalverwaltung, Heli-Kamera optional nur mit Lehrgang.
- **Inventar**: alle Aufrufe laufen über `shared/inventar_bridge.lua` (`OXI`). Mit ox_inventory wie bisher; ohne ox_inventory (z. B. HEX Inventory) über die Resource `ds_inventar`.
- `[ALT]`-Menü lässt sich von anderen Teilen erweitern (`IARegister`).

## [5.3.0] – Gesetzbuch im MDT (14.12.2026)
- Neues Programm **Gesetzbuch** mit Suche, Filtern (Bußgeld vor Ort, Staatsstraftaten) und farbigem Strafmaß.
- Eine Quelle für Polizei, DOJ und Stadtverwaltung (`ds_stadtverwaltung/shared/gesetze.lua`, sonst `data/gesetze.lua`), neu einlesen mit `ds_polizei_gesetze`.
- Bußgeldkatalog wird aus dem Gesetz erzeugt (Tatbestände mit Geldstrafe ohne Haft und ohne Staatsstraftat).

## [5.2.0] – Aktenaustausch mit DOJ und Krankenhaus
- Programm **Aktenaustausch** (braucht `ds_akten`): Akten senden, anfordern, Anfragen beantworten, eingegangene Akten übernehmen.

## [5.1.2] – Führen/Tragen mit [X] beenden
- **[X]** lässt eine geführte Person los bzw. setzt eine getragene Person ab (`Config.Interaction.releaseKey`).

## [5.1.1] – Austausch mit dem Rettungsdienst (ds_krankenhaus)
- Rettungsdienst aus der Leitstelle anfordern, verknüpfte Einsätze, „Beamter verletzt“ alarmiert automatisch, gemeinsamer BOS-Funkkanal.

## [5.1.0] – Sprachen, Sky-Phone-Notruf, Pulsmessgerät, neue Symbole (08.12.2026)
- **Sprachen:** English (neuer Standard), Deutsch, Polski. Jeder Beamte wählt seine Sprache im MDT (*Einstellungen*), `Config.Locale`, `Config.AllowPlayerLocale`. Übersetzt werden MDT, Wachen-TV, Benachrichtigungen, ox_lib-Menüs und -Dialoge, Blips, Chat-Hilfen und Tastenbelegungen. Wörterbücher: `locales/en.json`, `locales/pl.json` (Schlüssel = deutscher Text).
- **Sky Phone:** Anrufe bei der Polizei-Firma (z. B. 911) werden zum Einsatz mit ungefährem Bereich (Kreis, kein Live-Tracking). Dienst = Anrufbereitschaft, Leitstellen-PC = Disponent, Annahme weist zu, verpasste Anrufe → Prio 1. `Config.SkyPhone`.
- **Pulsmessgerät** (`pulsoximeter`): Vitalmonitor mit EKG, Pulswelle, Puls, SpO₂, Blutdruck, Atmung, Temperatur; erkennt Anstrengung, Blutverlust, Bewusstlosigkeit, Tod. Nervöse Reaktion der gemessenen Person mit [G], Vermerk in der Personenakte mit [E]. Auch per [ALT]. `Config.Pulse`.
- **Neue Programm-Symbole** auf Desktop, Dock, Startmenü und Fenstern.
- Notruf-Titel nutzt jetzt den eingestellten Befehl (z. B. „Notruf 911“ statt fest „110“).
- `DS.Notify` läuft jetzt über `ds_polizei:notify`, damit Nachrichten in der Sprache des Spielers erscheinen.

## [4.7.0] – Interaktion mit [ALT] (08.12.2026)
- [ALT] halten + Linksklick auf Person oder Fahrzeug (oder ox_target, wenn es läuft).
- Person: Handschellen, Führen, Tragen, ins Fahrzeug setzen / herausholen, Durchsuchen (ox_inventory), Bußgeld vor Ort mit Bußgeldbescheid, Fingerabdruck, Schmauchspuren.
- Fahrzeug: Abfrage, Strafzettel an den Halter (Falschparken), öffnen, Kofferraum durchsuchen, Person hineinsetzen, Insassen herausholen.
- Hände hoch für alle Spieler ([X]).
- Neu: `Config.Interaction`, Exporte `IsCuffed` / `SetCuffed`, `DS.GiveDocument`.

## [4.6.2] – Wachen-TV besser lesbar (07.12.2026)
- Großschrift für den Seiteninhalt (`Config.TV.textScale`, Standard 1.35). Passt eine Seite nicht, wird nur sie automatisch bis Normalgröße zurückgenommen.
- Nahansicht: [E] am Fernseher zeigt den Bildschirm als Vollbild in Bildschirmauflösung; [←]/[→] blättern (`Config.TV.closeView`).

## [4.6.1] – Flucht ohne Zurück-Teleport, GPS-Fußfessel (07.12.2026)
- Kein Zurück-Teleport mehr: Wer die Gefängnis-Zone verlässt, ist geflohen (`escape.mode = 'alarm'` ist Standard). Zurück in den Hof geht es nur nach dem Aufwachen im Krankenhaus.
- **GPS-Fußfessel:** Nach einer Flucht sehen alle Beamten im Dienst die Position des Geflohenen 60 Sekunden lang live auf der Karte, danach die letzte Position (`escape.gps`).
- Nach einem gelungenen Ausbruch landet der Häftling automatisch hinter der Mauer (oder am festen `exit`).

## [4.6.0] – Gefängnisausbruch (07.12.2026)
- **Gefängnis-Zone** im Spiel abstecken mit `/jailzone` (Polygon am Zaun, Recht `jailZone`); ohne Zone gilt der Kreis aus der Config.
- **Ausbruch:** Werkzeug (`feile`) bei der Arbeit oder an versteckten Suchstellen finden (selten), an Schwachstellen mit 5 schweren Geschicklichkeitstests + Fortschritt ausbrechen. Bedingungen: Polizei im Dienst, Mindesthaftzeit, Pause zwischen Versuchen. Fehlschlag kostet Zeit und oft das Werkzeug, Wachen werden aufmerksam.
- **Flucht:** Wer nach dem Ausbruch die Zone verlässt, löst Einsatz Prio 1 mit Fluchtort, Meldung + Blip für alle Beamten im Dienst und einen Haftbefehl aus. Ohne Ausbruch → zurück + Zusatzzeit.
- **Wachen-TV:** Vollbild-Alarm „Gefängnisausbruch“ mit Foto, Fluchtzeit, letztem Ort und Resthaft; Eintrag im Laufband.
- Haftbuch: neuer Status „geflohen – wieder gefasst“.
- Neue Einstellungen: `Config.Jail.breakout`, `escape.mode = 'breakout'`, `escape.blipSeconds`, `Config.TV.escapeMinutes`, Recht `jailZone`. Neue Tabelle `ds_polizei_jailzone` (automatisch).

## [4.5.2] – Fix (07.12.2026)
- Wachen-TV: Fehler `scheduler.lua:67: attempt to call a nil value (upvalue 'fn')` beim Näherkommen behoben.

## [4.5.1] – Katastrophen-Alarm am Wachen-TV (07.12.2026)
- Wird in **ds_naturgewalten** eine Katastrophe ausgelöst, zeigt der Wachen-TV einen Alarm-Bildschirm (Art, Stufe, Ort, Countdown, Warntext, Hinweise). Hinweise nur als Band.
- Temperatur und Wind am Wachen-TV kommen aus ds_naturgewalten, wenn es läuft.
- Neue Einstellungen: `Config.TV.disasters`, `Config.TV.alarmNote`.

## [4.5.0] – Justizvollzug / Jail, Wachen-TV (07.12.2026)

### Eigenes Jail-System (vorgezogen, war für 4.9.0 geplant)
- Haft im **Bolingbroke Penitentiary**: Einliefern über das **MDT** (Programm „Justizvollzug“), am **Ped der Einlieferung** (Bolingbroke und Zellentrakt Mission Row) oder per `/jail`.
- **Effekten** werden eingezogen und bei der Entlassung zurückgegeben, **Haftkleidung**, **Haftanzeige** mit Restzeit.
- **Arbeit im Hof** verkürzt die Haft, **Fluchtversuche** werden erkannt (zurück + Zusatzzeit oder Alarm mit Prio-1-Einsatz und Haftbefehl).
- Haftzeit läuft nur in der Stadt, Wiedereinlieferung beim Einloggen, Einliefern auch offline (ab Rang `jailOffline`).
- **Haftbescheid** und **Entlassungsschein** als Dokument, Haftbefehle werden beim Einliefern geschlossen.
- MDT: Insassen mit Live-Restzeit, Haftzeit ändern, vorzeitig entlassen, Haftbuch.
- Exporte `JailPlayer`, `UnjailPlayer`, `IsJailed`, `GetJailTime` (z. B. für ds_doj).
- Neue Einstellungen: `Config.Jail`, Rechte `jail`, `jailEdit`, `jailRelease`, `jailOffline`. Neue Tabelle `ds_polizei_haft` wird automatisch angelegt.

### Wachen-TV
- Fernseher in der Wache mit **Lagebild** (offene Einsätze, Einheiten mit FMS-Status), **Fahndung** (Haftbefehle mit Foto, Fahndungen), **Dienstanweisungen**, **Justizvollzug** und **Wetter vom Server**; rotes Band bei „Beamter in Not“, Laufband.
- Aufstellen im Spiel mit `/pdtv` (Pfeiltasten, Mausrad, Enter), entfernen mit `/pdtv entfernen`; feste TVs in `Config.TV.screens`. Recht `manageTV`.

## [4.4.0] – Fahrzeugortung, Spinde, SaltyChat/YaCA, Labor-Fixes (29.11.2026)

### Fahrzeugortung mit GPS-Sender
- **Jedes Spielerfahrzeug** (aus `owned_vehicles`) hat ab Werk einen GPS-Sender.
- **MDT → Fahrzeugabfrage → „Fahrzeug orten“:** Ist das Fahrzeug unterwegs, erscheint ein blinkender Punkt auf der Karte, der Wegpunkt wird gesetzt und das Fahrzeug wird 2 Minuten mitverfolgt (Position alle 5 s). Die Abfrage zeigt Straße und Tempo.
- **Kein Signal**, wenn das Fahrzeug abgestellt ist oder der Sender ausgebaut wurde. Jede Ortung wird protokolliert (wer, wann, Ergebnis).
- **Sender ausbauen:** `/gpsausbauen` am Fahrzeug (25 s). Danach ist das Fahrzeug nicht mehr ortbar; der Sender landet als Item `gps_sender` im Inventar. Optional braucht man dafür Werkzeug (`Config.GPS.removeTool`).
- **Sender einbauen:** Item `gps_sender` am Fahrzeug benutzen (15 s).
- `/gpsende` blendet die Ortung auf der Karte aus. Recht: `Config.Permissions.vehicleTrack`.

### Persönliche Schließfächer
- Jeder Beamte hat seinen **eigenen Spind** (ox_inventory-Lager pro Charakter, 30 Plätze / 60 kg). Marker + **E** in der Wache. Einstellungen unter `Config.Lockers`.

### Funk mit SaltyChat und YaCA
- Das Funkgerät läuft jetzt mit **pma-voice, SaltyChat oder YaCA** – `Config.Voice.system = 'auto'` erkennt selbst, was auf dem Server läuft.
- Polizeikanäle bleiben geschützt: pma-voice per Kanalprüfung, YaCA über gesicherte Frequenzen (Freigabe beim Einstempeln), SaltyChat entzieht die Polizeikanäle beim Ausstempeln.

### Bodycam selbst einschalten
- Die Bodycam geht **nicht mehr automatisch** beim Einstempeln an (`Config.Bodycam.autoOnDuty = false`). Der Beamte schaltet sie mit **F11** oder dem neuen **Bodycam-Knopf in der MDT-Taskleiste** ein (zeigt „REC“, solange aufgenommen wird).

### Leitstellen-PC in Tablet-Größe
- Der Leitstellen-PC öffnet jetzt in **Tablet-Größe** statt bildschirmfüllend. Wer das alte Vollbild will: `Config.Dispatch.consoleFullscreen = true`.

### Labor-Fehler behoben
- **Klemmbretter am Boden:** Das Labor nutzte ein GTA-Szenario, das sein Klemmbrett beim Beenden fallen ließ – die Dinger haben sich am Boden gesammelt. Jetzt hält der Beamte ein eigenes Klemmbrett, das beim Schließen sicher gelöscht wird. Bereits herumliegende Klemmbretter am Labor räumt der Server automatisch weg (alle 2 Minuten und bei jedem Öffnen).
- **Mehrere Beamte am Labor:** Ohne das Szenario schiebt GTA die Beamten nicht mehr aus der Position. Der Arbeitsradius ist etwas größer (2 m), und es können mehrere Labor-Arbeitsplätze in `Config.Lab.locations` stehen. Wer weggeht, einsteigt oder stirbt, bekommt das Labor sauber geschlossen.

**Neues Item** – in `ox_inventory/data/items.lua` ergänzen:
```lua
['gps_sender'] = {
    label = 'GPS-Sender', weight = 150, stack = true, close = true,
    description = 'Ortungssender für Fahrzeuge',
    client = { export = 'ds_polizei.useGpsSender' },
},
```

## [4.3.0] – Waffenkammer und Dienstgarage (28.11.2026)

### Waffenkammer (Dienstwaffen mit Seriennummer)
- An der **Waffenkammer** der Wache (`Config.Armory.locations` in `config.lua`, Marker + **E**) holt sich ein Beamter im Dienst seine
  Dienstwaffen: Taser, Dienstpistole, Schrotflinte, Karabiner – jeweils ab einem einstellbaren Rang.
- **Jede ausgegebene Waffe bekommt eine eigene Seriennummer** (z. B. `PD-26-00042`) und ist auf den Beamten eingetragen:
  im Inventar steht „Dienstwaffe PD – ausgegeben an A-12 Max Muster“, im MDT ebenso.
- **Rückgabe** an der Waffenkammer (einzeln oder alle). Fehlt eine Waffe, kann sie als **verloren** gemeldet werden.
- **Ausrüstung** ohne Seriennummer (Munition, Schlagstock, Taschenlampe) wird bis zur eingestellten Menge aufgefüllt.
- **MDT → Waffenkammer:** Ausgabebuch mit allen Dienstwaffen (ausgegeben / verloren / zurück), Suche nach Seriennummer,
  Beamtem oder Rufname. Ab Rang `manageArmory` kann man Waffen zurück- oder als verloren buchen.
- **MDT → Waffenregister:** Bei einer Abfrage erscheinen Dienstwaffen mit dem Vermerk „Dienstwaffe – ausgegeben an …“.
  Taucht eine als verloren gemeldete Dienstwaffe bei jemandem auf, gibt es eine rote Warnung.

### Dienstgarage (ingame einstellbar)
- An der Dienstgarage (Marker + **E**) parkt ein Beamter im Dienst ein Fahrzeug aus – passend zu seinem Rang.
  Kennzeichen automatisch (`PD 123`), Lackierung und Extras nach Einstellung, voller Tank, Schlüssel über
  ds_schluessel (falls installiert). Einparken: mit dem Fahrzeug an die Garage fahren → **E**.
- **`/pdgarage`** (Admins, optional ab einem Polizei-Rang) öffnet die Einstellungen:
  - **Fahrzeuge:** hinzufügen mit **Spawnname**, Anzeigename, Mindestrang, Lackierung (Livery), Extras und für welche
    Garage. Der Spawnname wird sofort geprüft – gibt es das Modell nicht (nicht gestreamt), kommt eine Meldung.
    Bearbeiten, sortieren, entfernen.
  - **Garagen:** neue Garage dort anlegen, wo man steht; **Ausparkplätze** hinzufügen (hinstellen oder mit einem Fahrzeug
    hinfahren – die Blickrichtung ist die Ausfahrtrichtung), anzeigen, löschen, umbenennen.
  - **Ausgeparkte Fahrzeuge** ansehen und einziehen.
  Alles wird in der Datenbank gespeichert – kein Neustart nötig. Die Garage aus `Config.Garage.locations` und die
  Startfahrzeuge aus `Config.Garage.defaultVehicles` sind beim ersten Start schon da.
- **MDT → Fuhrpark:** Welche Dienstfahrzeuge gerade draußen sind, wer sie ausgeparkt hat und seit wann.
  Ab Rang `manageFleet` kann man sie einziehen.
- **MDT → Fahrzeugabfrage:** Ein Dienstkennzeichen zeigt „Dienstfahrzeug – ausgeparkt von A-12 … um 15:26“.

Die Tabellen legt das Script beim Start selbst an (stehen auch in `sql/install.sql`). Die Waffen und Munition sind die
normalen ox_inventory-Items (`WEAPON_COMBATPISTOL`, `ammo-9` …) – nichts extra eintragen.

## [4.2.0] – Live-Map als Kachelkarte

- Die Live-Map lädt die Karte als **Kacheln** wie Google Maps: nur der sichtbare Ausschnitt in passender Auflösung. Spart Speicher und bleibt beim Reinzoomen scharf.
- Neues Werkzeug `tools/karte_kacheln.html` erstellt die Kacheln im Browser aus einem großen Kartenbild.
- Ohne Kacheln wird wie bisher das Einzelbild `html/img/map.jpg` genutzt; Reinzoomen ist auf die Bildauflösung begrenzt.

## [4.1.0] – Fingerabdrücke, weitere Spuren, Blitzer, Live-Map-Ebenen

**Live-Map mit GTA-V-Karte**
- `Config.LiveMap.bounds` ist für die verbreitete **quadratische GTA-V-Kachelkarte** (Atlas/Satellit, jede Auflösung) voreingestellt – Bild als `html/img/map.jpg` ablegen, fertig. Für andere Karten gibt es den Kalibrier-Knopf.
- Oben links lassen sich die Ebenen **Einheiten**, **Einsätze** und **Blitzer** einzeln ein- und ausblenden (bleibt gespeichert). Blitzer erscheinen als Tempo-Schild, ein Klick öffnet die Anlage in der Verkehrsüberwachung.

**Fingerabdrücke an Fahrzeugen**
- Wer ein Fahrzeug **ohne Handschuhe** anfasst, hinterlässt Abdrücke: Türgriff beim Einsteigen (je nach Tür), **Lenkrad** beim Losfahren, **Kofferraumdeckel** beim Öffnen.
- **Mit Handschuhen** entsteht nur eine Handschuhspur – im Labor gibt es dann keine Person, aber den Hinweis „Täter trug Handschuhe“ (abschaltbar: `gloveMarks`).
- Fasst jemand dieselbe Stelle an, werden ältere Abdrücke dort **verwischt** (`overlayLoss`). Abdrücke halten `lifetime` Minuten.
- Ob jemand Handschuhe trägt, entscheidet das Arm-Modell der Figur (`Config.BareHands`). Habt ihr eigene Kleidungspakete, zeigt **`/handschuhcheck`** die Nummer an – einfach in die Liste eintragen. Die Prüfung läuft auf dem Server.
- **Daktyloskopie-Koffer** (`fingerabdruckset`) am Fahrzeug benutzen → Rußpulver → Liste der sichtbaren Abdrücke (Stelle, Qualität, Alter) → einen auswählen und mit einer **leeren Beweistüte** abziehen.
- Labor: **Daktyloskopisches Gutachten** mit Grundmuster (Schleife, Wirbel, Bogen – dieselbe Person hat immer dasselbe Muster), Minutien und Bild Tatortspur ↔ AFIS-Vergleich. Treffer gibt es ab 12 Minutien und nur, wenn die Person im **AFIS** ist.
- **AFIS:** Mit `afis = 'registered'` (Standard) kennt die Datenbank nur Personen, die mit dem **Fingerabdruckscanner** (`fingerabdruckscanner`) erfasst wurden – wie eine ED-Behandlung. Mit `'all'` ist jeder Bürger bekannt. In der Personenauskunft steht, ob und seit wann jemand erfasst ist.
- Der Scanner zeigt sofort Name, Geburtsdatum, offene Haftbefehle und unbezahlte Bußgelder.

**Weitere Spuren**
- **Projektile:** Jeder Schuss hinterlässt zusätzlich zur Hülse ein Geschoss am Einschlagpunkt (auch in Wänden). Gleicher Waffen-Abgleich wie Hülsen – der Ballistik-Abgleich verbindet jetzt Hülsen **und** Kugeln.
- **Lacksplitter:** Bei Unfällen (ab `minSpeed`, `minDamage`) bleiben Splitter in der Fahrzeugfarbe liegen. Das Labor bestimmt Modell und Kennzeichen und nennt den **Halter** (Unfallflucht!). Gutachten mit Querschliff der Lackschichten.
- **Schmauchspuren:** Nach dem Schießen hat man `duration` Minuten Rückstände an den Händen, **Schwimmen wäscht sie ab**. Mit dem **Schmauchspuren-Set** (`schmauchtest`, wird verbraucht) einen Abrieb von der nächsten Person nehmen → Labor → REM/EDX-Spektrum mit Blei-, Barium- und Antimon-Peaks, positiv/negativ und grobem Zeitraum.
- Alle neuen Spuren gibt es als 3D-Objekt und im Tatort-3D.

**Verkehrsüberwachung** (neues Programm)
- **Mobile Blitzer** (`mobiler_blitzer`): Item benutzen → Geisterbild vor dir mit **Messkegel**, mit ← → / Mausrad ausrichten (misst in Pfeilrichtung), E → Bezeichnung und Tempolimit wählen → aufbauen. Bleibt auch über Neustarts stehen. Max. `maxPerOfficer` pro Beamter.
- **Feste Anlagen** in `Config.Radar.fixed` – Position mit **`/blitzerpos`** holen (in Messrichtung schauen).
- Beamte im Dienst können an jedem Blitzer **E** drücken: letzte Messungen, Tempolimit ändern, ein/aus, abbauen (Item zurück).
- Geblitzt wird, wer schneller als Limit + `tolerance` fährt. Einsatzfahrzeuge mit Blaulicht, Boote, Flugzeuge, Fahrräder nicht. Für alle in der Nähe gibt es einen **Blitz**, der Fahrer bekommt einen weißen Blitz auf den Bildschirm. Der Server prüft Position, Fahrer und Geschwindigkeit nach.
- `autoFine = true`: Bußgeld geht sofort raus (an den Fahrer bzw. mit `identifyDriver = false` an den Halter). Tatbestand nach Überschreitung aus `Config.Radar.fines`, Beträge aus dem Bußgeldkatalog. Mit `false` landen die Messungen zur Prüfung im MDT.
- **Laserpistole** (`laserpistole`): Item benutzen, **Rechtsklick zielen** – Display mit Geschwindigkeit, Entfernung, Kennzeichen und Limit (Mausrad), **E speichert** die Messung, Backspace legt sie weg.
- Im MDT: Kennzahlen der letzten 24 h, **Blitzerfoto** mit Kennzeichen und Datenleiste, Fahrer/Halter mit Link, Bußgeld an Fahrer oder Halter oder einstellen (mit Grund). Reiter „Anlagen“: alle Blitzer mit Messungen, auf der Karte zeigen, ein-/ausschalten, mobile Blitzer aus der Ferne einziehen.

**Neue Rechte** (`Config.Permissions`): `manageRadar` (feste Anlagen schalten, fremde Blitzer abbauen/einziehen), `trafficFines` (Messungen bearbeiten).

**Neue Items** – siehe README, Abschnitt „Items“.

**Oberfläche:** feinere Fensterleisten, Tabellen mit festem Kopf, Tabs mit Symbolen, sanftere Buttons, neue Einstiegsseite in „Asservate & Labor“.

## [4.0.0] – Eigenes Erscheinungsbild, Desktop, Dateiablage, Forensik

**Eigenes Erscheinungsbild**
- Name der Behörde, Kürzel und Funkkanal-Namen in der `config.lua` (`Config.OrgName`, `Config.OrgShort`, `Config.Radio.channelNames`).
- **Logo:** Bild nach `html/img/` legen und in `Config.OrgLogo` eintragen (Startsequenz, Dock, Gutachten, Ausdrucke). Ohne Logo erscheint der eingebaute Polizeistern.
- **Hintergrundbild:** z. B. ein Bild deiner Polizei nach `html/img/hintergrund.jpg` legen und `Config.MDT.wallpaper = 'img/hintergrund.jpg'` setzen. Jeder Beamte kann unter Einstellungen auf Polizeiblau, Silber oder Schwarz wechseln.

**Desktop wie am PC**
- Alle Programme und die Ordner der Dateiablage liegen als **Symbole auf dem Desktop**. Doppelklick öffnet, Symbole lassen sich frei verschieben (rasten im Raster ein, Positionen bleiben gespeichert).
- **Rechtsklick auf ein Symbol:** Öffnen, im Dock anheften/lösen, vom Desktop entfernen. Bei Ordnern zusätzlich „Neues Dokument“ und – für die Führung – Rechte ändern oder löschen.
- **Rechtsklick auf den Desktop:** Neuer Ordner (Führung), Symbole automatisch anordnen, ausgeblendete Programme wieder zeigen, Hintergrund ändern.
- Das **Dock** zeigt jetzt nur angeheftete und gerade geöffnete Programme. Uhr, Lagebild und Schwarzes Brett stehen rechts in einer Spalte.

**Dateiablage mit schreibgeschützten Ordnern** (Programm „Dateiablage“)
- Ordner mit Textdokumenten, z. B. Dienstvorschriften, Funkcodes, Vorlagen, Ablage, Führungsebene (werden beim ersten Start mit Inhalt angelegt, siehe `Config.Files`).
- Jeder Ordner hat zwei Rechte nach Dienstgrad:
  - **Sichtbar ab** – darunter ist der Ordner gar nicht zu sehen
  - **Beschreibbar ab** – darunter ist er **schreibgeschützt**: lesen ja, ändern/anlegen/löschen nein. Auf dem Symbol erscheint ein gelbes Schloss.
- Die Rechte werden **auf dem Server** geprüft, nicht nur in der Oberfläche.
- Ordner anlegen, umbenennen, Farbe/Symbol und Rechte ändern oder löschen darf, wer mindestens `Config.Permissions.manageFiles` hat (Standard: Rang 4). Niemand kann einen Ordner über seinem eigenen Rang verstecken oder Ordner verwalten, die er selbst nicht sehen darf.
- Bei jedem Dokument steht, wer es angelegt und zuletzt geändert hat.

**Forensik**
- Am Labor öffnet sich statt des Menüs das **Laborterminal** der Kriminaltechnik: Probeneingang (Beweistüten im Inventar mit Fundort und Sicherung), laufende Auswertungen mit Fortschrittsbalken und Restzeit, fertige Gutachten zum Lesen und Abholen.
- **Gutachten als Dokument:** Kopf mit Abzeichen, Gutachten-Nummer, Sachverständige(r), Untersuchungsauftrag, Methode, Befund, Ergebnis, Unterschrift und Siegel.
  - **DNA:** Elektropherogramm mit 12 STR-Systemen und Allel-Tabelle. Dieselbe Person ergibt immer dasselbe Profil, verunreinigte Spuren haben Lücken.
  - **Ballistik:** Vergleichsmikroskop-Bild der Hülsenboden-Spuren – bei einem Treffer setzen sich die Riefen über die Trennlinie fort.
- Dasselbe Gutachten steht auch im MDT unter „Asservate & Labor“.
- Gutachten, die vor dem Update erstellt wurden, werden weiterhin angezeigt (ohne Diagramm).

## [3.0.0] – Ermittlungs-Paket

Einstellungen in `config_ermittlung.lua`. Alles läuft über das neue MDT-Programm **Ermittlungen**.

### Zeugen & Phantombild
- Schießt ein Zivilist, entsteht ein **Tatort**. Dabei merkt sich der Server das Aussehen des Täters (Kleidung, Maske, Kopfbedeckung, Haare), sein Fahrzeug (Modell, Farbe, Kennzeichen), die Waffe und nach 25 Sekunden die Fluchtrichtung.
- Am Tatort stehen 0–3 **Zeugen** (nachts weniger). Sie erscheinen, sobald ein Beamter in die Nähe kommt, und sind für Polizisten gelb auf der Karte markiert. Mit **E** befragen.
- Wie gut sich ein Zeuge erinnert, hängt von seiner **Entfernung** zum Geschehen, der **Tageszeit** (dunkel = schlechter) und der **Zeit seit der Tat** ab (nach 60 Minuten nur noch halb so gut). Etwa jeder siebte Zeuge **irrt sich** in einem Detail (falsche Farbe, falsches Modell), manche wollen gar nichts sagen. Unbefragte Zeugen gehen nach 45 Minuten nach Hause.
- Die Aussagen landen automatisch im MDT. Dort steht zusammengefasst, was über den Täter bekannt ist, und man kann alles mit einem Klick in eine Akte übernehmen.
- **Phantombild:** Der Täter wird im Gegenüberstellungsraum unter dem Mission Row PD nachgestellt – mit genau den Kleidungsteilen, an die sich mindestens ein Zeuge erinnert. Alles andere bleibt neutral. Drehen mit ← →, Esc schließt.
- Andere Scripte können Taten melden: `exports.ds_polizei:ReportCrime(source, 'Raubüberfall')` (serverseitig, z. B. bei Ladenüberfällen).

### Fährtenhund
- Der Server zeichnet die Laufwege aller Spieler der letzten 25 Minuten auf (nur Position, alle 3 Sekunden).
- Hundeführer öffnen mit **F3** / `/k9` das Hundemenü: Hund rufen, Fuß, Sitz, **Fährte am Tatort aufnehmen**, **nach Drogen suchen**, wegschicken.
- Am Tatort nimmt der Hund die Witterung auf und läuft den **echten Weg** des Täters ab. Die Spur endet, wo der Täter in ein Fahrzeug gestiegen ist, im Wasser oder bei großen Sprüngen. Ist der Täter noch zu Fuß in der Nähe, führt der Hund direkt zu ihm und bellt ihn an.
- Eine Spur ist 20 Minuten frisch, **Regen** verkürzt das um bis zu 60 %. Läuft der Hundeführer zu weit weg, wartet der Hund.
- Drogensuche: Der Hund schnüffelt an der nächsten Person bzw. an Kofferraum und Handschuhfach des nächsten Fahrzeugs und zeigt an, wenn eines der Items aus `drugItems` dabei ist.
- Das Hundemodell ist ein Schäferhund (`a_c_shepherd`). Der Hund steigt mit ins Fahrzeug.

### Funkzellenabfrage
- Alle 30 Sekunden wird festgehalten, in welcher Funkzelle (350 × 350 m) jedes Handy eingebucht ist. Wer **kein Handy-Item** dabei hat, wird nicht erfasst.
- Im MDT stellt die Polizei einen **Antrag**: Tatort oder eigene Position, Zeitraum (bis 60 Minuten) und Begründung.
- Die **Staatsanwaltschaft** wird benachrichtigt und entscheidet mit `/antraege`. Welche Jobs das dürfen, steht in `approvers`. Ab Rang `policeApproveGrade` darf die Polizei im Eilfall selbst genehmigen.
- Das Ergebnis zeigt alle Rufnummern im Umkreis mit Ein- und Ausbuchzeit. Taucht eine Nummer auch bei einer anderen Abfrage auf, wird sie rot markiert. Über **Bestandsdaten** sieht man den Inhaber (nur bei genehmigten Abfragen).
- Rufnummern kommen von LB-Phone (`GetEquippedPhoneNumber`), sonst aus `users.phone_number`. Anpassbar in `Config.Ermittlung.GetPhoneNumber`.

## [2.1.0] – Logo, Ausdrucke, Schwarzes Brett, Statistik

- **Eigenes Logo/Wappen** im Desktop, in der Startsequenz, auf dem Startknopf im Dock und auf allen Ausdrucken (Bild nach `html/img/` legen, eingestellt über `Config.OrgLogo`).
- **Ausdrucke:** Bußgeldbescheide, Haftbefehle und Akten lassen sich drucken (Drucker-Knopf in Personen, Fahndung, Akten und im Bußgeldkatalog – dort wird der Bescheid beim Verhängen automatisch mitgedruckt). Der Ausdruck landet als Item `pol_dokument` im Inventar und kann übergeben werden. Jeder Spieler kann ihn per Rechtsklick → Benutzen lesen: Papier mit Wappen, Aktenzeichen, Einzelposten, Unterschrift und Dienststempel.
- **Schwarzes Brett:** Die Leitung (ab `Config.Permissions.postBoard`) veröffentlicht Dienstanweisungen. Sie stehen auf dem Desktop, wichtige sind angeheftet und lösen eine Benachrichtigung aus, ungelesene zeigt das Dock als Zahl.
- **Statistik:** Einsätze und Bußgelder pro Tag, Festnahmen, Asservate, offene Haftbefehle und meiste Dienstzeit der letzten 7 Tage.
- **Beamter am Boden:** Geht ein Beamter im Dienst zu Boden, wird automatisch ein Prio-1-Einsatz „BEAMTER VERLETZT“ mit Standort angelegt, sein Status springt auf 0 (rotes Lagelicht) und der Dienst-Chat meldet es. Nach der Wiederbelebung geht der Status zurück.

Neues Item für `ox_inventory/data/items.lua`:
```lua
['pol_dokument'] = {
    label = 'Dokument', weight = 10, stack = false, close = true,
    description = 'Amtliches Schreiben der Polizei',
    client = { export = 'ds_polizei.useDocument' },
},
```

## [2.0.0] – Neues Design, Bodycam, neue Programme

**Design:** Das MDT hat eine neue dunkle Oberfläche („Nachtschicht“), beim ersten Öffnen eine kurze Startsequenz,
ein Dock unten statt Desktop-Symbolen (laufende Programme mit Punkt, Dienst-Chat mit Zähler für ungelesene Nachrichten)
und eine Programmübersicht mit Suche (Stern-Knopf). Oben leuchtet eine dünne Lagelicht-Leiste blau bei Prio-1-Einsätzen
und rot bei einem Notruf eines Beamten. Unter Einstellungen gibt es zusätzlich das helle Design „Tagdienst“.

**Bodycam**
- Beamte schalten sie mit **F11** / `/bodycam` ein, beim Einstempeln geht sie automatisch an. Rechts am Bildschirm steht „BODYCAM REC“, und ein Auge zeigt, wenn die Leitstelle gerade zusieht.
- **Live:** Im Programm „Bodycam“ sieht die Leitstelle alle aktiven Kameras. Ein Klick schaltet live auf die Brustkamera des Beamten – flüssig und mit Ton aus der Umgebung, weil das Bild direkt auf dem Rechner der Leitstelle berechnet wird. Pfeiltasten wechseln die Kamera, Esc beendet.
- **Aufnahmen:** Es wird alle 2,5 Sekunden ein Bild gespeichert (Bildfolge ohne Ton, echte Videoaufnahme ist in FiveM nicht möglich). Schussabgaben werden automatisch markiert, mit `/bcmarke Text` setzt man eigene Markierungen. Im MDT lassen sich Aufnahmen mit Zeitleiste, Markern und 1×/4×/10× abspielen und in eine Akte übernehmen.
- Für Aufnahmen muss **screenshot-basic** laufen. Ohne screenshot-basic funktioniert der Live-Zugriff trotzdem.
- Die Bilder liegen im Ordner `bodycam/` der Resource und werden nach `Config.Bodycam.keepDays` Tagen gelöscht.
- Live zusehen darf, wer am Leitstellen-PC sitzt oder mindestens den Rang `Config.Permissions.liveBodycam` hat.

**Neue Programme**
- **Waffenregister:** Seriennummer, Besitzer oder „registriert auf“ eingeben. Durchsucht die Inventare aller Personen und die Lager von ox_inventory und zeigt dazu Hülsen aus der Spurensicherung, die mit dieser Waffe verschossen wurden.
- **Gewahrsamsbuch:** Zellenübersicht mit Belegung und Restzeit, Einliefern und Entlassen. Zellen stehen in `Config.Cells`. Es wird nur dokumentiert, kein Teleport – euer Jail-Script bleibt zuständig.
- **Personalverwaltung:** Alle Beamten mit Rufname, Dienstgrad, Dienstzeit der letzten 30 Tage und Status. Ab Rang `Config.Permissions.manageStaff`: einstellen, befördern/degradieren (höchstens bis unter den eigenen Rang) und entlassen – auch wenn die Person offline ist.
- **Notizblock:** eigene Notizen, die auf dem Gerät des Beamten gespeichert bleiben.

## [1.0.0] – Erste Version

- MDT-Tablet, Leitstelle, Notruf `/110`, Spurensicherung mit Labor, Asservatenkammer, Stempeluhr, Funkgerät mit FMS, Live-Map, Bußgelder.
