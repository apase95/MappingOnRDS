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
