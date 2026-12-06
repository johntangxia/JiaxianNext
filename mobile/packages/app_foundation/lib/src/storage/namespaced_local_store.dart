import 'local_store.dart';

/// Prefixes only new consumer-owned state. Legacy stores remain unwrapped.
final class NamespacedLocalStore implements LocalStore {
  NamespacedLocalStore(this._delegate, {required this.namespace}) {
    if (!_namespace.hasMatch(namespace)) {
      throw ArgumentError.value(namespace, 'namespace', 'Invalid namespace');
    }
  }
  static final _namespace = RegExp(
    r'^[A-Za-z][A-Za-z0-9_-]*(?:\.[A-Za-z0-9_-]+)*$',
  );
  static final _key = RegExp(r'^[A-Za-z0-9_-]+$');
  final LocalStore _delegate;
  final String namespace;

  String _physical(String key) {
    if (!_key.hasMatch(key)) {
      throw ArgumentError.value(
        key,
        'key',
        'Expected a single storage key segment',
      );
    }
    return '$namespace.$key';
  }

  @override
  Future<String?> read(String key) => _delegate.read(_physical(key));
  @override
  Future<void> write(String key, String value) =>
      _delegate.write(_physical(key), value);
  @override
  Future<void> remove(String key) => _delegate.remove(_physical(key));
}
