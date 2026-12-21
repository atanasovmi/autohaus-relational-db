<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/fhnw-studierendenprojekt-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="assets/fhnw-studierendenprojekt-light.png">
  <img alt="FHNW Student Project" src="assets/fhnw-studierendenprojekt-light.png" width="250">
</picture>

# Autohaus Relational Database

*Conceptual ER modeling, 3NF relational schema design, and MySQL 8.0 implementation for a Swiss car dealership.*

| | |
| :--- | :--- |
| **Report** | [`Projektdokumentation_AutohausDB_Gruppe9.pdf`](dokumentation/Projektdokumentation_AutohausDB_Gruppe9.pdf) *(German, 40 pp. + front matter)* |
| **Course** | Database Technologies (`Datenbanktechnologien`), HS26 · FHNW School of Business, Olten |
| **Authors (Group 9)** | Mihael Atanasov, Dimitrije Krstic, Asithan Supendran, Guilherme Vaz |
| **Lecturer** | Dr. Marc Schaaf |
| **Schema Scope** | 11 tables (3NF) · 15 foreign keys · 9 `CHECK` constraints · 1 `UNIQUE` constraint · 4 indexes · 1 trigger · 1 view |
| **Verification** | [![MySQL 8.0 CI](https://github.com/atanasovmi/autohaus-relational-db/actions/workflows/mysql-ci.yml/badge.svg)](https://github.com/atanasovmi/autohaus-relational-db/actions/workflows/mysql-ci.yml) |

## Overview

This repository contains the MySQL 8.0 database implementation, editable draw.io ER model, automated integrity test suite, and graded academic report for the FHNW *Database Technologies* semester project. It models the end-to-end vehicle lifecycle of a car dealership—intake from suppliers or customer trade-ins, technical inspections, test drives, sales contracts, and marketing campaigns—in Third Normal Form (3NF).

> *Note: The five core submission artifacts (`sql/`, `modell/`, `dokumentation/`) retain their original German identifiers and text to match the graded hand-in verbatim.*

## Data Model

[![Conceptual ER Model in Chen notation](assets/er-modell-chen.png)](modell/Autohaus_ER_Modell.drawio)

*Figure 1 — Conceptual ER model in Chen notation (click to open the editable [`Autohaus_ER_Modell.drawio`](modell/Autohaus_ER_Modell.drawio) source).*

<details>
<summary>Relational Model with Foreign-Key References (3NF)</summary>

![Relational Model with Foreign-Key References (3NF)](assets/relationales-modell.png)

</details>

## Database Design Highlights

- **Vehicle vs. Inventory Case (`Fahrzeug` / `Bestandsfall`)**: Separates physical vehicle master data (`FIN`, ISO 3779 `CHAR(17)`) from individual inventory cycles, allowing trade-ins and repeat passes without key conflicts.
- **Exclusive-Arc Origin (`chk_herkunft_xor`)**: Enforces `(FK_LieferantenNr IS NULL) <> (FK_KundenNr IS NULL)` so every `Bestandsfall` originates from either a supplier (`Lieferant`) or a trade-in customer (`Kunde`), never both or neither.
- **Weak Entity (`Zustandsbericht`)**: Models existence-dependent inspection reports using composite primary key `(FK_FallNr, BerichtNr)` with `ON DELETE CASCADE`.
- **Normalization (3NF)**: All 11 relations satisfy 1NF–3NF, with one documented pragmatic exception: `PLZ` and `Ort` remain inline in `Lieferant` and `Kunde` to handle international addresses without a separate lookup table.
- **Referential Integrity & Cardinality**: All 15 foreign keys define explicit policies—`RESTRICT` safeguards master data and commercial records, `CASCADE` applies only to `Bewirbt` (M:N) and `Zustandsbericht`, `ON UPDATE CASCADE` on `Bestandsfall.FK_FIN` permits VIN typo fixes, and `UNIQUE (FK_FallNr)` enforces `1 : 0..1` contracts.
- **Domain & Temporal Constraints**: 9 named `CHECK` constraints enforce 17-character VINs, non-negative `DECIMAL(10,2)` amounts, monotonic odometer readings (`KmEnde >= KmStart`), and valid intervals (`EndeAm > StartAm`, `Enddatum >= Startdatum`).
- **Trigger (`trg_probefahrt_kilometer`)**: Advances `Fahrzeug.Kilometerstand` automatically after `INSERT` on `Probefahrt` whenever `NEW.KmEnde` exceeds the stored reading.
- **View (`v_Verkaufskatalog`) & Indexes**: Derives availability dynamically (`verkauft` / `verfügbar`) via `LEFT JOIN Kaufvertrag`, hides internal `EinkaufspreisCHF` for role-based sales access, and pairs with 4 secondary indexes on common filter predicates.

## SQL Queries & Integrity Tests

[`sql/Autohaus_Abfragen.sql`](sql/Autohaus_Abfragen.sql) provides 8 relational SQL queries over the sample dataset, and [`tests/test_integrity.sh`](tests/test_integrity.sh) verifies schema metadata, the trigger, the view, all 8 queries, all 9 `CHECK` constraints, and every negative test case from Appendix C / Table 5 on every push via [MySQL 8.0 CI](.github/workflows/mysql-ci.yml).

<details>
<summary>SQL Query Overview (<code>sql/Autohaus_Abfragen.sql</code>)</summary>

| # | Query Topic | SQL Constructs Demonstrated |
| :- | :--- | :--- |
| **Q1** | Contracts and sales total per employee | `INNER JOIN`, `COUNT`, `SUM`, `GROUP BY`, `ORDER BY` |
| **Q2** | Gross margin calculation per brand | Multi-table `JOIN` (4 tables), arithmetic expressions, `ROUND`, `AVG`, `SUM` |
| **Q3** | Promoted models and lead per campaign | `JOIN` + `LEFT JOIN` (preserving campaigns without models), `COUNT` |
| **Q4** | Vehicles requiring follow-up inspections | Multi-table `JOIN`, `GROUP BY`, `HAVING COUNT > 1`, `MAX` |
| **Q5** | Average days on lot by vehicle class | Multi-table `JOIN`, `DATEDIFF`, `ROUND`, `AVG` |
| **Q6** | Supplier intake vs. completed sales | `JOIN` + `LEFT JOIN`, `COUNT`, `SUM` |
| **Q7** | Customers spending above contract average | `JOIN`, `GROUP BY`, `HAVING` with scalar subquery (`AVG`) |
| **Q8** | Campaign sales within active date windows | Chained `LEFT JOIN`s with `DATE(...) BETWEEN` in `ON`, `COALESCE` |

</details>

<details>
<summary>Automated Integrity &amp; Negative Test Matrix (Appendix C / Table 5)</summary>

| Case | Mechanism Under Test | Expected MySQL Outcome |
| :--- | :--- | :--- |
| **1a / 1b** | `chk_herkunft_xor` (both FKs set / both `NULL`) | Rejected — Error `3819` |
| **2** | `chk_fahrzeug_fin` (16-character VIN) | Rejected — Error `3819` |
| **3** | `uq_kaufvertrag_fall` (second contract on `FallNr 1`) | Rejected — Error `1062` |
| **4** | `chk_einkaufspreis` (`EinkaufspreisCHF = -1`) | Rejected — Error `3819` |
| **5** | `chk_km` (`KmEnde < KmStart`) | Rejected — Error `3819` |
| **6a / 6b** | `chk_zeit` (`EndeAm < StartAm` and `EndeAm = StartAm`) | Rejected — Error `3819` |
| **7** | `chk_kampagne_datum` (`Enddatum < Startdatum`) | Rejected — Error `3819` |
| **8** | Foreign key `Kaufvertrag.FK_KundenNr` (nonexistent `KundenNr 99`) | Rejected — Error `1452` |
| **9** | `ON DELETE RESTRICT` (deleting referenced `Kunde 3`) | Rejected — Error `1451` |
| **10** | `ENUM` domain on `Zustandsbericht.Ergebnis` (`'gut'`) | Rejected — Error `1265` |
| **Trigger** | `trg_probefahrt_kilometer` after test drives | `Kilometerstand` updated `45200 → 45247` |
| **View** | `v_Verkaufskatalog` derived status & column projection | `5` sold / `3` available; `EinkaufspreisCHF` excluded |

*In addition, `tests/test_integrity.sh` verifies schema inventory via `information_schema`, exact constraint names in MySQL errors, and negative-value rejection on the remaining three monetary `CHECK` constraints (`chk_kampagne_budget`, `chk_angebotspreis`, `chk_fahrzeugpreis`).*

</details>

## Quick Start

Run directly against a local MySQL 8.0 server:

```bash
mysql --default-character-set=utf8mb4 -u root -p < sql/Autohaus_Schema.sql
mysql --default-character-set=utf8mb4 -u root -p < sql/Autohaus_Testdaten.sql
mysql --default-character-set=utf8mb4 -u root -p < sql/Autohaus_Abfragen.sql
```

Or launch a pre-initialized MySQL 8.0 container with Docker Compose and run the integrity test suite (falls back to `docker exec` automatically if no local `mysql` client is installed):

```bash
docker compose up -d --wait
MYSQL_PASSWORD=autohaus bash tests/test_integrity.sh
```

## Repository Structure

```text
├── dokumentation/   # Projektdokumentation_AutohausDB_Gruppe9.pdf (graded report, DE)
├── sql/             # Autohaus_Schema.sql, Autohaus_Testdaten.sql, Autohaus_Abfragen.sql
├── modell/          # Autohaus_ER_Modell.drawio (editable Chen ER source)
├── tests/           # test_integrity.sh (schema, trigger, view, query & constraint tests)
├── assets/          # FHNW student project logo, Chen ER diagram, 3NF relational diagram
└── docker-compose.yml · .github/workflows/mysql-ci.yml · CITATION.cff · LICENSE
```

---
*License: [`LICENSE`](LICENSE) (MIT for SQL, tests, and tooling; academic report and FHNW logo reserved) · Citation: [`CITATION.cff`](CITATION.cff).*
