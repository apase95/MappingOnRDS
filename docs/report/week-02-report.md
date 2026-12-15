# Báo cáo tuần 2

## Môn: Cloud Computing đợt 2 – HK1 2026-2027
- GVHD: Huỳnh Xuân Phụng
- Trưởng nhóm: Hồ Đặng Thái Duy - 24110179 - [apase95](https://github.com/apase95)
- Thành viên: Trần Đức Anh - 24110155 - [tranducanhyn99-prog](https://github.com/tranducanhyn99-prog)

## [Link GitHub](https://github.com/apase95/MappingOnRDS)

## Đề tài: Tìm kiếm trạm xe buýt tại TP.HCM dùng PostgreSQL và PostGIS trên AWS

## 1. Mục tiêu và phạm vi

- Bật PostGIS, tạo bảng trạm xe buýt và chỉ mục GiST
- Nhập mẫu GeoJSON từ S3 vào RDS và chạy lại để kiểm tra không tạo trùng trạm theo `osm_id`
- Hoàn thiện mốc bấm trên bản đồ để tìm 5 trạm gần nhất. Kiểm thử riêng RDS, Lambda và API Gateway trước khi xác nhận luồng trên AWS

## 2. Kiến trúc mục tiêu

- Luồng nhập: S3 private -> S3 Gateway Endpoint -> Lambda import -> RDS PostgreSQL/PostGIS
- Luồng tra cứu: Next.js/Leaflet -> proxy Next.js cùng origin -> HTTP API Gateway -> Lambda tra cứu -> RDS
- Tài khoản import có quyền ghi và tài khoản tra cứu chỉ có quyền đọc
- Ngoài ra:
  - Chuyển đổi từ AWS CLI (AWS CloudFormation) thành Terraform do các thành viên trong nhóm quen dùng IaC của Terraform hơn
  - Terraform dùng chung tại `infra/scripts/` (do thầy chỉ yêu cầu commit chứ không cần chia theo tuần nên gom lại cho dễ quản lý và fix bug)

## Mạng và quyền truy cập

- RDS chạy private. Bản đã được ghi nhận trên Learner Lab dùng PostgreSQL 18.3, `db.t3.micro`, hiện tại chỉ setup trên 1 AZ, chưa triển khai trên Multi-AZs như kiến trúc đề ra
- Lambda dùng hai app subnet. SG DB nhận TCP `5432` từ SG của Lambda. Kết nối PostgreSQL trên AWS dùng TLS với `sslmode=verify-full`
- HTTP API chỉ tích hợp route `GET /bus-stops/nearest`, không công khai luồng bootstrap hoặc import

## 3. Công việc tuần 2 và bằng chứng

| Công việc | Minh chứng | Trạng thái |
|---|---|---|
| Bật PostGIS, tạo GiST và kiểm tra RDS | Ghi nhận PostGIS `3.6.3` và chỉ mục GiST trên RDS. Bootstrap local trả PostGIS `3.5.2` và xác nhận index, PostgreSQL local trả định nghĩa `USING gist` | Đã xác nhận PostGIS và GiST trên Learner Lab |
| Nhập GeoJSON | Ghi nhận hai lượt import, mỗi lượt xử lý 30 trạm. Local chạy lại hai lần với vai trò import và đếm trong PostGIS bảng vẫn có đúng 30 hàng | Hai lượt import trên Learner Lab đều báo xử lý 30 trạm, xác nhận không trùng ở local |
| Kiểm thử riêng Lambda tra cứu | Gọi handler với sự kiện dạng HTTP API v2 trên PostGIS local trả 5 trạm đã sắp xếp. Kiểm tra tài khoản tra cứu bị từ chối khi cập nhật bảng | Đạt local và đã invoke riêng trên Learner Lab |
| Kiểm thử riêng API Gateway | Terraform validate và plan giả lập đạt, thêm `infra/scripts/verify-nearest.sh` để kiểm tra riêng invoke Lambda và HTTP `200`/`400` qua URL Gateway, đồng thời so kết quả hợp lệ giữa route api | Đã kiểm thử HTTP `200` và `400` trên Learner Lab |
| Kiểm tra gói và frontend | Build ba ZIP Lambda thành công. Kiểm tra cú pháp shell và TypeScript đạt. Next.js mặc định dùng FastAPI local và có thể chuyển sang API AWS qua `BACKEND_URL` | Đạt kiểm tra local, có ảnh thao tác trên bản đồ và phản hồi proxy |

### Kiểm thử bản mới trên Learner Lab

Đã kiểm thử trên `us-east-1`:
- RDS PostgreSQL 18.3 private Single-AZ ở trạng thái `available`, bootstrap xác nhận PostGIS 3.6.3 và GiST
- Hai lượt Lambda import đều báo xử lý 30 trạm, nhưng chưa đếm trực tiếp số hàng trên RDS sau lượt thứ hai
- Trên PostGIS local, chạy import hai lần vẫn giữ đúng 30 hàng, xác nhận không tạo trùng theo `osm_id` trong kiểm thử local
- Gọi riêng Lambda tra cứu và API Gateway với tọa độ hợp lệ đều trả `200` và cùng 5 trạm theo thứ tự khoảng cách
- Tọa độ ngoài phạm vi `lat=91` trả `400` qua cả hai đường gọi

![Ảnh RDS trên AWS Console](../assets/evidence/week2/01-rds-console.png)
![Ảnh các Lambda trên AWS Console](../assets/evidence/week2/02-lambda-console.png)
![Ảnh tệp GeoJSON trên S3](../assets/evidence/week2/03-s3-console.png)
![Ảnh route tra cứu trên API Gateway](../assets/evidence/week2/04-api-gateway-console.png)

### Minh chứng tra cứu trên bản đồ

Chọn một điểm và xem 5 trạm gần nhất:
- Điểm được chọn màu tím, các trạm màu xanh
- Ảnh ghi nhận 5 khoảng cách tăng dần: 139m, 162m, 184m, 218m, 239m trong bộ 30 trạm mẫu

![Kết quả chọn điểm và hiển thị 5 trạm gần nhất](../assets/evidence/week2/05-find-nearest-bus-station.png)

Kết quả GeoJSON trên tab Network:
- Ảnh Network ghi lại một lượt bấm khác nên khoảng cách không trùng ảnh bản đồ phía trên
- Yêu cầu `nearest` nhận phản hồi GeoJSON qua proxy Next.js, gồm tọa độ, tên trạm và khoảng cách
- Ảnh Network không xác nhận phiên chụp dùng backend local hay API AWS, kết quả kiểm thử trực tiếp trên AWS được ghi ở phần trên

![Yêu cầu nearest và phản hồi GeoJSON trong Chrome DevTools](../assets/evidence/week2/06-find-nearest-bus-station-2.png)

## Các commit tham chiếu đến

[PR #8](https://github.com/apase95/MappingOnRDS/pull/8) của `tranducanhyn99-prog` hay thành viên mang MSSV `24110155` gồm bốn commit của thành viên này: `0176b26`, `e9aa25f`, `38f773b` và `88966da`. Commit `5aed783` do `apase95` hay thành viên mang MSSV `24110179` thực hiện để merge PR vào `dev`, không phải commit triển khai của thành viên `24110179`

- Chuyển hạ tầng sang Terraform:
  - Commit [`e452b03`](https://github.com/apase95/MappingOnRDS/commit/e452b03)
  - [PR #6](https://github.com/apase95/MappingOnRDS/pull/6)
  - Chuyển cấu hình tuần 1 từ CloudFormation sang Terraform
- Chuẩn bị PostGIS và luồng nhập:
  - Commit [`0176b26`](https://github.com/apase95/MappingOnRDS/commit/0176b26)
  - Đưa Terraform tuần 1 lên `infra/scripts/`, thêm migration PostGIS, index GiST và trình nhập GeoJSON
- Khai báo tài nguyên nhập dữ liệu:
  - Commit [`e9aa25f`](https://github.com/apase95/MappingOnRDS/commit/e9aa25f)
  - Thêm RDS private, Lambda bootstrap và Lambda import
  - Commit [`38f773b`](https://github.com/apase95/MappingOnRDS/commit/38f773b)
  - Hỗ trợ import từng Lambda hiện có vào Terraform state
- Xác minh nửa đầu tuần 2:
  - Commit [`88966da`](https://github.com/apase95/MappingOnRDS/commit/88966da)
  - Ghi kết quả apply và hai lượt nhập trên Learner Lab
  - Merge [PR #8](https://github.com/apase95/MappingOnRDS/pull/8) vào `dev` tại commit [`5aed783`](https://github.com/apase95/MappingOnRDS/commit/5aed783)
- Gộp Terraform root và xử lý giới hạn S3:
  - [PR #9](https://github.com/apase95/MappingOnRDS/pull/9)
  - Commit [3b39531](https://github.com/apase95/MappingOnRDS/commit/3b39531)
  - Gộp `infra/scripts/phase-02/` vào `infra/scripts/`
  - Giữ bucket hiện có khi Learner Lab chặn thao tác đọc Object Lock
- Hoàn thiện và kiểm thử luồng tra cứu:
  - [PR #9](https://github.com/apase95/MappingOnRDS/pull/9)
  - Commit [3b39531](https://github.com/apase95/MappingOnRDS/commit/3b39531)
  - Bổ sung Lambda chỉ đọc, HTTP API `GET /bus-stops/nearest` và script kiểm thử
  - Đã gọi riêng Lambda và API Gateway trên Learner Lab từ bản làm việc hiện tại

## 4. Công việc còn lại và kế hoạch tuần tiếp theo

- Đếm trực tiếp số hàng trong RDS sau khi import lại
- Trỏ Next.js vào API AWS và kiểm tra bấm trên bản đồ trả đúng 5 trạm, sau đó mới triển khai tìm theo bán kính và polygon
