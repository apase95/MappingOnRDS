#!/usr/bin/env bash
set -euo pipefail
umask 077

if [[ $# != 2 || $1 != vpc-* ]]; then
  echo 'Usage: bash infra/scripts/phase-02/deploy.sh VPC_ID BUCKET_NAME' >&2
  exit 2
fi

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)
vpc=$1
bucket=$2
region=us-east-1
key=prepared/bus-stops-hcm-sample.geojson
db=mappingonrds-phase2
database=mappingonrds
app_api=mappingonrds-phase2
import_fn=mappingonrds-phase2-import
lookup_fn=mappingonrds-phase2-nearest
bootstrap_fn=mappingonrds-phase2-bootstrap
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
aws_cli() { aws --region "$region" --no-cli-pager --output json "$@"; }

bash "$repo/infra/scripts/week-01/verify.sh" "$vpc" "$bucket"
account=$(aws_cli sts get-caller-identity | jq -er .Account)
role="arn:aws:iam::$account:role/LabRole"
state_dir="$HOME/.mappingonrds-phase2/$account"
mkdir -p "$state_dir"
chmod 700 "$state_dir"

subnets=$(aws_cli ec2 describe-subnets --filters "Name=vpc-id,Values=$vpc")
subnet() {
  jq -er --arg name "$1" '.Subnets[] | select(any(.Tags[]?; .Key == "Name" and .Value == $name)) | .SubnetId' <<< "$subnets"
}
groups=$(aws_cli ec2 describe-security-groups --filters "Name=vpc-id,Values=$vpc")
group() {
  jq -er --arg name "$1" '.SecurityGroups[] | select(.GroupName == $name) | .GroupId' <<< "$groups"
}
app_a=$(subnet app-a)
app_b=$(subnet app-b)
db_a=$(subnet db-a)
db_b=$(subnet db-b)
app_sg=$(group mappingonrds-lambda)
db_sg=$(group mappingonrds-db)

existing_db=$(aws_cli rds describe-db-instances --filters "Name=db-instance-id,Values=$db")
if jq -e '.DBInstances | length == 0' >/dev/null <<< "$existing_db"; then
  if ! aws_cli rds describe-db-subnet-groups | jq -e --arg name "$db" 'any(.DBSubnetGroups[]; .DBSubnetGroupName == $name)' >/dev/null; then
    aws_cli rds create-db-subnet-group --db-subnet-group-name "$db" \
      --db-subnet-group-description 'MappingOnRDS private database subnets' \
      --subnet-ids "$db_a" "$db_b" --tags Key=Project,Value=MappingOnRDS >/dev/null
  fi
  if [[ ! -s $state_dir/admin ]]; then openssl rand -hex 24 > "$state_dir/admin"; fi
  jq -n --arg db "$db" --arg database "$database" --arg sg "$db_sg" --rawfile pwd "$state_dir/admin" '{
    DBInstanceIdentifier: $db, DBInstanceClass: "db.t3.micro", Engine: "postgres",
    DBName: $database, MasterUsername: "mapping_admin", MasterUserPassword: ($pwd | rtrimstr("\n")),
    DBSubnetGroupName: $db, VpcSecurityGroupIds: [$sg], AllocatedStorage: 20,
    StorageType: "gp2", StorageEncrypted: true, PubliclyAccessible: false, MultiAZ: false,
    BackupRetentionPeriod: 1, MonitoringInterval: 0, EnablePerformanceInsights: false,
    Tags: [{Key: "Project", Value: "MappingOnRDS"}, {Key: "Phase", Value: "2"}]
  }' > "$tmp/rds.json"
  aws_cli rds create-db-instance --cli-input-json "file://$tmp/rds.json" >/dev/null
  echo "RDS $db is being created"
else
  jq -e --arg vpc "$vpc" --arg sg "$db_sg" --arg a "$db_a" --arg b "$db_b" --arg database "$database" '
    .DBInstances[0] | .DBSubnetGroup.VpcId == $vpc and
      ([.DBSubnetGroup.Subnets[].SubnetIdentifier] | sort) == ([$a, $b] | sort) and
      [.VpcSecurityGroups[].VpcSecurityGroupId] == [$sg] and
      .Engine == "postgres" and .MasterUsername == "mapping_admin" and .DBName == $database and
      .PubliclyAccessible == false and .StorageEncrypted == true
  ' >/dev/null <<< "$existing_db"
  if [[ ! -s $state_dir/admin ]]; then
    echo "RDS already exists but the password file $state_dir/admin is missing" >&2
    exit 1
  fi
  if jq -e '.DBInstances[0].DBInstanceStatus == "stopped"' >/dev/null <<< "$existing_db"; then
    aws_cli rds start-db-instance --db-instance-identifier "$db" >/dev/null
  fi
fi

mkdir "$tmp/package"
python3 - "$repo/pyproject.toml" > "$tmp/requirements.txt" <<'PY'
import ast
from pathlib import Path
import sys

for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith("dependencies = "):
        print(*ast.literal_eval(line.split("=", 1)[1].strip()), sep="\n")
        break
else:
    raise SystemExit("No Python dependencies found")
PY
python3 -m pip install --disable-pip-version-check --no-compile --only-binary=:all: \
  --python-version 3.12 --platform manylinux2014_x86_64 --implementation cp --abi cp312 \
  --target "$tmp/package" -r "$tmp/requirements.txt" > "$tmp/pip.log" ||
  { tail -20 "$tmp/pip.log" >&2; exit 1; }
mkdir "$tmp/package/backend"
cp "$repo/backend/"{main,ingest}.py "$tmp/package/backend/"
cp "$repo/infra/scripts/phase-02/bootstrap.py" "$tmp/package/"
cp "$repo/data/migrations/001_bus_stops.sql" "$tmp/package/"
curl --fail --silent --show-error --retry 2 \
  "https://truststore.pki.rds.amazonaws.com/$region/$region-bundle.pem" -o "$tmp/package/rds-ca.pem"
(cd "$tmp/package" && zip -q -r "$tmp/function.zip" . &&
  zip -q -r "$tmp/bootstrap.zip" . -x 'backend/*' &&
  zip -q -d "$tmp/function.zip" bootstrap.py 001_bus_stops.sql)

for user in mapping_import mapping_lookup; do
  if [[ ! -s $state_dir/$user ]]; then openssl rand -hex 24 > "$state_dir/$user"; fi
done

if [[ $(aws_cli rds describe-db-instances --db-instance-identifier "$db" | jq -er '.DBInstances[0].DBInstanceStatus') != available ]]; then
  echo "Waiting for RDS $db"
  aws_cli rds wait db-instance-available --db-instance-identifier "$db"
fi
host=$(aws_cli rds describe-db-instances --db-instance-identifier "$db" | jq -er '.DBInstances[0].Endpoint.Address')
python3 - "$state_dir" "$tmp" "$host" "$database" "$bucket" "$key" <<'PY'
import json
from pathlib import Path
import sys

state, target = map(Path, sys.argv[1:3])
host, database, bucket, key = sys.argv[3:]

def password(name):
    return (state / name).read_text().strip()

def url(user, pwd):
    return f"postgresql://{user}:{pwd}@{host}:5432/{database}?sslmode=verify-full&sslrootcert=/var/task/rds-ca.pem&connect_timeout=5"

def write(name, value):
    (target / name).write_text(json.dumps(value))

write("bootstrap-event.json", {
    "admin_url": url("mapping_admin", password("admin")),
    "mapping_import": password("mapping_import"),
    "mapping_lookup": password("mapping_lookup"),
})
write("import-env.json", {"Variables": {
    "DATABASE_URL": url("mapping_import", password("mapping_import")),
    "BUS_STOPS_BUCKET": bucket, "BUS_STOPS_KEY": key,
}})
write("lookup-env.json", {"Variables": {"DATABASE_URL": url("mapping_lookup", password("mapping_lookup"))}})
write("empty-env.json", {"Variables": {}})
PY

deploy_function() {
  local name=$1 handler=$2 env_file=$3 archive=$4
  local vpc_config="SubnetIds=$app_a,$app_b,SecurityGroupIds=$app_sg"
  if aws_cli lambda list-functions | jq -e --arg name "$name" 'any(.Functions[]; .FunctionName == $name)' >/dev/null; then
    aws_cli lambda update-function-code --function-name "$name" --zip-file "fileb://$archive" >/dev/null
    aws_cli lambda wait function-updated-v2 --function-name "$name"
    aws_cli lambda update-function-configuration --function-name "$name" --runtime python3.12 \
      --handler "$handler" --role "$role" --vpc-config "$vpc_config" \
      --timeout 60 --memory-size 512 --environment "file://$env_file" >/dev/null
    aws_cli lambda wait function-updated-v2 --function-name "$name"
  else
    aws_cli lambda create-function --function-name "$name" --runtime python3.12 \
      --handler "$handler" --role "$role" --vpc-config "$vpc_config" \
      --architectures x86_64 --timeout 60 --memory-size 512 --environment "file://$env_file" \
      --zip-file "fileb://$archive" --tags 'Project=MappingOnRDS,Phase=2' >/dev/null
    aws_cli lambda wait function-active-v2 --function-name "$name"
  fi
}

invoke() {
  local fn=$1 payload=$2 result=$3 metadata
  metadata=$(aws_cli lambda invoke --function-name "$fn" \
    --payload "fileb://$payload" "$result")
  if ! jq -e '.StatusCode == 200 and (.FunctionError == null)' >/dev/null <<< "$metadata"; then
    printf '%s: %s\n' "$fn" "$(jq -r '.errorType // "unexpected invoke result"' "$result")" >&2
    return 1
  fi
}

deploy_function "$bootstrap_fn" bootstrap.lambda_handler "$tmp/empty-env.json" "$tmp/bootstrap.zip"
invoke "$bootstrap_fn" "$tmp/bootstrap-event.json" "$tmp/bootstrap-result.json"
jq -ec 'select(.postgis and .gist_index == true)' "$tmp/bootstrap-result.json"
aws_cli lambda delete-function --function-name "$bootstrap_fn"
deploy_function "$import_fn" backend.ingest.lambda_handler "$tmp/import-env.json" "$tmp/function.zip"
deploy_function "$lookup_fn" backend.main.lambda_handler "$tmp/lookup-env.json" "$tmp/function.zip"

api=$(aws_cli apigatewayv2 get-apis | jq -r --arg name "$app_api" '.Items[] | select(.Name == $name and .ProtocolType == "HTTP") | .ApiId')
if [[ -z $api ]]; then
  api=$(aws_cli apigatewayv2 create-api --name "$app_api" --protocol-type HTTP | jq -er .ApiId)
fi
lambda_arn="arn:aws:lambda:$region:$account:function:$lookup_fn"
permission="phase2-$api"
if ! aws_cli lambda get-policy --function-name "$lookup_fn" 2>/dev/null |
  jq -e --arg sid "$permission" '.Policy | fromjson | any(.Statement[]; .Sid == $sid)' >/dev/null; then
  aws_cli lambda add-permission --function-name "$lookup_fn" --statement-id "$permission" \
    --action lambda:InvokeFunction --principal apigateway.amazonaws.com \
    --source-arn "arn:aws:execute-api:$region:$account:$api/*/GET/bus-stops/nearest" >/dev/null
fi
route='GET /bus-stops/nearest'
routes=$(aws_cli apigatewayv2 get-routes --api-id "$api")
route_target=$(jq -r --arg route "$route" '.Items[] | select(.RouteKey == $route) | .Target' <<< "$routes")
if [[ -z $route_target ]]; then
  integration=$(aws_cli apigatewayv2 create-integration --api-id "$api" --integration-type AWS_PROXY \
    --integration-uri "$lambda_arn" --payload-format-version 2.0 | jq -er .IntegrationId)
  aws_cli apigatewayv2 create-route --api-id "$api" --route-key "$route" --target "integrations/$integration" >/dev/null
else
  aws_cli apigatewayv2 update-integration --api-id "$api" --integration-id "${route_target#integrations/}" \
    --integration-uri "$lambda_arn" --payload-format-version 2.0 >/dev/null
fi
if ! aws_cli apigatewayv2 get-stages --api-id "$api" | jq -e 'any(.Items[]; .StageName == "$default" and .AutoDeploy)' >/dev/null; then
  aws_cli apigatewayv2 create-stage --api-id "$api" --stage-name '$default' --auto-deploy >/dev/null
fi

endpoint=$(aws_cli apigatewayv2 get-api --api-id "$api" | jq -er .ApiEndpoint)
echo "API endpoint: $endpoint"
bash "$repo/infra/scripts/phase-02/verify.sh" "$bucket" "$endpoint"
