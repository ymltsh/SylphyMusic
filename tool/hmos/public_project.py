"""Wire existing Flutter-generated OHOS modules into the *public* Hvigor toolchain."""
import json
import os
from pathlib import Path
import re
import shutil
import sys

stage, tools, flutter = map(Path, sys.argv[1:])
project = stage / 'ohos'
entry = project / 'entry'
aot = stage / 'build/ohos-aot'
modules = tools / 'tools/node_modules'
sdk = tools / 'sdk'
# Use real SDK/embedding metadata and real plugins. No vendor types or mock APIs.
# Flutter may already have a local node_modules for its own Hvigor hook.
# Link the installed packages explicitly, rather than skipping that directory.
scope=project/'node_modules/@ohos'
scope.mkdir(parents=True,exist_ok=True)
for pkg in ('hvigor','hvigor-ohos-plugin'):
    link=scope/pkg
    if not link.exists(): link.symlink_to(modules/'@ohos'/pkg,target_is_directory=True)
(project / 'local.properties').write_text(f'sdk.dir={sdk}\nflutter.sdk={flutter}\n')
def load(path):
    return json.loads(path.read_text())
def write(path, obj):
    path.write_text(json.dumps(obj, ensure_ascii=False, indent=2) + '\n')
def subst(path, pattern, replacement):
    text, count = re.subn(pattern, replacement, path.read_text())
    if not count:
        raise SystemExit(f'Unexpected template: {path.name} has no {pattern}')
    path.write_text(text)

profile = project / 'build-profile.json5'
subst(profile, r'("runtimeOS"\s*:\s*)"HarmonyOS"', r'\1"OpenHarmony"')
# Compiler and target are API 26; public SDK names do not carry HarmonyOS suffixes.
s=profile.read_text()
s=re.sub(r'"(compileSdkVersion|compatibleSdkVersion|targetSdkVersion)"\s*:\s*("[^"]+"|\d+)',r'"\1": "26.0.0"',s)
if '"compileSdkVersion"' not in s:
    s=s.replace('"compatibleSdkVersion"','"compileSdkVersion": "26.0.0",\n        "compatibleSdkVersion"',1)
profile.write_text(s)
entry_profile = entry / 'build-profile.json5'
entry_profile.write_text(entry_profile.read_text().replace('"HarmonyOS"', '"OpenHarmony"'))
for path in (project / 'hvigor/hvigor-config.json5', project / 'oh-package.json5'):
    subst(path, r'("modelVersion"\s*:\s*)"[^"]+"', r'\1"6.0.0"')
(project / 'hvigorfile.ts').write_text("import { appTasks } from '@ohos/hvigor-ohos-plugin';\nexport default { system: appTasks, plugins: [] };\n")
(entry / 'hvigorfile.ts').write_text("import { hapTasks } from '@ohos/hvigor-ohos-plugin';\nexport default { system: hapTasks, plugins: [] };\n")
engine = flutter / 'bin/cache/artifacts/engine'
def har(name):
    found = list(engine.rglob(name))
    if len(found) > 1:
        # Architecture-independent embedding HARs can be repeated in the
        # profile/release/x64 caches. Only select exact-identical copies.
        import hashlib
        if len({hashlib.sha256(f.read_bytes()).digest() for f in found}) == 1:
            found = [found[0]]
        else:
            found = [f for f in found if 'ohos-arm64-release' in f.parts]
    if len(found)!=1:
        raise SystemExit(f'Expected exactly one {name} in engine cache, found {found}')
    return found[0]
ep = entry / 'oh-package.json5'
# Flutter generates plugin imports/registrant. Inspect, don't rewrite their code.
plugin_map = load(stage / '.flutter-plugins-dependencies')['plugins']['ohos']
native = [p for p in plugin_map if p.get('native_build',True)]
if not {'path_provider','sqflite_ohos','flutter_secure_storage_ohos'} <= {p['name'] for p in native}:
    raise SystemExit(f'Missing core native plugins: {[p["name"] for p in native]}')
deps = {'@ohos/flutter_ohos':'file:'+str(har('flutter_embedding_release.har')),
        'flutter_native_arm64_v8a':'file:'+str(har('arm64_v8a_release.har'))}
# Stage's oh-package uses JSON5 syntax. Insert/replace dependencies via the
# JSON5 parser already shipped by the pinned hvigor plugin, without executing it.
import subprocess
json5 = modules / '@ohos/hvigor-ohos-plugin/node_modules/json5'
def load5(path):
    return json.loads(subprocess.check_output(['node','-e',
        'console.log(JSON.stringify(require(process.argv[1]).parse(require("fs").readFileSync(process.argv[2],"utf8"))))',
        str(json5),str(path)]))
# All Flutter build inputs are staged already. The stock hook only injects
# native modules during a conventional Flutter/Hvigor build.
hook=project / 'hvigorconfig.ts'
if hook.exists():
    if 'injectNativeModules' not in hook.read_text():
        raise SystemExit('Unrecognized Flutter Hvigor hook')
    hook.unlink()
native_modules=[]
for p in native:
    source=project/'.native-plugins'/p['name']
    shutil.copytree(Path(p['path'])/'ohos',source,dirs_exist_ok=True,
        ignore=shutil.ignore_patterns('oh_modules','node_modules','build','.hvigor','har'))
    plugin_manifest=source/'oh-package.json5'
    plugin=load5(plugin_manifest)
    plugin.setdefault('dependencies',{})['@ohos/flutter_ohos']=deps['@ohos/flutter_ohos']
    write(plugin_manifest,plugin)
    deps[plugin['name']]='file:'+str(source)
    native_modules.append({'name':plugin['name'],'srcPath':'./'+os.path.relpath(source,project),
        'targets':[{'name':'default','applyToProducts':['default']}]})
app=load5(profile)
app['modules']=[m for m in app['modules'] if m['name']=='entry']+native_modules
write(profile,app)
root_manifest=project/'oh-package.json5'
obj=load5(root_manifest)
obj.pop('devDependencies',None)
write(root_manifest,obj)
manifest = load5(ep)
manifest.setdefault('dependencies',{}).update(deps)
write(ep,manifest)
raw = entry / 'src/main/resources/rawfile';raw.mkdir(parents=True,exist_ok=True)
shutil.copytree(aot / 'flutter_assets',raw / 'flutter_assets',dirs_exist_ok=True)
libs = entry / 'libs/arm64-v8a';libs.mkdir(parents=True,exist_ok=True)
shutil.copy2(aot / 'arm64-v8a/app.so',libs / 'libapp.so')
for name in ('buildinfo.json5','framesconfig.json'):
    src=entry/'src/main/resources/base/profile'/name
    if src.exists(): shutil.copy2(src, raw/name)
print('Public OpenHarmony API 26, original phone-only module, native plugins:',sorted(deps))
