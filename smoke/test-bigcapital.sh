#!/bin/bash
# ============================================
# Garfenter Contable (Bigcapital) - Smoke Test
# ============================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/test-helpers.sh"

PRODUCT="bigcapital"
PROJECT_DIR="$(get_project_dir $PRODUCT)"
COMPOSE_FILE="$PROJECT_DIR/docker-compose.garfenter.yml"
APP_PORT="${BIGCAPITAL_PORT:-3000}"
API_PORT="${BIGCAPITAL_API_PORT:-4000}"
APP_URL="http://localhost:$APP_PORT"
API_URL="http://localhost:$API_PORT"

# Initialize test
init_test_results "$PRODUCT" "smoke"

log_info "Starting smoke test for Garfenter Contable (Bigcapital)"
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
wait_for_container "garfenter-contable" 120 || {
    save_test_results "fail"
    exit 1
}

# Wait for HTTP to be ready
wait_for_http "$API_URL/api/health" 240 200 || {
    # Try frontend as fallback
    wait_for_http "$APP_URL/" 120 200 || {
        save_test_results "fail"
        exit 1
    }
}

# Test 1: API health endpoint
check_health "$API_URL/api/health"

# Test 2: Frontend loads
check_http_status "$APP_URL/" 200 "frontend_loads"

# Test 3: Auth endpoint exists (will return error without credentials, but exists)
check_http_status "$API_URL/api/auth/login" 405 "auth_endpoint_exists"

# Print summary and save results
print_summary
status=$?

save_test_results "$([ $status -eq 0 ] && echo 'pass' || echo 'fail')"

# Cleanup if requested
if [ "${CLEANUP:-false}" = "true" ]; then
    cleanup "$COMPOSE_FILE" "$PROJECT_DIR"
fi

exit $status
