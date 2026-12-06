import 'package:app_ui/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

List<NavigationItemSpec> items(int count) => [
  for (var i = 0; i < count; i++)
    NavigationItemSpec(
      id: 'item$i',
      label: 'Page $i',
      iconBuilder: (selected) =>
          Icon(selected ? Icons.check : Icons.circle_outlined),
    ),
];
PlatformNavigationBar bar({
  List<NavigationItemSpec>? specs,
  String selected = 'item0',
  bool collapsed = false,
  ValueChanged<String>? select,
  Color active = Colors.blue,
  Color inactive = Colors.blueGrey,
}) => PlatformNavigationBar(
  items: specs ?? items(2),
  selectedId: selected,
  collapsed: collapsed,
  onSelect: select ?? (_) {},
  activeColor: active,
  inactiveColor: inactive,
);
void main() {
  test('invalid navigation cannot be constructed in release semantics', () {
    for (final count in [0, 1, 6]) {
      expect(() => bar(specs: items(count)), throwsArgumentError);
    }
    expect(() => bar(selected: 'missing'), throwsArgumentError);
    final duplicate = items(2);
    duplicate[1] = duplicate.first;
    expect(() => bar(specs: duplicate), throwsArgumentError);
  });
  for (final count in [2, 5]) {
    testWidgets(
      '$count independently themed tabs expose selection and clicks',
      (t) async {
        final active = count == 2 ? Colors.blue : Colors.green;
        final inactive = count == 2 ? Colors.blueGrey : Colors.teal;
        String? selected;
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: bar(
                specs: items(count),
                active: active,
                inactive: inactive,
                select: (id) => selected = id,
              ),
            ),
          ),
        );
        final semantic = t
            .widgetList<Semantics>(find.byType(Semantics))
            .where((w) => w.properties.label == 'Page 0')
            .single;
        expect(semantic.properties.selected, isTrue);
        expect(semantic.properties.button, isTrue);
        expect(t.widget<Text>(find.text('Page 0')).style!.color, active);
        expect(t.widget<Text>(find.text('Page 1')).style!.color, inactive);
        for (var i = 0; i < count; i++) {
          expect(find.byKey(Key('tab.item$i')), findsOneWidget);
        }
        await t.tap(find.byKey(const Key('tab.item1')));
        expect(selected, 'item1');
      },
    );
  }
  testWidgets(
    'collapsed targets retain 44 and expanded targets retain 64 minimum height',
    (t) async {
      for (final collapsed in [false, true]) {
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(child: bar(collapsed: collapsed)),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(
          t.getSize(find.byKey(const Key('tab.item0'))).height,
          greaterThanOrEqualTo(collapsed ? 44 : 64),
        );
        expect(find.text('Page 0'), collapsed ? findsNothing : findsOneWidget);
      }
    },
  );
  testWidgets('narrow 2x navigation remains tappable without overflow', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: w!,
        ),
        home: Scaffold(bottomNavigationBar: bar(specs: items(5))),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('tab.item4')));
    expect(t.takeException(), isNull);
  });
}
