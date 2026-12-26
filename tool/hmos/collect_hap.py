"""Collect the real unsigned release HAP, never a placeholder or debug build."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import struct
import sys
import zipfile

stage, output = map(Path, sys.argv[1:])
roots = (stage / "build/ohos/hap", stage / "ohos/entry/build/default/outputs/default")
candidates = [p for directory in roots for p in directory.glob("entry-default-unsigned.hap")]
if not candidates:
    raise SystemExit("No unsigned entry HAP at the expected Flutter/Hvigor output paths")
source = candidates[0]
with zipfile.ZipFile(source) as archive:
    names = archive.namelist()
    libraries = [n for n in names if n.startswith("libs/") and n.endswith(".so")]
    if not libraries or any(not n.startswith("libs/arm64-v8a/") for n in libraries):
        raise SystemExit(f"Expected ARM64-only native libraries; found {libraries}")
    for name in libraries:
        header = archive.read(name)[:20]
        if header[:4] != b"\x7fELF" or header[4:6] != b"\x02\x01" or struct.unpack("<H", header[18:20])[0] != 183:
            raise SystemExit(f"Not ARM64 ELF: {name}")
    if not any(Path(n).name.startswith("libmpv.so") for n in libraries):
        raise SystemExit("HAP lacks actual libmpv; refusing to deliver non-playing shell")
    if not any(Path(n).name == "libapp.so" for n in libraries):
        raise SystemExit("HAP lacks compiled Dart application")
    if "libs/arm64-v8a/libc++_shared.so" not in libraries:
        raise SystemExit("HAP lacks the shared C++ runtime required by OHOS libmpv")
    if "libs/arm64-v8a/libflutter.so" not in libraries:
        raise SystemExit("HAP lacks the ARM64 Flutter engine")
    if not any(n.endswith("/flutter_assets/AssetManifest.bin") for n in names):
        raise SystemExit("HAP lacks Flutter application assets")
    if not any(n.endswith("/modules.abc") for n in names):
        raise SystemExit("HAP lacks compiled ArkTS entry code")
    if "module.json" not in names:
        raise SystemExit("HAP lacks module.json")
    manifest = json.loads(archive.read("module.json"))
    if manifest.get("app", {}).get("bundleName") != "com.ymltsh.sylphymusic":
        raise SystemExit("Unexpected bundle name")
    if manifest.get("module", {}).get("deviceTypes") != ["phone"]:
        raise SystemExit("Unexpected device types")
    if manifest.get("app", {}).get("debug") is True or manifest.get("app", {}).get("buildMode") != "release":
        raise SystemExit("Debug HAP is not a release artifact")
output.mkdir(parents=True, exist_ok=True)
hap = output / "sylphy-music-ohos-arm64-unsigned.hap"
shutil.copyfile(source, hap)
with hap.open("rb") as stream:
    digest = hashlib.file_digest(stream, "sha256").hexdigest()
(output / "SHA256SUMS.txt").write_text(f"{digest}  {hap.name}\n")
app = manifest["app"]
details = {
    "commit": os.environ.get("GITHUB_SHA", "unknown"),
    "package": app["bundleName"],
    "version": app.get("versionName", "unknown"),
    "compileSdkType": app.get("compileSdkType", "not recorded in module.json"),
    "compileSdkVersion": app.get("compileSdkVersion", "not recorded in module.json"),
    "mode": "release",
    "abi": "arm64-v8a",
    "signature": "unsigned",
    "bytes": hap.stat().st_size,
}
(output / "BUILD.txt").write_text("".join(f"{key}={value}\n" for key, value in details.items()))
print((output / "BUILD.txt").read_text(), end="")
print(digest, hap)
