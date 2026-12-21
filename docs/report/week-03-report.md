# Báo cáo tuần 3
## Môn: Cloud Computing đợt 2 - HK1 2026-2027
- GVHD: Huỳnh Xuân Phụng
- Trưởng nhóm: Hồ Đặng Thái Duy - 24110179 - [apase95](https://github.com/apase95)
- Thành viên: Trần Đức Anh - 24110155 - [tranducanhyn99-prog](https://github.com/tranducanhyn99-prog)
- Đề tài: Tìm kiếm trạm xe buýt tại TP.HCM dùng PostgreSQL và PostGIS trên AWS
- [Source code](https://github.com/apase95/MappingOnRDS) · [Bản đồ trên AWS Learner Lab](https://2pbbcayzak.execute-api.us-east-1.amazonaws.com/)

## 1. Mục tiêu và phạm vi
- Đếm trực tiếp số hàng trên RDS trước và sau khi nhập lại cùng tệp GeoJSON để xác nhận không tạo trùng theo `osm_id`
- Chạy Next.js với API Gateway làm backend và đối chiếu cùng một lượt bấm với phản hồi trực tiếp từ API AWS
- Sau khi hai kiểm thử trên đạt, bổ sung tìm theo bán kính và vùng polygon
- Phần làm thêm: Triển khai giao diện và cả ba chế độ tra cứu trên cùng URL API Gateway để demo không cần chạy Next.js trên máy

## 2. Kiến trúc và môi trường kiểm thử
- Nhập dữ liệu:
  - Lambda import trong VPC đọc GeoJSON từ S3 private qua S3 Gateway Endpoint
  - Sau đó ghi vào RDS PostgreSQL/PostGIS
- Bản đồ tích hợp:
  - API Gateway phục vụ trang Next.js/Leaflet xuất tĩnh qua Lambda hosting
  - Các route tra cứu trên cùng tên miền gọi Lambda tra cứu để đọc RDS private
- Hai môi trường AWS:
  - Đức Anh dùng lab riêng để kiểm tra nhập lại và làm bản demo ban đầu
  - Duy dùng lab tích hợp để xác minh Next.js qua AWS rồi triển khai bản đồ cuối tuần

## 3. Công việc, thời lượng và minh chứng
### 3.1. Phân công và nhật ký giờ
| Ngày kiểm thử | Công việc | Phụ trách | Giờ thực tế|
|---|---|---|:-:|
| 17/12/2026 | Chuẩn bị Learner Lab, kiểm tra RDS và kết nối SQL | Đức Anh | 1 giờ |
| 17/12/2026 | Đếm số hàng, nhập lại GeoJSON và đếm lại | Đức Anh | 2 giờ |
| 17/12/2026 | Đối chiếu ETag, lưu minh chứng và bàn giao | Đức Anh | 1 giờ |
| 17/12/2026 | Đối chiếu log CloudWatch và trạng thái RDS | Đức Anh | 1 giờ |
| 20/12/2026 | Kiểm thử lượt bấm trên Next.js qua API AWS | Thái Duy | 1,5 giờ |
| 20/12/2026 | Triển khai và kiểm thử tìm theo bán kính | Thái Duy | 2 giờ |
| 20/12/2026 | Triển khai và kiểm thử tìm theo polygon | Thái Duy | 3 giờ |
| 20/12/2026 | Chạy thử ba chế độ qua AWS và lưu minh chứng | Thái Duy | 1 giờ |
| 20/12/2026 | Đưa giao diện và API lên cùng URL bằng Terraform | Thái Duy | Phần làm thêm |
| 20/12/2026 | Tổng hợp báo cáo và đối chiếu commit/PR | Thái Duy | 0,5 giờ |
| | **Tổng** | | **Đức Anh: 5 giờ · Thái Duy: 8 giờ** |

### 3.2. Kiểm thử nhập lại trên lab của Đức Anh
- Chạy cùng truy vấn SQL trước và sau khi gọi lại Lambda import với tệp `prepared/bus-stops-hcm-sample.geojson`

```sql
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT osm_id) AS unique_stops
FROM public.bus_stops;
```

- Trước và sau khi nhập lại đều có **30 hàng và 30 `osm_id` duy nhất**; Lambda báo xử lý 30 trạm
- Kết luận: Nhập lại bộ mẫu không tạo hàng trùng
- Đối chiếu [trạng thái RDS private](../assets/evidence/week3/01-rds-status.jpg), [log CloudWatch của lượt import](../assets/evidence/week3/03-cloudwatch-reimport-log.jpg) và [ETag của tệp S3](../assets/evidence/week3/04-s3-source-etag.jpg)

![Kết quả SQL trước và sau khi nhập lại trên RDS](../assets/evidence/week3/02-rds-reimport-row-count.jpg)

#### Mẫu 1 - Kết nối Learner Lab và kiểm tra RDS private
**Prompt**
> Em dùng Windows PowerShell và AWS Learner Lab riêng cho dự án MappingOnRDS. Hãy hướng dẫn cách cấu hình AWS CLI với credential tạm, xác minh đúng tài khoản và vùng, rồi kiểm tra trạng thái RDS PostgreSQL private. Chỉ dùng placeholder, không yêu cầu gửi key hoặc mở RDS ra Internet. Cho biết cách phân biệt lỗi token hết hạn với lỗi không kết nối được cơ sở dữ liệu

**Câu trả lời của AI**
Trong `%USERPROFILE%\.aws\credentials`, tạo profile `[learner-lab]` và lưu cả ba giá trị tạm mà Learner Lab cấp: `aws_access_key_id`, `aws_secret_access_key` và `aws_session_token`. Giữ file này ngoài repo. Sau đó, dùng PowerShell để kiểm tra danh tính trước khi tra cứu RDS:

```powershell
aws sts get-caller-identity --profile learner-lab --region us-east-1
aws rds describe-db-instances --profile learner-lab --region us-east-1 --db-instance-identifier mappingonrds-phase2 --query 'DBInstances[0].{Status:DBInstanceStatus,Public:PubliclyAccessible}' --output table
```

- So ID tài khoản do STS trả về với ID của lab trước khi tiếp tục. Nếu gặp `ExpiredToken`, thay cả ba giá trị bằng credential của phiên mới
- `available` và `Public=false` xác nhận trạng thái instance, không xác nhận máy đã kết nối được PostgreSQL. Nếu SQL bị timeout, kiểm tra đường mạng, security group và cổng 5432 từ môi trường được phép truy cập; không bật public để thử

**Thứ em đã thay đổi**
- Em bổ sung [ảnh trạng thái](../assets/evidence/week3/01-rds-status.jpg) của `mappingonrds-phase2` tại `us-east-1`, ghi rõ `available` và `PubliclyAccessible=false`
- Em ghi riêng kết quả SQL chỉ đọc qua TLS, thay vì dùng trạng thái `available` để kết luận đã kết nối được RDS

#### Mẫu 2 - Kiểm tra nhập lại GeoJSON không tạo hàng trùng
**Prompt**
> Em có bảng `public.bus_stops` trên RDS và Lambda nhập tệp `prepared/bus-stops-hcm-sample.geojson`. Hãy đưa quy trình đếm trực tiếp số hàng và số `osm_id` duy nhất trước và sau khi gọi lại Lambda bằng cùng tệp. Giải thích cách đặt điều kiện đạt và vì sao số bản ghi Lambda báo đã xử lý không thay cho kết quả đếm trên RDS

**Câu trả lời của AI**
1. Mở kết nối chỉ đọc tới đúng RDS và chạy `SELECT COUNT(*) AS total_rows, COUNT(DISTINCT osm_id) AS unique_stops FROM public.bus_stops;`. Lưu hai giá trị và thời điểm truy vấn
2. Gọi Lambda ở chế độ đồng bộ với cùng S3 object. Kiểm tra phản hồi không có `FunctionError`, rồi đợi lượt gọi kết thúc trước khi chạy lại đúng câu SQL trên cùng cơ sở dữ liệu
3. Nếu bảng đã chứa đủ 30 trạm mẫu, cả hai lần đếm phải trả `total_rows = 30` và `unique_stops = 30`. Nếu số hàng tăng, chưa thể kết luận nhập lại không tạo bản ghi mới

Đừng dùng riêng `imported: 30` làm điều kiện đạt: đó là số trạm trình nhập xử lý. Số này có thể vẫn là 30 khi câu lệnh ghi chỉ cập nhật các hàng đã có

**Thứ em đã thay đổi**
- Em dùng đúng bảng `public.bus_stops` và tệp `prepared/bus-stops-hcm-sample.geojson`, rồi lưu hai lần đếm vào [cùng một minh chứng](../assets/evidence/week3/02-rds-reimport-row-count.jpg) để so sánh trực tiếp
- Em tách số trạm Lambda báo xử lý khỏi hai kết quả SQL: **30 → 30 hàng** và **30 → 30 `osm_id` duy nhất**

#### Mẫu 3 - Đối chiếu log CloudWatch và ETag của tệp nguồn
**Prompt**
> Em cần bàn giao minh chứng cho đúng lượt Lambda import lại trạm xe buýt. Hãy hướng dẫn đối chiếu mốc thời gian và Request ID với các dòng `START`, `END`, `REPORT` trên CloudWatch, rồi so ETag của tệp GeoJSON trên S3. Hãy phân biệt mỗi loại minh chứng xác nhận được điều gì và đề xuất cách chụp ảnh không lộ credential

**Câu trả lời của AI**
- Mở log group `/aws/lambda/mappingonrds-phase2-import`, thu hẹp khung giờ quanh lần gọi rồi lọc theo Request ID. Lưu các dòng `START`, `END`, `REPORT` của cùng Request ID; ghi rõ múi giờ khi đối chiếu với ảnh SQL
- Trước và sau khi gọi import, dùng `aws s3api head-object --bucket TEN_BUCKET --key prepared/bus-stops-hcm-sample.geojson --query ETag --output text` cho cùng bucket và key. So hai giá trị ETag để đối chiếu object, không diễn giải ETag là số hàng hay mặc định coi là checksum của tệp
- Khi chụp ảnh, chỉ để khung giờ, Request ID, tên log group hoặc key cần đối chiếu; che thông tin tài khoản và không mở tab credential. Dùng ảnh SQL trước/sau để kết luận số hàng, vì các dòng log hệ thống không tự chứng minh việc ghi dữ liệu thành công

**Thứ em đã thay đổi**
- Em bổ sung [log có Request ID](../assets/evidence/week3/03-cloudwatch-reimport-log.jpg) của lượt import lúc 12:47 ngày 17/12/2026 (UTC+7), thay vì chỉ ghi chung là Lambda đã chạy
- Em ghi [ETag của tệp nguồn](../assets/evidence/week3/04-s3-source-etag.jpg) riêng và đối chiếu với ảnh đếm SQL

### 3.3. Kiểm thử Next.js qua AWS trước khi bổ sung tra cứu vùng
- Trên lab tích hợp, chạy Next.js local với `BACKEND_URL` trỏ vào API Gateway, không dùng FastAPI local
- Bấm bản đồ tại `lat=10.7739943473407`, `lon=106.70535564422607`. Proxy Next.js và API Gateway gọi trực tiếp cùng tọa độ đều trả `200` với GeoJSON giống nhau
- Giao diện hiển thị đúng 5 trạm theo thứ tự khoảng cách **91, 223, 228, 234 và 319 m**; API trả `400` với tọa độ không hợp lệ
- [Ảnh demo ban đầu của Đức Anh](https://github.com/apase95/MappingOnRDS/blob/f54656826b6c3360650b02c4782cacd0116b515f/docs/assets/evidence/week3/05-aws-map-nearest.png) thuộc lab riêng và không phải minh chứng của lượt thử này

![Next.js dùng API AWS của lab tích hợp để tìm 5 trạm](../assets/evidence/week3/05-nextjs-local-aws-api.png)

#### Mẫu 4 - Đối chiếu lượt bấm tìm 5 trạm qua API AWS
**Prompt**
> Giao diện Next.js/Leaflet của Em đang chạy trên máy, còn API tra cứu dùng AWS API Gateway. Hãy hướng dẫn đặt `BACKEND_URL` và kiểm thử một lượt bấm: lấy đúng `lat` và `lon` từ yêu cầu của trình duyệt, gọi lại API Gateway với cùng tọa độ, rồi so mã HTTP, GeoJSON và thứ tự 5 trạm. Giải thích cách xác nhận backend là AWS dù địa chỉ giao diện vẫn là localhost

**Câu trả lời của AI**
Đặt `BACKEND_URL=https://<api-id>.execute-api.us-east-1.amazonaws.com` trong `frontend/.env`, rồi khởi động lại Next.js để nạp cấu hình proxy. Không thêm `/bus-stops/nearest` vào biến này, vì cấu hình rewrite đã nối đường dẫn tra cứu

1. Mở DevTools → Network, chọn một điểm trên bản đồ rồi sao chép đúng `lat` và `lon` từ yêu cầu `/api/bus-stops/nearest`
2. Gọi `GET /bus-stops/nearest?lat=...&lon=...` trực tiếp trên API Gateway. Với điểm có dữ liệu mẫu, kiểm tra cả hai phản hồi `200`, đúng 5 `features` và thứ tự ID trạm, `distance_m` khớp nhau; danh sách trên trang phải theo cùng thứ tự
3. Thử `lat=91` và xác nhận API AWS trả `400`. Nếu muốn loại FastAPI local khỏi lượt thử, dừng FastAPI trước khi bấm, không dừng Next.js

Network hiện `localhost` là bình thường vì trình duyệt gọi proxy cùng origin. Bằng chứng nằm ở cấu hình upstream của Next.js và phản hồi đối chiếu từ API Gateway với đúng tọa độ

**Thứ em đã thay đổi**
- Em cấu hình `BACKEND_URL` trỏ API Gateway của lab tích hợp thay cho FastAPI local. Em dùng đúng tọa độ từ một lượt bấm để so phản hồi của proxy với API Gateway, không lấy kết quả ở hai điểm khác nhau
- Em lưu [ảnh của chính lượt bấm](../assets/evidence/week3/05-nextjs-local-aws-api.png) sau khi đối chiếu hai phản hồi `200` và đúng thứ tự 5 trạm

### 3.4. Bán kính và polygon
- **Bán kính:** chọn tâm và nhập số mét; dùng `ST_DWithin` để lọc, tính cả trạm trên ranh giới và trả kết quả theo khoảng cách tăng dần
- **Polygon:** chọn các đỉnh, gửi GeoJSON `Polygon` theo thứ tự `[lon, lat]`; dùng `ST_Covers` để tính cả trạm trên cạnh hoặc đỉnh và từ chối đa giác tự cắt
- **Kiểm thử local:** 4 ca tích hợp Lambda/PostGIS đạt, gồm tra cứu 5 trạm theo thứ tự, mở rộng bán kính, kiểm tra ranh giới và polygon hợp lệ hoặc không hợp lệ. Kiểm thử giao diện trên Chrome local cũng đạt cả ba chế độ

#### Mẫu 5 - Tìm trạm theo bán kính và kiểm tra ranh giới
**Prompt**
> Hãy đề xuất cách bổ sung `GET /bus-stops/radius` với `lat`, `lon`, `radius_m` vào dự án PostGIS hiện có. Chỉ ra cách dùng kiểu `geography` để tính theo mét, hiển thị vòng tròn trên Leaflet và kiểm thử trạm ở ngay ranh giới. Bao gồm ca so sánh 500 m với 1.000 m, bán kính không hợp lệ và vùng không có trạm

**Câu trả lời của AI**
- Ở API, kiểm tra tọa độ trong miền hợp lệ và `radius_m` là số hữu hạn, lớn hơn 0 và không vượt mức tối đa đã định. Tạo tâm bằng `ST_SetSRID(ST_MakePoint(lon, lat), 4326)::geography` để phép đo dùng mét, không dùng số độ
- Lọc ứng viên bằng `ST_DWithin(location, center, radius_m)` và dùng `ST_Distance` để trả `distance_m` theo thứ tự tăng dần. Quy ước tính cả biên là `distance_m <= radius_m`; đừng dùng khoảng cách đã làm tròn trên giao diện để xác định trạm nằm trong hay ngoài
- Trên Leaflet, dùng `Circle` với tâm `[lat, lon]`, bán kính tính bằng mét. Thử cùng một tâm ở 500 m và 1.000 m rồi so tập ID; tạo ba điểm ngay trong, trên và ngoài ranh giới để kiểm tra sai số. Bán kính `0` phải trả `400`; vùng không có trạm trả `200` với `features: []`

**Thứ em đã thay đổi**
- Em thêm ô nhập bán kính và vòng tròn trong `frontend/components/MapView.tsx`. Route `GET /bus-stops/radius` nhận giá trị lớn hơn 0, tối đa 10.000 m
- Em dùng `ST_DWithin` lọc ứng viên rồi so `ST_Distance` với bán kính yêu cầu để tính cả trạm trên biên. Em kiểm tra 500 m và 1.000 m trên local, sau đó lưu [lượt thử bán kính 1.500 m trên AWS](../assets/evidence/week3/07-aws-map-radius.png)

#### Mẫu 6 - Tìm theo polygon và kiểm thử bản đồ trên AWS
**Prompt**
> Hãy đề xuất cách để người dùng chọn các đỉnh polygon trên Leaflet, gửi GeoJSON đến `POST /bus-stops/polygon` và tìm trạm bằng PostGIS. Nêu thứ tự tọa độ, cách đóng vòng, từ chối đa giác tự cắt và xử lý trạm trên biên. Sau đó cho một checklist ngắn để kiểm thử cả ba chế độ trên cùng URL API Gateway và chụp ảnh thấy thanh địa chỉ với kết quả

**Câu trả lời của AI**
- Khi người dùng chọn ít nhất ba đỉnh khác nhau, đổi tọa độ Leaflet từ `[lat, lon]` sang `[lon, lat]` rồi lặp lại đỉnh đầu ở cuối vòng. Gửi đối tượng GeoJSON `Polygon` trong thân `POST /bus-stops/polygon`, không gửi mảng tọa độ trần
- Ở API, kiểm tra kiểu, số đỉnh, miền tọa độ và vòng đã đóng, sau đó dùng `ST_IsValid` để loại đa giác tự cắt. Truy vấn bằng `ST_Covers(vùng, điểm_trạm)` trên hai hình học cùng hệ tọa độ nếu cần tính cả trạm trên cạnh và đỉnh; dùng tham số truy vấn thay vì ghép chuỗi GeoJSON vào SQL
- Trên cùng URL AWS, thử lần lượt **gần nhất**, **bán kính** và **polygon**. Lưu tọa độ hoặc thân `POST` thực tế từ Network, dùng đúng đầu vào đó để gọi lại API, rồi chụp thanh địa chỉ và kết quả. Thử thêm polygon tự cắt, vùng rỗng và nút xóa vùng để kiểm tra các trạng thái lỗi hoặc không có kết quả

**Thứ em đã thay đổi**
- Em thêm thao tác chọn và xóa vùng trên Leaflet. Route `POST /bus-stops/polygon` chỉ nhận một vòng ngoài có 3–100 đỉnh, yêu cầu vòng khép kín và từ chối hình tự cắt trước khi truy vấn bằng `ST_Covers`
- Em gửi lại đúng GeoJSON của lượt vẽ trên AWS, đối chiếu kết quả 30 trạm và lưu [ảnh có thanh địa chỉ AWS](../assets/evidence/week3/08-aws-map-polygon.png). Polygon tự cắt được kiểm tra riêng và trả `400`

### 3.5. Phần làm thêm - Triển khai cả bản đồ trên AWS
- Plan ban đầu bị loại vì đề xuất xóa GeoJSON mẫu và cập nhật phiên bản mật khẩu RDS. Apply theo plan đã duyệt: Thêm 10, cập nhật 2, xóa 0, không thay đổi RDS hay S3
- Mở trực tiếp [URL AWS](https://2pbbcayzak.execute-api.us-east-1.amazonaws.com/) bằng Chrome ngày 20/12/2026. Đối chiếu từng phản hồi từ giao diện với API gọi lại bằng đúng đầu vào; danh sách hiển thị khớp GeoJSON ở cả ba chế độ
- Kết quả chỉ tính trên bộ 30 trạm mẫu, không đại diện cho toàn TP.HCM

| Chế độ | Route và dữ liệu thử | HTTP | Kết quả | Ảnh có URL AWS |
|---|---|---:|---|---|
| 5 trạm gần nhất | `GET /bus-stops/nearest`, tâm `10.7760179649, 106.7020082474` | 200 | 5 trạm, khoảng cách xấp xỉ 88, 176, 202, 209 và 215 m | [Ảnh Chrome](../assets/evidence/week3/06-aws-map-nearest.png) |
| Bán kính | `GET /bus-stops/radius`, cùng tâm, bán kính 1.500 m | 200 | 30 trạm mẫu nằm trong bán kính | [Ảnh Chrome](../assets/evidence/week3/07-aws-map-radius.png) |
| Polygon | `POST /bus-stops/polygon`, vùng chữ nhật vẽ trên bản đồ | 200 | 30 trạm mẫu nằm trong vùng chọn | [Ảnh Chrome](../assets/evidence/week3/08-aws-map-polygon.png) |

- Thử thêm: vĩ độ `91`, bán kính `0` và polygon tự cắt đều trả `400`, bán kính 100 m tại `0,0` trả `200` với danh sách rỗng

### 3.6. Commit tham chiếu

| Commit | Phần việc |
|---|---|
| [`0176b26`](https://github.com/apase95/MappingOnRDS/commit/0176b2612fc29e14c3294d8c9ba82f6c2993de1c) | Trần Đức Anh - triển khai nhập dữ liệu tuần 2 |
| [`3b39531`](https://github.com/apase95/MappingOnRDS/commit/3b39531bc6d310769158e5ab476ba7b383904fd4) | Hồ Đặng Thái Duy - gộp Terraform và hoàn thiện API tra cứu tuần 2 |
| [`54989da`](https://github.com/apase95/MappingOnRDS/commit/54989da74e734cd8cca13687ffa601b6b26173a4) · [`ad70f16`](https://github.com/apase95/MappingOnRDS/commit/ad70f16401b09d5080ee8bb2944bab42ac4d004c) | Hồ Đặng Thái Duy - lập kế hoạch tuần 3 và hướng dẫn kết nối Learner Lab trên Windows |
| [`30f756f`](https://github.com/apase95/MappingOnRDS/commit/30f756fcaf316131b8d5ea10b268d3de7a80eb53) | Trần Đức Anh - triển khai bản demo AWS ban đầu |
| [`f546568`](https://github.com/apase95/MappingOnRDS/commit/f54656826b6c3360650b02c4782cacd0116b515f) | Trần Đức Anh - bổ sung kết quả và minh chứng kiểm thử RDS |
| [`07d2dc9`](https://github.com/apase95/MappingOnRDS/commit/07d2dc92fe60979363c991aa628f7d73101cda13) | Hồ Đặng Thái Duy - bổ sung tra cứu theo bán kính và polygon, hosting trên cùng API Gateway và kiểm thử tích hợp |

- Ba chế độ đã được kiểm thử trên Learner Lab. Việc chuyển script đóng gói web về `infra/scripts/` được kiểm tra local, không phải một lần triển khai AWS mới

## 4. Công việc còn lại và kế hoạch tuần 4
- Điền giờ thực tế và tổng giờ của hai thành viên; bổ sung liên kết commit của bản tích hợp khi có
- Tuần 4 chỉ kiểm tra lại URL AWS, chạy lại ba chế độ và các ca lỗi, đối soát với ảnh và báo cáo; không thêm tính năng hay tài nguyên
