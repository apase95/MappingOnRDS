mock_provider "aws" {
  mock_data "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::123456789012:role/LabRole" }
  }
}
variables {
  aws_account_id = "123456789012"
  bucket_name    = "mappingonrds-fixture-only"
  enable_web     = true
}
run "private_lab" {
  command = plan
  assert {
    condition     = length(aws_subnet.private) == 4 && alltrue([for s in aws_subnet.private : !s.map_public_ip_on_launch])
    error_message = "Private subnet layout changed."
  }
  assert {
    condition     = !aws_db_instance.postgres.publicly_accessible && aws_db_instance.postgres.storage_encrypted && aws_db_instance.postgres.monitoring_interval == 0 && aws_db_instance.postgres.instance_class == "db.t3.micro"
    error_message = "RDS security or size changed."
  }
  assert {
    condition     = length(aws_lambda_function.phase2) == 3 && length(aws_lambda_function.web) == 1 && length(aws_apigatewayv2_route.spatial) == 2
    error_message = "Missing function or route."
  }
  assert {
    condition     = aws_vpc_security_group_ingress_rule.postgres.from_port == 5432 && aws_vpc_security_group_ingress_rule.postgres.to_port == 5432 && aws_s3_bucket_public_access_block.data.block_public_policy
    error_message = "Unexpected database port or public S3 policy."
  }
}
run "no_web" {
  command = plan
  variables { enable_web = false }
  assert {
    condition     = length(aws_lambda_function.web) == 0 && length(aws_apigatewayv2_route.web) == 0
    error_message = "Unexpected web resources."
  }
}
mock_provider "aws" {
  alias = "ssm"
}
run "ssm_runtime" {
  command = plan
  assert {
    condition     = aws_vpc_endpoint.ssm.private_dns_enabled && aws_vpc_endpoint.ssm.vpc_endpoint_type == "Interface" && aws_vpc_endpoint.ssm.service_name == "com.amazonaws.us-east-1.ssm" && aws_vpc_security_group_ingress_rule.ssm.from_port == 443 && aws_vpc_security_group_ingress_rule.ssm.to_port == 443 && aws_vpc_security_group_egress_rule.ssm.from_port == 443 && aws_vpc_security_group_egress_rule.ssm.to_port == 443
    error_message = "Private HTTPS path to SSM missing."
  }
  assert {
    condition     = jsondecode(aws_vpc_endpoint.ssm.policy).Statement[0].Action == "ssm:GetParameter" && toset(jsondecode(aws_vpc_endpoint.ssm.policy).Statement[0].Resource) == toset([for role in ["mapping_lookup", "mapping_import"] : "arn:aws:ssm:us-east-1:123456789012:parameter/MappingOnRDS/phase2/${role}/password"])
    error_message = "The endpoint must only permit the two application paths."
  }
  assert {
    condition     = toset(keys(aws_lambda_function.phase2["nearest"].environment[0].variables)) == toset(["DB_HOST"]) && toset(keys(aws_lambda_function.phase2["import"].environment[0].variables)) == toset(["DB_HOST", "BUS_STOPS_BUCKET", "BUS_STOPS_KEY"])
    error_message = "Unexpected environment key on a database Lambda."
  }
}
