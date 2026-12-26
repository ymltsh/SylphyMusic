#!/usr/bin/env bash
# Pin the exact OpenHarmony ARM64 libmpv distributed by its build project.
set -euo pipefail
stage="${1:?staging project directory required}"
dest="$stage/ohos/entry/libs/arm64-v8a"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
url=https://github.com/ErBWs/libmpv-ohos-build/releases/download/20260702/libmpv_aarch64.zip
sha=e528917a9d2ba7c7d47182ddafa15c1dc025387ae0916ed2ad8e0a108017d48d
curl --fail --silent --show-error --location --retry 3 "$url" -o "$tmp/mpv.zip"
printf '%s  %s\n' "$sha" "$tmp/mpv.zip" | sha256sum --check --strict -
unzip -p "$tmp/mpv.zip" libmpv.so.2 > "$tmp/libmpv.so"
printf '%s  %s\n' 5c28e449789a2cb11ce600cf48a7828809be3c1fd96a704bd273300fe5bee3b4 "$tmp/libmpv.so" | sha256sum --check --strict -
readelf -h "$tmp/libmpv.so" | grep -F 'AArch64'
readelf -d "$tmp/libmpv.so" | grep -F 'libohaudio.so'
readelf -Ws "$tmp/libmpv.so" > "$tmp/symbols.txt"
grep -qE 'mpv_create$' "$tmp/symbols.txt"
mkdir -p "$dest"
# .so is the standard HAP native-library filename; the original SONAME is retained.
install -m 0644 "$tmp/libmpv.so" "$dest/libmpv.so"
# Package C++ runtime from the same official SDK only if it is available there.
# Hvigor/Flutter may already provide it; avoid guessing an incompatible binary.
if [[ -n "${OHOS_NDK_HOME:-}" ]]; then
  candidate="$OHOS_NDK_HOME/native/llvm/lib/aarch64-linux-ohos/libc++_shared.so"
  if [[ -f "$candidate" ]]; then
    readelf -h "$candidate" | grep -F 'AArch64'
    install -m 0644 "$candidate" "$dest/libc++_shared.so"
  fi
fi
