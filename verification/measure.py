"""Read-only classroom run. Up to 33 requests, concurrency <= 2, no retries."""
import csv, json, time, sys, math
from datetime import datetime,timezone
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from http.client import HTTPSConnection
from urllib.parse import urlsplit
from statistics import median
from replay import check,load_cases
cases=load_cases()
host=urlsplit(cases[0]['url']).hostname
if host!='hd4wkcym88.execute-api.us-east-1.amazonaws.com': raise SystemExit('Unexpected host')
def once(i):
    c=cases[i]
    u=urlsplit(c["url"])
    assert c["name"] in ("nearest","radius1500","rectangle")
    raw=json.dumps(c['payload']).encode() if c['payload'] else None
    conn=HTTPSConnection(host,timeout=12)
    stamp=datetime.now(timezone.utc).isoformat(timespec="milliseconds")
    start=time.perf_counter()
    try:
        conn.request(c['method'],u.path+('?'+u.query if u.query else ''),raw,{'Content-Type':'application/json'})
        r=conn.getresponse()
        content=r.read()
        ms=round(1000*(time.perf_counter()-start),2)
        data=json.loads(content)
        check(c,r.status,data)
        return [stamp,c['name'],r.status,len(data['features']),ms,r.getheader('apigw-requestid','')]
    finally:
        conn.close()
if __name__=='__main__':
    with open(sys.argv[1],'x',newline='') as file, ThreadPoolExecutor(2) as pool:
        out=csv.writer(file)
        out.writerow(['stage','utc','case','http','features','client_ms','gateway_id'])
        for stage,width,count in [('warmup',1,3),('serial',1,12),('pairs',2,18)]:
            times=[]
            t0=time.perf_counter()
            for j in range(0,count,width):
                tick=time.perf_counter()
                for row in pool.map(once,[[1,3,6][k%3] for k in range(j,j+width)]):
                    out.writerow([stage,*row]);file.flush()
                    times.append(row[4])
                if j+width<count:time.sleep(max(0,1.05-(time.perf_counter()-tick)))
            print(stage,count,'p50',median(times),'p95',sorted(times)[math.ceil(.95*count)-1],'max',max(times),'wall',round(time.perf_counter()-t0,2),flush=True)
            time.sleep(1.1)
