output "vpc_id" {
  value = aws_vpc.lab.id
}

output "private_subnet_ids" {
  value = { for name, subnet in aws_subnet.private : name => subnet.id }
}

output "route_table_ids" {
  value = { for tier, table in aws_route_table.private : tier => table.id }
}

output "security_group_ids" {
  value = {
    app = aws_security_group.app.id
    db  = aws_security_group.db.id
  }
}

output "s3" {
  value = {
    bucket_name = var.bucket_name
    endpoint_id = aws_vpc_endpoint.s3.id
  }
}

output "database" {
  value = {
    address = aws_db_instance.postgres.address
    name    = aws_db_instance.postgres.db_name
    port    = aws_db_instance.postgres.port
    admin   = aws_db_instance.postgres.username
  }
}

output "bootstrap_function_name" {
  value = try(aws_lambda_function.phase2["bootstrap"].function_name, null)
}

output "api_url" {
  value = aws_apigatewayv2_api.phase2.api_endpoint
}

output "map_url" {
  value = var.enable_web ? aws_apigatewayv2_api.phase2.api_endpoint : null
}
