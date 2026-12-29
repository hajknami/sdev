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
    def test_search_uses_fallback_on_error_or_invalid_results(self):
        calls=[]
        class Fake:
            def __init__(self, **kw):
                assert kw["verify"] is True
                assert kw["timeout"] <= 5
            def text(self, query, **kw):
                backend=kw["backend"]
                calls.append(backend)
                if backend == "duckduckgo":
                    raise RuntimeError("No results found.")
                if backend == "yandex":
                    return [{"href":"https://id.sber.ru/CSAFront/oidc/authorize.do?nonce=secret"}]
                if backend == "bing":
                    return [{"title":"Public", "href":"https://example.com/a", "body":"real"},
                            {"title":"Duplicate", "href":"https://example.com/a"}]
                raise AssertionError("Should stop at first successful provider")
        mod=types.ModuleType("ddgs");mod.DDGS=Fake
        with patch.dict(sys.modules,{"ddgs":mod}):
            r=web.web_search({"query":"концерты","region":"ru-ru"}, "http://127.0.0.1:12345")
        self.assertEqual(calls,["duckduckgo","yandex","bing"])
        self.assertEqual(r["provider"],"Bing")
        self.assertEqual(len(r["results"]),1)
        self.assertEqual([x["status"] for x in r["attempts"]],["no_results","no_public_results","ok"])

    def test_search_all_failed_is_not_success(self):
        class Fake:
            def __init__(self, **kw): pass
            def text(self, *args, **kw): return []
        mod=types.ModuleType("ddgs");mod.DDGS=Fake
        with patch.dict(sys.modules,{"ddgs":mod}):
            r=web.web_search({"query":"nothing"}, "http://127.0.0.1:12345")
        self.assertFalse(r["ok"])
        self.assertEqual(len(r["attempts"]),6)
        self.assertIn("Do not invent URLs",r["retry"])

    def test_auth_and_challenge_detection(self):
        opaque="https://id.sber.ru/CSAFront/oidc/authorize.do?state=secret&nonce=secret"
        self.assertTrue(web.authorization_page(opaque,"Сбер ID","",redirected=True))
        self.assertNotIn("secret",web.public_page_url(opaque))
        self.assertTrue(web.authorization_page("https://example.org/signin","Sign in | Account",""))
        self.assertFalse(web.authorization_page("https://example.org/concert","Concert tickets","A public article"))
        self.assertTrue(web.blocked_page("Just a moment...", ""))
        self.assertFalse(web.blocked_page("Example Domain","A public article"))

    def test_empty_auth_and_404_fetch_not_success(self):
        from unittest.mock import MagicMock
        def fetch(final, title, body, status=200):
            mod=types.ModuleType("playwright.sync_api")
            pw=MagicMock()
            page=pw.chromium.launch.return_value.new_context.return_value.new_page.return_value
            page.goto.return_value.status=status
            page.url=final
            page.title.return_value=title
            page.locator.return_value.evaluate.return_value=body
            mod.sync_playwright=MagicMock()
            mod.sync_playwright.return_value.__enter__.return_value=pw
            parent=types.ModuleType("playwright")
            parent.sync_api=mod
            with patch.dict(sys.modules,{"playwright":parent,"playwright.sync_api":mod}):
                return web.web_fetch({"url":"https://example.com/a"}, "http://127.0.0.1:12345")
        self.assertFalse(fetch("https://example.com/a","Empty","")["ok"])
        auth=fetch("https://id.sber.ru/CSAFront/oidc/authorize.do?state=secret","Сбер ID","")
        self.assertFalse(auth["ok"])
        self.assertNotIn("secret",auth["url"])
        self.assertFalse(fetch("https://example.com/a","Not found","",404)["ok"])
        self.assertFalse(fetch("https://example.com/a","Just a moment...","")["ok"])
        self.assertTrue(fetch("https://example.com/a","Example","Real article about a concert")["ok"])

if __name__=='__main__':
    unittest.main()
