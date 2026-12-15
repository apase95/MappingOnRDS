# Triển khai và kiểm thử trên Learner Lab


## Những thứ cần có:
- Cần Terraform 1.11+, Python 3.11+ có pip, AWS CLI v2 và `jq`
- Dùng credential tạm của đúng tài khoản Learner Lab tại `us-east-1`

## Chuẩn bị

- Tạo bucket S3 private tại `us-east-1` nếu chưa có, sau đó điền ID tài khoản và tên bucket vào `terraform.tfvars`
- Terraform dùng bucket có sẵn vì Learner Lab chặn quyền đọc Object Lock; `aws_s3_bucket.data` sẽ rời state mà không xóa bucket
- Mỗi tài khoản dùng state và biến riêng, không commit (credential, state, plan hay `.tfvars`)

```sh
aws sts get-caller-identity
cp -n infra/scripts/terraform.tfvars.example infra/scripts/terraform.tfvars
python3 infra/scripts/build.py
terraform -chdir=infra/scripts init
terraform -chdir=infra/scripts fmt -check
terraform -chdir=infra/scripts validate
```

#### Lưu ý:
- `TF_VAR_db_import_password` và `TF_VAR_db_lookup_password` từ nơi lưu bí mật
- Dùng `DB_ADMIN_PASSWORD` cho bước bootstrap
- Đặt `TF_VAR_db_admin_password` và `TF_VAR_db_admin_password_version` tương ứng khi tạo DB mới hoặc đổi mật khẩu
- Plan/state chứa cấu hình kết nối Lambda nên chỉ lưu ở nơi được bảo vệ

## Tài nguyên đã có

- Không để CloudFormation và Terraform cùng quản lý một tài nguyên
- Nếu trước đây có nhiều state, sao lưu từng state, không chép đè state tuần 1
- Import các tài nguyên còn thiếu vào root chung bằng `terraform import '<địa chỉ>' '<ID>'`

| Tài nguyên | Địa chỉ và ID |
|---|---|
| VPC, subnet | `aws_vpc.lab` với `vpc-…`, `aws_subnet.private["<key>"]` với `subnet-…` cho `app-a`, `app-b`, `db-a`, `db-b` |
| Định tuyến | `aws_route_table.private["<tier>"]` với `rtb-…` và `aws_route_table_association.private["<key>"]` với `subnet-…/rtb-…` |
| Security groups | `aws_security_group.app` và `.db` với `sg-…` |
| S3 | `aws_s3_bucket_ownership_controls.data`, `aws_s3_bucket_public_access_block.data`, `aws_s3_bucket_server_side_encryption_configuration.data` với tên bucket, `aws_vpc_endpoint.s3` với `vpce-…` |
| RDS | `aws_db_subnet_group.private` và `aws_db_instance.postgres`|
| Lambda | `aws_lambda_function.phase2["<key>"]` với 3 functions `bootstrap`, `import`, `nearest` |

#### Lưu ý: Nếu HTTP API đã có từ bản trước
- Kiểm kê API, route, stage, integration và quyền gọi Lambda trước khi apply
- Dừng nếu plan định tạo trùng, thay thế hoặc xóa tài nguyên ngoài dự kiến

## Kiểm thử sau triển khai

- Chỉ apply sau khi duyệt plan thật
- Nếu thiếu GeoJSON trên S3, dùng `osm_sample.py fetch` để tạo mẫu
- Chọn `osm_sample.py upload` hoặc `sample_objects` trong Terraform, không dùng cả hai cho cùng key
- Lambda import đọc `prepared/bus-stops-hcm-sample.geojson`; nếu dùng mẫu local trong repo, cấu hình đúng key này

```sh
terraform -chdir=infra/scripts plan -out=lab.tfplan
terraform -chdir=infra/scripts apply lab.tfplan
bash infra/scripts/verify-week-01.sh VPC_ID TEN_BUCKET
bash infra/scripts/initialize.sh
bash infra/scripts/verify-import.sh TEN_BUCKET
bash infra/scripts/verify-nearest.sh
```

- `initialize.sh` kiểm tra PostGIS và GiST sau bootstrap
- `verify-import.sh` gọi import hai lần và so số trạm với mẫu S3
- `verify-nearest.sh` gọi riêng Lambda và HTTP API, đối chiếu 5 trạm theo khoảng cách cùng phản hồi `400` khi tọa độ sai
- Để thử bản đồ, đặt `BACKEND_URL` theo `terraform -chdir=infra/scripts output -raw api_url` rồi khởi động lại Next.js
