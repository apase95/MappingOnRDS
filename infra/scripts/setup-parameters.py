"""Provision prerequisites in a NEW lab. Never rotate an existing parameter here."""
import argparse
import boto3
import getpass
import sys

parser = argparse.ArgumentParser()
parser.add_argument("--new-lab-account", required=True)
args = parser.parse_args()

session = boto3.Session(region_name="us-east-1")
if not sys.stdin.isatty() or session.client("sts").get_caller_identity()["Account"] != args.new_lab_account:
    raise SystemExit("An interactive terminal and the exact target account are required.")
prefix = "/MappingOnRDS/phase2/"
ssm = session.client("ssm")
pages = ssm.get_paginator("describe_parameters").paginate(
    ParameterFilters=[{"Key":"Name", "Option":"BeginsWith", "Values":[prefix]}])
if any(page["Parameters"] for page in pages):
    raise SystemExit("Parameters already exist. Check metadata and do not overwrite.")
values = {"ingest/sample-key": "prepared/bus-stops-hcm-sample.geojson"}
for user in ("mapping_lookup", "mapping_import"):
    value = getpass.getpass("New " + user + " password: ")
    if not value or value in values.values() or value != getpass.getpass("Repeat password: "):
        raise SystemExit("Use two different, nonempty passwords and confirm each one.")
    values[user + "/password"] = value
for path, value in values.items():
    data = dict(Name=prefix+path, Value=value, Type="SecureString", Tier="Standard",
                KeyId="alias/aws/ssm", Overwrite=False,
                Tags=[dict(Key="Project",Value="MappingOnRDS"),dict(Key="Owner",Value="MappingOnRDS-Team")])
    try:
        ssm.put_parameter(**data)
    except Exception:
        raise SystemExit("Could not create " + path + ". Check IAM and review any partial creation.") from None
    print("Created", path)
