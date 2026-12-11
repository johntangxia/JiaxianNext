import 'package:app_foundation/app_foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jiaxian/data/jiaxian_store.dart';
import 'package:jiaxian/features/agent_terminal/agent_hub_service.dart';
import 'package:jiaxian/features/agent_terminal/agent_notifications.dart';
import 'package:jiaxian/features/agent_terminal/agent_permission_models.dart';
import 'package:jiaxian/features/assistant/xiaojia_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    AgentHubController.instance.debugResetForTest();
  });

  test('PermissionManifest enforces L0/L1/L2 tiers and offline Fail-Closed', () {
    final admin = PermissionManifest.adminDefault();
    expect(admin.hasCapability('admin.permissions.manage'), isTrue);
    expect(admin.canMutate('pdca.global.manage', online: true), isTrue);
    expect(admin.canMutate('pdca.global.manage', online: false), isFalse);
    expect(admin.canMutate('admin.permissions.manage', online: false), isFalse);
    expect(admin.canMutate('personal.assistant', online: false), isTrue);

    final lead = PermissionManifest.channelLeadDefault(
      channelId: 'semiconductor',
      channelName: '半导体',
      mascotTitle: '晶圆小白熊',
      displayName: '陈明轩',
    );
    expect(lead.isChannelTier, isTrue);
    expect(lead.allowSkinPicker, isFalse);
    expect(lead.canViewAnyOps, isTrue);
    expect(lead.canViewGlobalMetrics, isFalse);

    final member = PermissionManifest.memberDefault();
    expect(member.canViewAnyOps, isFalse);
    expect(member.canViewSandbox, isFalse);
    expect(member.allowSkinPicker, isTrue);
    expect(member.capabilities, {'personal.assistant'});

    // JSON round-trip
    final parsed = PermissionManifest.tryParseJsonString(lead.toJsonString());
    expect(parsed, isNotNull);
    expect(parsed!.accountId, 'acc_lead_semiconductor');
    expect(parsed.capabilities, lead.capabilities);
  });

  test('Account session vs demo seat: member never gets agentId overwritten by room update', () {
    final hub = AgentHubController.instance;
    hub.debugSetManifestForTest(
      PermissionManifest.memberDefault(),
      isConnected: true,
      seatFollow: true,
    );
    hub.agentId = 'ai-rd';
    expect(hub.effectiveDemoSeatFollow, isFalse);

    hub.debugHandleRoomUpdateForTest(
      const DeviceHubState(
        permissionsVersion: 1,
        scenarioId: 'l1',
        partnerRole: 'ops',
        scenarios: [],
        phase: 'dispatched',
        iphoneChecked: false,
        androidChecked: false,
        iphoneAcked: false,
        androidAcked: false,
        macOnline: true,
        iphoneOnline: true,
        androidOnline: true,
        iphoneAgentId: 'semiconductor',
        androidAgentId: 'compute',
        iphonePartnerName: '陈明轩',
        androidPartnerName: '周毅',
        iphonePartnerMode: 'human',
        androidPartnerMode: 'human',
        decision: null,
        prompts: {},
        messages: [],
      ),
    );
    expect(hub.agentId, 'ai-rd');
  });

  test('XiaoJiaStore DataScope hides global ops alerts for L2 regular member', () async {
    final mem = MemoryLocalStore();
    final jiaxian = await JiaxianStore.load(backend: mem);
    final xj = await XiaoJiaStore.load(jiaxian: jiaxian, backend: mem);

    AgentHubController.instance.debugSetManifestForTest(
      PermissionManifest.memberDefault(),
      isConnected: true,
    );
    expect(xj.feedItems.any((f) => f.title.contains('自主分发')), isFalse);
    expect(xj.automations.any((a) => a.title.contains('运营')), isFalse);
    expect(xj.activityLogs.any((l) => l.detail.contains('无线频道自主分发')), isFalse);
    expect(xj.scopedMemories.any((m) => m.contains('运营分析大盘')), isFalse);
  });

  test('Background notification helper reads latest kPrefAuthToken after reload', () async {
    SharedPreferences.setMockInitialValues({
      kPrefAuthToken: 'v1.samplePayload.sampleSig',
    });
    final tok = await AgentNotificationService.readLatestAuthToken();
    expect(tok, 'v1.samplePayload.sampleSig');
  });
}
