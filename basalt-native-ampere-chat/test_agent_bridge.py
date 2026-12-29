"""Offline behavior checks for native chat event and approval forwarding."""
import asyncio
import importlib.util
import pathlib
import sys
import types
import unittest
from unittest.mock import patch
spec=importlib.util.spec_from_file_location("agent_bridge",pathlib.Path(__file__).with_name("agent_bridge.py"))
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)

class BridgeTests(unittest.IsolatedAsyncioTestCase):
    async def test_permission_requires_matching_user_decision(self):
        channel=m.Channel()
        events=[]
        with patch.object(m,"emit",lambda kind,**fields:events.append((kind,fields))):
            task=asyncio.create_task(channel.approval("Bash",{"command":"echo safe"}))
            await asyncio.sleep(0)
            ident=events[0][1]["id"]
            channel.deliver({"type":"permission","id":"wrong","allow":True})
            self.assertFalse(task.done())
            channel.deliver({"type":"permission","id":ident,"allow":False})
            self.assertFalse((await task)["allow"])
            self.assertEqual(events[-1][0],"permission_closed")
    async def test_oversized_approval_denied(self):
        c=m.Channel()
        with patch.object(m,"emit"):
            self.assertFalse((await c.approval("Write",{"content":"x"*150000}))["allow"])
    async def test_stream_and_tool_events(self):
        class Obj:
            def __init__(self,**kw): self.__dict__.update(kw)
        classes={x:type(x,(Obj,),{}) for x in ["AssistantMessage","UserMessage","SystemMessage","ResultMessage","StreamEvent","TextBlock","ToolUseBlock","ToolResultBlock","PermissionResultAllow","PermissionResultDeny","HookMatcher","ClaudeAgentOptions"]}
        class Client:
            def __init__(self,options):self.options=options
            async def __aenter__(self):return self
            async def __aexit__(self,*args):pass
            async def query(self,prompt):
                self.prompt=prompt
            async def receive_response(self):
                for event in [
                    classes["StreamEvent"](parent_tool_use_id=None,event={"type":"message_start"}),
                    classes["StreamEvent"](parent_tool_use_id=None,event={"type":"content_block_delta","delta":{"type":"text_delta","text":"hello"}}),
                    classes["AssistantMessage"](content=[classes["TextBlock"](text="hello"),
                        classes["ToolUseBlock"](id="t1",name="Read",input={"file":"hello.txt"})],parent_tool_use_id=None,error=None),
                    classes["UserMessage"](content=[classes["ToolResultBlock"](tool_use_id="t1",content="file read",is_error=False)]),
                    classes["ResultMessage"](is_error=False,usage={"output_tokens":5})
                ]:
                    yield event
        sdk=types.SimpleNamespace(**classes,ClaudeSDKClient=Client)
        events=[];channels=[]
        def start(channel):
            channels.append(channel)
            channel.deliver({"type":"query","text":"hello"})
        def emit(kind,**fields):
            events.append((kind,fields))
            if kind=="done":channels[0].closed=True
        cfg={"cli":"fake","folder":".","model":"local","mode":"default","cua":"off","mcp":{}}
        with patch.dict(sys.modules,{"claude_agent_sdk":sdk}),patch.object(m.Channel,"start_input",start),patch.object(m,"emit",emit):
            await asyncio.wait_for(m.run(cfg),3)
        self.assertEqual("".join(x[1]["text"] for x in events if x[0]=="delta"),"hello")
        self.assertIn("tool",[x[0] for x in events])
        self.assertIn("tool_result",[x[0] for x in events])
        self.assertIn("done",[x[0] for x in events])
    def test_screenshot_preview_does_not_dump_binary(self):
        self.assertEqual(m.preview([{"type":"image","source":{"data":"privateblob"}}]),"[image returned to model]")
if __name__=="__main__":unittest.main()
