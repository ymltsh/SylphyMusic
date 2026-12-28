#!/usr/bin/env bash
# Install the official OpenHarmony 7.0 public API 26 SDK (not Huawei HMS SDK).
set -euo pipefail
root="${1:?scratch directory}" fn=ohos-sdk-windows_linux-public_20260829.tar.gz
base=https://repo.huaweicloud.com/openharmony/os/7.0-Release
out="$root/sdk"
mkdir -p "$root" "$out/26.0.0"
if [[ ! -f "$out/26.0.0/ets/oh-uni-package.json" ]]; then
  tmp="$(mktemp -d "$root/unpack-XXXXXX")"; trap 'rm -rf "$tmp"' EXIT
  curl -fsSL --retry 3 --proto '=https' "$base/$fn.sha256" -o "$tmp/hash"
  checksum="$(tr -d '[:space:]' < "$tmp/hash")"
  [[ "$checksum" =~ ^[0-9a-fA-F]{64}$ ]]
  curl -fLsS --retry 3 --proto '=https' "$base/$fn" -o "$tmp/$fn"
  echo "$checksum  $tmp/$fn" | sha256sum --check --strict -
  tar -xzf "$tmp/$fn" --wildcards --no-same-owner -C "$tmp" '*linux/*.zip'
  rm "$tmp/$fn"
  for part in ets js native toolchains previewer; do
    zip="$(find "$tmp" -type f -name "$part-*.zip" -print -quit)"
    [[ -n "$zip" ]] || continue
    unzip -qo "$zip" -d "$out/26.0.0"
  done
fi
for part in ets js native toolchains; do
  meta="$out/26.0.0/$part/oh-uni-package.json"; test -f "$meta"
  jq -er '.apiVersion | tostring | select(. == "26" or . == "26.0.0")' "$meta" >/dev/null
  jq -er '.version | tostring | select(test("^26\\.0\\.0(\\.[0-9]+)?$"))' "$meta" >/dev/null
done
tools="$root/tools"; mkdir -p "$tools/node_modules/@ohos"
install_hvigor() {
  local pkg="$1" hash="$2" tarball="$root/$1.tgz"
  if [[ ! -f "$tools/node_modules/@ohos/$pkg/package.json" ]]; then
    curl -fLsS --retry 3 --proto '=https' \
        "https://repo.harmonyos.com/npm/@ohos/$pkg/-/@ohos/$pkg-6.26.9.tgz" -o "$tarball"
    echo "$hash  $tarball" | sha512sum --check --strict -
    mkdir -p "$tools/node_modules/@ohos/$pkg"
    tar xzf "$tarball" --no-same-owner --strip-components=1 -C "$tools/node_modules/@ohos/$pkg"
  fi
}
install_hvigor hvigor 0b6579ffc2b7358c0c59ec3008a6e743722a616e32a714a1ab9a6899a0b48be80031809359df1f1010ad5e85d11014e36d31e30ce97acd06783520fd25d19837
install_hvigor hvigor-ohos-plugin 54b84b5f857fd53376fbaabe358ba8bb0fafac786813306de25e391da048bddc9406a249a18505e4354daeeb360b798c521cc7d589ebe86b24c709336f064853
# Public standalone OHPM from the OpenHarmony tools distribution. Only
# use the package manager, not this older package's SDK.
if [[ ! -f "$tools/ohpm-path" ]]; then
  base=https://repo.huaweicloud.com/harmonyos/ohpm/5.0.2
  fn=oh-command-line-tools-20240715.zip
  curl -fsSL --retry 3 --proto '=https' "$base/$fn.sha256" -o "$root/ohpm.sha256"
  hash="$(tr -d '[:space:]' < "$root/ohpm.sha256")"; [[ "$hash" =~ ^[[:xdigit:]]{64}$ ]]
  curl -fsSL --retry 3 --proto '=https' "$base/$fn" -o "$root/$fn"
  echo "$hash  $root/$fn" | sha256sum --check --strict -
  unzip -qo "$root/$fn" -d "$tools/ohpm-dist"
  bin="$(find "$tools/ohpm-dist" -type f -path '*/ohpm/bin/ohpm' -print -quit)"
  test -f "$bin"; chmod u+x "$bin"; dirname "$bin" > "$tools/ohpm-path"
fi
echo "Public SDK $(jq -r .version "$out/26.0.0/ets/oh-uni-package.json"), hvigor 6.26.9"
