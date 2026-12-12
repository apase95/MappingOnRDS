# MappingOnRDS

Dự án: Chọn một điểm trên bản đồ TP.HCM để xem 5 trạm xe buýt gần nhất

![image](docs/assets/WebViewDemoLocal.png)

## Chạy local

Cần Docker Compose, `uv`, Node.js và `pnpm`. Tải bản đồ và cần có `CARTO_API_KEY`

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

## Phase 2 — Nhập trạm xe buýt và truy vấn PostGIS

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

Chạy từ AWS CloudShell trong `us-east-1` với VPC và bucket đã qua kiểm tra tuần 1. Script triển khai một RDS PostgreSQL private Single-AZ, dùng hai subnet cơ sở dữ liệu đã có, và đặt các Lambda vào hai subnet ứng dụng với `LabRole`. Script in URL API và chạy kiểm thử tích hợp.

```bash
bash infra/scripts/phase-02/deploy.sh "$VPC_ID" "$BUCKET_NAME"
bash infra/scripts/phase-02/verify.sh "$BUCKET_NAME" "$API_ENDPOINT"
```

Script triển khai lưu thông tin đăng nhập PostgreSQL trong thư mục riêng `~/.mappingonrds-phase2/<account-id>/` của CloudShell để chạy lại. Hàm bootstrap cài PostGIS và tạo tài khoản PostgreSQL riêng cho trình nhập và trình truy vấn. Hai Lambda sử dụng TLS xác thực chứng chỉ RDS. Lambda nhập đọc object tuần 1 khi được gọi. Đặt `BACKEND_URL` bằng URL API khi khởi động hoặc build frontend nếu muốn bản đồ truy vấn backend trên AWS.

#### Kết quả kiểm thử Learner Lab ngày 12/12/2026

- RDS PostgreSQL 18.3 chạy private trên `db.t3.micro` Single-AZ với mã hóa lưu trữ. Migration xác nhận PostGIS 3.6.3 và chỉ mục GiST.
- Lambda đọc `prepared/bus-stops-hcm-sample.geojson` qua S3 Gateway Endpoint và ghi thành công 30 trạm vào RDS trong mỗi lần gọi. Lần gọi thứ hai chạy lại phép upsert theo `osm_id`.
- `GET /bus-stops/nearest?lat=10.7769&lon=106.7009` trả HTTP 200 với đúng 5 trạm. Script so sánh ID và thứ tự với dữ liệu S3, và ghi nhận khoảng cách lần lượt là 819,1 m, 1.651,6 m, 1.891,2 m, 2.460,6 m và 2.901,8 m. Yêu cầu `lat=91` trả HTTP 400.

#### Cấu hình thủ công

1. Từ máy có kết nối đến RDS, đặt `DATABASE_URL` cho tài khoản có quyền bật PostGIS rồi chạy migration. Migration tự tạo bảng và chỉ mục GiST. [Bật PostGIS trên Amazon RDS](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/Appendix.PostgreSQL.CommonDBATasks.PostGIS.html)

   ```powershell
   psql $env:DATABASE_URL -v ON_ERROR_STOP=1 -1 -f data/migrations/001_bus_stops.sql
   ```

2. Giữ thư mục `backend/` ở gốc gói ZIP Lambda và đóng gói phụ thuộc từ `pyproject.toml` tương thích với Linux và kiến trúc Lambda. Dùng các subnet ứng dụng có đường đến RDS và security group được phép kết nối đến cổng `5432` của RDS. Cấu hình kết nối RDS qua `DATABASE_URL` cho từng hàm. [Đóng gói Lambda Python](https://docs.aws.amazon.com/lambda/latest/dg/python-package.html)
3. Với hàm nhập `backend.ingest.lambda_handler`, đặt `BUS_STOPS_BUCKET` và `BUS_STOPS_KEY` theo object GeoJSON trong `prepared/` từ tuần 1. Cấp quyền `s3:GetObject` cho object đó và các quyền `INSERT`, `UPDATE`, `SELECT` trên bảng `bus_stops`. Gọi hàm để nhập dữ liệu qua S3 Gateway Endpoint của các subnet ứng dụng.
4. Với hàm truy vấn `backend.main.lambda_handler`, cấp quyền đọc bảng `bus_stops`. Gắn `GET /bus-stops/nearest` vào HTTP API Gateway với payload format `2.0`, rồi cấu hình CORS theo origin của frontend. [Tích hợp Lambda với HTTP API Gateway](https://docs.aws.amazon.com/apigateway/latest/developerguide/http-api-develop-integrations-lambda.html)
