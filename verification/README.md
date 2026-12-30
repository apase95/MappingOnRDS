# Kiểm chứng MappingOnRDS sau khi nghiệm thu

Các bước sau chạy tại thư mục gốc với mã nhóm, lockfile, Python có psycopg 3 và Docker. Không cần cung cấp khóa AWS cho các bước ngoại tuyến. Dùng thư mục sạch khi dựng lại.

```bash
pnpm --dir frontend install --frozen-lockfile --ignore-scripts
python3 infra/scripts/build.py
python3 infra/scripts/build-web.py
terraform -chdir=infra/scripts init -backend=false -lockfile=readonly
terraform -chdir=infra/scripts fmt -check
terraform -chdir=infra/scripts validate
terraform -chdir=infra/scripts test
python3 -B verification/replay.py
python3 -B verification/SSM-InPlace/test_packages.py
python3 -B verification/webtest.py
python3 -B verification/clean_test.py
```

clean_test.py tạo một container PostGIS tạm trên loopback, không nạp dữ liệu vào AWS. Tệp infra/scripts/tests/lab.tftest.hcl dùng mock_provider. Tệp alarms.yaml mô tả hai alarm đã tạo trên Console, không triển khai trùng tên. Module chính đã tiếp quản mạng SSM trên lab. SecureString được tạo bên ngoài Terraform. Xem [README chính](../README.md). clean_test.py dùng mật khẩu ngẫu nhiên và thay kết nối RDS bằng PostGIS cục bộ. Bài thử không xác minh TLS trên AWS.

Chỉ khi được phép dùng lab Đức Anh, máy đang hoạt động và endpoint đúng bản ghi gốc mới chạy `python3 -B verification/measure.py /path/to/new.csv`. Chương trình gửi 33 yêu cầu đọc, tối đa hai yêu cầu đồng thời, không thử lại nếu gặp lỗi. Chọn tệp ngoài Git. Kết thúc thử, kiểm tra cảnh báo và trạng thái RDS trước khi End Lab.

Các dòng same_as_deployment so sánh từng ZIP với CodeSha256 đã ghi ngày 30/12/2026 trong aws-packages.json. Gói web mới có thể khác mã băm do Next.js sinh mã bản dựng. Kiểm tra nội dung bằng webtest.py.
