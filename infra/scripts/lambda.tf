data "aws_iam_role" "lab" {
  name = "LabRole"
}

locals {
  lambda_functions = {
    bootstrap = "bootstrap.lambda_handler"
    import    = "backend.ingest.lambda_handler"
    nearest   = "backend.lookup.lambda_handler"
  }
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
  tags          = { Phase = "2" }

  depends_on = [aws_vpc_endpoint.ssm]

  vpc_config {
    subnet_ids         = [aws_subnet.private["app-a"].id, aws_subnet.private["app-b"].id]
    security_group_ids = [aws_security_group.app.id]
  }

  environment {
    variables = merge({
      DB_HOST = aws_db_instance.postgres.address
      }, each.key == "import" ? {
      BUS_STOPS_BUCKET = var.bucket_name
      BUS_STOPS_KEY    = "prepared/bus-stops-hcm-sample.geojson"
    } : {})
  }
}
