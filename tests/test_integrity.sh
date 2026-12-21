#!/usr/bin/env bash
# ==============================================================================
# Autohaus Relational Database — Automated Integrity & Constraint Tests (MySQL 8.0)
# Verifies:
#   1. Schema inventory (11 tables, 15 FKs, 9 CHECKs, 1 UNIQUE, 4 indexes, 1 trigger, 1 view)
#   2. Trigger trg_probefahrt_kilometer (automatic odometer update)
#   3. View v_Verkaufskatalog (derived availability status & hidden EinkaufspreisCHF)
#   4. All 8 SQL queries in sql/Autohaus_Abfragen.sql (expected row counts)
#   5. All 10 negative constraint tests from Appendix C / Table 5 plus the
#      remaining 3 monetary CHECK constraints (exact error codes & constraint names)
#
# Configuration via environment variables (CI defaults):
#   MYSQL_HOST=127.0.0.1 MYSQL_PORT=3306 MYSQL_USER=root
#   MYSQL_PASSWORD=root  MYSQL_DATABASE=Autohaus
#   MYSQL_CONTAINER=""   (optional; auto-falls back to running 'autohaus-mysql'
#                         Docker container if local 'mysql' CLI is not installed)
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
MYSQL_CONTAINER="${MYSQL_CONTAINER:-}"
DEFAULT_DOCKER_CONTAINER="autohaus-mysql"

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

docker_container_running() {
    local container="$1"
    local state
    command -v docker >/dev/null 2>&1 || return 1
    state="$(docker inspect -f '{{.State.Running}}' "$container" 2>/dev/null || true)"
    state="${state//$'\r'/}"
    [ "$state" = "true" ]
}

EXEC_MODE=""
ACTIVE_CONTAINER=""
TARGET_LABEL=""

if [ -n "$MYSQL_CONTAINER" ]; then
    if ! docker_container_running "$MYSQL_CONTAINER"; then
        printf '[ERROR] Docker container '\''%s'\'' is not running.\n' "$MYSQL_CONTAINER" >&2
        printf 'Hint: start it first with: docker compose up -d --wait\n' >&2
        exit 1
    fi
    EXEC_MODE="docker"
    ACTIVE_CONTAINER="$MYSQL_CONTAINER"
    TARGET_LABEL="docker:${ACTIVE_CONTAINER}/${MYSQL_DATABASE}"
elif command -v mysql >/dev/null 2>&1; then
    EXEC_MODE="local"
    TARGET_LABEL="${MYSQL_HOST}:${MYSQL_PORT}/${MYSQL_DATABASE}"
elif docker_container_running "$DEFAULT_DOCKER_CONTAINER"; then
    EXEC_MODE="docker"
    ACTIVE_CONTAINER="$DEFAULT_DOCKER_CONTAINER"
    TARGET_LABEL="docker:${ACTIVE_CONTAINER}/${MYSQL_DATABASE}"
else
    printf '[ERROR] Neither '\''mysql'\'' CLI nor a running Docker container '\''%s'\'' was found.\n' "$DEFAULT_DOCKER_CONTAINER" >&2
    printf 'Hint: install the MySQL client or start the container with: docker compose up -d --wait\n' >&2
    exit 1
fi

run_mysql_exec() {
    if [ "$EXEC_MODE" = "docker" ]; then
        local docker_args=(exec)
        if [ -n "$MYSQL_PASSWORD" ]; then
            docker_args+=(-e "MYSQL_PWD=$MYSQL_PASSWORD")
        fi
        docker "${docker_args[@]}" "$ACTIVE_CONTAINER" \
            mysql -h 127.0.0.1 -P 3306 -u "$MYSQL_USER" --default-character-set=utf8mb4 "$MYSQL_DATABASE" "$@" </dev/null
    else
        mysql "${MYSQL_OPTS[@]}" "$@" </dev/null
    fi
}

run_mysql_stdin() {
    if [ "$EXEC_MODE" = "docker" ]; then
        local docker_args=(exec -i)
        if [ -n "$MYSQL_PASSWORD" ]; then
            docker_args+=(-e "MYSQL_PWD=$MYSQL_PASSWORD")
        fi
        docker "${docker_args[@]}" "$ACTIVE_CONTAINER" \
            mysql -h 127.0.0.1 -P 3306 -u "$MYSQL_USER" --default-character-set=utf8mb4 "$MYSQL_DATABASE" "$@"
    else
        mysql "${MYSQL_OPTS[@]}" "$@"
    fi
}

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
    local out rc
    out="$(run_mysql_exec -N -B -e "$1" 2>&1)"
    rc=$?
    printf '%s' "${out//$'\r'/}"
    return "$rc"
}

assert_equals() {
    local description="$1"
    local expected="$2"
    local sql="$3"
    local actual

    if ! actual="$(mysql_scalar "$sql")"; then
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
    local expected_detail="${4:-}"
    local output
    local rc

    output="$(run_mysql_exec -e "$sql" 2>&1)"
    rc=$?
    output="${output//$'\r'/}"

    if [ "$rc" -eq 0 ]; then
        fail "$description (expected MySQL error $expected_code, but statement succeeded)"
        return
    fi

    if ! grep -qE "ERROR ${expected_code}( |\()" <<< "$output"; then
        fail "$description (expected MySQL error $expected_code, got: $output)"
        return
    fi

    if [ -n "$expected_detail" ] && ! grep -qF -- "$expected_detail" <<< "$output"; then
        fail "$description (got MySQL error $expected_code, but missing detail '$expected_detail' in: $output)"
        return
    fi

    pass "$description (MySQL error $expected_code${expected_detail:+, $expected_detail})"
}

printf '=== Autohaus Integrity & Constraint Tests (%s) ===\n' "$TARGET_LABEL"

# ------------------------------------------------------------------------------
# 1. Schema inventory checks
# ------------------------------------------------------------------------------
assert_equals \
    "Schema contains 11 base tables" \
    "11" \
    "SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = 'BASE TABLE';"

assert_equals \
    "Schema contains 15 foreign keys" \
    "15" \
    "SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA = DATABASE() AND CONSTRAINT_TYPE = 'FOREIGN KEY';"

assert_equals \
    "Schema contains 9 CHECK constraints" \
    "9" \
    "SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA = DATABASE() AND CONSTRAINT_TYPE = 'CHECK';"

assert_equals \
    "Schema contains 1 UNIQUE constraint" \
    "1" \
    "SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA = DATABASE() AND CONSTRAINT_TYPE = 'UNIQUE';"

assert_equals \
    "Schema contains all 4 secondary indexes" \
    "4" \
    "SELECT COUNT(DISTINCT INDEX_NAME) FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND INDEX_NAME IN ('idx_fahrzeugmodell_marke', 'idx_bestandsfall_eingang', 'idx_kaufvertrag_datum', 'idx_kampagne_zeitraum');"

assert_equals \
    "Schema contains 1 trigger" \
    "1" \
    "SELECT COUNT(*) FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA = DATABASE();"

assert_equals \
    "Schema contains 1 view" \
    "1" \
    "SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = 'VIEW';"

# ------------------------------------------------------------------------------
# 2. Positive tests: trigger, view, and SQL queries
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
    TABLE_OUTPUT="$(run_mysql_stdin --table < "$ABFRAGEN_SQL" 2>&1)"
    ABFRAGEN_RC=$?
    TABLE_OUTPUT="${TABLE_OUTPUT//$'\r'/}"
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
# 3. Negative tests (Appendix C / Table 5) — no data mutation on rejection
# ------------------------------------------------------------------------------
assert_mysql_error \
    "Test 1a: chk_herkunft_xor rejects both Lieferant and Kunde set" \
    "3819" \
    "INSERT INTO Bestandsfall (EingegangenAm, EinkaufspreisCHF, AngebotspreisCHF, FK_FIN, FK_LieferantenNr, FK_KundenNr) VALUES ('2026-10-01 10:00:00', 10000.00, 12000.00, 'WVWZZZCDZMW123456', 1, 1);" \
    "chk_herkunft_xor"

assert_mysql_error \
    "Test 1b: chk_herkunft_xor rejects both Lieferant and Kunde NULL" \
    "3819" \
    "INSERT INTO Bestandsfall (EingegangenAm, EinkaufspreisCHF, AngebotspreisCHF, FK_FIN, FK_LieferantenNr, FK_KundenNr) VALUES ('2026-10-01 10:00:00', 10000.00, 12000.00, 'WVWZZZCDZMW123456', NULL, NULL);" \
    "chk_herkunft_xor"

assert_mysql_error \
    "Test 2: chk_fahrzeug_fin rejects 16-character FIN" \
    "3819" \
    "INSERT INTO Fahrzeug (FIN, Baujahr, Kilometerstand, Treibstoffart, LeistungKW, Getriebeart, FK_ModellNr) VALUES ('WVWZZZCDZMW12345', 2021, 1000, 'Benzin', 100, 'Manuell', 1);" \
    "chk_fahrzeug_fin"

assert_mysql_error \
    "Test 3: uq_kaufvertrag_fall rejects duplicate Kaufvertrag for FallNr 1" \
    "1062" \
    "INSERT INTO Kaufvertrag (AbgeschlossenAm, FahrzeugpreisCHF, Zahlungsart, FK_FallNr, FK_KundenNr, FK_PersNr) VALUES ('2026-02-01 10:00:00', 21000.00, 'Barzahlung', 1, 7, 1);" \
    "uq_kaufvertrag_fall"

assert_mysql_error \
    "Test 4: chk_einkaufspreis rejects negative EinkaufspreisCHF (-1)" \
    "3819" \
    "INSERT INTO Bestandsfall (EingegangenAm, EinkaufspreisCHF, AngebotspreisCHF, FK_FIN, FK_LieferantenNr, FK_KundenNr) VALUES ('2026-10-01 10:00:00', -1.00, 12000.00, 'WVWZZZCDZMW123456', 1, NULL);" \
    "chk_einkaufspreis"

assert_mysql_error \
    "Test 5: chk_km rejects KmEnde < KmStart" \
    "3819" \
    "INSERT INTO Probefahrt (StartAm, EndeAm, KmStart, KmEnde, FK_FallNr, FK_KundenNr, FK_PersNr) VALUES ('2026-10-01 10:00:00', '2026-10-01 11:00:00', 97000, 96990, 7, 7, 1);" \
    "chk_km"

assert_mysql_error \
    "Test 6a: chk_zeit rejects EndeAm < StartAm" \
    "3819" \
    "INSERT INTO Probefahrt (StartAm, EndeAm, KmStart, KmEnde, FK_FallNr, FK_KundenNr, FK_PersNr) VALUES ('2026-10-01 10:00:00', '2026-10-01 09:00:00', 97000, 97010, 7, 7, 1);" \
    "chk_zeit"

assert_mysql_error \
    "Test 6b: chk_zeit rejects EndeAm = StartAm (boundary)" \
    "3819" \
    "INSERT INTO Probefahrt (StartAm, EndeAm, KmStart, KmEnde, FK_FallNr, FK_KundenNr, FK_PersNr) VALUES ('2026-10-01 10:00:00', '2026-10-01 10:00:00', 97000, 97010, 7, 7, 1);" \
    "chk_zeit"

assert_mysql_error \
    "Test 7: chk_kampagne_datum rejects Enddatum < Startdatum" \
    "3819" \
    "INSERT INTO Kampagne (Bezeichnung, BudgetCHF, Startdatum, Enddatum, FK_PersNr) VALUES ('Invalid Test Campaign', 100.00, '2026-05-01', '2026-04-01', 1);" \
    "chk_kampagne_datum"

assert_mysql_error \
    "Test 8: Foreign key FK_KundenNr rejects unknown KundenNr 99 on Kaufvertrag" \
    "1452" \
    "INSERT INTO Kaufvertrag (AbgeschlossenAm, FahrzeugpreisCHF, Zahlungsart, FK_FallNr, FK_KundenNr, FK_PersNr) VALUES ('2026-10-01 10:00:00', 12000.00, 'Barzahlung', 7, 99, 1);" \
    "FK_KundenNr"

assert_mysql_error \
    "Test 9: ON DELETE RESTRICT blocks deleting referenced Kunde 3" \
    "1451" \
    "DELETE FROM Kunde WHERE KundenNr = 3;" \
    "foreign key constraint fails"

assert_mysql_error \
    "Test 10: Invalid ENUM value 'gut' rejected in Zustandsbericht" \
    "1265" \
    "INSERT INTO Zustandsbericht (FK_FallNr, BerichtNr, GeprueftAm, Ergebnis, Befund, FK_PersNr) VALUES (8, 2, '2026-09-20 10:00:00', 'gut', 'Invalid ENUM test', 1);" \
    "Ergebnis"

# Additional negative checks covering the remaining 3 monetary CHECK constraints
assert_mysql_error \
    "Extra: chk_kampagne_budget rejects negative BudgetCHF (-1)" \
    "3819" \
    "INSERT INTO Kampagne (Bezeichnung, BudgetCHF, Startdatum, Enddatum, FK_PersNr) VALUES ('Negative Budget Test', -1.00, '2026-05-01', '2026-05-10', 1);" \
    "chk_kampagne_budget"

assert_mysql_error \
    "Extra: chk_angebotspreis rejects negative AngebotspreisCHF (-1)" \
    "3819" \
    "INSERT INTO Bestandsfall (EingegangenAm, EinkaufspreisCHF, AngebotspreisCHF, FK_FIN, FK_LieferantenNr, FK_KundenNr) VALUES ('2026-10-01 10:00:00', 10000.00, -1.00, 'WVWZZZCDZMW123456', 1, NULL);" \
    "chk_angebotspreis"

assert_mysql_error \
    "Extra: chk_fahrzeugpreis rejects negative FahrzeugpreisCHF (-1)" \
    "3819" \
    "INSERT INTO Kaufvertrag (AbgeschlossenAm, FahrzeugpreisCHF, Zahlungsart, FK_FallNr, FK_KundenNr, FK_PersNr) VALUES ('2026-10-01 10:00:00', -1.00, 'Barzahlung', 7, 7, 1);" \
    "chk_fahrzeugpreis"

printf '=== Result: %d passed, %d failed ===\n' "$PASS_COUNT" "$FAIL_COUNT"
[ "$FAIL_COUNT" -eq 0 ]
