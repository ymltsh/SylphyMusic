#!/usr/bin/env bash
# Compile the true Flutter ARM64 entry, package it with the public SDK. Do not
# substitute Android binaries, vendor proprietary SDK bits or emulate any API.
set -euo pipefail
stage="${1:?prepared Flutter checkout}"; root="${2:?public toolchain directory}"
export OHOS_BASE_SDK_HOME="$root/sdk" OHOS_NDK_HOME="$root/sdk/26.0.0"
export HOS_SDK_HOME="$OHOS_BASE_SDK_HOME" OHOS_SDK_HOME="$OHOS_BASE_SDK_HOME"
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
registrant=ohos/entry/src/main/ets/plugins/GeneratedPluginRegistrant.ets
trap 'r=$?; echo "Failed at public HAP step line $LINENO, exit $r" >&2' ERR
if ! "$HMOS_FLUTTER" pub get --offline; then
  # Some OH-Flutter releases require Huawei's SDK metadata even to write local
  # properties. Do not invent a descriptor. Use the public, unmodified Huawei
  # 5.1 CLI solely to let Flutter generate its plugin registrations; actual
  # compilation below still uses the public API 26 SDK, never the 5.1 SDK.
  if [[ ! -s .flutter-plugins-dependencies ]] ||
      ! grep -iqs 'flutter_secure_storage' "$registrant"; then
    echo "Preparing stock Flutter plugin generation with public Huawei CLI 5.1"
    cli="$root/generator-sdk"; mkdir -p "$cli"
    base=https://repo.huaweicloud.com/harmonyos/ohpm/5.1.0
    name=commandline-tools-linux-x64-5.1.0.840.zip
    curl -fLsS --retry 3 --proto '=https' "$base/$name.sha256" -o "$cli/checksum"
    hash="$(tr -d '[:space:]' < "$cli/checksum")"
    [[ "$hash" =~ ^[[:xdigit:]]{64}$ ]]
    curl -fLsS --retry 3 --proto '=https' "$base/$name" -o "$cli/$name"
    echo "$hash  $cli/$name" | sha256sum --check --strict -
    unzip -qo "$cli/$name" -d "$cli"
    rm "$cli/$name"
    descriptor="$(find "$cli" -path '*/sdk/*/sdk-pkg.json' -print -quit)"
    if [[ -z "$descriptor" ]]; then
      find "$cli" -maxdepth 5 -name oh-uni-package.json -print | head -15
      echo "Official CLI did not contain the expected SDK descriptor"; exit 1
    fi
    generator_sdk="$(dirname "$(dirname "$descriptor")")"
    generator_cli="$(dirname "$generator_sdk")"
    # Prefer this newer genuine OHPM for local HAR management.
    if [[ -x "$generator_cli/bin/ohpm" ]]; then
      export PATH="$generator_cli/bin:$generator_cli/tool/node/bin:$PATH"
    fi
    env HOS_SDK_HOME="$generator_sdk" DEVECO_SDK_HOME="$generator_sdk" \
        OHOS_SDK_HOME="$generator_sdk" NODE_HOME="$generator_cli/tool/node" \
        PATH="$generator_cli/bin:$generator_cli/tool/node/bin:$PATH" \
        "$HMOS_FLUTTER" pub get --offline
  fi
fi
test -s .flutter-plugins-dependencies
jq -c '.plugins | to_entries[] | select(.key=="ohos") | [.value[]|{name,native_build}]' .flutter-plugins-dependencies
# Verify real generated bindings by package rather than assuming Dart/pub and
# ArkTS class names match; the secure-storage fork has changed class names.
if [[ ! -s "$registrant" ]]; then
  echo "Flutter did not generate the expected OHOS registrant"
  find ohos -iname '*registrant*' -print; exit 1
fi
cat "$registrant"
grep -iq 'secure.storage' "$registrant"
grep -iq 'sqflite' "$registrant"
find "$FLUTTER_ROOT/bin/cache" -name '*.har' -printf 'engine HAR: %P\n' | sort

# Pull the release embedding + matching engine through the pinned Flutter SDK.
"$HMOS_FLUTTER" precache --ohos
# Flutter creates the correct registrant and dependency declarations. Drop the
# flutter-hvigor-plugin tasks only: we already ran the stock Flutter AOT target.
python3 tool/hmos/public_project.py "$stage" "$root" "$FLUTTER_ROOT"
cd ohos
ohpm install --all --registry https://ohpm.openharmony.cn/ohpm/
export NODE_PATH="$root/tools/node_modules"
node -e "require.resolve('@ohos/hvigor-ohos-plugin')"
HVIGOR_USER_HOME="$root/hvigor-home" node --max-old-space-size=3072 \
  "$root/tools/node_modules/@ohos/hvigor/bin/hvigor.js" \
  --mode module -p product=default -p module=entry@default -p buildMode=release \
  assembleHap --no-daemon --no-parallel --no-incremental
