<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/fhnw-studierendenprojekt-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="assets/fhnw-studierendenprojekt-light.png">
  <img alt="FHNW Studierendenprojekt" src="assets/fhnw-studierendenprojekt-light.png" width="320">
</picture>

<br><br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/hero-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/hero-light.svg">
  <img alt="Autohaus DB – Relationale MySQL 8.0 Datenbank" src="assets/hero-light.svg" width="100%">
</picture>

[![MySQL 8.0 CI](https://github.com/guixvaz/SQL-DB-Autohaendler-/actions/workflows/mysql-ci.yml/badge.svg)](.github/workflows/mysql-ci.yml)
![MySQL 8.0](https://img.shields.io/badge/MySQL-8.0-4479A1?style=flat-square&logo=mysql&logoColor=white)
![11 Tabellen · 3NF](https://img.shields.io/badge/Schema-11%20Tabellen%20%C2%B7%203NF-1F2937?style=flat-square)
![FHNW HSW · HS26](https://img.shields.io/badge/FHNW%20HSW-HS26-FDE70E?style=flat-square&labelColor=111111)
[![Projektdokumentation PDF](https://img.shields.io/badge/Hauptabgabe-Projektdokumentation%20(PDF)-111111?style=flat-square&logo=adobeacrobatreader&logoColor=FDE70E)](dokumentation/Projektdokumentation_AutohausDB_Gruppe9.pdf)

</div>

## Kurzübersicht & Hauptdokumentation

Dieses Repository enthält das relationale Datenbanksystem für ein Schweizer Autohaus im Rahmen des Moduls *Datenbanktechnologien* (HS26). Abgebildet wird der vollständige Fahrzeug-Lebenszyklus vom Einkauf bei Lieferanten oder Eintausch von Kunden über technische Zustandsprüfungen und Probefahrten bis zum Kaufvertrag sowie begleitende Marketingkampagnen.

> [!IMPORTANT]
> **Hauptabgabe:** Die vollständige fachliche und technische Ausarbeitung (40 Seiten) befindet sich in [`dokumentation/Projektdokumentation_AutohausDB_Gruppe9.pdf`](dokumentation/Projektdokumentation_AutohausDB_Gruppe9.pdf). Dieses Repository dient als ausführbare Begleitumgebung für Schema, Testdaten, Auswertungen und Konsistenztests.

Für die direkte Exploration im Browser ohne lokale Installation steht ein interaktiver SQL-Playground unter [docs/index.html](docs/index.html) bzw. über GitHub Pages bereit: **https://guixvaz.github.io/SQL-DB-Autohaendler-/**

## Architektur & Entwurfsentscheidungen

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/lifecycle-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/lifecycle-light.svg">
  <img alt="Architektur und Fahrzeug-Lebenszyklus der Autohaus-Datenbank" src="assets/lifecycle-light.svg" width="100%">
</picture>

- **`Fahrzeug` != `Bestandsfall`**: Trennung von physischem Fahrzeug (`FIN`, `CHAR(17)` gemäss ISO 3779) und einzelnen Handelsvorgängen ermöglicht sauberen Wiedereintausch ohne Datenkonflikte.
- **XOR-Herkunft (`Lieferant` ⊕ `Kunde`)**: Der Check-Constraint `chk_herkunft_xor` (`(FK_LieferantenNr IS NULL) <> (FK_KundenNr IS NULL)`) erzwingt exakt einen Herkunftsnachweis.
- **Schwacher Entitätstyp `Zustandsbericht`**: Existenzabhängig vom `Bestandsfall` mit zusammengesetztem Primärschlüssel `(FK_FallNr, BerichtNr)` und `ON DELETE CASCADE`.
- **Trigger `trg_probefahrt_kilometer`**: Nach `INSERT` auf `Probefahrt` zieht der Trigger `Fahrzeug.Kilometerstand` automatisch nach, sofern `KmEnde` grösser als der aktuelle Stand ist.
- **View `v_Verkaufskatalog`**: Leitet den `Status` (`verkauft` / `verfügbar`) dynamisch per `LEFT JOIN Kaufvertrag` ab und blendet den internen `EinkaufspreisCHF` für den Verkauf aus.

## Datenmodell

[![ER-Modell in Chen-Notation (klicken für draw.io-Quelldatei)](assets/er-modell-chen.png)](modell/Autohaus_ER_Modell.drawio)

*Vorschau des konzeptionellen ER-Modells in Chen-Notation — Klick auf das Diagramm führt zur Quelldatei [`modell/Autohaus_ER_Modell.drawio`](modell/Autohaus_ER_Modell.drawio).*

<details>
<summary>Relationales Modell mit Referenzen (3NF)</summary>

<br>

![Relationales Modell mit Referenzen](assets/relationales-modell.png)

</details>

<details>
<summary>Kompaktes Mermaid-ER-Diagramm (alle 11 Tabellen &amp; 15 Fremdschlüssel)</summary>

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
<summary>Modell-Evolution: Erster Whiteboard-Entwurf (1. Okt. 2026) → Finales Modell</summary>

Vom ersten Whiteboard-Entwurf (1. Oktober 2026) über die Normalisierung in die 3. Normalform (Auftrennung von `Fahrzeugmodell`, `Fahrzeug` und `Bestandsfall`, Einführung der XOR-Herkunft und des schwachen Entitätstyps `Zustandsbericht`) bis zum finalen MySQL-8.0-Schema:

![Erster Whiteboard-Entwurf vom 1. Oktober 2026](assets/erster-entwurf-whiteboard.png)

</details>

## Auswertungen & Kennzahlen

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/analytics-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/analytics-light.svg">
  <img alt="Kennzahlen und Auswertungen aus den 8 SQL-Abfragen" src="assets/analytics-light.svg" width="100%">
</picture>

<details>
<summary>Übersicht aller 8 Auswertungsabfragen in sql/Autohaus_Abfragen.sql</summary>

| # | Fragestellung | Zentrale SQL-Konzepte | Verifiziertes Resultat (Testdaten) |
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

Alle Abfragen sind in [`sql/Autohaus_Abfragen.sql`](sql/Autohaus_Abfragen.sql) dokumentiert und basieren auf [`sql/Autohaus_Schema.sql`](sql/Autohaus_Schema.sql) sowie [`sql/Autohaus_Testdaten.sql`](sql/Autohaus_Testdaten.sql).

## Schnellstart & Verifikation

**Mit Docker Compose** (startet MySQL 8.0 gemäss [`docker-compose.yml`](docker-compose.yml) und lädt Schema sowie Testdaten automatisch):

```bash
docker compose up -d
```

**Direkt über die MySQL CLI** (Ausführungsreihenfolge einhalten):

```bash
mysql -u root -p < sql/Autohaus_Schema.sql
mysql -u root -p < sql/Autohaus_Testdaten.sql
mysql -u root -p < sql/Autohaus_Abfragen.sql
```

**Automatisierte Konsistenz- & CI-Prüfung:** [`tests/test_konsistenz.sh`](tests/test_konsistenz.sh) verifiziert sämtliche 10 Negativtests (MySQL-Fehlercodes `3819`, `1062`, `1452`, `1451`, `1265`), den Trigger `trg_probefahrt_kilometer`, die View `v_Verkaufskatalog` sowie alle 8 Abfragen. Jeder Push und Pull Request durchläuft diese Prüfung in [`.github/workflows/mysql-ci.yml`](.github/workflows/mysql-ci.yml).

```text
├── dokumentation/   # Projektdokumentation_AutohausDB_Gruppe9.pdf (Hauptabgabe)
├── sql/             # Autohaus_Schema.sql, Autohaus_Testdaten.sql, Autohaus_Abfragen.sql
├── modell/          # Autohaus_ER_Modell.drawio
├── tests/           # test_konsistenz.sh (Constraints, Trigger, View, 8 Queries)
├── docs/            # index.html (Interaktiver Browser-SQL-Playground)
├── assets/          # Logos, SVG-Grafiken (Light/Dark) und Modelldiagramme
└── docker-compose.yml · .github/workflows/mysql-ci.yml · LICENSE
```

## Projektkontext & Team

| Rolle / Angabe | Details |
| :--- | :--- |
| **Autor:innen** | Mihael Atanasov, Dimitrije Krstic, Asithan Supendran, Guilherme Vaz |
| **Dozent** | Dr. Marc Schaaf |
| **Modul** | Datenbanktechnologien, HS26 |
| **Studiengang** | Bachelor Wirtschaftsinformatik, Fachhochschule Nordwestschweiz (FHNW), Olten |
| **Lizenz** | [`LICENSE`](LICENSE) (MIT für SQL, Skripte & Tooling; Dokumentation und FHNW-Branding vorbehalten) |
