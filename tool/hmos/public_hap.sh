#!/usr/bin/env bash
# Compile the true Flutter ARM64 entry, package it with the public SDK. Do not
# substitute Android binaries, vendor proprietary SDK bits or emulate any API.
set -euo pipefail
stage="${1:?prepared Flutter checkout}"; root="${2:?public toolchain directory}"
export OHOS_BASE_SDK_HOME="$root/sdk" OHOS_NDK_HOME="$root/sdk/26.0.0"
export HOS_SDK_HOME="$OHOS_BASE_SDK_HOME"
export PATH="$(cat "$root/tools/ohpm-path"):$PATH"
export FLUTTER_ROOT="$(cd "$(dirname "${HMOS_FLUTTER:?}")/.." && pwd)"
cd "$stage"
"$FLUTTER_ROOT/bin/dart" pub get
# The native OHOS tool's assemble target emits the AOT and all Flutter assets.
"$HMOS_FLUTTER" assemble --no-version-check -dTargetPlatform=ohos-arm64 -dBuildMode=release \
  -dTargetFile=lib/main.dart -dTreeShakeIcons=false --output=build/ohos-aot \
  ohos_aot_bundle_release_ohos-arm64
test -s build/ohos-aot/flutter_assets/AssetManifest.bin
test -s build/ohos-aot/arm64-v8a/app.so
readelf -h build/ohos-aot/arm64-v8a/app.so | grep -F AArch64
bash tool/hmos/prepare_mpv.sh "$stage"
# Populate the stock registrant via Flutter itself against the real public SDK.
# hvigor will compile ArkTS in OpenHarmony mode; never synthesize HMS types.
if ! "$HMOS_FLUTTER" pub get --offline; then
  # Report what the pinned flutter tool expects instead of guessing SDK paths.
  grep -n -B8 -A6 'No Hmos SDK found' "$FLUTTER_ROOT"/packages/flutter_tools/lib/src/ohos/*.dart || true
  find "$OHOS_BASE_SDK_HOME" -maxdepth 3 -name oh-uni-package.json -print
  grep -n -E 'class OhosSdk|locateOhosSdk|HOS_SDK_HOME|sdk-pkg.json|hmscore'     "$FLUTTER_ROOT"/packages/flutter_tools/lib/src/ohos/*sdk*.dart || true
  exit 1
fi
# Flutter creates the correct registrant and dependency declarations. Drop the
# flutter-hvigor-plugin tasks only: we already ran the stock Flutter AOT target.
python3 tool/hmos/public_project.py "$stage" "$root" "$FLUTTER_ROOT"
cd ohos
ohpm install --all --registry https://ohpm.openharmony.cn/ohpm/
HVIGOR_USER_HOME="$root/hvigor-home" node --max-old-space-size=3072 \
  "$root/tools/node_modules/@ohos/hvigor/bin/hvigor.js" \
  --mode module -p product=default -p module=entry@default -p buildMode=release \
  assembleHap --no-daemon --no-parallel --no-incremental
