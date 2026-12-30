"""Resolve only the application role required by this handler, without logging secrets."""
import os
from urllib.parse import quote

class SecretUnavailable(RuntimeError):
    pass

def read_password(role):
    if role not in ("mapping_lookup", "mapping_import"):
        raise SecretUnavailable("Invalid application role")
    try:
        import boto3
        from botocore.config import Config
        config = Config(connect_timeout=2, read_timeout=3, retries={"total_max_attempts": 2})
        value = boto3.client("ssm", region_name="us-east-1", config=config).get_parameter(
            Name=f"/MappingOnRDS/phase2/{role}/password", WithDecryption=True
        )["Parameter"]
        if value["Type"] != "SecureString" or not value["Value"]:
            raise ValueError
        return value["Value"]
    except Exception:
        raise SecretUnavailable("Application secret unavailable") from None

def database_url(role):
    if "AWS_LAMBDA_FUNCTION_NAME" not in os.environ and "DB_HOST" not in os.environ:
        return os.environ["DATABASE_URL"]
    password = quote(read_password(role), safe="")
    host = os.environ["DB_HOST"]
    return (f"postgresql://{role}:{password}@{host}:5432/mappingonrds"
            "?sslmode=verify-full&sslrootcert=/var/task/rds-ca.pem&connect_timeout=5")
