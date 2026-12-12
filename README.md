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

Chạy từ AWS CloudShell trong `us-east-1` với VPC và bucket đã qua kiểm tra tuần 1. Script triển khai RDS PostgreSQL private Single-AZ trong hai subnet cơ sở dữ liệu và đặt Lambda nhập vào hai subnet ứng dụng với `LabRole`. Cuối quá trình, script chạy thử luồng S3 → Lambda → RDS hai lần.

Nếu hạ tầng đã có Terraform state, lấy VPC ID và tên bucket từ output tuần 1. [Cấu hình Terraform tuần 1](infra/scripts/README.md)

```bash
VPC_ID=$(terraform -chdir=infra/scripts output -raw vpc_id) &&
  BUCKET_NAME=$(terraform -chdir=infra/scripts output -json s3 | jq -er '.bucket_name')
```

Nếu hạ tầng chưa vào Terraform state, đặt `VPC_ID` và `BUCKET_NAME` theo tài nguyên đang dùng trong Learner Lab. Chạy từ gốc repo.

```bash
bash infra/scripts/phase-02/deploy.sh "$VPC_ID" "$BUCKET_NAME"
bash infra/scripts/phase-02/verify.sh "$BUCKET_NAME"
```

Script triển khai lưu thông tin đăng nhập PostgreSQL trong thư mục riêng `~/.mappingonrds-phase2/<account-id>/` của CloudShell để chạy lại. Hàm bootstrap cài PostGIS và tạo tài khoản PostgreSQL dành cho Lambda nhập. Lambda kết nối RDS qua TLS có xác thực chứng chỉ và đọc object tuần 1 khi được gọi.

#### Kết quả kiểm thử Learner Lab ngày 12/12/2026

- RDS PostgreSQL 18.3 chạy private trên `db.t3.micro` Single-AZ với mã hóa lưu trữ. Migration xác nhận PostGIS 3.6.3 và chỉ mục GiST.
- Lambda đọc `prepared/bus-stops-hcm-sample.geojson` qua S3 Gateway Endpoint và ghi thành công 30 trạm vào RDS trong mỗi lần gọi. Lần gọi thứ hai chạy lại phép upsert theo `osm_id`.

#### Cấu hình thủ công

1. Từ máy có kết nối đến RDS, đặt `DATABASE_URL` cho tài khoản có quyền bật PostGIS rồi chạy migration. Migration tự tạo bảng và chỉ mục GiST. [Bật PostGIS trên Amazon RDS](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/Appendix.PostgreSQL.CommonDBATasks.PostGIS.html)

   ```powershell
   psql $env:DATABASE_URL -v ON_ERROR_STOP=1 -1 -f data/migrations/001_bus_stops.sql
   ```

2. Giữ thư mục `backend/` ở gốc gói ZIP Lambda và đóng gói phụ thuộc từ `pyproject.toml` tương thích với Linux và kiến trúc Lambda. Dùng các subnet ứng dụng có đường đến RDS và security group được phép kết nối đến cổng `5432` của RDS. Cấu hình kết nối RDS qua `DATABASE_URL` cho từng hàm. [Đóng gói Lambda Python](https://docs.aws.amazon.com/lambda/latest/dg/python-package.html)
3. Với hàm nhập `backend.ingest.lambda_handler`, đặt `BUS_STOPS_BUCKET` và `BUS_STOPS_KEY` theo object GeoJSON trong `prepared/` từ tuần 1. Cấp quyền `s3:GetObject` cho object đó và các quyền `INSERT`, `UPDATE`, `SELECT` trên bảng `bus_stops`. Gọi hàm để nhập dữ liệu qua S3 Gateway Endpoint của các subnet ứng dụng.

### Phần bàn giao cho thành viên tiếp theo

- Tái sử dụng truy vấn FastAPI trong `backend/main.py` để triển khai Lambda tìm 5 trạm, dùng tài khoản PostgreSQL chỉ có quyền đọc bảng `bus_stops`.
- Gắn `GET /bus-stops/nearest` vào HTTP API Gateway và kết nối frontend qua route cùng origin của Next.js. Kiểm thử thao tác bấm trên bản đồ với API trên AWS. [Tích hợp Lambda với HTTP API Gateway](https://docs.aws.amazon.com/apigateway/latest/developerguide/http-api-develop-integrations-lambda.html)
