import unittest, sys, types, os, json
from unittest.mock import MagicMock as Mock, patch
from pathlib import Path
from zipfile import ZipFile
from urllib.parse import urlsplit,unquote
from secrets import token_urlsafe

class Test(unittest.TestCase):
    def invoke(self,fn,deny=False,wrong=False):
        role,mod=('mapping_import','ingest') if fn=='import' else ('mapping_lookup','lookup')
        sdk, pg = Mock(),Mock()
        pg.Error=RuntimeError
        secret=token_urlsafe(24)+'# /:%'
        client=sdk.client.return_value
        client.get_parameter.return_value={'Parameter':dict(Type='SecureString',Value=secret)}
        if deny:client.get_parameter.side_effect=RuntimeError(secret)
        db=pg.connect.return_value.__enter__.return_value
        writer=fn=='import'
        db.execute.return_value.fetchone.return_value=(role,True,True,writer or wrong,writer,30,True)
        modules={'boto3':sdk,'botocore.config':Mock(),'psycopg':pg,'backend':types.ModuleType('backend')}
        with patch.dict(sys.modules,modules),patch.dict(os.environ,{'AWS_LAMBDA_FUNCTION_NAME':fn,'DB_HOST':'db.example.invalid'},clear=True),ZipFile(Path(__file__).resolve().parents[2]/'infra/scripts/.build'/(fn+'.zip')) as z:
            for part in ('db_secret','probe',mod):
                m=types.ModuleType('backend.'+part)
                sys.modules[m.__name__]=m
                exec(z.read('backend/'+part+'.py'),vars(m))
            answer=m.lambda_handler({'operation':'verify-db-readonly'},None)
        self.assertNotIn(secret,json.dumps(answer))
        client.get_parameter.assert_called_once_with(Name='/MappingOnRDS/phase2/'+role+'/password',WithDecryption=True)
        client.get_object.assert_not_called()
        self.assertEqual(answer['verified'],not (deny or wrong))
        if deny:pg.connect.assert_not_called()
        else:
            url=urlsplit(pg.connect.call_args.args[0])
            self.assertTrue(unquote(url.password)==secret)
            self.assertEqual(url.username,role)
            self.assertIn('sslmode=verify-full',url.query)
            self.assertEqual(db.execute.call_args_list[0].args[0],'SET TRANSACTION READ ONLY')
            self.assertEqual(db.execute.call_count,2)
            db.cursor.assert_not_called()
    def test_lookup(self):self.invoke('nearest')
    def test_import_no_write(self):self.invoke('import')
    def test_denied(self):self.invoke('nearest',deny=True)
    def test_excess_privilege(self):self.invoke('nearest',wrong=True)
if __name__=='__main__':unittest.main(verbosity=2)
