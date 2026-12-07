import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:jiaxian/main.dart' as app;

Future<void> settle(WidgetTester tester, [int ms = 700]) async {
  final steps = (ms / 100).ceil();
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('XiaoJia Full E2E Feature & UI Occlusion Audit on iPhone Pro Max', (
    tester,
  ) async {
    final errors = <String>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      errors.add(details.exceptionAsString());
      prevOnError?.call(details);
    };
    addTearDown(() {
      FlutterError.onError = prevOnError;
    });

    app.main();
    await settle(tester, 1800);
    if (Platform.isAndroid) {
      await binding.convertFlutterSurfaceToImage();
      await settle(tester, 400);
    }

    final view = tester.view;
    final logicalSize = view.physicalSize / view.devicePixelRatio;
    final pad = view.padding;
    final topInset = pad.top / view.devicePixelRatio;
    final bottomInset = pad.bottom / view.devicePixelRatio;
    debugPrint(
      'AUDIT_DEVICE: logical=${logicalSize.width.toStringAsFixed(1)}x${logicalSize.height.toStringAsFixed(1)} '
      'dpr=${view.devicePixelRatio} topInset=${topInset.toStringAsFixed(1)} bottomInset=${bottomInset.toStringAsFixed(1)}',
    );

    // 1. Home idle state with corner XiaoJia peek
    final peekFinder = find.byKey(const Key('xiaojia.peek'));
    expect(peekFinder, findsOneWidget);
    final peekRect = tester.getRect(peekFinder);
    debugPrint('AUDIT_RECT xiaojia.peek = $peekRect');
    await binding.takeScreenshot('01_home_peek_idle');

    // 2. Tap XiaoJia corner pet -> open guide pill
    await tester.tap(peekFinder);
    await settle(tester, 900);
    final pillFinder = find.byKey(const Key('xiaojia.guide_pill'));
    if (pillFinder.evaluate().isNotEmpty) {
      final pillRect = tester.getRect(pillFinder.first);
      debugPrint('AUDIT_RECT xiaojia.guide_pill = $pillRect');
    } else {
      debugPrint('AUDIT_WARN: guide_pill did not appear after tapping xiaojia.peek');
    }
    await binding.takeScreenshot('02_home_guide_pill');

    // 3. Tap guide_next if present
    final nextFinder = find.byKey(const Key('xiaojia.guide_next'));
    if (nextFinder.evaluate().isNotEmpty) {
      await tester.tap(nextFinder.first);
      await settle(tester, 700);
    }
    await binding.takeScreenshot('03_home_guide_next');

    // 4. Open XiaoJia 4-Tab Workbench via topbar button
    final openBtn = find.byKey(const Key('home.open_xiaojia'));
    expect(openBtn, findsOneWidget);
    await tester.tap(openBtn);
    await settle(tester, 900);
    expect(find.byKey(const Key('screen.xiaojia')), findsOneWidget);
    await binding.takeScreenshot('04_workbench_feed');

    // 5. Switch to Tab 2: Chat
    final chatTab = find.byKey(const Key('droplet.chat'));
    if (chatTab.evaluate().isNotEmpty) {
      await tester.tap(chatTab);
      await settle(tester, 700);
    }
    await binding.takeScreenshot('05_workbench_chat_initial');

    // 6. Send a real prompt in Chat (draft scenario -> triggers approval card!)
    final inputFinder = find.byKey(const Key('xiaojia.input'));
    final sendFinder = find.byKey(const Key('xiaojia.send'));
    if (inputFinder.evaluate().isNotEmpty && sendFinder.evaluate().isNotEmpty) {
      await tester.enterText(
        inputFinder,
        '帮我把这段笔记整理成计算频道专栏草稿：RoCE网络4MB切片优化',
      );
      await settle(tester, 300);
      await tester.tap(sendFinder);
      await settle(tester, 1500);
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(tester, 500);
    }
    await binding.takeScreenshot('06_workbench_chat_reply_approval');

    // Approve action if visible
    final approveFinder = find.byKey(const Key('xiaojia.approve.saveDraft'));
    if (approveFinder.evaluate().isNotEmpty) {
      await tester.ensureVisible(approveFinder.first);
      await settle(tester, 300);
      await tester.tap(approveFinder.first);
      await settle(tester, 800);
    }

    // 7. Switch to Tab 3: Skills
    final skillsTab = find.byKey(const Key('droplet.skills'));
    if (skillsTab.evaluate().isNotEmpty) {
      await tester.tap(skillsTab);
      await settle(tester, 700);
    }
    await binding.takeScreenshot('07_workbench_skills');

    // 8. Switch to Tab 4: Brain (Avatar Studio + LLM Presets)
    final brainTab = find.byKey(const Key('droplet.brain'));
    if (brainTab.evaluate().isNotEmpty) {
      await tester.tap(brainTab);
      await settle(tester, 700);
    }
    await binding.takeScreenshot('08_workbench_brain_top');

    // Switch avatar to Panda & scroll down to check LLM presets & memory
    final pandaBtn = find.byKey(const Key('xiaojia.avatar.panda'));
    if (pandaBtn.evaluate().isNotEmpty) {
      await tester.tap(pandaBtn);
      await settle(tester, 600);
    }
    final scrollable = find.byType(Scrollable);
    if (scrollable.evaluate().isNotEmpty) {
      await tester.drag(scrollable.last, const Offset(0, -480));
      await settle(tester, 600);
    }
    await binding.takeScreenshot('09_workbench_brain_scrolled');

    debugPrint('AUDIT_FLUTTER_ERRORS_COUNT=${errors.length}');
    for (final e in errors) {
      debugPrint('AUDIT_FLUTTER_ERROR: $e');
    }
  });
}
