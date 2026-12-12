import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

import 'api_settings.dart';

/// Bundled, adapted character presets. Loading never contacts a model service.
class PenpalPromptPreset {
  const PenpalPromptPreset({required this.system, required this.user});

  final String system;
  final String user;

  static Future<PenpalPromptPreset> sylphiette() => _load('sylphiette');
  static Future<PenpalPromptPreset> venti() => _load('venti');

  // Fingerprints of the shipped templates before the natural-ending revision.
  // Only replace unchanged text, never a user's edits or saved card data.
  static const _legacyDefaultUser =
      'd3099a1a2d459ed92c5cc503fd2457e64deb582037314126caf4e308c4ca7f2f';
  static const _legacyCards = {
    'venti': (
      system:
          '7947f4cc58728599a2722f51078b7532567a27178c64261cc98b629da5de78d5',
      user: 'a5ab1b9b1afcf822dd58ff7ac57d20a71f78f83dbe16b8393b4d1b87092f1a8c',
    ),
    'sylphiette': (
      system:
          '4d7470ab4f0205e721a52a72edc79dd49e019790762acf51fb86b17e8a2c31df',
      user: 'b8efbaeec3398dfc035ac6db2abf82b86dc66e0a976e19f32de0a4b974b9761f',
    ),
  };

  static String _fingerprint(String text) =>
      sha256.convert(utf8.encode(text)).toString();

  static bool matchesLegacyCard(String id, String system, String user) {
    final old = _legacyCards[id];
    return old != null &&
        old.system == _fingerprint(system) &&
        old.user == _fingerprint(user);
  }

  static Future<PenpalPromptPreset> forDailyLetter({
    required String system,
    required String user,
  }) async {
    final systemHash = _fingerprint(system);
    final userHash = _fingerprint(user);
    for (final entry in _legacyCards.entries) {
      final oldSystem = entry.value.system == systemHash;
      final oldUser = entry.value.user == userHash;
      if (!oldSystem && !oldUser) continue;
      final preset = await _load(entry.key);
      if (oldSystem) system = preset.system;
      if (oldUser) user = preset.user;
    }
    return PenpalPromptPreset(
      system: system,
      user: userHash == _legacyDefaultUser
          ? ApiSettings.defaultLlmUserPrompt
          : user,
    );
  }

  static Future<PenpalPromptPreset> _load(String id) async {
    final data = jsonDecode(
      await rootBundle.loadString('assets/penpal/$id.json'),
    ) as Map<String, dynamic>;
    return PenpalPromptPreset(
      system: ApiSettings.validateLlmSystemPrompt(data['system'] as String),
      user: ApiSettings.validateLlmUserPrompt(data['user'] as String),
    );
  }
}
