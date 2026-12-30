"""Run from root of unpacked source using a Python environment with psycopg 3."""
from pathlib import Path
import sys, subprocess as sp, os, secrets, zipfile, tempfile, time, json, hashlib,base64
from datetime import datetime, timezone
import psycopg
from unittest.mock import patch
# No inherited AWS runtime variables in a local integration test.
for key in ("AWS_LAMBDA_FUNCTION_NAME", "DB_HOST"):
    os.environ.pop(key, None)
repo=Path.cwd()
sys.path.insert(0,str(repo))
from backend.ingest import import_stops
from backend.lookup import lambda_handler
def docker(*a,**kw):
    return sp.check_output(['docker',*a],text=True,**kw).strip()
print(datetime.now(timezone.utc).isoformat(),flush=True)
p=repo/'infra/scripts/.build'
evidence=repo/'verification/aws-packages.json'
for obj in json.loads(evidence.read_bytes())['packages']:
    f=p/(obj['package']+'.zip')
    with zipfile.ZipFile(f) as z:
        assert z.testzip() is None
        if obj['package']=='map': assert 'web/index.html' in z.namelist()
    sha=base64.b64encode(hashlib.sha256(f.read_bytes()).digest()).decode()
    print(f.name,sha,'same_as_deployment',sha==obj['sha256'])
pw=secrets.token_urlsafe(32)
cid=docker('run','--rm','-d','--tmpfs','/var/lib/postgresql/data','-e','POSTGRES_PASSWORD','-p','127.0.0.1::5432','postgis/postgis:16-3.5',env={**os.environ,'POSTGRES_PASSWORD':pw})
try:
    port=docker('port',cid,'5432/tcp').split(':')[-1]
    url=lambda u,k:f'postgresql://{u}:{k}@127.0.0.1:{port}/postgres'
    admin=url('postgres',pw)
    for i in range(60):
        try:
            with psycopg.connect(admin,connect_timeout=2) as c:
                print('PostgreSQL',c.execute('show server_version').fetchone()[0])
            break
        except psycopg.OperationalError:time.sleep(1)
    else:raise RuntimeError('database not ready')
    roles={k:secrets.token_urlsafe(28) for k in ['mapping_import','mapping_lookup']}
    with tempfile.TemporaryDirectory() as tmp:
        with zipfile.ZipFile(p/'bootstrap.zip') as z:
            for name in ['bootstrap.py','001_bus_stops.sql']: z.extract(name,tmp)
        sys.path.insert(0,tmp)
        import bootstrap
        connect = psycopg.connect
        def local_connect(**options):
            assert options["host"] == "localhost" and options["sslmode"] == "verify-full"
            assert options["password"] == pw
            return connect(admin)
        with (patch.dict(os.environ, {"DB_HOST": "localhost"}),
              patch.object(bootstrap, "read_password", side_effect=roles.__getitem__),
              patch.object(bootstrap.psycopg, "connect", side_effect=local_connect)):
            for i in range(2):
                result = bootstrap.lambda_handler({"admin_password": pw}, None)
                assert result["gist_index"]
                print("bootstrap", i + 1, result)
    payload=(repo/'data/samples/bus-stops-hcm.geojson').read_bytes()
    for i in range(2):
        assert import_stops(payload,url('mapping_import',roles['mapping_import']))==30
        with psycopg.connect(admin) as c:
            assert c.execute('SELECT count(*),count(distinct osm_id) FROM bus_stops').fetchone()==(30,30)
            print('import',i+1,'30 rows / 30 distinct IDs')
    os.environ['DATABASE_URL']=url('mapping_lookup',roles['mapping_lookup'])
    try:
        with psycopg.connect(os.environ['DATABASE_URL']) as c:c.execute('UPDATE bus_stops SET name=name WHERE false')
    except psycopg.errors.InsufficientPrivilege:print('PASS lookup UPDATE denied')
    else:raise AssertionError('unexpected update privilege')
    sp.run([sys.executable,'-B','-m','unittest','-v','backend.test_lookup'],check=True)
    query={'routeKey':'GET /bus-stops/nearest','queryStringParameters':{'lat':'10.7760179649','lon':'106.7020082474'}}
    assert lambda_handler(query,None)['statusCode']==200
    with psycopg.connect(admin,autocommit=True) as c:
        c.execute('ALTER ROLE mapping_lookup NOLOGIN')
        try: assert lambda_handler(query,None)['statusCode']==503
        finally: c.execute('ALTER ROLE mapping_lookup LOGIN')
    assert lambda_handler(query,None)['statusCode']==200
    print('PASS local lookup login interruption: 200 -> 503 -> 200')
finally:
    docker('stop','-t','4',cid)
    print('Disposable local database stopped')
