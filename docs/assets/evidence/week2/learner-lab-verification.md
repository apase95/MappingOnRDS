# Kiểm thử Learner Lab tuần 2 — us-east-1

| Hạng mục | Kết quả ghi nhận |
|---|---|
| Terraform recovery plan | Apply: 12 added, 0 changed, 0 destroyed; bucket hiện hữu được giữ lại. |
| RDS | `available`; PostgreSQL 18.3; private; Single-AZ. |
| Bootstrap | `{"postgis":"3.6.3","gist_index":true}` |
| S3 | GeoJSON mẫu, `application/geo+json`, SSE-S3 (`AES256`). |
| Lambda import | Hai lượt gọi thành công, mỗi lượt báo xử lý 30 trạm. Chưa đếm trực tiếp số hàng trên RDS sau lượt hai. |
| Lambda tra cứu và HTTP API | Kiểm thử riêng hai đường gọi: tọa độ hợp lệ trả `200` và cùng 5 trạm theo khoảng cách; `lat=91` trả `400`. |

Kết quả trong bảng lấy từ Terraform, AWS CLI và `infra/scripts/verify-nearest.sh`. Bản triển khai có thay đổi local chưa được commit.

## Ảnh AWS Console

- [RDS — PostgreSQL ở trạng thái Available](01-rds-console.png)
- [Lambda — bootstrap, import và nearest](02-lambda-console.png)

- [S3 — object GeoJSON mẫu trong `prepared/`](03-s3-console.png)

- [API Gateway — route `GET /bus-stops/nearest`](04-api-gateway-console.png)

Các ảnh không chứa thanh thông tin tài khoản.
