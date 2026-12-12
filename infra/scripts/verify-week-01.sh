#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 || $1 != vpc-* ]]; then
  echo 'Usage: bash infra/scripts/verify-week-01.sh VPC_ID BUCKET_NAME' >&2
  exit 2
fi

vpc=$1
bucket=$2
region=us-east-1
aws_cli() { aws --region "$region" --no-cli-pager "$@" --output json; }
verify() {
  local label=$1 query=$2
  shift 2
  if ! jq -e "$@" "$query" >/dev/null; then
    printf 'FAIL: %s\n' "$label" >&2
    return 1
  fi
  printf 'PASS: %s\n' "$label"
}

aws_cli ec2 describe-vpcs --vpc-ids "$vpc" |
  verify '01 · VPC CIDR/state' '.Vpcs | length == 1 and .[0].CidrBlock == "10.20.0.0/16" and .[0].State == "available"'
for attribute in enableDnsSupport enableDnsHostnames; do
  aws_cli ec2 describe-vpc-attribute --vpc-id "$vpc" --attribute "$attribute" |
    verify "01 · $attribute" '(.EnableDnsSupport // .EnableDnsHostnames).Value == true'
done

subnets=$(aws_cli ec2 describe-subnets --filters "Name=vpc-id,Values=$vpc" |
  jq -c '[.Subnets[] | {name: ([.Tags[]? | select(.Key == "Name") | .Value][0]), id: .SubnetId, cidr: .CidrBlock, az: .AvailabilityZone, public: .MapPublicIpOnLaunch}]')
verify '01 · four private app/DB subnets' '
  (sort_by(.name) | map(del(.id))) == [
    {name:"app-a",cidr:"10.20.10.0/24",az:"us-east-1a",public:false},
    {name:"app-b",cidr:"10.20.20.0/24",az:"us-east-1b",public:false},
    {name:"db-a",cidr:"10.20.110.0/24",az:"us-east-1a",public:false},
    {name:"db-b",cidr:"10.20.120.0/24",az:"us-east-1b",public:false}
  ]' <<< "$subnets"

routes=$(aws_cli ec2 describe-route-tables --filters "Name=vpc-id,Values=$vpc")
for tier in app db; do
  ids=$(jq -c --arg tier "$tier" '[.[] | select(.name | startswith($tier+"-")) | .id] | sort' <<< "$subnets")
  verify "02 · shared $tier route table" '
    [.RouteTables[] | select([.Tags[]? | select(.Key == "Name") | .Value] == [$name])] |
    length == 1 and ([.[0].Associations[] | .SubnetId // empty] | sort) == $ids
  ' --arg name "mappingonrds-$tier-rt" --argjson ids "$ids" <<< "$routes"
done

aws_cli ec2 describe-security-groups --filters "Name=vpc-id,Values=$vpc" |
  verify '02 · app has no inbound; DB only allows TCP 5432 from app SG' '
    [.SecurityGroups[] | select(.GroupName == "mappingonrds-lambda")] as $app |
    [.SecurityGroups[] | select(.GroupName == "mappingonrds-db")] as $db |
    ($app | length) == 1 and ($db | length) == 1 and ($app[0].IpPermissions | length) == 0 and
    ($db[0].IpPermissions | length) == 1 and
    ($db[0].IpPermissions[0] | .IpProtocol == "tcp" and .FromPort == 5432 and .ToPort == 5432 and
      ([.UserIdGroupPairs[].GroupId] == [$app[0].GroupId]) and
      ([.IpRanges[], .Ipv6Ranges[], .PrefixListIds[]] | length) == 0)'

owner=$(aws_cli sts get-caller-identity | jq -er '.Account')
bucket_args=(--bucket "$bucket" --expected-bucket-owner "$owner")
bucket_region=$(aws_cli s3api get-bucket-location "${bucket_args[@]}" | jq -er '.LocationConstraint // "us-east-1"')
[[ $bucket_region == "$region" ]] || { echo 'FAIL: bucket is not in us-east-1' >&2; exit 1; }
aws_cli s3api get-public-access-block "${bucket_args[@]}" |
  verify '03 · all four S3 public-access blocks' '.PublicAccessBlockConfiguration | length == 4 and all(.[]; . == true)'
aws_cli s3api get-bucket-ownership-controls "${bucket_args[@]}" |
  verify '03 · BucketOwnerEnforced' '[.OwnershipControls.Rules[].ObjectOwnership] == ["BucketOwnerEnforced"]'
aws_cli s3api get-bucket-encryption "${bucket_args[@]}" |
  verify '03 · SSE-S3 AES256' '[.ServerSideEncryptionConfiguration.Rules[].ApplyServerSideEncryptionByDefault.SSEAlgorithm] == ["AES256"]'
aws_cli s3api get-bucket-tagging "${bucket_args[@]}" |
  verify '03 · project tags' '(.TagSet | map({key: .Key, value: .Value}) | from_entries) |
    .Project == "MappingOnRDS" and .Environment == "lab" and .Phase == "1" and (.Owner | length) > 0'

app_rt=$(jq -er '.RouteTables[] | select([.Tags[]? | select(.Key == "Name") | .Value] == ["mappingonrds-app-rt"]) | .RouteTableId' <<< "$routes")
endpoint=$(aws_cli ec2 describe-vpc-endpoints --filters "Name=vpc-id,Values=$vpc" "Name=service-name,Values=com.amazonaws.$region.s3")
verify '04 · one available S3 Gateway Endpoint on app route table only' '
  .VpcEndpoints | length == 1 and .[0].VpcEndpointType == "Gateway" and .[0].State == "available" and .[0].RouteTableIds == [$app_rt]
' --arg app_rt "$app_rt" <<< "$endpoint"
verify '04 · endpoint policy only allows sample reads under prepared/' '
  def one: if type == "array" then . else [.] end;
  .VpcEndpoints[0].PolicyDocument | fromjson | .Statement |
  length == 2 and all(.[]; .Effect == "Allow") and
  any(.[]; (.Action | one) == ["s3:ListBucket"] and (.Resource | one) == [$bucket] and
    (.Condition.StringLike["s3:prefix"] | one) == ["prepared/*"]) and
  any(.[]; (.Action | one) == ["s3:GetObject"] and (.Resource | one) == [$bucket + "/prepared/*"])
' --arg bucket "arn:aws:s3:::$bucket" <<< "$endpoint"
endpoint_id=$(jq -er '.VpcEndpoints[0].VpcEndpointId' <<< "$endpoint")
verify '04 · active S3 prefix-list route on app route table' '
  any(.RouteTables[]; .RouteTableId == $app_rt and any(.Routes[];
    (.DestinationPrefixListId // "" | startswith("pl-")) and .GatewayId == $endpoint and .State == "active"))
' --arg app_rt "$app_rt" --arg endpoint "$endpoint_id" <<< "$routes"

aws_cli s3api head-object "${bucket_args[@]}" --key raw/osm/hcm-bus-stops-sample.overpass.json |
  verify '05 · original Overpass object exists' '.ContentLength > 0'
aws_cli s3api head-object "${bucket_args[@]}" --key prepared/bus-stops-hcm-sample.geojson |
  verify '05 · prepared GeoJSON exists and is encrypted' '.ContentLength > 0 and .ContentType == "application/geo+json" and .ServerSideEncryption == "AES256"'
