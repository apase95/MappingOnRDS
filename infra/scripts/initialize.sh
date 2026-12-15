#!/usr/bin/env bash
set -euo pipefail
umask 077

: "${DB_ADMIN_PASSWORD:?Set DB_ADMIN_PASSWORD to the current RDS master password}"
: "${TF_VAR_db_import_password:?Set TF_VAR_db_import_password to the Terraform import-role password}"
: "${TF_VAR_db_lookup_password:?Set TF_VAR_db_lookup_password to the Terraform lookup-role password}"

module=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

terraform -chdir="$module" output -json database > "$tmp/database.json"
function_name=$(terraform -chdir="$module" output -raw bootstrap_function_name)

python3 - "$tmp/database.json" > "$tmp/event.json" <<'PY'
import json
import os
import sys
from pathlib import Path
from urllib.parse import quote

database = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
password = quote(os.environ["DB_ADMIN_PASSWORD"], safe="")
url = (
    f"postgresql://{database['admin']}:{password}@{database['address']}:{database['port']}/"
    f"{database['name']}?sslmode=verify-full&sslrootcert=/var/task/rds-ca.pem&connect_timeout=5"
)
print(json.dumps({
    "admin_url": url,
    "mapping_import": os.environ["TF_VAR_db_import_password"],
    "mapping_lookup": os.environ["TF_VAR_db_lookup_password"],
}))
PY

metadata=$(aws --region us-east-1 --no-cli-pager --output json lambda invoke \
  --function-name "$function_name" --payload "fileb://$tmp/event.json" "$tmp/result.json")
if ! jq -e '.StatusCode == 200 and .FunctionError == null' >/dev/null <<< "$metadata"; then
  jq -r '.errorType // "Unexpected bootstrap result"' "$tmp/result.json" >&2
  exit 1
fi
jq -ec 'select(.postgis and .gist_index == true)' "$tmp/result.json"
