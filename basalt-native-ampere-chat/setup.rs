
// Hybrid runtime downloads are explicit user actions. No accounts, GitHub CLI, or API keys required.
static HYBRID_GATE: tokio::sync::Mutex<()> = tokio::sync::Mutex::const_new(());
const CLAUDE_PROBE: &str = r#"
import importlib.metadata as md
import json,pathlib,subprocess
import claude_agent_sdk
p=pathlib.Path(claude_agent_sdk.__file__).resolve().parent/'_bundled'/'claude.exe'
assert p.is_file(), 'Official Windows Claude Code executable is missing'
v=subprocess.run([str(p),'--version'],capture_output=True,text=True,timeout=30,creationflags=0x08000000)
assert v.returncode==0, v.stderr
print(v.stdout)
pathlib.Path('claude-runtime.json').write_text(json.dumps({'exe':str(p),'sdk':md.version('claude-agent-sdk')}),encoding='utf-8')
"#;
const DSH_PROBE: &str = r#"
import json,pathlib,subprocess
from deepseek_harness_runtime import resolve_bundled_launch_args
args = [str(x) for x in resolve_bundled_launch_args()]
assert args and pathlib.Path(args[0]).is_file(), 'DeepSeek runtime executable missing'
v=subprocess.run(args+['--version'],capture_output=True,text=True,timeout=30,creationflags=0x08000000)
assert v.returncode==0, v.stderr
print(v.stdout)
pathlib.Path('dsh-runtime.json').write_text(json.dumps({'args':args}),encoding='utf-8')
"#;
pub(super) async fn hybrid_install(profile: &Path, kind: &str) -> Result<Value> {
    let _guard = HYBRID_GATE.try_lock().map_err(|_| anyhow::anyhow!("Another harness installation is running."))?;
    let (pkg, probe, marker) = match kind {
        "claude" => ("claude-agent-sdk==0.2.175", CLAUDE_PROBE, "claude-runtime.json"),
        "dsh" => ("deepseek-harness-sdk==0.3.0rc2", DSH_PROBE, "dsh-runtime.json"),
        _ => bail!("Unknown harness"),
    };
    let dir = profile.join("agent").join("claude");
    fs::create_dir_all(&dir)?;
    fs::write(dir.join("setup.log"), format!("Installing {pkg} from the official public Python package index\n"))?;
    let _ = fs::remove_file(dir.join(marker));
    let uv = extract_uv(&dir)?;
    let py = python(&dir);
    if !py.is_file() {
        let args: Vec<OsString> = ["venv","--python","3.12","--clear"].into_iter().map(OsString::from)
            .chain(std::iter::once(dir.join(".venv").into_os_string())).collect();
        run(&dir,&uv,args,"Prepare private Python environment",false,360).await?;
    }
    let args: Vec<OsString> = ["pip","install","--python"].into_iter().map(OsString::from)
        .chain(std::iter::once(py.as_os_str().to_owned()))
        .chain(["--link-mode","copy","--index-url","https://pypi.org/simple",pkg].into_iter().map(OsString::from)).collect();
    run(&dir,&uv,args,"Download official harness runtime",false,600).await?;
    if let Err(e) = run(&dir,&py,["-I","-X","utf8","-c",probe],"Check harness runtime",false,60).await {
        let _ = fs::remove_file(dir.join(marker));
        bail!("Harness runtime check failed. See profile/agent/claude/setup.log: {e}");
    }
    Ok(json!({"installed":kind}))
}
