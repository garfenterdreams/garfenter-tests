#!/bin/bash
# ============================================
# Garfenter Test Helpers Library
# ============================================
# Shared functions for testing Garfenter products
# macOS compatible (no timeout command required)
# ============================================

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# ============================================
# Remote Testing Configuration
# ============================================
# Set these environment variables to test against remote environments:
#   GARFENTER_DOMAIN=garfenter.com
#   GARFENTER_USE_HTTPS=true
#   GARFENTER_SKIP_DOCKER=true  (skip Docker container checks)
# ============================================
GARFENTER_DOMAIN="${GARFENTER_DOMAIN:-localhost}"
GARFENTER_USE_HTTPS="${GARFENTER_USE_HTTPS:-false}"
GARFENTER_SKIP_DOCKER="${GARFENTER_SKIP_DOCKER:-false}"

# Test results directory
REPORTS_DIR="${REPORTS_DIR:-$(dirname "$0")/../reports}"

# ============================================
# Product URL Configuration
# ============================================
# Maps product name to subdomain and default port
declare -A PRODUCT_SUBDOMAINS=(
    ["tienda"]="tienda"
    ["mercado"]="mercado"
    ["pos"]="pos"
    ["contable"]="contable"
    ["erp"]="erp"
    ["clientes"]="clientes"
    ["inmuebles"]="inmuebles"
    ["campo"]="campo"
    ["banco"]="banco"
    ["salud"]="salud"
    ["educacion"]="educacion"
)

declare -A PRODUCT_PORTS=(
    ["tienda"]="8000"
    ["mercado"]="9000"
    ["pos"]="80"
    ["contable"]="3000"
    ["erp"]="8069"
    ["clientes"]="3000"
    ["inmuebles"]="3000"
    ["campo"]="80"
    ["banco"]="8443"
    ["salud"]="8080"
    ["educacion"]="3000"
)

declare -A PRODUCT_HEALTH_PATHS=(
    ["tienda"]="/health/"
    ["mercado"]="/api"
    ["pos"]="/"
    ["contable"]="/api/health"
    ["erp"]="/web/health"
    ["clientes"]="/healthz"
    ["inmuebles"]="/api/_health"
    ["campo"]="/"
    ["banco"]="/fineract-provider/actuator/health"
    ["salud"]="/garfenter-salud/faces/index.xhtml"
    ["educacion"]="/health_check"
)

# Build product URL based on environment
# Usage: get_product_url "tienda" "/health/"
get_product_url() {
    local product="$1"
    local path="${2:-}"
    local subdomain="${PRODUCT_SUBDOMAINS[$product]:-$product}"
    local port="${PRODUCT_PORTS[$product]:-80}"

    if [ "$GARFENTER_DOMAIN" = "localhost" ]; then
        # Local Docker testing
        echo "http://localhost:${port}${path}"
    else
        # Remote subdomain testing
        local protocol="http"
        if [ "$GARFENTER_USE_HTTPS" = "true" ]; then
            protocol="https"
        fi
        # For banco, always use HTTPS
        if [ "$product" = "banco" ]; then
            protocol="https"
        fi
        echo "${protocol}://${subdomain}.${GARFENTER_DOMAIN}${path}"
    fi
}

# Get product health URL
get_health_url() {
    local product="$1"
    local health_path="${PRODUCT_HEALTH_PATHS[$product]:-/}"
    get_product_url "$product" "$health_path"
}

# Check if running in remote mode
is_remote_mode() {
    [ "$GARFENTER_DOMAIN" != "localhost" ]
}

# Initialize test results
init_test_results() {
    local product="$1"
    local phase="$2"

    export TEST_PRODUCT="$product"
    export TEST_PHASE="$phase"
    export TEST_START_TIME=$(date +%s)
    export TEST_RESULTS=()
    export TEST_ERRORS=()

    mkdir -p "$REPORTS_DIR"
}

# Log functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[PASS]${NC} $1"
}

log_error() {
    echo -e "${RED}[FAIL]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

# Wait for container to be running (not necessarily healthy)
wait_for_container() {
    local container_name="$1"
    local max_wait="${2:-120}"  # Default 2 minutes
    local interval="${3:-5}"

    log_info "Waiting for container '$container_name' to be running..."

    local elapsed=0
    while [ $elapsed -lt $max_wait ]; do
        local status=$(docker inspect --format='{{.State.Status}}' "$container_name" 2>/dev/null)

        if [ "$status" = "running" ]; then
            log_success "Container '$container_name' is running"
            return 0
        fi

        sleep $interval
        elapsed=$((elapsed + interval))
    done

    log_error "Container '$container_name' did not start within ${max_wait}s"
    return 1
}

# Wait for container to be healthy (if health check defined)
wait_for_healthy() {
    local container_name="$1"
    local max_wait="${2:-300}"  # Default 5 minutes
    local interval="${3:-10}"

    log_info "Waiting for container '$container_name' to be healthy..."

    local elapsed=0
    while [ $elapsed -lt $max_wait ]; do
        local health=$(docker inspect --format='{{.State.Health.Status}}' "$container_name" 2>/dev/null)

        if [ "$health" = "healthy" ]; then
            log_success "Container '$container_name' is healthy"
            return 0
        elif [ -z "$health" ] || [ "$health" = "<no value>" ]; then
            # No health check defined, just check if running
            local status=$(docker inspect --format='{{.State.Status}}' "$container_name" 2>/dev/null)
            if [ "$status" = "running" ]; then
                log_success "Container '$container_name' is running (no health check defined)"
                return 0
            fi
        fi

        sleep $interval
        elapsed=$((elapsed + interval))
    done

    log_error "Container '$container_name' did not become healthy within ${max_wait}s"
    return 1
}

# Wait for HTTP endpoint to respond (macOS compatible - no timeout command)
wait_for_http() {
    local url="$1"
    local max_wait="${2:-180}"  # Default 3 minutes
    local interval="${3:-5}"
    local expected_code="${4:-200}"

    log_info "Waiting for HTTP endpoint: $url"

    local elapsed=0
    while [ $elapsed -lt $max_wait ]; do
        # Use curl with timeout
        local http_code=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 5 --max-time 10 "$url" 2>/dev/null)

        if [ "$http_code" = "$expected_code" ]; then
            log_success "HTTP endpoint $url returned $http_code"
            return 0
        fi

        # Also accept 3xx redirects as "alive"
        if [[ "$http_code" =~ ^3[0-9][0-9]$ ]]; then
            log_success "HTTP endpoint $url returned redirect $http_code"
            return 0
        fi

        sleep $interval
        elapsed=$((elapsed + interval))
    done

    log_error "HTTP endpoint $url did not respond with $expected_code within ${max_wait}s (last: $http_code)"
    return 1
}

# Check health endpoint and validate response
check_health() {
    local url="$1"
    local expected_content="${2:-}"  # Optional content to check
    local insecure="${3:-false}"     # Set to true for HTTPS with self-signed certs

    log_info "Checking health endpoint: $url"

    local curl_opts="-s --connect-timeout 10 --max-time 30"
    if [ "$insecure" = "true" ]; then
        curl_opts="$curl_opts -k"
    fi

    local response=$(curl $curl_opts "$url" 2>/dev/null)
    local http_code=$(curl $curl_opts -o /dev/null -w "%{http_code}" "$url" 2>/dev/null)

    if [ "$http_code" != "200" ]; then
        log_error "Health check failed: HTTP $http_code"
        record_test_result "health_check" "fail" "HTTP code: $http_code"
        return 1
    fi

    if [ -n "$expected_content" ]; then
        if echo "$response" | grep -q "$expected_content"; then
            log_success "Health check passed: HTTP 200, content contains '$expected_content'"
            record_test_result "health_check" "pass" ""
            return 0
        else
            log_error "Health check failed: content does not contain '$expected_content'"
            record_test_result "health_check" "fail" "Missing expected content"
            return 1
        fi
    fi

    log_success "Health check passed: HTTP 200"
    record_test_result "health_check" "pass" ""
    return 0
}

# Check if response contains specific text (localization-safe check)
check_response_contains() {
    local url="$1"
    local pattern="$2"
    local test_name="${3:-content_check}"

    log_info "Checking if $url contains pattern: $pattern"

    local response=$(curl -s --connect-timeout 10 --max-time 30 "$url" 2>/dev/null)

    if echo "$response" | grep -qE "$pattern"; then
        log_success "Content check passed: found pattern"
        record_test_result "$test_name" "pass" ""
        return 0
    else
        log_error "Content check failed: pattern not found"
        record_test_result "$test_name" "fail" "Pattern not found: $pattern"
        return 1
    fi
}

# Check HTTP status code only
check_http_status() {
    local url="$1"
    local expected_code="${2:-200}"
    local test_name="${3:-http_status}"
    local insecure="${4:-false}"

    log_info "Checking HTTP status of $url (expecting $expected_code)"

    local curl_opts="-s -o /dev/null -w %{http_code} --connect-timeout 10 --max-time 30"
    if [ "$insecure" = "true" ]; then
        curl_opts="$curl_opts -k"
    fi

    local http_code=$(curl $curl_opts "$url" 2>/dev/null)

    if [ "$http_code" = "$expected_code" ]; then
        log_success "HTTP status check passed: $http_code"
        record_test_result "$test_name" "pass" ""
        return 0
    else
        log_error "HTTP status check failed: expected $expected_code, got $http_code"
        record_test_result "$test_name" "fail" "Expected: $expected_code, Got: $http_code"
        return 1
    fi
}

# Check GraphQL endpoint responds
check_graphql() {
    local url="$1"
    local query="${2:-{__schema{types{name}}}}"
    local test_name="${3:-graphql_check}"

    log_info "Checking GraphQL endpoint: $url"

    local response=$(curl -s --connect-timeout 10 --max-time 30 \
        -X POST \
        -H "Content-Type: application/json" \
        -d "{\"query\": \"$query\"}" \
        "$url" 2>/dev/null)

    # Check if response contains "data" (successful GraphQL response)
    if echo "$response" | grep -q '"data"'; then
        log_success "GraphQL endpoint responding"
        record_test_result "$test_name" "pass" ""
        return 0
    elif echo "$response" | grep -q '"errors"'; then
        # GraphQL errors are still a valid response (endpoint works)
        log_warning "GraphQL endpoint returned errors (but is responding)"
        record_test_result "$test_name" "pass" "GraphQL errors in response"
        return 0
    else
        log_error "GraphQL endpoint not responding properly"
        record_test_result "$test_name" "fail" "Invalid response"
        return 1
    fi
}

# Check REST API endpoint returns JSON
check_rest_json() {
    local url="$1"
    local test_name="${2:-rest_json_check}"
    local method="${3:-GET}"

    log_info "Checking REST endpoint: $url"

    local response=$(curl -s --connect-timeout 10 --max-time 30 -X "$method" "$url" 2>/dev/null)
    local http_code=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 10 --max-time 30 -X "$method" "$url" 2>/dev/null)

    # Check if response starts with { or [ (valid JSON)
    if echo "$response" | grep -qE '^[[:space:]]*[\{\[]'; then
        log_success "REST endpoint returned valid JSON (HTTP $http_code)"
        record_test_result "$test_name" "pass" ""
        return 0
    else
        log_error "REST endpoint did not return valid JSON"
        record_test_result "$test_name" "fail" "Not valid JSON"
        return 1
    fi
}

# Record individual test result
record_test_result() {
    local test_name="$1"
    local status="$2"
    local error_msg="${3:-}"
    local duration="${4:-0}"

    # Store result (this is a simple approach; in production use jq)
    TEST_RESULTS+=("{\"name\":\"$test_name\",\"status\":\"$status\",\"duration\":$duration}")

    if [ "$status" = "fail" ] && [ -n "$error_msg" ]; then
        TEST_ERRORS+=("$test_name: $error_msg")
    fi
}

# Save test results to JSON file
save_test_results() {
    local status="${1:-pass}"

    local end_time=$(date +%s)
    local duration=$((end_time - TEST_START_TIME))
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

    local results_json=""
    for result in "${TEST_RESULTS[@]}"; do
        if [ -n "$results_json" ]; then
            results_json="$results_json,$result"
        else
            results_json="$result"
        fi
    done

    local errors_json=""
    for error in "${TEST_ERRORS[@]}"; do
        if [ -n "$errors_json" ]; then
            errors_json="$errors_json,\"$error\""
        else
            errors_json="\"$error\""
        fi
    done

    local output_file="$REPORTS_DIR/${TEST_PRODUCT}-${TEST_PHASE}-results.json"

    cat > "$output_file" << EOF
{
  "timestamp": "$timestamp",
  "product": "$TEST_PRODUCT",
  "phase": "$TEST_PHASE",
  "status": "$status",
  "duration_seconds": $duration,
  "tests": [$results_json],
  "errors": [$errors_json]
}
EOF

    log_info "Results saved to: $output_file"
}

# Cleanup containers
cleanup() {
    local compose_file="$1"
    local project_dir="$2"

    if [ -n "$compose_file" ] && [ -f "$compose_file" ]; then
        log_info "Cleaning up containers..."
        (cd "$project_dir" && docker compose -f "$compose_file" down -v 2>/dev/null)
    fi
}

# Start containers for testing
start_containers() {
    local compose_file="$1"
    local project_dir="$2"

    log_info "Starting containers from $compose_file..."

    if [ ! -f "$compose_file" ]; then
        log_error "Compose file not found: $compose_file"
        return 1
    fi

    (cd "$project_dir" && docker compose -f "$(basename "$compose_file")" up -d 2>&1)

    if [ $? -ne 0 ]; then
        log_error "Failed to start containers"
        return 1
    fi

    log_success "Containers started"
    return 0
}

# Print test summary
print_summary() {
    local total_tests=${#TEST_RESULTS[@]}
    local passed=0
    local failed=0

    for result in "${TEST_RESULTS[@]}"; do
        if echo "$result" | grep -q '"status":"pass"'; then
            passed=$((passed + 1))
        else
            failed=$((failed + 1))
        fi
    done

    echo ""
    echo "============================================"
    echo "TEST SUMMARY: $TEST_PRODUCT ($TEST_PHASE)"
    echo "============================================"
    echo "Total: $total_tests | Passed: $passed | Failed: $failed"

    if [ $failed -gt 0 ]; then
        echo -e "${RED}RESULT: FAILED${NC}"
        return 1
    else
        echo -e "${GREEN}RESULT: PASSED${NC}"
        return 0
    fi
}

# Get project base directory
get_project_dir() {
    local product="$1"
    local base_dir="/Users/garfenter/development/products"

    case "$product" in
        saleor) echo "$base_dir/ecommerce/saleor" ;;
        twenty) echo "$base_dir/erp-crm/twenty" ;;
        odoo) echo "$base_dir/erp-crm/odoo" ;;
        fineract) echo "$base_dir/fintech/fineract" ;;
        hmis) echo "$base_dir/healthcare/hmis" ;;
        canvas) echo "$base_dir/education/canvas-lms" ;;
        ospos) echo "$base_dir/pos/opensourcepos" ;;
        spurt) echo "$base_dir/marketplace/spurtcommerce" ;;
        bigcapital) echo "$base_dir/accounting/bigcapital" ;;
        condo) echo "$base_dir/realestate/condo" ;;
        ubereatsclone) echo "$base_dir/food-delivery/uber-eats-clone" ;;
        farmos) echo "$base_dir/agriculture/farmOS" ;;
        *) echo "" ;;
    esac
}

# Export functions
export -f log_info log_success log_error log_warning
export -f wait_for_container wait_for_healthy wait_for_http
export -f check_health check_response_contains check_http_status
export -f check_graphql check_rest_json
export -f record_test_result save_test_results print_summary
export -f init_test_results cleanup start_containers get_project_dir
export -f get_product_url get_health_url is_remote_mode

# Export arrays for product configuration
export GARFENTER_DOMAIN GARFENTER_USE_HTTPS GARFENTER_SKIP_DOCKER
