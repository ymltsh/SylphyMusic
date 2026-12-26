import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

void registerAndroidNativeLicenses() {
  const files = [
    'mpv-android-2026-09-17-NOTICE.md',
    'mpv-android-2026-09-17-Copyright.txt',
    'mpv-GPL-2.txt',
    'mpv-LGPL-2.1.txt',
    'ffmpeg-GPL-3.txt',
    'ffmpeg-LGPL-3.txt',
  ];
  LicenseRegistry.addLicense(() async* {
    for (final name in files) {
      yield LicenseEntryWithLineBreaks([
        'Android mpv / FFmpeg',
      ], await rootBundle.loadString('assets/native_licenses/$name'));
    }
  });
}

void registerHmosNativeLicenses() {
  const files = [
    'mpv-ohos-20260702-NOTICE.md',
    'mpv-LGPL-2.1.txt',
    'mpv-GPL-2.txt',
    'ffmpeg-LGPL-3.txt',
    'ffmpeg-GPL-3.txt',
  ];
  LicenseRegistry.addLicense(() async* {
    for (final name in files) {
      yield LicenseEntryWithLineBreaks([
        'HarmonyOS mpv / FFmpeg',
      ], await rootBundle.loadString('assets/native_licenses/$name'));
    }
  });
}

void registerLyricEncodingLicense() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      ['GB18030 character mapping from CPython 3.12'],
      await rootBundle.loadString(
        'assets/native_licenses/CPython-3.12-LICENSE.txt',
      ),
    );
  });
}

void registerPuiIconLicense() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      ['PUI Demo — duotone vector icons'],
      await rootBundle.loadString('assets/native_licenses/PUI-Demo-MIT.txt'),
    );
  });
}
