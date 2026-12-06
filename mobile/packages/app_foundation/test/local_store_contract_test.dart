import 'package:app_foundation/app_foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final kind in ['memory', 'preferences']) {
    test(
      '$kind LocalStore preserves arbitrary legacy keys and exact strings',
      () async {
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        final LocalStore store = kind == 'memory'
            ? MemoryLocalStore()
            : SharedPreferencesLocalStore();
        const key = 'petspring.user.v1';
        expect(await store.read(key), isNull);
        const value = ' {"schema":1,"name":"Synthetic"} ';
        await store.write(key, value);
        expect(await store.read(key), value);
        await store.write('other', 'independent');
        await store.remove(key);
        expect(await store.read(key), isNull);
        expect(await store.read('other'), 'independent');
      },
    );
  }
}
