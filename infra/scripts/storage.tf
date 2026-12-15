resource "aws_s3_bucket" "data" {
  bucket        = var.bucket_name
  force_destroy = false
  tags          = { Name = var.bucket_name }

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_ownership_controls" "data" {
  bucket = aws_s3_bucket.data.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_public_access_block" "data" {
  bucket = aws_s3_bucket.data.id

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "data" {
  bucket = aws_s3_bucket.data.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.lab.id
  service_name      = "com.amazonaws.us-east-1.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.private["app"].id]

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:ListBucket"
        Resource  = aws_s3_bucket.data.arn
        Condition = { StringLike = { "s3:prefix" = "prepared/*" } }
      },
      {
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.data.arn}/prepared/*"
      }
    ]
  })

  tags = { Name = "mappingonrds-s3-gateway" }
}

resource "aws_s3_object" "sample" {
  for_each = var.sample_objects

  bucket       = aws_s3_bucket.data.id
  key          = each.key
  source       = each.value
  source_hash  = filemd5(each.value)
  content_type = endswith(each.key, ".geojson") ? "application/geo+json" : "application/json"

  depends_on = [aws_s3_bucket_server_side_encryption_configuration.data]
}
