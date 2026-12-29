import importlib.util
import pathlib
import tempfile
import unittest
from unittest.mock import patch
spec = importlib.util.spec_from_file_location("web_mcp", pathlib.Path(__file__).with_name("web_mcp.py"))
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)

class WebMcp(unittest.TestCase):
    def req(self, method, params={}):
        return m.response({"jsonrpc":"2.0","id":7,"method":method,"params":params})
    def test_initialize(self):
        r=self.req("initialize", {"protocolVersion":"2025-03-26"})
        self.assertEqual(r["result"]["protocolVersion"],"2025-03-26")
        self.assertIsNone(m.response({"jsonrpc":"2.0","method":"notifications/initialized"}))
    def test_tool_list(self):
        self.assertEqual([x["name"] for x in self.req("tools/list")["result"]["tools"]], ["web_search","web_fetch"])
    def test_disabled(self):
        with tempfile.TemporaryDirectory() as d, patch.object(m,"WEB",pathlib.Path(d)):
            r=self.req("tools/call", {"name":"web_fetch","arguments":{"url":"https://example.com"}})
            self.assertTrue(r["result"]["isError"])
            self.assertIn("disabled",r["result"]["content"][0]["text"])
    def test_result(self):
        with patch.object(m,"call_tool",return_value={"ok":True,"text":"example"}):
            self.assertFalse(self.req("tools/call", {"name":"web_fetch","arguments":{}})["result"]["isError"])
if __name__ == "__main__":
    unittest.main()
