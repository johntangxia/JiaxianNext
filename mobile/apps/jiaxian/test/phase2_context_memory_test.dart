import 'package:app_foundation/app_foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiaxian/data/jiaxian_store.dart';
import 'package:jiaxian/features/agent_terminal/agent_hub_service.dart';
import 'package:jiaxian/features/agent_terminal/agent_permission_models.dart';
import 'package:jiaxian/features/assistant/xiaojia_brain_views.dart';
import 'package:jiaxian/features/assistant/xiaojia_models.dart';
import 'package:jiaxian/features/assistant/xiaojia_store.dart';
import 'package:jiaxian/features/assistant/xiaojia_workbench_screen.dart';

PermissionManifest _personalManifest(String accountId, String displayName) =>
    PermissionManifest(
      accountId: accountId,
      displayName: displayName,
      title: '社区成员',
      roleBucket: 'member',
      roleTierLabel: '普通用户 (L2)',
      contextId: 'personal:$accountId',
      tier: 'L2_PERSONAL',
      manifestVersion: 2,
      memoryNamespace: 'personal:$accountId',
      dataScopeLevel: 'self',
      channelIds: const [],
      canViewGlobalMetrics: false,
      canViewAuditLog: false,
      capabilities: const {'personal.assistant'},
      actionPolicy: const {'personal.assistant': AgentAutonomyLevel.l1Auto},
      agentName: '$displayName的个人分身',
      roleTitle: '稼先社区个人助手',
      mascotType: 'personal',
      mascotId: 'corgi',
      allowSkinPicker: true,
      allowedTabs: const ['feed', 'chat', 'skills', 'brain'],
    );

void main() {
  setUp(() {
    AgentHubController.instance.debugResetForTest();
  });

  tearDown(() {
    AgentHubController.instance.debugResetForTest();
  });

  test('1. XiaoJiaStore 按 accountId__contextId 隔离记忆与皮肤，公私切换零串台', () async {
    final memBackend = MemoryLocalStore();
    final jiaxian = await JiaxianStore.load(backend: memBackend);
    final store = await XiaoJiaStore.load(jiaxian: jiaxian, backend: memBackend);

    // Admin global context
    await store.addMemory('全站治理专属记忆_M1');
    await store.setAvatarPreset('panda');
    expect(store.memories.first, '全站治理专属记忆_M1');
    expect(store.avatarPresetId, 'panda');

    // Switch same account to personal context
    AgentHubController.instance.debugSetManifestForTest(
      _personalManifest('acc_admin_01', '林致远'),
    );
    await store.syncScopeNow();
    expect(store.memories, isNot(contains('全站治理专属记忆_M1')));
    expect(store.avatarPresetId, 'corgi');

    await store.addMemory('林致远私有日记_P1');
    await store.setAvatarPreset('cat');

    // Switch back to global context -> global memories & avatar preserved, no private leak
    AgentHubController.instance.debugSetManifestForTest(
      PermissionManifest.adminDefault(),
    );
    await store.syncScopeNow();
    expect(store.memories, contains('全站治理专属记忆_M1'));
    expect(store.memories, isNot(contains('林致远私有日记_P1')));
    expect(store.avatarPresetId, 'panda');

    store.dispose();
  });

  testWidgets('2. apiKeys 按 accountId 隔离且 XiaoJiaBrainView 切账号自动清空表单与隐藏明文', (
    tester,
  ) async {
    final memBackend = MemoryLocalStore();
    final jiaxian = await JiaxianStore.load(backend: memBackend);
    final store = await XiaoJiaStore.load(jiaxian: jiaxian, backend: memBackend);

    final leadA = PermissionManifest.channelLeadDefault(
      channelId: 'semiconductor',
      channelName: '半导体',
      mascotTitle: '晶圆小白熊',
      displayName: '陈明轩',
    );
    AgentHubController.instance.debugSetManifestForTest(leadA);
    await store.syncScopeNow();

    await store.configureLlm(
      provider: LlmProviderId.deepseek,
      model: 'deepseek-chat',
      apiKey: 'sk-account-a-secret',
    );
    expect(store.apiKeyFor(LlmProviderId.deepseek), 'sk-account-a-secret');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: XiaoJiaBrainView(store: store),
          ),
        ),
      ),
    );
    await tester.pump();
    final keyFieldBefore = tester.widget<TextField>(find.byKey(const Key('xiaojia.api_key')));
    expect(keyFieldBefore.controller?.text, 'sk-account-a-secret');

    // Switch to Account B taking over the same semiconductor channel
    const leadB = PermissionManifest(
      accountId: 'acc_expert_semiconductor_01',
      displayName: '沈清和',
      title: '半导体频道负责人',
      roleBucket: 'lead',
      roleTierLabel: '频道负责人 (L1)',
      contextId: 'channel:semiconductor',
      tier: 'L1_CHANNEL',
      manifestVersion: 3,
      memoryNamespace: 'channel:semiconductor',
      dataScopeLevel: 'channel',
      channelIds: ['semiconductor'],
      canViewGlobalMetrics: false,
      canViewAuditLog: false,
      capabilities: {'analytics.channel.read', 'sandbox.view', 'personal.assistant'},
      actionPolicy: {},
      agentName: '半导体 Agent',
      roleTitle: '半导体频道负责人 1+1 搭档',
      mascotType: 'channel',
      mascotId: 'semiconductor',
      allowSkinPicker: false,
      allowedTabs: ['feed', 'chat', 'pdca', 'skills', 'brain'],
    );
    AgentHubController.instance.debugSetManifestForTest(leadB);
    await store.syncScopeNow();
    await tester.pump();

    expect(store.apiKeyFor(LlmProviderId.deepseek), isEmpty);
    expect(store.providerId, LlmProviderId.offline);
    // Provider reset to offline so api_key TextField is hidden & never leaks A's secret
    expect(find.byKey(const Key('xiaojia.api_key')), findsNothing);

    store.dispose();
  });

  test('3. AgentHubController 处理 contextRevoked == true 自动触发优雅回落至 personal', () async {
    final hub = AgentHubController.instance;
    String? switchedTarget;

    final fallbackManifest = _personalManifest('acc_lead_semiconductor', '陈明轩');
    final ok = await hub.debugApplyPermissionsPayloadForTest(
      {
        'contextRevoked': true,
        'activeContextId': 'personal:acc_lead_semiconductor',
        'availableContexts': [
          {
            'contextId': 'personal:acc_lead_semiconductor',
            'tier': 'L2_PERSONAL',
            'label': '陈明轩的个人分身',
            'channelId': null,
            'memoryNamespace': 'personal:acc_lead_semiconductor',
          },
        ],
        'manifest': fallbackManifest.toJson(),
        'permissionsVersion': 5,
      },
      onSwitchContext: (targetCtx) async {
        switchedTarget = targetCtx;
        hub.debugSetManifestForTest(fallbackManifest);
        return true;
      },
    );

    expect(ok, isTrue);
    expect(switchedTarget, 'personal:acc_lead_semiconductor');
    expect(hub.manifest.contextId, 'personal:acc_lead_semiconductor');
  });

  testWidgets('4. XiaoJiaWorkbenchScreen 多视角在 375px 窄屏渲染公私切换微条无溢出，单视角普通用户隐藏', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final memBackend = MemoryLocalStore();
    final jiaxian = await JiaxianStore.load(backend: memBackend);
    final store = await XiaoJiaStore.load(jiaxian: jiaxian, backend: memBackend);

    // Admin has 2 contexts -> context switcher visible & zero overflow
    AgentHubController.instance.debugSetManifestForTest(
      PermissionManifest.adminDefault(),
    );
    await store.syncScopeNow();

    await tester.pumpWidget(
      MaterialApp(
        home: XiaoJiaWorkbenchScreen(store: store, initialTab: 'feed'),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('xiaojia.context_switcher')), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Single-context regular member -> context switcher hidden
    AgentHubController.instance.debugSetManifestForTest(
      _personalManifest('acc_member_ai-rd_01', '苏晴'),
    );
    await store.syncScopeNow();
    await tester.pump();
    expect(find.byKey(const Key('xiaojia.context_switcher')), findsNothing);
    expect(tester.takeException(), isNull);

    store.dispose();
  });

  test('5. store.dispose() 后严格注销 AgentHubController 监听器，不再触发已销毁异常', () async {
    final memBackend = MemoryLocalStore();
    final jiaxian = await JiaxianStore.load(backend: memBackend);
    final store = await XiaoJiaStore.load(jiaxian: jiaxian, backend: memBackend);

    store.dispose();

    // Mutating AgentHubController after dispose must not throw FlutterError
    expect(
      () => AgentHubController.instance.debugSetManifestForTest(
        _personalManifest('acc_member_compute_01', '测试成员'),
      ),
      returnsNormally,
    );
  });
}
