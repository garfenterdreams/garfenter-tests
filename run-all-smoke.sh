#!/bin/bash
# ============================================
# Garfenter Products - Master Smoke Test Runner
# ============================================
# Runs smoke tests for all 12 Garfenter products
# Usage: ./run-all-smoke.sh [options]
#
# Options:
#   --product <name>    Run tests for a specific product only
#   --parallel          Run tests in parallel (requires more resources)
#   --cleanup           Clean up containers after each test
#   --skip-start        Skip starting containers (assumes already running)
#   --save-baseline     Save results as baseline for comparison
#   --compare-baseline  Compare results with baseline
#   --help              Show this help message
# ============================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SMOKE_DIR="$SCRIPT_DIR/smoke"
REPORTS_DIR="$SCRIPT_DIR/reports"
BASELINE_DIR="$SCRIPT_DIR/baseline"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# All products
PRODUCTS=(
    "saleor"
    "twenty"
    "odoo"
    "fineract"
    "hmis"
    "canvas"
    "ospos"
    "spurt"
    "bigcapital"
    "condo"
    "ubereatsclone"
    "farmos"
)

# Function to get product display name (macOS compatible - no associative arrays)
get_product_name() {
    case "$1" in
        saleor) echo "Garfenter Tienda" ;;
        twenty) echo "Garfenter Clientes" ;;
        odoo) echo "Garfenter ERP" ;;
        fineract) echo "Garfenter Banco" ;;
        hmis) echo "Garfenter Salud" ;;
        canvas) echo "Garfenter Escuela" ;;
        ospos) echo "Garfenter POS" ;;
        spurt) echo "Garfenter Mercado" ;;
        bigcapital) echo "Garfenter Contable" ;;
        condo) echo "Garfenter Inmuebles" ;;
        ubereatsclone) echo "Garfenter Delivery" ;;
        farmos) echo "Garfenter Campo" ;;
        *) echo "$1" ;;
    esac
}

# Options
PARALLEL=false
CLEANUP=false
SKIP_START=false
SAVE_BASELINE=false
COMPARE_BASELINE=false
SPECIFIC_PRODUCT=""

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --product)
            SPECIFIC_PRODUCT="$2"
            shift 2
            ;;
        --parallel)
            PARALLEL=true
            shift
            ;;
        --cleanup)
            CLEANUP=true
            shift
            ;;
        --skip-start)
            SKIP_START=true
            shift
            ;;
        --save-baseline)
            SAVE_BASELINE=true
            shift
            ;;
        --compare-baseline)
            COMPARE_BASELINE=true
            shift
            ;;
        --help)
            echo "Usage: $0 [options]"
            echo ""
            echo "Options:"
            echo "  --product <name>    Run tests for a specific product only"
            echo "  --parallel          Run tests in parallel"
            echo "  --cleanup           Clean up containers after each test"
            echo "  --skip-start        Skip starting containers"
            echo "  --save-baseline     Save results as baseline"
            echo "  --compare-baseline  Compare results with baseline"
            echo "  --help              Show this help message"
            echo ""
            echo "Available products:"
            for p in "${PRODUCTS[@]}"; do
                echo "  - $p ($(get_product_name "$p"))"
            done
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

# Create directories
mkdir -p "$REPORTS_DIR"
mkdir -p "$BASELINE_DIR"

# Print header
echo ""
echo "============================================"
echo "   GARFENTER PRODUCTS - SMOKE TESTS"
echo "============================================"
echo "Started: $(date)"
echo ""

# Check Docker is running
if ! docker info > /dev/null 2>&1; then
    echo -e "${RED}ERROR: Docker is not running${NC}"
    exit 1
fi

# Function to run a single product test
run_product_test() {
    local product="$1"
    local test_script="$SMOKE_DIR/test-${product}.sh"
    local product_name=$(get_product_name "$product")

    echo -e "${BLUE}Testing: $product_name ($product)${NC}"

    if [ ! -f "$test_script" ]; then
        echo -e "${RED}  Test script not found: $test_script${NC}"
        return 1
    fi

    # Export options
    export CLEANUP="$CLEANUP"
    export SKIP_START="$SKIP_START"
    export REPORTS_DIR="$REPORTS_DIR"

    # Run the test
    if bash "$test_script"; then
        echo -e "${GREEN}  PASSED${NC}"
        return 0
    else
        echo -e "${RED}  FAILED${NC}"
        return 1
    fi
}

# Results tracking
PASSED_PRODUCTS=""
FAILED_PRODUCTS=""
PASSED_COUNT=0
FAILED_COUNT=0
START_TIME=$(date +%s)

# Determine which products to test
if [ -n "$SPECIFIC_PRODUCT" ]; then
    PRODUCTS_TO_TEST=("$SPECIFIC_PRODUCT")
else
    PRODUCTS_TO_TEST=("${PRODUCTS[@]}")
fi

TOTAL_COUNT=${#PRODUCTS_TO_TEST[@]}

# Run tests
if [ "$PARALLEL" = true ]; then
    echo "Running tests in parallel..."
    echo ""

    # Create temp directory for results
    TEMP_RESULTS=$(mktemp -d)

    # Run all tests in parallel
    for product in "${PRODUCTS_TO_TEST[@]}"; do
        (
            if run_product_test "$product" > "$TEMP_RESULTS/${product}.log" 2>&1; then
                echo "pass" > "$TEMP_RESULTS/${product}.status"
            else
                echo "fail" > "$TEMP_RESULTS/${product}.status"
            fi
        ) &
    done

    # Wait for all
    wait

    # Collect results
    for product in "${PRODUCTS_TO_TEST[@]}"; do
        cat "$TEMP_RESULTS/${product}.log"
        if [ "$(cat "$TEMP_RESULTS/${product}.status")" = "pass" ]; then
            PASSED_PRODUCTS="$PASSED_PRODUCTS $product"
            PASSED_COUNT=$((PASSED_COUNT + 1))
        else
            FAILED_PRODUCTS="$FAILED_PRODUCTS $product"
            FAILED_COUNT=$((FAILED_COUNT + 1))
        fi
    done

    rm -rf "$TEMP_RESULTS"
else
    echo "Running tests sequentially..."
    echo ""

    for product in "${PRODUCTS_TO_TEST[@]}"; do
        echo ""
        echo "--------------------------------------------"
        if run_product_test "$product"; then
            PASSED_PRODUCTS="$PASSED_PRODUCTS $product"
            PASSED_COUNT=$((PASSED_COUNT + 1))
        else
            FAILED_PRODUCTS="$FAILED_PRODUCTS $product"
            FAILED_COUNT=$((FAILED_COUNT + 1))
        fi
    done
fi

# Calculate duration
END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

# Generate passed/failed arrays for JSON
PASSED_JSON=""
for p in $PASSED_PRODUCTS; do
    [ -n "$PASSED_JSON" ] && PASSED_JSON="$PASSED_JSON,"
    PASSED_JSON="$PASSED_JSON\"$p\""
done

FAILED_JSON=""
for p in $FAILED_PRODUCTS; do
    [ -n "$FAILED_JSON" ] && FAILED_JSON="$FAILED_JSON,"
    FAILED_JSON="$FAILED_JSON\"$p\""
done

# Generate summary report
SUMMARY_FILE="$REPORTS_DIR/smoke-summary.json"
cat > "$SUMMARY_FILE" << EOF
{
  "timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "phase": "smoke",
  "duration_seconds": $DURATION,
  "total": $TOTAL_COUNT,
  "passed": $PASSED_COUNT,
  "failed": $FAILED_COUNT,
  "passed_products": [$PASSED_JSON],
  "failed_products": [$FAILED_JSON]
}
EOF

# Print summary
echo ""
echo "============================================"
echo "           SMOKE TEST SUMMARY"
echo "============================================"
echo "Duration: ${DURATION}s"
echo "Total:    $TOTAL_COUNT"
echo -e "Passed:   ${GREEN}${PASSED_COUNT}${NC}"
echo -e "Failed:   ${RED}${FAILED_COUNT}${NC}"
echo ""

if [ $PASSED_COUNT -gt 0 ]; then
    echo -e "${GREEN}Passed:${NC}"
    for p in $PASSED_PRODUCTS; do
        echo "  - $(get_product_name "$p") ($p)"
    done
fi

if [ $FAILED_COUNT -gt 0 ]; then
    echo ""
    echo -e "${RED}Failed:${NC}"
    for p in $FAILED_PRODUCTS; do
        echo "  - $(get_product_name "$p") ($p)"
    done
fi

echo ""
echo "Results saved to: $SUMMARY_FILE"

# Save baseline if requested
if [ "$SAVE_BASELINE" = true ]; then
    cp "$SUMMARY_FILE" "$BASELINE_DIR/smoke-baseline.json"
    echo "Baseline saved to: $BASELINE_DIR/smoke-baseline.json"
fi

# Compare with baseline if requested
if [ "$COMPARE_BASELINE" = true ] && [ -f "$BASELINE_DIR/smoke-baseline.json" ]; then
    echo ""
    echo "============================================"
    echo "       BASELINE COMPARISON"
    echo "============================================"

    BASELINE_PASSED=$(grep -o '"passed": [0-9]*' "$BASELINE_DIR/smoke-baseline.json" | grep -o '[0-9]*')

    if [ "$PASSED_COUNT" -ge "$BASELINE_PASSED" ]; then
        echo -e "${GREEN}No regression detected${NC}"
        echo "Baseline passed: $BASELINE_PASSED"
        echo "Current passed:  $PASSED_COUNT"
    else
        echo -e "${RED}REGRESSION DETECTED${NC}"
        echo "Baseline passed: $BASELINE_PASSED"
        echo "Current passed:  $PASSED_COUNT"
        echo "Difference: $((BASELINE_PASSED - PASSED_COUNT)) fewer passing tests"
    fi
fi

echo ""
echo "Finished: $(date)"
echo "============================================"

# Exit with error if any tests failed
if [ $FAILED_COUNT -gt 0 ]; then
    exit 1
fi

exit 0
