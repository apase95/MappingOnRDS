## Triển khai AWS và kết thúc phiên

Chạy từ gốc bằng Bash với Python 3.11+ có pip, Terraform 1.11 đến dưới 2.0, AWS CLI v2 và jq. Chọn đúng profile lab. Dùng riêng bucket, tài khoản và state cho từng người. Bản nộp MappingOnRDS_Terraform_SSM.zip gồm bốn ZIP đã triển khai trong infra/scripts/.build. Giữ các ZIP này khi kiểm tra bản đang chạy.

### Lab hiện hữu

```bash
export AWS_PROFILE=learner-lab AWS_DEFAULT_REGION=us-east-1
aws sts get-caller-identity --query Account
terraform -chdir=infra/scripts init -lockfile=readonly
terraform -chdir=infra/scripts state list
python infra/scripts/verify-ssm.py --account 209263211732
```

Đối chiếu tài khoản với aws_account_id, bucket_name, sample_objects và enable_web trong terraform.tfvars riêng của lab. Nếu state trống hoặc thiếu tài nguyên, dừng và khôi phục đúng state trước khi lập kế hoạch. Bản nộp không chứa state hay cấu hình riêng. Chỉ dùng ssm-import.tf.example với state cũ đúng lab còn thiếu cả bốn tài nguyên SSM. Sau khi đối chiếu từng ID, sao chép thành imports.auto.tf, kiểm tra plan chỉ nhập bốn tài nguyên rồi áp dụng kế hoạch đã duyệt và bỏ tệp import tạm. Lab Đức Anh đã hoàn tất bước này.

```bash
terraform -chdir=infra/scripts fmt -check -recursive
terraform -chdir=infra/scripts validate
terraform -chdir=infra/scripts test
python verification/SSM-InPlace/test_packages.py
terraform -chdir=infra/scripts plan -detailed-exitcode -input=false
```

Mã 0 nghĩa là cấu hình khớp, 1 là lỗi, 2 là có thay đổi cần xem xét. Dừng nếu có thay thế RDS, đổi mật khẩu hoặc tạo trùng. Không chạy initialize.sh trên lab hiện tại. Khi RDS đã available, dùng thêm `python infra/scripts/verify-ssm.py --account 209263211732 --probe` để kiểm tra quyền đọc và ghi qua metadata, TLS, GiST và số hàng. Lệnh kiểm tra SHA-256 trước khi gọi hàm. Kỳ vọng 30 trạm với dữ liệu mẫu.

### Dựng gói từ mã nguồn

```bash
python infra/scripts/build.py
pnpm --dir frontend install --frozen-lockfile
python infra/scripts/build-web.py
```

Chạy trong bản sao riêng. Backend dùng uv.lock, wheel Linux cho Python 3.12 và CA của RDS. Giữ cùng phiên bản công cụ, kiểu xuống dòng và bộ CA khi so sánh mã băm. Với web, cài Node và pnpm, sửa BUCKET trong infra/scripts/site_handler.py theo bucket đích trước khi dựng cho lab khác. Bản web kiểm chứng lần này lấy từ AWS. Khi ZIP thay đổi, xem kỹ plan trước khi triển khai.

### Chỉ dành cho lab mới chưa có tài nguyên dự án

1. Kiểm tra giới hạn chi phí, LabRole, quyền VPC, Lambda, RDS, API Gateway, S3 và SSM ở us-east-1. Chuẩn bị bucket riêng, chép terraform.tfvars.example thành terraform.tfvars và điền đúng tài khoản, bucket, enable_web = true. Để Terraform tải mẫu, đặt `sample_objects = { "prepared/bus-stops-hcm-sample.geojson" = "../../data/samples/bus-stops-hcm.geojson" }` nếu khóa chưa có. Dựng cả bốn gói như trên.
2. Cài boto3 và chạy `python infra/scripts/setup-parameters.py --new-lab-account "$ACCOUNT"` sau khi đặt ACCOUNT đúng với STS. Nhập hai mật khẩu khác nhau tại lời nhắc kín. Script tạo ba SecureString dưới /MappingOnRDS/phase2/ và từ chối ghi đè. Nếu lỗi giữa chừng, kiểm tra từng tên trước khi tiếp tục.
3. Đặt db_admin_password_version = 1 cho CSDL mới. Nạp cùng mật khẩu quản trị từ kho bí mật vào TF_VAR_db_admin_password và DB_ADMIN_PASSWORD trong phiên riêng. Không bật trace. Chạy init, validate, test như trên, rồi `terraform -chdir=infra/scripts plan`. Chỉ khi mọi thay đổi đúng dự kiến mới chạy `terraform -chdir=infra/scripts apply` và duyệt lại. Đợi RDS available và endpoint sẵn sàng.
4. Chạy một lần `bash infra/scripts/initialize.sh --new-database`, rồi `unset DB_ADMIN_PASSWORD TF_VAR_db_admin_password`. Đặt BUCKET_NAME cho bucket mới. Chạy `bash infra/scripts/verify-import.sh "$BUCKET_NAME"` để nhập hai lần, sau đó `bash infra/scripts/verify-nearest.sh` và probe với đúng tài khoản. Kiểm tra bản đồ và chạy lại plan. Quy trình lab mới chưa được chạy trọn vẹn trên AWS trong đợt này.

### Bảo vệ dữ liệu và chi phí

LabRole dùng chung. Endpoint chỉ cho GetParameter tới hai ARN mật khẩu. Phân quyền PostgreSQL tách đọc và nhập. Hạn chế quyền sửa và gọi Lambda. Bảo vệ state, bản sao cũ và plan vì có thể còn bí mật. Khi luân chuyển, cập nhật đồng bộ PostgreSQL và SSM, kiểm tra probe và chuẩn bị khôi phục. Không commit các tệp riêng.

Ngưng gửi yêu cầu, kiểm tra trigger, dừng RDS, đợi stopped và ghi lịch tự bật trước khi End Lab. Kiểm tra riêng phí endpoint hai AZ, lưu trữ, log, S3 và snapshot. RDS có prevent_destroy, bucket có sẵn và tham số SSM nằm ngoài vòng đời Terraform. Chỉ dọn sau khi thống nhất dữ liệu cần giữ. Xem [nhật ký tuần 4](docs/report/week-04-report.md).
