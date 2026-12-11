import 'package:flutter_test/flutter_test.dart';
import 'package:jiaxian/core/app_platform.dart';
import 'package:jiaxian/features/agent_terminal/agent_hub_service.dart';
import 'package:jiaxian/features/agent_terminal/agent_notifications.dart';
import 'package:jiaxian/features/agent_terminal/agent_permission_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    AppPlatform.debugOperatingSystemOverride = null;
    AgentHubController.instance.debugResetForTest();
  });

  group('HarmonyOS AppPlatform & 4-device Hub protocol', () {
    test('AppPlatform resolves ohos defaults via debugOperatingSystemOverride', () {
      AppPlatform.debugOperatingSystemOverride = 'ohos';
      expect(AppPlatform.isHarmonyOS, isTrue);
      expect(AppPlatform.isIOS, isFalse);
      expect(AppPlatform.isAndroid, isFalse);
      expect(AppPlatform.defaultDeviceRole, 'harmony');
      expect(AppPlatform.defaultAgentId, 'terminal');
      expect(AppPlatform.defaultAccountId, 'acc_lead_terminal');

      AppPlatform.debugOperatingSystemOverride = 'ios';
      expect(AppPlatform.isIOS, isTrue);
      expect(AppPlatform.defaultDeviceRole, 'iphone');
      expect(AppPlatform.defaultAgentId, 'semiconductor');
      expect(AppPlatform.defaultAccountId, 'acc_lead_semiconductor');

      AppPlatform.debugOperatingSystemOverride = 'android';
      expect(AppPlatform.isAndroid, isTrue);
      expect(AppPlatform.defaultDeviceRole, 'android');
      expect(AppPlatform.defaultAgentId, 'compute');
      expect(AppPlatform.defaultAccountId, 'acc_lead_compute');
    });

    test('DeviceHubState.fromJson parses both 3-device and 4-device payloads', () {
      final legacy3 = DeviceHubState.fromJson({
        'permissionsVersion': 2,
        'scenarioId': 'l1',
        'partnerRole': 'ops',
        'scenarios': const [],
        'phase': 'idle',
        'iphoneChecked': false,
        'androidChecked': false,
        'iphoneAcked': false,
        'androidAcked': false,
        'devices': {
          'mac': {'online': true, 'agentId': 'xiaojia'},
          'iphone': {'online': true, 'agentId': 'semiconductor', 'partnerName': '陈明轩', 'partnerMode': 'human'},
          'android': {'online': true, 'agentId': 'compute', 'partnerName': '周毅', 'partnerMode': 'human'},
        },
        'prompts': const <String, dynamic>{},
        'messages': const <dynamic>[],
      });
      expect(legacy3.harmonyOnline, isFalse);
      expect(legacy3.harmonyAgentId, 'terminal');
      expect(legacy3.harmonyAcked, isFalse);

      final fourDev = DeviceHubState.fromJson({
        'permissionsVersion': 3,
        'scenarioId': 'a1',
        'partnerRole': 'expert',
        'scenarios': const [],
        'phase': 'approved',
        'iphoneChecked': true,
        'androidChecked': true,
        'iphoneAcked': true,
        'androidAcked': true,
        'harmonyAcked': true,
        'devices': {
          'mac': {'online': true, 'agentId': 'xiaojia'},
          'iphone': {'online': true, 'agentId': 'optical', 'partnerName': '徐明辰', 'partnerMode': 'human'},
          'android': {'online': true, 'agentId': 'energy', 'partnerName': '方明凡', 'partnerMode': 'human'},
          'harmony': {'online': true, 'agentId': 'compute', 'partnerName': '周毅', 'partnerMode': 'agent'},
        },
        'prompts': {
          'harmony': {
            'title': '鸿蒙签收',
            'body': '请确认执行',
            'notify': true,
            'categoryId': 'jiaxian_ack',
            'buttons': [
              {'id': 'ack', 'label': '确认签收', 'tone': 'primary'},
            ],
          },
        },
        'messages': const [],
      });
      expect(fourDev.harmonyOnline, isTrue);
      expect(fourDev.harmonyAgentId, 'compute');
      expect(fourDev.harmonyPartnerName, '周毅');
      expect(fourDev.harmonyPartnerMode, 'agent');
      expect(fourDev.harmonyAcked, isTrue);
      expect(fourDev.prompts['harmony']?.buttons.first.id, 'ack');
    });

    test('AgentHubController syncs harmony role partner/agent & graceful OHOS notification fallback', () async {
      AppPlatform.debugOperatingSystemOverride = 'ohos';
      final hub = AgentHubController.instance;
      hub.debugSetManifestForTest(
        PermissionManifest.channelLeadDefault(
          channelId: 'terminal',
          channelName: '终端',
          mascotTitle: '三折叠小熊猫',
          displayName: '叶明瑶',
        ),
        isConnected: true,
        seatFollow: true,
      );
      hub.role = 'harmony';
      hub.agentId = 'terminal';

      final state = DeviceHubState.fromJson({
        'permissionsVersion': 1,
        'scenarioId': 'a2',
        'partnerRole': 'expert',
        'scenarios': const [],
        'phase': 'idle',
        'iphoneChecked': false,
        'androidChecked': false,
        'iphoneAcked': false,
        'androidAcked': false,
        'devices': {
          'mac': {'online': true, 'agentId': 'xiaojia'},
          'iphone': {'online': true, 'agentId': 'terminal', 'partnerName': '叶明瑶', 'partnerMode': 'human'},
          'android': {'online': true, 'agentId': 'semiconductor', 'partnerName': '沈清和', 'partnerMode': 'human'},
          'harmony': {'online': true, 'agentId': 'lab-2012', 'partnerName': '陆承安', 'partnerMode': 'agent'},
        },
        'prompts': const <String, dynamic>{},
        'messages': const <dynamic>[],
      });
      hub.debugHandleRoomUpdateForTest(state);
      expect(hub.agentId, 'lab-2012');
      expect(hub.myPartnerName, '陆承安');
      expect(hub.myPartnerMode, 'agent');

      // 鸿蒙端调用 showActionable 在未注册插件环境下应优雅降级而不抛异常
      await AgentNotificationService.instance.showActionable(
        id: 299,
        title: '测试鸿蒙通知降级',
        body: '不应抛出 MissingPluginException',
        categoryId: 'jiaxian_ack',
        androidActions: const [],
      );
    });
  });
}
