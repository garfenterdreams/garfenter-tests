#!/bin/bash
# ============================================
# Garfenter Cloud - Startup API Tests
# Tests the /api/start/<product> endpoints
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
GARFENTER_USE_HTTPS="${GARFENTER_USE_HTTPS:-false}"
API_TIMEOUT="${API_TIMEOUT:-30}"

# Build base URL
if [ "$GARFENTER_USE_HTTPS" = "true" ]; then
    BASE_URL="https://${GARFENTER_DOMAIN}"
else
    BASE_URL="http://${GARFENTER_DOMAIN}"
fi

# All 11 products
PRODUCTS=(
    "tienda"
    "mercado"
    "pos"
    "contable"
    "erp"
    "clientes"
    "inmuebles"
    "campo"
    "banco"
    "salud"
    "educacion"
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

# Test API status endpoint
test_api_status() {
    log_info "Testing API status endpoint..."

    local response
    local http_code

    response=$(curl -s -w "\n%{http_code}" "${BASE_URL}/api/status" --max-time "$API_TIMEOUT" 2>/dev/null || echo "000")
    http_code=$(echo "$response" | tail -n1)

    if [ "$http_code" = "200" ]; then
        log_success "API status endpoint responding (HTTP $http_code)"

        # Parse and display status
        local body=$(echo "$response" | head -n -1)
        if command -v jq &> /dev/null; then
            echo "  Status: $(echo "$body" | jq -r '.status // "unknown"' 2>/dev/null || echo "$body")"
        fi
        return 0
    else
        log_fail "API status endpoint failed (HTTP $http_code)"
        return 1
    fi
}

# Test product start endpoint
test_product_start() {
    local product="$1"
    local dry_run="${2:-true}"

    log_info "Testing start endpoint for '$product'..."

    local url="${BASE_URL}/api/start/${product}"
    local response
    local http_code

    if [ "$dry_run" = "true" ]; then
        # GET request to check endpoint exists (doesn't actually start)
        response=$(curl -s -w "\n%{http_code}" "$url" --max-time "$API_TIMEOUT" 2>/dev/null || echo "000")
    else
        # POST request to actually start the product
        response=$(curl -s -w "\n%{http_code}" -X POST "$url" --max-time "$API_TIMEOUT" 2>/dev/null || echo "000")
    fi

    http_code=$(echo "$response" | tail -n1)
    local body=$(echo "$response" | head -n -1)

    # Accept 200, 202 (accepted), or 409 (already running) as valid responses
    if [[ "$http_code" =~ ^(200|202|409)$ ]]; then
        log_success "Product '$product' start endpoint valid (HTTP $http_code)"
        return 0
    elif [ "$http_code" = "404" ]; then
        log_fail "Product '$product' start endpoint not found (HTTP 404)"
        return 1
    elif [ "$http_code" = "000" ]; then
        log_fail "Product '$product' - API unreachable"
        return 1
    else
        log_fail "Product '$product' start failed (HTTP $http_code)"
        return 1
    fi
}

# Test product stop endpoint
test_product_stop() {
    local product="$1"

    log_info "Testing stop endpoint for '$product'..."

    local url="${BASE_URL}/api/stop/${product}"
    local response
    local http_code

    # GET request to check endpoint exists
    response=$(curl -s -w "\n%{http_code}" "$url" --max-time "$API_TIMEOUT" 2>/dev/null || echo "000")
    http_code=$(echo "$response" | tail -n1)

    # Accept 200, 202, or 404 (product not running) as valid
    if [[ "$http_code" =~ ^(200|202|404)$ ]]; then
        log_success "Product '$product' stop endpoint valid (HTTP $http_code)"
        return 0
    elif [ "$http_code" = "000" ]; then
        log_fail "Product '$product' - API unreachable"
        return 1
    else
        log_fail "Product '$product' stop endpoint returned unexpected (HTTP $http_code)"
        return 1
    fi
}

# Test API health endpoint
test_api_health() {
    log_info "Testing API health endpoint..."

    local response
    local http_code

    response=$(curl -s -w "\n%{http_code}" "${BASE_URL}/api/health" --max-time "$API_TIMEOUT" 2>/dev/null || echo "000")
    http_code=$(echo "$response" | tail -n1)

    if [[ "$http_code" =~ ^(200|404)$ ]]; then
        if [ "$http_code" = "200" ]; then
            log_success "API health endpoint available (HTTP $http_code)"
        else
            log_skip "API health endpoint not implemented (HTTP 404)"
        fi
        return 0
    else
        log_fail "API health endpoint failed (HTTP $http_code)"
        return 1
    fi
}

# Test all products endpoint (list)
test_products_list() {
    log_info "Testing products list endpoint..."

    local response
    local http_code

    response=$(curl -s -w "\n%{http_code}" "${BASE_URL}/api/products" --max-time "$API_TIMEOUT" 2>/dev/null || echo "000")
    http_code=$(echo "$response" | tail -n1)

    if [ "$http_code" = "200" ]; then
        log_success "Products list endpoint available (HTTP $http_code)"

        # Try to parse and count products
        local body=$(echo "$response" | head -n -1)
        if command -v jq &> /dev/null; then
            local count=$(echo "$body" | jq '. | length' 2>/dev/null || echo "unknown")
            echo "  Products listed: $count"
        fi
        return 0
    elif [ "$http_code" = "404" ]; then
        log_skip "Products list endpoint not implemented"
        return 0
    else
        log_fail "Products list endpoint failed (HTTP $http_code)"
        return 1
    fi
}

# Main execution
main() {
    local test_mode="${1:-dry-run}"

    echo ""
    echo "============================================"
    echo "  Garfenter Cloud - Startup API Tests"
    echo "============================================"
    echo ""
    echo "Configuration:"
    echo "  Base URL: $BASE_URL"
    echo "  Timeout: ${API_TIMEOUT}s"
    echo "  Mode: $test_mode"
    echo ""

    # Test API availability
    echo "--- API Availability ---"
    test_api_status
    test_api_health
    test_products_list
    echo ""

    # Test each product's start endpoint
    echo "--- Product Start Endpoints ---"
    for product in "${PRODUCTS[@]}"; do
        test_product_start "$product" "true"
    done
    echo ""

    # Test stop endpoints (optional)
    if [ "$test_mode" = "full" ]; then
        echo "--- Product Stop Endpoints ---"
        for product in "${PRODUCTS[@]}"; do
            test_product_stop "$product"
        done
        echo ""
    fi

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
        echo -e "${RED}Startup API tests FAILED${NC}"
        exit 1
    else
        echo -e "${GREEN}All Startup API tests PASSED${NC}"
        exit 0
    fi
}

# Show usage
usage() {
    echo "Usage: $0 [mode]"
    echo ""
    echo "Modes:"
    echo "  dry-run  - Test endpoints without starting products (default)"
    echo "  full     - Test all endpoints including stop"
    echo ""
    echo "Environment Variables:"
    echo "  GARFENTER_DOMAIN    - Target domain (default: localhost)"
    echo "  GARFENTER_USE_HTTPS - Use HTTPS (default: false)"
    echo "  API_TIMEOUT         - Request timeout in seconds (default: 30)"
}

# Check for help flag
if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    usage
    exit 0
fi

# Run main
main "$@"
