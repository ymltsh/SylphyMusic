"""Export only redistributable inputs for a locally licensed Huawei CLI build.

Never archive an SDK, runner home, signing material, environment, lockfile
credentials, full Pub caches or a repository checkout.
"""
import hashlib
import json
import os
from pathlib import Path
import shutil
import sys
import tarfile
from urllib.parse import unquote, urlsplit

import yaml

stage, flutter, output = map(Path, sys.argv[1:])
out = output / "input"
out.mkdir(parents=True)
(out / "SOURCE.txt").write_text(os.environ["GITHUB_SHA"]+"\n")
omit = shutil.ignore_patterns(".git", ".hvigor", "build", "node_modules", "oh_modules",
                             ".cxx", ".native-plugins", "local.properties", ".npmrc", ".ohpmrc", ".env*",
                             "*.p12", "*.pfx", "*.pem", "*.key", "*.p7b", "*.jks",
                             "oh-package-lock.json5", "*.har")
shutil.copytree(stage / "ohos", out / "ohos", ignore=omit, symlinks=True)
# Native runtimes are added locally from checksum-pinned libmpv and the user's SDK.
shutil.rmtree(out / "ohos/entry/libs", ignore_errors=True)
shutil.copytree(stage / "build/ohos-aot", out / "aot", symlinks=True)
config = stage / ".dart_tool/package_config.json"
plugins = {}
for pkg in json.loads(config.read_text())["packages"]:
    uri = urlsplit(pkg["rootUri"])
    if uri.scheme not in ("", "file"):
        continue
    path = (config.parent / unquote(uri.path)).resolve()
    folder = path / "ohos"
    if not folder.is_dir():
        continue
    meta = yaml.safe_load((path / "pubspec.yaml").read_text()) or {}
    ohos = (((meta.get("flutter") or {}).get("plugin") or {}).get("platforms") or {}).get("ohos")
    if not ohos or not (folder / "oh-package.json5").is_file():
        continue
    dest = out / "plugins" / pkg["name"]
    shutil.copytree(folder, dest / "ohos", ignore=omit, symlinks=True)
    for name in ("LICENSE", "LICENSE.md", "NOTICE"):
        src = path / name
        if src.is_file():
            shutil.copy2(src, dest / name)
    plugins[pkg["name"]] = ohos
(out / "plugins.json").write_text(json.dumps(plugins,indent=2)+"\n")
# Include the actual upstream Flutter plugin metadata/source, never a substitute registry.
src_deps = stage / ".flutter-plugins-dependencies"
if src_deps.is_file():
    data=json.loads(src_deps.read_text())
    ohos_metadata = data.get("plugins",{}).get("ohos",[])
    for plugin in ohos_metadata:
        plugin.pop("path",None)
    (out / "flutter-plugin-metadata.json").write_text(json.dumps(ohos_metadata,indent=2)+"\n")
sources=out/"upstream"; sources.mkdir()
for name in ("flutter_plugins.dart", "project.dart", "ohos", "flutter_cache.dart", "artifacts.dart", "commands/precache.dart"):
    src=flutter/"packages/flutter_tools/lib/src"/name
    if src.is_dir(): shutil.copytree(src,sources/name)
    elif src.is_file():
        (sources/name).parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(src,sources/name)
shutil.copy2(flutter/"LICENSE",sources/"FLUTTER-LICENSE")
hars=out/"engine"; hars.mkdir()
for name in ("flutter_embedding_release.har","arm64_v8a_release.har"):
    files=list((flutter/"bin/cache").rglob(name))
    if len(files)>1:
        target=[f for f in files if "ohos-arm64-release" in f.parts]
        if target: files=target
    if files:
        shutil.copy2(files[0],hars/name)
print("OHOS modules:",sorted(plugins),"release engine HARs:",[p.name for p in hars.iterdir()])
# Fail closed on links to anything outside the whitelisted public payload.
for p in out.rglob("*"):
    if p.is_symlink():
        raise SystemExit("Unexpected link in portable inputs: "+str(p.relative_to(out)))
tar=output/"open-build-inputs.tar.gz"
with tarfile.open(tar,"w:gz",compresslevel=2) as t: t.add(out,arcname="input")
sha=hashlib.sha256(tar.read_bytes()).hexdigest()
print(sha,tar.name,tar.stat().st_size)
(output/"SHA256SUMS.txt").write_text(f"{sha}  {tar.name}\n")
