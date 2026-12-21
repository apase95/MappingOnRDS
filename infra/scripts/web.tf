resource "aws_lambda_function" "web" {
  count = var.enable_web ? 1 : 0

  function_name = "mappingonrds-phase2-web"
  role          = data.aws_iam_role.lab.arn
  runtime       = "python3.12"
  handler       = "site_handler.handler"
  timeout       = 5
  filename      = "${path.module}/.build/map.zip"
  code_sha256   = try(filebase64sha256("${path.module}/.build/map.zip"), null)

  lifecycle {
    precondition {
      condition     = fileexists("${path.module}/.build/map.zip")
      error_message = "Run python3 infra/scripts/build-web.py before enabling web hosting."
    }
  }
}

resource "aws_apigatewayv2_integration" "web" {
  count = var.enable_web ? 1 : 0

  api_id                 = aws_apigatewayv2_api.phase2.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.web[0].invoke_arn
  integration_method     = "POST"
  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_route" "web" {
  for_each = var.enable_web ? toset(["GET /", "GET /_next/{proxy+}"]) : toset([])

  api_id    = aws_apigatewayv2_api.phase2.id
  route_key = each.key
  target    = "integrations/${aws_apigatewayv2_integration.web[0].id}"
}

resource "aws_lambda_permission" "web" {
  for_each = aws_apigatewayv2_route.web

  statement_id  = each.key == "GET /" ? "AllowMapPage" : "AllowMapAssets"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.web[0].function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.phase2.execution_arn}/*/GET/${each.key == "GET /" ? "" : "_next/*"}"
}
