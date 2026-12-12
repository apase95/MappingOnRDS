locals {
  lambda_functions = {
    bootstrap = "bootstrap.lambda_handler"
    import    = "backend.ingest.lambda_handler"
  }
  import_password_url = replace(urlencode(var.db_import_password), "+", "%20")
}

resource "aws_lambda_function" "phase2" {
  for_each = local.lambda_functions

  function_name = "mappingonrds-phase2-${each.key}"
  filename      = "${path.module}/.build/${each.key}.zip"
  code_sha256   = filebase64sha256("${path.module}/.build/${each.key}.zip")
  handler       = each.value
  role          = data.aws_iam_role.lab.arn
  runtime       = "python3.12"
  architectures = ["x86_64"]
  timeout       = 60
  memory_size   = 512

  vpc_config {
    subnet_ids         = [data.aws_subnet.private["app-a"].id, data.aws_subnet.private["app-b"].id]
    security_group_ids = [data.aws_security_group.app.id]
  }

  dynamic "environment" {
    for_each = each.key == "import" ? [1] : []
    content {
      variables = {
        DATABASE_URL     = "postgresql://mapping_import:${local.import_password_url}@${aws_db_instance.postgres.address}:${local.database_port}/${local.database_name}?sslmode=verify-full&sslrootcert=/var/task/rds-ca.pem&connect_timeout=5"
        BUS_STOPS_BUCKET = var.bucket_name
        BUS_STOPS_KEY    = "prepared/bus-stops-hcm-sample.geojson"
      }
    }
  }
}
