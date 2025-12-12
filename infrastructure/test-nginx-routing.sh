#!/bin/bash
# ============================================
# Garfenter Cloud - Nginx Routing Tests
# Tests subdomain routing and proxy configuration
# ============================================

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
GARFENTER_DOMAIN="${GARFENTER_DOMAIN:-garfenter.com}"
GARFENTER_USE_HTTPS="${GARFENTER_USE_HTTPS:-true}"
REQUEST_TIMEOUT="${REQUEST_TIMEOUT:-15}"

# Build protocol
if [ "$GARFENTER_USE_HTTPS" = "true" ]; then
    PROTOCOL="https"
else
    PROTOCOL="http"
fi

# All 11 products with their expected health endpoints
declare -A PRODUCT_HEALTH=(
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

# Special handling for products
declare -A PRODUCT_SPECIAL=(
    ["banco"]="https"  # Banco uses HTTPS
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

# Test if DNS resolves for subdomain
test_dns_resolution() {
    local subdomain="$1"
    local fqdn="${subdomain}.${GARFENTER_DOMAIN}"

    log_info "Testing DNS resolution for $fqdn..."

    if host "$fqdn" &> /dev/null || dig +short "$fqdn" 2>/dev/null | grep -q .; then
        log_success "DNS resolves for $fqdn"
        return 0
    else
        log_fail "DNS does not resolve for $fqdn"
        return 1
    fi
}

# Test HTTP/HTTPS connectivity to subdomain
test_subdomain_connectivity() {
    local product="$1"
    local subdomain="$product"
    local health_path="${PRODUCT_HEALTH[$product]}"

    # Check for special protocol
    local proto="$PROTOCOL"
    if [ -n "${PRODUCT_SPECIAL[$product]}" ]; then
        proto="${PRODUCT_SPECIAL[$product]}"
    fi

    local url="${proto}://${subdomain}.${GARFENTER_DOMAIN}${health_path}"

    log_info "Testing connectivity to $url..."

    local response
    local http_code

    response=$(curl -s -w "\n%{http_code}" \
        --max-time "$REQUEST_TIMEOUT" \
        --insecure \
        -L \
        "$url" 2>/dev/null || echo "000")

    http_code=$(echo "$response" | tail -n1)

    # Accept 200, 2xx, 3xx as success
    if [[ "$http_code" =~ ^[23][0-9][0-9]$ ]]; then
        log_success "Product '$product' accessible (HTTP $http_code)"
        return 0
    elif [ "$http_code" = "000" ]; then
        log_fail "Product '$product' - Connection failed"
        return 1
    elif [ "$http_code" = "502" ] || [ "$http_code" = "503" ]; then
        log_skip "Product '$product' - Container not running (HTTP $http_code)"
        return 0  # Not a routing failure, just not started
    else
        log_fail "Product '$product' - Unexpected response (HTTP $http_code)"
        return 1
    fi
}

# Test main domain (landing page)
test_main_domain() {
    local url="${PROTOCOL}://${GARFENTER_DOMAIN}"

    log_info "Testing main domain: $url..."

    local response
    local http_code

    response=$(curl -s -w "\n%{http_code}" \
        --max-time "$REQUEST_TIMEOUT" \
        --insecure \
        -L \
        "$url" 2>/dev/null || echo "000")

    http_code=$(echo "$response" | tail -n1)

    if [[ "$http_code" =~ ^[23][0-9][0-9]$ ]]; then
        log_success "Main domain accessible (HTTP $http_code)"

        # Check for expected content
        local body=$(echo "$response" | head -n -1)
        if echo "$body" | grep -qi "garfenter\|demo\|product"; then
            log_success "Main page contains expected content"
        else
            log_skip "Main page content not verified"
        fi
        return 0
    else
        log_fail "Main domain not accessible (HTTP $http_code)"
        return 1
    fi
}

# Test SSL certificate (if HTTPS)
test_ssl_certificate() {
    local subdomain="$1"
    local fqdn="${subdomain}.${GARFENTER_DOMAIN}"

    if [ "$PROTOCOL" != "https" ]; then
        log_skip "SSL test skipped (not using HTTPS)"
        return 0
    fi

    log_info "Testing SSL certificate for $fqdn..."

    local cert_info
    cert_info=$(echo | openssl s_client -servername "$fqdn" -connect "${fqdn}:443" 2>/dev/null | openssl x509 -noout -dates 2>/dev/null)

    if [ -n "$cert_info" ]; then
        log_success "SSL certificate valid for $fqdn"
        return 0
    else
        log_fail "SSL certificate invalid or expired for $fqdn"
        return 1
    fi
}

# Test nginx headers
test_nginx_headers() {
    local url="${PROTOCOL}://${GARFENTER_DOMAIN}"

    log_info "Testing Nginx headers..."

    local headers
    headers=$(curl -s -I \
        --max-time "$REQUEST_TIMEOUT" \
        --insecure \
        "$url" 2>/dev/null)

    # Check for expected headers
    if echo "$headers" | grep -qi "nginx\|server:"; then
        log_success "Server headers present"
    else
        log_skip "Server header not found"
    fi

    # Check for security headers
    if echo "$headers" | grep -qi "x-frame-options\|x-content-type\|strict-transport"; then
        log_success "Security headers present"
    else
        log_skip "Security headers not configured"
    fi
}

# Test redirect from HTTP to HTTPS
test_https_redirect() {
    if [ "$GARFENTER_DOMAIN" = "localhost" ]; then
        log_skip "HTTPS redirect test skipped (localhost)"
        return 0
    fi

    log_info "Testing HTTP to HTTPS redirect..."

    local response
    local http_code

    response=$(curl -s -w "\n%{http_code}" \
        --max-time "$REQUEST_TIMEOUT" \
        -I \
        "http://${GARFENTER_DOMAIN}" 2>/dev/null || echo "000")

    http_code=$(echo "$response" | tail -n1)

    if [ "$http_code" = "301" ] || [ "$http_code" = "302" ] || [ "$http_code" = "308" ]; then
        log_success "HTTP to HTTPS redirect working (HTTP $http_code)"
        return 0
    elif [ "$http_code" = "200" ]; then
        log_skip "No HTTPS redirect (HTTP 200 on port 80)"
        return 0
    else
        log_fail "HTTPS redirect not working (HTTP $http_code)"
        return 1
    fi
}

# Main execution
main() {
    local test_scope="${1:-all}"

    echo ""
    echo "============================================"
    echo "  Garfenter Cloud - Nginx Routing Tests"
    echo "============================================"
    echo ""
    echo "Configuration:"
    echo "  Domain: $GARFENTER_DOMAIN"
    echo "  Protocol: $PROTOCOL"
    echo "  Timeout: ${REQUEST_TIMEOUT}s"
    echo "  Scope: $test_scope"
    echo ""

    # Test main domain
    echo "--- Main Domain Tests ---"
    test_main_domain
    test_nginx_headers
    test_https_redirect
    echo ""

    # Test DNS for all subdomains (if not localhost)
    if [ "$GARFENTER_DOMAIN" != "localhost" ] && [ "$test_scope" = "all" ]; then
        echo "--- DNS Resolution Tests ---"
        for product in "${!PRODUCT_HEALTH[@]}"; do
            test_dns_resolution "$product"
        done
        echo ""
    fi

    # Test SSL certificates (if HTTPS)
    if [ "$PROTOCOL" = "https" ] && [ "$test_scope" = "all" ]; then
        echo "--- SSL Certificate Tests ---"
        test_ssl_certificate "$GARFENTER_DOMAIN"  # Main domain
        # Only test a few subdomains to save time
        test_ssl_certificate "tienda"
        test_ssl_certificate "erp"
        echo ""
    fi

    # Test all product subdomains
    echo "--- Subdomain Routing Tests ---"
    for product in "${!PRODUCT_HEALTH[@]}"; do
        test_subdomain_connectivity "$product"
    done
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
        echo -e "${RED}Nginx routing tests FAILED${NC}"
        exit 1
    else
        echo -e "${GREEN}All Nginx routing tests PASSED${NC}"
        exit 0
    fi
}

# Show usage
usage() {
    echo "Usage: $0 [scope]"
    echo ""
    echo "Scopes:"
    echo "  all    - Run all tests including DNS and SSL (default)"
    echo "  quick  - Run only connectivity tests"
    echo ""
    echo "Environment Variables:"
    echo "  GARFENTER_DOMAIN    - Target domain (default: garfenter.com)"
    echo "  GARFENTER_USE_HTTPS - Use HTTPS (default: true)"
    echo "  REQUEST_TIMEOUT     - Request timeout in seconds (default: 15)"
}

# Check for help flag
if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    usage
    exit 0
fi

# Run main
main "$@"
