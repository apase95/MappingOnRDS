output "database" {
  value = {
    address = aws_db_instance.postgres.address
    name    = aws_db_instance.postgres.db_name
    port    = aws_db_instance.postgres.port
    admin   = aws_db_instance.postgres.username
  }
}

output "bootstrap_function_name" {
  value = aws_lambda_function.phase2["bootstrap"].function_name
}
