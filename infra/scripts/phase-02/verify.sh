#!/usr/bin/env bash
set -euo pipefail
umask 077

if [[ $# != 1 ]]; then
  echo 'Usage: bash infra/scripts/phase-02/verify.sh BUCKET_NAME' >&2
  exit 2
fi

bucket=$1
key=prepared/bus-stops-hcm-sample.geojson
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
aws_cli() { aws --region us-east-1 --no-cli-pager --output json "$@"; }
owner=$(aws_cli sts get-caller-identity | jq -er .Account)
aws_cli s3api get-object --bucket "$bucket" --key "$key" --expected-bucket-owner "$owner" \
  "$tmp/sample.geojson" | jq -e '.ContentType == "application/geo+json" and .ServerSideEncryption == "AES256"' >/dev/null
expected=$(jq -er '.features | length | select(. > 0)' "$tmp/sample.geojson")
echo "S3 object: $expected bus stops"

for round in 1 2; do
  aws_cli lambda invoke --function-name mappingonrds-phase2-import \
    --payload '{}' --cli-binary-format raw-in-base64-out "$tmp/import.json" |
    jq -e '.StatusCode == 200 and .FunctionError == null' >/dev/null ||
    { jq -r '.errorType // "Unexpected Lambda result"' "$tmp/import.json" >&2; exit 1; }
  jq -e --argjson expected "$expected" '.imported == $expected' "$tmp/import.json" >/dev/null
  printf 'S3 -> Lambda -> RDS, run %s: %s imported\n' "$round" "$expected"
done
