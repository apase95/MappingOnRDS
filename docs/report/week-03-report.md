# Báo cáo tuần 3

## Môn: Cloud Computing đợt 2 – HK1 2026-2027
- GVHD: Huỳnh Xuân Phụng
- Trưởng nhóm: Hồ Đặng Thái Duy - 24110179 - [apase95](https://github.com/apase95)
- Thành viên: Trần Đức Anh - 24110155 - [tranducanhyn99-prog](https://github.com/tranducanhyn99-prog)

## [Link GitHub](https://github.com/apase95/MappingOnRDS)

## Đề tài: Tìm kiếm trạm xe buýt tại TP.HCM dùng PostgreSQL và PostGIS trên AWS

## 1. Mục tiêu và phạm vi

- Đếm trực tiếp số hàng trên RDS trước và sau khi import lại cùng tệp GeoJSON để kiểm tra không tạo trùng theo `osm_id`
- Trỏ Next.js vào API Gateway trên AWS và kiểm tra thao tác chọn một điểm trên bản đồ trả về đúng 5 trạm gần nhất
- Chỉ bắt đầu tìm theo bán kính và polygon sau khi hai kiểm thử trên đạt và có minh chứng
- Hoàn thiện tích hợp cả ba chế độ trên bản đồ, chạy thử một lượt qua API AWS và thu minh chứng ngay trong tuần 3
- Chốt hướng dẫn demo, danh sách tài nguyên và các điểm cần đối soát để tuần 4 chỉ kiểm tra lại

## 2. Kiến trúc mục tiêu

- Luồng nhập: S3 private → Lambda import trong VPC qua S3 Gateway Endpoint → RDS PostgreSQL/PostGIS
- Luồng tra cứu: Next.js/Leaflet → proxy Next.js cùng origin → HTTP API Gateway → Lambda tra cứu → RDS
- Frontend chạy local với `BACKEND_URL` trỏ đến API Gateway; kiểm thử này không dùng FastAPI local
- RDS chạy private; truy vấn kiểm tra số hàng từ môi trường có quyền kết nối hiện có, không mở RDS ra Internet

## 3. Công việc tuần 3 và bằng chứng

### Phân công và giờ dự kiến

- Trần Đức Anh làm phần đầu: kiểm tra RDS, chạy lại import, đối chiếu log và bàn giao kết quả đếm trực tiếp
- Hồ Đặng Thái Duy làm phần sau: kiểm thử Next.js qua API AWS, sau đó triển khai tìm theo bán kính và polygon nếu cả hai kiểm thử đạt
- Giờ dưới đây là kế hoạch, không thay cho giờ thực tế trong bảng minh chứng

| Thành viên | Công việc | Giờ dự kiến |
|---|---|---:|
| Trần Đức Anh | Chuẩn bị Learner Lab, kiểm tra RDS và kết nối để chạy SQL | 1 giờ |
| Trần Đức Anh | Đếm trước import, chạy lại Lambda import và đếm sau import | 2 giờ |
| Trần Đức Anh | Đối chiếu kết quả, lưu minh chứng và bàn giao | 1 giờ |
| Trần Đức Anh | Đối chiếu log của lượt import và ghi nhận tình trạng tài nguyên trên Learner Lab | 1 giờ |
| | **Tổng Trần Đức Anh** | **5 giờ** |
| Hồ Đặng Thái Duy | Trỏ Next.js vào API Gateway, kiểm thử bấm bản đồ và lưu minh chứng | 1,5 giờ |
| Hồ Đặng Thái Duy | Triển khai và kiểm thử tìm theo bán kính | 2 giờ |
| Hồ Đặng Thái Duy | Triển khai và kiểm thử tìm theo polygon | 3 giờ |
| Hồ Đặng Thái Duy | Chạy thử cả ba chế độ qua API AWS, lưu ảnh và chốt checklist demo | 1 giờ |
| Hồ Đặng Thái Duy | Tổng hợp báo cáo, giờ thực tế và liên kết commit | 0,5 giờ |
| | **Tổng Hồ Đặng Thái Duy** | **8 giờ** |

### Nhật ký giờ thực tế và minh chứng

- Ghi **giờ thực tế theo từng công việc cho cả hai thành viên**, không dùng số giờ dự kiến
- Ghi `0 giờ` nếu không tham gia công việc đó; dùng `Chưa ghi` khi chưa có số liệu

| Ngày | Công việc | Giờ thực tế — Hồ Đặng Thái Duy (24110179) | Giờ thực tế — Trần Đức Anh (24110155) | Minh chứng | Trạng thái |
|---|---|---|---|---|---|
| Chưa ghi | Chuẩn bị Learner Lab và kiểm tra trạng thái RDS | Chưa ghi | Chưa ghi | Điền kết quả kiểm tra | Chưa ghi nhận |
| Chưa ghi | Đếm số hàng trên RDS, import lại và đếm lần nữa | Chưa ghi | Chưa ghi | Điền đầu ra SQL và kết quả import | Chưa ghi nhận |
| Chưa ghi | Trỏ Next.js vào API AWS và kiểm thử chọn điểm trên bản đồ | Chưa ghi | Chưa ghi | Điền ảnh giao diện, Network và bằng chứng backend AWS | Chưa ghi nhận |
| Chưa ghi | Triển khai và kiểm thử tìm theo bán kính | Chưa ghi | Chưa ghi | Điền commit và kết quả | Chờ hai bước kiểm thử trên |
| Chưa ghi | Triển khai và kiểm thử tìm theo polygon | Chưa ghi | Chưa ghi | Điền commit và kết quả | Chờ hai bước kiểm thử trên |
| Chưa ghi | Đối chiếu log import và tình trạng tài nguyên Learner Lab | Chưa ghi | Chưa ghi | Điền kết quả đối chiếu | Chưa ghi nhận |
| Chưa ghi | Chạy thử ba chế độ qua API AWS và chốt checklist demo | Chưa ghi | Chưa ghi | Điền ảnh, kết quả API và phiên bản demo | Chờ hoàn tất bán kính và polygon |
| Chưa ghi | Tổng hợp báo cáo và kiểm tra minh chứng | Chưa ghi | Chưa ghi | Điền link báo cáo và minh chứng | Chưa ghi nhận |
| | **Tổng giờ thực tế** | **Chưa tổng hợp** | **Chưa tổng hợp** | | |

### Kiểm thử 1 — Đếm trực tiếp số hàng trên RDS sau khi import lại

- Tệp GeoJSON và số trạm nguồn: điền khi kiểm thử
- Chạy truy vấn trên RDS trước import, gọi lại Lambda import với cùng tệp, rồi chạy lại chính truy vấn đó

```sql
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT osm_id) AS unique_stops
FROM public.bus_stops;
```

- Trước import: `total_rows` = …, `unique_stops` = …
- Lambda import báo xử lý: … trạm
- Sau import: `total_rows` = …, `unique_stops` = …
- Điều kiện đạt: số hàng không tăng khi nhập lại cùng bộ dữ liệu đã nạp và `total_rows` bằng `unique_stops`; nếu bảng chỉ chứa bộ 30 trạm mẫu, cả hai giá trị phải là 30
- Minh chứng: điền link ảnh hoặc đầu ra SQL trước và sau import, không dùng riêng số trạm Lambda báo để kết luận số hàng trong RDS

### Kiểm thử 2 — Bấm bản đồ với API AWS

- Đặt `BACKEND_URL` thành URL API Gateway, khởi động lại Next.js và không dùng FastAPI local trong lượt kiểm thử
- Bấm một điểm gần khu vực có dữ liệu mẫu, ghi tọa độ và chụp điểm đã chọn cùng danh sách kết quả
- Điều kiện đạt: yêu cầu `nearest` trả HTTP `200`, có đúng 5 trạm theo khoảng cách tăng dần và kết quả trên bản đồ khớp phản hồi cho cùng tọa độ
- Tọa độ, HTTP status và 5 khoảng cách: điền khi kiểm thử
- Minh chứng: điền link ảnh giao diện, ảnh Network và kết quả đối chiếu cùng tọa độ khi gọi trực tiếp API Gateway; ảnh Network của proxy localhost không tự xác nhận backend AWS

## Các commit tham chiếu đến

- Nền tảng tuần 2: [PR #8 — PostGIS và import](https://github.com/apase95/MappingOnRDS/pull/8) và [PR #9 — Terraform và API tra cứu](https://github.com/apase95/MappingOnRDS/pull/9)
- Tuần 3: bổ sung commit hoặc PR theo từng công việc sau khi có, kèm người thực hiện và bản được kiểm thử

## 4. Công việc còn lại và kế hoạch tuần tiếp theo

- Hoàn tất và lưu minh chứng kiểm thử trực tiếp RDS sau khi import lại
- Hoàn tất kiểm thử chọn điểm trên Next.js qua API AWS
- Chỉ khi cả hai kiểm thử đạt mới triển khai bán kính và polygon, sau đó tích hợp và chạy thử cả ba chế độ ngay trong tuần 3
- Chốt hướng dẫn demo, danh sách tài nguyên, minh chứng, số giờ thực tế và các liên kết commit trong tuần 3
- Tuần 4 chỉ chạy lại checklist kiểm thử, đối chiếu kết quả với minh chứng và rà soát báo cáo, không lên kế hoạch thêm tính năng hoặc tài nguyên
