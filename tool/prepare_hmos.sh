#!/usr/bin/env bash
# Prepare a disposable HMOS checkout from a committed SylphyMusic revision.
# Use the OHOS Flutter SDK, never the SDK used by the Android/desktop builds.
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: bash tool/prepare_hmos.sh NEW_DIRECTORY [GIT_REF]" >&2
  exit 2
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
ref="$(git -C "$root" rev-parse --verify "${2:-HEAD}^{commit}")"
flutter_bin="${HMOS_FLUTTER:-flutter}"
command -v "$flutter_bin" >/dev/null
"$flutter_bin" --version
if [[ -e "$1" ]]; then
  echo "Choose a new staging directory; existing files will not be overwritten." >&2
  exit 2
fi
mkdir -p "$1"
stage="$(cd "$1" && pwd)"
template="$(mktemp -d)"
trap 'rm -rf "$template"' EXIT

git -C "$root" archive "$ref" | tar -xf - -C "$stage"
if [[ ! -d "$stage/ohos" ]]; then
  "$flutter_bin" create --no-pub --platforms=ohos --org com.ymltsh \
    --project-name sylphy_music "$template/runner"
  cp -R "$template/runner/ohos" "$stage/ohos"
fi

# Only modify the disposable HMOS copy. Keep any existing permissions.
python3 - "$stage" <<'PY'
import json
import pathlib
import re
import shutil
import sys

root = pathlib.Path(sys.argv[1])
manifest = root / 'ohos/entry/src/main/module.json5'
text = manifest.read_text(encoding='utf-8')
text, count = re.subn(
    r'(["' + "'" + r']?deviceTypes["' + "'" + r']?\s*:\s*)\[[^\]]*\]',
    r'\g<1>["phone"]', text, count=1)
if count != 1:
    raise SystemExit('Unrecognized deviceTypes in the OHOS template')
if 'ohos.permission.INTERNET' not in text:
    text, count = re.subn(
        r'(["' + "'" + r']?requestPermissions["' + "'" + r']?\s*:\s*\[)',
        r'\g<1>{"name":"ohos.permission.INTERNET"},', text, count=1)
    if not count:
        text, count = re.subn(
            r'(["' + "'" + r']?module["' + "'" + r']?\s*:\s*\{)',
            r'\g<1>\n    "requestPermissions": [{"name":"ohos.permission.INTERNET"}],',
            text, count=1)
        if count != 1:
            raise SystemExit('Unrecognized module structure in the OHOS template')
manifest.write_text(text, encoding='utf-8')

app = root / 'ohos/AppScope/app.json5'
text = app.read_text(encoding='utf-8')
text, count = re.subn(
    r'(["' + "'" + r']?bundleName["' + "'" + r']?\s*:\s*)["' + "'" + r'][^"' + "'" + r']+["' + "'" + r']',
    r'\g<1>"com.ymltsh.sylphymusic"', text, count=1)
if count != 1:
    raise SystemExit('Unrecognized bundleName in the OHOS template')
# Synchronize launcher identity with the actual Flutter application.
version = re.search(r'(?m)^version: (\d+\.\d+\.\d+)\+(\d+)\s*$',
                    (root / 'pubspec.yaml').read_text(encoding='utf-8'))
if version is None:
    raise SystemExit('Unexpected application version format')
for key, value in [('versionName', json.dumps(version[1])),
                   ('versionCode', version[2]),
                   ('label', '"$string:sylphy_app_name"'),
                   ('icon', '"$media:sylphy_app_icon"')]:
    text, count = re.subn(
        rf'(["\']?{key}["\']?\s*:\s*)(?:"[^"]*"|\'[^\']*\'|\d+)',
        lambda match: match[1] + value, text, count=1)
    if count != 1:
        raise SystemExit(f'Unrecognized {key} in OHOS app template')
for base, prefix in ((root / 'ohos/AppScope/resources/base', 'sylphy_app'),
                     (root / 'ohos/entry/src/main/resources/base', 'sylphy_entry')):
    for subdir in ('element', 'media'):
        (base / subdir).mkdir(parents=True, exist_ok=True)
    (base / f'element/{prefix}_name.json').write_text(
        json.dumps({'string': [{'name': f'{prefix}_name', 'value': '风灵音乐'}]},
                   ensure_ascii=False), encoding='utf-8')
    shutil.copyfile(root / 'assets/icon.png', base / f'media/{prefix}_icon.png')
module_text = manifest.read_text(encoding='utf-8')
for key, value in [('label', '"$string:sylphy_entry_name"'),
                   ('icon', '"$media:sylphy_entry_icon"')]:
    module_text = re.sub(
        rf'(["\']?{key}["\']?\s*:\s*)(?:"[^"]*"|\'[^\']*\')',
        lambda match: match[1] + value, module_text, count=1)
manifest.write_text(module_text, encoding='utf-8')

# The OHOS build uses sqflite_ohos, not the desktop-only SQLite FFI
# engine (whose native build hooks do not target OHOS). Keep all SQL and
# migrations untouched, and make this substitution only in the staged tree.
pubspec = root / 'pubspec.yaml'
pubtext = pubspec.read_text(encoding='utf-8')
pubtext, count = re.subn(r'(?m)^  sqflite_common_ffi: .+\n', '', pubtext)
if count != 1:
    raise SystemExit('Expected exactly one desktop SQLite FFI dependency')
# The facade's versioned fork is federated: resolving the facade alone does
# not register an OHOS implementation. Explicitly depend on the matching
# platform package, using the exact same fork revision from the staging override.
pubtext, count = re.subn(r'(?m)^dependencies:\s*$', 'dependencies:\n  flutter_secure_storage_ohos: any', pubtext)
if count != 1: raise SystemExit('Missing Flutter dependency section')
pubtext = pubtext.replace('  integration_test:\n    sdk: flutter\n', '')
pubspec.write_text(pubtext, encoding='utf-8')
for relative in ('lib/data/app_db.dart', 'lib/data/rp_user_profile_repository.dart',
                 'lib/services/cache.dart', 'lib/services/media_assets.dart'):
    dart = root / relative
    source = dart.read_text(encoding='utf-8')
    source, count = re.subn(r'package:sqflite_common_ffi/sqflite_ffi.dart',
                            'package:sqflite/sqflite.dart', source)
    if count != 1:
        raise SystemExit(f'Unexpected SQLite import: {relative}')
    if relative == 'lib/data/app_db.dart':
        source, count = re.subn(
            r'(?m)^    if \(!kIsWeb &&\n        \(Platform.isWindows \|\| Platform.isLinux\) &&\n        !_desktopInitialized\) \{\n'
            r'      sqfliteFfiInit\(\);\n      databaseFactory = databaseFactoryFfi;\n'
            r'      _desktopInitialized = true;\n    \}\n', '', source)
        if count != 1:
            raise SystemExit('Unexpected desktop SQLite initialization block')
        source = source.replace('  static bool _desktopInitialized = false;\n', '')
        source = source.replace("import 'package:flutter/foundation.dart';\n", '')
    dart.write_text(source, encoding='utf-8')
app.write_text(text, encoding='utf-8')
PY

# Preserve the existing override when adding the candidate OHOS media_kit fork.
# Other native plugin overrides will be added after resolving their actual APIs.
cp "$stage/tool/hmos/pubspec_overrides.yaml" "$stage/pubspec_overrides.yaml"
cp "$stage/tool/hmos/mpv-ohos-20260702-NOTICE.md" "$stage/assets/native_licenses/mpv-ohos-20260702-NOTICE.md"
printf '\nHMOS staging directory: %s\nSource commit: %s\n' "$stage" "$ref"
printf 'Next: cd into staging, run the OHOS Flutter SDK pub get and build hap.\n'
