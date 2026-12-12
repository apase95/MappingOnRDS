# Báo cáo tuần 1

## Bổ sung source code cho lần nộp trước
- [MappingOnRDS](https://github.com/apase95/MappingOnRDS/)


## Đề tài: Tìm kiếm trạm xe buýt tại TP.HCM dùng PostgreSQL và PostGIS trên AWS


## 1. Mục tiêu và phạm vi

Ứng dụng cho phép người dùng chọn vị trí hoặc khoanh vùng trên bản đồ để tìm trạm xe buýt từ OpenStreetMap
- Tìm K điểm gần nhất: Ví dụ, 5 trạm xe buýt gần nhất, dùng KNN với gọi query sắp xếp và chỉ mục GiST phù hợp
- Tìm theo bán kính: Ví dụ, các trạm xe buýt trong vòng 500m, gọi query tìm điểm trong khoảng trên bản đồ, tính khoảng cách tính bằng mét
- Tìm kiếm theo vùng: Ví dụ, các trạm xe buýt trong vùng người dùng khoanh, gọi query tìm trong khoảng với dữ liệu điểm để tính cả điểm nằm trên biên


## 2. Kiến trúc mục tiêu
- Kiến trúc: 
![Sơ đồ kiến trúc Mapping on RDS](../assets/Mapping_RDS_Architecture.png)

Một số lưu ý:
- Không yêu cầu đăng nhập ở bản demo
- Không cấu hình CORS cho origin frontend
- Tái sử dụng dữ liệu về bản đồ từ dự án cũ
- Đọc dữ liệu đã lọc qua S3 Gateway Endpoint và ghi theo lô vào PostGIS
- Tái sử dụng giao diện Next.js/Leaflet của dự án cũ


## Mạng và quyền truy cập
Đã xác nhận tuần 1 (VPC, subnet, route table, SG, S3, liên kết endpoint) và các services (Lambda, API Gateway, RDS Multi-AZ, CloudWatch)

- VPC: `10.20.0.0/16`
- Subnet A: `app-a`: `10.20.10.0/24` và `db-a`: `10.20.110.0/24`
- Subnet B: `app-b`: `10.20.20.0/24` và `db-b`: `10.20.120.0/24`
- RDS DNS endpoint và TLS trên TCP là `5432`
- `sg-db` chỉ nhận TCP `5432` từ security group của Lambda
- Hai hàm dùng tài khoản PostgreSQL riêng
- Luồng import không cần NAT để truy cập S3

## 3. Công việc tuần 1 và bằng chứng

| Thời lượng kế hoạch / sinh viên | Công việc | Bằng chứng cần có | Trạng thái |
|---|---|---|---|
| 1,5 giờ | Tìm hiểu dịch vụ và kiểm tra giới hạn Learner Lab | Bảng region, AZ, quyền LabRole, instance class và ngân sách | Thiết kế đã vẽ |
| 2 giờ | Chốt hai luồng, kiến trúc Multi-AZ và cách tái sử dụng repo | Vẽ sơ đồ và lập bảng cấu hình | Đã có tài liệu thiết kế |
| 2,5 giờ | Tạo và xác nhận VPC, subnet, route tables, SG, S3 và gắn tag | Ảnh console hoặc CLI | Đã launch trên AWS |
| 1 giờ | Kiểm tra thẻ OSM, chuẩn bị và tải tệp mẫu lên S3 | Tên object, nguồn dữ liệu | Đã launch trên AWS |
| 1 giờ | Tổng hợp báo cáo và chuẩn bị tuần 2 | Báo cáo tuần 1, nhật ký giờ thực tế, danh sách kiểm thử | Báo cáo đã có |


- `01-vpc-subnets.jpg`
  - Đã tạo VPC 10.20.0.0/16 tại us-east-1
  - Bật DNS support và DNS hostnames
  - 4 subnet theo thiết kế: app-a/db-a ở us-east-1a, app-b/db-b ở us-east-1b

![VPC và các subnet](../assets/evidence/week1/01-vpc-subnets.jpg)

- `02-route-tables-security-groups.jpg`
  - Có một route table dùng chung cho hai app subnet và một route table dùng chung cho hai DB subnet
  - SG Lambda không có inbound rule, SG DB chỉ nhận TCP 5432 từ SG Lambda

![Route tables và security groups](../assets/evidence/week1/02-route-tables-security-groups.jpg)

- `03-s3-private-bucket.jpg`
  - Đã tạo bucket S3 tại us-east-1, bật cả 4 tùy chọn Block Public Access, mã hóa SSE-S3 (AES256) và xác nhận tag trên bucket

![Bucket S3 private](../assets/evidence/week1/03-s3-private-bucket.jpg)

- `04-s3-gateway-endpoint.jpg`
  - S3 Gateway Endpoint ở trạng thái available
  - Route theo S3 prefix list
  - Endpoint policy giới hạn ListBucket và GetObject

![S3 Gateway Endpoint](../assets/evidence/week1/04-s3-gateway-endpoint.jpg)

- `05-osm-bus-stops-s3.jpg`
  - Đã tải tệp Overpass JSON gốc và GeoJSON đã lọc lên S3

![Dữ liệu trạm xe buýt OSM trên S3](../assets/evidence/week1/05-osm-bus-stops-s3.jpg)

## 4. Kế hoạch các tuần tiếp theo
- Tuần 2:
  - Bật PostGIS, kiểm tra dữ liệu đã lọc, chạy import và tạo chỉ mục GiST
  - Kiểm thử riêng RDS, Lambda và API Gateway
  - Mốc đầu tiên: Bấm trên bản đồ thấy 5 trạm xe buýt gần nhất
- Tuần 3:
  - Tích hợp ba chế độ tìm trạm xe buýt trên bản đồ
  - Kiểm tra quyền, giới hạn truy vấn, log và metric CloudWatch
  - Dùng IaC để thực hiện lab
- Tuần 4:
  - Kiểm thử đầu-cuối, thu số liệu hiệu năng, xem chi phí, lưu bằng chứng và demo
  - Dọn tài nguyên sau khi thu đủ bằng chứng
