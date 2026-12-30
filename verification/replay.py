"""Check eight archived HTTP cases. Live GET/search POST requires --endpoint."""
from pathlib import Path
from argparse import ArgumentParser
from urllib.parse import urlsplit
import re, json, time
from http.client import HTTPSConnection

def load_cases():
    return json.loads((Path(__file__).resolve().parent.parent /
        "docs/assets/evidence/week4/duc-anh/http-test-results.json").read_bytes())

def check(case, status, data):
    if status != case["status"]:
        raise ValueError(f"expected HTTP {case['status']}, received {status}")
    if case["name"] == "map":
        return
    expected = case["response"]
    if status == 400:
        if data.get("message") != expected["message"]:
            raise ValueError("different validation message")
        return
    if data.get("type") != "FeatureCollection":
        raise ValueError("invalid GeoJSON type")
    features = data["features"]
    if [f["id"] for f in features] != [f["id"] for f in expected["features"]]:
        raise ValueError("different station IDs or order")
    for a,b in zip(features,expected["features"]):
        if a["geometry"] != b["geometry"] or a["properties"]["name"] != b["properties"]["name"]:
            raise ValueError("different geometry or name")
        x,y = (f["properties"]["distance_m"] for f in (a,b))
        if x != y and (x is None or y is None or not abs(x-y) < 0.01):
            raise ValueError("distance mismatch")

def main():
    parser = ArgumentParser()
    parser.add_argument("--endpoint", help="Own Terraform api_url, no stage or trailing path")
    args = parser.parse_args()
    cases = load_cases()
    if [c["name"] for c in cases] != ["map","nearest","latitude91","radius1500","radius0","empty","rectangle","cross"]:
        parser.error("unexpected fixture")
    if args.endpoint:
        if not re.fullmatch(r"https://[a-z0-9]+\.execute-api\.us-east-1\.amazonaws\.com/?",args.endpoint):
            parser.error("expected an HTTPS API Gateway endpoint in us-east-1")
        host = urlsplit(args.endpoint).hostname
    print("LIVE" if args.endpoint else "OFFLINE - archived responses only")
    for case in cases:
        u = urlsplit(case["url"])
        method = case["method"]
        if (method,u.path) not in {("GET","/"),("GET","/bus-stops/nearest"),("GET","/bus-stops/radius"),("POST","/bus-stops/polygon")}:
            raise ValueError("unexpected route")
        elapsed = "-"
        if args.endpoint:
            con = HTTPSConnection(host,timeout=20)
            try:
                body = json.dumps(case["payload"]).encode() if method=="POST" else None
                start = time.perf_counter()
                con.request(method,u.path+("?" + u.query if u.query else ""),body,{"Content-Type":"application/json"})
                response = con.getresponse()
                status = response.status
                raw = response.read()
                elapsed = f"{(time.perf_counter()-start)*1000:.1f} ms"
                if u.path == "/" and b"<html" not in raw.lower():
                    raise ValueError("expected HTML")
                data = None if u.path == "/" else json.loads(raw)
            finally:
                con.close()
            time.sleep(0.5)
        else:
            status,data = case["status"],case["response"]
        check(case,status,data)
        print(case["name"],status,"PASS",elapsed)
if __name__=="__main__":
    main()
