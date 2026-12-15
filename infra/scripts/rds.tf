locals {
  database_identifier = "mappingonrds-phase2"
  database_name       = "mappingonrds"
  database_port       = 5432
}

resource "aws_db_subnet_group" "private" {
  name        = local.database_identifier
  description = "MappingOnRDS private database subnets"
  subnet_ids  = [aws_subnet.private["db-a"].id, aws_subnet.private["db-b"].id]
  tags        = { Phase = "2" }
}

resource "aws_db_instance" "postgres" {
  identifier             = local.database_identifier
  db_name                = local.database_name
  engine                 = "postgres"
  instance_class         = "db.t3.micro"
  allocated_storage      = 20
  storage_type           = "gp2"
  storage_encrypted      = true
  username               = "mapping_admin"
  password_wo            = var.db_admin_password
  password_wo_version    = var.db_admin_password_version
  port                   = local.database_port
  db_subnet_group_name   = aws_db_subnet_group.private.name
  vpc_security_group_ids = [aws_security_group.db.id]
  tags                   = { Phase = "2" }
  publicly_accessible    = false
  multi_az               = false

  backup_retention_period      = 1
  monitoring_interval          = 0
  performance_insights_enabled = false
  final_snapshot_identifier    = "${local.database_identifier}-final"

  lifecycle {
    prevent_destroy = true
  }
}
