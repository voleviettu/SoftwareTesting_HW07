# 📸 Screenshot Guide - GitHub Actions API Testing Evidence

## 🎯 Mục đích
Hướng dẫn chi tiết cách chụp screenshots để làm evidence cho việc tích hợp API testing vào CI/CD workflow.

## 📋 Step-by-Step Screenshot Guide

### Step 1: Repository Overview
**📍 URL**: `https://github.com/voleviettu/SoftwareTesting_HW07`

**🎯 Screenshot**: Repository main page
**📸 Chụp gì**:
- Repository name và owner
- File structure showing `.github/workflows/`
- Recent commits related to API testing
- Branch information (main)

**💡 Tip**: Click vào folder `.github/workflows/` để show structure

---

### Step 2: Workflows Directory
**📍 URL**: `https://github.com/voleviettu/SoftwareTesting_HW07/tree/main/.github/workflows`

**🎯 Screenshot**: Workflow files listing
**📸 Chụp gì**:
- `api-tests.yml` ✅
- `complete-tests.yml` ✅
- `sprint5-bugs-api-tests.yml` ✅
- `run-tests.yml` (updated) ✅
- `deploy.yml` (existing)
- File sizes và last modified dates

---

### Step 3: GitHub Actions Dashboard
**📍 URL**: `https://github.com/voleviettu/SoftwareTesting_HW07/actions`

**🎯 Screenshot**: Actions overview
**📸 Chụp gì**:
- List of workflows in left sidebar:
  - "API Tests with Newman 🚀"
  - "Complete Test Suite 🧪"
  - "Sprint5-With-Bugs API Testing 🐛"
  - "Run Playwright Tests 🎭"
- Recent workflow runs với status
- Green checkmarks (✅) cho successful runs
- Red X (❌) nếu có failures

**💡 Tip**: Nếu chưa có runs, cần trigger workflow bằng push code

---

### Step 4: Individual Workflow Run
**📍 URL**: Click vào một workflow run thành công

**🎯 Screenshot**: Workflow execution details
**📸 Chụp gì**:
- Workflow name và trigger information
- Jobs breakdown:
  - `api-tests` job với green checkmark
  - `e2e-tests` job (nếu có)
  - `generate-report` job (nếu có)
- Total duration
- Commit SHA và message
- Trigger event (push/pull_request)

---

### Step 5: Job Execution Details
**📍 URL**: Click vào một job (ví dụ `api-tests`)

**🎯 Screenshot**: Detailed job logs
**📸 Chụp gì**:
- All steps expanded showing:
  - "Install Newman 📦"
  - "Run API Tests 🚀"
  - "Upload API test reports 📤"
- Newman execution output:
  ```
  newman

  UC01_Register

  ✓ Status code is 201 Created
  ✓ Response body contains the user's data plus a unique id
  
  → UC01 completed successfully
  ```
- Green checkmarks cho successful steps
- Step durations

---

### Step 6: Newman Test Results
**📍 URL**: Trong job logs, section "Run API Tests"

**🎯 Screenshot**: Newman console output
**📸 Chụp gì**:
- Collection name (UC01_Register, UC02_GetProducts, etc.)
- Test results:
  ```
  ✓ 15 tests passed
  ✓ 25 assertions passed
  ❌ 2 tests failed (for sprint5-bugs, this is expected)
  ```
- Request/response summaries
- Error details (nếu có)
- Execution time per collection

---

### Step 7: Artifacts Section
**📍 URL**: Scroll down to bottom của workflow run page

**🎯 Screenshot**: Generated artifacts
**📸 Chụp gì**:
- "Artifacts" section với:
  - `api-test-reports` 📊 (size: XX MB)
  - `playwright-report` 📊 (size: XX MB)  
  - `combined-test-reports` 📊 (size: XX MB)
- Download links
- Retention period (30 days)
- Upload timestamps

---

### Step 8: Downloaded Reports
**📍 Location**: Downloaded artifacts from GitHub

**🎯 Screenshot**: HTML report content
**📸 Chụp gì**:
- Newman HTML report opened in browser
- Test execution summary
- Request details với headers
- Response bodies và status codes
- Pass/fail indicators
- Beautiful formatting với charts

**💡 Tip**: Open `UC01-report.html` trong browser để chụp

---

### Step 9: Workflow Configuration
**📍 URL**: `https://github.com/voleviettu/SoftwareTesting_HW07/blob/main/.github/workflows/api-tests.yml`

**🎯 Screenshot**: YAML configuration
**📸 Chụp gì**:
- Workflow trigger configuration:
  ```yaml
  on:
    push:
      branches: [ main ]
    pull_request:
      branches: [ main ]
  ```
- Newman installation và execution steps
- Environment setup
- Artifact upload configuration

---

### Step 10: Package.json Updates
**📍 URL**: `https://github.com/voleviettu/SoftwareTesting_HW07/blob/main/package.json`

**🎯 Screenshot**: Updated dependencies
**📸 Chụp gì**:
- `devDependencies` section:
  ```json
  "newman": "^6.1.3",
  "newman-reporter-htmlextra": "^1.23.1"
  ```
- Scripts section với API testing commands:
  ```json
  "test:api": "node run-newman.js",
  "test:sprint5-bugs": "bash test-sprint5-bugs.sh"
  ```

---

## 🚀 How to Trigger Workflows for Evidence

### Method 1: Git Push (Recommended)
```bash
# Make a small change to trigger workflow
echo "# API Testing Integration Evidence" >> EVIDENCE.md
git add EVIDENCE.md
git commit -m "trigger workflow for evidence generation"
git push origin main
```

### Method 2: Manual Trigger (if enabled)
1. Go to Actions tab
2. Select workflow
3. Click "Run workflow" button
4. Choose branch (main)
5. Click green "Run workflow"

### Method 3: Create Pull Request
1. Create new branch
2. Make changes
3. Create PR to main
4. Workflow sẽ auto-trigger

---

## 📱 Screenshot Best Practices

### 🖼️ Image Quality:
- **High resolution** (at least 1920x1080)
- **Full screen** browser window
- **Clear text** - zoom in if needed
- **Good contrast** - avoid dark themes nếu text khó đọc

### 📏 Framing:
- **Include URL bar** để show GitHub domain
- **Capture timestamps** khi có thể
- **Show full context** - đừng crop quá tight
- **Highlight important elements** bằng red boxes/arrows

### 📝 Annotation:
- **Add text callouts** để explain key points
- **Number screenshots** theo sequence
- **Add descriptions** below each image

---

## 📋 Evidence Organization

### 📁 Folder Structure:
```
API-Testing-Evidence/
├── 01-Repository-Overview/
│   ├── repo-main-page.png
│   ├── workflows-directory.png
│   └── recent-commits.png
├── 02-GitHub-Actions/
│   ├── actions-dashboard.png
│   ├── workflow-runs-list.png
│   ├── successful-run-details.png
│   └── job-execution-logs.png
├── 03-Test-Results/
│   ├── newman-console-output.png
│   ├── api-test-artifacts.png
│   └── html-report-preview.png
├── 04-Configuration/
│   ├── workflow-yaml-content.png
│   ├── package-json-updates.png
│   └── newman-config.png
└── 05-Reports/
    ├── UC01-html-report.png
    ├── UC02-html-report.png
    └── combined-summary.png
```

### 📄 Documentation:
- **Screenshot index** với descriptions
- **Evidence summary** document
- **Timeline** of implementation
- **Key achievements** highlighted

---

## ✅ Final Checklist

Trước khi submit evidence, đảm bảo có:

- [ ] **Repository structure** screenshots
- [ ] **Successful workflow runs** evidence  
- [ ] **API test execution** logs
- [ ] **Generated reports** examples
- [ ] **Configuration files** content
- [ ] **Artifacts download** proof
- [ ] **Clear annotations** trên screenshots
- [ ] **Organized folder** structure
- [ ] **Summary document** explaining everything

**🎯 Goal**: Prove API testing is **integrated and working** in CI/CD pipeline!
