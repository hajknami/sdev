"""Bundle generic, MIT-licensed xterm.js with the exact selected package versions."""
from pathlib import Path
import hashlib
import tarfile
import sys
src=Path(__file__).parent
bundle=Path(sys.argv[1])
archives=Path(sys.argv[2])
def read(name, member):
    p=archives/name
    print(name, "SHA256",hashlib.sha256(p.read_bytes()).hexdigest())
    with tarfile.open(p,"r:gz") as t:
        f=t.extractfile("package/"+member)
        if f is None: raise ValueError(f"{name}: missing {member}")
        return f.read().decode("utf-8")
html=(src/"terminal.html").read_text(encoding="utf-8")
xterm="xterm-xterm-5.5.0.tgz"
fit="xterm-addon-fit-0.10.0.tgz"
def js(s):
    # Do not let a literal closing script tag leave the HTML script-content context.
    return s.replace("</script","<\\/script")
html=html.replace("__XTERM_CSS__",read(xterm,"css/xterm.css")).replace("__XTERM_JS__",js(read(xterm,"lib/xterm.js"))).replace("__FIT_JS__",js(read(fit,"lib/addon-fit.js")))
bundle.mkdir(parents=True,exist_ok=True)
(bundle/"terminal.html").write_text(html,encoding="utf-8")
(bundle/"terminal-licenses.txt").write_text("xterm.js 5.5.0\n"+read(xterm,"LICENSE")+"\n@xterm/addon-fit 0.10.0\n"+read(fit,"LICENSE"),encoding="utf-8")
