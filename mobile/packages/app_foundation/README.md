# app_foundation

Public API: `package:app_foundation/app_foundation.dart`.

`LocalStore` preserves exact string read/write/remove behavior; `MemoryLocalStore.failWrites` is available for persistence failure tests. `SharedPreferencesLocalStore` uses asynchronous local preferences, not a credential store.

Wrap **new** state with `NamespacedLocalStore(backend, namespace: 'example.local.v1')`; `counter` becomes `example.local.v1.counter`. Keys are single ASCII letter/digit/underscore/hyphen segments. Namespaces are dot-separated ASCII segments beginning with a letter; no empty segments, controls, spaces or paths. Failures propagate; remove targets one explicit key. There is no clear-all operation or business JSON schema.

Pet Spring keeps its original unwrapped `petspring.user.v1` key and acceptance prefixes. `AppIdentity` is consumer-supplied identity metadata; this package contains no brand assets or business records.
