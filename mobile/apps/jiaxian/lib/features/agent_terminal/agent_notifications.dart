import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String kPrefMacHost = 'agent_terminal_mac_host';
const String kPrefDeviceRole = 'agent_terminal_role';
const String kPrefAgentId = 'agent_terminal_agent_id';

const String kActionSelfCheck = 'action_self_check';
const String kActionConsult = 'action_consult';
const String kActionReplyMutual = 'action_reply_mutual';
const String kActionReplyMove = 'action_reply_move';
const String kActionAck = 'action_ack';

const String kCatDispatch = 'jiaxian_dispatch';
const String kCatSelfChecked = 'jiaxian_self_checked';
const String kCatConsulted = 'jiaxian_consulted';
const String kCatApproved = 'jiaxian_approved';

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
        kCatDispatch,
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain(kActionSelfCheck, '📊 上报真实自查'),
        ],
      ),
      DarwinNotificationCategory(
        kCatSelfChecked,
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain(kActionConsult, '💬 向 Android 发起咨询'),
        ],
      ),
      DarwinNotificationCategory(
        kCatConsulted,
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain(kActionReplyMutual, '🤝 同意详情页互推'),
          DarwinNotificationAction.plain(kActionReplyMove, '📦 提议搬运（触发仲裁）'),
        ],
      ),
      DarwinNotificationCategory(
        kCatApproved,
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain(kActionAck, '🫡 发送执行回执'),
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

  /// 通知栏按钮点击 → 直接后台 HTTP POST 到 Mac 协同中枢。
  static Future<void> handleActionResponse(NotificationResponse response) async {
    final actionId = response.actionId;
    if (actionId == null || actionId.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final macHost = prefs.getString(kPrefMacHost) ?? '192.168.100.104';
    final role = prefs.getString(kPrefDeviceRole) ?? (Platform.isIOS ? 'iphone' : 'android');
    final agentId = prefs.getString(kPrefAgentId) ?? (role == 'iphone' ? 'semiconductor' : 'compute');

    Map<String, dynamic>? payload;
    if (response.payload != null && response.payload!.isNotEmpty) {
      try {
        payload = jsonDecode(response.payload!) as Map<String, dynamic>;
      } catch (_) {}
    }
    final selfCheckText = payload?['selfCheckText'] as String? ?? '已从系统通知中心一键完成本频道真实快照自查并上报！';
    final consultText = payload?['consultText'] as String? ?? '已从 iPhone 系统通知中心发起跨频道互推咨询（抄送 Mac 小稼）。';
    final agentName = payload?['agentName'] as String? ?? agentId;

    Map<String, dynamic>? body;
    switch (actionId) {
      case kActionSelfCheck:
        body = {'action': 'device_self_check', 'device': role, 'text': selfCheckText};
      case kActionConsult:
        body = {'action': 'iphone_consult', 'text': consultText};
      case kActionReplyMutual:
        body = {
          'action': 'android_reply',
          'choice': 'mutual',
          'text': '「$agentName」（从系统通知栏回复）：完全同意详情页互推，今天即刻上线推荐位！',
        };
      case kActionReplyMove:
        body = {
          'action': 'android_reply',
          'choice': 'move',
          'text': '「$agentName」（从系统通知栏回复）：建议把文章直接搬运发到我这边频道，曝光更大！',
        };
      case kActionAck:
        body = {
          'action': 'device_ack',
          'device': role,
          'text': '「$agentName」已从系统通知中心确认收到审批，立即启动执行！',
        };
    }
    if (body == null) return;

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
