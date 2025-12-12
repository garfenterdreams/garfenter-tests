#!/bin/bash
# ============================================
# Garfenter Banco (Fineract) - Smoke Test
# ============================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/test-helpers.sh"

PRODUCT="fineract"
PROJECT_DIR="$(get_project_dir $PRODUCT)"
COMPOSE_FILE="$PROJECT_DIR/docker-compose.garfenter.yml"
APP_PORT="${FINERACT_PORT:-8443}"
APP_URL="https://localhost:$APP_PORT"

# Initialize test
init_test_results "$PRODUCT" "smoke"

log_info "Starting smoke test for Garfenter Banco (Fineract)"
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
wait_for_container "garfenter-banco" 120 || {
    save_test_results "fail"
    exit 1
}

# Wait for HTTP to be ready (Fineract takes time, uses HTTPS)
wait_for_http "$APP_URL/fineract-provider/actuator/health" 300 200 || {
    # Try without SSL verification
    log_info "Trying with insecure connection..."
    local elapsed=0
    while [ $elapsed -lt 60 ]; do
        http_code=$(curl -sk -o /dev/null -w "%{http_code}" "$APP_URL/fineract-provider/actuator/health" 2>/dev/null)
        if [ "$http_code" = "200" ]; then
            break
        fi
        sleep 5
        elapsed=$((elapsed + 5))
    done
}

# Test 1: Actuator health endpoint (HTTPS, self-signed cert)
check_http_status "$APP_URL/fineract-provider/actuator/health" 200 "health_endpoint" "true"

# Test 2: API info endpoint
check_http_status "$APP_URL/fineract-provider/api/v1/info" 200 "api_info" "true"

# Test 3: Check Swagger UI available
check_http_status "$APP_URL/fineract-provider/swagger-ui/index.html" 200 "swagger_ui" "true"

# Print summary and save results
print_summary
status=$?

save_test_results "$([ $status -eq 0 ] && echo 'pass' || echo 'fail')"

# Cleanup if requested
if [ "${CLEANUP:-false}" = "true" ]; then
    cleanup "$COMPOSE_FILE" "$PROJECT_DIR"
fi

exit $status
