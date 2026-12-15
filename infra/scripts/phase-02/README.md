# Terraform cho nửa đầu Phase 2

Module này quản lý DB subnet group, RDS PostgreSQL private và hai Lambda. Lambda bootstrap cài PostGIS, tạo bảng, chỉ mục GiST và tài khoản nhập. Lambda nhập đọc GeoJSON qua S3 Gateway Endpoint rồi cập nhật bảng theo `osm_id`. API Gateway, Lambda truy vấn và phần tích hợp bản đồ được bàn giao cho thành viên tiếp theo.

## Chuẩn bị từ gốc repo

Chạy trong CloudShell `us-east-1` với Terraform từ 1.11, Python từ 3.11 có pip, AWS CLI và jq. Kiểm tra ID tài khoản Learner Lab trước khi đặt các biến Terraform.

```bash
aws sts get-caller-identity --query Account --output text
export TF_VAR_aws_account_id=ID_TAI_KHOAN_LAB
export TF_VAR_vpc_id=ID_VPC_TUAN_1
export TF_VAR_bucket_name=TEN_BUCKET_TUAN_1
bash infra/scripts/verify-week-01.sh "$TF_VAR_vpc_id" "$TF_VAR_bucket_name"
python3 infra/scripts/phase-02/build.py
terraform -chdir=infra/scripts/phase-02 init
terraform -chdir=infra/scripts/phase-02 fmt -check
terraform -chdir=infra/scripts/phase-02 validate
```

Có thể lấy VPC ID bằng `terraform -chdir=infra/scripts output -raw vpc_id` và tên bucket bằng `terraform -chdir=infra/scripts output -json s3 | jq -er '.bucket_name'` nếu tuần 1 đã có state. Script build đóng gói các wheel đã khóa trong `uv.lock` cho AWS Lambda Python 3.12 Linux x86_64. [Tài liệu gói ZIP Lambda](https://docs.aws.amazon.com/lambda/latest/dg/python-package.html)

## Dùng lại tài nguyên trong Learner Lab

Nếu Phase 2 đã chạy bằng script cũ, dùng đúng VPC và bucket đã gắn với RDS. Nạp lại mật khẩu hiện tại từ nơi lưu riêng. Với phiên bản script cũ, CloudShell lưu tại `~/.mappingonrds-phase2/<account-id>/`.

```bash
credentials="$HOME/.mappingonrds-phase2/$TF_VAR_aws_account_id"
export DB_ADMIN_PASSWORD="$(< "$credentials/admin")"
export TF_VAR_db_import_password="$(< "$credentials/mapping_import")"

terraform -chdir=infra/scripts/phase-02 import aws_db_subnet_group.private mappingonrds-phase2
terraform -chdir=infra/scripts/phase-02 import aws_db_instance.postgres mappingonrds-phase2
terraform -chdir=infra/scripts/phase-02 import 'aws_lambda_function.phase2["import"]' mappingonrds-phase2-import
# Chạy lệnh dưới đây nếu hàm bootstrap còn tồn tại.
terraform -chdir=infra/scripts/phase-02 import 'aws_lambda_function.phase2["bootstrap"]' mappingonrds-phase2-bootstrap
```

Để Terraform tạo RDS mới, đặt `DB_ADMIN_PASSWORD` và `TF_VAR_db_import_password` từ hai mật khẩu đã lưu riêng, sau đó đặt `TF_VAR_db_admin_password="$DB_ADMIN_PASSWORD"` và `TF_VAR_db_admin_password_version=1`. Mật khẩu quản trị dùng trường write-only. State và plan của Lambda chứa cấu hình kết nối tài khoản nhập, vì vậy lưu các tệp đó trong nơi có giới hạn quyền truy cập. [Dữ liệu nhạy cảm trong Terraform](https://developer.hashicorp.com/terraform/language/manage-sensitive-data)

Xem plan trước khi apply. Với tài nguyên đã import, đối chiếu DB và subnet group trong plan với bản đang chạy.

```bash
terraform -chdir=infra/scripts/phase-02 plan
terraform -chdir=infra/scripts/phase-02 apply
bash infra/scripts/phase-02/initialize.sh
bash infra/scripts/phase-02/verify.sh "$TF_VAR_bucket_name"
```

`initialize.sh` gọi Lambda bootstrap đã được Terraform tạo để chạy migration và chuẩn bị tài khoản PostgreSQL. `verify.sh` chạy nhập hai lần và đối chiếu số trạm xử lý với GeoJSON trên S3. Chạy lại bootstrap sau khi cập nhật migration hoặc mật khẩu tài khoản nhập.
