#!/usr/bin/env bash
# ==============================================================================
# Autohaus Datenbank - Automatisierte Konsistenz- & Constraint-Tests (MySQL 8.0)
# Verifiziert:
#   1. Trigger trg_probefahrt_kilometer (Kilometerstand-Nachfuehrung)
#   2. View v_Verkaufskatalog (Status-Verteilung & Ausblendung EinkaufspreisCHF)
#   3. Alle 8 Auswertungsabfragen aus sql/Autohaus_Abfragen.sql (Zeilenanzahl)
#   4. Alle 10 Negativ-Tests gemaess Anhang C / Tabelle 5 (exakte MySQL Error-Codes)
#
# Konfiguration via Umgebungsvariablen (CI-Defaults):
#   MYSQL_HOST=127.0.0.1 MYSQL_PORT=3306 MYSQL_USER=root
#   MYSQL_PASSWORD=root  MYSQL_DATABASE=Autohaus
# ==============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ABFRAGEN_SQL="$REPO_ROOT/sql/Autohaus_Abfragen.sql"

MYSQL_HOST="${MYSQL_HOST:-127.0.0.1}"
MYSQL_PORT="${MYSQL_PORT:-3306}"
MYSQL_USER="${MYSQL_USER:-root}"
MYSQL_PASSWORD="${MYSQL_PASSWORD-root}"
MYSQL_DATABASE="${MYSQL_DATABASE:-Autohaus}"

if [ -n "$MYSQL_PASSWORD" ]; then
    export MYSQL_PWD="$MYSQL_PASSWORD"
else
    unset MYSQL_PWD
fi

MYSQL_OPTS=(
    -h "$MYSQL_HOST"
    -P "$MYSQL_PORT"
    -u "$MYSQL_USER"
    --default-character-set=utf8mb4
    "$MYSQL_DATABASE"
)

PASS_COUNT=0
FAIL_COUNT=0

pass() {
    PASS_COUNT=$((PASS_COUNT + 1))
    printf '[PASS] %s\n' "$1"
}

fail() {
    FAIL_COUNT=$((FAIL_COUNT + 1))
    printf '[FAIL] %s\n' "$1" >&2
}

mysql_scalar() {
    mysql "${MYSQL_OPTS[@]}" -N -B -e "$1"
}

assert_equals() {
    local description="$1"
    local expected="$2"
    local sql="$3"
    local actual

    if ! actual="$(mysql_scalar "$sql" 2>&1)"; then
        fail "$description (SQL error: $actual)"
        return
    fi

    if [ "$actual" = "$expected" ]; then
        pass "$description (got: $actual)"
    else
        fail "$description (expected: $expected, got: $actual)"
    fi
}

assert_mysql_error() {
    local description="$1"
    local expected_code="$2"
    local sql="$3"
    local output
    local rc

    output="$(mysql "${MYSQL_OPTS[@]}" -e "$sql" 2>&1)"
    rc=$?

    if [ "$rc" -eq 0 ]; then
        fail "$description (expected MySQL error $expected_code, but statement succeeded)"
        return
    fi

    if printf '%s\n' "$output" | grep -qE "ERROR ${expected_code}( |\()"; then
        pass "$description (MySQL error $expected_code)"
    else
        fail "$description (expected MySQL error $expected_code, got: $output)"
    fi
}

printf '=== Autohaus Konsistenz- & Abfragetests (%s:%s/%s) ===\n' \
    "$MYSQL_HOST" "$MYSQL_PORT" "$MYSQL_DATABASE"

# ------------------------------------------------------------------------------
# 1. Positivtests: Trigger, View und Auswertungsabfragen
# ------------------------------------------------------------------------------
assert_equals \
    "Trigger trg_probefahrt_kilometer updated WVWZZZCDZMW123456 to 45247" \
    "45247" \
    "SELECT Kilometerstand FROM Fahrzeug WHERE FIN = 'WVWZZZCDZMW123456';"

assert_equals \
    "View v_Verkaufskatalog returns 5 'verkauft' rows" \
    "5" \
    "SELECT COUNT(*) FROM v_Verkaufskatalog WHERE Status = 'verkauft';"

assert_equals \
    "View v_Verkaufskatalog returns 3 'verfügbar' rows" \
    "3" \
    "SELECT COUNT(*) FROM v_Verkaufskatalog WHERE Status = 'verfügbar';"

assert_equals \
    "View v_Verkaufskatalog hides EinkaufspreisCHF" \
    "0" \
    "SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'v_Verkaufskatalog' AND COLUMN_NAME = 'EinkaufspreisCHF';"

if [ ! -f "$ABFRAGEN_SQL" ]; then
    fail "Missing $ABFRAGEN_SQL"
else
    TABLE_OUTPUT="$(mysql "${MYSQL_OPTS[@]}" --table < "$ABFRAGEN_SQL" 2>&1)"
    ABFRAGEN_RC=$?
    if [ "$ABFRAGEN_RC" -ne 0 ]; then
        fail "Execution of sql/Autohaus_Abfragen.sql failed: $TABLE_OUTPUT"
    else
        ACTUAL_COUNTS="$(printf '%s\n' "$TABLE_OUTPUT" | awk '
            /^\+[-+]+\+$/ {
                border++
                if (border == 2) { rows = 0 }
                if (border == 3) {
                    idx++
                    counts[idx] = rows
                    border = 0
                }
                next
            }
            border == 2 && /^\|/ { rows++ }
            END {
                for (i = 1; i <= idx; i++) {
                    printf "%s%s", (i > 1 ? "," : ""), counts[i]
                }
            }
        ')"
        EXPECTED_COUNTS="3,4,4,2,3,3,2,4"
        if [ "$ACTUAL_COUNTS" = "$EXPECTED_COUNTS" ]; then
            pass "sql/Autohaus_Abfragen.sql returned expected row counts ($EXPECTED_COUNTS)"
        else
            fail "sql/Autohaus_Abfragen.sql row counts mismatch (expected: $EXPECTED_COUNTS, got: $ACTUAL_COUNTS)"
        fi
    fi
fi

# ------------------------------------------------------------------------------
# 2. Negativtests (Anhang C / Tabelle 5) - keine Datenmutation bei Ablehnung
# ------------------------------------------------------------------------------
assert_mysql_error \
    "Test 1a: chk_herkunft_xor rejects both Lieferant and Kunde set" \
    "3819" \
    "INSERT INTO Bestandsfall (EingegangenAm, EinkaufspreisCHF, AngebotspreisCHF, FK_FIN, FK_LieferantenNr, FK_KundenNr) VALUES ('2026-10-01 10:00:00', 10000.00, 12000.00, 'WVWZZZCDZMW123456', 1, 1);"

assert_mysql_error \
    "Test 1b: chk_herkunft_xor rejects both Lieferant and Kunde NULL" \
    "3819" \
    "INSERT INTO Bestandsfall (EingegangenAm, EinkaufspreisCHF, AngebotspreisCHF, FK_FIN, FK_LieferantenNr, FK_KundenNr) VALUES ('2026-10-01 10:00:00', 10000.00, 12000.00, 'WVWZZZCDZMW123456', NULL, NULL);"

assert_mysql_error \
    "Test 2: chk_fahrzeug_fin rejects 16-character FIN" \
    "3819" \
    "INSERT INTO Fahrzeug (FIN, Baujahr, Kilometerstand, Treibstoffart, LeistungKW, Getriebeart, FK_ModellNr) VALUES ('WVWZZZCDZMW12345', 2022, 10000, 'Benzin', 110, 'Manuell', 1);"

assert_mysql_error \
    "Test 3: chk_einkaufspreis rejects negative EinkaufspreisCHF (-1)" \
    "3819" \
    "INSERT INTO Bestandsfall (EingegangenAm, EinkaufspreisCHF, AngebotspreisCHF, FK_FIN, FK_LieferantenNr, FK_KundenNr) VALUES ('2026-10-01 10:00:00', -1.00, 12000.00, 'WVWZZZCDZMW123456', 1, NULL);"

assert_mysql_error \
    "Test 4: chk_km rejects KmEnde < KmStart" \
    "3819" \
    "INSERT INTO Probefahrt (StartAm, EndeAm, KmStart, KmEnde, FK_FallNr, FK_KundenNr, FK_PersNr) VALUES ('2026-10-01 10:00:00', '2026-10-01 10:30:00', 50000, 49999, 1, 1, 1);"

assert_mysql_error \
    "Test 5: chk_zeit rejects EndeAm <= StartAm" \
    "3819" \
    "INSERT INTO Probefahrt (StartAm, EndeAm, KmStart, KmEnde, FK_FallNr, FK_KundenNr, FK_PersNr) VALUES ('2026-10-01 10:30:00', '2026-10-01 10:00:00', 45247, 45260, 1, 1, 1);"

assert_mysql_error \
    "Test 6: chk_kampagne_datum rejects Enddatum < Startdatum" \
    "3819" \
    "INSERT INTO Kampagne (Bezeichnung, BudgetCHF, Startdatum, Enddatum, FK_PersNr) VALUES ('Ungueltige Testkampagne', 5000.00, '2026-10-31', '2026-10-01', 1);"

assert_mysql_error \
    "Test 7: uq_kaufvertrag_fall rejects duplicate Kaufvertrag for FallNr 1" \
    "1062" \
    "INSERT INTO Kaufvertrag (AbgeschlossenAm, FahrzeugpreisCHF, Zahlungsart, FK_FallNr, FK_KundenNr, FK_PersNr) VALUES ('2026-10-01 11:00:00', 21500.00, 'Barzahlung', 1, 2, 1);"

assert_mysql_error \
    "Test 8: Foreign key rejects unknown KundenNr 99" \
    "1452" \
    "INSERT INTO Probefahrt (StartAm, EndeAm, KmStart, KmEnde, FK_FallNr, FK_KundenNr, FK_PersNr) VALUES ('2026-10-01 12:00:00', '2026-10-01 12:30:00', 45247, 45260, 1, 99, 1);"

assert_mysql_error \
    "Test 9: ON DELETE RESTRICT blocks deleting referenced Kunde 3" \
    "1451" \
    "DELETE FROM Kunde WHERE KundenNr = 3;"

assert_mysql_error \
    "Test 10: Invalid ENUM value 'gut' rejected in Zustandsbericht" \
    "1265" \
    "INSERT INTO Zustandsbericht (FK_FallNr, BerichtNr, GeprueftAm, Ergebnis, Befund, FK_PersNr) VALUES (1, 99, '2026-10-01 13:00:00', 'gut', 'Test mit ungueltigem ENUM', 3);"

printf '=== Ergebnis: %d bestanden, %d fehlgeschlagen ===\n' "$PASS_COUNT" "$FAIL_COUNT"
[ "$FAIL_COUNT" -eq 0 ]
