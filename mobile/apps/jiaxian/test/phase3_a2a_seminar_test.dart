import 'package:app_foundation/app_foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiaxian/data/jiaxian_store.dart';
import 'package:jiaxian/features/agent_terminal/agent_hub_service.dart';
import 'package:jiaxian/features/agent_terminal/agent_permission_models.dart';
import 'package:jiaxian/features/assistant/seminar_collab_sheet.dart';
import 'package:jiaxian/features/assistant/xiaojia_store.dart';
import 'package:jiaxian/features/assistant/xiaojia_workbench_screen.dart';
import 'package:jiaxian/features/community/messages_tab.dart';
import 'package:jiaxian/features/community/post_detail_screen.dart';

PermissionManifest _memberManifest() => const PermissionManifest(
      accountId: 'acc_member_ai-rd_01',
      displayName: '苏晴',
      title: 'AI研发社区全栈开发者',
      roleBucket: 'member',
      roleTierLabel: '普通用户 (L2)',
      contextId: 'personal:acc_member_ai-rd_01',
      tier: 'L2_PERSONAL',
      manifestVersion: 3,
      memoryNamespace: 'personal:acc_member_ai-rd_01',
      dataScopeLevel: 'self',
      channelIds: [],
      canViewGlobalMetrics: false,
      canViewAuditLog: false,
      capabilities: {'personal.assistant'},
      actionPolicy: {'personal.assistant': AgentAutonomyLevel.l1Auto},
      agentName: '苏晴的个人分身',
      roleTitle: '稼先社区个人助手',
      mascotType: 'personal',
      mascotId: 'corgi',
      allowSkinPicker: true,
      allowedTabs: ['feed', 'chat', 'skills', 'brain'],
    );

PermissionManifest _expertManifest() => const PermissionManifest(
      accountId: 'acc_expert_semiconductor_01',
      displayName: '沈清和',
      title: '半导体钻石认证专家',
      roleBucket: 'expert',
      roleTierLabel: '认证专家 (L2+)',
      contextId: 'personal:acc_expert_semiconductor_01',
      tier: 'L2_PERSONAL',
      manifestVersion: 3,
      memoryNamespace: 'personal:acc_expert_semiconductor_01',
      dataScopeLevel: 'self',
      channelIds: ['semiconductor'],
      canViewGlobalMetrics: false,
      canViewAuditLog: false,
      capabilities: {'sandbox.view', 'seminar.participate', 'personal.assistant'},
      actionPolicy: {'seminar.participate': AgentAutonomyLevel.l1Auto},
      agentName: '沈清和的个人分身',
      roleTitle: '认证专家个人分身',
      mascotType: 'personal',
      mascotId: 'corgi',
      allowSkinPicker: true,
      allowedTabs: ['feed', 'chat', 'skills', 'brain'],
    );

SeminarInvitation _sampleInvitation() => const SeminarInvitation(
      id: 'sem_test_1',
      channelId: 'semiconductor',
      channelName: '半导体',
      topic: 'AI DC 2.5D 封装热阻与良率权衡',
      question: '请结合一线实测数据给建议',
      inviterAccountId: 'acc_lead_semiconductor',
      inviterName: '陈明轩',
      expertAccountId: 'acc_expert_semiconductor_01',
      expertName: '沈清和',
      status: 'invited',
      draftText: '',
      referencedMemoryCount: 0,
      finalText: '',
      createdAt: '2026-12-11T03:00:00Z',
    );

void main() {
  setUp(() {
    AgentHubController.instance.debugResetForTest();
  });

  tearDown(() {
    AgentHubController.instance.debugResetForTest();
  });

  testWidgets('1. 普通用户 (L2) 在 375x812 下 MessagesTab 与工作台零后台运营/研讨噪音且无溢出', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final memBackend = MemoryLocalStore();
    final jiaxian = await JiaxianStore.load(backend: memBackend);
    final xjStore = await XiaoJiaStore.load(jiaxian: jiaxian, backend: memBackend);

    AgentHubController.instance.debugSetManifestForTest(_memberManifest());
    AgentHubController.instance.debugSetSeminarInvitationsForTest([_sampleInvitation()]);
    await xjStore.syncScopeNow();

    final sc = ScrollController();
    addTearDown(sc.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessagesTab(
            store: jiaxian,
            xiaoJiaStore: xjStore,
            scrollController: sc,
            onScrollOffset: (_) {},
            onOpenOperations: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('messages.seminar_card')), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MaterialApp(
        home: XiaoJiaWorkbenchScreen(store: xjStore, initialTab: 'feed'),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('seminar.collab_card')), findsNothing);
    expect(find.textContaining('2.5D 1+1 室内工位'), findsNothing);
    expect(find.textContaining('个人简报'), findsOneWidget);
    expect(tester.takeException(), isNull);

    xjStore.dispose();
  });

  testWidgets('2. 认证专家 (L2+) 收到邀请后在消息页与协同面板走通预研与本人确认回传', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final memBackend = MemoryLocalStore();
    final jiaxian = await JiaxianStore.load(backend: memBackend);
    final xjStore = await XiaoJiaStore.load(jiaxian: jiaxian, backend: memBackend);

    AgentHubController.instance.debugSetManifestForTest(_expertManifest());
    AgentHubController.instance.debugSetSeminarInvitationsForTest([_sampleInvitation()]);
    await xjStore.syncScopeNow();

    final sc = ScrollController();
    addTearDown(sc.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessagesTab(
            store: jiaxian,
            xiaoJiaStore: xjStore,
            scrollController: sc,
            onScrollOffset: (_) {},
            onOpenOperations: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('messages.seminar_card')), findsOneWidget);

    String? submittedText;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SeminarCollabCard(
            onPreResearchOverride: (_) async => '基于私有记忆生成的封装预研草稿',
            onSubmitOverride: (_, text) async {
              submittedText = text;
              return null;
            },
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('seminar.collab_card')), findsOneWidget);

    await tester.tap(find.text('立即打开预研草稿与本人确认回传'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('seminar.preresearch_btn')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('seminar.submit_btn')));
    await tester.pump();

    expect(submittedText, '基于私有记忆生成的封装预研草稿');
    expect(tester.takeException(), isNull);

    xjStore.dispose();
  });

  testWidgets('3. PostDetailScreen 在 375x812 窄屏零溢出且一键沉淀读帖笔记到隔离记忆', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final memBackend = MemoryLocalStore();
    final jiaxian = await JiaxianStore.load(backend: memBackend);
    final xjStore = await XiaoJiaStore.load(jiaxian: jiaxian, backend: memBackend);

    AgentHubController.instance.debugSetManifestForTest(_memberManifest());
    await xjStore.syncScopeNow();

    final post = jiaxian.allPosts.first;
    await tester.pumpWidget(
      MaterialApp(
        home: PostDetailScreen(
          post: post,
          store: jiaxian,
          xiaoJiaStore: xjStore,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('个人分身'), findsOneWidget);
    expect(find.byKey(const Key('post_detail.save_note')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('post_detail.save_note')));
    await tester.pump();

    expect(xjStore.memories.first, contains('【读帖笔记'));
    expect(xjStore.memories.first, contains(post.title));
    expect(xjStore.activeNamespace, 'personal:acc_member_ai-rd_01');

    xjStore.dispose();
  });
}
