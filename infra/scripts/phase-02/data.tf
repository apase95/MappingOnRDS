data "aws_subnet" "private" {
  for_each = toset(["app-a", "app-b", "db-a", "db-b"])

  vpc_id = var.vpc_id
  tags   = { Name = each.key }
}

data "aws_security_group" "app" {
  vpc_id = var.vpc_id
  name   = "mappingonrds-lambda"
}

data "aws_security_group" "db" {
  vpc_id = var.vpc_id
  name   = "mappingonrds-db"
}

data "aws_iam_role" "lab" {
  name = "LabRole"
}
