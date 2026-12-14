import 'package:sylphy_music/services/sources.dart' show AuthVault;

class MemoryVault extends AuthVault {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String id, String name) async => values['$id.$name'];

  @override
  Future<void> write(String id, String name, String value) async {
    values['$id.$name'] = value;
  }

  @override
  Future<void> delete(String id) async {
    values.removeWhere((key, _) => key.startsWith('$id.'));
  }
}
