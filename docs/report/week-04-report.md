# Báo cáo tuần 4

## Môn học: Điện Toán Đám Mây - Đợt 2, HK1, 2026–2027
- GVHD: TS.Huỳnh Xuân Phụng
- Trưởng nhóm: Hồ Đặng Thái Duy - 24110179 - [apase95](https://github.com/apase95)
- Thành viên: Trần Đức Anh - 24110155 - [tranducanhyn99-prog](https://github.com/tranducanhyn99-prog)
- Đề tài: Mapping application with PostgreSQL/PostGIS on RDS: nearest-point search (Group: Databases)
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
| 22/12/2026 | Xác minh Learner Lab, URL AWS và trạng thái RDS trên từng môi trường | Cả hai | 0.5 giờ | 0.5 giờ |
| 21/12/2026 | Merge PR #14 vào `dev`; đã xác minh commit trên GitHub | Thái Duy | - | 0.25 giờ |
| 22/12/2026 | Đối chiếu dữ liệu, kiểm thử PostGIS cục bộ và kiểm tra lại API trên lab | Cả hai | 0.5 giờ | - |
| 22–23/12/2026 | Kiểm kê tài nguyên, lập kế hoạch Terraform, triển khai và đồng bộ 30 trạm mẫu | Cả hai | 0.25 giờ | 0.5 giờ |
| 23/12/2026 | Chạy lại ba chế độ và các ca lỗi để nghiệm thu độc lập trên từng môi trường | Cả hai | 0.25 giờ | 0.5 giờ |
| 23/12/2026 | Cập nhật kết quả và liên kết minh chứng của lab Đức Anh | Thái Duy | - | 0.5 giờ |
| 23/12/2026 | Đối chiếu kết quả, lưu minh chứng và chốt báo cáo | Thái Duy | - | 0.5 giờ |
| | **Tổng giờ thực tế** | | **1.5 giờ** | **2.75 giờ** |

### 3.2. Kiểm thử lại trên AWS

| Ca kiểm thử | Đầu vào và kết quả đối chiếu | Lab Đức Anh | Lab Thái Duy |
|---|---|---|---|
| Mở bản đồ | Trang AWS trả `200` | Đạt | Đạt |
| 5 trạm gần nhất | Truy vấn API với điểm tham chiếu | 5 trạm | 5 trạm |
| Bán kính | Truy vấn API với bán kính 1.500 m | 30 trạm | 30 trạm |
| Đa giác | Truy vấn API với vùng tham chiếu | 30 trạm | 30 trạm |
| Đầu vào không hợp lệ | Vĩ độ `91`, bán kính `0`, đa giác tự cắt | `400` cả ba ca | `400` cả ba ca |
| Vùng không có trạm | Tâm `0,0`, bán kính 100 m | `200`, `features: []` | `200`, `features: []` |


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

- Ngày 23/12/2026, sau khi khởi động lại RDS, cả tám yêu cầu HTTP cho kết quả dự kiến. Trang trả `200`. Ba truy vấn hợp lệ trả lần lượt 5, 30 và 30 trạm với bộ đầu vào kiểm thử API. Ba đầu vào sai trả `400`, vùng trống trả `200` với `features: []`

### 3.7. Minh chứng thao tác trên bản đồ của Thái Duy

Các ảnh do Thái Duy chụp trực tiếp trong trình duyệt, có thanh địa chỉ AWS và lớp nền OpenStreetMap. Người dùng chọn điểm và vẽ vùng bằng chuột. Số trạm và khoảng cách phụ thuộc vào điểm hoặc vùng đã chọn

| Thao tác | Kết quả | Minh chứng |
|---|---|---|
| Mở trang | Bản đồ nền hiển thị đầy đủ | [Ảnh mở bản đồ](../assets/evidence/week4/thai-duy/01-map-overview.png) |
| Tìm gần nhất | Hiển thị 5 trạm | [Ảnh tìm gần nhất](../assets/evidence/week4/thai-duy/02-nearest.png) |
| Tìm theo bán kính 500 m | Hiển thị 9 trạm | [Ảnh tìm theo bán kính](../assets/evidence/week4/thai-duy/03-radius-500m.png) |
| Vẽ đa giác | Hiển thị 13 trạm trong vùng chọn | [Ảnh tìm theo đa giác](../assets/evidence/week4/thai-duy/04-polygon.png) |
| Vẽ đa giác tự cắt | Giao diện báo đa giác không hợp lệ | [Ảnh thông báo lỗi](../assets/evidence/week4/thai-duy/05-self-intersecting-polygon.png) |

### 3.8. Kiểm thử độc lập của Đức Anh

- Ban đầu, route bán kính và đa giác trả `404` trên lab riêng. Đức Anh triển khai bản tích hợp `85a9245`, đồng bộ lại 30 trạm mẫu và đối chiếu cả bốn gói Lambda trên AWS với bản build. [Kết quả đối chiếu triển khai](../assets/evidence/week4/duc-anh/deployment-verification.json)
- Sau triển khai, trang bản đồ và cả bảy yêu cầu API đều đạt. Gần nhất trả 5 trạm, bán kính 1.500 m và vùng đa giác đều trả 30 trạm. Ba đầu vào sai trả `400`, vùng trống trả `200` cùng danh sách rỗng. Ca đa giác dùng một vùng chữ nhật tham chiếu vì chưa có GeoJSON gốc tuần 3 [Nhật ký HTTP](../assets/evidence/week4/duc-anh/http-test-results.json)
- Chi tiết triển khai, lịch sử đồng bộ dữ liệu và kết quả theo từng ca được lưu trong [báo cáo riêng của Đức Anh](https://github.com/apase95/MappingOnRDS/blob/070619a9b9966797164b9c064231aa5e929e4534/docs/report/week-04-report.md)

### 3.9. PR báo cáo và minh chứng

- [PR #15 của Đức Anh](https://github.com/apase95/MappingOnRDS/pull/15) bổ sung báo cáo riêng, ảnh, nhật ký HTTP và kết quả đối chiếu triển khai
- [PR #16 của Thái Duy](https://github.com/apase95/MappingOnRDS/pull/16) bổ sung báo cáo và năm ảnh nghiệm thu giao diện. Cả hai PR đã được merge vào `dev`
- [PR #17 của Thái Duy](https://github.com/apase95/MappingOnRDS/pull/17) chốt báo cáo cuối cùng và nghiệm thu

## 4. Tài nguyên AWS và cách dừng sau khóa

- Hai thành viên thực hiện trên Learner Lab của mình tại `us-east-1`
- Các bước dưới đây là hướng dẫn bàn giao, không phải xác nhận tài nguyên đã được dừng

| Tài nguyên | Cách ngừng sử dụng mà không xóa |
|---|---|
| **API Gateway HTTP API** `mappingonrds-phase2`, stage `$default` | Không có nút Stop. Nếu cần khóa điểm truy cập, gỡ các route của ứng dụng nhưng giữ API, lưu cấu hình Terraform để phục hồi khi cần. Chỉ tắt endpoint `execute-api` không bảo đảm ngừng tính phí nếu URL vẫn nhận yêu cầu |
| **4 Lambda** `mappingonrds-phase2-bootstrap`, `mappingonrds-phase2-import`, `mappingonrds-phase2-nearest` và `mappingonrds-phase2-web` | Không có nút Stop. Sau khi khóa route API, ngừng gọi thủ công, tắt trigger nếu có và đặt reserved concurrency bằng `0`. Giữ nguyên code và cấu hình, kiểm tra các chỉ số invocations sau khi thực hiện |
| **RDS PostgreSQL/PostGIS** `mappingonrds-phase2` | Trong RDS -> Databases, chọn instance -> Actions -> Stop temporarily. Kiểm tra trạng thái `stopped`. Dừng chỉ ngừng phí chạy instance, lưu trữ, backup hoặc snapshot còn giữ vẫn có thể tính phí. AWS có thể tự khởi động lại instance sau tối đa 7 ngày |
| **Tài nguyên phụ trợ**: VPC, subnet, route table, security group, DB subnet group, S3 Gateway Endpoint, dữ liệu mẫu trên S3 và log CloudWatch | Các cấu hình mạng này không có thao tác Stop. Giữ dữ liệu cần bàn giao, kiểm tra dung lượng S3 và thời hạn giữ log CloudWatch vì dữ liệu còn giữ có thể phát sinh phí. Bucket S3 và `LabRole` có sẵn trong lab không phải tài nguyên do Terraform của nhóm tạo mới |


## 5. Khai báo sử dụng AI

#### Prompt 1 - Request
> Trang bản đồ trên Learner Lab vẫn mở nhưng API tra cứu báo lỗi. Hãy phân biệt lỗi do route API Gateway, RDS đang dừng và lỗi tải lớp nền OpenStreetMap. Đề xuất thứ tự kiểm tra trước khi thay đổi tài nguyên

#### Prompt 2 - Request
> Hãy đề xuất cách nghiệm thu ba chế độ tìm trạm trên hai Learner Lab riêng. Tôi muốn chụp ảnh thao tác thực tế trên bản đồ và ghi lại mã HTTP của các ca hợp lệ, đầu vào sai và vùng không có trạm

#### Prompt 1 - Response
- Mở trang và gọi API riêng để kiểm tra từng luồng. Trang trả `200` cho thấy giao diện đã tải. Nếu route tra cứu trả `404`, đối chiếu route hiện có trên API Gateway. Nếu API trả `503` với thông báo cơ sở dữ liệu không khả dụng, kiểm tra trạng thái RDS và log Lambda.
- Nếu vẫn thấy điểm trạm nhưng nền bản đồ trống, kiểm tra yêu cầu tải tile và lỗi DNS trong trình duyệt. Kiểm tra trạng thái tài nguyên trước, xin xác nhận nếu cần khởi động lại RDS, sau đó chạy lại các ca bị ảnh hưởng.

#### Prompt 2 - Response
- Trên mỗi lab, mở bản đồ, thử tìm gần nhất, chọn bán kính và vẽ đa giác. Chụp thanh địa chỉ cùng vùng chọn và kết quả hiển thị. Số trạm có thể thay đổi theo điểm bấm, bán kính hoặc vùng vẽ.
- Với lượt kiểm thử API, dùng đầu vào đã ghi lại để đối chiếu mã HTTP và số trạm. Kiểm tra vĩ độ ngoài phạm vi, bán kính bằng 0 và đa giác tự cắt đều trả `400`. Vùng không có trạm trả `200` với `features: []`.


#### Prompt 1 - Editted
- Em ghi lại trang AWS trả `200` trong khi các truy vấn cần cơ sở dữ liệu trả `503` lúc RDS đang dừng. Sau khi RDS được khởi động lại, em chạy lại tám yêu cầu HTTP và ghi kết quả ở mục 3.5–3.6. Lỗi DNS của lớp nền được ghi riêng

#### Prompt 2 - Editted
- Em dùng năm ảnh tự chụp để minh họa thao tác thực tế. Ảnh ghi nhận 5 trạm gần nhất, 9 trạm trong bán kính 500 m, 13 trạm trong vùng vẽ và cảnh báo đa giác tự cắt. Em dẫn riêng nhật ký HTTP của Đức Anh để đối chiếu các phản hồi API theo đầu vào đã ghi
