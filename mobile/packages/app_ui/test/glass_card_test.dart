import 'package:app_ui/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('glass decoration preserves interactive consumer content', (
    t,
  ) async {
    var clicked = false;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: GlassCard(
              child: FilledButton(
                onPressed: () => clicked = true,
                child: const Text('Action'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Action'));
    expect(clicked, isTrue);
    expect(t.takeException(), isNull);
  });
}
