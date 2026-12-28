"""Finish CI's open Flutter input bundle with an authorized local Huawei SDK.

Run on the host where the licensed SDK is installed, in an extracted disposable
input directory. The SDK and signing material are never copied into CI.
"""
from pathlib import Path
import json
import os
import re
import shutil
import subprocess
import sys

if len(sys.argv) != 4:
    raise SystemExit("Usage: python3 official_local_build.py INPUT COMMAND_LINE_TOOLS OUTPUT")
stage, cli, output = (Path(a).resolve() for a in sys.argv[1:])
project = stage / "ohos"
entry = project / "entry"
engine = stage / "engine"
repo = Path(__file__).resolve().parent
info = json.loads((cli / "sdk/default/sdk-pkg.json").read_text())["data"]
if (str(info["apiVersion"]) not in {"26", "26.0.0"}
        or info["releaseType"] != "Release"
        or not re.fullmatch(r"26[.]0[.]0(?:[.][0-9]+)?", str(info["version"]))):
    raise SystemExit("This build requires the official release HarmonyOS 26.0.0 SDK")
for part in ("openharmony/native", "openharmony/previewer", "hms"):
    if not (cli / "sdk/default" / part).is_dir():
        raise SystemExit(f"Incomplete official SDK: missing {part}")
node = cli / "tool/node/bin/node"
parser = cli / "hvigor/hvigor-ohos-plugin/node_modules/json5"

def read(path):
    return json.loads(subprocess.check_output([
        node, "-e",
        'console.log(JSON.stringify(require(process.argv[1]).parse(require("fs").readFileSync(process.argv[2],"utf8"))))',
        parser, path,
    ]))

def write(path, obj):
    path.write_text(json.dumps(obj, ensure_ascii=False, indent=2) + "\n")

modules = stage / "node_modules/@ohos"
modules.mkdir(parents=True, exist_ok=True)
for name in ("hvigor", "hvigor-ohos-plugin"):
    link = modules / name
    if not link.exists():
        link.symlink_to(cli / "hvigor" / name, target_is_directory=True)
profile = project / "build-profile.json5"
app = read(profile)
for product in app["app"]["products"]:
    product.update(runtimeOS="HarmonyOS", compatibleSdkVersion=info["platformVersion"],
                   targetSdkVersion=info["platformVersion"])
    # Huawei projects use the official compiler's bundled SDK by default.
    product.pop("compileSdkVersion", None)
    product.pop("signingConfig", None)
app["app"].pop("signingConfigs", None)
write(profile, app)
ep = entry / "build-profile.json5"
options = read(ep)
for target in options.get("targets", []):
    if "runtimeOS" in target:
        target["runtimeOS"] = "HarmonyOS"
write(ep, options)
(project / "local.properties").write_text(f"sdk.dir={cli}/sdk\n")
for folder, tasks in ((project, "appTasks"), (entry, "hapTasks")):
    (folder / "hvigorfile.ts").write_text(
        f"import {{ {tasks} }} from '@ohos/hvigor-ohos-plugin';\n"
        f"export default {{ system: {tasks}, plugins: [] }};\n")
hook = project / "hvigorconfig.ts"
if hook.exists():
    if "injectNativeModules" not in hook.read_text():
        raise SystemExit("Unexpected Flutter configuration hook")
    hook.unlink()
for path in (project / "hvigor/hvigor-config.json5", project / "oh-package.json5"):
    obj = read(path)
    obj["modelVersion"] = "6.0.0"
    obj.pop("devDependencies", None)
    obj.get("dependencies", {}).pop("@ohos/flutter-hvigor-plugin", None)
    write(path, obj)

deps = {}
for name, filename in (("@ohos/flutter_ohos", "flutter_embedding_release.har"),
                       ("flutter_native_arm64_v8a", "arm64_v8a_release.har")):
    file = engine / filename
    if not file.is_file():
        raise SystemExit(f"Missing genuine release engine archive: {filename}")
    deps[name] = "file:" + str(file)
native_modules = []
for plugin in sorted((stage / "plugins").iterdir()):
    native = plugin / "ohos"
    manifest = native / "oh-package.json5"
    obj = read(manifest)
    obj.setdefault("dependencies", {})["@ohos/flutter_ohos"] = deps["@ohos/flutter_ohos"]
    write(manifest, obj)
    deps[obj["name"]] = "file:" + str(native)
    native_modules.append({
        "name": obj["name"], "srcPath": os.path.relpath(native, project),
        "targets": [{"name":"default","applyToProducts":["default"]}],
    })
app["modules"] = [m for m in app["modules"] if m["name"] == "entry"] + native_modules
write(profile, app)
if not {"sqflite_ohos", "flutter_secure_storage_ohos", "path_provider"} <= deps.keys():
    raise SystemExit("The portable bundle lacks a required real native plugin")
manifest = entry / "oh-package.json5"
obj = read(manifest)
obj["dependencies"] = deps
write(manifest, obj)
raw = entry / "src/main/resources/rawfile"
raw.mkdir(parents=True, exist_ok=True)
shutil.copytree(stage / "aot/flutter_assets", raw / "flutter_assets", dirs_exist_ok=True)
libs = entry / "libs/arm64-v8a"
libs.mkdir(parents=True, exist_ok=True)
shutil.copy2(stage / "aot/arm64-v8a/app.so", libs / "libapp.so")
for name in ("buildinfo.json5", "framesconfig.json"):
    src = entry / "src/main/resources/base/profile" / name
    if src.exists():
        shutil.copy2(src, raw / name)
env = dict(os.environ, DEVECO_SDK_HOME=str(cli / "sdk"), HOS_SDK_HOME=str(cli / "sdk"),
           OHOS_NDK_HOME=str(cli / "sdk/default/openharmony"),
           DEVECO_NODE_HOME=str(cli / "tool/node"), NODE_HOME=str(cli / "tool/node"))
env["PATH"] = os.pathsep.join([str(cli / "bin"), str(node.parent), env["PATH"]])
source = stage / "SOURCE.txt"
if source.is_file():
    env["GITHUB_SHA"] = source.read_text().strip()
if not env.get("GITHUB_SHA"):
    raise SystemExit("Set GITHUB_SHA to the exact input artifact commit.")
print(f"Official {info['displayName']} ({info['version']}); native modules:", sorted(deps), flush=True)
subprocess.run(["bash", repo / "prepare_mpv.sh", stage], env=env, check=True)
subprocess.run([cli / "bin/ohpm", "install", "--all", "--registry", "https://ohpm.openharmony.cn/ohpm/"],
               cwd=project, env=env, check=True)
subprocess.run([cli / "bin/hvigorw", "--mode", "module", "-p", "product=default", "-p",
                "module=entry@default", "-p", "buildMode=release", "assembleHap", "--no-daemon",
                "--no-parallel", "--no-incremental"], cwd=project, env=env, check=True)
subprocess.run([sys.executable, repo / "collect_hap.py", stage, output], env=env, check=True)
