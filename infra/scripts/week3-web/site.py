"""Serve the static map export through API Gateway HTTP API."""

from base64 import b64encode
from mimetypes import guess_type
from pathlib import Path


root = Path(__file__).resolve().parent / "web"


def handler(event, _context):
    path = event["rawPath"]
    file = (root / (path.lstrip("/") or "index.html")).resolve()
    if not file.is_relative_to(root) or not file.is_file():
        return {"statusCode": 404, "body": "Not found"}

    media_type = guess_type(file.name)[0] or "application/octet-stream"
    cache = "public, max-age=31536000, immutable" if path.startswith("/_next/static/") else "no-cache"
    return {
        "statusCode": 200,
        "headers": {
            "content-type": media_type,
            "cache-control": cache,
            "x-content-type-options": "nosniff",
        },
        "isBase64Encoded": True,
        "body": b64encode(file.read_bytes()).decode("ascii"),
    }
