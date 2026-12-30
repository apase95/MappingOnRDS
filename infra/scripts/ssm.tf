# The existing endpoint and its security group have no Environment tag.
# Do not add the main provider's default tags to the imported rules.
provider "aws" {
  alias               = "ssm"
  region              = "us-east-1"
  allowed_account_ids = [var.aws_account_id]
}

locals {
  ssm_tags       = { Project = "MappingOnRDS", Owner = "MappingOnRDS-Team", Phase = "2" }
  password_paths = [for user in ["mapping_lookup", "mapping_import"] : "/MappingOnRDS/phase2/${user}/password"]
}

resource "aws_security_group" "ssm" {
  provider    = aws.ssm
  name        = "mappingonrds-ssm-endpoint"
  description = "MappingOnRDS SSM HTTPS from Lambda only"
  vpc_id      = aws_vpc.lab.id
  tags        = merge(local.ssm_tags, { Name = "mappingonrds-ssm-endpoint" })
}

resource "aws_vpc_security_group_ingress_rule" "ssm" {
  provider                     = aws.ssm
  security_group_id            = aws_security_group.ssm.id
  referenced_security_group_id = aws_security_group.app.id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
}

resource "aws_vpc_security_group_egress_rule" "ssm" {
  provider                     = aws.ssm
  security_group_id            = aws_security_group.app.id
  referenced_security_group_id = aws_security_group.ssm.id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
}

resource "aws_vpc_endpoint" "ssm" {
  provider            = aws.ssm
  vpc_id              = aws_vpc.lab.id
  service_name        = "com.amazonaws.us-east-1.ssm"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = [aws_subnet.private["app-a"].id, aws_subnet.private["app-b"].id]
  security_group_ids  = [aws_security_group.ssm.id]
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { AWS = data.aws_iam_role.lab.arn }
      Action    = "ssm:GetParameter"
      Resource  = [for path in local.password_paths : "arn:aws:ssm:us-east-1:${var.aws_account_id}:parameter${path}"]
    }]
  })
  tags = merge(local.ssm_tags, { Name = "mappingonrds-ssm" })
  lifecycle { prevent_destroy = true }
}
