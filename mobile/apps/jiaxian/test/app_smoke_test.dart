import 'package:app_foundation/app_foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiaxian/app.dart';
import 'package:jiaxian/data/jiaxian_store.dart';

void main() {
  testWidgets('5-Tab community navigation and operations cockpit portal work', (
    tester,
  ) async {
    final backend = MemoryLocalStore();
    final store = await JiaxianStore.load(backend: backend);
    addTearDown(store.dispose);

    await tester.pumpWidget(JiaxianApp(store: store));
    await tester.pumpAndSettle();

    // Verify all 5 bottom navigation tabs exist
    expect(find.byKey(const Key('tab.home')), findsOneWidget);
    expect(find.byKey(const Key('tab.video')), findsOneWidget);
    expect(find.byKey(const Key('tab.publish')), findsOneWidget);
    expect(find.byKey(const Key('tab.messages')), findsOneWidget);
    expect(find.byKey(const Key('tab.profile')), findsOneWidget);

    // Switch channel using FluidDropletBar to 热榜
    await tester.tap(find.byKey(const Key('droplet.trending')));
    await tester.pumpAndSettle();
    expect(find.text('全站热榜'), findsOneWidget);

    // Switch to 视频 tab
    await tester.tap(find.byKey(const Key('tab.video')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('screen.video')), findsOneWidget);

    // Switch to 发布 tab and publish a new post
    await tester.tap(find.byKey(const Key('tab.publish')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('publish.title')),
      'Flutter 双端液态玻璃实战测试帖',
    );
    await tester.enterText(
      find.byKey(const Key('publish.body')),
      '这是通过 Widget 测试发布的正文内容，用于验证持久化与首页同步。',
    );
    await tester.tap(find.byKey(const Key('publish.submit')));
    await tester.pumpAndSettle();

    // Should return to Home tab
    expect(find.byKey(const Key('screen.home')), findsOneWidget);

    // Switch to 消息 tab
    await tester.tap(find.byKey(const Key('tab.messages')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('screen.messages')), findsOneWidget);

    // Switch to 我的 tab and open 运营分析平台 ↗
    await tester.tap(find.byKey(const Key('tab.profile')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile.open_operations')), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile.open_operations')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('screen.operations')), findsOneWidget);
    expect(find.text('运营分析平台'), findsOneWidget);

    // Navigate inside Operations Cockpit modules via FluidDropletBar
    await tester.tap(find.byKey(const Key('droplet.visit-flow')));
    await tester.pumpAndSettle();
    expect(find.text('入口 → 频道流体管道图'), findsOneWidget);

    await tester.tap(find.byKey(const Key('droplet.channels')));
    await tester.pumpAndSettle();
    expect(find.text('频道健康度竞赛领奖台'), findsOneWidget);

    await tester.tap(find.byKey(const Key('droplet.people')));
    await tester.pumpAndSettle();
    expect(find.text('读者同期群留存热力表（W0 ~ W6）'), findsOneWidget);

    await tester.tap(find.byKey(const Key('droplet.growth')));
    await tester.pumpAndSettle();
    expect(find.text('增长预警中心'), findsOneWidget);

    // Verify persistence across cold reload using the same MemoryLocalStore
    await store.setGlassClarity(0.85);
    final restored = await JiaxianStore.load(backend: backend);
    addTearDown(restored.dispose);
    expect(restored.glassClarity, closeTo(0.85, 0.01));
    expect(
      restored.myPublishedPosts.any((p) => p.title.contains('Flutter 双端液态玻璃')),
      isTrue,
    );
  });

  test(
    'JiaxianStore persists alert handling and growth task creation',
    () async {
      final backend = MemoryLocalStore();
      final store = await JiaxianStore.load(backend: backend);
      addTearDown(store.dispose);

      final initialOpen = store.openAlertCount;
      final firstOpen = store.alerts.firstWhere((a) => a.status == 'OPEN');
      await store.updateAlertStatus(firstOpen.id, 'ACK');
      expect(store.openAlertCount, initialOpen - 1);

      await store.createGrowthTask(
        title: '移动端专项增长测试任务',
        channelName: '计算',
        taskType: 'ENCOURAGE_POSTING',
        targetValue: 320,
      );

      final restored = await JiaxianStore.load(backend: backend);
      addTearDown(restored.dispose);
      expect(restored.openAlertCount, initialOpen - 1);
      expect(restored.growthTasks.any((t) => t.title == '移动端专项增长测试任务'), isTrue);
    },
  );

  testWidgets('interruptible spring droplet switching and dock scrub work', (
    tester,
  ) async {
    final backend = MemoryLocalStore();
    final store = await JiaxianStore.load(backend: backend);
    addTearDown(store.dispose);

    await tester.pumpWidget(JiaxianApp(store: store));
    await tester.pumpAndSettle();

    // Rapid mid-flight channel retargeting (A -> B -> C without settling between taps)
    await tester.tap(find.byKey(const Key('droplet.trending')));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const Key('droplet.live')));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const Key('droplet.ai-learning')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('screen.home')), findsOneWidget);

    // Horizontal drag-scrub across LiquidBottomDock from 首页 toward 我的
    final homeTabCenter = tester.getCenter(find.byKey(const Key('tab.home')));
    final profileTabCenter = tester.getCenter(
      find.byKey(const Key('tab.profile')),
    );
    await tester.dragFrom(homeTabCenter, profileTabCenter - homeTabCenter);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile.open_operations')), findsOneWidget);

    // 120Hz in-memory preview does not block or throw
    store.previewGlassClarity(0.92);
    await tester.pump();
    expect(store.glassClarity, closeTo(0.92, 0.001));
  });
}
