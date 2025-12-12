#!/bin/bash
# ============================================
# Garfenter Escuela (Canvas LMS) - Smoke Test
# ============================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/test-helpers.sh"

PRODUCT="canvas"
PROJECT_DIR="$(get_project_dir $PRODUCT)"
COMPOSE_FILE="$PROJECT_DIR/docker-compose.garfenter.yml"
APP_PORT="${CANVAS_PORT:-3000}"
APP_URL="http://localhost:$APP_PORT"

# Initialize test
init_test_results "$PRODUCT" "smoke"

log_info "Starting smoke test for Garfenter Escuela (Canvas LMS)"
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
wait_for_container "garfenter-escuela" 180 || {
    save_test_results "fail"
    exit 1
}

# Wait for HTTP to be ready (Canvas takes a long time)
wait_for_http "$APP_URL/health_check" 420 200 || {
    save_test_results "fail"
    exit 1
}

# Test 1: Health check endpoint
check_health "$APP_URL/health_check"

# Test 2: Login page accessible
check_http_status "$APP_URL/login/canvas" 200 "login_page"

# Test 3: API endpoint exists
check_http_status "$APP_URL/api/v1" 401 "api_requires_auth"

# Print summary and save results
print_summary
status=$?

save_test_results "$([ $status -eq 0 ] && echo 'pass' || echo 'fail')"

# Cleanup if requested
if [ "${CLEANUP:-false}" = "true" ]; then
    cleanup "$COMPOSE_FILE" "$PROJECT_DIR"
fi

exit $status
