from pathlib import Path
import zipfile,sys,tempfile,hashlib,base64,re
with tempfile.TemporaryDirectory() as tmp,zipfile.ZipFile('infra/scripts/.build/map.zip') as z:
    z.extractall(tmp)
    sys.path.insert(0,tmp)
    from unittest.mock import MagicMock, patch
    with patch.dict(sys.modules, {"boto3": MagicMock(), "botocore.config": MagicMock()}):
        import site_handler
    def check(path):
        result=site_handler.handler({'rawPath':path},None)
        assert result['statusCode']==200 and result['isBase64Encoded']
        assert result['headers']['x-content-type-options']=='nosniff'
        assert result['headers']['cache-control']==('public, max-age=31536000, immutable' if path.startswith('/_next/static/') else 'no-cache')
        return base64.b64decode(result['body'])
    html=check('/').decode()
    assert '<html' in html and 'Trạm' in html
    links=set(re.findall(r'(?:src|href)="(/_next/static/[^"?]+)',html))
    assert links and all(check(l) for l in links)
    assert site_handler.handler({'rawPath':'/absent-file'},None)['statusCode']==404
    print('PASS / 200, missing 404, referenced assets',len(links),'cache, nosniff')
    print('ZIP entries',len(z.namelist()),'SHA256',base64.b64encode(hashlib.sha256(Path(z.filename).read_bytes()).digest()).decode())
    print('Next.js build paths:',[x for x in z.namelist() if x.endswith('_ssgManifest.js')])
