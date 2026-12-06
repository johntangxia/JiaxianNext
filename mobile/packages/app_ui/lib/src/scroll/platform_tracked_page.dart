import 'package:flutter/material.dart';

class PlatformTrackedPage extends StatelessWidget {
  const PlatformTrackedPage({
    super.key,
    required this.controller,
    required this.onScroll,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });
  final ScrollController controller;
  final ValueChanged<double> onScroll;
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.depth == 0) onScroll(n.metrics.pixels);
        return false;
      },
      child: SingleChildScrollView(
        controller: controller,
        padding: padding,
        child: child,
      ),
    ),
  );
}
