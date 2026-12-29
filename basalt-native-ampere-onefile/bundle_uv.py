"""Embed the official, hash-pinned Windows x64 uv wheel in the Desktop build."""
import hashlib
from pathlib import Path, PurePosixPath
import subprocess
import sys
import tempfile
import zipfile

VERSION = "0.9.21"
WHEEL_SHA256 = "64a7bb0e4e6a4c2d98c2d55f42aead7c2df0ceb17d5911d1a42b76228cab4525"
out = Path(sys.argv[1]).resolve()
out.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory() as temp:
    subprocess.run([sys.executable, "-m", "pip", "download", "--no-deps", "--only-binary=:all:",
                    "--platform", "win_amd64", "--index-url", "https://pypi.org/simple",
                    "--dest", temp, f"uv=={VERSION}"], check=True)
    wheels = list(Path(temp).glob("uv-*-win_amd64.whl"))
    assert len(wheels) == 1, wheels
    wheel = wheels[0]
    assert hashlib.sha256(wheel.read_bytes()).hexdigest() == WHEEL_SHA256, "uv wheel identity mismatch"
    with zipfile.ZipFile(wheel) as z:
        names = [name for name in z.namelist() if PurePosixPath(name).name == "uv.exe"]
        assert len(names) == 1, names
        exe = z.read(names[0])
        assert exe[:2] == b"MZ"
        (out / "uv.exe").write_bytes(exe)
        licenses = [name for name in z.namelist() if "license" in PurePosixPath(name).name.lower()
                    and not name.endswith("/")]
        assert licenses, "uv copyright and license notices missing"
        (out / "UV-LICENSES.txt").write_bytes(b"uv 0.9.21 (Astral Software Inc.)\n\n" + b"\n\n".join(z.read(n) for n in licenses))
        print("Verified official uv wheel, embedded executable:", len(exe), "bytes")
