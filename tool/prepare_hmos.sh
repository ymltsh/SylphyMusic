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
import pathlib
import re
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
app.write_text(text, encoding='utf-8')
PY

# Preserve the existing override when adding the candidate OHOS media_kit fork.
# Other native plugin overrides will be added after resolving their actual APIs.
cp "$stage/tool/hmos/pubspec_overrides.yaml" "$stage/pubspec_overrides.yaml"
cp "$stage/tool/hmos/mpv-ohos-20260702-NOTICE.md" "$stage/assets/native_licenses/mpv-ohos-20260702-NOTICE.md"
printf '\nHMOS staging directory: %s\nSource commit: %s\n' "$stage" "$ref"
printf 'Next: cd into staging, run the OHOS Flutter SDK pub get and build hap.\n'
