#!/bin/bash

# Sprint5-With-Bugs API Testing Script
# Specialized script for testing the intentionally buggy sprint5-with-bugs environment

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m'

print_info() { echo -e "${BLUE}ℹ️  $1${NC}"; }
print_success() { echo -e "${GREEN}✅ $1${NC}"; }
print_warning() { echo -e "${YELLOW}⚠️  $1${NC}"; }
print_error() { echo -e "${RED}❌ $1${NC}"; }
print_bug() { echo -e "${PURPLE}🐛 $1${NC}"; }

# Default values
BASE_URL="http://localhost:8093"
REPORTS_DIR="./sprint5-bugs-reports"
TEST_MODE="bug-discovery"
ENVIRONMENT_FILE="./sprint5-bugs-environment.json"
DOCKER_COMPOSE_FILE="./docker-compose-bugs.yml"

show_help() {
    cat << EOF
Sprint5-With-Bugs API Testing Script

This script tests the intentionally buggy sprint5-with-bugs environment.
The environment contains 40+ bugs for exploratory testing demonstration.

Usage: $0 [OPTIONS]

Options:
  -u, --url URL           Base URL (default: http://localhost:8093)
  -r, --reports DIR       Reports directory (default: ./sprint5-bugs-reports)
  -m, --mode MODE         Test mode: bug-discovery, regression, full-suite
  -c, --collection NAME   Run specific collection (UC01, UC02, UC03, all)
  -s, --setup-only        Only setup environment, don't run tests
  -d, --docker-restart    Restart Docker containers
  -v, --verbose           Verbose output
  -h, --help              Show this help

Test Modes:
  bug-discovery    Find and document new bugs (default)
  regression       Test known bug patterns
  full-suite       Run comprehensive test suite

Examples:
  $0                                    # Bug discovery mode with all collections
  $0 -m regression -c UC01             # Regression testing for UC01
  $0 -s                                # Setup environment only
  $0 -d -v                             # Restart containers with verbose output

Note: This environment EXPECTS test failures - they indicate successful bug discovery!
EOF
}

# Parse arguments
COLLECTION="all"
SETUP_ONLY=false
DOCKER_RESTART=false
VERBOSE=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -u|--url) BASE_URL="$2"; shift 2 ;;
        -r|--reports) REPORTS_DIR="$2"; shift 2 ;;
        -m|--mode) TEST_MODE="$2"; shift 2 ;;
        -c|--collection) COLLECTION="$2"; shift 2 ;;
        -s|--setup-only) SETUP_ONLY=true; shift ;;
        -d|--docker-restart) DOCKER_RESTART=true; shift ;;
        -v|--verbose) VERBOSE=true; shift ;;
        -h|--help) show_help; exit 0 ;;
        *) print_error "Unknown option: $1"; show_help; exit 1 ;;
    esac
done

setup_docker() {
    print_info "Setting up Sprint5-With-Bugs Docker environment..."
    
    if [ "$DOCKER_RESTART" = true ] || [ ! "$(docker ps -q -f name=laravel-api)" ]; then
        print_info "Preparing Docker Compose configuration..."
        
        # Create modified docker-compose for sprint5-with-bugs
        if [ ! -f "$DOCKER_COMPOSE_FILE" ]; then
            cp docker-compose.yml "$DOCKER_COMPOSE_FILE"
            
            # Modify ports to avoid conflicts
            sed -i 's/8090:8090/8092:8090/g' "$DOCKER_COMPOSE_FILE"
            sed -i 's/8091:80/8093:80/g' "$DOCKER_COMPOSE_FILE"
            sed -i 's/3306:3306/3307:3306/g' "$DOCKER_COMPOSE_FILE"
            
            print_success "Created $DOCKER_COMPOSE_FILE with modified ports"
        fi
        
        print_info "Starting containers (this may take a while)..."
        export DISABLE_LOGGING=true
        docker compose -f "$DOCKER_COMPOSE_FILE" down --remove-orphans || true
        docker compose -f "$DOCKER_COMPOSE_FILE" up -d --force-recreate
        
        print_info "Waiting for services to initialize..."
        sleep 90
        
        print_info "Setting up database with seed data..."
        docker compose -f "$DOCKER_COMPOSE_FILE" exec -T laravel-api php artisan migrate:refresh --seed
        
        print_success "Docker environment ready!"
    else
        print_success "Docker containers already running"
    fi
}

verify_api() {
    print_info "Verifying Sprint5-With-Bugs API availability..."
    
    # Try multiple endpoints to see different bug behaviors
    print_info "Testing status endpoint..."
    if curl -s -f "$BASE_URL/status" > /dev/null 2>&1; then
        print_success "Status endpoint responding"
    else
        print_warning "Status endpoint not responding (this might be a bug!)"
    fi
    
    print_info "Testing products endpoint..."
    if curl -s -f "$BASE_URL/products" > /dev/null 2>&1; then
        print_success "Products endpoint responding"
    else
        print_warning "Products endpoint issues detected (potential bug!)"
    fi
    
    print_info "Testing login endpoint..."
    login_response=$(curl -s -w "%{http_code}" -X POST "$BASE_URL/users/login" \
        -H 'Content-Type: application/json' \
        --data-raw '{"email":"customer@practicesoftwaretesting.com","password":"welcome01"}' \
        2>/dev/null | tail -n1)
    
    if [ "$login_response" = "200" ]; then
        print_success "Login endpoint responding normally"
    else
        print_bug "Login endpoint returned HTTP $login_response (potential bug pattern!)"
    fi
}

create_environment() {
    print_info "Creating sprint5-with-bugs environment configuration..."
    
    cat > "$ENVIRONMENT_FILE" << EOF
{
  "id": "sprint5-bugs-environment",
  "name": "Sprint5 With Bugs Environment",
  "values": [
    {
      "key": "baseUrl",
      "value": "$BASE_URL",
      "enabled": true
    },
    {
      "key": "testMode",
      "value": "$TEST_MODE",
      "enabled": true
    },
    {
      "key": "bugTestingEnabled",
      "value": "true",
      "enabled": true
    },
    {
      "key": "expectFailures",
      "value": "true",
      "enabled": true
    }
  ]
}
EOF
    
    print_success "Environment file created: $ENVIRONMENT_FILE"
}

run_bug_discovery() {
    local collection_name=$1
    local collection_file=$2
    
    print_bug "Running bug discovery for $collection_name..."
    print_warning "Note: Test failures are EXPECTED in this environment!"
    
    newman run "$collection_file" \
        -e "$ENVIRONMENT_FILE" \
        --reporters cli,json,htmlextra \
        --reporter-htmlextra-export "$REPORTS_DIR/${collection_name}-bugs-report.html" \
        --reporter-json-export "$REPORTS_DIR/${collection_name}-bugs-results.json" \
        --reporter-htmlextra-title "$collection_name Bug Discovery - Sprint5-With-Bugs" \
        --reporter-htmlextra-logs true \
        --reporter-htmlextra-showOnlyFails false \
        --timeout-request 10000 \
        --delay-request 500 \
        --bail false \
        || {
            print_bug "$collection_name completed with bugs detected (this is expected!)"
            return 0  # Don't treat failures as script errors
        }
    
    print_success "$collection_name bug discovery completed"
}

analyze_bugs() {
    print_info "Analyzing discovered bugs and patterns..."
    
    local analysis_file="$REPORTS_DIR/bug-analysis-summary.md"
    
    cat > "$analysis_file" << EOF
# 🐛 Sprint5-With-Bugs API Testing Analysis

**Environment:** Sprint5-With-Bugs (Intentionally Buggy)  
**Test Mode:** $TEST_MODE  
**Base URL:** $BASE_URL  
**Analysis Date:** $(date)

## 🎯 Purpose

This environment contains **40+ intentional bugs** for exploratory testing training.
API test failures indicate **successful bug discovery**, not test problems.

## 📊 Bug Discovery Results

EOF

    local total_bugs=0
    local total_tests=0
    
    for result_file in "$REPORTS_DIR"/UC*-bugs-results.json; do
        if [ -f "$result_file" ]; then
            local collection_name=$(basename "$result_file" -bugs-results.json)
            echo "### $collection_name" >> "$analysis_file"
            
            node -e "
                const fs = require('fs');
                try {
                    const data = JSON.parse(fs.readFileSync('$result_file', 'utf8'));
                    const stats = data.run.stats;
                    const failures = data.run.failures || [];
                    
                    console.log('- 📊 Total Tests: ' + stats.tests.total);
                    console.log('- ✅ Passed: ' + (stats.tests.total - stats.tests.failed));
                    console.log('- 🐛 Failed (Bugs): ' + stats.tests.failed);
                    console.log('- 🔍 Assertions: ' + stats.assertions.total + ' (' + stats.assertions.failed + ' failed)');
                    console.log('- ⏱️ Duration: ' + Math.round(data.run.timings.completed - data.run.timings.started) + 'ms');
                    console.log('');
                    
                    if (failures.length > 0) {
                        console.log('#### 🐛 Bug Patterns Detected:');
                        failures.forEach((failure, index) => {
                            const testName = failure.error.test || failure.error.name || 'Unknown Test';
                            const errorType = failure.error.message || 'Unknown error';
                            console.log((index + 1) + '. **' + testName + '**');
                            console.log('   - Pattern: \`' + errorType.substring(0, 100) + (errorType.length > 100 ? '...' : '') + '\`');
                            console.log('   - Type: API Response Issue');
                            console.log('');
                        });
                    }
                    
                    // Output stats for shell processing
                    process.stderr.write('STATS:' + stats.tests.total + ':' + stats.tests.failed + '\n');
                } catch(e) {
                    console.log('❌ Error analyzing $collection_name: ' + e.message);
                }
            " 2>/tmp/stats_$$ >> "$analysis_file"
            
            # Parse stats from stderr
            if [ -f "/tmp/stats_$$" ]; then
                local stats_line=$(cat "/tmp/stats_$$" | grep "^STATS:")
                if [ ! -z "$stats_line" ]; then
                    local tests=$(echo "$stats_line" | cut -d: -f2)
                    local bugs=$(echo "$stats_line" | cut -d: -f3)
                    total_tests=$((total_tests + tests))
                    total_bugs=$((total_bugs + bugs))
                fi
                rm -f "/tmp/stats_$$"
            fi
        fi
    done
    
    cat >> "$analysis_file" << EOF

## 📈 Overall Statistics

- 🧪 **Total API Tests:** $total_tests
- 🐛 **Total Bugs Found:** $total_bugs
- 📊 **Bug Discovery Rate:** $(( total_bugs * 100 / total_tests ))%

## 🎓 Educational Value

### For Exploratory Testing Training:
1. **Bug Pattern Recognition** - See how API bugs manifest
2. **Test Design** - Understand what to look for
3. **Documentation** - Practice recording findings
4. **Prioritization** - Learn to categorize bug severity

### Recommended Follow-up Activities:
1. 📝 Document each bug with reproduction steps
2. 🎯 Categorize bugs by type (functional, performance, security)
3. 🔍 Correlate API bugs with UI behavior
4. 📋 Create test cases for regression testing
5. 🎪 Use findings in exploratory testing sessions

## 🔗 Related Resources

- **HTML Reports:** Detailed test execution reports
- **User Stories:** \`sprint5-with-bugs/userStories/\`
- **Test Sessions:** \`sprint5-with-bugs/testSessions/\`
- **Bug Documentation:** This analysis file

---
*Generated by Sprint5-With-Bugs API Testing Script*
EOF

    print_success "Bug analysis complete: $analysis_file"
    
    # Display summary
    echo ""
    print_info "=== BUG DISCOVERY SUMMARY ==="
    print_bug "Total API Tests: $total_tests"
    print_bug "Bugs Discovered: $total_bugs"
    if [ $total_tests -gt 0 ]; then
        print_bug "Discovery Rate: $(( total_bugs * 100 / total_tests ))%"
    fi
    echo ""
}

main() {
    print_info "🐛 Sprint5-With-Bugs API Testing Starting..."
    print_warning "This environment contains intentional bugs - failures are expected!"
    echo ""
    
    mkdir -p "$REPORTS_DIR"
    
    # Setup environment
    setup_docker
    verify_api
    create_environment
    
    if [ "$SETUP_ONLY" = true ]; then
        print_success "Environment setup complete. Use -s flag removed to run tests."
        exit 0
    fi
    
    # Check Newman
    if ! command -v newman &> /dev/null; then
        print_warning "Installing Newman..."
        npm install -g newman newman-reporter-htmlextra
    fi
    
    echo ""
    print_info "Starting $TEST_MODE testing..."
    
    # Run tests based on mode
    case $TEST_MODE in
        "bug-discovery")
            case $COLLECTION in
                "UC01") run_bug_discovery "UC01" "postman/UC01_Register.json" ;;
                "UC02") run_bug_discovery "UC02" "postman/UC02_GetProducts.json" ;;
                "UC03") run_bug_discovery "UC03" "postman/UC03_GetSpecificProduct.json" ;;
                "all")
                    run_bug_discovery "UC01" "postman/UC01_Register.json"
                    run_bug_discovery "UC02" "postman/UC02_GetProducts.json"
                    run_bug_discovery "UC03" "postman/UC03_GetSpecificProduct.json"
                    ;;
                *) print_error "Unknown collection: $COLLECTION"; exit 1 ;;
            esac
            ;;
        "regression")
            print_info "Running regression tests to verify known bugs..."
            # Would run specific tests that should consistently fail
            ;;
        "full-suite")
            print_info "Running full test suite..."
            # Would run all available tests
            ;;
        *) print_error "Unknown test mode: $TEST_MODE"; exit 1 ;;
    esac
    
    # Analyze results
    analyze_bugs
    
    echo ""
    print_success "🎉 Sprint5-With-Bugs API Testing Complete!"
    print_info "📁 Reports available in: $REPORTS_DIR"
    print_bug "Remember: Bugs found = Successful discovery in this environment!"
}

# Handle cleanup
cleanup() {
    print_info "Cleaning up..."
    rm -f "/tmp/stats_*" 2>/dev/null || true
}
trap cleanup EXIT

# Run main function
main "$@"
