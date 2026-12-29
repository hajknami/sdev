"""Install native Claude chat overlay on top of the proven OneFile Basalt build."""
from pathlib import Path
import shutil
import sys
root=Path(sys.argv[1])
src=Path(__file__).parent
def edit(path, old, new):
    p=root/path
    s=p.read_text(encoding="utf-8")
    if s.count(old)!=1:
        raise RuntimeError(f"{path}: expected one anchor; got {s.count(old)}: {old[:110]}")
    p.write_text(s.replace(old,new), encoding="utf-8", newline="\n")

edit("desktop/src/state.rs","    pub chat: Conversation,","    pub chat: Conversation,\n    pub hybrid: HybridChat,")
edit("desktop/src/state.rs",'            "agent:event" => self.agent_event(v),','            "agent:event" => self.agent_event(v),\n            "hybrid:event" => self.hybrid_event(v),')
with (root/"desktop/src/state.rs").open("a",encoding="utf-8",newline="\n") as f:
    f.write('\ninclude!("hybrid_state.rs");\n')
shutil.copyfile(src/"hybrid_state.rs",root/"desktop/src/hybrid_state.rs")
edit("desktop/src/ui/mod.rs","mod caption;","mod caption;\nmod hybrid_chat;")
edit("desktop/src/ui/mod.rs","    host: Option<basalt_desktop::host::Session>,","    host: Option<basalt_desktop::host::Session>,\n    hybrid_scroll: ScrollHandle,\n    hybrid_clock: Option<Task<()>>,")
edit("desktop/src/ui/mod.rs","            host: None,","            host: None,\n            hybrid_scroll: Default::default(),\n            hybrid_clock: None,")
edit("desktop/src/ui/mod.rs",'    ("message", "Message Basalt"),','    ("message", "Message Basalt"),\n    ("hybrid-message", "Message Claude agent"),\n    ("hybrid-answer", "Your answer"),')
edit("desktop/src/ui/mod.rs",'"agent-prompt" | "edit-message" | "edit-salty" | "message" | "salty" | "config"','"agent-prompt" | "edit-message" | "edit-salty" | "message" | "salty" | "config" | "hybrid-message" | "hybrid-answer"')
edit("desktop/src/ui/mod.rs",'                if key == "message" {\n                    input.set_row_limits(1, 9, 22.5);','                if matches!(key, "message" | "hybrid-message" | "hybrid-answer") {\n                    input.set_row_limits(1, 9, 22.5);')
edit("desktop/src/ui/mod.rs",'                        "message" | "salty" => ui.s.send(key == "salty"),','                        "message" | "salty" => ui.s.send(key == "salty"),\n                        "hybrid-message" => ui.s.hybrid_send(),\n                        "hybrid-answer" => ui.s.hybrid_decide(true),')
edit("desktop/src/ui/mod.rs",'                    InputEvent::Escape => ui.back(),','                    InputEvent::Escape if key == "hybrid-message" && ui.s.hybrid.busy => ui.s.hybrid_interrupt(),\n                    InputEvent::Escape => ui.back(),')
edit("desktop/src/ui/mod.rs",'        self.frame_pending = false;\n        self.changes += 1;','''        self.frame_pending = false;
        self.s.hybrid_reconcile();
        if self.s.hybrid.busy || self.s.hybrid.active && !self.s.hybrid.ready {
            if self.hybrid_clock.is_none() {
                self.hybrid_clock=Some(cx.spawn(async move |this,cx| {
                    loop {
                        cx.background_executor().timer(std::time::Duration::from_millis(180)).await;
                        if this.update(cx,|_,cx|cx.notify()).is_err() {break;}
                    }
                }));
            }
        } else {self.hybrid_clock=None;}
        self.changes += 1;''')
edit("desktop/src/ui/shell.rs",
     '            .when(cfg!(windows) || linux_csd(window), |d| {\n                d.child(caption::divider()).child(caption::buttons(window.is_maximized(), 52.))\n            });\n        let body = if s.page == Chat { self.conversation(false, window, cx) } else { self.server_page(window, cx) };',
     '''            .when(cfg!(windows) && s.page==Chat && s.machine["kind"]=="local", |d| {
                d.child(action(cx,"hybrid-chat-toggle",control("",if s.hybrid.open {"Basalt chat"} else if s.hybrid.busy {"✳ Claude agent"} else {"Claude agent"}), |s| {
                    s.hybrid.open=!s.hybrid.open;
                    s.panel=Panel::Closed;
                    s.modal=None;
                    s.menu=false;
                    if s.hybrid.open && s.hybrid.ready {s.focus=Some("hybrid-message");}
                }))
            })
            .when(cfg!(windows) || linux_csd(window), |d| {
                d.child(caption::divider()).child(caption::buttons(window.is_maximized(), 52.))
            });
        let body = if s.page == Chat && s.hybrid.open && s.machine["kind"]=="local" {
            self.hybrid_area(window,cx)
        } else if s.page == Chat { self.conversation(false, window, cx) } else { self.server_page(window, cx) };''')
shutil.copyfile(src/"ui_hybrid.rs",root/"desktop/src/ui/hybrid_chat.rs")

edit("desktop/src/host/mod.rs","mod web_setup;","mod web_setup;\nmod hybrid;")
edit("desktop/src/host/mod.rs","    agent: Mutex<Option<process::Agent>>,","    agent: Mutex<Option<process::Agent>>,\n    hybrid: Mutex<Option<hybrid::Running>>,\n    hybrid_stopped: std::sync::atomic::AtomicU64,")
edit("desktop/src/host/mod.rs","            agent: Mutex::default(),","            agent: Mutex::default(),\n            hybrid: Mutex::default(),\n            hybrid_stopped: Default::default(),")
edit("desktop/src/host/mod.rs", '            "web:status" => Ok(web_setup::status(&self.profile)),',
     '''            "hybrid:install" => web_setup::hybrid_install(&self.profile, args[0].as_str().context("Expected harness name.")?).await,
            "hybrid:start" => self.hybrid_start(args).await,
            "hybrid:send" => self.hybrid_send(args).await,
            "hybrid:stop" => self.hybrid_stop(args[0].as_u64()).await,
            "web:status" => Ok(web_setup::status(&self.profile)),''')
edit("desktop/src/host/mod.rs","        self.stop_agent().await;\n    }\n}\npub struct Session {","        let _ = self.hybrid_stop(None).await;\n        self.stop_agent().await;\n    }\n}\npub struct Session {")
edit("desktop/src/host/mod.rs","pub fn portable_notices",'''pub fn install_hybrid_cli(profile: &std::path::Path, kind: &str) -> Result<()> {
    let rt=tokio::runtime::Builder::new_multi_thread().enable_all().build()?;
    rt.block_on(web_setup::hybrid_install(profile,kind))?;
    Ok(())
}
pub fn portable_notices''')
shutil.copyfile(src/"host_hybrid.rs",root/"desktop/src/host/hybrid.rs")
edit("desktop/src/main.rs",'matches!(a.as_str(), "--enable-web" | "--disable-web")',
     'matches!(a.as_str(), "--enable-web" | "--disable-web" | "--install-hybrid-claude" | "--install-hybrid-dsh")')
edit("desktop/src/main.rs",'            if matches!(arg.as_str(), "--enable-web" | "--disable-web") {',
     '''            if matches!(arg.as_str(), "--install-hybrid-claude" | "--install-hybrid-dsh") {
                if let Err(e) = basalt_desktop::host::install_hybrid_cli(&profile, if arg == "--install-hybrid-claude" {"claude"} else {"dsh"}) {
                    eprintln!("{e:#}");
                    std::process::exit(1);
                }
                return;
            }
            if matches!(arg.as_str(), "--enable-web" | "--disable-web") {''')
with (root/"desktop/src/host/web_setup.rs").open("a",encoding="utf-8",newline="\n") as f:
    f.write((src/"setup.rs").read_text(encoding="utf-8"))
bundle=root/"desktop/bundle/hybrid"
bundle.mkdir(parents=True,exist_ok=True)
for p in ("agent_bridge.py","web_mcp.py"):
    shutil.copyfile(src/p,bundle/p)
shutil.copyfile(src.parent/"basalt-native-ampere-onefile/web_helper.py",bundle/"web_helper.py")
