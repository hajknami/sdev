"""Apply the hybrid overlay after the four validated OneFile patches."""
from pathlib import Path
import shutil
import sys

root=Path(sys.argv[1])
src=Path(__file__).parent
def edit(path, old, new):
    p=root/path
    s=p.read_text(encoding="utf-8")
    if s.count(old)!=1:
        raise RuntimeError(f"{path}: expected exactly one anchor, found {s.count(old)}: {old[:80]}")
    p.write_text(s.replace(old,new), encoding="utf-8", newline="\n")

edit("desktop/Cargo.toml",
     "[target.'cfg(windows)'.dependencies]\n",
     "[target.'cfg(windows)'.dependencies]\nportable-pty = \"=0.9.0\"\nwry = { version = \"0.53\", default-features = false }\n")
edit("desktop/Cargo.toml", '"Win32_System_JobObjects", "Win32_Security"', '"Win32_System_JobObjects", "Win32_System_Threading", "Win32_Security"')
edit("desktop/src/ui/mod.rs","mod caption;","mod caption;\n#[cfg(windows)]\nmod claude_terminal;")
edit("desktop/src/ui/mod.rs","pub(crate) struct Desktop {","pub(crate) struct Desktop {\n    #[cfg(windows)]\n    claude: claude_terminal::Slot,")
edit("desktop/src/ui/mod.rs","            preview: Default::default(),","            preview: Default::default(),\n            #[cfg(windows)]\n            claude: Default::default(),")
edit("desktop/src/ui/mod.rs","        self.reconcile_preview();","        self.reconcile_preview();\n        #[cfg(windows)]\n        self.reconcile_claude();")
edit("desktop/src/ui/shell.rs",
     "        let body = if s.page == Chat { self.conversation(false, window, cx) } else { self.server_page(window, cx) };",
     '''        #[cfg(windows)]
        let bar = bar.when(s.page == Chat && s.machine["kind"] == "local", |d| {
            d.child(action(cx, "claude-harness", control("", if s.data("claude-terminal") == true {"Basalt chat"} else {"Claude Code"}), |s| {
                let on = s.data("claude-terminal") != true;
                s.cache.insert("claude-terminal".into(), json!(on));
                s.panel = Panel::Closed;
                s.modal = None;
                s.menu = false;
            }).occlude())
        });
        let body = if s.page == Chat { self.conversation(false, window, cx) } else { self.server_page(window, cx) };
        #[cfg(windows)]
        let body = if s.page == Chat && s.machine["kind"] == "local" && s.data("claude-terminal") == true {
            self.claude_area(cx)
        } else { body };''')
# The toggle must sit before the native Windows caption buttons (not behind them).
edit("desktop/src/ui/shell.rs",
     "            .when(cfg!(windows) || linux_csd(window), |d| {\n                d.child(caption::divider()).child(caption::buttons(window.is_maximized(), 52.))\n            });\n        #[cfg(windows)]\n        let bar = bar.when",
     "            ;\n        #[cfg(windows)]\n        let bar = bar.when")
edit("desktop/src/ui/shell.rs",
     "            }).occlude())\n        });\n        let body",
     "            }).occlude())\n        });\n        let bar = bar.when(cfg!(windows) || linux_csd(window), |d| {\n            d.child(caption::divider()).child(caption::buttons(window.is_maximized(), 52.))\n        });\n        let body")
edit("desktop/src/host/mod.rs", '            "web:status" => Ok(web_setup::status(&self.profile)),',
     '            "hybrid:install" => web_setup::hybrid_install(&self.profile, args[0].as_str().context("Expected harness name.")?).await,\n            "web:status" => Ok(web_setup::status(&self.profile)),')
edit("desktop/src/host/mod.rs","pub fn portable_notices",'''pub fn install_hybrid_cli(profile: &std::path::Path, kind: &str) -> Result<()> {
    let rt = tokio::runtime::Builder::new_multi_thread().enable_all().build()?;
    rt.block_on(web_setup::hybrid_install(profile,kind))?;
    Ok(())
}
pub fn portable_notices''')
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
shutil.copyfile(src/"claude_terminal.rs",root/"desktop/src/ui/claude_terminal.rs")
bundle=root/"desktop/bundle/hybrid"
bundle.mkdir(parents=True,exist_ok=True)
shutil.copyfile(src/"web_mcp.py",bundle/"web_mcp.py")
shutil.copyfile(src.parent/"basalt-native-ampere-onefile/web_helper.py",bundle/"web_helper.py")
