CREATE DATABASE IF NOT EXISTS Autohaus;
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
    Telefonnummer VARCHAR(20)
);

-- 3. Kampagne
CREATE TABLE Kampagne (
    KampagnenNr INT AUTO_INCREMENT PRIMARY KEY,
    Bezeichnung VARCHAR(100) NOT NULL,
    BudgetCHF DECIMAL(10,2) NOT NULL CHECK (BudgetCHF >= 0),
    Startdatum DATE NOT NULL,
    Enddatum DATE NOT NULL,
    FK_PersNr INT NOT NULL,
    FOREIGN KEY (FK_PersNr) REFERENCES Angestellter(PersNr),
    CONSTRAINT chk_kampagne_datum
    CHECK (Enddatum >= Startdatum)
);

-- 4. Bewirbt (M:N Beziehung)
CREATE TABLE Bewirbt (
    FK_ModellNr INT NOT NULL,
    FK_KampagnenNr INT NOT NULL,
    PRIMARY KEY (FK_ModellNr, FK_KampagnenNr),
    FOREIGN KEY (FK_ModellNr) REFERENCES Fahrzeugmodell(ModellNr),
    FOREIGN KEY (FK_KampagnenNr) REFERENCES Kampagne(KampagnenNr)
);

-- 5. Fahrzeug
CREATE TABLE Fahrzeug (
    FIN VARCHAR(17) PRIMARY KEY,
    Baujahr YEAR NOT NULL,
    Kilometerstand INT UNSIGNED NOT NULL,
    Treibstoffart VARCHAR(30) NOT NULL,
    LeistungKW INT UNSIGNED NOT NULL,
    Getriebeart VARCHAR(30) NOT NULL,
    FK_ModellNr INT NOT NULL,
    FOREIGN KEY (FK_ModellNr) REFERENCES Fahrzeugmodell(ModellNr)
);

-- 6. Lieferant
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
    EMail VARCHAR(100) NOT NULL, -- wollen wirs auf unique setzen oder möchten wirs erlauben
    Telefonnummer VARCHAR(20) NULL,
    Strasse VARCHAR(100) NOT NULL,
    Hausnummer VARCHAR(10) NOT NULL,
    PLZ VARCHAR(10) NOT NULL,
    Ort VARCHAR(50) NOT NULL
);

-- 8. Bestandsfall
CREATE TABLE Bestandsfall (
    FallNr INT AUTO_INCREMENT PRIMARY KEY,
    EingegangenAm DATETIME NOT NULL,
    EinkaufspreisCHF DECIMAL(10,2) NOT NULL CHECK (EinkaufspreisCHF >= 0),
    AngebotspreisCHF DECIMAL(10,2) NOT NULL CHECK (AngebotspreisCHF >= 0),
    FK_FIN VARCHAR(17) NOT NULL,
    FK_LieferantenNr INT,
    FK_KundenNr INT,
    FOREIGN KEY (FK_FIN) REFERENCES Fahrzeug(FIN),
    FOREIGN KEY (FK_LieferantenNr) REFERENCES Lieferant(LieferantenNr),
    FOREIGN KEY (FK_KundenNr) REFERENCES Kunde(KundenNr),
    CONSTRAINT chk_herkunft_xor
    CHECK ((FK_LieferantenNr IS NULL) <> (FK_KundenNr IS NULL))
);

-- 9. Zustandsbericht (Schwache Entität)
CREATE TABLE Zustandsbericht (
    FK_FallNr INT NOT NULL,
    BerichtNr INT UNSIGNED NOT NULL,
    GeprueftAm DATETIME NOT NULL,
    Ergebnis ENUM('ohne Beanstandung', 'Mängel festgestellt') NOT NULL,
    Befund TEXT NOT NULL,
    FK_PersNr INT NOT NULL,
    PRIMARY KEY (FK_FallNr, BerichtNr),
    FOREIGN KEY (FK_FallNr) REFERENCES Bestandsfall(FallNr),
    FOREIGN KEY (FK_PersNr) REFERENCES Angestellter(PersNr)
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
    FOREIGN KEY (FK_FallNr) REFERENCES Bestandsfall(FallNr),
    FOREIGN KEY (FK_KundenNr) REFERENCES Kunde(KundenNr),
    FOREIGN KEY (FK_PersNr) REFERENCES Angestellter(PersNr),
    CONSTRAINT chk_km CHECK (KmEnde >= KmStart),
    CONSTRAINT chk_zeit CHECK (EndeAm > StartAm)
);

-- 11. Kaufvertrag
CREATE TABLE Kaufvertrag (
    VertragsNr INT AUTO_INCREMENT PRIMARY KEY,
    AbgeschlossenAm DATETIME NOT NULL,
    FahrzeugpreisCHF DECIMAL(10,2) NOT NULL CHECK (FahrzeugpreisCHF >= 0),
    Zahlungsart VARCHAR(50) NOT NULL,
    FK_FallNr INT NOT NULL UNIQUE,
    FK_KundenNr INT NOT NULL,
    FK_PersNr INT NOT NULL,
    FOREIGN KEY (FK_FallNr) REFERENCES Bestandsfall(FallNr) ON DELETE CASCADE,
    FOREIGN KEY (FK_KundenNr) REFERENCES Kunde(KundenNr),
    FOREIGN KEY (FK_PersNr) REFERENCES Angestellter(PersNr)
);
