# MappingOnRDS

Dự án: Chọn một điểm trên bản đồ TP.HCM để xem 5 trạm xe buýt gần nhất

![image](docs/assets/WebViewDemoLocal.png)

## Chạy local

Cần Docker Compose, `uv`, Node.js và `pnpm`. Để tải nền bản đồ, tạo `frontend/.env` và đặt `CARTO_API_KEY` bằng khóa CARTO của bạn. Git bỏ qua file này.

```sh
# Terminal 1
docker compose up -d --wait
uv run backend/main.py

# Terminal 2
cd frontend
pnpm install --frozen-lockfile
pnpm dev
```

Mở `http://127.0.0.1:3000` trên webbrowser:

## Cấu trúc

- `frontend/`: Hiển thị bản đồ và tương tác người dùng
- `backend/`: Xử lý API thông qua FastAPI
- `data/`: Schema và 30 trạm dừng bus mô phỏng trích từ thẻ `highway=bus_stop` và [`data/hcm.osm.pbf`](https://github.com/Apase-Organization/HCM-Route-Finder/blob/main/data/hcm.osm.pbf)
- `docs/`: Tài liệu, kiến trúc và minh chứng qua từng tuần
- `infra/scripts`: Dùng IaC để khởi tạo và quản lý các services

## Phase 2 — Hạ tầng và nhập trạm xe buýt vào PostGIS

### Kiểm thử local

Docker Compose tạo schema PostGIS và nạp 30 trạm mẫu khi khởi tạo cơ sở dữ liệu. Để thử chạy lại trình nhập trên cơ sở dữ liệu local, dùng PowerShell như sau.

```powershell
docker compose up -d --wait db
$env:DATABASE_URL = 'postgresql://mapping:local-only@127.0.0.1:55432/mapping'
uv run backend/ingest.py data/samples/bus-stops-hcm.geojson
uv run backend/main.py
```

Từ cửa sổ khác, gọi API bằng `curl.exe 'http://127.0.0.1:8080/bus-stops/nearest?lat=10.7769&lon=106.7009'`. Kết quả gồm tối đa 5 trạm gần nhất theo khoảng cách tính bằng mét. Trình nhập cập nhật các trạm theo `osm_id`, nên có thể chạy lại với cùng bộ dữ liệu mà không tạo thêm bản ghi.

### Kết nối AWS Learner Lab

Hai root module Terraform quản lý hạ tầng theo từng tuần. Module Phase 2 khai báo RDS PostgreSQL private Single-AZ và hai Lambda dùng `LabRole`, dựa trên VPC và bucket của tuần 1. [Terraform tuần 1](infra/scripts/README.md) · [Triển khai và kiểm thử Phase 2](infra/scripts/phase-02/README.md)

#### Kết quả kiểm thử Terraform trên Learner Lab ngày 12/12/2026

- Đã import DB subnet group, RDS và hai Lambda vào Terraform. Lần apply cập nhật 4 tài nguyên hiện có. Plan sau kiểm thử báo `No changes`.
- RDS PostgreSQL 18.3 chạy private trên `db.t3.micro` Single-AZ với mã hóa lưu trữ. Migration xác nhận PostGIS 3.6.3 và chỉ mục GiST.
- Lambda đọc `prepared/bus-stops-hcm-sample.geojson` qua S3 Gateway Endpoint và xử lý thành công 30 trạm mỗi lần trong hai lần gọi. Lần gọi thứ hai chạy lại phép upsert theo `osm_id`.

### Phần bàn giao cho thành viên tiếp theo

- Tái sử dụng truy vấn FastAPI trong `backend/main.py` để triển khai Lambda tìm 5 trạm, dùng tài khoản PostgreSQL chỉ có quyền đọc bảng `bus_stops`.
- Gắn `GET /bus-stops/nearest` vào HTTP API Gateway và kết nối frontend qua route cùng origin của Next.js. Kiểm thử thao tác bấm trên bản đồ với API trên AWS. [Tích hợp Lambda với HTTP API Gateway](https://docs.aws.amazon.com/apigateway/latest/developerguide/http-api-develop-integrations-lambda.html)
