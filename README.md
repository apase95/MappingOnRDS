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
- `infra/terraform`: Dùng Terraform, cấu hình các AWS services thông qua IaC
