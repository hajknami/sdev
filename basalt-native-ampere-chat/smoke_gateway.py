"""Integration probe: real installed Claude CLI + SDK against a synthetic loopback
Anthropic Messages endpoint, no real model or account needed."""
import http.server
import json
import os
from pathlib import Path
import queue
import subprocess
import sys
import tempfile
import threading
import time

cli=Path(sys.argv[1])
bridge=Path(__file__).with_name("agent_bridge.py").resolve()
requests=[]
MODEL="basalt-smoke"
MARKER="BASALT_HYBRID_OK"

class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self,*args):pass
    def send_json(self,obj,status=200):
        b=json.dumps(obj).encode()
        self.send_response(status);self.send_header("Content-Type","application/json")
        self.send_header("Content-Length",str(len(b)));self.end_headers();self.wfile.write(b)
    def do_GET(self):
        if self.path.startswith("/v1/models"):
            self.send_json({"data":[{"id":MODEL,"type":"model","display_name":MODEL,"created_at":"2026-01-01T00:00:00Z"}],"has_more":False,"first_id":MODEL,"last_id":MODEL})
        else:self.send_json({"ok":True})
    def do_POST(self):
        try:body=json.loads(self.rfile.read(int(self.headers.get("Content-Length","0"))))
        except ValueError:body={}
        requests.append((self.path,body.get("model"),self.headers.get("Authorization")))
        if "count_tokens" in self.path:
            self.send_json({"input_tokens":100});return
        if not self.path.startswith("/v1/messages"):
            self.send_json({"ok":True});return
        message={"id":"msg_test","type":"message","role":"assistant","model":body.get("model",MODEL),
                 "content":[{"type":"text","text":MARKER}],"stop_reason":"end_turn","stop_sequence":None,
                 "usage":{"input_tokens":100,"output_tokens":5}}
        if not body.get("stream"):
            self.send_json(message);return
        self.send_response(200);self.send_header("Content-Type","text/event-stream")
        self.send_header("Connection","close");self.end_headers()
        events=[
            ("message_start",{"type":"message_start","message":{**message,"content":[],"stop_reason":None,"usage":{"input_tokens":100,"output_tokens":0}}}),
            ("content_block_start",{"type":"content_block_start","index":0,"content_block":{"type":"text","text":""}}),
            ("content_block_delta",{"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":MARKER}}),
            ("content_block_stop",{"type":"content_block_stop","index":0}),
            ("message_delta",{"type":"message_delta","delta":{"stop_reason":"end_turn","stop_sequence":None},"usage":{"output_tokens":5}}),
            ("message_stop",{"type":"message_stop"}),
        ]
        for typ,payload in events:
            self.wfile.write(("event: "+typ+"\ndata: "+json.dumps(payload)+"\n\n").encode())
        self.wfile.flush()

with tempfile.TemporaryDirectory() as tmp:
    root=Path(tmp)
    server=http.server.ThreadingHTTPServer(("127.0.0.1",0),Handler)
    threading.Thread(target=server.serve_forever,daemon=True).start()
    cfg=root/"config.json"
    cfg.write_text(json.dumps({"cli":str(cli),"folder":tmp,"model":MODEL,
                              "mode":"default","cua":"off","mcp":{}}),encoding="utf-8")
    env={k:v for k,v in os.environ.items() if not k.upper().startswith(("ANTHROPIC_","CLAUDE_CODE_"))}
    env.update({"ANTHROPIC_BASE_URL":"http://127.0.0.1:"+str(server.server_port),"ANTHROPIC_AUTH_TOKEN":"smoke-local",
                "ANTHROPIC_MODEL":MODEL,"ANTHROPIC_DEFAULT_OPUS_MODEL":MODEL,"ANTHROPIC_DEFAULT_SONNET_MODEL":MODEL,
                "ANTHROPIC_DEFAULT_HAIKU_MODEL":MODEL,"CLAUDE_CONFIG_DIR":str(root/"claude"),
                "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC":"1","DISABLE_AUTOUPDATER":"1","DISABLE_TELEMETRY":"1",
                "NO_PROXY":"127.0.0.1,localhost","PYTHONUTF8":"1"})
    p=subprocess.Popen([sys.executable,"-I","-X","utf8",str(bridge),str(cfg)],
                       stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,env=env,
                       cwd=tmp,text=True,encoding="utf-8",errors="replace",bufsize=1)
    events=queue.Queue()
    def read():
        for line in p.stdout:
            events.put(line.strip())
        events.put(None)
    threading.Thread(target=read,daemon=True).start()
    try:
        answer="";done=False
        deadline=time.monotonic()+145
        while time.monotonic()<deadline:
            try:line=events.get(timeout=1)
            except queue.Empty:continue
            if line is None:break
            print(line[:2000],flush=True)
            try:e=json.loads(line)
            except ValueError:continue
            if e.get("type")=="ready":
                p.stdin.write(json.dumps({"type":"query","text":"Reply with the marker."})+"\n");p.stdin.flush()
            if e.get("type")=="delta":answer+=e.get("text","")
            if e.get("type")=="permission":
                p.stdin.write(json.dumps({"type":"permission","id":e["id"],"allow":False})+"\n");p.stdin.flush()
            if e.get("type")=="done":
                done=not e.get("error");break
            if e.get("type")=="fatal":break
        assert done and MARKER in answer, "SDK did not produce the expected loopback response"
        assert any(path.startswith("/v1/messages") and auth=="Bearer smoke-local" for path,model,auth in requests),requests
        print("PASS: genuine SDK/CLI produced streamed response from localhost")
    finally:
        try:
            p.stdin.write('{"type":"shutdown"}\n');p.stdin.flush();p.wait(timeout=8)
        except (OSError,subprocess.TimeoutExpired):
            p.kill();p.wait()
        server.shutdown()
