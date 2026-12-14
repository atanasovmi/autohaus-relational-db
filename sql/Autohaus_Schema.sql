-- ============================================================================
-- Autohaus Datenbank - SQL DDL Schema
-- Modul Datenbanktechnologien (HS26) - Gruppe 9
-- ============================================================================
-- Reihenfolge: zuerst dieses Skript, dann Autohaus_Testdaten.sql,
-- danach Autohaus_Abfragen.sql ausführen.
--
-- Hinweise zum Aufbau:
-- 1) Geldbeträge sind DECIMAL(10,2) NOT NULL mit benannten CHECK-Constraints
--    (>= 0). UNSIGNED ist bei DECIMAL seit MySQL 8.0.17 veraltet (Warning 1681).
-- 2) DROP DATABASE IF EXISTS steht oben, damit sich das Skript beim Testen
--    jederzeit neu ausführen lässt (im Betrieb würde man das weglassen).
-- 3) ON DELETE / ON UPDATE ist bei allen Foreign Keys festgelegt (RESTRICT bei
--    Belegen/Stammdaten, CASCADE nur bei Bewirbt und der schwachen Entität
--    Zustandsbericht).
-- 4) Am Schluss folgen 4 Sekundärindizes (Kap. 7), 1 Trigger (Kap. 9) und
--    1 View inkl. auskommentiertem Rechte-Beispiel (Kap. 10).
-- ============================================================================

DROP DATABASE IF EXISTS Autohaus;
CREATE DATABASE Autohaus;
USE Autohaus;

-- 1. Fahrzeugmodell
CREATE TABLE Fahrzeugmodell (
    ModellNr INT AUTO_INCREMENT PRIMARY KEY,
    Marke VARCHAR(50) NOT NULL,
    Bezeichnung VARCHAR(100) NOT NULL,
    Fahrzeugklasse VARCHAR(50) NOT NULL
);

-- 2. Angestellter
CREATE TABLE Angestellter (
    PersNr INT AUTO_INCREMENT PRIMARY KEY,
    Vorname VARCHAR(50) NOT NULL,
    Nachname VARCHAR(50) NOT NULL,
    Eintrittsdatum DATE NOT NULL,
    Telefonnummer VARCHAR(20) NULL
);

-- 3. Kampagne
CREATE TABLE Kampagne (
    KampagnenNr INT AUTO_INCREMENT PRIMARY KEY,
    Bezeichnung VARCHAR(100) NOT NULL,
    BudgetCHF DECIMAL(10,2) NOT NULL,
    Startdatum DATE NOT NULL,
    Enddatum DATE NOT NULL,
    FK_PersNr INT NOT NULL,
    FOREIGN KEY (FK_PersNr) REFERENCES Angestellter(PersNr)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT chk_kampagne_budget CHECK (BudgetCHF >= 0),
    CONSTRAINT chk_kampagne_datum CHECK (Enddatum >= Startdatum)
);

-- 4. Bewirbt (M:N Beziehung)
-- Reine Zuordnungstabelle: fällt ein Modell oder eine Kampagne weg, wird die Zuordnung mitgelöscht.
CREATE TABLE Bewirbt (
    FK_ModellNr INT NOT NULL,
    FK_KampagnenNr INT NOT NULL,
    PRIMARY KEY (FK_ModellNr, FK_KampagnenNr),
    FOREIGN KEY (FK_ModellNr) REFERENCES Fahrzeugmodell(ModellNr)
        ON DELETE CASCADE ON UPDATE RESTRICT,
    FOREIGN KEY (FK_KampagnenNr) REFERENCES Kampagne(KampagnenNr)
        ON DELETE CASCADE ON UPDATE RESTRICT
);

-- 5. Fahrzeug
CREATE TABLE Fahrzeug (
    FIN CHAR(17) PRIMARY KEY,
    Baujahr YEAR NOT NULL,
    Kilometerstand INT UNSIGNED NOT NULL,
    Treibstoffart VARCHAR(30) NOT NULL,
    LeistungKW INT UNSIGNED NOT NULL,
    Getriebeart VARCHAR(30) NOT NULL,
    FK_ModellNr INT NOT NULL,
    FOREIGN KEY (FK_ModellNr) REFERENCES Fahrzeugmodell(ModellNr)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT chk_fahrzeug_fin CHECK (CHAR_LENGTH(FIN) = 17)
);

-- 6. Lieferant
-- Hinweis zu 3NF: PLZ und Ort bleiben bewusst direkt in Lieferant und Kunde,
-- da sich PLZ/Ort kaum ändern und bei internationalen Adressen keine feste 1:1-Regel gilt (Kap. 3, Folien 43 & 45).
CREATE TABLE Lieferant (
    LieferantenNr INT AUTO_INCREMENT PRIMARY KEY,
    Firmenname VARCHAR(100) NOT NULL,
    Strasse VARCHAR(100) NOT NULL,
    Hausnummer VARCHAR(10) NOT NULL,
    PLZ VARCHAR(10) NOT NULL,
    Ort VARCHAR(50) NOT NULL,
    Telefonnummer VARCHAR(20) NULL
);

-- 7. Kunde
CREATE TABLE Kunde (
    KundenNr INT AUTO_INCREMENT PRIMARY KEY,
    Bezeichnung VARCHAR(100) NOT NULL,
    EMail VARCHAR(100) NOT NULL, -- bewusst nicht UNIQUE (z.B. gemeinsame Familien- oder info@-Firmenmail)
    Telefonnummer VARCHAR(20) NULL,
    Strasse VARCHAR(100) NOT NULL,
    Hausnummer VARCHAR(10) NOT NULL,
    PLZ VARCHAR(10) NOT NULL,
    Ort VARCHAR(50) NOT NULL
);

-- 8. Bestandsfall
-- Bei FK_FIN erlaubt ON UPDATE CASCADE das Korrigieren von Tippfehlern in der FIN.
-- Lieferant und Kunde stehen auf RESTRICT (auch wichtig wegen MySQL-Regel bei Spalten im CHECK).
CREATE TABLE Bestandsfall (
    FallNr INT AUTO_INCREMENT PRIMARY KEY,
    EingegangenAm DATETIME NOT NULL,
    EinkaufspreisCHF DECIMAL(10,2) NOT NULL,
    AngebotspreisCHF DECIMAL(10,2) NOT NULL,
    FK_FIN CHAR(17) NOT NULL,
    FK_LieferantenNr INT NULL,
    FK_KundenNr INT NULL,
    FOREIGN KEY (FK_FIN) REFERENCES Fahrzeug(FIN)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (FK_LieferantenNr) REFERENCES Lieferant(LieferantenNr)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    FOREIGN KEY (FK_KundenNr) REFERENCES Kunde(KundenNr)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT chk_einkaufspreis CHECK (EinkaufspreisCHF >= 0),
    CONSTRAINT chk_angebotspreis CHECK (AngebotspreisCHF >= 0),
    CONSTRAINT chk_herkunft_xor CHECK ((FK_LieferantenNr IS NULL) <> (FK_KundenNr IS NULL))
);

-- 9. Zustandsbericht (Schwache Entität)
-- Existenzabhängig vom Bestandsfall -> deshalb ON DELETE CASCADE bei FK_FallNr.
CREATE TABLE Zustandsbericht (
    FK_FallNr INT NOT NULL,
    BerichtNr INT UNSIGNED NOT NULL,
    GeprueftAm DATETIME NOT NULL,
    Ergebnis ENUM('Mängel festgestellt', 'ohne Beanstandung') NOT NULL,
    Befund TEXT NOT NULL,
    FK_PersNr INT NOT NULL,
    PRIMARY KEY (FK_FallNr, BerichtNr),
    FOREIGN KEY (FK_FallNr) REFERENCES Bestandsfall(FallNr)
        ON DELETE CASCADE ON UPDATE RESTRICT,
    FOREIGN KEY (FK_PersNr) REFERENCES Angestellter(PersNr)
        ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- 10. Probefahrt
CREATE TABLE Probefahrt (
    FahrtNr INT AUTO_INCREMENT PRIMARY KEY,
    StartAm DATETIME NOT NULL,
    EndeAm DATETIME NOT NULL,
    KmStart INT UNSIGNED NOT NULL,
    KmEnde INT UNSIGNED NOT NULL,
    FK_FallNr INT NOT NULL,
    FK_KundenNr INT NOT NULL,
    FK_PersNr INT NOT NULL,
    FOREIGN KEY (FK_FallNr) REFERENCES Bestandsfall(FallNr)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    FOREIGN KEY (FK_KundenNr) REFERENCES Kunde(KundenNr)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    FOREIGN KEY (FK_PersNr) REFERENCES Angestellter(PersNr)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT chk_km CHECK (KmEnde >= KmStart),
    CONSTRAINT chk_zeit CHECK (EndeAm > StartAm)
);

-- 11. Kaufvertrag
-- RESTRICT statt CASCADE: Ein abgeschlossener Kaufvertrag ist ein Beleg und darf nicht mitgelöscht werden.
CREATE TABLE Kaufvertrag (
    VertragsNr INT AUTO_INCREMENT PRIMARY KEY,
    AbgeschlossenAm DATETIME NOT NULL,
    FahrzeugpreisCHF DECIMAL(10,2) NOT NULL,
    Zahlungsart VARCHAR(50) NOT NULL,
    FK_FallNr INT NOT NULL,
    FK_KundenNr INT NOT NULL,
    FK_PersNr INT NOT NULL,
    FOREIGN KEY (FK_FallNr) REFERENCES Bestandsfall(FallNr)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    FOREIGN KEY (FK_KundenNr) REFERENCES Kunde(KundenNr)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    FOREIGN KEY (FK_PersNr) REFERENCES Angestellter(PersNr)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT uq_kaufvertrag_fall UNIQUE (FK_FallNr),
    CONSTRAINT chk_fahrzeugpreis CHECK (FahrzeugpreisCHF >= 0)
);

-- ============================================================================
-- Sekundärindizes für häufige Such- und Auswertungsabfragen (Kapitel 7)
-- ============================================================================
CREATE INDEX idx_fahrzeugmodell_marke ON Fahrzeugmodell(Marke);
CREATE INDEX idx_bestandsfall_eingang ON Bestandsfall(EingegangenAm);
CREATE INDEX idx_kaufvertrag_datum ON Kaufvertrag(AbgeschlossenAm);
CREATE INDEX idx_kampagne_zeitraum ON Kampagne(Startdatum, Enddatum);

-- ============================================================================
-- Trigger (Kapitel 9): Kilometerstand im Fahrzeug nach Probefahrt nachführen
-- Sobald eine Probefahrt eingetragen wird, zieht die Datenbank den Tachostand
-- beim zugehörigen Fahrzeug automatisch nach (sofern KmEnde höher ist).
-- ============================================================================
DELIMITER //
CREATE TRIGGER trg_probefahrt_kilometer
AFTER INSERT ON Probefahrt
FOR EACH ROW
BEGIN
    UPDATE Fahrzeug f
    JOIN Bestandsfall b ON b.FK_FIN = f.FIN
    SET f.Kilometerstand = NEW.KmEnde
    WHERE b.FallNr = NEW.FK_FallNr
      AND NEW.KmEnde > f.Kilometerstand;
END //
DELIMITER ;

-- ============================================================================
-- View & Berechtigungskonzept (Kapitel 10):
-- Berechnet das abgeleitete Attribut Status dynamisch und blendet den internen
-- EinkaufspreisCHF für den Verkauf aus.
-- ============================================================================
CREATE OR REPLACE VIEW v_Verkaufskatalog AS
SELECT
    b.FallNr,
    fm.Marke,
    fm.Bezeichnung AS Modell,
    fm.Fahrzeugklasse,
    f.FIN,
    f.Baujahr,
    f.Kilometerstand,
    f.Treibstoffart,
    f.LeistungKW,
    f.Getriebeart,
    b.AngebotspreisCHF,
    CASE
        WHEN k.VertragsNr IS NOT NULL THEN 'verkauft'
        ELSE 'verfügbar'
    END AS Status
FROM Bestandsfall b
JOIN Fahrzeug f ON f.FIN = b.FK_FIN
JOIN Fahrzeugmodell fm ON fm.ModellNr = f.FK_ModellNr
LEFT JOIN Kaufvertrag k ON k.FK_FallNr = b.FallNr;

-- Beispiel für die Rollenvergabe (bewusst auskommentiert, damit das Skript auf
-- jedem Testsystem auch ohne globale Benutzerrechte fehlerfrei durchläuft):
-- CREATE USER IF NOT EXISTS 'verkauf'@'localhost' IDENTIFIED BY 'Autohaus2026!';
-- GRANT SELECT ON Autohaus.v_Verkaufskatalog TO 'verkauf'@'localhost';
