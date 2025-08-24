# API Testing Script using Newman (PowerShell)
# This script allows you to run Postman collections locally with Newman on Windows

param(
    [string]$BaseUrl = "http://localhost:8091",
    [string]$ReportsDir = "./newman-reports",
    [string]$Collection = "all",
    [string]$EnvironmentFile = "./postman-environment.json",
    [switch]$Help
)

# Colors for output
function Write-Info {
    param([string]$Message)
    Write-Host "ℹ️  $Message" -ForegroundColor Blue
}

function Write-Success {
    param([string]$Message)
    Write-Host "✅ $Message" -ForegroundColor Green
}

function Write-Warning {
    param([string]$Message)
    Write-Host "⚠️  $Message" -ForegroundColor Yellow
}

function Write-Error {
    param([string]$Message)
    Write-Host "❌ $Message" -ForegroundColor Red
}

# Help function
function Show-Help {
    Write-Host "Usage: .\run-api-tests.ps1 [PARAMETERS]"
    Write-Host ""
    Write-Host "Parameters:"
    Write-Host "  -BaseUrl URL         Base URL for API (default: http://localhost:8091)"
    Write-Host "  -ReportsDir DIR      Reports directory (default: ./newman-reports)"
    Write-Host "  -EnvironmentFile FILE Environment file (default: ./postman-environment.json)"
    Write-Host "  -Collection NAME     Run specific collection (UC01, UC02, UC03, or all)"
    Write-Host "  -Help                Show this help message"
    Write-Host ""
    Write-Host "Examples:"
    Write-Host "  .\run-api-tests.ps1                                    # Run all collections with default settings"
    Write-Host "  .\run-api-tests.ps1 -Collection UC01                  # Run only UC01 collection"
    Write-Host "  .\run-api-tests.ps1 -BaseUrl http://localhost:8080    # Use different base URL"
    Write-Host "  .\run-api-tests.ps1 -ReportsDir C:\temp\reports       # Use different reports directory"
}

# Check if Newman is installed
function Test-Newman {
    Write-Info "Checking if Newman is installed..."
    
    try {
        $null = Get-Command newman -ErrorAction Stop
        Write-Success "Newman is already installed!"
        return $true
    }
    catch {
        Write-Warning "Newman is not installed. Installing globally..."
        try {
            npm install -g newman newman-reporter-htmlextra
            Write-Success "Newman installed successfully!"
            return $true
        }
        catch {
            Write-Error "Failed to install Newman. Please install manually: npm install -g newman newman-reporter-htmlextra"
            return $false
        }
    }
}

# Create environment file
function New-Environment {
    Write-Info "Creating environment file..."
    
    $envContent = @{
        id = "local-test-environment"
        name = "Local Test Environment"
        values = @(
            @{
                key = "baseUrl"
                value = $BaseUrl
                enabled = $true
            }
        )
    } | ConvertTo-Json -Depth 3
    
    $envContent | Out-File -FilePath $EnvironmentFile -Encoding UTF8
    Write-Success "Environment file created: $EnvironmentFile"
}

# Create reports directory
function New-ReportsDirectory {
    Write-Info "Creating reports directory..."
    
    if (!(Test-Path $ReportsDir)) {
        New-Item -ItemType Directory -Path $ReportsDir -Force | Out-Null
    }
    
    Write-Success "Reports directory ready: $ReportsDir"
}

# Run a specific collection
function Invoke-Collection {
    param(
        [string]$CollectionName,
        [string]$CollectionFile
    )
    
    if (!(Test-Path $CollectionFile)) {
        Write-Error "Collection file not found: $CollectionFile"
        return $false
    }
    
    Write-Info "Running $CollectionName tests..."
    
    try {
        $reportHtml = Join-Path $ReportsDir "$CollectionName-report.html"
        $reportJson = Join-Path $ReportsDir "$CollectionName-results.json"
        
        newman run $CollectionFile `
            -e $EnvironmentFile `
            --reporters cli,json,htmlextra `
            --reporter-htmlextra-export $reportHtml `
            --reporter-json-export $reportJson `
            --timeout-request 30000 `
            --delay-request 1000 `
            --reporter-htmlextra-title "$CollectionName API Test Report" `
            --reporter-htmlextra-showOnlyFails
            
        if ($LASTEXITCODE -eq 0) {
            Write-Success "$CollectionName tests completed successfully!"
            return $true
        } else {
            Write-Error "$CollectionName tests failed!"
            return $false
        }
    }
    catch {
        Write-Error "Error running $CollectionName tests: $_"
        return $false
    }
}

# Check API availability
function Test-Api {
    Write-Info "Checking if API is available at $BaseUrl..."
    
    try {
        $response = Invoke-WebRequest -Uri "$BaseUrl/status" -TimeoutSec 10 -ErrorAction Stop
        Write-Success "API is available!"
        return $true
    }
    catch {
        Write-Warning "API status endpoint not reachable. API might not be running or using different endpoint."
        Write-Info "Make sure your API server is running at $BaseUrl"
        return $false
    }
}

# Generate summary report
function New-Summary {
    Write-Info "Generating test summary..."
    
    $summaryFile = Join-Path $ReportsDir "test-summary.md"
    $currentDate = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    
    $summaryContent = @"
# 🚀 API Test Results Summary

**Test Execution Date:** $currentDate
**Base URL:** $BaseUrl

## 📊 Test Results

"@

    # Process each result file
    $resultFiles = Get-ChildItem -Path $ReportsDir -Filter "*-results.json" -ErrorAction SilentlyContinue
    
    foreach ($resultFile in $resultFiles) {
        $collectionName = $resultFile.BaseName -replace "-results$", ""
        $summaryContent += "`n### $collectionName`n"
        
        try {
            $jsonContent = Get-Content $resultFile.FullName | ConvertFrom-Json
            $stats = $jsonContent.run.stats
            $timings = $jsonContent.run.timings
            $duration = [math]::Round($timings.completed - $timings.started)
            
            $summaryContent += "- **Total Tests:** $($stats.tests.total)`n"
            $summaryContent += "- **Passed:** $($stats.tests.total - $stats.tests.failed)`n"
            $summaryContent += "- **Failed:** $($stats.tests.failed)`n"
            $summaryContent += "- **Assertions:** $($stats.assertions.total)`n"
            $summaryContent += "- **Duration:** ${duration}ms`n`n"
        }
        catch {
            $summaryContent += "- ❌ Error reading results for $collectionName`n`n"
        }
    }
    
    $summaryContent += @"

## 📁 Available Reports

- **HTML Reports:** Available in `$ReportsDir` directory
- **JSON Results:** Raw test results in JSON format
- **Summary:** This file (`$summaryFile`)

## 🔗 Quick Links

- Open HTML reports in browser to see detailed test results
- JSON files can be processed programmatically for CI/CD integration

"@

    $summaryContent | Out-File -FilePath $summaryFile -Encoding UTF8
    Write-Success "Summary report generated: $summaryFile"
    
    # Display summary in console
    Write-Host ""
    Write-Info "=== TEST SUMMARY ==="
    Write-Host $summaryContent
}

# Main execution
function Main {
    if ($Help) {
        Show-Help
        return
    }
    
    Write-Info "🚀 Starting API Tests with Newman"
    Write-Info "Base URL: $BaseUrl"
    Write-Info "Reports Directory: $ReportsDir"
    Write-Info "Collection: $Collection"
    Write-Host ""
    
    # Setup
    if (!(Test-Newman)) { return }
    New-ReportsDirectory
    New-Environment
    Test-Api
    
    Write-Host ""
    
    # Run tests
    $failedCollections = 0
    
    switch ($Collection) {
        "UC01" {
            if (!(Invoke-Collection "UC01" "postman/UC01_Register.json")) { $failedCollections++ }
        }
        "UC02" {
            if (!(Invoke-Collection "UC02" "postman/UC02_GetProducts.json")) { $failedCollections++ }
        }
        "UC03" {
            if (!(Invoke-Collection "UC03" "postman/UC03_GetSpecificProduct.json")) { $failedCollections++ }
        }
        "all" {
            if (!(Invoke-Collection "UC01" "postman/UC01_Register.json")) { $failedCollections++ }
            if (!(Invoke-Collection "UC02" "postman/UC02_GetProducts.json")) { $failedCollections++ }
            if (!(Invoke-Collection "UC03" "postman/UC03_GetSpecificProduct.json")) { $failedCollections++ }
        }
        default {
            Write-Error "Unknown collection: $Collection"
            Write-Info "Available collections: UC01, UC02, UC03, all"
            return
        }
    }
    
    Write-Host ""
    
    # Generate summary
    New-Summary
    
    Write-Host ""
    
    # Final result
    if ($failedCollections -eq 0) {
        Write-Success "🎉 All API tests completed successfully!"
        Write-Info "Check reports in: $ReportsDir"
    } else {
        Write-Error "💥 $failedCollections collection(s) failed!"
        Write-Info "Check reports in: $ReportsDir for details"
        exit 1
    }
}

# Run main function
Main
