resource "aws_security_group" "app" {
  name   = "mappingonrds-lambda"
  vpc_id = aws_vpc.lab.id
  tags   = { Name = "mappingonrds-lambda" }

  lifecycle {
    ignore_changes = [description]
  }
}

resource "aws_security_group" "db" {
  name   = "mappingonrds-db"
  vpc_id = aws_vpc.lab.id
  tags   = { Name = "mappingonrds-db" }

  lifecycle {
    ignore_changes = [description]
  }
}

resource "aws_vpc_security_group_ingress_rule" "postgres" {
  security_group_id            = aws_security_group.db.id
  referenced_security_group_id = aws_security_group.app.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

resource "aws_vpc_security_group_egress_rule" "postgres" {
  security_group_id            = aws_security_group.app.id
  referenced_security_group_id = aws_security_group.db.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

resource "aws_vpc_security_group_egress_rule" "s3" {
  security_group_id = aws_security_group.app.id
  prefix_list_id    = aws_vpc_endpoint.s3.prefix_list_id
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}
