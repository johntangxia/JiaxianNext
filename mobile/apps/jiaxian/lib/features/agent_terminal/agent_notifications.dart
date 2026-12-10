import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String kPrefMacHost = 'agent_terminal_mac_host';
const String kPrefDeviceRole = 'agent_terminal_role';
const String kPrefAgentId = 'agent_terminal_agent_id';

/// 后台静默处理系统通知栏按钮点击（不强制拉起 App，直接回传 Mac 协同中枢）。
@pragma('vm:entry-point')
Future<void> onBackgroundAgentNotification(NotificationResponse response) async {
  await AgentNotificationService.handleActionResponse(response);
}

class AgentNotificationService {
  AgentNotificationService._();

  static final AgentNotificationService instance = AgentNotificationService._();
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// 用户点击通知正文时触发，用于跳入多智能体协同终端页。
  VoidCallback? onOpenTerminal;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    _initialized = true;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');

    final darwinCategories = <DarwinNotificationCategory>[
      DarwinNotificationCategory(
        'jiaxian_ack',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('ack', '🫡 发送执行回执'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_l1_check',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('l1_check', '📊 上报真实自查'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_l1_consult',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('l1_consult', '💬 发起互推咨询'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_l1_reply',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('l1_mutual', '🤝 同意互推'),
          DarwinNotificationAction.plain('l1_move', '📦 提议搬运'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_l2_spot',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('l2_spot', '🔥 上报爆款苗头'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_l2_supply',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('l2_video', '🎬 授权实测视频'),
          DarwinNotificationAction.plain('l2_live', '🎙️ 预约专家直播'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_l2_pack',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('l2_pack', '🚀 打包专题提交审批'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_l3_guard',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('l3_rewrite', '🛡️ 精准脱敏改写'),
          DarwinNotificationAction.plain('l3_block', '⛔ 建议拦截下架'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_l3_apply',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('l3_apply', '✍️ 确认脱敏并报审'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_l4_pitch',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('l4_pitch', '⚡ 亮出车端算力诉求'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_l4_debate',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('l4_cloud', '❄️ 液冷云端蒸馏'),
          DarwinNotificationAction.plain('l4_edge', '⚡ 轻量化端侧'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_l5_nom',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('l5_nominate', '🌟 举荐一线潜力作者'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_l5_audit',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('l5_pass', '✅ 核验通过授勋'),
          DarwinNotificationAction.plain('l5_revise', '📝 退回补充脱敏'),
        ],
      ),
    ];

    final darwinInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      notificationCategories: darwinCategories,
    );

    final settings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
    );

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) async {
        if (response.actionId != null && response.actionId!.isNotEmpty) {
          await handleActionResponse(response);
        } else {
          onOpenTerminal?.call();
        }
      },
      onDidReceiveBackgroundNotificationResponse: onBackgroundAgentNotification,
    );

    if (Platform.isAndroid) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
    } else if (Platform.isIOS) {
      final iosPlugin = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      await iosPlugin?.requestPermissions(alert: true, badge: true, sound: true);
    }
  }

  /// 通知栏按钮点击 → 直接后台 HTTP POST 到 Mac 协同中枢（数据驱动 L1-L5 全场景通用）。
  static Future<void> handleActionResponse(NotificationResponse response) async {
    final actionId = response.actionId;
    if (actionId == null || actionId.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final macHost = prefs.getString(kPrefMacHost) ?? '192.168.100.104';
    final role = prefs.getString(kPrefDeviceRole) ?? (Platform.isIOS ? 'iphone' : 'android');

    Map<String, dynamic>? payload;
    if (response.payload != null && response.payload!.isNotEmpty) {
      try {
        payload = jsonDecode(response.payload!) as Map<String, dynamic>;
      } catch (_) {}
    }

    final body = <String, dynamic>{
      'action': 'step',
      'device': role,
      'buttonId': actionId,
    };
    if (actionId == 'l1_check' && payload?['selfCheckText'] is String) {
      body['text'] = payload!['selfCheckText'];
    } else if (actionId == 'l1_consult' && payload?['consultText'] is String) {
      body['text'] = payload!['consultText'];
    }

    try {
      await http
          .post(
            Uri.parse('http://$macHost:5192/action'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // 网络波动忽略，回到 App 会自动重同步
    }
  }

  Future<void> showActionable({
    required int id,
    required String title,
    required String body,
    required String categoryId,
    required List<AndroidNotificationAction> androidActions,
    Map<String, dynamic>? payload,
  }) async {
    if (kIsWeb) return;
    await init();

    final androidDetails = AndroidNotificationDetails(
      'jiaxian_agent_collab',
      '稼先多智能体协同',
      channelDescription: '来自 Mac 总控小稼与跨端频道子 Agent 的实时协同指令',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      actions: androidActions,
    );

    final darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentSound: true,
      categoryIdentifier: categoryId,
    );

    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(android: androidDetails, iOS: darwinDetails, macOS: darwinDetails),
      payload: payload == null ? null : jsonEncode(payload),
    );
  }
}
