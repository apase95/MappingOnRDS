#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
api=$(terraform -chdir="$root" output -raw api_url)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

for lat in 10.776 91; do
  expected=200
  [[ $lat != 91 ]] || expected=400
  payload=$(jq -nc --arg lat "$lat" '{queryStringParameters:{lat:$lat,lon:"106.702"}}')
  aws --region us-east-1 --no-cli-pager --output json lambda invoke \
    --function-name mappingonrds-phase2-nearest --cli-binary-format raw-in-base64-out \
    --payload "$payload" "$tmp/lambda.json" |
    jq -e '.StatusCode == 200 and .FunctionError == null' >/dev/null
  jq -e --argjson expected "$expected" '.statusCode == $expected' "$tmp/lambda.json" >/dev/null
  status=$(curl -sS --max-time 30 -o "$tmp/api.json" -w '%{http_code}' "$api/bus-stops/nearest?lat=$lat&lon=106.702")
  [[ $status == "$expected" ]]
  if [[ $expected == 200 ]]; then
    jq -e '.type == "FeatureCollection" and (.features | length == 5) and
      ([.features[].properties.distance_m] | . == sort)' "$tmp/api.json" >/dev/null
    diff <(jq -S '.body | fromjson' "$tmp/lambda.json") <(jq -S . "$tmp/api.json")
  fi
  echo "Lambda direct and HTTP API: $expected for lat=$lat"
done
