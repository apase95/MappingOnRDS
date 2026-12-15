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

- Docker Compose tạo schema PostGIS và nạp 30 trạm mẫu khi khởi tạo cơ sở dữ liệu
- Để thử chạy lại trình nhập trên cơ sở dữ liệu local, dùng PowerShell như sau

```powershell
docker compose up -d --wait db
$env:DATABASE_URL = 'postgresql://mapping:local-only@127.0.0.1:55432/mapping'
uv run backend/ingest.py data/samples/bus-stops-hcm.geojson
uv run backend/main.py
```

- Gọi API bằng `curl.exe 'http://127.0.0.1:8080/bus-stops/nearest?lat=10.7769&lon=106.7009'`
- Kết quả gồm tối đa 5 trạm gần nhất theo khoảng cách tính bằng mét

### Kết nối AWS Learner Lab

Một Terraform root tại `infra/scripts/` quản lý hạ tầng tuần 1 và Phase 2. Phase 2 khai báo RDS PostgreSQL private Single-AZ và ba Lambda dùng `LabRole`, dựa trên VPC và bucket của tuần 1. [Triển khai và kiểm thử trên Learner Lab](docs/learner-lab.md)

#### Kết quả kiểm thử Terraform trên Learner Lab ngày 12/12/2026

- Đã import DB subnet group, RDS và hai Lambda vào Terraform. Lần apply cập nhật 4 tài nguyên hiện có. Plan sau kiểm thử báo `No changes`
- RDS PostgreSQL 18.3 chạy private trên `db.t3.micro` Single-AZ với mã hóa lưu trữ. Migration xác nhận PostGIS 3.6.3 và chỉ mục GiST.
- Lambda đọc `prepared/bus-stops-hcm-sample.geojson` qua S3 Gateway Endpoint và xử lý thành công 30 trạm mỗi lần trong hai lần gọi. Lần gọi thứ hai chạy lại phép upsert theo `osm_id`.

### Tra cứu 5 trạm gần nhất

Terraform khai báo Lambda tra cứu và HTTP API `GET /bus-stops/nearest`. Next.js dùng proxy cùng origin; đặt `BACKEND_URL` thành giá trị output `api_url` để dùng AWS. Nếu không đặt, frontend vẫn gọi FastAPI local. Xem [cách kiểm thử từng lớp](docs/learner-lab.md).
