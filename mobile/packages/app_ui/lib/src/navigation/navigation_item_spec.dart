import 'package:flutter/widgets.dart';

final class NavigationItemSpec {
  const NavigationItemSpec({
    required this.id,
    required this.label,
    required this.iconBuilder,
  });
  final String id, label;
  final Widget Function(bool selected) iconBuilder;
}
