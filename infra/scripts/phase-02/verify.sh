#!/usr/bin/env bash
set -euo pipefail
umask 077

if [[ $# != 2 || $2 != https://*.execute-api.us-east-1.amazonaws.com ]]; then
  echo 'Usage: bash infra/scripts/phase-02/verify.sh BUCKET_NAME API_ENDPOINT' >&2
  exit 2
fi

bucket=$1
endpoint=$2
key=prepared/bus-stops-hcm-sample.geojson
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
aws_cli() { aws --region us-east-1 --no-cli-pager --output json "$@"; }
owner=$(aws_cli sts get-caller-identity | jq -er .Account)
aws_cli s3api get-object --bucket "$bucket" --key "$key" --expected-bucket-owner "$owner" \
  "$tmp/sample.geojson" | jq -e '.ContentType == "application/geo+json" and .ServerSideEncryption == "AES256"' >/dev/null
expected=$(jq -er '.features | length | select(. >= 5)' "$tmp/sample.geojson")
echo "S3 object: $expected bus stops"

for round in 1 2; do
  aws_cli lambda invoke --function-name mappingonrds-phase2-import \
    --payload '{}' --cli-binary-format raw-in-base64-out "$tmp/import.json" |
    jq -e '.StatusCode == 200 and .FunctionError == null' >/dev/null ||
    { jq -r '.errorType // "Unexpected Lambda result"' "$tmp/import.json" >&2; exit 1; }
  jq -e --argjson expected "$expected" '.imported == $expected' "$tmp/import.json" >/dev/null
  printf 'S3 -> Lambda -> RDS, run %s: %s imported\n' "$round" "$expected"
done

lat=10.7769
lon=106.7009
url="$endpoint/bus-stops/nearest"
curl --fail --silent --show-error --max-time 15 --retry 5 --retry-all-errors \
  -D "$tmp/headers" "$url?lat=$lat&lon=$lon" -o "$tmp/api.geojson"
grep -qi '^content-type: application/geo+json' "$tmp/headers"
python3 - "$tmp/sample.geojson" "$tmp/api.geojson" "$lat" "$lon" <<'PY'
import json
import math
from pathlib import Path
import sys

source, result = (json.loads(Path(path).read_text(encoding="utf-8")) for path in sys.argv[1:3])
lat, lon = map(math.radians, map(float, sys.argv[3:5]))

def distance(feature):
    x, y = map(math.radians, feature["geometry"]["coordinates"])
    return math.sin((y - lat) / 2) ** 2 + math.cos(lat) * math.cos(y) * math.sin((x - lon) / 2) ** 2

expected = sorted(source["features"], key=distance)[:5]
actual = result["features"]
if (
    result["type"] != "FeatureCollection" or len(actual) != 5
    or [feature["id"] for feature in actual] != [feature["properties"]["osm_id"] for feature in expected]
):
    raise SystemExit("API returned unexpected bus-stop IDs or order")
distances = [feature["properties"]["distance_m"] for feature in actual]
if not all(math.isfinite(value) and value >= 0 for value in distances) or distances != sorted(distances):
    raise SystemExit("API returned invalid or unordered distances")
print("HTTP 200: 5 correct stops; distance_m =", [round(value, 1) for value in distances])
PY
status=$(curl --silent --show-error --max-time 15 -o "$tmp/invalid.json" -w '%{http_code}' "$url?lat=91&lon=$lon")
[[ $status == 400 ]]
jq -e '.detail | length > 0' "$tmp/invalid.json" >/dev/null
echo 'HTTP 400: out-of-range coordinates rejected'
