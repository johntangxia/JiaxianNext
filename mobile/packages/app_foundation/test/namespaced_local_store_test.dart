import 'package:app_foundation/app_foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('two namespaces isolate read write and remove on one backend', () async {
    final backend = MemoryLocalStore({'petspring.user.v1': 'legacy'});
    final one = NamespacedLocalStore(backend, namespace: 'one.local.v1');
    final two = NamespacedLocalStore(backend, namespace: 'two.local.v1');
    await one.write('counter', '1');
    await two.write('counter', '8');
    expect(await one.read('counter'), '1');
    expect(await two.read('counter'), '8');
    expect(await backend.read('one.local.v1.counter'), '1');
    await one.remove('counter');
    expect(await one.read('counter'), isNull);
    expect(await two.read('counter'), '8');
    expect(await backend.read('petspring.user.v1'), 'legacy');
  });

  test(
    'failed write and remove propagate without changing stored values',
    () async {
      final backend = MemoryLocalStore();
      final one = NamespacedLocalStore(backend, namespace: 'one.local.v1');
      await one.write('counter', '1');
      backend.failWrites = true;
      await expectLater(one.write('counter', '2'), throwsStateError);
      await expectLater(one.remove('counter'), throwsStateError);
      expect(await one.read('counter'), '1');
    },
  );

  test('invalid namespace is rejected at runtime', () {
    for (final namespace in [
      '',
      '.',
      'one.',
      '.one',
      'one..local',
      'one local',
      'one/local',
      'one\u0000local',
    ]) {
      expect(
        () => NamespacedLocalStore(MemoryLocalStore(), namespace: namespace),
        throwsArgumentError,
        reason: namespace,
      );
    }
  });

  test('invalid single-segment keys fail for every operation', () async {
    final store = NamespacedLocalStore(
      MemoryLocalStore(),
      namespace: 'one.local.v1',
    );
    for (final key in ['', 'a.b', 'a:b', '../a', 'a/b', 'a\\b', 'a\n', 'a b']) {
      expect(() => store.read(key), throwsArgumentError);
      expect(() => store.write(key, 'value'), throwsArgumentError);
      expect(() => store.remove(key), throwsArgumentError);
    }
  });

  test('AppIdentity contains consumer identity without business state', () {
    const identity = AppIdentity(
      appId: 'sample_app',
      displayName: 'Sample App',
    );
    expect(identity.appId, 'sample_app');
    expect(identity.displayName, 'Sample App');
  });
}
