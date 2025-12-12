#!/bin/bash
# ============================================
# Garfenter Cloud - Database Connectivity Tests
# Tests PostgreSQL and MySQL database connections
# ============================================

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
GARFENTER_DOMAIN="${GARFENTER_DOMAIN:-localhost}"
DB_USER="${DB_USER:-garfenter}"
DB_PASSWORD="${DB_PASSWORD:-garfenter2024}"

# PostgreSQL Configuration
PG_HOST="${PG_HOST:-${GARFENTER_DOMAIN}}"
PG_PORT="${PG_PORT:-5432}"

# MySQL Configuration
MYSQL_HOST="${MYSQL_HOST:-${GARFENTER_DOMAIN}}"
MYSQL_PORT="${MYSQL_PORT:-3306}"

# PostgreSQL Databases (7 products + keycloak)
PG_DATABASES=(
    "keycloak"
    "garfenter_tienda"
    "garfenter_clientes"
    "garfenter_contable"
    "garfenter_erp"
    "garfenter_inmuebles"
    "garfenter_campo"
    "garfenter_educacion"
)

# MySQL Databases (4 products)
MYSQL_DATABASES=(
    "garfenter_mercado"
    "garfenter_pos"
    "garfenter_banco"
    "garfenter_salud"
)

# Counters
PASSED=0
FAILED=0
SKIPPED=0

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[PASS]${NC} $1"
    ((PASSED++))
}

log_fail() {
    echo -e "${RED}[FAIL]${NC} $1"
    ((FAILED++))
}

log_skip() {
    echo -e "${YELLOW}[SKIP]${NC} $1"
    ((SKIPPED++))
}

# Check if psql is available
check_psql() {
    if command -v psql &> /dev/null; then
        return 0
    elif command -v docker &> /dev/null; then
        # Use docker to run psql
        PSQL_CMD="docker exec garfenter-postgres psql"
        return 0
    else
        return 1
    fi
}

# Check if mysql is available
check_mysql() {
    if command -v mysql &> /dev/null; then
        return 0
    elif command -v docker &> /dev/null; then
        # Use docker to run mysql
        MYSQL_CMD="docker exec garfenter-mysql mysql"
        return 0
    else
        return 1
    fi
}

# Test PostgreSQL connection
test_pg_connection() {
    log_info "Testing PostgreSQL connection to ${PG_HOST}:${PG_PORT}..."

    if ! check_psql; then
        log_skip "PostgreSQL client (psql) not available"
        return
    fi

    if [ -n "$PSQL_CMD" ]; then
        # Docker-based test
        if docker exec garfenter-postgres pg_isready -U "$DB_USER" &> /dev/null; then
            log_success "PostgreSQL server is accepting connections"
        else
            log_fail "PostgreSQL server is not responding"
            return 1
        fi
    else
        # Direct test
        if pg_isready -h "$PG_HOST" -p "$PG_PORT" -U "$DB_USER" &> /dev/null; then
            log_success "PostgreSQL server is accepting connections"
        else
            log_fail "PostgreSQL server is not responding"
            return 1
        fi
    fi
}

# Test individual PostgreSQL database
test_pg_database() {
    local db_name="$1"

    if [ -n "$PSQL_CMD" ]; then
        # Docker-based test
        if docker exec garfenter-postgres psql -U "$DB_USER" -d "$db_name" -c "SELECT 1" &> /dev/null; then
            log_success "PostgreSQL database '$db_name' exists and is accessible"
        else
            log_fail "PostgreSQL database '$db_name' is not accessible"
        fi
    else
        # Direct test
        if PGPASSWORD="$DB_PASSWORD" psql -h "$PG_HOST" -p "$PG_PORT" -U "$DB_USER" -d "$db_name" -c "SELECT 1" &> /dev/null; then
            log_success "PostgreSQL database '$db_name' exists and is accessible"
        else
            log_fail "PostgreSQL database '$db_name' is not accessible"
        fi
    fi
}

# Test MySQL connection
test_mysql_connection() {
    log_info "Testing MySQL connection to ${MYSQL_HOST}:${MYSQL_PORT}..."

    if ! check_mysql; then
        log_skip "MySQL client not available"
        return
    fi

    if [ -n "$MYSQL_CMD" ]; then
        # Docker-based test
        if docker exec garfenter-mysql mysqladmin -u "$DB_USER" -p"$DB_PASSWORD" ping &> /dev/null; then
            log_success "MySQL server is accepting connections"
        else
            log_fail "MySQL server is not responding"
            return 1
        fi
    else
        # Direct test
        if mysqladmin -h "$MYSQL_HOST" -P "$MYSQL_PORT" -u "$DB_USER" -p"$DB_PASSWORD" ping &> /dev/null; then
            log_success "MySQL server is accepting connections"
        else
            log_fail "MySQL server is not responding"
            return 1
        fi
    fi
}

# Test individual MySQL database
test_mysql_database() {
    local db_name="$1"

    if [ -n "$MYSQL_CMD" ]; then
        # Docker-based test
        if docker exec garfenter-mysql mysql -u "$DB_USER" -p"$DB_PASSWORD" -e "USE $db_name; SELECT 1" &> /dev/null; then
            log_success "MySQL database '$db_name' exists and is accessible"
        else
            log_fail "MySQL database '$db_name' is not accessible"
        fi
    else
        # Direct test
        if mysql -h "$MYSQL_HOST" -P "$MYSQL_PORT" -u "$DB_USER" -p"$DB_PASSWORD" -e "USE $db_name; SELECT 1" &> /dev/null; then
            log_success "MySQL database '$db_name' exists and is accessible"
        else
            log_fail "MySQL database '$db_name' is not accessible"
        fi
    fi
}

# Main execution
main() {
    echo ""
    echo "============================================"
    echo "  Garfenter Cloud - Database Tests"
    echo "============================================"
    echo ""
    echo "Configuration:"
    echo "  Domain: $GARFENTER_DOMAIN"
    echo "  PostgreSQL: ${PG_HOST}:${PG_PORT}"
    echo "  MySQL: ${MYSQL_HOST}:${MYSQL_PORT}"
    echo ""

    # PostgreSQL Tests
    echo "--- PostgreSQL Tests ---"
    test_pg_connection

    if [ $? -eq 0 ]; then
        for db in "${PG_DATABASES[@]}"; do
            test_pg_database "$db"
        done
    fi
    echo ""

    # MySQL Tests
    echo "--- MySQL Tests ---"
    test_mysql_connection

    if [ $? -eq 0 ]; then
        for db in "${MYSQL_DATABASES[@]}"; do
            test_mysql_database "$db"
        done
    fi
    echo ""

    # Summary
    echo "============================================"
    echo "  Test Summary"
    echo "============================================"
    echo -e "  ${GREEN}Passed:${NC}  $PASSED"
    echo -e "  ${RED}Failed:${NC}  $FAILED"
    echo -e "  ${YELLOW}Skipped:${NC} $SKIPPED"
    echo ""

    # Exit code
    if [ $FAILED -gt 0 ]; then
        echo -e "${RED}Database tests FAILED${NC}"
        exit 1
    else
        echo -e "${GREEN}All database tests PASSED${NC}"
        exit 0
    fi
}

# Run main
main "$@"
