# ds_polizei – Polizei-System für Redwater County (RCPD)

Ab 4.6.0 auf **Redwater County Police Department (RCPD)** eingestellt: Name, Abzeichen `img/rcpd_abzeichen.svg`, Funkkanäle, Ausdrucke, Kennzeichen `RCPD 123`, Notruf `/911`. Das Anova-City-Abzeichen liegt weiter unter `img/acpd_abzeichen.svg`.

Desktop-MDT im Tablet, eigene Leitstelle, Spurensicherung mit Labor (Fingerabdrücke, DNA, Ballistik, Lack, Schmauch), Blitzer & Laserpistole, Stempeluhr,
Handfunkgerät mit FMS-Status und Live-Map. ESX + ox_inventory + pma-voice,
angebunden an `ds_staatswirtschaft`.

Ab **5.1.1**: Austausch mit dem **Rettungsdienst** (ds_krankenhaus) – Einsätze gegenseitig anfordern.

Ab **5.1.0**: Sprachen **English / Deutsch / Polski** (jeder Beamte wählt selbst), **Notruf per Sky Phone** mit ungefährem Bereich, **Pulsmessgerät** mit Vitalmonitor und neue Programm-Symbole – siehe [Neu in Version 5.1](#neu-in-version-51--sprachen-sky-phone-notruf-pulsmessgerät-neue-symbole).

## Was drin ist

| Teil | Kurz erklärt |
|---|---|
| **MDT-Tablet** | Item `mdt_tablet` oder **F6** / `/mdt`. Der Beamte hält ein Tablet-Prop in der Hand. Oberfläche wie ein Desktop mit Programmen, Fenstern, Taskleiste und Startmenü. |
| **Leitstellen-PC** | An der Leitstelle in der Wache **E** drücken: der Desktop öffnet sich bildschirmfüllend mit der Leitstelle, ohne Tablet, mit Rechten zum Zuweisen. |
| **Programme** | Leitstelle, Live-Map, Personen, Fahrzeuge, Akten, Fahndung (Haftbefehle + Fahndungen), Bußgeld, Asservate, Dienstzeit, Einstellungen (Rufname, Hintergrund). |
| **Leitstelle** | Einsätze mit Prio 1–3, Einheiten mit FMS-Status, Alarmieren, Übernehmen, Lagemeldungen, Navigation, Sprechaufforderung **J** bei Status 5, Textnachricht aufs Funkgerät. |
| **Notruf 911** | Jeder Spieler: `/911 Text` (ohne Text öffnet sich ein Eingabefeld). Landet sofort in der Leitstelle. |
| **Schüsse gemeldet** | Schießt ein Zivilist, ruft mit 60 % Chance ein „Anwohner“ an (pro Gebiet mit Abklingzeit). |
| **Spurensicherung** | Jeder Schuss wirft eine Hülse aus, Verletzungen hinterlassen Blut. Mit **Taschenlampe ausrüsten + zielen** leuchten Spuren im Lichtkegel auf, **E** sichert sie in eine leere Beweistüte. |
| **Labor** | Gefüllte Beweistüten im Labor abgeben. Nach der Auswertung (Hülse 5 Min., Blut 8 Min.) steht das Gutachten im MDT: Kaliber, Waffentyp, **Seriennummer und registrierter Besitzer** (aus ox_inventory) bzw. DNA-Treffer. Danach kann die Tüte abgeholt werden. |
| **Asservatenkammer** | ox_inventory-Lager in der Wache. |
| **Justizvollzug (Jail)** | Ab 4.5.0: Haft im Bolingbroke Penitentiary. Einliefern über das MDT, am Ped oder mit `/jail`, Effekten einziehen und zurückgeben, Haftkleidung, Haftanzeige, Arbeit verkürzt die Haft, Fluchterkennung, Haftbescheid und Entlassungsschein. |
| **Stempeluhr** | **E** an der Stempeluhr: ein-/ausstempeln. Beim Ausstempeln Gehalt nach Rang und Minuten aus `society_police`, Lohnsteuer geht über `ds_staatswirtschaft` in die Staatskasse. |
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
| **Bußgelder** | Katalog in der `config.lua`. Wird direkt vom Bankkonto abgebucht und geht in die **Staatskasse**. Nicht gedeckt oder offline: wird beim nächsten Login eingezogen. |

## Neu in Version 2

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
- **Gewahrsamsbuch:** Zellenübersicht mit Belegung und Restzeit, Einliefern und Entlassen. Zellen stehen in `Config.Cells`. Es wird nur dokumentiert, kein Teleport. Für richtige Haft gibt es ab 4.5 den Justizvollzug (siehe unten).
- **Personalverwaltung:** Alle Beamten mit Rufname, Dienstgrad, Dienstzeit der letzten 30 Tage und Status. Ab Rang `Config.Permissions.manageStaff`: einstellen, befördern/degradieren (höchstens bis unter den eigenen Rang) und entlassen – auch wenn die Person offline ist.
- **Notizblock:** eigene Notizen, die auf dem Gerät des Beamten gespeichert bleiben.

## Neu in Version 2.1

- **Wappen** von Kreis Mühlheim im Desktop, in der Startsequenz, auf dem Startknopf im Dock und auf allen Ausdrucken (`html/img/wappen.png`, eingestellt über `Config.OrgLogo`).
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

## Ermittlungs-Paket (Version 3)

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

## Neu in Version 4 (Anova City)

**Anova City Police Department**
- Name, Funkkanäle (ACPD Leitstelle, Streife, Detectives, SWAT …) und Ausdrucke laufen auf „Anova City Police Department“.
- Eigenes **ACPD-Abzeichen** (`html/img/acpd_abzeichen.svg`) in Startsequenz, Dock, Gutachten und Ausdrucken. Das alte Wappen liegt weiter unter `img/wappen.png` und lässt sich über `Config.OrgLogo` zurückstellen.
- **Hintergrundbild:** Das Dienstbild (`html/img/hintergrund.jpg`) ist Standard-Hintergrund des Desktops (`Config.MDT.wallpaper`). Jeder Beamte kann unter Einstellungen auf Polizeiblau, Silber oder Schwarz wechseln.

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

## Neu in Version 4.1 – Fingerabdrücke, weitere Spuren, Blitzer, neue Live-Map

**Live-Map mit GTA-V-Karte**
- Die Satellitenkarte liegt als `html/img/map.jpg` bei und ist **fertig eingemessen** (`Config.LiveMap.bounds`). Eine höher aufgelöste Version derselben Karte kannst du einfach drüberkopieren – die Werte passen weiter.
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

**Neue Items** – siehe Installation, Schritt 4.

**Oberfläche:** feinere Fensterleisten, Tabellen mit festem Kopf, Tabs mit Symbolen, sanftere Buttons, neue Einstiegsseite in „Asservate & Labor“.

## Neu in Version 4.3 – Waffenkammer und Dienstgarage

### Waffenkammer (Dienstwaffen mit Seriennummer)
- An der **Waffenkammer** der Wache (`Config.Armory.locations`, Marker + **E**) holt sich ein Beamter im Dienst seine
  Dienstwaffen: Taser, Dienstpistole, Schrotflinte, Karabiner – jeweils ab einem einstellbaren Rang.
- **Jede ausgegebene Waffe bekommt eine eigene Seriennummer** (z. B. `PD-26-00042`) und ist auf den Beamten eingetragen:
  im Inventar steht „Dienstwaffe ACPD – ausgegeben an A-12 Max Muster“, im MDT ebenso.
- **Rückgabe** an der Waffenkammer (einzeln oder alle). Fehlt eine Waffe, kann sie als **verloren** gemeldet werden.
- **Ausrüstung** ohne Seriennummer (Munition, Schlagstock, Taschenlampe) wird bis zur eingestellten Menge aufgefüllt.
- **MDT → Waffenkammer:** Ausgabebuch mit allen Dienstwaffen (ausgegeben / verloren / zurück), Suche nach Seriennummer,
  Beamtem oder Rufname. Ab Rang `manageArmory` kann man Waffen zurück- oder als verloren buchen.
- **MDT → Waffenregister:** Bei einer Abfrage erscheinen Dienstwaffen mit dem Vermerk „Dienstwaffe – ausgegeben an …“.
  Taucht eine als verloren gemeldete Dienstwaffe bei jemandem auf, gibt es eine rote Warnung.

### Dienstgarage (ingame einstellbar)
- An der Dienstgarage (Marker + **E**) parkt ein Beamter im Dienst ein Fahrzeug aus – passend zu seinem Rang.
  Kennzeichen automatisch (`ACPD 123`), Lackierung und Extras nach Einstellung, voller Tank, Schlüssel über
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

## Neu in Version 5.4 – Streifen-Paket (10 neue Funktionen)

Alle Einstellungen stehen in **`config_streife.lua`**. Jede Funktion hat `enabled = true/false` – wenn ein anderes Script (z. B. Pluto Police) etwas schon kann, einfach abschalten. Neues MDT-Programm **„Streifendienst“** (Verwahrung, Punkte, Fahndungsplakate, Akademie). Neue Items: `alkoholtester`, `drogentest`, `nagelband` (liegen auch in der Waffenkammer unter Ausrüstung).

### 🚔 Streife & Verkehr
- **Atemalkohol- und Drogenschnelltest** – [ALT] an der Person. Die Person wird gefragt und kann ablehnen (gefesselte Personen nicht). Die Werte kommen aus dem Labor von `ds_krankenhaus` (was die Person wirklich getrunken/konsumiert hat): Promille mit Grenzwert, beim Schnelltest THC, Kokain, Meth, Opiate, MDMA, Benzodiazepine. Ergebnis per Knopf in die Personenakte. Der Drogentest wird verbraucht.
- **Nagelband** – Item benutzen → wird vor dir ausgelegt. Wer drüberfährt, verliert die Reifen, die das Band berühren. [E] daneben sammelt es wieder ein. Max. 2 pro Beamter, verschwindet nach 10 Min. von selbst.
- **Absperrungen** – `/absperren` → Pylonen, Baken, Gitter, Polizei-Barrieren, Blinklicht, Scheinwerfer, Unfall-Schild. Vorschau vor dir, Mausrad/Pfeile drehen, [E] aufstellen (mehrmals hintereinander), [⌫] fertig. KI-Verkehr fährt im Umkreis langsam. [E] an einer Absperrung baut sie ab.
- **Punkte-System** – Jedes Bußgeld (MDT, [ALT], Blitzer, Laser) wird mit den Regeln verglichen: Alkohol/Drogen 3, Rotlicht 2, ohne Fahrerlaubnis 3, zu schnell je nach Überschreitung 1–3 … Ab **8 Punkten** wird der Führerschein entzogen (ESX-Lizenzen `drive`, `drive_bike`, `drive_truck`), mit Vermerk in der Akte. Punkte verfallen nach 30 Tagen. Im MDT: Punktestand je Person, Punkte von Hand eintragen/abziehen.

### 🚗 Fahrzeuge
- **Sicherstellen / Verwahrung** – [ALT] am Fahrzeug → Grund und Gebühr → Abschleppdienst. Der Besitzer bekommt eine Nachricht und holt das Fahrzeug an der **Polizei-Verwahrstelle** (Blip) gegen Gebühr ab – die Gebühr geht in die Staatskasse. Im MDT kann man Fahrzeuge kostenlos freigeben.
- **Dashcam** – Sitzt der Beamte im Fahrzeug, schaltet die Live-Ansicht der Leitstelle automatisch auf die Frontkamera. Blaulicht an → Bodycam-Aufnahme startet automatisch mit Markierung „Blaulicht an“.
- **Hubschrauber-Kamera** – Im Polizeihubschrauber **[E]**: Maus schwenken, Mausrad zoomen, **[N]** Normal/Nachtsicht/Wärmebild, **[L]** Ziel verfolgen, **[H]** Suchscheinwerfer (sehen alle in der Nähe), **[Enter]** Kennzeichen prüfen (Fahndung, gestohlen, Halter). Anzeige mit Straße, Geschwindigkeit und Kennzeichen des Ziels.

### 📋 Ermittlung & Öffentlichkeit
- **Fahndungsplakate** – MDT → Streifendienst → Plakate: Person wählen (Name und Foto werden übernommen), Grund, Belohnung, „gefährlich“. Die Plakate hängen an den Brettern in der Stadt (Legion Square, Mission Row, Rathaus, Sandy, Paleto) – **[E] ansehen**, über dem Brett steht „GESUCHT (Anzahl)“. Mit **ds_news** erscheint jedes Plakat automatisch als Artikel in der Rubrik „Polizei & Justiz“ (auf Wunsch zusätzlich als TV-Eilmeldung).
- **Metalldetektor** – Rahmen an Eingängen (Rathaus, Mission Row PD; weitere in `gates`). Wer mit Waffe oder Metall durchgeht, löst Piepen und rotes Licht aus, die Polizei im Dienst bekommt eine Meldung. Geprüft wird auf dem Server.

### 🎓 Personal
- **Polizei-Akademie** – An der Akademie (Mission Row) **[E]**: Theorieprüfung (zufällige Fragen aus `Config.Streife.Questions`, 80 % zum Bestehen), **Schießstand** (15 Ziele, 10 Treffer nötig) und **Fahrprüfung** (Checkpoints, Zeit und Schaden). Lehrgänge: Grundausbildung, Verkehrsdienst, Luftstaffel (nur von Hand). Im MDT sieht die Leitung alle Beamten mit ihren Lehrgängen und kann sie eintragen/entziehen. Mit `Heli.lehrgang = 'heli'` darf nur die Luftstaffel die Hubschrauber-Kamera nutzen.

**Bitte anpassen:** Koordinaten der Verwahrstelle, der Plakatbretter, der Metalldetektoren, der Akademie, des Schießstands und des Fahrkurses (`config_streife.lua`) – die Standardwerte sind Vorschläge.

## Neu in Version 5.3 – Gesetzbuch im MDT und Bußgeldkatalog aus dem Gesetz
- **Neues Programm „Gesetzbuch“** auf dem Desktop: alle Gesetze links (Strafrecht, Verkehr, Polizei & Justiz, Zivil & Verwaltung), Suche über alle Gesetze mit Hervorhebung, Filter *nur Bußgeld vor Ort* und *nur Staatsstraftaten*. Strafmaß (HE / $), Führerschein- und Waffenschein-Hinweise sind farbig markiert.
- **Eine Quelle:** gelesen wird `ds_stadtverwaltung/shared/gesetze.lua` – dieselbe Datei wie ds_doj. Fehlt ds_stadtverwaltung, nimmt ds_polizei `data/gesetze.lua`. Neu einlesen ohne Neustart: `ds_polizei_gesetze` in der Server-Konsole.
- **Bußgeldkatalog aus dem Gesetz** (`Config.Gesetzbuch.finesFromLaws`): alle Tatbestände mit Geldstrafe, **ohne Haft und ohne Staatsstraftat**, z. B. „§ 22 StVO – Unerlaubtes Parken“. Straftaten mit Haft bleiben beim DOJ.
- Tatbestände mit Rahmen („bis zu 10.000 $“) bekommen ein Betragsfeld; der Server begrenzt den Betrag immer auf den Rahmen.
- Bußgeldkatalog mit **Suche**; im Gesetzbuch führt „Bußgeld verhängen“ direkt in den Katalog mit vorausgewähltem Tatbestand.
- Vor Ort per [ALT] (Bußgeld / Strafzettel) gibt es dieselben Tatbestände; bei Rahmen fragt ein zweiter Dialog den Betrag ab.
- `Config.Fines` bleibt für Blitzer und als eigener Katalog erhalten (`showOwnFines = true` zeigt ihn zusätzlich).

## Neu in Version 5.2 – Aktenaustausch mit DOJ und Krankenhaus
Braucht die Resource **ds_akten** (in der `server.cfg` vor ds_polizei starten).
- MDT-Programm **„Aktenaustausch“**: Ermittlungsakten, Personenakten und Laborgutachten an das DOJ und/oder das Krankenhaus schicken, dort Akten anfordern (z. B. Behandlungsbericht, Blutprobe, Strafregisterauszug), Anfragen beantworten oder ablehnen.
- Eingegangene Akten als **neue Polizeiakte** übernehmen oder mit Nummer (`PA-00012`) an eine bestehende Akte anhängen.
- Recht: `Config.Permissions.aktenSenden` (Standard 0), `Config.Akten.requireDuty`, `Config.Akten.takeType`. „Akten & Berichte“ bleibt wie es ist.

## Neu in Version 5.1.2 – Führen/Tragen mit [X] beenden

- **[X]** lässt eine geführte Person los bzw. setzt eine getragene Person ab – auch wenn man sie nicht anvisieren kann (`Config.Interaction.releaseKey`). „Hände hoch“ wird dabei nicht ausgelöst.
- Ausstempeln lässt eine geführte/getragene Person automatisch los.

## Neu in Version 5.1.1 – Austausch mit dem Rettungsdienst (ds_krankenhaus)

- **Rettungsdienst anfordern:** In der Leitstelle beim Einsatz auf *Rettungsdienst anfordern* → Lage und Priorität eingeben → der Einsatz erscheint sofort in der RD-Leitstelle von `ds_krankenhaus` und ist mit eurem Einsatz verknüpft.
- Alarmierungen, Notizen und der Abschluss der anderen Seite erscheinen im Einsatzprotokoll (mit Ketten-Symbol). Umgekehrt kann der Rettungsdienst die Polizei anfordern.
- **Beamter verletzt** (automatische Meldung) alarmiert den Rettungsdienst automatisch mit (`Config.Partner.autoInjured`).
- **BOS Gemeinsam:** Kanäle in `Config.Radio.sharedChannels` (Standard: 10) dürfen auch Rettungsdienst-Mitarbeiter im Dienst benutzen.
- Einstellungen: `Config.Partner = { enabled, resource = 'ds_krankenhaus', label = 'Rettungsdienst', short, autoInjured }`. Läuft `ds_krankenhaus` nicht, bleibt die Schaltfläche ausgeblendet.

## Neu in Version 5.1 – Sprachen, Sky-Phone-Notruf, Pulsmessgerät, neue Symbole

### Sprachen: English · Deutsch · Polski
- In deiner `config.lua` steht **`Config.Locale = 'de'`** – Redwater bleibt also Deutsch. Für neue Server ist English (`'en'`) der Standard, außerdem gibt es `'pl'`.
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

## Neu in Version 4.6 – Gefängnisausbruch
Zone mit `/jailzone` abstecken, schwerer Ausbruch mit Werkzeug, Alarm an die Polizei und Wachen-TV bei Flucht. Ab 4.6.1 kein Zurück-Teleport mehr und 60 Sekunden GPS-Signal der Fußfessel für das PD – Details unten im Abschnitt Justizvollzug unter „Ausbruch und Gefängnis-Zone“.

## Neu in Version 4.5 – Justizvollzug (Jail)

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

## Neu in Version 4.5 – Wachen-TV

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

## Neu in Version 4.4 – Ortung, Spinde, SaltyChat/YaCA, Labor-Fixes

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

## Installation

1. Ordner `ds_polizei` nach `resources/` kopieren.
2. In die `server.cfg` **nach** `oxmysql`, `ox_lib`, `es_extended`, `ox_inventory`, `pma-voice` und `ds_staatswirtschaft`:
   ```
   ensure ds_polizei
   ```
3. Die Datenbanktabellen werden beim ersten Start automatisch angelegt (`sql/install.sql` nur, wenn du es lieber selbst machst).
4. Items in `ox_inventory/data/items.lua` eintragen:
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
   -- ab Version 5.4 (Streifen-Paket)
   ['alkoholtester'] = {
       label = 'Atemalkohol-Messgerät', weight = 400, stack = false, close = true,
       description = 'Atemalkoholtest an Personen ([ALT] → Atemalkoholtest)',
   },
   ['drogentest'] = {
       label = 'Drogenschnelltest', weight = 50, stack = true, close = true,
       description = 'Speichel-Schnelltest, wird verbraucht',
   },
   ['nagelband'] = {
       label = 'Nagelband', weight = 3000, stack = true, close = true,
       description = 'Stop-Stick gegen flüchtende Fahrzeuge',
       client = { export = 'ds_polizei.useSpikes' },
   },
   ```
   Bilder (optional) als `<itemname>.png` nach `ox_inventory/web/images/`.
5. Die Items z. B. in den Polizei-Shop / die Waffenkammer legen. Die Taschenlampe ist die normale `WEAPON_FLASHLIGHT`.

## Was du anpassen musst

- **Koordinaten** in der `config.lua` (Stempeluhr, Leitstellen-PC, Labor, Asservatenkammer) sind Beispielwerte für Mission Row.
  Ingame hinstellen und als Admin `/pol_coords` eingeben – die Position landet in der Zwischenablage.
- **ESX-Gehalt:** Wenn das Gehalt über die Stempeluhr laufen soll (`Config.Duty.paySalary = true`), setze das normale Job-Gehalt der Polizei in der Datenbank (`job_grades.salary`) auf 0, sonst wird doppelt bezahlt.
- **Rufnamen:** jeder Beamte stellt seinen im MDT unter Einstellungen ein (z. B. „ADAM-12“).
- **Ränge** für Löschen, Leitstellen-Rechte und Dienstzeit-Übersicht unter `Config.Permissions`.

## Kartenbild für die Live-Map (Kachelkarte, ab 4.2)

Die Live-Map lädt die Karte als **Kacheln** wie Google Maps: Es wird nur der sichtbare Ausschnitt in der passenden
Auflösung geladen. Das spart Speicher und bleibt beim Reinzoomen so scharf, wie das Ausgangsbild es hergibt.

**Wie scharf es wird, hängt nur vom Ausgangsbild ab.** Die mitgelieferte Karte hat 2216 × 2216 px – das sind gut
5 Meter pro Pixel, Straßen sieht man, Häuser nicht. Für eine wirklich scharfe Karte:

1. Ein großes GTA-V-Kartenbild besorgen (Satellit oder Atlas, **8192 × 8192 px**, derselbe quadratische Ausschnitt wie die
   mitgelieferte Karte – dann passen die `bounds` ohne Kalibrieren).
2. `tools/karte_kacheln.html` im Browser öffnen (Doppelklick), Bild auswählen, „Kacheln erstellen“.
3. Aus der heruntergeladenen `map_kacheln.zip` den Ordner `map` nach `html/img/` kopieren (alten `map`-Ordner ersetzen).
4. Ressource neu starten. Bei einem anderen Kartenausschnitt einmal mit dem Lineal-Knopf kalibrieren.

Ohne `html/img/map/` (oder mit `tiles = false` in `Config.LiveMap`) nutzt die Live-Map wie früher das einzelne Bild
`html/img/map.jpg`. Reinzoomen ist auf die Auflösung der Karte begrenzt, damit man nicht in Pixelmatsch landet.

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

## Hinweis zum Ballistik-Abgleich

Der Abgleich funktioniert nur für Hülsen, die nach dem Update auf diese Version gesichert wurden (ältere Asservate haben noch keinen Waffen-Fingerabdruck).
