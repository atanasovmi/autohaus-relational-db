-- =====================================================================
-- Testdaten für die Datenbank «Autohaus»
-- Zuerst Autohaus_Schema.sql ausführen, danach diese Datei.
-- =====================================================================
USE Autohaus;
SET NAMES utf8mb4;

-- 1. Fahrzeugmodell
INSERT INTO Fahrzeugmodell (ModellNr, Marke, Bezeichnung, Fahrzeugklasse) VALUES
(1, 'VW',            'Golf',          'Kompaktklasse'),
(2, 'VW',            'Tiguan',        'SUV'),
(3, 'Toyota',        'Corolla',       'Kompaktklasse'),
(4, 'BMW',           '3er Touring',   'Mittelklasse'),
(5, 'Skoda',         'Octavia Combi', 'Mittelklasse'),
(6, 'Tesla',         'Model 3',       'Mittelklasse'),
(7, 'Mercedes-Benz', 'A-Klasse',      'Kompaktklasse');

-- 2. Angestellter
--    (PersNr 4 ohne Telefonnummer -> NULL)
INSERT INTO Angestellter (PersNr, Vorname, Nachname, Eintrittsdatum, Telefonnummer) VALUES
(1, 'Marco',  'Bianchi', '2015-04-01', '062 123 45 01'),
(2, 'Sandra', 'Huber',   '2018-08-15', '062 123 45 02'),
(3, 'Luca',   'Frei',    '2020-02-01', '062 123 45 03'),
(4, 'Nadine', 'Steiner', '2022-09-01', NULL),
(5, 'Reto',   'Gerber',  '2024-03-01', '062 123 45 05');

-- 3. Kampagne
--    (KampagnenNr 4 bewirbt noch kein Modell)
INSERT INTO Kampagne (KampagnenNr, Bezeichnung, BudgetCHF, Startdatum, Enddatum, FK_PersNr) VALUES
(1, 'Frühlingsaktion 2026',   15000.00, '2026-03-01', '2026-04-30', 2),
(2, 'E-Mobilitäts-Wochen',     8000.00, '2026-06-01', '2026-06-30', 3),
(3, 'SUV-Herbst',             12000.00, '2026-09-15', '2026-10-31', 2),
(4, 'Jahresend-Rabatt',        5000.00, '2026-12-01', '2026-12-31', 1);

-- 4. Bewirbt (M:N)
INSERT INTO Bewirbt (FK_ModellNr, FK_KampagnenNr) VALUES
(1, 1),
(3, 1),
(5, 1),
(6, 2),
(3, 2),
(2, 3),
(4, 3);

-- 5. Fahrzeug (FIN = genau 17 Zeichen)
INSERT INTO Fahrzeug (FIN, Baujahr, Kilometerstand, Treibstoffart, LeistungKW, Getriebeart, FK_ModellNr) VALUES
('WVWZZZCDZMW123456', 2021, 45200, 'Benzin',  110, 'Manuell',   1),
('WVGZZZ5NZNW234567', 2022, 31000, 'Diesel',  147, 'Automatik', 2),
('SB1ZS3JE70E345678', 2020, 62000, 'Hybrid',   90, 'Automatik', 3),
('WBA5R11050FH45678', 2019, 88000, 'Diesel',  140, 'Automatik', 4),
('TMBJJ7NX6MY567890', 2021, 54000, 'Benzin',  110, 'Automatik', 5),
('5YJ3E7EB1NF678901', 2022, 27500, 'Elektro', 239, 'Automatik', 6),
('WVWZZZAUZLW789012', 2020, 97000, 'Diesel',   85, 'Manuell',   1),
('TMBJG9NE8L0890123', 2020, 71000, 'Diesel',  110, 'Manuell',   5);

-- 6. Lieferant
INSERT INTO Lieferant (LieferantenNr, Firmenname, Strasse, Hausnummer, PLZ, Ort, Telefonnummer) VALUES
(1, 'Auto Import Mittelland AG',       'Industriestrasse', '12',  '4600', 'Olten',    '062 200 10 10'),
(2, 'Leasing-Rückläufer Schweiz GmbH', 'Hardturmstrasse',  '135', '8005', 'Zürich',   '044 300 20 20'),
(3, 'Garage Jura Occasionen AG',       'Bielstrasse',      '7a',  '2540', 'Grenchen', NULL);

-- 7. Kunde (Privatpersonen und eine Firma)
--    (KundenNr 7 hat weder Probefahrt noch Kauf noch Eintausch)
INSERT INTO Kunde (KundenNr, Bezeichnung, EMail, Telefonnummer, Strasse, Hausnummer, PLZ, Ort) VALUES
(1, 'Lara Meier',           'lara.meier@example.ch',    '079 111 22 33', 'Baslerstrasse',   '45', '4600', 'Olten'),
(2, 'Jonas Keller',         'jonas.keller@example.ch',  '078 222 33 44', 'Hauptgasse',      '3',  '4500', 'Solothurn'),
(3, 'Selina Brunner',       'selina.brunner@example.ch','076 333 44 55', 'Bahnhofstrasse',  '18', '5000', 'Aarau'),
(4, 'Bäckerei Studer GmbH', 'info@baeckerei-studer.ch', '062 444 55 66', 'Dorfstrasse',     '21', '4632', 'Trimbach'),
(5, 'Thomas Widmer',        'thomas.widmer@example.ch', '079 555 66 77', 'Aarauerstrasse',  '90', '4600', 'Olten'),
(6, 'Elena Rossi',          'elena.rossi@example.ch',   NULL,            'Seefeldstrasse',  '5',  '6006', 'Luzern'),
(7, 'Fabian Koch',          'fabian.koch@example.ch',   '077 777 88 99', 'Feldweg',         '2',  '4702', 'Oensingen');

-- 8. Bestandsfall
--    XOR-Regel: entweder FK_LieferantenNr ODER FK_KundenNr (Eintausch), nie beides
INSERT INTO Bestandsfall (FallNr, EingegangenAm, EinkaufspreisCHF, AngebotspreisCHF, FK_FIN, FK_LieferantenNr, FK_KundenNr) VALUES
(1, '2026-01-12 09:30:00', 17500.00, 21900.00, 'WVWZZZCDZMW123456', 1,    NULL),
(2, '2026-02-03 14:00:00', 26000.00, 32900.00, 'WVGZZZ5NZNW234567', 2,    NULL),
(3, '2026-02-20 10:15:00', 15000.00, 19500.00, 'SB1ZS3JE70E345678', NULL, 2),
(4, '2026-03-05 11:00:00', 18500.00, 23900.00, 'WBA5R11050FH45678', 1,    NULL),
(5, '2026-04-10 08:45:00', 16500.00, 20900.00, 'TMBJJ7NX6MY567890', NULL, 4),
(6, '2026-05-18 16:20:00', 28000.00, 34500.00, '5YJ3E7EB1NF678901', 2,    NULL),
(7, '2026-07-01 09:00:00',  9000.00, 12500.00, 'WVWZZZAUZLW789012', NULL, 5),
(8, '2026-09-14 13:30:00', 12500.00, 16900.00, 'TMBJG9NE8L0890123', 3,    NULL);

-- 9. Zustandsbericht (schwache Entität: BerichtNr zählt pro Fall hoch)
INSERT INTO Zustandsbericht (FK_FallNr, BerichtNr, GeprueftAm, Ergebnis, Befund, FK_PersNr) VALUES
(1, 1, '2026-01-13 10:00:00', 'ohne Beanstandung',   'Fahrzeug in gepflegtem Zustand, Service aktuell.',            3),
(2, 1, '2026-02-04 09:00:00', 'ohne Beanstandung',   'Keine Mängel, Reifen neuwertig.',                             3),
(3, 1, '2026-02-21 08:30:00', 'Mängel festgestellt', 'Bremsbeläge vorne verschlissen.',                             4),
(3, 2, '2026-02-28 15:00:00', 'ohne Beanstandung',   'Bremsbeläge ersetzt, Nachkontrolle in Ordnung.',              4),
(4, 1, '2026-03-06 10:30:00', 'Mängel festgestellt', 'Steinschlag in der Windschutzscheibe.',                       5),
(4, 2, '2026-03-12 14:00:00', 'ohne Beanstandung',   'Windschutzscheibe ersetzt.',                                  5),
(5, 1, '2026-04-11 09:15:00', 'ohne Beanstandung',   'Kleine Kratzer an der Stossstange, kosmetisch.',              3),
(6, 1, '2026-05-19 11:00:00', 'ohne Beanstandung',   'Batteriezustand 94 %, keine Mängel.',                         4),
(7, 1, '2026-07-02 13:45:00', 'Mängel festgestellt', 'Rost am Radlauf hinten links, Kupplung rutscht leicht.',      3),
(8, 1, '2026-09-15 10:00:00', 'ohne Beanstandung',   'Fahrzeug fahrbereit, Inspektion in 5000 km fällig.',          5);

-- 10. Probefahrt (KmEnde >= KmStart, EndeAm > StartAm)
INSERT INTO Probefahrt (FahrtNr, StartAm, EndeAm, KmStart, KmEnde, FK_FallNr, FK_KundenNr, FK_PersNr) VALUES
(1, '2026-01-20 15:00:00', '2026-01-20 15:45:00', 45200, 45228, 1, 1, 1),
(2, '2026-01-24 10:00:00', '2026-01-24 10:30:00', 45228, 45247, 1, 3, 2),
(3, '2026-02-10 13:00:00', '2026-02-10 14:00:00', 31000, 31052, 2, 4, 2),
(4, '2026-03-07 09:30:00', '2026-03-07 10:00:00', 62000, 62018, 3, 6, 1),
(5, '2026-03-20 16:00:00', '2026-03-20 16:30:00', 88000, 88021, 4, 2, 2),
(6, '2026-05-25 17:00:00', '2026-05-25 17:40:00', 27500, 27541, 6, 1, 3),
(7, '2026-05-30 11:00:00', '2026-05-30 11:45:00', 27541, 27580, 6, 5, 1);

-- 11. Kaufvertrag (pro Bestandsfall höchstens ein Vertrag, FK_FallNr ist UNIQUE)
--     Fälle 4, 7 und 8 sind noch nicht verkauft
INSERT INTO Kaufvertrag (VertragsNr, AbgeschlossenAm, FahrzeugpreisCHF, Zahlungsart, FK_FallNr, FK_KundenNr, FK_PersNr) VALUES
(1, '2026-01-26 14:30:00', 21500.00, 'Barzahlung',  1, 3, 2),
(2, '2026-02-12 11:00:00', 32500.00, 'Leasing',     2, 4, 2),
(3, '2026-03-09 15:00:00', 19200.00, 'Ratenzahlung',3, 6, 1),
(4, '2026-04-30 16:00:00', 20900.00, 'Überweisung', 5, 2, 3),
(5, '2026-06-02 10:00:00', 34500.00, 'Überweisung', 6, 1, 1);
