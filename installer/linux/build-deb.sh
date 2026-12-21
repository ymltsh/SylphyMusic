#!/usr/bin/env bash
set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
bundle=${1:-"$repo/build/linux/x64/release/bundle"}
output=${2:-"$repo/build/installers"}
test -x "$bundle/sylphy_music"

version=$(sed -nE 's/^version:[[:space:]]*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)[[:space:]]*$/\1+\2/p' "$repo/pubspec.yaml")
if [[ ${SYLPHY_DEB_INTERNAL:-0} == 1 ]]; then
  version=${version/+/~internal+}
fi
test -n "$version"
arch=$(dpkg --print-architecture)
test "$arch" = amd64
mkdir -p -- "$output"
output=$(cd -- "$output" && pwd)

stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
root=$stage/package
app=$root/usr/lib/sylphy-music
install -d "$app" "$root/DEBIAN" "$root/usr/bin" "$root/usr/share/applications" \
  "$root/usr/share/pixmaps" "$root/usr/share/doc/sylphy-music"
cp -a "$bundle/." "$app/"
ln -s ../lib/sylphy-music/sylphy_music "$root/usr/bin/sylphy-music"
install -m 644 "$repo/assets/icon.png" "$root/usr/share/pixmaps/sylphy-music.png"
install -m 644 "$repo/LICENSE" "$root/usr/share/doc/sylphy-music/copyright"
cp "$repo/docs/THIRD_PARTY_LICENSES.txt" "$repo/docs/NATIVE_DEPENDENCIES.md" "$root/usr/share/doc/sylphy-music/"
cp -a "$repo/LICENSES" "$root/usr/share/doc/sylphy-music/"
cp -a "$repo/docs/native_licenses" "$root/usr/share/doc/sylphy-music/"
cat >"$root/usr/share/applications/sylphy-music.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Sylphy Music
Name[zh_CN]=风灵音乐
Exec=/usr/bin/sylphy-music
Icon=sylphy-music
Terminal=false
Categories=AudioVideo;Audio;Player;
DESKTOP

# Let dpkg compute ABI floors from the binaries we ship. Include runtime
# libraries opened dynamically by Flutter plugins and therefore invisible to ELF NEEDED.
mkdir -p "$stage/debian"
cat >"$stage/debian/control" <<'CONTROL'
Source: sylphy-music
Maintainer: ymltsh <ymltsh@users.noreply.github.com>
Section: sound
Priority: optional

Package: sylphy-music
Architecture: amd64
Description: Sylphy Music player
CONTROL
search=("-l$app/lib")
java_dependency=
if [[ -f "$app/lib/libdartjni.so" ]] &&
   readelf -d "$app/lib/libdartjni.so" | grep -F 'Shared library: [libjvm.so]' >/dev/null; then
  java_home=$(dirname -- "$(dirname -- "$(readlink -f -- "$(command -v java)")")")
  test -f "$java_home/lib/server/libjvm.so"
  # Replace the hosted runner's Temurin-only RPATH with Debian/Ubuntu's
  # default Java runtime location. Do not bundle the runner's JDK.
  patchelf --set-rpath '$ORIGIN:/usr/lib/jvm/default-java/lib/server' "$app/lib/libdartjni.so"
  search+=("-l$java_home/lib/server")
  java_dependency=', default-jre-headless'
fi
elf=()
while IFS= read -r -d '' file; do
  if readelf -h "$file" >/dev/null 2>&1; then elf+=("-e$file"); fi
done < <(find "$app" -type f \( -name '*.so*' -o -name sylphy_music \) -print0)
test "${#elf[@]}" -gt 0
auto=$(cd "$stage" && dpkg-shlibdeps -O --ignore-missing-info "${search[@]}" "${elf[@]}")
depends=${auto#shlibs:Depends=}
if [[ -z "$depends" ]]; then
  # Some stripped CI images can resolve system libraries without shipping
  # shlibs metadata. Preserve the binary's actual glibc floor in that case.
  glibc=$(for flag in "${elf[@]}"; do
    readelf --version-info "${flag#-e}"
  done | sed -nE 's/.*Name: GLIBC_([0-9]+\.[0-9]+(\.[0-9]+)?)([[:space:]]|$).*/\1/p' | sort -V | tail -1)
  test -n "$glibc"
  depends="libc6 (>= $glibc), libstdc++6, libgcc-s1, libgtk-3-0t64 | libgtk-3-0"
fi
cat >"$root/DEBIAN/control" <<CONTROL
Package: sylphy-music
Version: $version
Architecture: $arch
Maintainer: ymltsh <ymltsh@users.noreply.github.com>
Section: sound
Priority: optional
Installed-Size: $(du -sk "$root/usr" | cut -f1)
Depends: $depends, libmpv2, libsecret-1-0, libsqlite3-0$java_dependency
Homepage: https://github.com/ymltsh/SylphyMusic
Description: Sylphy Music desktop player
 A private-library music player with optional AI music pen pals.
CONTROL

package="$output/sylphy-music_${version}_${arch}.deb"
dpkg-deb --root-owner-group --build "$root" "$package"
dpkg-deb --info "$package"
