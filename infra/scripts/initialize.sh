#!/usr/bin/env bash
set -euo pipefail
umask 077

if [[ "${1:-}" != "--new-database" ]]; then
  echo "Only initialize a new database. For an existing lab use verify-ssm.py." >&2
  exit 2
fi

: "${DB_ADMIN_PASSWORD:?Set DB_ADMIN_PASSWORD to the current RDS master password}"

module=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

function_name=$(terraform -chdir="$module" output -raw bootstrap_function_name)

python3 - > "$tmp/event.json" <<'PY'
import json
import os
print(json.dumps({"admin_password": os.environ["DB_ADMIN_PASSWORD"]}))
PY

metadata=$(aws --region us-east-1 --no-cli-pager --output json lambda invoke \
  --function-name "$function_name" --payload "fileb://$tmp/event.json" "$tmp/result.json")
if ! jq -e '.StatusCode == 200 and .FunctionError == null' >/dev/null <<< "$metadata"; then
  jq -r '.errorType // "Unexpected bootstrap result"' "$tmp/result.json" >&2
  exit 1
fi
jq -ec 'select(.postgis and .gist_index == true)' "$tmp/result.json"
