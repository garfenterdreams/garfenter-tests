#!/bin/bash
# ============================================
# Garfenter Campo (farmOS) - Smoke Test
# ============================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/test-helpers.sh"

PRODUCT="farmos"
PROJECT_DIR="$(get_project_dir $PRODUCT)"
COMPOSE_FILE="$PROJECT_DIR/docker-compose.garfenter.yml"
APP_PORT="${FARMOS_PORT:-8083}"
APP_URL="http://localhost:$APP_PORT"

# Initialize test
init_test_results "$PRODUCT" "smoke"

log_info "Starting smoke test for Garfenter Campo (farmOS)"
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
wait_for_container "garfenter-campo" 120 || {
    save_test_results "fail"
    exit 1
}

# Wait for HTTP to be ready (Drupal-based, takes time)
wait_for_http "$APP_URL/" 300 200 || {
    save_test_results "fail"
    exit 1
}

# Test 1: Main page loads
check_http_status "$APP_URL/" 200 "main_page"

# Test 2: JSON:API endpoint exists
check_http_status "$APP_URL/api" 200 "jsonapi_endpoint"

# Test 3: User login page
check_http_status "$APP_URL/user/login" 200 "login_page"

# Print summary and save results
print_summary
status=$?

save_test_results "$([ $status -eq 0 ] && echo 'pass' || echo 'fail')"

# Cleanup if requested
if [ "${CLEANUP:-false}" = "true" ]; then
    cleanup "$COMPOSE_FILE" "$PROJECT_DIR"
fi

exit $status
