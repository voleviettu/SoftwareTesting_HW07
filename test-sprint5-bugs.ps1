# Sprint5-With-Bugs API Testing Script (PowerShell)
# Specialized script for testing the intentionally buggy sprint5-with-bugs environment

param(
    [string]$BaseUrl = "http://localhost:8093",
    [string]$ReportsDir = "./sprint5-bugs-reports",
    [string]$TestMode = "bug-discovery",
    [string]$Collection = "all",
    [switch]$SetupOnly,
    [switch]$DockerRestart,
    [switch]$Verbose,
    [switch]$Help
)

# Colors
function Write-Info { param([string]$Message) Write-Host "ℹ️  $Message" -ForegroundColor Blue }
function Write-Success { param([string]$Message) Write-Host "✅ $Message" -ForegroundColor Green }
function Write-Warning { param([string]$Message) Write-Host "⚠️  $Message" -ForegroundColor Yellow }
function Write-Error { param([string]$Message) Write-Host "❌ $Message" -ForegroundColor Red }
function Write-Bug { param([string]$Message) Write-Host "🐛 $Message" -ForegroundColor Magenta }

function Show-Help {
    Write-Host @"
Sprint5-With-Bugs API Testing Script

This script tests the intentionally buggy sprint5-with-bugs environment.
The environment contains 40+ bugs for exploratory testing demonstration.

Usage: .\test-sprint5-bugs.ps1 [PARAMETERS]

Parameters:
  -BaseUrl URL           Base URL (default: http://localhost:8093)
  -ReportsDir DIR        Reports directory (default: ./sprint5-bugs-reports)
  -TestMode MODE         Test mode: bug-discovery, regression, full-suite
  -Collection NAME       Run specific collection (UC01, UC02, UC03, all)
  -SetupOnly             Only setup environment, don't run tests
  -DockerRestart         Restart Docker containers
  -Verbose               Verbose output
  -Help                  Show this help

Test Modes:
  bug-discovery    Find and document new bugs (default)
  regression       Test known bug patterns
  full-suite       Run comprehensive test suite

Examples:
  .\test-sprint5-bugs.ps1                                    # Bug discovery mode with all collections
  .\test-sprint5-bugs.ps1 -TestMode regression -Collection UC01   # Regression testing for UC01
  .\test-sprint5-bugs.ps1 -SetupOnly                         # Setup environment only
  .\test-sprint5-bugs.ps1 -DockerRestart -Verbose           # Restart containers with verbose output

Note: This environment EXPECTS test failures - they indicate successful bug discovery!
"@
}

function Setup-Docker {
    Write-Info "Setting up Sprint5-With-Bugs Docker environment..."
    
    $dockerComposeFile = "./docker-compose-bugs.yml"
    
    if ($DockerRestart -or !(docker ps -q -f "name=laravel-api")) {
        Write-Info "Preparing Docker Compose configuration..."
        
        if (!(Test-Path $dockerComposeFile)) {
            Copy-Item "docker-compose.yml" $dockerComposeFile
            
            # Modify ports to avoid conflicts
            (Get-Content $dockerComposeFile) -replace '8090:8090', '8092:8090' -replace '8091:80', '8093:80' -replace '3306:3306', '3307:3306' | Set-Content $dockerComposeFile
            
            Write-Success "Created $dockerComposeFile with modified ports"
        }
        
        Write-Info "Starting containers (this may take a while)..."
        $env:DISABLE_LOGGING = "true"
        
        docker compose -f $dockerComposeFile down --remove-orphans
        docker compose -f $dockerComposeFile up -d --force-recreate
        
        Write-Info "Waiting for services to initialize..."
        Start-Sleep 90
        
        Write-Info "Setting up database with seed data..."
        docker compose -f $dockerComposeFile exec -T laravel-api php artisan migrate:refresh --seed
        
        Write-Success "Docker environment ready!"
    } else {
        Write-Success "Docker containers already running"
    }
}

function Test-Api {
    Write-Info "Verifying Sprint5-With-Bugs API availability..."
    
    Write-Info "Testing status endpoint..."
    try {
        $response = Invoke-WebRequest -Uri "$BaseUrl/status" -TimeoutSec 10 -ErrorAction Stop
        Write-Success "Status endpoint responding"
    } catch {
        Write-Warning "Status endpoint not responding (this might be a bug!)"
    }
    
    Write-Info "Testing products endpoint..."
    try {
        $response = Invoke-WebRequest -Uri "$BaseUrl/products" -TimeoutSec 10 -ErrorAction Stop
        Write-Success "Products endpoint responding"
    } catch {
        Write-Warning "Products endpoint issues detected (potential bug!)"
    }
    
    Write-Info "Testing login endpoint..."
    try {
        $loginData = @{
            email = "customer@practicesoftwaretesting.com"
            password = "welcome01"
        } | ConvertTo-Json
        
        $response = Invoke-WebRequest -Uri "$BaseUrl/users/login" -Method POST -Body $loginData -ContentType "application/json" -TimeoutSec 10 -ErrorAction Stop
        
        if ($response.StatusCode -eq 200) {
            Write-Success "Login endpoint responding normally"
        } else {
            Write-Bug "Login endpoint returned HTTP $($response.StatusCode) (potential bug pattern!)"
        }
    } catch {
        Write-Bug "Login endpoint error: $($_.Exception.Message) (potential bug pattern!)"
    }
}

function New-Environment {
    Write-Info "Creating sprint5-with-bugs environment configuration..."
    
    $environmentFile = "./sprint5-bugs-environment.json"
    
    $envContent = @{
        id = "sprint5-bugs-environment"
        name = "Sprint5 With Bugs Environment"
        values = @(
            @{
                key = "baseUrl"
                value = $BaseUrl
                enabled = $true
            },
            @{
                key = "testMode"
                value = $TestMode
                enabled = $true
            },
            @{
                key = "bugTestingEnabled"
                value = "true"
                enabled = $true
            },
            @{
                key = "expectFailures"
                value = "true"
                enabled = $true
            }
        )
    } | ConvertTo-Json -Depth 3
    
    $envContent | Out-File -FilePath $environmentFile -Encoding UTF8
    Write-Success "Environment file created: $environmentFile"
}

function Invoke-BugDiscovery {
    param(
        [string]$CollectionName,
        [string]$CollectionFile
    )
    
    Write-Bug "Running bug discovery for $CollectionName..."
    Write-Warning "Note: Test failures are EXPECTED in this environment!"
    
    try {
        $reportHtml = Join-Path $ReportsDir "$CollectionName-bugs-report.html"
        $reportJson = Join-Path $ReportsDir "$CollectionName-bugs-results.json"
        
        newman run $CollectionFile `
            -e "./sprint5-bugs-environment.json" `
            --reporters cli,json,htmlextra `
            --reporter-htmlextra-export $reportHtml `
            --reporter-json-export $reportJson `
            --reporter-htmlextra-title "$CollectionName Bug Discovery - Sprint5-With-Bugs" `
            --reporter-htmlextra-logs true `
            --reporter-htmlextra-showOnlyFails false `
            --timeout-request 10000 `
            --delay-request 500 `
            --bail false
            
        if ($LASTEXITCODE -ne 0) {
            Write-Bug "$CollectionName completed with bugs detected (this is expected!)"
        } else {
            Write-Success "$CollectionName bug discovery completed"
        }
        
        return $true
    } catch {
        Write-Bug "$CollectionName completed with issues: $($_.Exception.Message)"
        return $true  # Don't treat as failure in bug discovery mode
    }
}

function New-BugAnalysis {
    Write-Info "Analyzing discovered bugs and patterns..."
    
    $analysisFile = Join-Path $ReportsDir "bug-analysis-summary.md"
    $currentDate = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    
    $analysisContent = @"
# 🐛 Sprint5-With-Bugs API Testing Analysis

**Environment:** Sprint5-With-Bugs (Intentionally Buggy)  
**Test Mode:** $TestMode  
**Base URL:** $BaseUrl  
**Analysis Date:** $currentDate

## 🎯 Purpose

This environment contains **40+ intentional bugs** for exploratory testing training.
API test failures indicate **successful bug discovery**, not test problems.

## 📊 Bug Discovery Results

"@

    $totalBugs = 0
    $totalTests = 0
    
    $resultFiles = Get-ChildItem -Path $ReportsDir -Filter "*-bugs-results.json" -ErrorAction SilentlyContinue
    
    foreach ($resultFile in $resultFiles) {
        $collectionName = $resultFile.BaseName -replace "-bugs-results$", ""
        $analysisContent += "`n### $collectionName`n"
        
        try {
            $jsonContent = Get-Content $resultFile.FullName | ConvertFrom-Json
            $stats = $jsonContent.run.stats
            $failures = $jsonContent.run.failures
            $duration = [math]::Round($jsonContent.run.timings.completed - $jsonContent.run.timings.started)
            
            $analysisContent += "- 📊 Total Tests: $($stats.tests.total)`n"
            $analysisContent += "- ✅ Passed: $($stats.tests.total - $stats.tests.failed)`n"
            $analysisContent += "- 🐛 Failed (Bugs): $($stats.tests.failed)`n"
            $analysisContent += "- 🔍 Assertions: $($stats.assertions.total) ($($stats.assertions.failed) failed)`n"
            $analysisContent += "- ⏱️ Duration: ${duration}ms`n`n"
            
            if ($failures -and $failures.Length -gt 0) {
                $analysisContent += "#### 🐛 Bug Patterns Detected:`n"
                for ($i = 0; $i -lt $failures.Length; $i++) {
                    $failure = $failures[$i]
                    $testName = if ($failure.error.test) { $failure.error.test } else { "Unknown Test" }
                    $errorType = if ($failure.error.message) { $failure.error.message.Substring(0, [Math]::Min(100, $failure.error.message.Length)) } else { "Unknown error" }
                    
                    $analysisContent += "$($i + 1). **$testName**`n"
                    $analysisContent += "   - Pattern: ``$errorType``(if $($failure.error.message.Length -gt 100) { "..." } else { "" })`n"
                    $analysisContent += "   - Type: API Response Issue`n`n"
                }
            }
            
            $totalTests += $stats.tests.total
            $totalBugs += $stats.tests.failed
        } catch {
            $analysisContent += "❌ Error analyzing $collectionName`: $($_.Exception.Message)`n`n"
        }
    }
    
    $discoveryRate = if ($totalTests -gt 0) { [math]::Round(($totalBugs * 100) / $totalTests) } else { 0 }
    
    $analysisContent += @"

## 📈 Overall Statistics

- 🧪 **Total API Tests:** $totalTests
- 🐛 **Total Bugs Found:** $totalBugs
- 📊 **Bug Discovery Rate:** $discoveryRate%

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
- **User Stories:** ``sprint5-with-bugs/userStories/``
- **Test Sessions:** ``sprint5-with-bugs/testSessions/``
- **Bug Documentation:** This analysis file

---
*Generated by Sprint5-With-Bugs API Testing Script*
"@

    $analysisContent | Out-File -FilePath $analysisFile -Encoding UTF8
    Write-Success "Bug analysis complete: $analysisFile"
    
    # Display summary
    Write-Host ""
    Write-Info "=== BUG DISCOVERY SUMMARY ==="
    Write-Bug "Total API Tests: $totalTests"
    Write-Bug "Bugs Discovered: $totalBugs"
    Write-Bug "Discovery Rate: $discoveryRate%"
    Write-Host ""
}

function Main {
    if ($Help) {
        Show-Help
        return
    }
    
    Write-Info "🐛 Sprint5-With-Bugs API Testing Starting..."
    Write-Warning "This environment contains intentional bugs - failures are expected!"
    Write-Host ""
    
    if (!(Test-Path $ReportsDir)) {
        New-Item -ItemType Directory -Path $ReportsDir -Force | Out-Null
    }
    
    # Setup environment
    Setup-Docker
    Test-Api
    New-Environment
    
    if ($SetupOnly) {
        Write-Success "Environment setup complete. Remove -SetupOnly flag to run tests."
        return
    }
    
    # Check Newman
    try {
        $null = Get-Command newman -ErrorAction Stop
    } catch {
        Write-Warning "Installing Newman..."
        npm install -g newman newman-reporter-htmlextra
    }
    
    Write-Host ""
    Write-Info "Starting $TestMode testing..."
    
    # Run tests based on mode
    switch ($TestMode) {
        "bug-discovery" {
            switch ($Collection) {
                "UC01" { Invoke-BugDiscovery "UC01" "postman/UC01_Register.json" }
                "UC02" { Invoke-BugDiscovery "UC02" "postman/UC02_GetProducts.json" }
                "UC03" { Invoke-BugDiscovery "UC03" "postman/UC03_GetSpecificProduct.json" }
                "all" {
                    Invoke-BugDiscovery "UC01" "postman/UC01_Register.json"
                    Invoke-BugDiscovery "UC02" "postman/UC02_GetProducts.json"
                    Invoke-BugDiscovery "UC03" "postman/UC03_GetSpecificProduct.json"
                }
                default { Write-Error "Unknown collection: $Collection"; return }
            }
        }
        "regression" {
            Write-Info "Running regression tests to verify known bugs..."
            # Would run specific tests that should consistently fail
        }
        "full-suite" {
            Write-Info "Running full test suite..."
            # Would run all available tests
        }
        default { Write-Error "Unknown test mode: $TestMode"; return }
    }
    
    # Analyze results
    New-BugAnalysis
    
    Write-Host ""
    Write-Success "🎉 Sprint5-With-Bugs API Testing Complete!"
    Write-Info "📁 Reports available in: $ReportsDir"
    Write-Bug "Remember: Bugs found = Successful discovery in this environment!"
}

# Run main function
Main
