#!/bin/bash
# ============================================
# Garfenter Inmuebles (Condo) - Smoke Test
# ============================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/test-helpers.sh"

PRODUCT="condo"
PROJECT_DIR="$(get_project_dir $PRODUCT)"
COMPOSE_FILE="$PROJECT_DIR/docker-compose.garfenter.yml"
APP_PORT="${CONDO_PORT:-3000}"
APP_URL="http://localhost:$APP_PORT"

# Initialize test
init_test_results "$PRODUCT" "smoke"

log_info "Starting smoke test for Garfenter Inmuebles (Condo)"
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
wait_for_container "garfenter-inmuebles" 120 || {
    save_test_results "fail"
    exit 1
}

# Wait for HTTP to be ready
wait_for_http "$APP_URL/api/_health" 240 200 || {
    # Fallback to main page
    wait_for_http "$APP_URL/" 120 200 || {
        save_test_results "fail"
        exit 1
    }
}

# Test 1: Health endpoint
check_health "$APP_URL/api/_health"

# Test 2: GraphQL endpoint
check_graphql "$APP_URL/admin/api" "{__typename}"

# Test 3: Frontend loads
check_http_status "$APP_URL/" 200 "frontend_loads"

# Print summary and save results
print_summary
status=$?

save_test_results "$([ $status -eq 0 ] && echo 'pass' || echo 'fail')"

# Cleanup if requested
if [ "${CLEANUP:-false}" = "true" ]; then
    cleanup "$COMPOSE_FILE" "$PROJECT_DIR"
fi

exit $status
