locals {
  subnets = {
    app-a = { cidr = "10.20.10.0/24", az = "us-east-1a", tier = "app" }
    app-b = { cidr = "10.20.20.0/24", az = "us-east-1b", tier = "app" }
    db-a  = { cidr = "10.20.110.0/24", az = "us-east-1a", tier = "db" }
    db-b  = { cidr = "10.20.120.0/24", az = "us-east-1b", tier = "db" }
  }
}

resource "aws_vpc" "lab" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "mappingonrds-vpc" }
}

resource "aws_subnet" "private" {
  for_each = local.subnets

  vpc_id                  = aws_vpc.lab.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = false

  tags = { Name = each.key }
}

resource "aws_route_table" "private" {
  for_each = toset(["app", "db"])

  vpc_id = aws_vpc.lab.id
  tags   = { Name = "mappingonrds-${each.key}-rt" }
}

resource "aws_route_table_association" "private" {
  for_each = local.subnets

  subnet_id      = aws_subnet.private[each.key].id
  route_table_id = aws_route_table.private[each.value.tier].id
}
