variable "aws_account_id" {
  description = "ID tài khoản AWS Learner Lab; khóa để tránh apply nhầm tài khoản."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "Nhập AWS account ID gồm đúng 12 chữ số."
  }
}

variable "bucket_name" {
  description = "Tên bucket S3 riêng của lab; dùng đúng tên hiện tại nếu import."
  type        = string
}

variable "sample_objects" {
  description = "Map S3 object key → đường dẫn file local. Để trống nếu chưa muốn Terraform quản lý dữ liệu."
  type        = map(string)
  default     = {}

  validation {
    condition = alltrue([
      for key in keys(var.sample_objects) : contains([
        "raw/osm/hcm-bus-stops-sample.overpass.json",
        "prepared/bus-stops-hcm-sample.geojson",
        "prepared/bus-stops-hcm-local.geojson"
      ], key)
    ])
    error_message = "Chỉ dùng các object key mẫu raw/osm/ hoặc prepared/ được liệt kê trong README."
  }
}

variable "enable_web" {
  description = "Serve the static map through the existing HTTP API."
  type        = bool
  default     = false
}

variable "db_admin_password" {
  description = "Mật khẩu quản trị RDS khi tạo mới hoặc đổi mật khẩu."
  type        = string
  default     = null
  sensitive   = true
  ephemeral   = true
}

variable "db_admin_password_version" {
  description = "Phiên bản mật khẩu quản trị. Đặt 1 khi tạo database mới."
  type        = number
  default     = null
}

variable "db_import_password" {
  description = "Mật khẩu tài khoản mapping_import, dùng cho Lambda nhập."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.db_import_password) > 0
    error_message = "Nhập mật khẩu cho tài khoản mapping_import."
  }
}

variable "db_lookup_password" {
  description = "Mật khẩu tài khoản mapping_lookup chỉ đọc."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.db_lookup_password) > 0
    error_message = "Nhập mật khẩu cho tài khoản mapping_lookup."
  }
}
