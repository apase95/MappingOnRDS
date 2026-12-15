# Terraform — Learner Lab tuần 1

> Chuyển đổi IaC từ CloudFormation sang Terraform để dễ đọc cũng như thuận tiện cho các thành viên hơn

## Kiểm tra và chạy
```sh
cd infra/scripts
aws sts get-caller-identity
cp terraform.tfvars.example terraform.tfvars
# Điền ID tài khoản Learner Lab và tên bucket vào terraform.tfvars

terraform init
terraform fmt -check
terraform validate
```


## Tiếp quản tài nguyên đã có

Root module Terraform nằm tại `infra/scripts/`. Nếu từng dùng local state trong thư mục `week-01` cũ, chuyển `terraform.tfstate`, file backup và `terraform.tfvars` hiện có vào root mới trước khi chạy `terraform init` và `terraform plan`.

Một số lưu ý:
- Nếu tài nguyên vẫn thuộc một stack CloudFormation, không xóa stack và không apply Terraform song song
- Xác nhận chuyển quyền quản lý khỏi CloudFormation mà không xóa tài nguyên trước khi apply Terraform
- Việc chuyển file trong repo không chuyển quyền quản lý trên AWS
- Với tài nguyên đã tạo thủ công hoặc đã được tách khỏi stack an toàn, dùng `terraform import '<địa chỉ>' '<ID>'`
- Bucket bật `prevent_destroy` và `force_destroy = false` để tránh xóa nhầm khi đổi công cụ quản lý
- Không commit state, plan hay `terraform.tfvars`

| Cấu hình chi tiết từng service | ID import |
|---|---|
| `aws_vpc.lab` | `vpc-…` |
| `aws_subnet.private["<key>"]` | `subnet-…` của `app-a`, `app-b`, `db-a`, `db-b` |
| `aws_route_table.private["<key>"]` | `rtb-…` của `app` hoặc `db` |
| `aws_route_table_association.private["<key>"]` | `subnet-…/rtb-…` của mỗi subnet |
| `aws_security_group.app`, `aws_security_group.db` | `sg-…` tương ứng |
| `aws_vpc_security_group_ingress_rule.postgres` | `sgr-…` của rule TCP 5432 từ SG app |
| `aws_s3_bucket.data`, `aws_s3_bucket_ownership_controls.data`, `aws_s3_bucket_public_access_block.data`, `aws_s3_bucket_server_side_encryption_configuration.data` | Tên bucket hiện có, import từng địa chỉ |
| `aws_vpc_endpoint.s3` | `vpce-…` |

## Chuẩn bị và đối chiếu minh chứng

```sh
cd infra/scripts
python3 osm_sample.py fetch /tmp/mapping-on-rds-sample
bash verify-week-01.sh VPC_ID TEN_BUCKET
```

RDS và Lambda nhập dùng các tài nguyên ở module này. [Terraform cho Phase 2](phase-02/README.md)
