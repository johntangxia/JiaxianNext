import 'package:app_foundation/app_foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiaxian/app.dart';
import 'package:jiaxian/data/jiaxian_store.dart';
import 'package:jiaxian/features/assistant/xiaojia_models.dart';
import 'package:jiaxian/features/assistant/xiaojia_pet_room.dart';
import 'package:jiaxian/features/assistant/xiaojia_store.dart';

void main() {
  test(
    'XiaoJiaStore defaults, 5 scenarios, approvals, and LLM presets persist',
    () async {
      final backend = MemoryLocalStore();
      final jiaxian = await JiaxianStore.load(backend: backend);
      final xj = await XiaoJiaStore.load(jiaxian: jiaxian, backend: backend);
      addTearDown(() {
        xj.dispose();
        jiaxian.dispose();
      });

      // Defaults locked by user: 柯基·小橘 + 角落探头默认开启 + 内置离线引擎
      expect(xj.avatarPresetId, 'corgi');
      expect(xj.peekEnabled, isTrue);
      expect(xj.providerId, LlmProviderId.offline);

      // Scenario 1 & 2: Compare saved posts -> creates Artifact
      final initialArtifacts = xj.artifacts.length;
      await xj.sendUserPrompt('把我收藏夹和社区里关于万卡训练与 Agent 工作流的核心帖子做个横向对比表');
      expect(xj.artifacts.length, initialArtifacts + 1);

      // Scenario 3: Notes to Draft + Human-in-the-Loop approval writes to JiaxianStore.drafts
      final initialDrafts = jiaxian.drafts.length;
      await xj.sendUserPrompt('帮我把这段零散笔记整理成一篇发到计算频道的专栏草稿：RoCE网络4MB切片优化');
      final draftApproval = xj.approvals.firstWhere(
        (a) => a.type == XiaoJiaApprovalType.saveDraft,
      );
      await xj.approveAction(draftApproval.id);
      expect(jiaxian.drafts.length, initialDrafts + 1);

      // Scenario 4: Ops diagnosis + Human-in-the-Loop approval creates GrowthTask & ACKs alert
      final initialTasks = jiaxian.growthTasks.length;
      final initialOpenAlerts = jiaxian.openAlertCount;
      await xj.sendUserPrompt('诊断当前运营大盘的核心异常频道，帮我起草增长任务');
      final taskApproval = xj.approvals.firstWhere(
        (a) => a.type == XiaoJiaApprovalType.createGrowthTask,
      );
      await xj.approveAction(taskApproval.id);
      expect(jiaxian.growthTasks.length, initialTasks + 1);
      expect(jiaxian.openAlertCount, initialOpenAlerts - 1);

      // Scenario 5: Switch avatar + configure DeepSeek API key -> survives cold reload
      await xj.setAvatarPreset('panda');
      await xj.configureLlm(
        provider: LlmProviderId.deepseek,
        model: 'deepseek-chat',
        apiKey: 'sk-test-demo-key',
      );
      await xj.addMemory('喜欢每周五看无线与计算对比');

      final reloaded = await XiaoJiaStore.load(
        jiaxian: jiaxian,
        backend: backend,
      );
      addTearDown(reloaded.dispose);
      expect(reloaded.avatarPresetId, 'panda');
      expect(reloaded.providerId, LlmProviderId.deepseek);
      expect(reloaded.selectedModel, 'deepseek-chat');
      expect(reloaded.apiKeyFor(LlmProviderId.deepseek), 'sk-test-demo-key');
      expect(reloaded.memories.first, '喜欢每周五看无线与计算对比');
    },
  );

  test('64 exclusive 3D micro-habitats: 8 pets x 8 non-reusable habitats with non-repeating deck', () {
    const petIds = [
      'corgi',
      'panda',
      'cat',
      'box_pura',
      'pineapple',
      'mint_mate',
      'geek_pura',
      'cream_mate',
    ];
    final seenIds = <String>{};
    final seenPaths = <String>{};

    for (final petId in petIds) {
      final list = getXiaoJiaHabitats(petId);
      expect(list.length, 8);
      for (final h in list) {
        expect(h.petId, petId);
        expect(seenIds.add(h.id), isTrue, reason: 'Duplicate id: ${h.id}');
        expect(
          seenPaths.add(h.assetPath),
          isTrue,
          reason: 'Cross-pet habitat asset reuse: ${h.assetPath}',
        );
        expect(h.assetPath, startsWith('assets/xiaojia/habitats/$petId/'));
      }
    }
    expect(seenIds.length, 64);
    expect(seenPaths.length, 64);

    final deck = XiaoJiaHabitatDeck();
    final firstCycle = [for (var i = 0; i < 8; i++) deck.nextFor('corgi').id];
    expect(firstCycle.toSet().length, 8);
    final ninth = deck.nextFor('corgi').id;
    expect(ninth, isNot(firstCycle.last));
    expect(deck.nextFor('panda').petId, 'panda');
  });

  testWidgets(
    'XiaoJia peek companion opens 4-tab workbench and switches avatar',
    (tester) async {
      final backend = MemoryLocalStore();
      final jiaxian = await JiaxianStore.load(backend: backend);
      final xj = await XiaoJiaStore.load(jiaxian: jiaxian, backend: backend);
      addTearDown(() {
        xj.dispose();
        jiaxian.dispose();
      });

      await tester.pumpWidget(JiaxianApp(store: jiaxian, xiaoJiaStore: xj));
      await tester.pumpAndSettle();

      // Corner peeking companion & topbar XiaoJia entry are mounted
      expect(find.byKey(const Key('xiaojia.peek')), findsOneWidget);
      expect(find.byKey(const Key('home.open_xiaojia')), findsOneWidget);

      // Silent mode initially: 0 text guide pill, tiny textless attract cue visible
      expect(find.byKey(const Key('xiaojia.guide_pill')), findsNothing);
      expect(find.byKey(const Key('xiaojia.attract_cue')), findsOneWidget);

      // Tapping the pet opens the Plan C Liquid Glass guide pill (allow double-tap disambiguation timeout)
      await tester.tap(find.byKey(const Key('xiaojia.peek')));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('xiaojia.guide_pill')), findsOneWidget);

      // Open XiaoJia workbench from topbar entry
      await tester.tap(find.byKey(const Key('home.open_xiaojia')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('screen.xiaojia')), findsOneWidget);

      // Switch to 大脑 tab and pick DeepSeek provider + 熊猫·团子 avatar
      await tester.tap(find.byKey(const Key('droplet.brain')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('xiaojia.avatar.panda')), findsOneWidget);
      expect(
        find.byKey(const Key('xiaojia.provider.deepseek')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('xiaojia.provider.minimax')), findsOneWidget);
      expect(find.byKey(const Key('xiaojia.provider.qwen')), findsOneWidget);
      expect(find.byKey(const Key('xiaojia.provider.kimi')), findsOneWidget);
    },
  );
}
