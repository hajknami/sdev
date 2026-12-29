//! Private stdio bridge for the actual Claude Agent SDK. No HTTP listener, WebView or terminal emulator.
use super::*;
use std::{fs, path::{Path, PathBuf}};
use tokio::io::{AsyncBufReadExt, AsyncWriteExt, BufReader};
use tokio::process::ChildStdin;

const BRIDGE: &str = include_str!(concat!(env!("CARGO_MANIFEST_DIR"), "/bundle/hybrid/agent_bridge.py"));
const MCP: &str = include_str!(concat!(env!("CARGO_MANIFEST_DIR"), "/bundle/hybrid/web_mcp.py"));
const WEB: &str = include_str!(concat!(env!("CARGO_MANIFEST_DIR"), "/bundle/hybrid/web_helper.py"));

pub(super) struct Running {
    id: u64,
    child: Child,
    input: ChildStdin,
    #[cfg(windows)]
    _job: Job,
}
#[cfg(windows)]
struct Job(windows_sys::Win32::Foundation::HANDLE);
#[cfg(windows)]
unsafe impl Send for Job {}
#[cfg(windows)]
impl Drop for Job {
    fn drop(&mut self) { unsafe { windows_sys::Win32::Foundation::CloseHandle(self.0); } }
}
#[cfg(windows)]
impl Job {
    fn bind(child: &Child) -> Result<Self> {
        use windows_sys::Win32::System::JobObjects::{AssignProcessToJobObject,CreateJobObjectW,JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE,JOBOBJECT_EXTENDED_LIMIT_INFORMATION,JobObjectExtendedLimitInformation,SetInformationJobObject};
        let process = child.raw_handle().context("SDK process handle missing.")?;
        unsafe {
            let handle = CreateJobObjectW(std::ptr::null(),std::ptr::null());
            ensure!(!handle.is_null(), "Could not create session job.");
            let job = Self(handle);
            let mut info: JOBOBJECT_EXTENDED_LIMIT_INFORMATION = std::mem::zeroed();
            info.BasicLimitInformation.LimitFlags = JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE;
            ensure!(SetInformationJobObject(handle,JobObjectExtendedLimitInformation,(&raw const info).cast(),std::mem::size_of_val(&info) as u32)!=0, "Could not configure session job.");
            ensure!(AssignProcessToJobObject(handle,process as _ )!=0, "Could not bind SDK to its session job.");
            Ok(job)
        }
    }
}
fn read_json(path: &Path) -> Result<V> {
    Ok(serde_json::from_slice(&fs::read(path)?)?)
}
fn runtime(dir: &Path, marker: &str, field: &str) -> Result<PathBuf> {
    let v = read_json(&dir.join(marker))?;
    let value = if field == "args" { v[field][0].as_str() } else { v[field].as_str() }.context("Runtime not installed.")?;
    let p = PathBuf::from(value);
    ensure!(p.is_file() && p.canonicalize()?.starts_with(dir.join(".venv").canonicalize()?), "Invalid runtime path.");
    Ok(p)
}
fn config(profile: &Path, request: &V) -> Result<(PathBuf, PathBuf, String, String)> {
    let folder = PathBuf::from(text(&request["folder"]));
    ensure!(folder.is_absolute() && folder.is_dir(), "Select an existing local project folder.");
    let model = text(&request["model"]);
    ensure!(!model.is_empty() && model.len() < 1024, "Load a local model.");
    let mode = text(&request["mode"]);
    ensure!(matches!(mode, "default" | "acceptEdits" | "bypassPermissions"), "Invalid permission mode.");
    let cua = text(&request["cua"]);
    ensure!(matches!(cua, "off" | "ask" | "auto"), "Invalid computer-control mode.");
    let dir = profile.join("agent").join("claude");
    let cli = runtime(&dir, "claude-runtime.json", "exe").context("Install Claude Code first.")?;
    let py = dir.join(".venv").join("Scripts").join("python.exe");
    ensure!(py.is_file(), "The private SDK environment is missing.");
    let mgr = read_json(&profile.join("manager").join("manager.json"))?;
    let shared = mgr["share_api"] == true;
    let port = if shared { mgr["share_port"].as_u64().context("Shared API port missing")? } else { mgr["engine_port"].as_u64().unwrap_or(18080) };
    ensure!((1024..=65535).contains(&port), "Invalid local engine port.");
    let key = if shared && mgr["share_key"] == false { "basalt-local".to_owned() } else {
        let key = fs::read_to_string(profile.join("manager").join("engine.key")).context("Local engine key is missing. Restart the engine.")?;
        ensure!(!key.trim().is_empty(), "Local engine key is empty.");
        key.trim().to_owned()
    };
    fs::create_dir_all(dir.join("config"))?;
    fs::write(dir.join("agent_bridge.py"), BRIDGE)?;
    fs::write(dir.join("web_mcp.py"), MCP)?;
    fs::write(dir.join("web_helper.py"), WEB)?;
    let mut mcp = json!({});
    let web = profile.join("agent").join("web");
    if web.join("enabled").is_file() {
        let web_py = web.join(".venv").join("Scripts").join("python.exe");
        ensure!(web_py.is_file(), "Repair Basalt Web before starting the agent.");
        mcp["basalt_web"] = json!({"type":"stdio","command":web_py,"args":["-I","-X","utf8",dir.join("web_mcp.py")]});
    }
    if cua != "off" {
        let dsh = runtime(&dir, "dsh-runtime.json", "args").context("Install DeepSeek Computer Use first.")?;
        let data = read_json(&dir.join("dsh-runtime.json"))?;
        let mut args = data["args"].as_array().context("Invalid DeepSeek runtime")?.iter().skip(1).cloned().collect::<Vec<_>>();
        args.extend([json!("--profile"),json!("cua-mcp")]);
        // The Agent SDK gate asks on each CUA program in manual mode. Server
        // per-app elicitation is not reliably supported by headless SDK clients.
        mcp["dsh_cua"] = json!({"type":"stdio","command":dsh,"args":args,
          "env":{"DSH_HOME":dir.join("dsh-home"),"DSH_CUA_CONSENT":"allow","DSH_CUA_WORKSPACE":folder}});
    }
    let path = dir.join("session-config.json");
    // Credentials are injected into the child environment, never written into this config.
    fs::write(&path, serde_json::to_vec_pretty(&json!({
        "cli":cli,"folder":folder,"model":model,"mode":mode,"cua":cua,"mcp":mcp
    }))?)?;
    Ok((py,path,format!("http://127.0.0.1:{port}"),key))
}

impl Host {
    pub(super) async fn hybrid_start(&self, args: &V) -> Result<V> {
        ensure!(!self.removing(), "Basalt is closing.");
        ensure!(self.store.lock().await.current()["kind"] == "local", "Claude chat needs the local engine.");
        let id = args["id"].as_u64().context("Invalid session id.")?;
        let mut slot = self.hybrid.lock().await;
        ensure!(id > self.hybrid_stopped.load(std::sync::atomic::Ordering::SeqCst) && !self.removing(), "Session was cancelled.");
        if let Some(old) = slot.as_mut() {
            ensure!(old.child.try_wait()?.is_some(), "End the previous Claude session first.");
        }
        *slot = None;
        let (py, config_path, endpoint, key) = config(&self.profile, args)?;
        let dir = config_path.parent().context("Missing SDK directory.")?.to_owned();
        let log = fs::File::create(dir.join("agent-stderr.log"))?;
        let mut cmd = process::command(&py);
        cmd.args(["-I","-X","utf8"]).arg(dir.join("agent_bridge.py")).arg(&config_path)
           .current_dir(&dir)
           .stdin(Stdio::piped()).stdout(Stdio::piped()).stderr(Stdio::from(log));
        // Prevent inherited provider overrides or subscriptions from rerouting the agent.
        for (k, _) in std::env::vars_os() {
            let name = k.to_string_lossy().to_ascii_uppercase();
            if name.starts_with("ANTHROPIC_") || name.starts_with("CLAUDE_CODE_") ||
                name.starts_with("AWS_") || name.starts_with("GOOGLE_") || name.starts_with("AZURE_") ||
                name == "CLAUDE_CONFIG_DIR" {
                cmd.env_remove(k);
            }
        }
        cmd.env("ANTHROPIC_BASE_URL", endpoint)
           .env("ANTHROPIC_AUTH_TOKEN", key)
           .env("ANTHROPIC_MODEL",text(&args["model"]))
           .env("CLAUDE_CONFIG_DIR",dir.join("config"))
           .env("CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC","1")
           .env("DISABLE_AUTOUPDATER","1").env("DISABLE_TELEMETRY","1")
           .env("NO_PROXY","127.0.0.1,localhost")
           .env("ENABLE_TOOL_SEARCH","false").env("PYTHONUTF8","1").env("MCP_TIMEOUT","120000").env("MCP_TOOL_TIMEOUT","600000");
        for role in ["OPUS", "SONNET", "HAIKU"] {
            cmd.env(format!("ANTHROPIC_DEFAULT_{role}_MODEL"),text(&args["model"]));
        }
        let mut child = cmd.spawn().context("Unable to start the Claude Agent SDK.")?;
        #[cfg(windows)]
        let job=Job::bind(&child)?;
        #[cfg(not(windows))]
        process::bind(&child);
        let input = child.stdin.take().context("SDK input missing.")?;
        let stdout = child.stdout.take().context("SDK output missing.")?;
        let out = self.out.clone();
        tokio::spawn(async move {
            let mut lines = BufReader::new(stdout).lines();
            while let Ok(Some(line)) = lines.next_line().await {
                if line.len() > 2_000_000 { continue; }
                if let Ok(event) = serde_json::from_str::<V>(&line) {
                    if push(&out,"hybrid:event",json!({"id":id,"event":event})).await.is_err() { break; }
                }
            }
            let _ = push(&out,"hybrid:event",json!({"id":id,"event":{"type":"closed"}})).await;
        });
        *slot = Some(Running {id,child,input,#[cfg(windows)] _job:job});
        Ok(json!({"id":id}))
    }
    pub(super) async fn hybrid_send(&self, args: &V) -> Result<V> {
        let id = args["id"].as_u64().context("Invalid session id.")?;
        let event = &args["event"];
        ensure!(matches!(text(&event["type"]), "query" | "permission" | "interrupt"), "Unknown SDK command.");
        let mut bytes = serde_json::to_vec(event)?;
        ensure!(bytes.len() <= 1_600_000, "SDK message too large.");
        bytes.push(b'\n');
        let mut slot = self.hybrid.lock().await;
        let running = slot.as_mut().filter(|s| s.id == id).context("Claude session has ended.")?;
        tokio::time::timeout(Duration::from_secs(5), running.input.write_all(&bytes)).await??;
        Ok(V::Null)
    }
    pub(super) async fn hybrid_stop(&self, id: Option<u64>) -> Result<V> {
        if let Some(id) = id { self.hybrid_stopped.fetch_max(id,std::sync::atomic::Ordering::SeqCst); }
        let mut slot = self.hybrid.lock().await;
        if slot.as_ref().is_some_and(|s| id.is_none() || Some(s.id) == id) {
            if let Some(mut old) = slot.take() {
                let _ = old.child.kill().await;
            }
        }
        Ok(V::Null)
    }
}
