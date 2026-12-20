terraform {
  required_version = ">= 1.11, < 2.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

variable "aws_account_id" {
  type        = string
  description = "Learner Lab account ID allowed to host this frontend."
}

variable "backend_api_id" {
  type        = string
  description = "Existing MappingOnRDS HTTP API ID in the same Learner Lab."
}

provider "aws" {
  region              = "us-east-1"
  allowed_account_ids = [var.aws_account_id]

  default_tags {
    tags = { Project = "MappingOnRDS", Environment = "lab", Phase = "2" }
  }
}

data "aws_iam_role" "lab" {
  name = "LabRole"
}

data "aws_apigatewayv2_api" "backend" {
  api_id = var.backend_api_id
}

locals {
  site_name = "mappingonrds-week3-web"
  package   = "${path.module}/.build/map.zip"
}

resource "aws_lambda_function" "site" {
  function_name    = local.site_name
  role             = data.aws_iam_role.lab.arn
  runtime          = "python3.12"
  handler          = "site_handler.handler"
  timeout          = 5
  filename         = local.package
  source_code_hash = filebase64sha256(local.package)
}

resource "aws_apigatewayv2_api" "site" {
  name          = local.site_name
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_integration" "site" {
  api_id                 = aws_apigatewayv2_api.site.id
  integration_type       = "AWS_PROXY"
  integration_method     = "POST"
  integration_uri        = aws_lambda_function.site.invoke_arn
  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_integration" "backend" {
  api_id                 = aws_apigatewayv2_api.site.id
  integration_type       = "HTTP_PROXY"
  integration_method     = "GET"
  integration_uri        = "${data.aws_apigatewayv2_api.backend.api_endpoint}/bus-stops/nearest"
  payload_format_version = "1.0"
  timeout_milliseconds   = 15000

  lifecycle {
    precondition {
      condition     = data.aws_apigatewayv2_api.backend.name == "mappingonrds-phase2"
      error_message = "The backend must be the existing MappingOnRDS Phase 2 HTTP API."
    }
  }
}

resource "aws_apigatewayv2_route" "site" {
  for_each  = toset(["GET /", "GET /{proxy+}"])
  api_id    = aws_apigatewayv2_api.site.id
  route_key = each.key
  target    = "integrations/${aws_apigatewayv2_integration.site.id}"
}

resource "aws_apigatewayv2_route" "nearest" {
  api_id    = aws_apigatewayv2_api.site.id
  route_key = "GET /api/bus-stops/nearest"
  target    = "integrations/${aws_apigatewayv2_integration.backend.id}"
}

resource "aws_apigatewayv2_stage" "site" {
  api_id      = aws_apigatewayv2_api.site.id
  name        = "$default"
  auto_deploy = true

  default_route_settings {
    throttling_rate_limit  = 30
    throttling_burst_limit = 50
  }

  route_settings {
    route_key              = aws_apigatewayv2_route.nearest.route_key
    throttling_rate_limit  = 5
    throttling_burst_limit = 10
  }
}

resource "aws_lambda_permission" "site" {
  statement_id  = "AllowMapHttpApi"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.site.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.site.execution_arn}/*/GET/*"
}

output "map_url" {
  description = "Public HTTPS URL of the map hosted in the Learner Lab."
  value       = aws_apigatewayv2_api.site.api_endpoint
}
