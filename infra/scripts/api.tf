resource "aws_apigatewayv2_api" "phase2" {
  name          = "mappingonrds-phase2"
  protocol_type = "HTTP"
  tags          = { Phase = "2" }
}

resource "aws_apigatewayv2_integration" "nearest" {
  api_id                 = aws_apigatewayv2_api.phase2.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.phase2["nearest"].invoke_arn
  integration_method     = "POST"
  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_route" "nearest" {
  api_id    = aws_apigatewayv2_api.phase2.id
  route_key = "GET /bus-stops/nearest"
  target    = "integrations/${aws_apigatewayv2_integration.nearest.id}"
}

resource "aws_apigatewayv2_route" "spatial" {
  for_each  = toset(["GET /bus-stops/radius", "POST /bus-stops/polygon"])
  api_id    = aws_apigatewayv2_api.phase2.id
  route_key = each.key
  target    = "integrations/${aws_apigatewayv2_integration.nearest.id}"
}

resource "aws_lambda_permission" "spatial_api" {
  for_each      = aws_apigatewayv2_route.spatial
  statement_id  = "AllowSpatial-${trimprefix(split(" ", each.key)[1], "/bus-stops/")}"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.phase2["nearest"].function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.phase2.execution_arn}/*/${replace(each.key, " ", "")}"
}

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.phase2.id
  name        = "$default"
  auto_deploy = true
  tags        = { Phase = "2" }

  default_route_settings {
    throttling_rate_limit  = 5
    throttling_burst_limit = 10
  }

  dynamic "route_settings" {
    for_each = aws_apigatewayv2_route.web
    content {
      route_key              = route_settings.key
      throttling_rate_limit  = 30
      throttling_burst_limit = 50
    }
  }
}

resource "aws_lambda_permission" "nearest_api" {
  statement_id  = "AllowNearestHttpApi"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.phase2["nearest"].function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.phase2.execution_arn}/*/GET/bus-stops/nearest"
}
