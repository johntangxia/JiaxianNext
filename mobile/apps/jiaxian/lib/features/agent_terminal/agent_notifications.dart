import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_platform.dart';
import 'agent_permission_models.dart';

const String kPrefMacHost = 'agent_terminal_mac_host';
const String kPrefDeviceRole = 'agent_terminal_role';
const String kPrefAgentId = 'agent_terminal_agent_id';
const String kPrefAuthToken = 'agent_terminal_auth_token';
const String kPrefAccountId = 'agent_terminal_account_id';
const String kPrefManifestJson = 'agent_terminal_manifest_json';
const String kPrefDemoSeatFollow = 'agent_terminal_demo_seat_follow';
const String kPrefActiveContextId = 'agent_terminal_active_context_id';
const String kPrefAvailableContextsJson = 'agent_terminal_available_contexts_json';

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

  /// 用户点击 HITL L3 审批通知正文时触发，直达跨端审批弹窗。
  VoidCallback? onOpenHitlApproval;

  static final RegExp _approvalIdPattern = RegExp(r'^[A-Za-z0-9_-]{1,80}$');

  static bool isValidApprovalId(String id) => _approvalIdPattern.hasMatch(id);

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
      DarwinNotificationCategory(
        'jiaxian_invite',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_join_human', '🙋 专家亲临 · 1+1 入场'),
          DarwinNotificationAction.plain('rs_join_agent', '🤖 忙碌 · Agent 先代参'),
          DarwinNotificationAction.plain('rs_pitch', '🚀 发起课题提案'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_a1_r1',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_opt_a', '🔦 CPO 光电共封装'),
          DarwinNotificationAction.plain('rs_opt_b', '🌊 OCS 全光交换'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_a1_r2',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_resp_a', '❄️ 120kW+ 全液冷机柜'),
          DarwinNotificationAction.plain('rs_resp_b', '⚡ 风液混合平滑改造'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_a2_r1',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_opt_a', '📱 极致隐私全端侧'),
          DarwinNotificationAction.plain('rs_opt_b', '☁️ 轻量端侧+无缝端云'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_a2_r2',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_resp_a', '🧠 增大 NPU 片上 SRAM'),
          DarwinNotificationAction.plain('rs_resp_b', '🔥 NPU+GPU 动态异构'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_a3_r1',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_opt_a', '🚗 手机-座舱 Agent 接力'),
          DarwinNotificationAction.plain('rs_opt_b', '🔐 全网 Agent 身份认证'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_a3_r2',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_resp_a', '📡 上行大带宽+语义通信'),
          DarwinNotificationAction.plain('rs_resp_b', '🎯 确定性低时延切片'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_a4_r1',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_opt_a', '🛡️ 双冗余安全优先接管'),
          DarwinNotificationAction.plain('rs_opt_b', '⚡ 端到端拟人博弈通行'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_a4_r2',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_resp_a', '🛰️ <20ms 边云实时预警'),
          DarwinNotificationAction.plain('rs_resp_b', '🔄 车端闭环+云端日更蒸馏'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_r1_r2',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_resp_a', '🛠️ 要求补齐热备冗余'),
          DarwinNotificationAction.plain('rs_resp_b', '📐 要求控制调度开销<2%'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_r3_r1',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_opt_a', '📏 优先锁死精度无损基线'),
          DarwinNotificationAction.plain('rs_opt_b', '⚡ 优先对齐极致吞吐算子'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_r3_r2',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_resp_a', '🧰 48h 出社区 Demo+直播'),
          DarwinNotificationAction.plain('rs_resp_b', '⚙️ 合入推理框架+压测报告'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_r4_r1',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_opt_a', '⚡ 极速分布式全闪底座'),
          DarwinNotificationAction.plain('rs_opt_b', '🧠 近存计算+智能预清洗'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_r4_r2',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_resp_a', '💰 质询冷热分层 TCO'),
          DarwinNotificationAction.plain('rs_resp_b', '🌐 质询跨区弹性容灾'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_r5_r1',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_opt_a', '🗺️ 三折叠空间三维态势'),
          DarwinNotificationAction.plain('rs_opt_b', '🕶️ 穿戴超低功耗无感常连'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_r5_r2',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('rs_resp_a', '🛸 低空无人机通感网联'),
          DarwinNotificationAction.plain('rs_resp_b', '🧭 端云多模态实时导航'),
        ],
      ),
      DarwinNotificationCategory(
        'jiaxian_hitl_l3',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain('hitl_approve', '✓ 批准执行'),
          DarwinNotificationAction.plain('hitl_reject', '✕ 驳回'),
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

    try {
      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: (response) async {
          if (response.actionId != null && response.actionId!.isNotEmpty) {
            await handleActionResponse(response);
          } else {
            Map<String, dynamic>? payload;
            if (response.payload != null && response.payload!.isNotEmpty) {
              try {
                payload = jsonDecode(response.payload!) as Map<String, dynamic>;
              } catch (_) {}
            }
            if (payload?['kind'] == 'hitl_l3' && onOpenHitlApproval != null) {
              onOpenHitlApproval!.call();
            } else {
              onOpenTerminal?.call();
            }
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
    } catch (_) {
      // HarmonyOS 阶段 1 或未注册通知插件时安全降级，绝不阻塞主流程
      if (!AppPlatform.isHarmonyOS) rethrow;
    }
  }

  /// 读取后台 Isolate 最新令牌（避免切账号后读到过期缓存）。
  static Future<String?> readLatestAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final tok = prefs.getString(kPrefAuthToken);
    return (tok != null && tok.trim().isNotEmpty) ? tok.trim() : null;
  }

  /// 通知栏按钮点击 → 直接后台 HTTP POST 到 Mac 协同中枢（携带 Bearer 会话令牌）。
  /// 100% 兼容既有 step 通知，同时支持 Phase 4 L3_CONFIRM HITL 审批动作（严格白名单防路径注入 + 双重 Fail-Closed）。
  static Future<bool> handleActionResponse(
    NotificationResponse response, {
    http.Client? client,
  }) async {
    final actionId = response.actionId;
    if (actionId == null || actionId.isEmpty) return false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final token = prefs.getString(kPrefAuthToken)?.trim() ?? '';
    if (token.isEmpty) {
      // 无有效令牌时 Fail-Closed 安全中止，不发送未认证请求
      return false;
    }
    // 始终只信任本地 prefs 中保存的 macHost，不信任 payload 传入的外部主机
    final macHost = prefs.getString(kPrefMacHost) ?? '192.168.100.104';
    final role = prefs.getString(kPrefDeviceRole) ?? AppPlatform.defaultDeviceRole;

    Map<String, dynamic>? payload;
    if (response.payload != null && response.payload!.isNotEmpty) {
      try {
        payload = jsonDecode(response.payload!) as Map<String, dynamic>;
      } catch (_) {}
    }

    final httpClient = client ?? http.Client();
    final shouldClose = client == null;
    try {
      // Phase 4: L3_CONFIRM 跨端 HITL 系统通知栏审批
      if (actionId == 'hitl_approve' || actionId == 'hitl_reject') {
        final cachedManifest = PermissionManifest.tryParseJsonString(
          prefs.getString(kPrefManifestJson),
        );
        if (cachedManifest == null || !cachedManifest.canViewAuditLog) {
          // 切号为非管理员或缓存权限失效时 Fail-Closed 拦截
          return false;
        }
        final approvalId = (payload?['approvalId'] as String?)?.trim() ?? '';
        if (!isValidApprovalId(approvalId)) {
          // 白名单校验阻断空 ID 或路径穿越（如 ../policy）
          return false;
        }
        final uri = Uri.http(
          '$macHost:5192',
          '/api/security/approvals/${Uri.encodeComponent(approvalId)}/decide',
        );
        await httpClient
            .post(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $token',
              },
              body: jsonEncode({
                'decision': actionId == 'hitl_approve' ? 'approved' : 'rejected',
              }),
            )
            .timeout(const Duration(seconds: 5));
        return true;
      }

      // 既有协同 step 通知路由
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

      await httpClient
          .post(
            Uri.http('$macHost:5192', '/action'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 5));
      return true;
    } catch (_) {
      // 网络波动忽略，回到 App 会自动重同步
      return false;
    } finally {
      if (shouldClose) {
        httpClient.close();
      }
    }
  }

  /// 推送跨端 L3_CONFIRM HITL 审批系统通知（独立 ID 区间 400..449，不与 step 通知 200..249 冲突）。
  Future<void> notifyHitlApproval(HitlApprovalItem item) async {
    if (kIsWeb || item.id.isEmpty) return;
    final nid = 400 + (item.id.hashCode.abs() % 50);
    await showActionable(
      id: nid,
      title: '🛡 L3 高危动作待管理员确认',
      body: '${item.action}（发起：${item.requesterName}）',
      categoryId: 'jiaxian_hitl_l3',
      androidActions: const [
        AndroidNotificationAction(
          'hitl_approve',
          '✓ 批准执行',
          showsUserInterface: false,
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          'hitl_reject',
          '✕ 驳回',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ],
      payload: {
        'kind': 'hitl_l3',
        'approvalId': item.id,
      },
    );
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

    try {
      await _plugin.show(
        id,
        title,
        body,
        NotificationDetails(android: androidDetails, iOS: darwinDetails, macOS: darwinDetails),
        payload: payload == null ? null : jsonEncode(payload),
      );
    } catch (_) {
      // HarmonyOS 阶段 1 通知插件未就绪时优雅降级
      if (!AppPlatform.isHarmonyOS) rethrow;
    }
  }
}
