variable "aws_account_id" {
  description = "ID tài khoản AWS Learner Lab."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "Nhập AWS account ID gồm đúng 12 chữ số."
  }
}

variable "vpc_id" {
  description = "ID VPC tuần 1."
  type        = string
}

variable "bucket_name" {
  description = "Tên bucket S3 tuần 1 chứa GeoJSON đã chuẩn bị."
  type        = string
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
