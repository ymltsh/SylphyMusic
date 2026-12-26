# Experimental HarmonyOS ARM64 libmpv
Used only in the HMOS build staging directory. No Android binaries are reused.

- Release: https://github.com/ErBWs/libmpv-ohos-build/releases/tag/20260702
- Build configuration and patches: https://github.com/ErBWs/libmpv-ohos-build/tree/642acf26bccb7c9336ef31f5161faa6abde92467
- Original workflow: https://github.com/ErBWs/libmpv-ohos-build/actions/runs/28583582520
- Archive SHA-256: e528917a9d2ba7c7d47182ddafa15c1dc025387ae0916ed2ad8e0a108017d48d
- Original `libmpv.so.2` SHA-256: 5c28e449789a2cb11ce600cf48a7828809be3c1fd96a704bd273300fe5bee3b4
- Source recipe: mpv fork https://github.com/ErBWs/mpv (feat-ohos-0.41.0), FFmpeg n8.0, and dependency versions in the pinned `download/deps-version.sh`. mpv is built `-Dgpl=false`; FFmpeg is built `--enable-version3` with static components.
- Copyright and source license notices belong to their respective authors. Applicable mpv LGPL-2.1-or-later and FFmpeg LGPL-3.0-or-later / GPL terms are included in this app's native license assets. The independently built runtime must remain replaceable; do not treat the experimental archive as completing formal release distribution obligations. The exact upstream source/rebuild recipe and all third-party notices must be verified before public distribution.
- Binary inspection: ELF64 AArch64, SONAME libmpv.so.2, dependency libohaudio.so, native HarmonyOS media/window/buffer APIs and libc++_shared.so. Its filename in HAP is libmpv.so. Playback on a real HMOS device is not yet verified.
