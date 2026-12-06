# app_ui

Import `package:app_ui/app_ui.dart`. Consumers own all tab IDs, labels, icon builders, colors, business routes, assets and navigation state.

`PlatformNavigationBar` accepts 2–5 unique items and a selected ID present in those items; invalid input throws ArgumentError at construction in debug and release. Its constructor is intentionally non-const to perform runtime validation; the item specifications remain const-capable. It retains `tab.<id>` keys, selected/button semantics and minimum44/64 collapsed/expanded targets.

`PlatformTrackedPage` uses a supplied controller and reports only top-level scroll notifications. `ScrollCollapseTracker` retains hysteresis and reset semantics. `GlassCard` retains the original neutral blur surface. Apps own stack retention, reselect/pop/scroll-to-top and any brand-specific backdrops.
