# Báo cáo tuần 4

## Môn: Cloud Computing đợt 2 - HK1 2026-2027
- GVHD: Huỳnh Xuân Phụng
- Trưởng nhóm: Hồ Đặng Thái Duy - 24110179 - [apase95](https://github.com/apase95)
- Thành viên: Trần Đức Anh - 24110155 - [tranducanhyn99-prog](https://github.com/tranducanhyn99-prog)
- Đề tài: Tìm kiếm trạm xe buýt tại TP.HCM dùng PostgreSQL và PostGIS trên AWS
- [Source Code](https://github.com/apase95/MappingOnRDS)

## 1. Mục tiêu và phạm vi
- Tuần 3 đã được GVHD duyệt, tuần 4 tập trung chốt bản tích hợp và kiểm thử lại, không thêm tính năng
- Đã merge [PR #14](https://github.com/apase95/MappingOnRDS/pull/14) vào `dev` ngày 21/12/2026
- Kiểm tra lại URL bản đồ trên AWS, chạy ba chế độ tra cứu và các ca lỗi, rồi đối chiếu với minh chứng tuần 3

## 2. Kiến trúc và môi trường kiểm thử
- API Gateway phục vụ giao diện Next.js/Leaflet xuất tĩnh qua Lambda hosting, các route cùng tên miền gọi Lambda tra cứu để đọc RDS PostgreSQL/PostGIS private
- Dữ liệu kiểm thử là bộ 30 trạm mẫu, không đại diện cho toàn TP.HCM
- Theo phản hồi của GVHD, trang bản đồ tuần 3 vẫn mở được nhưng endpoint tra cứu trả `500` sau khi lab bị thu, đây là tình trạng được phản ánh, chưa phải kết quả kiểm thử tuần 4
- Đức Anh và Thái Duy kiểm tra và nghiệm thu độc lập trên hai Learner Lab riêng. Cả hai dùng cùng phiên bản mã, bộ dữ liệu mẫu và checklist để kết quả có thể đối chiếu, không dùng chung credential hoặc Terraform state

## 3. Công việc, thời lượng và minh chứng

### 3.1. Phân công và nhật ký giờ

| Ngày | Công việc | Phụ trách | Giờ thực tế — Đức Anh | Giờ thực tế — Thái Duy |
|---|---|---|---:|---:|
| Chưa ghi | Xác minh Learner Lab, URL AWS và trạng thái RDS trên từng môi trường | Cả hai | Chưa ghi | Chưa ghi |
| 21/12/2026 (ngày merge) | Merge PR #14 vào `dev`; đã xác minh commit trên GitHub | Thái Duy | Chưa ghi | Chưa ghi |
| Chưa ghi | Chạy lại ba chế độ và các ca lỗi để nghiệm thu độc lập trên từng môi trường | Cả hai | Chưa ghi | Chưa ghi |
| Chưa ghi | Đối chiếu kết quả, lưu minh chứng và chốt báo cáo | Thái Duy | 0 giờ | Chưa ghi |
| | **Tổng giờ thực tế** | | **Chưa tổng hợp** | **Chưa tổng hợp** |

### 3.2. Kiểm thử lại trên AWS

| Ca kiểm thử | Đầu vào và kết quả đối chiếu | Lab Đức Anh | Lab Thái Duy |
|---|---|---|---|
| Mở bản đồ | Trang AWS trả `200` và hiển thị bản đồ | Chưa kiểm thử | Đạt, `200`, lớp nền tải đầy đủ trong Chrome |
| 5 trạm gần nhất | Bấm một điểm gần Công trường Mê Linh | Chưa kiểm thử | Hiển thị 5 trạm |
| Bán kính | Chọn tâm trên bản đồ và nhập 500m | Chưa kiểm thử | Hiển thị 9 trạm |
| Polygon | Vẽ một vùng trên bản đồ | Chưa kiểm thử | Hiển thị 13 trạm |
| Đầu vào không hợp lệ | Vĩ độ `91`, bán kính `0`, polygon tự cắt → `400` cho từng yêu cầu | Chưa kiểm thử | Đạt, `400` cả ba ca |
| Vùng không có trạm | Tâm `0,0`, bán kính 100 m → `200`, `features: []` | Chưa kiểm thử | Đạt, `200`, `features: []` |

### 3.3. Commit tham chiếu
- [`07d2dc9`](https://github.com/apase95/MappingOnRDS/commit/07d2dc92fe60979363c991aa628f7d73101cda13) - Tra cứu bán kính, polygon và hosting trên cùng API Gateway
- [`764b9b5`](https://github.com/apase95/MappingOnRDS/commit/764b9b5513dda790998da17ed361080e7924d259) - Báo cáo và minh chứng tuần 3
- [`85a9245`](https://github.com/apase95/MappingOnRDS/commit/85a9245ec55f0998e3f1b1b5511dbe44f6a141dd) - Merge PR #14 vào `dev`, gồm hai commit ở trên, đây là bản tham chiếu để kiểm thử lại tuần 4

### 3.4. Kiểm thử local trước khi kết nối Learner Lab

- Chạy `uv run --locked python -m unittest -v backend.test_lookup` với `DATABASE_URL` trỏ tới PostGIS local đã nạp 30 trạm mẫu. Cả 4 ca tích hợp đều đạt
- Gọi trực tiếp Lambda handler trên PostGIS local. Tìm gần nhất trả `200` với 5 trạm ở khoảng cách làm tròn 88, 176, 202, 209 và 215 m. Bán kính 1.500 m trả `200` với 30 trạm. Vĩ độ `91`, bán kính `0` và polygon tự cắt đều trả `400`. Bán kính 100 m tại `0,0` trả `200` với 0 trạm
- Báo cáo tuần 3 chưa ghi tọa độ vùng chữ nhật. Vùng đối chiếu local dưới đây trả `200` với 30 trạm. Vùng này là đầu vào tham chiếu cho kiểm thử API

```json
{"type":"Polygon","coordinates":[[[106.68,10.75],[106.72,10.75],[106.72,10.80],[106.68,10.80],[106.68,10.75]]]}
```

### 3.5. Kiểm tra trạng thái ban đầu trên Learner Lab của Thái Duy

- Ngày 23/12/2026, AWS CLI xác nhận API Gateway có đủ route và RDS PostgreSQL 18.3 private đang ở trạng thái `stopped`
- Trang trả `200` và tải giao diện tra cứu. Trình duyệt kiểm thử báo lỗi phân giải DNS khi tải bản đồ nền OpenStreetMap
- Vĩ độ `91` và bán kính `0` trả `400` như dự kiến. Các yêu cầu gần nhất, bán kính 1.500 m, polygon hợp lệ, polygon tự cắt và vùng rỗng trả `503` với thông báo `Bus stop database unavailable`. Các ca cần truy cập cơ sở dữ liệu chưa đạt ở lượt này

### 3.6. Kết quả sau khi khởi động RDS trên Learner Lab của Thái Duy

- Ngày 23/12/2026, sau khi khởi động lại RDS, cả tám yêu cầu HTTP cho kết quả dự kiến. Trang trả `200`. Ba truy vấn hợp lệ trả lần lượt 5, 30 và 30 trạm với bộ đầu vào kiểm thử API. Ba đầu vào sai trả `400`, vùng trống trả `200` với `features: []`.

### 3.7. Minh chứng thao tác trên bản đồ của Thái Duy

Các ảnh do Thái Duy chụp trực tiếp trong trình duyệt, có thanh địa chỉ AWS và lớp nền OpenStreetMap. Người dùng chọn điểm và vẽ vùng bằng chuột. Số trạm và khoảng cách phụ thuộc vào điểm hoặc vùng đã chọn

| Thao tác | Kết quả | Minh chứng |
|---|---|---|
| Mở trang | Bản đồ nền hiển thị đầy đủ | [Ảnh mở bản đồ](../assets/evidence/week4/01-ThaiDuy-chrome-map-nearest.png) |
| Tìm gần nhất | Hiển thị 5 trạm | [Ảnh tìm gần nhất](../assets/evidence/week4/02-ThaiDuy-chrome-map-radius.png) |
| Tìm theo bán kính 500 m | Hiển thị 9 trạm | [Ảnh tìm theo bán kính](../assets/evidence/week4/03-ThaiDuy-chrome-map-polygon.png) |
| Vẽ đa giác | Hiển thị 13 trạm trong vùng chọn | [Ảnh tìm theo đa giác](../assets/evidence/week4/04-ThaiDuy-chrome-map-overview.png) |
| Vẽ đa giác tự cắt | Giao diện báo đa giác không hợp lệ | [Ảnh thông báo lỗi](../assets/evidence/week4/05-ThaiDuy-chrome-api-regression.png) |

## 4. Việc còn lại
- Đức Anh chạy checklist trên lab riêng
- Thái Duy đối chiếu kết quả, lưu minh chứng, tổng hợp giờ thực tế và chốt báo cáo
