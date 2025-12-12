#!/bin/bash
# ============================================
# Garfenter Cloud - Run All Infrastructure Tests
# Master script to run all infrastructure tests
# ============================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo ""
echo "============================================"
echo "  Garfenter Cloud - Infrastructure Tests"
echo "============================================"
echo ""

# Track overall results
TOTAL_PASSED=0
TOTAL_FAILED=0

run_test() {
    local test_name="$1"
    local test_script="$2"

    echo -e "${BLUE}>>> Running: $test_name${NC}"
    echo ""

    if "$SCRIPT_DIR/$test_script"; then
        echo -e "${GREEN}>>> $test_name: PASSED${NC}"
        ((TOTAL_PASSED++))
    else
        echo -e "${RED}>>> $test_name: FAILED${NC}"
        ((TOTAL_FAILED++))
    fi
    echo ""
    echo "--------------------------------------------"
    echo ""
}

# Run all infrastructure tests
run_test "Database Connectivity Tests" "test-database.sh"
run_test "Startup API Tests" "test-startup-api.sh"
run_test "Nginx Routing Tests" "test-nginx-routing.sh"

# Final summary
echo ""
echo "============================================"
echo "  Infrastructure Tests - Final Summary"
echo "============================================"
echo -e "  ${GREEN}Test Suites Passed:${NC} $TOTAL_PASSED"
echo -e "  ${RED}Test Suites Failed:${NC} $TOTAL_FAILED"
echo ""

if [ $TOTAL_FAILED -gt 0 ]; then
    echo -e "${RED}Some infrastructure tests FAILED${NC}"
    exit 1
else
    echo -e "${GREEN}All infrastructure tests PASSED${NC}"
    exit 0
fi
