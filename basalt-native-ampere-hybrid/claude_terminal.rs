//! Host the genuine Claude Code process in an embedded, generic terminal. No imitation of its UI.
use super::*;
use anyhow::{Context as _, Result, bail, ensure};
use base64::Engine as _;
use portable_pty::{CommandBuilder, MasterPty, PtySize, native_pty_system};
use std::{
    cell::RefCell, collections::VecDeque, fs,
    io::{Read, Write}, path::{Path, PathBuf}, rc::Rc,
    sync::{Mutex, atomic::{AtomicBool, Ordering}},
};
use wry::{Rect, WebView, WebViewBuilder, dpi::{LogicalPosition, LogicalSize}};

const HTML: &str = include_str!(concat!(env!("CARGO_MANIFEST_DIR"), "/bundle/hybrid/terminal.html"));
const MCP: &str = include_str!(concat!(env!("CARGO_MANIFEST_DIR"), "/bundle/hybrid/web_mcp.py"));
const WEB: &str = include_str!(concat!(env!("CARGO_MANIFEST_DIR"), "/bundle/hybrid/web_helper.py"));
const LICENSES: &str = include_str!(concat!(env!("CARGO_MANIFEST_DIR"), "/bundle/hybrid/terminal-licenses.txt"));
const SIZE: PtySize = PtySize { rows: 35, cols: 100, pixel_width: 0, pixel_height: 0 };

#[derive(Default)]
pub struct Terminal {
    session: Option<Session>,
    error: String,
}
pub type Slot = Rc<RefCell<Terminal>>;
struct Io {
    master: Box<dyn MasterPty + Send>,
    writer: Box<dyn Write + Send>,
}
struct Session {
    view: WebView,
    child: Box<dyn portable_pty::Child + Send + Sync>,
    output: Arc<Mutex<VecDeque<Vec<u8>>>>,
    ready: Arc<AtomicBool>,
    eof: Arc<AtomicBool>,
    model: String,
    folder: PathBuf,
    _job: ProcessJob,
}
impl Drop for Session {
    fn drop(&mut self) {
        let _ = self.child.kill();
        // Closing the job terminates descendants (the MCP/browser processes) as well.
    }
}
struct ProcessJob(windows_sys::Win32::Foundation::HANDLE);
impl Drop for ProcessJob {
    fn drop(&mut self) { unsafe { windows_sys::Win32::Foundation::CloseHandle(self.0); } }
}
impl ProcessJob {
    fn bind(pid: u32) -> Result<Self> {
        use windows_sys::Win32::{Foundation::CloseHandle, System::{
            JobObjects::{AssignProcessToJobObject, CreateJobObjectW, JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE,
                         JOBOBJECT_EXTENDED_LIMIT_INFORMATION, JobObjectExtendedLimitInformation, SetInformationJobObject},
            Threading::{OpenProcess, PROCESS_SET_QUOTA, PROCESS_TERMINATE},
        }};
        unsafe {
            let job = CreateJobObjectW(std::ptr::null(), std::ptr::null());
            ensure!(!job.is_null(), "Could not create session job.");
            let guard = Self(job);
            let mut info: JOBOBJECT_EXTENDED_LIMIT_INFORMATION = std::mem::zeroed();
            info.BasicLimitInformation.LimitFlags = JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE;
            ensure!(SetInformationJobObject(job, JobObjectExtendedLimitInformation,
                (&raw const info).cast(), std::mem::size_of_val(&info) as u32) != 0, "Could not configure session job.");
            let process = OpenProcess(PROCESS_SET_QUOTA | PROCESS_TERMINATE, 0, pid);
            ensure!(!process.is_null(), "Could not open Claude Code process.");
            let ok = AssignProcessToJobObject(job, process);
            CloseHandle(process);
            ensure!(ok != 0, "Could not attach Claude Code to its session job.");
            Ok(guard)
        }
    }
}
fn read_json(path: &Path) -> Result<V> { Ok(serde_json::from_slice(&fs::read(path)?)?) }
fn runtime(dir: &Path, marker: &str, field: &str) -> Option<PathBuf> {
    let v = read_json(&dir.join(marker)).ok()?;
    let value = if field == "args" { v[field][0].as_str()? } else { v[field].as_str()? };
    let p = PathBuf::from(value).canonicalize().ok()?;
    let root = dir.join(".venv").canonicalize().ok()?;
    (p.starts_with(root) && p.is_file()).then_some(p)
}
fn rect(bounds: Bounds<Pixels>) -> Rect {
    Rect {
        position: LogicalPosition::new(f64::from(bounds.origin.x), f64::from(bounds.origin.y)).into(),
        size: LogicalSize::new(f64::from(bounds.size.width), f64::from(bounds.size.height)).into(),
    }
}
fn selected(s: &State) -> bool {
    s.page == Page::Chat && s.machine["kind"] == "local" && s.data("claude-terminal") == true
}
fn visible(s: &State) -> bool {
    selected(s) && s.panel == Panel::Closed && s.modal.is_none() && !s.menu
}
fn shell_config(profile: &Path, folder: &Path, dsh_mode: &str) -> Result<PathBuf> {
    let dir = profile.join("agent").join("claude");
    let web = profile.join("agent").join("web");
    fs::create_dir_all(&dir)?;
    fs::write(dir.join("web_mcp.py"), MCP)?;
    fs::write(dir.join("web_helper.py"), WEB)?;
    let licenses = profile.join("licenses");
    fs::create_dir_all(&licenses)?;
    fs::write(licenses.join("xterm-LICENSES.txt"), LICENSES)?;
    let mut servers = json!({});
    if web.join("enabled").is_file() {
        let py = web.join(".venv").join("Scripts").join("python.exe");
        ensure!(py.is_file(), "Enable or repair Basalt Web before starting Claude Code.");
        servers["basalt_web"] = json!({"type":"stdio","command":py,"args":["-I","-X","utf8",dir.join("web_mcp.py")]});
    }
    if dsh_mode != "off" {
        let exe = runtime(&dir, "dsh-runtime.json", "args").context("Install DeepSeek Computer Use first.")?;
        let data = read_json(&dir.join("dsh-runtime.json"))?;
        let mut args = data["args"].as_array().context("Invalid DeepSeek runtime")?.iter().skip(1).cloned().collect::<Vec<_>>();
        args.extend([json!("--profile"),json!("cua-mcp")]);
        servers["dsh_cua"] = json!({"type":"stdio","command":exe,"args":args,
          "env":{"DSH_HOME":dir.join("dsh-home"),"DSH_CUA_CONSENT":dsh_mode,"DSH_CUA_WORKSPACE":folder},
          "timeout":600000,"alwaysLoad":true});
    }
    let path = dir.join("mcp.json");
    fs::write(&path, serde_json::to_vec_pretty(&json!({"mcpServers":servers}))?)?;
    Ok(path)
}
fn launch(profile: &Path, model: String, folder: PathBuf, mode: &str, dsh: &str, bounds: Bounds<Pixels>, window: &Window) -> Result<Session> {
    ensure!(folder.is_dir(), "Choose an existing project folder.");
    ensure!(!model.is_empty(), "Start the local engine and load a model.");
    let dir = profile.join("agent").join("claude");
    let exe = runtime(&dir,"claude-runtime.json","exe").context("Install Claude Code in Basalt first.")?;
    let mgr = read_json(&profile.join("manager").join("manager.json"))?;
    let shared = mgr["share_api"] == true;
    let port = if shared { mgr["share_port"].as_u64().context("Shared API port missing")? } else { mgr["engine_port"].as_u64().unwrap_or(18080) };
    let key = if shared && mgr["share_key"] == false { "basalt-local".to_owned() } else {
        let key = fs::read_to_string(profile.join("manager").join("engine.key")).context("Local engine key is missing. Restart the engine.")?;
        ensure!(!key.trim().is_empty(), "Local engine key is empty.");
        key.trim().to_owned()
    };
    ensure!((1024..=65535).contains(&port), "Invalid local engine port.");
    let endpoint = format!("http://127.0.0.1:{port}");
    // Only the local engine is selected here. The selected folder is Claude's cwd, not a sandbox.
    let config = dir.join("config");
    fs::create_dir_all(&config)?;
    let mcp = shell_config(profile, &folder, dsh)?;
    let mut command = CommandBuilder::new(exe);
    command.cwd(&folder);
    // Do not inherit a subscription, cloud model, corporate endpoint or provider overrides.
    for (key, _) in std::env::vars_os() {
        let k = key.to_string_lossy().to_ascii_uppercase();
        if k.starts_with("ANTHROPIC_") || k.starts_with("CLAUDE_CODE_") || k.starts_with("AWS_") ||
            k.starts_with("GOOGLE_") || k.starts_with("AZURE_") || k == "CLAUDE_CONFIG_DIR" {
            command.env_remove(key);
        }
    }
    command.env("ANTHROPIC_BASE_URL", endpoint);
    command.env("ANTHROPIC_AUTH_TOKEN", key);
    command.env("ANTHROPIC_MODEL", &model);
    for role in ["OPUS", "SONNET", "HAIKU"] {
        command.env(format!("ANTHROPIC_DEFAULT_{role}_MODEL"), &model);
    }
    command.env("CLAUDE_CONFIG_DIR", config);
    command.env("CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC", "1");
    command.env("DISABLE_AUTOUPDATER", "1");
    command.env("DISABLE_TELEMETRY", "1");
    command.env("NO_PROXY", "127.0.0.1,localhost");
    command.env("TERM", "xterm-256color");
    command.env("COLORTERM", "truecolor");
    command.env("MCP_TIMEOUT", "120000");
    command.env("MCP_TOOL_TIMEOUT", "600000");
    command.args(["--model", &model, "--permission-mode", mode, "--strict-mcp-config", "--mcp-config"]);
    command.arg(mcp);
    command.args(["--setting-sources", "user", "--disallowedTools", "WebSearch", "WebFetch"]);
    let pair = native_pty_system().openpty(SIZE)?;
    let mut child = pair.slave.spawn_command(command)?;
    drop(pair.slave);
    let Some(pid) = child.process_id() else {
        let _ = child.kill();
        bail!("Claude Code did not provide a process ID.");
    };
    let job = match ProcessJob::bind(pid) {
        Ok(j) => j,
        Err(e) => { let _ = child.kill(); return Err(e); }
    };
    let mut reader = pair.master.try_clone_reader()?;
    let writer = pair.master.take_writer()?;
    let io = Arc::new(Mutex::new(Io { master: pair.master, writer }));
    let ready = Arc::new(AtomicBool::new(false));
    let eof = Arc::new(AtomicBool::new(false));
    let output = Arc::new(Mutex::new(VecDeque::<Vec<u8>>::new()));
    let ipc_ready = ready.clone();
    let view = WebViewBuilder::new()
        .with_html(HTML)
        .with_bounds(rect(bounds))
        .with_navigation_handler(|url| url == "about:blank")
        .with_ipc_handler(move |req| {
            let body = req.body();
            if body.len() > 262144 { return; }
            let Ok(v) = serde_json::from_str::<V>(body) else { return };
            let mut locked = match io.lock() { Ok(v) => v, Err(_) => return };
            match v["kind"].as_str() {
                Some("ready") => ipc_ready.store(true, Ordering::Release),
                Some("input") => if let Some(data) = v["data"].as_str() {
                    let _ = locked.writer.write_all(data.as_bytes()); let _ = locked.writer.flush();
                },
                Some("binary") => if let Some(data) = v["data"].as_array() {
                    let bytes = data.iter().filter_map(|v| v.as_u64().and_then(|v| u8::try_from(v).ok())).collect::<Vec<_>>();
                    let _ = locked.writer.write_all(&bytes); let _ = locked.writer.flush();
                },
                Some("resize") => {
                    let rows = v["rows"].as_u64().unwrap_or(35).clamp(2, 300) as u16;
                    let cols = v["cols"].as_u64().unwrap_or(100).clamp(10, 500) as u16;
                    let _ = locked.master.resize(PtySize { rows, cols, pixel_width:0, pixel_height:0 });
                },
                _ => {}
            }
        }).build_as_child(window).map_err(|e|anyhow::anyhow!("Embedded terminal failed: {e}"))?;
    let q = output.clone();
    let done = eof.clone();
    std::thread::spawn(move || {
        let mut buf = [0u8; 8192];
        loop {
            let n = match reader.read(&mut buf) { Ok(0) | Err(_) => break, Ok(n) => n };
            if let Ok(mut q) = q.lock() {
                // Bounded scrollback transport (xterm has its own scrollback).
                if q.len() >= 512 { q.pop_front(); }
                q.push_back(buf[..n].to_vec());
            } else { break; }
        }
        done.store(true, Ordering::Release);
    });
    Ok(Session {view,child,output,ready,eof,model,folder,_job:job})
}
fn install(s: &mut State, kind: &'static str) {
    if s.data("claude-installing") == true { return; }
    s.cache.insert("claude-installing".into(), json!(true));
    s.request("hybrid:install",json!([kind]), |s,r| {
        s.cache.insert("claude-installing".into(),json!(false));
        match r {
            Ok(_) => { s.cache.insert("claude-install-status".into(), json!("Installed. Start a session when ready.")); },
            Err(e) => { s.cache.insert("claude-install-status".into(), json!(e)); }
        }
    });
}
impl Desktop {
    pub fn reconcile_claude(&mut self) {
        let mut state = self.claude.borrow_mut();
        if self.s.machine["kind"] != "local" || state.session.as_ref().is_some_and(|s| s.model != self.s.chat_model() ||
            s.folder != PathBuf::from(text(&self.s.chat.folder["path"]))) {
            self.s.cache.insert("claude-run".into(),json!(false));
            self.s.cache.insert("claude-cua".into(),json!("off"));
        }
        if self.s.data("claude-run") != true {
            state.session = None;
            state.error.clear();
        }
        if let Some(session) = &state.session {
            let _ = session.view.set_visible(visible(&self.s));
        }
    }
    pub fn claude_area(&self, cx: &Cx) -> Div {
        use shell::{button, control, SOFT};
        let s = &self.s;
        let slot = self.claude.clone();
        let profile = basalt_desktop::host::profile();
        let dir = profile.as_ref().map(|p| p.join("agent").join("claude"));
        let installed = dir.as_ref().and_then(|d| runtime(d,"claude-runtime.json","exe")).is_some();
        let cua = dir.as_ref().and_then(|d| runtime(d,"dsh-runtime.json","args")).is_some();
        let running = s.data("claude-run") == true;
        let busy = s.data("claude-installing") == true;
        let mode = if s.data("claude-auto-edits") == true { "acceptEdits" } else { "default" };
        let dsh = match s.data("claude-cua").as_str() { Some("elicit") if cua => "elicit", Some("allow") if cua => "allow", _ => "off" };
        let model = s.chat_model().to_owned();
        let folder = PathBuf::from(text(&s.chat.folder["path"]));
        let error = slot.borrow().error.clone();
        let ready = installed && !model.is_empty() && folder.is_dir() && !busy;
        let mut area = col().flex_1().min_h_0().min_w_0();
        area = area.child(row().gap(px(8.)).p(px(8.)).border_b_1().border_color(rgb(LINE))
            .child(label("Claude Code · local engine", 14., FG).flex_1())
            .when(running, |d| d.child(button(cx,"Stop session",|s| {s.cache.insert("claude-run".into(),json!(false)); s.cache.insert("claude-cua".into(),json!("off"));})))
            .when(running && !error.is_empty(), |d| d.child(label(error,12.,shell::RED))));
        if !running {
            return area.child(col().p(px(24.)).gap(px(12.))
                .child(label("Original Claude Code, running inside Basalt.",16.,FG))
                .child(label("Uses the selected local model. Permissions follow Claude Code. The project is its working directory, not an OS sandbox.",13.,SOFT))
                .child(label(format!("Model: {} · Project: {}", if model.is_empty() {"not loaded"} else {&model},folder.display()),13.,SOFT))
                .when(busy, |d| d.child(label("Downloading official runtime. See profile/agent/claude/setup.log.",13.,SOFT)))
                .child(label(text(s.data("claude-install-status")).to_owned(),13.,SOFT))
                .when(!installed && !busy, |d| d.child(button(cx,"Install original Claude Code",|s|install(s,"claude"))))
                .when(!cua && !busy, |d| d.child(button(cx,"Install DeepSeek Computer Use (optional)",|s|install(s,"dsh"))))
                .when(installed, |d| d.child(action(cx,"hybrid-edits",control("",if mode=="default" {"Permissions: Ask for changes"} else {"Permissions: Automatically accept edits"}), |s| {
                    let next = s.data("claude-auto-edits") != true; s.cache.insert("claude-auto-edits".into(),json!(next));
                })))
                .when(cua, |d| d.child(action(cx,"hybrid-cua",control("",match dsh {"elicit"=>"Computer Use: Ask for app access","allow"=>"Computer Use: Allow app access for this session",_=>"Computer Use: Off"}), |s| {
                    let next = match s.data("claude-cua").as_str() {Some("elicit")=>"allow",Some("allow")=>"off",_=>"elicit"};
                    s.cache.insert("claude-cua".into(),json!(next));
                })))
                .when(dsh=="allow", |d| d.child(label("Automatic app access is powerful. Enable only for a trusted task. Claude's own tool permissions still apply.",13.,shell::WARN)))
                .child(label("Web tools follow the Basalt Web setting. Restart this session after changing Web settings.",13.,SOFT))
                .when(ready, |d| d.child(button(cx,"Start session",|s| {s.cache.insert("claude-run".into(),json!(true));})))
                .when(!ready && installed && !busy, |d| d.child(label("Choose a project folder and start the local engine first.",13.,SOFT))));
        }
        if !visible(s) || profile.is_none() {
            return area.child(label("Close the panel or dialog to return to the terminal.",14.,SOFT));
        }
        let profile = profile.unwrap();
        area.child(canvas(|_,_,_| (), move |bounds,_,window,_| {
            let mut state = slot.borrow_mut();
            if state.session.is_none() && state.error.is_empty() {
                match launch(&profile, model, folder, mode, dsh, bounds, window) {
                    Ok(session) => state.session=Some(session),
                    Err(e) => state.error=format!("{e:#}"),
                }
            }
            if let Some(session) = state.session.as_ref() {
                let _ = session.view.set_bounds(rect(bounds));
                let _ = session.view.set_visible(true);
                if session.ready.load(Ordering::Acquire) {
                    let bytes = if let Ok(mut q) = session.output.lock() {
                        let mut out=Vec::new();
                        while out.len() < 65536 && !q.is_empty() { out.extend(q.pop_front().unwrap()); }
                        out
                    } else { Vec::new() };
                    if !bytes.is_empty() {
                        let b64=base64::engine::general_purpose::STANDARD.encode(bytes);
                        let _=session.view.evaluate_script(&format!("window.basaltWrite({})",json!(b64)));
                    }
                }
                // Keep the terminal displayed when Claude exits until the user stops the session.
                let _ = session.eof.load(Ordering::Acquire);
            }
            window.request_animation_frame();
        }).flex_1().min_h_0().w_full())
    }
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn hybrid_conpty_smoke() {
        let pair=native_pty_system().openpty(SIZE).unwrap();
        let mut cmd=CommandBuilder::new("cmd.exe");
        cmd.args(["/d","/c","echo BASALT_TERMINAL_OK"]);
        let mut child=pair.slave.spawn_command(cmd).unwrap();
        drop(pair.slave);
        let mut reader=pair.master.try_clone_reader().unwrap();
        let mut out=Vec::new();
        // Read with a bounded wait even if ConPTY fails to signal EOF.
        let (tx,rx)=std::sync::mpsc::channel();
        std::thread::spawn(move || {
            let mut b=[0u8;1024];
            while let Ok(n)=reader.read(&mut b) {
                if n==0 {break}
                out.extend_from_slice(&b[..n]);
                if String::from_utf8_lossy(&out).contains("BASALT_TERMINAL_OK") {let _=tx.send(true);return;}
            }
            let _=tx.send(false);
        });
        let result=rx.recv_timeout(std::time::Duration::from_secs(10)).unwrap_or(false);
        let _=child.kill();
        assert!(result);
    }
}
