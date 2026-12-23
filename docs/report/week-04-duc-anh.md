# Báo cáo tuần 4

## Môn: Cloud Computing đợt 2 - HK1 2026-2027
- GVHD: Huỳnh Xuân Phụng
- Trưởng nhóm: Hồ Đặng Thái Duy - 24110179 - [apase95](https://github.com/apase95)
- Thành viên: Trần Đức Anh - 24110155 - [tranducanhyn99-prog](https://github.com/tranducanhyn99-prog)
- Đề tài: Tìm kiếm trạm xe buýt tại TP.HCM dùng PostgreSQL và PostGIS trên AWS
- [Source Code](https://github.com/apase95/MappingOnRDS)

## 1. Mục tiêu và phạm vi
- Tuần 3 đã được GVHD duyệt; tuần 4 tập trung chốt bản tích hợp và kiểm thử lại, không thêm tính năng
- Đã merge [PR #14](https://github.com/apase95/MappingOnRDS/pull/14) vào `dev` ngày 21/12/2026; bản tích hợp được ghi tại mục 3.3
- Kiểm tra lại URL bản đồ trên AWS, chạy ba chế độ tra cứu và các ca lỗi, rồi đối chiếu với minh chứng tuần 3

## 2. Kiến trúc và môi trường kiểm thử
- API Gateway phục vụ giao diện Next.js/Leaflet xuất tĩnh qua Lambda hosting; các route cùng tên miền gọi Lambda tra cứu để đọc RDS PostgreSQL/PostGIS private
- Dữ liệu kiểm thử là bộ 30 trạm mẫu, không đại diện cho toàn TP.HCM
- Theo phản hồi của GVHD, trang bản đồ tuần 3 vẫn mở được nhưng endpoint tra cứu trả `500` sau khi lab bị thu; đây là tình trạng được phản ánh, chưa phải kết quả kiểm thử tuần 4
- Đức Anh và Thái Duy kiểm tra và nghiệm thu độc lập trên hai Learner Lab riêng. Cả hai dùng cùng phiên bản mã, bộ dữ liệu mẫu và checklist để kết quả có thể đối chiếu; không dùng chung credential hoặc Terraform state
- URL và trạng thái Learner Lab/RDS của mỗi thành viên
  - **Đức Anh** — [Bản đồ tích hợp](https://hd4wkcym88.execute-api.us-east-1.amazonaws.com/) tại `us-east-1`. RDS `mappingonrds-phase2` ở trạng thái `available` và không mở công khai khi kiểm thử. Đã kết thúc phiên lab ngày 23/12/2026.
  - **Thái Duy** — **Chưa xác minh**

## 3. Công việc, thời lượng và minh chứng

### 3.1. Phân công và nhật ký giờ

| Ngày | Công việc | Phụ trách | Giờ thực tế — Đức Anh | Giờ thực tế — Thái Duy |
|---|---|---|---:|---:|
| 22/12/2026 (Đức Anh) | Xác minh Learner Lab, URL AWS và trạng thái RDS trên từng môi trường | Cả hai | 28 phút | Chưa ghi |
| 21/12/2026 (ngày merge) | Merge PR #14 vào `dev`; đã xác minh commit trên GitHub | Thái Duy | Chưa ghi | Chưa ghi |
| 22/12/2026 | Đối chiếu dữ liệu, kiểm thử PostGIS cục bộ và kiểm tra lại API trên lab | Đức Anh | 13 phút | — |
| 22–23/12/2026 | Kiểm kê tài nguyên, lập kế hoạch Terraform, triển khai và đồng bộ 30 trạm mẫu | Đức Anh | 16 phút | — |
| 23/12/2026 (Đức Anh) | Chạy lại ba chế độ và các ca lỗi để nghiệm thu độc lập trên từng môi trường | Cả hai | 11 phút | Chưa ghi |
| 23/12/2026 | Cập nhật kết quả và liên kết minh chứng của lab Đức Anh | Đức Anh | 1 phút | — |
| Chưa ghi | Đối chiếu kết quả, lưu minh chứng và chốt báo cáo | Thái Duy | 0 giờ | Chưa ghi |
| | **Tổng giờ thực tế** | | **≈ 1 giờ 09 phút** | **Chưa tổng hợp** |

Thời lượng của Đức Anh được ước tính theo nhật ký, bao gồm thời gian chạy công cụ, chụp và lưu minh chứng. Tổng thời lượng không tính các khoảng nghỉ và những lần kiểm kê thiếu mốc bắt đầu.

### 3.2. Kiểm thử lại trên AWS

| Ca kiểm thử | Đầu vào và kết quả đối chiếu | Lab Đức Anh | Lab Thái Duy |
|---|---|---|---|
| Mở bản đồ | Trang AWS trả `200` và hiển thị bản đồ; kiểm tra riêng các route tra cứu | HTTP `200`, hiển thị [bản đồ](../assets/evidence/week4/00-map.png) | Chưa kiểm thử |
| 5 trạm gần nhất | `lat=10.7760179649`, `lon=106.7020082474` → `200`, 5 trạm, khoảng cách xấp xỉ 88, 176, 202, 209 và 215 m như tuần 3 | HTTP `200`, 5 trạm. API khớp cả 5 khoảng cách tại tâm chuẩn. Khi chọn tâm bằng tay, các khoảng cách hiển thị chênh tối đa 1 m. [Bản đồ](../assets/evidence/week4/01-nearest.png) | Chưa kiểm thử |
| Bán kính | Cùng tâm, bán kính 1.500 m → `200`, 30 trạm mẫu nếu dữ liệu không đổi | HTTP `200`, đủ 30 trạm. [Bản đồ](../assets/evidence/week4/02-radius1500.png) | Chưa kiểm thử |
| Polygon | Gửi lại GeoJSON của vùng chữ nhật đã thử tuần 3 → `200`, 30 trạm mẫu nếu dữ liệu không đổi | HTTP `200`, đủ 30 trạm với [hình chữ nhật thay thế](../assets/evidence/week4/03-polygon.png). Xem mục 5.2 | Chưa kiểm thử |
| Đầu vào không hợp lệ | Vĩ độ `91`, bán kính `0`, polygon tự cắt → `400` cho từng yêu cầu | Cả 3 yêu cầu trả HTTP `400`. [Cảnh báo đa giác tự cắt](../assets/evidence/week4/04-cross.png) | Chưa kiểm thử |
| Vùng không có trạm | Tâm `0,0`, bán kính 100 m → `200`, `features: []` | HTTP `200`, danh sách rỗng (`features: []`) | Chưa kiểm thử |

- Mỗi thành viên ghi riêng ngày giờ, URL, đầu vào, mã HTTP và số trạm trên lab của mình và gửi ảnh có thanh địa chỉ AWS cùng kết quả trên bản đồ cho Thái Duy
- Thái Duy đối chiếu kết quả giữa hai lab, lưu minh chứng theo từng môi trường và chốt báo cáo
- Đối chiếu ảnh và phản hồi API trong [mục 3.5 của báo cáo tuần 3](https://github.com/apase95/MappingOnRDS/blob/85a9245ec55f0998e3f1b1b5511dbe44f6a141dd/docs/report/week-03-report.md#35-phần-làm-thêm---triển-khai-cả-bản-đồ-trên-aws); ghi rõ nếu URL, dữ liệu hoặc đầu vào thay đổi
- Nếu trang mở nhưng API trả `500` hoặc lab không còn truy cập được, lưu phản hồi lỗi và ghi **chưa đạt** hoặc **chưa kiểm thử** tương ứng; không dùng ảnh tuần 3 thay cho minh chứng tuần 4

### 3.3. Commit tham chiếu
- [`07d2dc9`](https://github.com/apase95/MappingOnRDS/commit/07d2dc92fe60979363c991aa628f7d73101cda13) — Tra cứu bán kính, polygon và hosting trên cùng API Gateway
- [`764b9b5`](https://github.com/apase95/MappingOnRDS/commit/764b9b5513dda790998da17ed361080e7924d259) — Báo cáo và minh chứng tuần 3
- [`85a9245`](https://github.com/apase95/MappingOnRDS/commit/85a9245ec55f0998e3f1b1b5511dbe44f6a141dd) — Merge PR #14 vào `dev`, gồm hai commit ở trên; đây là bản tham chiếu để kiểm thử lại tuần 4
- Đã đối chiếu mã nguồn: nhánh local `feat/week-03-spatial-search` tại `764b9b5` có nội dung đã commit giống `origin/dev` tại `85a9245`. Trên lab riêng, Đức Anh đã triển khai `85a9245` và xác nhận cả bốn gói Lambda trên AWS khớp với bản build từ commit này (mục 5.1).

## 4. Việc còn lại trước khi nộp
- Cả hai kiểm thử độc lập trên lab riêng với bản tích hợp `85a9245` làm mốc đối chiếu. Đức Anh đã hoàn thành phần kiểm thử trên lab riêng. Ca polygon dùng hình chữ nhật thay thế như mô tả ở mục 5.2.
- Thái Duy đối chiếu kết quả, lưu minh chứng, tổng hợp giờ thực tế và chốt báo cáo

## 5. Kết quả kiểm thử độc lập — Trần Đức Anh (24110155)

### 5.1. Phiên bản và dữ liệu trên AWS

Ngày 23/12/2026 (UTC+7), Đức Anh kiểm thử bản tích hợp `85a9245` trên Learner Lab riêng. Giao diện và API `/bus-stops` cùng chạy trên [hd4wkcym88](https://hd4wkcym88.execute-api.us-east-1.amazonaws.com/). [Kết quả kiểm tra triển khai](../assets/evidence/week4/deployment.json) xác nhận mã băm của cả bốn gói Lambda trên AWS khớp với bản build từ commit này.

Bộ dữ liệu cũ có 30 trạm nhưng không có ID nào trùng với mẫu trong Git. Sau khi sao lưu và đối chiếu bảng cũ, Đức Anh cập nhật 30 dòng trong một giao dịch, kiểm tra lại toàn bộ bảng và xác nhận tệp trên S3 khớp với `data/samples/bus-stops-hcm.geojson`. Terraform đã cập nhật cấu hình RDS tại chỗ. Không có thao tác xóa hoặc khởi tạo lại RDS.

### 5.2. Kết quả và đối chiếu với tuần 3

Trang bản đồ và 7 yêu cầu API đều trả mã HTTP và kết quả mong đợi với các đầu vào đã dùng. Mục 3.2 liên kết đến 5 ảnh giao diện. [Nhật ký HTTP](../assets/evidence/week4/http.json) lưu thời điểm, URL, đầu vào và kết quả từng ca, bao gồm cả các phản hồi lỗi và vùng không có trạm.

- **Gần nhất.** Tại tâm chuẩn ở mục 3.2, API trả 88, 176, 202, 209 và 215 m sau khi làm tròn, khớp tuần 3. Điểm bấm tay trên bản đồ cho cùng 5 trạm theo đúng thứ tự, với khoảng cách 88, 176, 201, 210 và 214 m.
- **Bán kính.** Với bán kính 1.500 m, API trả đủ 30 trạm theo khoảng cách tăng dần. Giao diện hiển thị đủ 30 tên trạm, thứ tự có chênh lệch do chọn tâm bằng tay.
- **Polygon.** Chưa tìm được GeoJSON gốc của tuần 3 để gửi lại chính xác. Ca API dùng hình chữ nhật có kinh độ từ 106.697 đến 106.708 và vĩ độ từ 10.770 đến 10.782. Hình vẽ riêng trên giao diện và hình gửi qua API đều cho đủ 30 trạm. Nút **Xóa vùng chọn** xóa hình vẽ và danh sách kết quả.
- **Đầu vào sai và vùng rỗng.** Vĩ độ 91, bán kính 0 m và đa giác tự cắt đều trả `400`. Giao diện cảnh báo khi các cạnh tự cắt. Truy vấn tại (0, 0) với bán kính 100 m trả `200` và mảng rỗng.
