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

## Kết nối Learner Lab từ Windows PowerShell

Mỗi thành viên dùng **tài khoản Learner Lab, AWS profile, bucket và Terraform state riêng**. Dùng chung mã nguồn từ `dev`, không sao chép `.tfvars`, state hoặc credential của người khác. Nếu lab của bạn đã có RDS và dữ liệu, ưu tiên dùng lại tài nguyên đó để kiểm thử tuần 3.

### 1. Lấy credential tạm của lab

- Đăng nhập AWS Academy, vào **Learner Lab → Start Lab** và chờ đèn AWS chuyển xanh
- Chọn **AWS Details → AWS CLI → Show** và lấy đủ `aws_access_key_id`, `aws_secret_access_key`, `aws_session_token`
- Mở file credential trên Windows bằng PowerShell, giữ nguyên các profile khác đang có

```powershell
New-Item -ItemType Directory -Force "$HOME\.aws" | Out-Null
notepad "$HOME\.aws\credentials"
```

Thêm hoặc cập nhật đúng một khối sau trong file `credentials`, không lưu thành `credentials.txt`. Nếu AWS Academy hiển thị `[default]`, chỉ chép ba dòng dữ liệu bên dưới vào `[learner-lab]`.

```ini
[learner-lab]
aws_access_key_id = YOUR_TEMP_ACCESS_KEY
aws_secret_access_key = YOUR_TEMP_SECRET_KEY
aws_session_token = YOUR_TEMP_SESSION_TOKEN
```

Không dán ba giá trị này vào `.tfvars`, terminal, chat hay Git. Khi gặp `ExpiredToken`, lấy lại cả ba giá trị từ phiên Learner Lab hiện tại.

### 2. Xác minh tài khoản và điền `terraform.tfvars`

Từ thư mục gốc repo, chạy trong PowerShell. Nếu đang có các biến `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` hoặc `AWS_SESSION_TOKEN` từ môi trường khác, mở terminal sạch để chúng không ghi đè profile.

```powershell
$env:AWS_PROFILE = 'learner-lab'
$env:AWS_REGION = 'us-east-1'
aws sts get-caller-identity --query Account --output text
if (-not (Test-Path 'infra/scripts/terraform.tfvars')) {
    Copy-Item 'infra/scripts/terraform.tfvars.example' 'infra/scripts/terraform.tfvars'
}
notepad 'infra/scripts/terraform.tfvars'
```

Điền ID 12 chữ số từ STS và tên bucket private **đã tồn tại trong chính lab của bạn**, tại `us-east-1`. Nếu chưa có bucket, chỉ tạo sau khi xác nhận đúng tài khoản và cần triển khai mới. Bucket phải có tên duy nhất toàn cầu.

```hcl
aws_account_id = "123456789012"
bucket_name    = "mappingonrds-lab-your-unique-bucket"
sample_objects = {}
```

Giữ `sample_objects = {}` nếu muốn giữ nguyên dữ liệu S3 hiện có. `aws_account_id` là ID tài khoản, không phải access key; provider dùng ID này để chặn chạy nhầm tài khoản.

### 3. Chuẩn bị Terraform và kiểm tra plan

Các lệnh sau cần AWS CLI v2, Terraform 1.11+ và Python 3.11+ có pip. Nạp mật khẩu DB riêng từ nơi lưu bí mật, không dùng AWS secret key làm mật khẩu DB. PowerShell sẽ không hiện mật khẩu khi nhập.

```powershell
$env:TF_VAR_db_import_password = [System.Net.NetworkCredential]::new('', (Read-Host 'Mat khau mapping_import' -AsSecureString)).Password
$env:TF_VAR_db_lookup_password = [System.Net.NetworkCredential]::new('', (Read-Host 'Mat khau mapping_lookup' -AsSecureString)).Password
py -3 infra/scripts/build.py
terraform '-chdir=infra/scripts' init
terraform '-chdir=infra/scripts' fmt -check
terraform '-chdir=infra/scripts' validate
terraform '-chdir=infra/scripts' state list
```

- Nếu đã có tài nguyên nhưng state chưa chứa chúng, **dừng và tiếp quản theo mục bên dưới**; không plan/apply như lab mới
- Khi tạo RDS mới hoặc đổi mật khẩu quản trị, nhập riêng `TF_VAR_db_admin_password` và đặt `TF_VAR_db_admin_password_version` phù hợp (`1` khi tạo mới); với RDS đã có thì không đặt để đổi mật khẩu ngoài ý muốn
- Khi đã đối chiếu state, xem plan bằng `terraform '-chdir=infra/scripts' plan -input=false`; dừng nếu plan tạo trùng, thay thế hoặc xóa tài nguyên ngoài dự kiến
- Các script `.sh` bên dưới cần Bash và `jq` như Git Bash hoặc WSL; nếu chuyển shell, xác minh lại profile và biến môi trường ở shell đó trước khi chạy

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

## Tuần 3 — Bản đồ và tra cứu vùng qua cùng API Gateway

- API giữ `GET /bus-stops/nearest` và thêm `GET /bus-stops/radius` (`radius_m` lớn hơn 0, tối đa 10.000 m) cùng `POST /bus-stops/polygon` (GeoJSON Polygon một vòng ngoài, 3–100 đỉnh, thứ tự `[lon, lat]`)
- Bán kính bao gồm trạm ngay trên ranh giới; đa giác dùng `ST_Covers` để bao gồm cả cạnh và đỉnh
- Bật `enable_web` để API Gateway hiện có phục vụ cả trang tĩnh và các route tra cứu. Không cần Next.js chạy local khi mở `map_url` sau triển khai
- `infra/scripts/build-web.py` đóng gói bản đồ thành `infra/scripts/.build/map.zip`; Terraform và handler hosting cũng nằm trong `infra/scripts/`. Stack hosting độc lập cũ của PR #13 không được tự động chuyển state hay xóa tài nguyên

Sau khi chạy `pnpm install --frozen-lockfile` trong `frontend/`, quay về thư mục gốc repo:

```sh
python3 infra/scripts/build.py
python3 infra/scripts/build-web.py
terraform -chdir=infra/scripts fmt -check
terraform -chdir=infra/scripts validate
terraform -chdir=infra/scripts plan -var=enable_web=true -out=week3.tfplan
```

- Trước khi lập plan, giữ nguyên giá trị `sample_objects` cho các tệp S3 đang được Terraform quản lý và đúng đường dẫn nguồn trên máy đó
- Nếu state RDS đã có `password_wo_version` mà thiếu trong `.tfvars`, đọc lại giá trị phiên bản đã dùng và cung cấp mật khẩu quản trị **hiện tại** qua `TF_VAR_db_admin_password` khi Terraform yêu cầu cặp biến; không tăng phiên bản hoặc thay mật khẩu chỉ để triển khai web
- Dừng nếu plan muốn xóa đối tượng S3, cập nhật RDS hay thay thế tài nguyên ngoài phạm vi. Chỉ dự kiến route, quyền gọi, stage, Lambda tra cứu và hosting thay đổi; duyệt plan trước khi apply
- Sau khi apply được duyệt, mở URL từ `terraform -chdir=infra/scripts output -raw map_url`, thử cả ba chế độ và ghi kết quả vào báo cáo
