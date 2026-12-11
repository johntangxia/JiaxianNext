import 'dart:convert';

import 'package:app_foundation/app_foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jiaxian/data/jiaxian_store.dart';
import 'package:jiaxian/features/agent_terminal/agent_hub_service.dart';
import 'package:jiaxian/features/agent_terminal/agent_notifications.dart';
import 'package:jiaxian/features/agent_terminal/agent_permission_models.dart';
import 'package:jiaxian/features/assistant/hitl_approval_sheet.dart';
import 'package:jiaxian/features/assistant/xiaojia_brain_views.dart';
import 'package:jiaxian/features/assistant/xiaojia_store.dart';
import 'package:jiaxian/features/community/messages_tab.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

HitlApprovalItem _sampleApproval({
  String id = 'hitl_long_1',
  String status = 'pending',
}) =>
    HitlApprovalItem(
      id: id,
      action: '向计算、半导体、光与能源四领域发起超长标题跨频道联合整改 PDCA 派单与首页加权审批',
      scope: 'L3_CONFIRM · pdca.global.manage',
      capability: 'pdca.global.manage',
      actionType: 'pdca_create',
      requesterAccountId: 'acc_admin_01',
      requesterName: '林致远',
      requesterActorType: 'agent',
      payloadSummary: '目标：未来 7 日跨频道自主分发率回升至 62.5%，同时严格遵守脱敏与 L4 硬隔离红线',
      status: status,
      createdAt: '2026-12-11T04:00:00Z',
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AgentHubController.instance.debugResetForTest();
  });

  tearDown(() {
    AgentHubController.instance.debugResetForTest();
  });

  test('1. AgentNotificationService.handleActionResponse 拦截路径穿越/空令牌/非管理员，并保留 step 兼容', () async {
    final sentRequests = <http.Request>[];
    final mockClient = MockClient((request) async {
      sentRequests.add(request);
      return http.Response('{"ok":true}', 200);
    });

    final adminJson = PermissionManifest.adminDefault().toJsonString();
    final memberJson = _memberManifest().toJsonString();

    // 1a. 空令牌 -> Fail-Closed
    SharedPreferences.setMockInitialValues({
      kPrefMacHost: '192.168.100.104',
      kPrefManifestJson: adminJson,
    });
    final rNoTok = await AgentNotificationService.handleActionResponse(
      NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotificationAction,
        actionId: 'hitl_approve',
        payload: jsonEncode({'kind': 'hitl_l3', 'approvalId': 'hitl_ok_1'}),
      ),
      client: mockClient,
    );
    expect(rNoTok, isFalse);
    expect(sentRequests, isEmpty);

    // 1b. 非管理员缓存 Manifest -> Fail-Closed
    SharedPreferences.setMockInitialValues({
      kPrefMacHost: '192.168.100.104',
      kPrefAuthToken: 'tok_member',
      kPrefManifestJson: memberJson,
    });
    final rNonAdmin = await AgentNotificationService.handleActionResponse(
      NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotificationAction,
        actionId: 'hitl_approve',
        payload: jsonEncode({'kind': 'hitl_l3', 'approvalId': 'hitl_ok_1'}),
      ),
      client: mockClient,
    );
    expect(rNonAdmin, isFalse);
    expect(sentRequests, isEmpty);

    // 1c. 路径穿越 approvalId (../policy) -> 白名单拦截
    SharedPreferences.setMockInitialValues({
      kPrefMacHost: '192.168.100.104',
      kPrefAuthToken: 'tok_admin',
      kPrefManifestJson: adminJson,
    });
    final rTraversal = await AgentNotificationService.handleActionResponse(
      NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotificationAction,
        actionId: 'hitl_approve',
        payload: jsonEncode({'kind': 'hitl_l3', 'approvalId': '../policy'}),
      ),
      client: mockClient,
    );
    expect(rTraversal, isFalse);
    expect(sentRequests, isEmpty);

    // 1d. 合法管理员 + 合法 approvalId -> 只信任 prefs 的 macHost（忽略 payload 恶意 macHost）
    final rOk = await AgentNotificationService.handleActionResponse(
      NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotificationAction,
        actionId: 'hitl_approve',
        payload: jsonEncode({
          'kind': 'hitl_l3',
          'approvalId': 'hitl_ok_1',
          'macHost': 'evil.example.com',
        }),
      ),
      client: mockClient,
    );
    expect(rOk, isTrue);
    expect(sentRequests.length, 1);
    expect(
      sentRequests.first.url.toString(),
      'http://192.168.100.104:5192/api/security/approvals/hitl_ok_1/decide',
    );
    expect(jsonDecode(sentRequests.first.body)['decision'], 'approved');

    // 1e. 既有 step 通知动作 100% 向后兼容
    final rStep = await AgentNotificationService.handleActionResponse(
      NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotificationAction,
        actionId: 'ack',
        payload: jsonEncode({'selfCheckText': 'ok'}),
      ),
      client: mockClient,
    );
    expect(rStep, isTrue);
    expect(sentRequests.length, 2);
    expect(sentRequests.last.url.toString(), 'http://192.168.100.104:5192/action');
    expect(jsonDecode(sentRequests.last.body)['buttonId'], 'ack');
  });

  test('2. HitlApprovalItem 4 状态标签完整映射 + debugResetForTest 同步清空 HITL 状态', () {
    expect(HitlApprovalItem.fromJson({'id': 'a', 'status': 'pending'}).statusLabel, '待你确认');
    expect(HitlApprovalItem.fromJson({'id': 'b', 'status': 'approved'}).statusLabel, '已批准执行 ✓');
    expect(HitlApprovalItem.fromJson({'id': 'c', 'status': 'consumed'}).statusLabel, '已核销执行 ✓');
    expect(HitlApprovalItem.fromJson({'id': 'd', 'status': 'rejected'}).statusLabel, '已驳回');

    final hub = AgentHubController.instance;
    hub.securityVersion = 9;
    hub.debugSetPendingApprovalsForTest([_sampleApproval()]);
    expect(hub.pendingApprovals.length, 1);
    expect(hub.pendingHitlCount, 1);

    hub.debugResetForTest();
    expect(hub.pendingApprovals, isEmpty);
    expect(hub.securityVersion, 0);
    expect(hub.debugNotifiedApprovalCountForTest, 0);
  });

  testWidgets('3. 非管理员 (L2) 在 375x812 下 MessagesTab 与 XiaoJiaBrainView 零 HITL 卡片噪音', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final hub = AgentHubController.instance;
    hub.debugSetManifestForTest(_memberManifest(), isConnected: true);
    hub.debugSetPendingApprovalsForTest([_sampleApproval()]);

    final memBackend = MemoryLocalStore();
    final store = await JiaxianStore.load(backend: memBackend);
    final xjStore = await XiaoJiaStore.load(jiaxian: store, backend: memBackend);
    final scrollCtrl = ScrollController();
    addTearDown(scrollCtrl.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessagesTab(
            store: store,
            xiaoJiaStore: xjStore,
            scrollController: scrollCtrl,
            onScrollOffset: (_) {},
            onOpenOperations: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('messages.hitl_card')), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: XiaoJiaBrainView(store: xjStore),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('hitl.approval_card')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('4. 管理员 (L0) 在 375x812 窄屏含长中文文案渲染 HITL 卡片零溢出且批准/驳回回调准确', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final hub = AgentHubController.instance;
    hub.debugSetManifestForTest(PermissionManifest.adminDefault(), isConnected: true);
    hub.debugSetPendingApprovalsForTest([
      _sampleApproval(id: 'hitl_long_1', status: 'pending'),
      _sampleApproval(id: 'hitl_done_2', status: 'consumed'),
    ]);

    final memBackend = MemoryLocalStore();
    final store = await JiaxianStore.load(backend: memBackend);
    final xjStore = await XiaoJiaStore.load(jiaxian: store, backend: memBackend);
    final scrollCtrl = ScrollController();
    addTearDown(scrollCtrl.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessagesTab(
            store: store,
            xiaoJiaStore: xjStore,
            scrollController: scrollCtrl,
            onScrollOffset: (_) {},
            onOpenOperations: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('messages.hitl_card')), findsOneWidget);
    expect(tester.takeException(), isNull);

    final decisions = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: HitlApprovalCard(
              approvals: hub.pendingApprovals,
              canOperate: true,
              onDecide: (id, dec) async {
                decisions.add('$id:$dec');
                return null;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('hitl.approval_card')), findsOneWidget);
    expect(find.text('已核销执行 ✓'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('hitl.approve_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('hitl.reject_btn')));
    await tester.pumpAndSettle();

    expect(decisions, ['hitl_long_1:approved', 'hitl_long_1:rejected']);
    expect(tester.takeException(), isNull);
  });
}
