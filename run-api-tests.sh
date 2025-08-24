#!/bin/bash

# API Testing Script using Newman
# This script allows you to run Postman collections locally with Newman

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Print colored output
print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Default values
BASE_URL="http://localhost:8091"
REPORTS_DIR="./newman-reports"
ENVIRONMENT_FILE="./postman-environment.json"

# Help function
show_help() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -u, --url URL        Base URL for API (default: http://localhost:8091)"
    echo "  -r, --reports DIR    Reports directory (default: ./newman-reports)"
    echo "  -e, --env FILE       Environment file (default: ./postman-environment.json)"
    echo "  -c, --collection NAME Run specific collection (UC01, UC02, UC03, or all)"
    echo "  -h, --help           Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0                                    # Run all collections with default settings"
    echo "  $0 -c UC01                          # Run only UC01 collection"
    echo "  $0 -u http://localhost:8080         # Use different base URL"
    echo "  $0 -r /tmp/reports                  # Use different reports directory"
}

# Parse command line arguments
COLLECTION="all"
while [[ $# -gt 0 ]]; do
    case $1 in
        -u|--url)
            BASE_URL="$2"
            shift 2
            ;;
        -r|--reports)
            REPORTS_DIR="$2"
            shift 2
            ;;
        -e|--env)
            ENVIRONMENT_FILE="$2"
            shift 2
            ;;
        -c|--collection)
            COLLECTION="$2"
            shift 2
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

# Check if Newman is installed
check_newman() {
    print_info "Checking if Newman is installed..."
    if ! command -v newman &> /dev/null; then
        print_warning "Newman is not installed. Installing globally..."
        npm install -g newman newman-reporter-htmlextra
        if [ $? -eq 0 ]; then
            print_success "Newman installed successfully!"
        else
            print_error "Failed to install Newman. Please install manually: npm install -g newman newman-reporter-htmlextra"
            exit 1
        fi
    else
        print_success "Newman is already installed!"
    fi
}

# Create environment file
create_environment() {
    print_info "Creating environment file..."
    cat > "$ENVIRONMENT_FILE" << EOF
{
  "id": "local-test-environment",
  "name": "Local Test Environment",
  "values": [
    {
      "key": "baseUrl",
      "value": "$BASE_URL",
      "enabled": true
    }
  ]
}
EOF
    print_success "Environment file created: $ENVIRONMENT_FILE"
}

# Create reports directory
create_reports_dir() {
    print_info "Creating reports directory..."
    mkdir -p "$REPORTS_DIR"
    print_success "Reports directory created: $REPORTS_DIR"
}

# Run a specific collection
run_collection() {
    local collection_name=$1
    local collection_file=$2
    
    if [ ! -f "$collection_file" ]; then
        print_error "Collection file not found: $collection_file"
        return 1
    fi
    
    print_info "Running $collection_name tests..."
    
    newman run "$collection_file" \
        -e "$ENVIRONMENT_FILE" \
        --reporters cli,json,htmlextra \
        --reporter-htmlextra-export "$REPORTS_DIR/${collection_name}-report.html" \
        --reporter-json-export "$REPORTS_DIR/${collection_name}-results.json" \
        --timeout-request 30000 \
        --delay-request 1000 \
        --reporter-htmlextra-title "$collection_name API Test Report" \
        --reporter-htmlextra-showOnlyFails
        
    if [ $? -eq 0 ]; then
        print_success "$collection_name tests completed successfully!"
        return 0
    else
        print_error "$collection_name tests failed!"
        return 1
    fi
}

# Check API availability
check_api() {
    print_info "Checking if API is available at $BASE_URL..."
    
    if curl -s -f "$BASE_URL/status" > /dev/null 2>&1; then
        print_success "API is available!"
        return 0
    else
        print_warning "API status endpoint not reachable. API might not be running or using different endpoint."
        print_info "Make sure your API server is running at $BASE_URL"
        return 1
    fi
}

# Generate summary report
generate_summary() {
    print_info "Generating test summary..."
    
    local summary_file="$REPORTS_DIR/test-summary.md"
    
    cat > "$summary_file" << EOF
# 🚀 API Test Results Summary

**Test Execution Date:** $(date)
**Base URL:** $BASE_URL

## 📊 Test Results

EOF

    # Process each result file
    for result_file in "$REPORTS_DIR"/*-results.json; do
        if [ -f "$result_file" ]; then
            local collection_name=$(basename "$result_file" -results.json)
            echo "### $collection_name" >> "$summary_file"
            
            # Extract stats using node
            node -e "
                const fs = require('fs');
                try {
                    const data = JSON.parse(fs.readFileSync('$result_file', 'utf8'));
                    const stats = data.run.stats;
                    const timings = data.run.timings;
                    const duration = Math.round(timings.completed - timings.started);
                    
                    console.log('- **Total Tests:** ' + stats.tests.total);
                    console.log('- **Passed:** ' + (stats.tests.total - stats.tests.failed));
                    console.log('- **Failed:** ' + stats.tests.failed);
                    console.log('- **Assertions:** ' + stats.assertions.total);
                    console.log('- **Duration:** ' + duration + 'ms');
                    console.log('');
                } catch(e) {
                    console.log('- ❌ Error reading results for $collection_name');
                    console.log('');
                }
            " >> "$summary_file"
        fi
    done
    
    cat >> "$summary_file" << EOF
## 📁 Available Reports

- **HTML Reports:** Available in \`$REPORTS_DIR\` directory
- **JSON Results:** Raw test results in JSON format
- **Summary:** This file (\`$summary_file\`)

## 🔗 Quick Links

- Open HTML reports in browser to see detailed test results
- JSON files can be processed programmatically for CI/CD integration

EOF

    print_success "Summary report generated: $summary_file"
    
    # Display summary in console
    echo ""
    print_info "=== TEST SUMMARY ==="
    cat "$summary_file"
}

# Main execution
main() {
    print_info "🚀 Starting API Tests with Newman"
    print_info "Base URL: $BASE_URL"
    print_info "Reports Directory: $REPORTS_DIR"
    print_info "Collection: $COLLECTION"
    echo ""
    
    # Setup
    check_newman
    create_reports_dir
    create_environment
    check_api
    
    echo ""
    
    # Run tests
    local failed_collections=0
    
    case $COLLECTION in
        "UC01")
            run_collection "UC01" "postman/UC01_Register.json" || ((failed_collections++))
            ;;
        "UC02")
            run_collection "UC02" "postman/UC02_GetProducts.json" || ((failed_collections++))
            ;;
        "UC03")
            run_collection "UC03" "postman/UC03_GetSpecificProduct.json" || ((failed_collections++))
            ;;
        "all")
            run_collection "UC01" "postman/UC01_Register.json" || ((failed_collections++))
            run_collection "UC02" "postman/UC02_GetProducts.json" || ((failed_collections++))
            run_collection "UC03" "postman/UC03_GetSpecificProduct.json" || ((failed_collections++))
            ;;
        *)
            print_error "Unknown collection: $COLLECTION"
            print_info "Available collections: UC01, UC02, UC03, all"
            exit 1
            ;;
    esac
    
    echo ""
    
    # Generate summary
    generate_summary
    
    echo ""
    
    # Final result
    if [ $failed_collections -eq 0 ]; then
        print_success "🎉 All API tests completed successfully!"
        print_info "Check reports in: $REPORTS_DIR"
        exit 0
    else
        print_error "💥 $failed_collections collection(s) failed!"
        print_info "Check reports in: $REPORTS_DIR for details"
        exit 1
    fi
}

# Run main function
main "$@"
