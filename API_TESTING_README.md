# 🚀 API Testing Integration Guide

Hướng dẫn tích hợp API testing vào CI/CD workflow sử dụng Newman và Postman Collections.

## 📋 Tổng quan

Dự án này đã được tích hợp API testing với:
- **Newman**: Command line tool cho Postman
- **GitHub Actions**: Tự động chạy tests khi push code
- **HTML Reports**: Báo cáo chi tiết với giao diện đẹp
- **JSON Results**: Kết quả có thể xử lý programmatically

## 🏗️ Cấu trúc Files

```
.github/workflows/
├── api-tests.yml           # Workflow chỉ chạy API tests
├── complete-tests.yml      # Workflow chạy cả API + E2E tests
└── run-tests.yml          # Workflow gốc (chỉ Playwright)

postman/
├── UC01_Register.json      # Test cases đăng ký user
├── UC02_GetProducts.json   # Test cases lấy danh sách sản phẩm
└── UC03_GetSpecificProduct.json # Test cases lấy sản phẩm cụ thể

scripts/
├── run-api-tests.sh       # Script chạy tests trên Linux/Mac
└── run-api-tests.ps1      # Script chạy tests trên Windows
```

## 🚀 Workflows Available

### 1. API Tests Only (`api-tests.yml`)
- Chỉ chạy API tests với Newman
- Tạo HTML và JSON reports
- Upload artifacts lên GitHub

### 2. Complete Test Suite (`complete-tests.yml`)
- Chạy API tests trước
- Chạy Playwright E2E tests sau
- Tạo combined report
- Upload tất cả artifacts

### 3. Original Playwright Tests (`run-tests.yml`)
- Workflow gốc chỉ có Playwright tests

## 🛠️ Cách sử dụng

### Chạy API Tests Locally

#### Trên Windows (PowerShell):
```powershell
# Chạy tất cả test collections
.\run-api-tests.ps1

# Chạy collection cụ thể
.\run-api-tests.ps1 -Collection UC01

# Sử dụng base URL khác
.\run-api-tests.ps1 -BaseUrl "http://localhost:8080"

# Xem help
.\run-api-tests.ps1 -Help
```

#### Trên Linux/Mac (Bash):
```bash
# Chạy tất cả test collections
./run-api-tests.sh

# Chạy collection cụ thể
./run-api-tests.sh -c UC01

# Sử dụng base URL khác
./run-api-tests.sh -u "http://localhost:8080"

# Xem help
./run-api-tests.sh -h
```

### Chạy trên CI/CD

Các workflows sẽ tự động chạy khi:
- Push code lên branch `main`
- Tạo Pull Request vào branch `main`

## 📊 Reports và Artifacts

### Sau khi chạy tests, bạn sẽ có:

1. **HTML Reports** (`newman-reports/`)
   - `UC01-report.html` - Báo cáo đẹp cho UC01
   - `UC02-report.html` - Báo cáo đẹp cho UC02  
   - `UC03-report.html` - Báo cáo đẹp cho UC03

2. **JSON Results** (`newman-reports/`)
   - `UC01-results.json` - Kết quả raw cho UC01
   - `UC02-results.json` - Kết quả raw cho UC02
   - `UC03-results.json` - Kết quả raw cho UC03

3. **Summary Report**
   - `test-summary.md` - Tóm tắt tất cả test results

### Trên GitHub Actions:

Artifacts được upload tự động:
- `api-test-reports` - Chứa tất cả reports
- `playwright-report` - Playwright test reports
- `combined-test-reports` - Combined reports từ cả API và E2E tests

## ⚙️ Cấu hình

### Environment Variables

API tests sử dụng environment file với cấu hình:
```json
{
  "id": "test-environment",
  "name": "Test Environment", 
  "values": [
    {
      "key": "baseUrl",
      "value": "http://localhost:8091",
      "enabled": true
    }
  ]
}
```

### Newman Options

Tests được chạy với các options:
- `--timeout-request 30000` - Timeout 30 giây cho mỗi request
- `--delay-request 1000` - Delay 1 giây giữa các requests
- `--reporters cli,json,htmlextra` - Tạo multiple formats

## 🐳 Docker Integration

Workflows tự động:
1. Start Docker containers
2. Wait for services to be ready
3. Setup database với seed data
4. Verify API availability
5. Run tests

## 📈 Best Practices

### 1. Test Data Management
- Sử dụng dynamic data (timestamps) để tránh conflicts
- Cleanup data sau tests nếu cần
- Sử dụng test-specific data

### 2. Error Handling
- Tests sử dụng `continue-on-error: true` để không stop workflow
- Final step check tổng số failures
- Upload reports dù tests pass hay fail

### 3. Performance
- Cache Playwright browsers
- Parallel execution khi có thể
- Optimize Docker startup time

## 🔧 Troubleshooting

### Common Issues:

1. **API không available**
   ```bash
   # Check nếu containers đang chạy
   docker compose ps
   
   # Check logs
   docker compose logs laravel-api
   ```

2. **Newman không installed**
   ```bash
   # Install globally
   npm install -g newman newman-reporter-htmlextra
   ```

3. **Port conflicts**
   - Đảm bảo port 8091 không được sử dụng bởi service khác
   - Cập nhật base URL nếu cần

4. **Database issues**
   ```bash
   # Reset database
   docker compose exec laravel-api php artisan migrate:refresh --seed
   ```

## 📝 Customization

### Thêm Test Collections mới:

1. Export từ Postman với format Collection v2.1
2. Đặt file vào thư mục `postman/`
3. Cập nhật workflows để include collection mới
4. Cập nhật scripts để support collection mới

### Modify Workflows:

- Edit `.github/workflows/api-tests.yml` cho API-only workflow
- Edit `.github/workflows/complete-tests.yml` cho combined workflow
- Add environment variables nếu cần

## 🤝 Contributing

Khi thêm tests mới:
1. Đảm bảo tests có proper assertions
2. Sử dụng descriptive test names
3. Add documentation cho new endpoints
4. Update this README nếu cần

## 📞 Support

Nếu gặp issues:
1. Check GitHub Actions logs
2. Run tests locally trước
3. Verify API endpoints manually
4. Check Docker logs

---

**Happy Testing! 🎉**
