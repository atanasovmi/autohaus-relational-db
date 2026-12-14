-- =====================================================================
-- SQL-Abfragen für die Datenbank «Autohaus»
-- Zuerst Autohaus_Schema.sql und Autohaus_Testdaten.sql ausführen.
-- =====================================================================
USE Autohaus;

-- Query 1 für Fragestellung: Wie viele Kaufverträge hat jeder Angestellte abgeschlossen und wie viel Umsatz hat er damit gemacht?

SELECT
    a.Vorname,
    a.Nachname,
    COUNT(k.VertragsNr) AS AnzahlVertraege,
    SUM(k.FahrzeugpreisCHF) AS UmsatzCHF
FROM Angestellter a
JOIN Kaufvertrag k
    ON a.PersNr = k.FK_PersNr
GROUP BY a.PersNr, a.Vorname, a.Nachname
ORDER BY UmsatzCHF DESC;

-- Query 2 für Fragestellung: Wie viel Marge (Verkaufspreis minus Einkaufspreis) macht das Autohaus pro Marke?

SELECT
    fm.Marke,
    COUNT(k.VertragsNr) AS AnzahlVerkauft,
    ROUND(AVG(k.FahrzeugpreisCHF - b.EinkaufspreisCHF), 2) AS MargeDurchschnittCHF,
    SUM(k.FahrzeugpreisCHF - b.EinkaufspreisCHF) AS MargeTotalCHF
FROM Kaufvertrag k
JOIN Bestandsfall b
    ON k.FK_FallNr = b.FallNr
JOIN Fahrzeug f
    ON b.FK_FIN = f.FIN
JOIN Fahrzeugmodell fm
    ON f.FK_ModellNr = fm.ModellNr
GROUP BY fm.Marke
ORDER BY MargeTotalCHF DESC;

-- Query 3 für Fragestellung: Wie viele Modelle bewirbt jede Kampagne und wer ist dafür verantwortlich?

SELECT
    ka.Bezeichnung AS Kampagne,
    a.Vorname,
    a.Nachname,
    COUNT(bw.FK_ModellNr) AS AnzahlModelle
FROM Kampagne ka
JOIN Angestellter a
    ON ka.FK_PersNr = a.PersNr
LEFT JOIN Bewirbt bw
    ON ka.KampagnenNr = bw.FK_KampagnenNr
GROUP BY ka.KampagnenNr, ka.Bezeichnung, a.Vorname, a.Nachname
ORDER BY AnzahlModelle DESC, ka.Bezeichnung;

-- Query 4 für Fragestellung: Welche Fahrzeuge im Bestand haben mehr als einen Zustandsbericht und wann war der letzte?

SELECT
    fm.Marke,
    fm.Bezeichnung AS Modell,
    f.FIN,
    COUNT(z.BerichtNr) AS AnzahlBerichte,
    MAX(z.GeprueftAm) AS LetzterBericht
FROM Zustandsbericht z
JOIN Bestandsfall b
    ON z.FK_FallNr = b.FallNr
JOIN Fahrzeug f
    ON b.FK_FIN = f.FIN
JOIN Fahrzeugmodell fm
    ON f.FK_ModellNr = fm.ModellNr
GROUP BY b.FallNr, fm.Marke, fm.Bezeichnung, f.FIN
HAVING COUNT(z.BerichtNr) > 1
ORDER BY LetzterBericht;

-- Query 5 für Fragestellung: Wie viele Tage steht ein Fahrzeug pro Fahrzeugklasse im Durchschnitt im Autohaus, bis es verkauft ist?

SELECT
    fm.Fahrzeugklasse,
    COUNT(k.VertragsNr) AS AnzahlVerkauft,
    ROUND(AVG(DATEDIFF(k.AbgeschlossenAm, b.EingegangenAm)), 1) AS StandzeitTage
FROM Kaufvertrag k
JOIN Bestandsfall b
    ON k.FK_FallNr = b.FallNr
JOIN Fahrzeug f
    ON b.FK_FIN = f.FIN
JOIN Fahrzeugmodell fm
    ON f.FK_ModellNr = fm.ModellNr
GROUP BY fm.Fahrzeugklasse
ORDER BY StandzeitTage;

-- Query 6 für Fragestellung: Wie viele Fahrzeuge hat jeder Lieferant geliefert, wie viel wurde dafür bezahlt und wie viele davon sind schon verkauft?

SELECT
    l.Firmenname,
    COUNT(b.FallNr) AS AnzahlGeliefert,
    SUM(b.EinkaufspreisCHF) AS EinkaufTotalCHF,
    COUNT(k.VertragsNr) AS AnzahlVerkauft
FROM Lieferant l
JOIN Bestandsfall b
    ON l.LieferantenNr = b.FK_LieferantenNr
LEFT JOIN Kaufvertrag k
    ON b.FallNr = k.FK_FallNr
GROUP BY l.LieferantenNr, l.Firmenname
ORDER BY EinkaufTotalCHF DESC;

-- Query 7 für Fragestellung: Welche Kunden haben insgesamt mehr ausgegeben, als ein Kaufvertrag im Durchschnitt kostet?

SELECT
    ku.Bezeichnung AS Kunde,
    COUNT(k.VertragsNr) AS AnzahlKaeufe,
    SUM(k.FahrzeugpreisCHF) AS AusgabenCHF
FROM Kunde ku
JOIN Kaufvertrag k
    ON ku.KundenNr = k.FK_KundenNr
GROUP BY ku.KundenNr, ku.Bezeichnung
HAVING SUM(k.FahrzeugpreisCHF) > (
    SELECT AVG(FahrzeugpreisCHF) FROM Kaufvertrag
)
ORDER BY AusgabenCHF DESC;

-- Query 8 für Fragestellung: Wie viele Fahrzeuge der beworbenen Modelle wurden während der Laufzeit einer Kampagne verkauft und wie viel Umsatz gab das?

SELECT
    ka.Bezeichnung AS Kampagne,
    ka.BudgetCHF,
    COUNT(k.VertragsNr) AS AnzahlVerkauft,
    COALESCE(SUM(k.FahrzeugpreisCHF), 0) AS UmsatzCHF
FROM Kampagne ka
LEFT JOIN Bewirbt bw
    ON ka.KampagnenNr = bw.FK_KampagnenNr
LEFT JOIN Fahrzeug f
    ON bw.FK_ModellNr = f.FK_ModellNr
LEFT JOIN Bestandsfall b
    ON f.FIN = b.FK_FIN
LEFT JOIN Kaufvertrag k
    ON b.FallNr = k.FK_FallNr
    AND DATE(k.AbgeschlossenAm) BETWEEN ka.Startdatum AND ka.Enddatum
GROUP BY ka.KampagnenNr, ka.Bezeichnung, ka.BudgetCHF
ORDER BY UmsatzCHF DESC, ka.Bezeichnung;
