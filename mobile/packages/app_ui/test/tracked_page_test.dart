import 'package:app_ui/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'external controller works and nested depth does not collapse navigation',
    (t) async {
      final outer = ScrollController(), inner = ScrollController();
      addTearDown(outer.dispose);
      addTearDown(inner.dispose);
      final reports = <double>[];
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PlatformTrackedPage(
              controller: outer,
              onScroll: reports.add,
              child: Column(
                children: [
                  SizedBox(
                    height: 180,
                    width: double.infinity,
                    child: SingleChildScrollView(
                      key: const Key('inner'),
                      controller: inner,
                      child: const SizedBox(height: 1000),
                    ),
                  ),
                  const SizedBox(height: 1000),
                ],
              ),
            ),
          ),
        ),
      );
      await t.drag(find.byKey(const Key('inner')), const Offset(0, -80));
      await t.pumpAndSettle();
      expect(inner.offset, greaterThan(0));
      expect(reports, isEmpty);
      outer.jumpTo(120);
      await t.pumpAndSettle();
      expect(outer.offset, 120);
      expect(reports, contains(120));
    },
  );
  testWidgets('narrow 2x tracked content can scroll to a reachable action', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    var clicked = false;
    await t.pumpWidget(
      MaterialApp(
        builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: w!,
        ),
        home: Scaffold(
          body: PlatformTrackedPage(
            controller: controller,
            onScroll: (_) {},
            child: Column(
              children: [
                const Text('A reusable page with long consumer text'),
                const SizedBox(height: 900),
                FilledButton(
                  onPressed: () => clicked = true,
                  child: const Text('Continue'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await t.scrollUntilVisible(find.text('Continue'), 200);
    await t.tap(find.text('Continue'));
    expect(clicked, isTrue);
    expect(t.takeException(), isNull);
  });
}
