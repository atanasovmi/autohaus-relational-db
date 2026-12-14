<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/fhnw-studierendenprojekt-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="assets/fhnw-studierendenprojekt-light.png">
  <img alt="FHNW Studierendenprojekt" src="assets/fhnw-studierendenprojekt-light.png" width="260">
</picture>

# Autohaus-Datenbank

*Konzeption, Normalisierung und Umsetzung einer relationalen MySQL-8.0-Datenbank für den Schweizer Fahrzeughandel.*

| | |
| :--- | :--- |
| **Hauptabgabe** | [`Projektdokumentation_AutohausDB_Gruppe9.pdf`](dokumentation/Projektdokumentation_AutohausDB_Gruppe9.pdf) *(40 Seiten — vollständige fachliche und technische Ausarbeitung)* |
| **Institution** | Fachhochschule Nordwestschweiz (FHNW), Hochschule für Wirtschaft, Olten |
| **Modul & Semester** | Datenbanktechnologien, HS26 *(Bachelor Wirtschaftsinformatik)* |
| **Autor:innen (Gruppe 9)** | Mihael Atanasov, Dimitrije Krstic, Asithan Supendran, Guilherme Vaz |
| **Dozent** | Dr. Marc Schaaf |
| **Umfang** | 11 Relationen (3NF) · 15 Fremdschlüssel · 9 Check-Constraints · 1 Trigger · 1 View · 8 Auswertungen |
| **Verifikation** | [![MySQL 8.0 CI](https://github.com/guixvaz/SQL-DB-Autohaendler-/actions/workflows/mysql-ci.yml/badge.svg)](.github/workflows/mysql-ci.yml) |

## Über das Projekt

Dieses Projekt dokumentiert und implementiert eine normalisierte relationale Datenbank für ein Schweizer Autohaus entlang des gesamten Fahrzeug-Lebenszyklus: vom Einkauf bei Lieferanten oder dem Eintausch durch Privat- und Firmenkunden über technische Zustandsprüfungen und Probefahrten bis zum Kaufvertrag sowie begleitenden Marketingkampagnen. Die vollständige theoretische Begründung, das Normalisierungsprotokoll und die Testauswertung sind in der Hauptabgabe ([`Projektdokumentation_AutohausDB_Gruppe9.pdf`](dokumentation/Projektdokumentation_AutohausDB_Gruppe9.pdf)) festgehalten; dieses Repository stellt die zugehörigen ausführbaren SQL-Skripte, die editierbare Modellquelle und eine automatisierte MySQL-8.0-Konsistenzprüfung bereit.

## Architektur & Datenmodell

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/architektur-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/architektur-light.svg">
  <img alt="Abb. I — Domänenarchitektur und Integritätsmechanik" src="assets/architektur-light.svg" width="100%">
</picture>

- **`Fahrzeug` ≠ `Bestandsfall`**: Physische Fahrzeugstammdaten (`FIN`, `CHAR(17)` nach ISO 3779) sind von einzelnen Handelsvorgängen getrennt, sodass Wiedereintausch und Mehrfachdurchläufe konfliktfrei abgebildet werden.
- **XOR-Herkunft (`chk_herkunft_xor`)**: Der Check-Constraint `(FK_LieferantenNr IS NULL) <> (FK_KundenNr IS NULL)` erzwingt bei jedem `Bestandsfall` exakt entweder Lieferant oder Eintauschkunde.
- **Schwacher Entitätstyp `Zustandsbericht`**: Existenzabhängig vom `Bestandsfall` mit zusammengesetztem Primärschlüssel `(FK_FallNr, BerichtNr)` und `ON DELETE CASCADE`.
- **Trigger `trg_probefahrt_kilometer`**: Nach `INSERT` auf `Probefahrt` führt der Trigger `Fahrzeug.Kilometerstand` automatisch nach, sofern `NEW.KmEnde` grösser als der bisherige Stand ist.
- **View `v_Verkaufskatalog`**: Leitet `Status` (`verkauft` / `verfügbar`) dynamisch über `LEFT JOIN Kaufvertrag` ab und blendet den internen `EinkaufspreisCHF` für den Verkauf aus.

[![Abb. 1 — Konzeptionelles ER-Modell in Chen-Notation](assets/er-modell-chen.png)](modell/Autohaus_ER_Modell.drawio)

*Abb. 1 der Projektdokumentation — Konzeptionelles ER-Modell in Chen-Notation (Klick öffnet die draw.io-Quelldatei).*

<details>
<summary>Relationales Modell mit Fremdschlüssel-Referenzen (3NF)</summary>

![Relationales Modell mit Fremdschlüssel-Referenzen](assets/relationales-modell.png)

</details>

<details>
<summary>Kompakte ER-Referenz (Mermaid)</summary>

```mermaid
erDiagram
    Fahrzeugmodell ||--o{ Fahrzeug : "spezifiziert"
    Fahrzeugmodell ||--o{ Bewirbt : "beworben in"
    Kampagne ||--o{ Bewirbt : "bewirbt"
    Angestellter ||--o{ Kampagne : "leitet"
    Fahrzeug ||--o{ Bestandsfall : "durchläuft"
    Lieferant ||--o{ Bestandsfall : "liefert (XOR)"
    Kunde ||--o{ Bestandsfall : "Eintausch (XOR)"
    Bestandsfall ||--o{ Zustandsbericht : "hat (schwach)"
    Angestellter ||--o{ Zustandsbericht : "prüft"
    Bestandsfall ||--o{ Probefahrt : "ermöglicht"
    Kunde ||--o{ Probefahrt : "fährt"
    Angestellter ||--o{ Probefahrt : "begleitet"
    Bestandsfall ||--o| Kaufvertrag : "schliesst ab"
    Kunde ||--o{ Kaufvertrag : "kauft"
    Angestellter ||--o{ Kaufvertrag : "verkauft"
```

</details>

<details>
<summary>Entwurfsentwicklung: Erster Whiteboard-Entwurf vom 1. Oktober 2026</summary>

![Erster Whiteboard-Entwurf vom 1. Oktober 2026](assets/erster-entwurf-whiteboard.png)

</details>

## Auswertungen & Kennzahlen

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/kennzahlen-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/kennzahlen-light.svg">
  <img alt="Abb. II — Empirische Auswertung des Testdatensatzes" src="assets/kennzahlen-light.svg" width="100%">
</picture>

<details>
<summary>Übersicht der 8 SQL-Auswertungsabfragen (<code>sql/Autohaus_Abfragen.sql</code>)</summary>

| # | Fragestellung | Zentrale SQL-Konzepte | Verifiziertes Resultat |
| :- | :--- | :--- | :--- |
| **Q1** | Kaufverträge & Umsatz pro Angestelltem | `JOIN`, `COUNT`, `SUM`, `GROUP BY` | Huber CHF 54'000 (2), Bianchi CHF 53'700 (2), Frei CHF 20'900 (1) |
| **Q2** | Bruttomarge pro Marke | `JOIN`, `ROUND`, `AVG`, `SUM` | VW 10'500, Tesla 6'500, Skoda 4'400, Toyota 4'200 (Total 25'600 / 19.9 %) |
| **Q3** | Beworbene Modelle & Leitung pro Kampagne | `LEFT JOIN`, `COUNT` | 3, 2, 2 und 0 Modelle (inkl. Kampagne ohne Modellzuordnung) |
| **Q4** | Fahrzeuge mit mehreren Zustandsberichten | `GROUP BY`, `HAVING COUNT > 1`, `MAX` | Toyota Corolla & BMW 3er Touring (je 2 Berichte) |
| **Q5** | Ø Standzeit bis Verkauf nach Fahrzeugklasse | `DATEDIFF`, `ROUND`, `AVG` | SUV 9.0 d, Kompaktklasse 15.5 d, Mittelklasse 17.5 d (Ø 15.0 d) |
| **Q6** | Liefervolumen & Verkaufsquote pro Lieferant | `JOIN`, `LEFT JOIN`, `SUM`, `COUNT` | 2/2, 2/1 und 1/0 Fahrzeuge (geliefert / verkauft) |
| **Q7** | Kunden über Ø-Vertragspreis (CHF 25'720) | `HAVING` mit Subquery `AVG` | Lara Meier (CHF 34'500), Bäckerei Studer GmbH (CHF 32'500) |
| **Q8** | Kampagnen-Budget vs. Umsatz im Zeitraum | `LEFT JOIN`, `BETWEEN`, `COALESCE` | Frühlingsaktion 2026 CHF 40'100, E-Mobilität CHF 34'500, übrige CHF 0 |

</details>

<details>
<summary>Prüfmatrix der Konsistenzbedingungen (Anhang C / Tabelle 5)</summary>

| Prüfung | Getesteter Mechanismus | Erwartetes Resultat / Error-Code |
| :--- | :--- | :--- |
| **1a / 1b** | `chk_herkunft_xor` (beide FKs gesetzt / beide `NULL`) | Abgewiesen (`3819`) |
| **2** | `chk_fahrzeug_fin` (16-stellige FIN) | Abgewiesen (`3819`) |
| **3** | `uq_kaufvertrag_fall` (doppelter Kaufvertrag auf `FallNr 1`) | Abgewiesen (`1062`) |
| **4** | `chk_einkaufspreis` (`EinkaufspreisCHF = -1`) | Abgewiesen (`3819`) |
| **5 / 6** | `chk_km` (`KmEnde < KmStart`) & `chk_zeit` (`EndeAm < StartAm`) | Abgewiesen (`3819`) |
| **7** | `chk_kampagne_datum` (`Enddatum < Startdatum`) | Abgewiesen (`3819`) |
| **8** | Fremdschlüssel auf `Kaufvertrag` (unbekannte `KundenNr 99`) | Abgewiesen (`1452`) |
| **9** | `ON DELETE RESTRICT` (Löschen von `Kunde 3`) | Abgewiesen (`1451`) |
| **10** | Ungültiger `ENUM`-Wert (`'gut'` in `Zustandsbericht`) | Abgewiesen (`1265`) |
| **Trigger & View** | `trg_probefahrt_kilometer` & `v_Verkaufskatalog` | `45'200 → 45'247 km`; `5 verkauft / 3 verfügbar` (ohne `EinkaufspreisCHF`) |

</details>

## Reproduzierbarkeit & Aufbau

Ausführung direkt über die MySQL-8.0-CLI ([`sql/Autohaus_Schema.sql`](sql/Autohaus_Schema.sql) → [`sql/Autohaus_Testdaten.sql`](sql/Autohaus_Testdaten.sql) → [`sql/Autohaus_Abfragen.sql`](sql/Autohaus_Abfragen.sql)) oder alternativ mit `docker compose up -d` gemäss [`docker-compose.yml`](docker-compose.yml):

```bash
mysql -u root -p < sql/Autohaus_Schema.sql
mysql -u root -p < sql/Autohaus_Testdaten.sql
mysql -u root -p < sql/Autohaus_Abfragen.sql
```

Sämtliche Konsistenzbedingungen, Trigger-, View- und Abfrageprüfungen sind in [`tests/test_konsistenz.sh`](tests/test_konsistenz.sh) automatisiert und laufen bei jedem Push über [`.github/workflows/mysql-ci.yml`](.github/workflows/mysql-ci.yml).

```text
├── dokumentation/   # Projektdokumentation_AutohausDB_Gruppe9.pdf (Hauptabgabe)
├── sql/             # Autohaus_Schema.sql, Autohaus_Testdaten.sql, Autohaus_Abfragen.sql
├── modell/          # Autohaus_ER_Modell.drawio
├── tests/           # test_konsistenz.sh (Konsistenz-, Trigger-, View- & Abfragetests)
├── assets/          # FHNW-Signet, Editorial-Grafiken (Light/Dark) und Modelldiagramme
└── docker-compose.yml · .github/workflows/mysql-ci.yml · CITATION.cff · LICENSE
```

---
*Lizenzhinweis: [`LICENSE`](LICENSE) (MIT für SQL, Skripte & Tooling; Dokumentation und FHNW-Signet vorbehalten) · Zitation: [`CITATION.cff`](CITATION.cff) (zitierfähig über GitHub «Cite this repository»).*
