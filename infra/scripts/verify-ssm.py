"""Read metadata only, or invoke probes after verifying the deployed code hash."""
import argparse
import base64
import hashlib
import json
import subprocess
import tempfile
from pathlib import Path
from zipfile import ZipFile

parser = argparse.ArgumentParser()
parser.add_argument("--account", required=True)
parser.add_argument("--probe", action="store_true", help="Only when the database is available")
args = parser.parse_args()
root = Path(__file__).resolve().parent

def aws(*command):
    result = subprocess.run(["aws", *command, "--region", "us-east-1", "--output", "json",
                             "--no-cli-pager"], capture_output=True)
    if result.returncode:
        raise SystemExit("AWS operation failed: " + " ".join(command[:2]))
    return json.loads(result.stdout)

def require(ok, message):
    if not ok:
        raise SystemExit(message)

account = aws("sts", "get-caller-identity")["Account"]
require(account == args.account, "Unexpected AWS account")
prefix = "/MappingOnRDS/phase2/"
parameters = aws("ssm", "describe-parameters", "--parameter-filters",
                 "Key=Name,Option=BeginsWith,Values=" + prefix)["Parameters"]
types = {p["Name"]:p["Type"] for p in parameters}
for suffix in ("mapping_lookup/password", "mapping_import/password", "ingest/sample-key"):
    require(types.get(prefix + suffix) == "SecureString", "Check " + suffix)
db = aws("rds", "describe-db-instances", "--db-instance-identifier",
         "mappingonrds-phase2")["DBInstances"][0]
print(account, "us-east-1", db["DBInstanceStatus"], "three SecureString parameters")
for name, handler in (("nearest", "lookup"), ("import", "ingest")):
    fn = "mappingonrds-phase2-" + name
    f = aws("lambda", "get-function-configuration", "--function-name", fn)
    env = f["Environment"]["Variables"]
    require("DATABASE_URL" not in env and env.get("DB_HOST") == db["Endpoint"]["Address"],
            "Incorrect database configuration")
    print(fn, sorted(env), f["CodeSha256"])
    if args.probe:
        require(db["DBInstanceStatus"] == "available", "RDS must already be available")
        package = root / ".build" / (name + ".zip")
        digest = base64.b64encode(hashlib.sha256(package.read_bytes()).digest()).decode()
        require(f["CodeSha256"] == digest and f["Handler"] == "backend."+handler+".lambda_handler",
                "The local package or handler differs. Do not invoke the old importer.")
        with ZipFile(package) as z:
            code = z.read("backend/"+handler+".py")
            require(b'"verify-db-readonly"' in code and "backend/probe.py" in z.namelist(),
                    "Read-only probe missing")
        with tempfile.TemporaryDirectory() as tmp:
            target = Path(tmp)/"response.json"
            ans = aws("lambda","invoke","--function-name",fn,"--cli-binary-format","raw-in-base64-out",
                      "--payload",'{"operation":"verify-db-readonly"}',str(target))
            require(not ans.get("FunctionError"), "Invocation failed")
            result = json.loads(target.read_bytes())
            require(result.get("verified") is True, "DB verification failed")
            print(name, "verified", result["rows"], "TLS", result["tls"], "GiST",result["gist"])
