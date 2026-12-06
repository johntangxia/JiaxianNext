import 'local_store.dart';

class MemoryLocalStore implements LocalStore {
  MemoryLocalStore([Map<String, String>? initial]) : _values = {...?initial};
  final Map<String, String> _values;
  bool failWrites = false;
  @override
  Future<String?> read(String key) async => _values[key];
  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw StateError('Storage unavailable');
    _values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    if (failWrites) throw StateError('Storage unavailable');
    _values.remove(key);
  }
}
