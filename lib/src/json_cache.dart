abstract class JsonCache {
  Future<String?> read(String key);

  Future<void> write(String key, String value);
}

class MemoryJsonCache implements JsonCache {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }
}
