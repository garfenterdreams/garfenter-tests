#!/bin/bash
# ============================================
# Garfenter ERP (Odoo) - Smoke Test
# ============================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/test-helpers.sh"

PRODUCT="odoo"
PROJECT_DIR="$(get_project_dir $PRODUCT)"
COMPOSE_FILE="$PROJECT_DIR/docker-compose.garfenter.yml"
APP_PORT="${ODOO_PORT:-8069}"
APP_URL="http://localhost:$APP_PORT"

# Initialize test
init_test_results "$PRODUCT" "smoke"

log_info "Starting smoke test for Garfenter ERP (Odoo)"
log_info "Project directory: $PROJECT_DIR"

# Check if compose file exists
if [ ! -f "$COMPOSE_FILE" ]; then
    log_error "Compose file not found: $COMPOSE_FILE"
    record_test_result "compose_file_exists" "fail" "File not found"
    save_test_results "fail"
    exit 1
fi
record_test_result "compose_file_exists" "pass" ""

# Start containers (if not already running)
if [ "${SKIP_START:-false}" != "true" ]; then
    start_containers "$COMPOSE_FILE" "$PROJECT_DIR"
fi

# Wait for the app container
wait_for_container "garfenter-erp" 120 || {
    save_test_results "fail"
    exit 1
}

# Wait for HTTP to be ready (Odoo takes a while)
wait_for_http "$APP_URL/web/health" 300 200 || {
    save_test_results "fail"
    exit 1
}

# Test 1: Health endpoint
check_health "$APP_URL/web/health" "ok"

# Test 2: Login page accessible
check_http_status "$APP_URL/web/login" 200 "login_page"

# Test 3: Database selector or main page loads
check_http_status "$APP_URL/web/database/selector" 200 "db_selector"

# Print summary and save results
print_summary
status=$?

save_test_results "$([ $status -eq 0 ] && echo 'pass' || echo 'fail')"

# Cleanup if requested
if [ "${CLEANUP:-false}" = "true" ]; then
    cleanup "$COMPOSE_FILE" "$PROJECT_DIR"
fi

exit $status
