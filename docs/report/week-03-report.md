# Báo cáo tuần 3

## Môn: Cloud Computing đợt 2 – HK1 2026-2027
- GVHD: Huỳnh Xuân Phụng
- Trưởng nhóm: Hồ Đặng Thái Duy - 24110179 - [apase95](https://github.com/apase95)
- Thành viên: Trần Đức Anh - 24110155 - [tranducanhyn99-prog](https://github.com/tranducanhyn99-prog)

## [Link GitHub](https://github.com/apase95/MappingOnRDS)

## Đề tài: Tìm kiếm trạm xe buýt tại TP.HCM dùng PostgreSQL và PostGIS trên AWS

## 1. Mục tiêu và phạm vi

- Đếm trực tiếp số hàng trên RDS trước và sau khi import lại cùng tệp GeoJSON để kiểm tra không tạo trùng theo `osm_id`
- Triển khai giao diện bản đồ Next.js/Leaflet bằng Terraform trên AWS Learner Lab và kiểm tra thao tác chọn một điểm trả về đúng 5 trạm gần nhất
- Chỉ bắt đầu tìm theo bán kính và polygon sau khi hai kiểm thử trên đạt và có minh chứng
- Hoàn thiện tích hợp cả ba chế độ trên bản đồ, chạy thử một lượt qua API AWS và thu minh chứng ngay trong tuần 3
- Chốt hướng dẫn demo, danh sách tài nguyên và các điểm cần đối soát để tuần 4 chỉ kiểm tra lại

## 2. Kiến trúc mục tiêu

- Luồng nhập: S3 private → Lambda import trong VPC qua S3 Gateway Endpoint → RDS PostgreSQL/PostGIS
- Giao diện Next.js/Leaflet được xuất thành tệp tĩnh, phục vụ qua API Gateway và Lambda trên AWS Learner Lab. [Mở bản đồ trên AWS](https://g6veo7riqc.execute-api.us-east-1.amazonaws.com/)
- Luồng tra cứu từ giao diện đã triển khai đi qua API Gateway của bản đồ → API Gateway tra cứu → Lambda tra cứu → RDS PostgreSQL/PostGIS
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
| 17/12/2026 | Kiểm tra phiên Learner Lab, trạng thái RDS và kết nối SQL chỉ đọc | Chưa ghi | Chưa ghi | [Trạng thái Learner Lab và RDS](../assets/evidence/week3/06-learner-lab-rds-status.jpg), [kết quả SQL qua TLS](../assets/evidence/week3/02-aws-cloudshell-rds-count.jpg) | Đạt |
| 17/12/2026 | Đếm số hàng trên RDS, import lại và đếm lần nữa | Chưa ghi | Chưa ghi | [Ảnh kết quả trên AWS CloudShell](../assets/evidence/week3/02-aws-cloudshell-rds-count.jpg) | Đạt |
| 17/12/2026 | Đối chiếu kết quả và lưu minh chứng để bàn giao | Chưa ghi | Chưa ghi | [Đối chiếu ETag tệp nguồn trên S3](../assets/evidence/week3/08-s3-geojson-etag.jpg), [kết quả trước và sau khi nhập lại](../assets/evidence/week3/02-aws-cloudshell-rds-count.jpg) | Đã lưu minh chứng |
| Chưa ghi | Triển khai giao diện bản đồ trên AWS và kiểm thử chọn điểm | Chưa ghi | Chưa ghi | [Ảnh bản đồ trên AWS](../assets/evidence/week3/05-aws-map-nearest.png) | Đạt |
| Chưa ghi | Triển khai và kiểm thử tìm theo bán kính | Chưa ghi | Chưa ghi | Điền commit và kết quả | Chờ hai bước kiểm thử trên |
| Chưa ghi | Triển khai và kiểm thử tìm theo polygon | Chưa ghi | Chưa ghi | Điền commit và kết quả | Chờ hai bước kiểm thử trên |
| 17/12/2026 | Đối chiếu log import và tình trạng tài nguyên Learner Lab | Chưa ghi | Chưa ghi | [Log lượt import](../assets/evidence/week3/07-cloudwatch-import-invocation.jpg), [trạng thái RDS](../assets/evidence/week3/06-learner-lab-rds-status.jpg) | Đã đối chiếu |
| Chưa ghi | Chạy thử ba chế độ qua API AWS và chốt checklist demo | Chưa ghi | Chưa ghi | Điền ảnh, kết quả API và phiên bản demo | Chờ hoàn tất bán kính và polygon |
| Chưa ghi | Tổng hợp báo cáo và kiểm tra minh chứng | Chưa ghi | Chưa ghi | Điền link báo cáo và minh chứng | Chưa ghi nhận |
| | **Tổng giờ thực tế** | **Chưa tổng hợp** | **Chưa tổng hợp** | | |

#### Thời lượng ước tính của Trần Đức Anh

| Công việc | Thời lượng ước tính |
|---|---:|
| Chuẩn bị Learner Lab, kiểm tra RDS và kết nối để chạy SQL | 1 giờ |
| Đếm trước khi nhập, chạy lại Lambda nhập dữ liệu và đếm sau khi nhập | 1 giờ 30 phút |
| Đối chiếu kết quả và lưu minh chứng để bàn giao | 45 phút |
| Đối chiếu log của lượt nhập và ghi nhận tình trạng tài nguyên trên Learner Lab | 45 phút |
| **Tổng ước tính** | **4 giờ** |

### Kiểm thử 1 — Đếm trực tiếp số hàng trên RDS sau khi import lại

- Tệp GeoJSON `prepared/bus-stops-hcm-sample.geojson` chứa 30 trạm mẫu
- Chạy truy vấn trên RDS trước import, gọi lại Lambda import với cùng tệp, rồi chạy lại chính truy vấn đó

```sql
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT osm_id) AS unique_stops
FROM public.bus_stops;
```

- Trước khi nhập lại, RDS có 30 hàng và 30 `osm_id` phân biệt.
- Lambda báo đã xử lý 30 trạm. Sau khi nhập lại, truy vấn trên RDS vẫn trả về 30 hàng và 30 `osm_id` phân biệt. ETag của tệp trên S3 giống nhau ở cả hai lần kiểm tra.

![Kết quả đếm trên RDS trước và sau khi nhập lại cùng tệp GeoJSON](../assets/evidence/week3/02-aws-cloudshell-rds-count.jpg)

*Hình 1. Kết quả kiểm thử nhập lại dữ liệu trên AWS CloudShell.*

- RDS `mappingonrds-phase2` ở trạng thái `available` tại `us-east-1`, với `PubliclyAccessible=false`. Hình 1 ghi lại truy vấn SQL chỉ đọc qua TLS. [Ảnh trạng thái Learner Lab và RDS](../assets/evidence/week3/06-learner-lab-rds-status.jpg)
- CloudWatch ghi nhận `START`, `END` và `REPORT` cho lượt gọi Lambda `mappingonrds-phase2-import` lúc 12:47 ngày 17/12/2026 (UTC+7), với Request ID `c54d95d9-200b-4357-b835-df334bde5308`. [Ảnh log CloudWatch](../assets/evidence/week3/07-cloudwatch-import-invocation.jpg)
- ETag hiện tại của tệp GeoJSON trên S3 khớp giá trị ghi trong Hình 1. [Ảnh đối chiếu tệp nguồn trên S3](../assets/evidence/week3/08-s3-geojson-etag.jpg)

### Kiểm thử 2 — Chọn điểm trên bản đồ AWS

- Chọn một điểm trên giao diện bản đồ đã triển khai. Bản đồ nền tải thành công và giao diện hiển thị **Tìm thấy 5 trạm**. [Mở bản đồ trên AWS](https://g6veo7riqc.execute-api.us-east-1.amazonaws.com/)
- Tại tọa độ kiểm thử `lat=10.7757`, `lon=106.7071`, API trả HTTP `200` và đúng 5 kết quả theo thứ tự khoảng cách tăng dần trong bộ 30 trạm mẫu. Bảng dưới đây làm tròn khoảng cách đến mét như trên giao diện. [Xem phản hồi API tại tọa độ kiểm thử](https://g6veo7riqc.execute-api.us-east-1.amazonaws.com/api/bus-stops/nearest?lat=10.7757&lon=106.7071)

| Thứ tự | Trạm | Khoảng cách (m) |
|---:|---|---:|
| 1 | Khách sạn Sofitel | 1.078 |
| 2 | Viện Pasteur | 2.300 |
| 3 | Trần Quốc Toản | 2.535 |
| 4 | Nhà thờ Hàng Xanh | 3.047 |
| 5 | Nhà thờ Hàng Xanh | 3.056 |

![Bản đồ trên AWS hiển thị điểm đã chọn và danh sách 5 trạm gần nhất](../assets/evidence/week3/05-aws-map-nearest.png)

*Hình 2. Trần Đức Anh chụp giao diện bản đồ trên AWS khi chọn một điểm khác với tọa độ trong bảng kiểm thử. Giao diện hiển thị 5 trạm gần nhất tại điểm đó.*

## Các commit tham chiếu đến

- Nền tảng tuần 2: [PR #8 — PostGIS và import](https://github.com/apase95/MappingOnRDS/pull/8) và [PR #9 — Terraform và API tra cứu](https://github.com/apase95/MappingOnRDS/pull/9)
- Tuần 3: bổ sung commit hoặc PR theo từng công việc sau khi có, kèm người thực hiện và bản được kiểm thử

## 4. Công việc còn lại và kế hoạch tuần tiếp theo

- Chỉ khi cả hai kiểm thử đạt mới triển khai bán kính và polygon, sau đó tích hợp và chạy thử cả ba chế độ ngay trong tuần 3
- Chốt hướng dẫn demo, danh sách tài nguyên, minh chứng, số giờ thực tế và các liên kết commit trong tuần 3
- Tuần 4 chỉ chạy lại checklist kiểm thử, đối chiếu kết quả với minh chứng và rà soát báo cáo, không lên kế hoạch thêm tính năng hoặc tài nguyên

## Phụ lục — Prompt mẫu và hướng dẫn do AI sinh

Các mẫu dưới đây ghi lại hướng dẫn có thể dùng để triển khai. Kết quả thực hiện được ghi sau khi áp dụng và kiểm thử.

### Mẫu 1 — Tìm 5 trạm gần nhất

**Prompt**

> Hãy hướng dẫn từng bước cách triển khai tính năng tìm 5 trạm xe buýt gần nhất trong MappingOnRDS, từ thao tác chọn điểm trên bản đồ Next.js/Leaflet đến API Gateway, Lambda và PostgreSQL/PostGIS. Nêu tệp cần xem, dữ liệu đầu vào, cách sắp xếp kết quả và cách kiểm thử trên AWS. Chỉ đưa hướng dẫn để tôi tự sửa mã và tự triển khai.

**Câu trả lời sinh ra của prompt**

**Hướng dẫn**

- Bắt đầu từ `frontend/components/MapView.tsx` và lần theo yêu cầu đến `infra/scripts/api.tf` và `backend/lookup.py`. Ghi lại tên tham số đầu vào và cấu trúc GeoJSON mà giao diện đang đọc.
- Thử URL tra cứu với `lat=10.7757&lon=106.7071`. Kiểm tra mã HTTP, số phần tử trong `features` và trường `distance_m` của từng phần tử. Nếu giao diện hiển thị sai, đối chiếu tọa độ đã nhấp với tọa độ gửi đi trước khi sửa truy vấn.
- Khi chụp ảnh minh chứng, để thấy URL AWS, điểm đã chọn và danh sách trạm. Ghi riêng tọa độ dùng để kiểm thử API nếu ảnh được chụp ở một điểm khác.

**Phần tôi đã chỉnh sửa**

Tôi cụ thể hóa các bước triển khai và kiểm thử như sau.

1. Kiểm tra `backend/lookup.py` và tuyến `GET /bus-stops/nearest`. Khi người dùng chọn điểm, gửi `lat` và `lon`. Kiểm tra miền giá trị trước khi truy vấn và dùng thứ tự kinh độ, vĩ độ khi tạo điểm PostGIS.
2. Sắp xếp các trạm theo khoảng cách từ điểm đã chọn, giới hạn 5 kết quả và trả GeoJSON kèm khoảng cách tính bằng mét. Trên bản đồ, hiển thị điểm người dùng chọn, các điểm trạm và danh sách theo thứ tự API trả về.
3. Kiểm thử trên link AWS bằng một điểm trong khu vực có dữ liệu mẫu. Xác nhận HTTP 200, đúng 5 kết quả và khoảng cách tăng dần. Thử thêm tọa độ sai để kiểm tra phản hồi HTTP 400.

Tôi bổ sung link triển khai AWS vào báo cáo và ghi lại kết quả thực tế tại tọa độ `lat=10.7757`, `lon=106.7071`. Phản hồi trả HTTP 200 và 5 trạm theo thứ tự khoảng cách tăng dần. Tôi chọn thêm một điểm trên bản đồ AWS và tự chụp ảnh có thanh địa chỉ, điểm đã chọn và danh sách 5 trạm để làm minh chứng. [Ảnh kiểm thử trên AWS](../assets/evidence/week3/05-aws-map-nearest.png)

### Mẫu 2 — Tìm trạm theo bán kính

**Prompt**

> Hãy hướng dẫn bổ sung chế độ tìm trạm theo bán kính vào bản đồ hiện có. Người dùng chọn tâm và nhập bán kính tính bằng mét. Hãy nêu cách thiết kế yêu cầu API, lọc bằng PostGIS, hiển thị vòng tròn và kiểm thử các trường hợp ở sát ranh giới. Chỉ ghi các bước để tôi tự triển khai.

**Câu trả lời sinh ra của prompt**

**Hướng dẫn**

- Phác thảo tuyến `GET /bus-stops/radius` với ba tham số `lat`, `lon` và `radius_m`. Giữ cấu trúc `FeatureCollection` để giao diện có thể dùng lại cách đọc GeoJSON của chế độ tìm gần nhất.
- Thử một điểm cố định với bán kính 500 m và 1.000 m. Các trạm ở kết quả 500 m phải xuất hiện trong kết quả 1.000 m nếu dùng cùng bộ dữ liệu và truy vấn không giới hạn số kết quả.
- Chốt cách hiển thị khi không có trạm. Một yêu cầu hợp lệ có thể trả HTTP 200 với `features: []`, còn bán kính sai định dạng hoặc ngoài giới hạn trả HTTP 400.

**Phần tôi đã chỉnh sửa**

Tôi cụ thể hóa cách triển khai dự kiến như sau.

1. Thêm chế độ chọn tâm trên bản đồ và trường nhập bán kính. Gửi tọa độ cùng `radius_m` tới tuyến tra cứu bán kính. Kiểm tra bán kính là số hữu hạn, lớn hơn 0 và nằm trong giới hạn do nhóm đặt.
2. Dùng `ST_DWithin` trên kiểu `geography` để lọc theo mét. Trả GeoJSON của các trạm trong phạm vi cùng khoảng cách từ tâm và sắp xếp theo khoảng cách. Giao diện vẽ vòng tròn và hiển thị trạng thái khi vùng tìm kiếm không có trạm.
3. Kiểm thử với một điểm và hai bán kính khác nhau. Kiểm tra các trạm ở trong, trên và ngoài ranh giới. Thử thêm bán kính không hợp lệ và trường hợp kết quả rỗng.

Tôi chưa chỉnh sửa mã cho chế độ bán kính trong bản hiện tại. Khi triển khai, tôi sẽ bổ sung bước chọn tâm, nhập bán kính theo mét và vẽ vòng tròn trên bản đồ. Tôi sẽ ghi lại kết quả kiểm thử cho các trạm nằm trong, trên và ngoài đường tròn.

### Mẫu 3 — Tìm trạm trong vùng đa giác

**Prompt**

> Hãy hướng dẫn bổ sung chế độ tìm trạm trong vùng đa giác do người dùng vẽ trên bản đồ. Nêu cách gửi GeoJSON, kiểm tra hình học, quy định xử lý trạm nằm trên biên và các ca kiểm thử. Chỉ trình bày hướng dẫn để tôi tự sửa mã và cấu hình Terraform nếu cần thêm tuyến API.

**Câu trả lời sinh ra của prompt**

**Hướng dẫn**

- Phác thảo tuyến `POST /bus-stops/polygon` để gửi đối tượng GeoJSON trong phần thân yêu cầu. Dùng đa giác đơn giản làm dữ liệu thử đầu tiên và lưu mẫu đó để có thể lặp lại kiểm thử.
- Chuẩn bị một vùng chứa một số trạm đã biết và một vùng tự cắt. Với vùng hợp lệ, so danh sách trả về với các điểm trên bản đồ. Với vùng tự cắt, kiểm tra API trả HTTP 400 cùng thông báo dễ hiểu.
- Kiểm thử thao tác xóa vùng trên giao diện. Sau khi xóa, cả đường viền đa giác và kết quả của lần tra cứu trước cần biến mất.

**Phần tôi đã chỉnh sửa**

Tôi cụ thể hóa cách triển khai dự kiến như sau.

1. Cho phép người dùng đặt các đỉnh trên bản đồ, hoàn tất và xóa vùng vẽ. Khi gửi GeoJSON `Polygon`, dùng thứ tự kinh độ, vĩ độ và khép kín vòng tọa độ.
2. Tại API, kiểm tra kiểu hình học, số đỉnh, giới hạn kích thước đầu vào và tính hợp lệ của đa giác. Dùng hệ tọa độ thống nhất với dữ liệu trạm. Nếu tính cả trạm nằm trên biên, dùng điều kiện `ST_Covers` phù hợp với kiểu dữ liệu truy vấn.
3. Trả GeoJSON để giao diện vẽ vùng và các trạm tìm được. Kiểm thử trạm trong vùng, ngoài vùng, trên biên, vùng không có trạm và đa giác tự cắt. Nếu thêm tuyến AWS, kiểm tra kế hoạch Terraform trước khi áp dụng.

Tôi chưa chỉnh sửa mã cho chế độ đa giác trong bản hiện tại. Khi triển khai, tôi sẽ bổ sung thao tác vẽ và xóa vùng, kiểm tra GeoJSON trước khi truy vấn và ghi rõ cách xử lý trạm trên biên. Tôi sẽ lưu minh chứng cho một vùng hợp lệ và một vùng tự cắt để đối chiếu kết quả.
