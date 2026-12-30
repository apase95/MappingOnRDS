"""Add non-sensitive provenance to successful web responses. Lambda console test is private."""
import boto3
from botocore.config import Config
import time
from base64 import b64encode
from mimetypes import guess_type
from pathlib import Path

root = Path(__file__).resolve().parent / "web"
_cached = None
PARAMETER = "/MappingOnRDS/phase2/ingest/sample-key"
BUCKET = "mappingonrds-w1-5df4e67c0170"

config = Config(connect_timeout=.5, read_timeout=.8, retries={"total_max_attempts":1})
ssm = boto3.client("ssm",region_name="us-east-1",config=config)
s3 = boto3.client("s3",region_name="us-east-1",config=config)

def source(force=False):
    global _cached
    if not force and _cached and _cached[0] > time.monotonic():
        return _cached[1]
    try:
        p = ssm.get_parameter(
            Name=PARAMETER, WithDecryption=True)["Parameter"]
        if p["Type"]!="SecureString" or p["Value"]!="prepared/bus-stops-hcm-sample.geojson":
            raise ValueError("Unrecognised source")
        info = s3.head_object(
            Bucket=BUCKET,Key=p["Value"])
        if info["ContentLength"] < 1:
            raise ValueError("Empty sample")
        result = dict(status="verified", parameter_type=p["Type"], version=p["Version"],
                      s3_bytes=info["ContentLength"], s3_encryption=info.get("ServerSideEncryption","unknown"))
    except Exception as exc:
        reason=getattr(exc,'response',{}).get('Error',{}).get('Code',type(exc).__name__)
        result=dict(status="not_verified",reason=reason if reason in ("AccessDenied","AccessDeniedException","ParameterNotFound","403","404","ValueError","ConnectTimeoutError","ReadTimeoutError") else "unavailable")
    _cached=(time.monotonic()+(60 if result['status']=='verified' else 5),result)
    return result

def handler(event,_context):
    if event == {"operation":"verify-source"}:
        return source(force=True)
    path=event["rawPath"]
    file=(root/(path.lstrip("/") or "index.html")).resolve()
    if not file.is_relative_to(root) or not file.is_file():
        return {"statusCode":404,"body":"Not found"}
    media_type=guess_type(file.name)[0] or "application/octet-stream"
    cache="public, max-age=31536000, immutable" if path.startswith("/_next/static/") else "no-cache"
    headers={"content-type":media_type,"cache-control":cache,"x-content-type-options":"nosniff"}
    if path=="/":
        headers["x-mapping-source"]=source()["status"]
    return {"statusCode":200,"headers":headers,"isBase64Encoded":True,
            "body":b64encode(file.read_bytes()).decode("ascii")}
