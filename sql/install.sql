-- ds_polizei – Datenbank
-- Die Tabellen werden beim ersten Start auch automatisch angelegt.
-- Diese Datei brauchst du nur, wenn du sie lieber selbst (HeidiSQL / phpMyAdmin) einspielen willst.

CREATE TABLE IF NOT EXISTS `ds_polizei_beamte` (
  `identifier` VARCHAR(64) NOT NULL,
  `callsign` VARCHAR(16) DEFAULT NULL,
  PRIMARY KEY (`identifier`)
);

CREATE TABLE IF NOT EXISTS `ds_polizei_dienstzeiten` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `identifier` VARCHAR(64) NOT NULL,
  `name` VARCHAR(100) NOT NULL,
  `start` INT NOT NULL,
  `ende` INT DEFAULT NULL,
  `minuten` INT DEFAULT 0,
  `gehalt` INT DEFAULT 0,
  PRIMARY KEY (`id`),
  KEY `identifier` (`identifier`)
);

CREATE TABLE IF NOT EXISTS `ds_polizei_personen` (
  `identifier` VARCHAR(64) NOT NULL,
  `notizen` TEXT,
  `foto` VARCHAR(255) DEFAULT NULL,
  `gefaehrlich` TINYINT(1) DEFAULT 0,
  PRIMARY KEY (`identifier`)
);

CREATE TABLE IF NOT EXISTS `ds_polizei_fahrzeuge` (
  `plate` VARCHAR(12) NOT NULL,
  `notizen` TEXT,
  `gestohlen` TINYINT(1) DEFAULT 0,
  PRIMARY KEY (`plate`)
);

CREATE TABLE IF NOT EXISTS `ds_polizei_akten` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `titel` VARCHAR(150) NOT NULL,
  `typ` VARCHAR(40) NOT NULL,
  `inhalt` MEDIUMTEXT,
  `personen` LONGTEXT,
  `beamte` LONGTEXT,
  `beweise` LONGTEXT,
  `erstellt_von` VARCHAR(100),
  `erstellt_am` INT NOT NULL,
  `geaendert_am` INT NOT NULL,
  PRIMARY KEY (`id`)
);

CREATE TABLE IF NOT EXISTS `ds_polizei_haftbefehle` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `identifier` VARCHAR(64) NOT NULL,
  `name` VARCHAR(100) NOT NULL,
  `grund` TEXT,
  `aktiv` TINYINT(1) DEFAULT 1,
  `erstellt_von` VARCHAR(100),
  `erstellt_am` INT NOT NULL,
  PRIMARY KEY (`id`),
  KEY `identifier` (`identifier`)
);

CREATE TABLE IF NOT EXISTS `ds_polizei_fahndung` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `typ` VARCHAR(16) NOT NULL,
  `bezug` VARCHAR(100) NOT NULL,
  `beschreibung` TEXT,
  `aktiv` TINYINT(1) DEFAULT 1,
  `erstellt_von` VARCHAR(100),
  `erstellt_am` INT NOT NULL,
  PRIMARY KEY (`id`)
);

CREATE TABLE IF NOT EXISTS `ds_polizei_bussgelder` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `identifier` VARCHAR(64) NOT NULL,
  `name` VARCHAR(100) NOT NULL,
  `betrag` INT NOT NULL,
  `grund` TEXT,
  `bezahlt` TINYINT(1) DEFAULT 0,
  `erstellt_von` VARCHAR(100),
  `erstellt_am` INT NOT NULL,
  PRIMARY KEY (`id`),
  KEY `identifier` (`identifier`)
);

CREATE TABLE IF NOT EXISTS `ds_polizei_beweise` (
  `id` VARCHAR(16) NOT NULL,
  `typ` VARCHAR(16) NOT NULL,
  `ort` VARCHAR(120),
  `coords` VARCHAR(80),
  `daten` LONGTEXT,
  `status` VARCHAR(16) NOT NULL DEFAULT 'gesichert',
  `gesichert_von` VARCHAR(100),
  `gesichert_am` INT,
  `labor_start` INT DEFAULT NULL,
  `labor_fertig` INT DEFAULT NULL,
  `ergebnis` LONGTEXT,
  `akte` INT DEFAULT NULL,
  PRIMARY KEY (`id`)
);

CREATE TABLE IF NOT EXISTS `ds_polizei_einsatzlog` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `einsatz` INT NOT NULL,
  `titel` VARCHAR(150),
  `ort` VARCHAR(120),
  `daten` LONGTEXT,
  `erstellt_am` INT NOT NULL,
  `beendet_am` INT,
  PRIMARY KEY (`id`)
);

-- Dateiablage (Version 4)
CREATE TABLE IF NOT EXISTS `ds_polizei_ordner` (
  `id` INT NOT NULL AUTO_INCREMENT, `name` VARCHAR(60) NOT NULL, `icon` VARCHAR(40), `color` VARCHAR(10),
  `read_grade` INT NOT NULL DEFAULT 0, `write_grade` INT NOT NULL DEFAULT 0, `sort` INT NOT NULL DEFAULT 0,
  `erstellt_von` VARCHAR(100), `erstellt_am` INT, PRIMARY KEY (`id`)
);
CREATE TABLE IF NOT EXISTS `ds_polizei_dateien` (
  `id` INT NOT NULL AUTO_INCREMENT, `ordner` INT NOT NULL, `name` VARCHAR(80) NOT NULL, `inhalt` MEDIUMTEXT,
  `erstellt_von` VARCHAR(100), `erstellt_am` INT, `geaendert_von` VARCHAR(100), `geaendert_am` INT,
  PRIMARY KEY (`id`), KEY `ordner` (`ordner`)
);

-- Version 4.1: AFIS, Blitzer, Messungen
CREATE TABLE IF NOT EXISTS `ds_polizei_afis` (
  `identifier` VARCHAR(64) NOT NULL, `name` VARCHAR(100), `erfasst_von` VARCHAR(100), `erfasst_am` INT NOT NULL,
  `anzahl` INT NOT NULL DEFAULT 1, PRIMARY KEY (`identifier`)
);
CREATE TABLE IF NOT EXISTS `ds_polizei_blitzer` (
  `id` INT NOT NULL AUTO_INCREMENT, `name` VARCHAR(80), `x` FLOAT NOT NULL, `y` FLOAT NOT NULL, `z` FLOAT NOT NULL, `h` FLOAT NOT NULL,
  `tempo` INT NOT NULL, `aufgestellt_von` VARCHAR(100), `identifier` VARCHAR(64), `erstellt_am` INT NOT NULL, PRIMARY KEY (`id`)
);
CREATE TABLE IF NOT EXISTS `ds_polizei_messungen` (
  `id` INT NOT NULL AUTO_INCREMENT, `anlage` VARCHAR(16), `anlage_name` VARCHAR(80), `art` VARCHAR(12) NOT NULL DEFAULT 'blitzer',
  `ort` VARCHAR(120), `kennzeichen` VARCHAR(12), `modell` VARCHAR(60), `farbe` VARCHAR(30),
  `fahrer` VARCHAR(64), `fahrer_name` VARCHAR(100), `halter` VARCHAR(64), `halter_name` VARCHAR(100),
  `tempo` INT NOT NULL, `erlaubt` INT NOT NULL, `ueber` INT NOT NULL, `zeit` INT NOT NULL,
  `status` VARCHAR(12) NOT NULL DEFAULT 'offen', `betrag` INT DEFAULT NULL, `tatbestand` VARCHAR(150), `bearbeitet_von` VARCHAR(100),
  `seed` INT DEFAULT 0, PRIMARY KEY (`id`), KEY `zeit` (`zeit`), KEY `kennzeichen` (`kennzeichen`)
);

-- Ab 4.3: Waffenkammer und Dienstgarage (werden beim Start auch automatisch angelegt)
CREATE TABLE IF NOT EXISTS `ds_polizei_waffenkammer` (
    `id` INT NOT NULL AUTO_INCREMENT, `serial` VARCHAR(32) DEFAULT NULL, `waffe` VARCHAR(50) NOT NULL, `label` VARCHAR(80),
    `identifier` VARCHAR(64) NOT NULL, `name` VARCHAR(100), `callsign` VARCHAR(16),
    `ausgegeben` INT NOT NULL, `zurueck` INT DEFAULT NULL, `status` VARCHAR(16) NOT NULL DEFAULT 'ausgegeben', `vermerk` VARCHAR(255) DEFAULT NULL,
    PRIMARY KEY (`id`), UNIQUE KEY `serial` (`serial`), KEY `identifier` (`identifier`), KEY `status` (`status`)
);
CREATE TABLE IF NOT EXISTS `ds_polizei_garage_fahrzeuge` (
    `id` INT NOT NULL AUTO_INCREMENT, `model` VARCHAR(50) NOT NULL, `label` VARCHAR(80), `grade` INT NOT NULL DEFAULT 0,
    `livery` INT DEFAULT NULL, `extras` VARCHAR(120) DEFAULT NULL, `garage` VARCHAR(16) DEFAULT NULL, `sortierung` INT NOT NULL DEFAULT 0,
    PRIMARY KEY (`id`)
);
CREATE TABLE IF NOT EXISTS `ds_polizei_garagen` (
    `id` INT NOT NULL AUTO_INCREMENT, `label` VARCHAR(80) NOT NULL, `coords` VARCHAR(120) NOT NULL, `spawns` TEXT, `erstellt_von` VARCHAR(100),
    PRIMARY KEY (`id`)
);

-- ab 4.4: Fahrzeugortung (GPS-Sender)
CREATE TABLE IF NOT EXISTS `ds_polizei_gps` (
    `plate` VARCHAR(12) NOT NULL, `ausgebaut` TINYINT(1) NOT NULL DEFAULT 0, `ausgebaut_am` INT DEFAULT NULL,
    `ausgebaut_von` VARCHAR(64) DEFAULT NULL, `eingebaut_am` INT DEFAULT NULL,
    PRIMARY KEY (`plate`)
);
CREATE TABLE IF NOT EXISTS `ds_polizei_gps_log` (
    `id` INT NOT NULL AUTO_INCREMENT, `plate` VARCHAR(12) NOT NULL, `identifier` VARCHAR(64) NOT NULL,
    `name` VARCHAR(100), `zeit` INT NOT NULL, `ergebnis` VARCHAR(20) NOT NULL,
    PRIMARY KEY (`id`), KEY `plate` (`plate`)
);
