# MappingOnRDS

## Môn: Cloud Computing đợt 2 – HK1 2026-2027
- **GVHD:** Huỳnh Xuân Phụng
- **Trưởng nhóm:** Hồ Đặng Thái Duy - 24110179 - [apase95](https://github.com/apase95)
- **Thành viên:** Trần Đức Anh - 24110155 - [tranducanhyn99-prog](https://github.com/tranducanhyn99-prog)

## Dự án: Chọn một điểm trên bản đồ TP.HCM để xem 5 trạm xe buýt gần nhất

![image](docs/assets/WebViewDemoLocal.png)
![image](docs/assets/Mapping_RDS_Light.png)

## Chạy local
Cần Docker Compose, `uv`, Node.js và `pnpm`. Để tải nền bản đồ, tạo `frontend/.env` và đặt `CARTO_API_KEY` bằng khóa CARTO của bạn

```sh
# Terminal 1
docker compose up -d --wait
uv run backend/main.py

# Terminal 2
cd frontend
pnpm install --frozen-lockfile
pnpm dev
```
Mở `http://127.0.0.1:3000` trên webbrowser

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


## Cấu trúc
- `frontend/`: Hiển thị bản đồ và tương tác người dùng
- `backend/`: Xử lý API thông qua FastAPI
- `data/`: Schema và 30 trạm dừng bus mô phỏng trích từ thẻ `highway=bus_stop` và [`data/hcm.osm.pbf`](https://github.com/Apase-Organization/HCM-Route-Finder/blob/main/data/hcm.osm.pbf)
- `docs/`: Tài liệu, kiến trúc và minh chứng qua từng tuần
- `infra/scripts`: Dùng IaC để khởi tạo và quản lý các services

---
