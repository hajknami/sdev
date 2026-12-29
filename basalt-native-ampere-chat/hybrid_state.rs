// Included from state.rs in the library, so the existing request/event channel
// and native GPUI window own all UI and permission state.
#[derive(Default)]
pub struct HybridEntry {
    pub kind: &'static str,
    pub text: String,
    pub id: String,
    pub name: String,
    pub input: String,
    pub output: String,
    pub status: &'static str,
    pub expanded: bool,
}
#[derive(Default)]
pub struct HybridChat {
    pub open: bool,
    pub id: u64,
    pub active: bool,
    pub ready: bool,
    pub busy: bool,
    pub installing: bool,
    pub permission_busy: bool,
    pub mode: &'static str,
    pub cua: &'static str,
    pub model: String,
    pub folder: String,
    pub status: String,
    pub error: String,
    pub entries: Vec<HybridEntry>,
    pub permissions: Vec<V>,
    pub services: V,
}
impl HybridChat {
    pub fn permission_mode(&self) -> &'static str {
        match self.mode { "acceptEdits" => "acceptEdits", "bypassPermissions" => "bypassPermissions", _ => "default" }
    }
    pub fn cua_mode(&self) -> &'static str {
        match self.cua { "ask" => "ask", "auto" => "auto", _ => "off" }
    }
    fn finish(&mut self) {
        self.busy = false;
        self.permission_busy = false;
        self.permissions.clear();
        for entry in &mut self.entries {
            if entry.kind == "tool" && entry.status == "running" { entry.status = "ended"; }
        }
    }
    fn push(&mut self, entry: HybridEntry) {
        self.entries.push(entry);
        if self.entries.len() > 2000 { self.entries.drain(..100); }
    }
}
impl State {
    pub fn hybrid_install(&mut self, kind: &'static str) {
        if self.hybrid.installing || self.hybrid.active { return; }
        self.hybrid.installing = true;
        self.hybrid.error.clear();
        self.hybrid.status = "Downloading the official runtime…".into();
        self.request("hybrid:install",json!([kind]), |s,r| {
            s.hybrid.installing = false;
            match r {
                Ok(_) => s.hybrid.status = "Runtime installed.".into(),
                Err(e) => { s.hybrid.error = e; s.hybrid.status.clear(); },
            }
        });
    }
    pub fn hybrid_start(&mut self) {
        if self.hybrid.active || self.hybrid.installing || self.machine["kind"] != "local" { return; }
        let model = self.chat_model().to_owned();
        let folder = text(&self.chat.folder["path"]).to_owned();
        if model.is_empty() || folder.is_empty() { return; }
        self.hybrid.id = self.hybrid.id.wrapping_add(1);
        let id = self.hybrid.id;
        self.hybrid.active = true;
        self.hybrid.ready = false;
        self.hybrid.busy = false;
        self.hybrid.model = model.clone();
        self.hybrid.folder = folder.clone();
        self.hybrid.error.clear();
        self.hybrid.status = "Starting Claude Agent SDK…".into();
        self.hybrid.entries.clear();
        self.hybrid.permissions.clear();
        self.hybrid.services = V::Null;
        self.request("hybrid:start",json!({"id":id,"model":model,"folder":folder,
            "mode":self.hybrid.permission_mode(),"cua":self.hybrid.cua_mode()}), move |s,r| {
            if s.hybrid.id != id { return; }
            if let Err(e) = r {
                s.hybrid.active = false;
                s.hybrid.ready = false;
                s.hybrid.error = e;
                s.hybrid.finish();
            }
        });
    }
    pub fn hybrid_stop(&mut self) {
        if !self.hybrid.active { return; }
        let id = self.hybrid.id;
        self.hybrid.id = id.wrapping_add(1);
        self.hybrid.active = false;
        self.hybrid.ready = false;
        self.hybrid.finish();
        // Full automatic permission is deliberately scoped to the current session.
        self.hybrid.mode = "";
        self.hybrid.cua = "";
        self.hybrid.status = "Session ended.".into();
        self.request("hybrid:stop",json!([id]), |s,r| {
            if let Err(e) = r { s.hybrid.error = e; }
        });
    }
    pub fn hybrid_reconcile(&mut self) {
        if !self.hybrid.active { return; }
        if self.machine["kind"] != "local" || self.chat_model() != self.hybrid.model ||
            text(&self.chat.folder["path"]) != self.hybrid.folder {
            self.hybrid_stop();
        }
    }
    pub fn hybrid_send(&mut self) {
        if !self.hybrid.ready || self.hybrid.busy { return; }
        let prompt = self.field("hybrid-message").trim().to_owned();
        if prompt.is_empty() || prompt.len() > 400000 { return; }
        let id = self.hybrid.id;
        self.hybrid.busy = true;
        self.hybrid.error.clear();
        self.hybrid.status = "Thinking".into();
        self.fields.insert("hybrid-message",String::new());
        self.hybrid.push(HybridEntry {kind:"user", text:prompt.clone(), ..Default::default()});
        self.request("hybrid:send",json!({"id":id,"event":{"type":"query","text":prompt}}),move |s,r| {
            if s.hybrid.id == id {
                if let Err(e)=r { s.hybrid.error=e; s.hybrid.finish(); }
            }
        });
    }
    pub fn hybrid_interrupt(&mut self) {
        if !self.hybrid.active || !self.hybrid.busy { return; }
        let id = self.hybrid.id;
        self.hybrid.status = "Stopping…".into();
        self.request("hybrid:send",json!({"id":id,"event":{"type":"interrupt"}}),move |s,r| {
            if s.hybrid.id == id {
                if let Err(e)=r { s.hybrid.error=e; }
            }
        });
    }
    pub fn hybrid_decide(&mut self, allow: bool) {
        if self.hybrid.permission_busy { return; }
        let Some(p) = self.hybrid.permissions.first() else { return };
        let request = text(&p["id"]).to_owned();
        let answer = self.field("hybrid-answer").to_owned();
        let id = self.hybrid.id;
        self.hybrid.permission_busy = true;
        self.request("hybrid:send",json!({"id":id,"event":{"type":"permission","id":request,"allow":allow,"answer":answer}}),move |s,r| {
            if s.hybrid.id == id {
                if let Err(e)=r { s.hybrid.error=e; s.hybrid.permission_busy=false; }
            }
        });
    }
    fn hybrid_event(&mut self, envelope: &V) {
        if envelope["id"].as_u64() != Some(self.hybrid.id) { return; }
        let e = &envelope["event"];
        let h = &mut self.hybrid;
        match text(&e["type"]) {
            "ready" => { h.ready = true; h.status = "Ready".into(); self.focus=Some("hybrid-message"); },
            "thinking" => { h.status = "Thinking".into(); },
            "delta" => {
                let piece = text(&e["text"]);
                if let Some(last) = h.entries.last_mut().filter(|x|x.kind=="answer") {
                    if last.text.len() < 600_000 { last.text.push_str(piece); }
                } else {
                    h.push(HybridEntry {kind:"answer", text:piece.into(), ..Default::default()});
                }
                h.status = "Responding".into();
            },
            "tool" => {
                let id = text(&e["id"]);
                if !h.entries.iter().any(|x| x.kind=="tool" && x.id==id) {
                    h.push(HybridEntry {kind:"tool",id:id.into(),name:text(&e["name"]).into(),
                        input:text(&e["detail"]).into(),status:"running",..Default::default()});
                }
                h.status = format!("Using {}",text(&e["name"]));
            },
            "tool_result" => {
                let id = text(&e["id"]);
                if let Some(entry)=h.entries.iter_mut().rev().find(|x|x.kind=="tool" && x.id==id) {
                    entry.output = text(&e["detail"]).into();
                    entry.status = if e["error"]==true {"failed"} else {"done"};
                } else {
                    h.push(HybridEntry {kind:"tool",id:id.into(),name:"Tool result".into(),
                        output:text(&e["detail"]).into(),status:if e["error"]==true {"failed"} else {"done"},..Default::default()});
                }
            },
            "permission" => {
                h.permissions.push(e.clone());
                h.status = "Waiting for permission".into();
            },
            "permission_closed" => {
                h.permissions.retain(|p|p["id"] != e["id"]);
                h.permission_busy=false;
                self.fields.insert("hybrid-answer",String::new());
            },
            "services" => h.services=e["services"].clone(),
            "notice" => {
                if !text(&e["text"]).trim().is_empty() {
                    // The SDK can emit diagnostics; do not dump its entire stderr into the transcript.
                    h.status=text(&e["text"]).lines().next().unwrap_or("").chars().take(180).collect();
                }
            },
            "error" => h.error=text(&e["text"]).into(),
            "done" => {
                h.finish();
                h.status=if e["error"]==true {"Turn ended with an error"} else {"Ready"}.into();
            },
            "fatal" | "closed" => {
                h.finish();
                h.ready=false;
                h.active=false;
                h.mode="";
                h.cua="";
                if e["type"]=="fatal" {h.error=text(&e["text"]).into();}
                h.status="Session closed".into();
            },
            _ => {}
        }
    }
}
#[cfg(test)]
mod hybrid_state_tests {
    use super::*;
    #[test]
    fn hybrid_events_are_scoped_and_tool_results_are_folded() {
        let mut s=State::default();
        s.hybrid.id=8;
        s.hybrid_event(&json!({"id":7,"event":{"type":"delta","text":"old"}}));
        assert!(s.hybrid.entries.is_empty());
        for event in [json!({"type":"delta","text":"hel"}),json!({"type":"delta","text":"lo"}),json!({"type":"tool","id":"a","name":"Read","detail":"file"}),json!({"type":"tool_result","id":"a","detail":"ok"})] {
            s.hybrid_event(&json!({"id":8,"event":event}));
        }
        assert_eq!(s.hybrid.entries[0].text,"hello");
        assert_eq!(s.hybrid.entries[1].status,"done");
        assert_eq!(s.hybrid.entries[1].output,"ok");
    }
}
