import importlib.util
import json
import socket
import unittest
from unittest.mock import patch
from pathlib import Path
import sys
import types
spec=importlib.util.spec_from_file_location('web_helper',Path(__file__).with_name('web_helper.py'))
web=importlib.util.module_from_spec(spec)
spec.loader.exec_module(web)

class WebTests(unittest.TestCase):
    def test_public_urls(self):
        self.assertEqual(web.normal_url('http://example.org/a'),'https://example.org/a')
        self.assertEqual(web.normal_url('https://example.org/a'),'https://example.org/a')
        for s in ('file:///C:/Windows/win.ini','http://localhost','https://127.0.0.1','https://[::1]',
                  'https://169.254.169.254','https://user:pass@example.org','https://example.org:8443',
                  'https://example.org\\etc','https://[::ffff:127.0.0.1]'):
            with self.subTest(s=s),self.assertRaises(ValueError):
                web.normal_url(s)
    def test_dns_blocks_any_private_address(self):
        answers=[(socket.AF_INET,socket.SOCK_STREAM,6,'',('8.8.8.8',443)),(socket.AF_INET,socket.SOCK_STREAM,6,'',('10.0.0.1',443))]
        with patch.object(socket,'getaddrinfo',return_value=answers),self.assertRaises(ValueError):
            web.public_addresses('example.org')
        with patch.object(socket,'getaddrinfo',return_value=answers[:1]):
            self.assertEqual(web.public_addresses('example.org'),answers[:1])
    def test_proxy_denies_local_connect(self):
        with web.guarded_proxy() as url:
            port=int(url.rsplit(':',1)[1])
            with socket.create_connection(('127.0.0.1',port),timeout=3) as c:
                c.sendall(b'CONNECT 127.0.0.1:443 HTTP/1.1\r\nHost: 127.0.0.1:443\r\n\r\n')
                self.assertIn(b'403',c.recv(1024))
    def test_search_contract_and_limits(self):
        class Fake:
            def __init__(self,**kw):
                self.kw=kw
                assert kw['proxy'].startswith('http://127.0.0.1')
            def text(self,query,**kw):
                assert kw['backend']=='duckduckgo' and kw['max_results']==8
                return [{'title':'Example','href':'https://example.org','body':'A result'},
                        {'title':'Private','href':'http://localhost','body':'blocked'}]
        mod=types.ModuleType('ddgs');mod.DDGS=Fake
        with patch.dict(sys.modules,{'ddgs':mod}):
            result=web.web_search({'query':'test','max_results':100},'http://127.0.0.1:12345')
        self.assertEqual(len(result['results']),1)
        self.assertEqual(result['results'][0]['url'],'https://example.org')
if __name__=='__main__':
    unittest.main()
