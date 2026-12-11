import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/app_platform.dart';
import 'agent_catalog.dart';
import 'agent_notifications.dart';
import 'agent_permission_models.dart';

bool get _isHubWidgetTest {
  try {
    return WidgetsBinding.instance.runtimeType.toString().contains('Test');
  } catch (_) {
    return false;
  }
}

class DeviceHubMessage {
  const DeviceHubMessage({
    required this.id,
    required this.fromDevice,
    required this.fromAgent,
    required this.toDevices,
    required this.topic,
    required this.text,
    required this.senderMode,
    required this.humanName,
    required this.partnerRole,
  });

  final String id;
  final String fromDevice;
  final String fromAgent;
  final List<String> toDevices;
  final String topic;
  final String text;
  final String senderMode;
  final String humanName;
  final String partnerRole;

  factory DeviceHubMessage.fromJson(Map<String, dynamic> j) => DeviceHubMessage(
        id: j['id'] as String? ?? '',
        fromDevice: j['fromDevice'] as String? ?? 'mac',
        fromAgent: j['fromAgent'] as String? ?? 'xiaojia',
        toDevices: (j['toDevices'] as List<dynamic>? ?? const []).map((e) => e.toString()).toList(),
        topic: j['topic'] as String? ?? '',
        text: j['text'] as String? ?? '',
        senderMode: j['senderMode'] as String? ?? 'human',
        humanName: j['humanName'] as String? ?? '',
        partnerRole: j['partnerRole'] as String? ?? 'ops',
      );
}

class DeviceActionButton {
  const DeviceActionButton({
    required this.id,
    required this.label,
    required this.tone,
  });

  final String id;
  final String label;
  final String tone;

  factory DeviceActionButton.fromJson(Map<String, dynamic> j) => DeviceActionButton(
        id: j['id'] as String? ?? '',
        label: j['label'] as String? ?? '',
        tone: j['tone'] as String? ?? 'primary',
      );
}

class DevicePrompt {
  const DevicePrompt({
    required this.title,
    required this.body,
    required this.copilotTip,
    required this.notify,
    required this.categoryId,
    required this.buttons,
  });

  final String title;
  final String body;
  final String copilotTip;
  final bool notify;
  final String categoryId;
  final List<DeviceActionButton> buttons;

  factory DevicePrompt.fromJson(Map<String, dynamic> j) => DevicePrompt(
        title: j['title'] as String? ?? '',
        body: j['body'] as String? ?? '',
        copilotTip: j['copilotTip'] as String? ?? '',
        notify: j['notify'] == true,
        categoryId: j['categoryId'] as String? ?? '',
        buttons: (j['buttons'] as List<dynamic>? ?? const [])
            .map((e) => DeviceActionButton.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class DeviceScenarioMeta {
  const DeviceScenarioMeta({
    required this.id,
    required this.label,
    required this.title,
    required this.desc,
  });

  final String id;
  final String label;
  final String title;
  final String desc;

  factory DeviceScenarioMeta.fromJson(Map<String, dynamic> j) => DeviceScenarioMeta(
        id: j['id'] as String? ?? 'l1',
        label: j['label'] as String? ?? 'L1',
        title: j['title'] as String? ?? '',
        desc: j['desc'] as String? ?? '',
      );
}

class DeviceHubState {
  const DeviceHubState({
    required this.permissionsVersion,
    this.a2aVersion = 1,
    this.securityVersion = 1,
    required this.scenarioId,
    required this.partnerRole,
    required this.scenarios,
    required this.phase,
    required this.iphoneChecked,
    required this.androidChecked,
    required this.iphoneAcked,
    required this.androidAcked,
    this.harmonyAcked = false,
    required this.macOnline,
    required this.iphoneOnline,
    required this.androidOnline,
    this.harmonyOnline = false,
    required this.iphoneAgentId,
    required this.androidAgentId,
    this.harmonyAgentId = 'terminal',
    required this.iphonePartnerName,
    required this.androidPartnerName,
    this.harmonyPartnerName = '',
    required this.iphonePartnerMode,
    required this.androidPartnerMode,
    this.harmonyPartnerMode = 'human',
    required this.decision,
    required this.prompts,
    required this.messages,
  });

  final int permissionsVersion;
  final int a2aVersion;
  final int securityVersion;
  final String scenarioId;
  final String partnerRole;
  final List<DeviceScenarioMeta> scenarios;
  final String phase;
  final bool iphoneChecked;
  final bool androidChecked;
  final bool iphoneAcked;
  final bool androidAcked;
  final bool harmonyAcked;
  final bool macOnline;
  final bool iphoneOnline;
  final bool androidOnline;
  final bool harmonyOnline;
  final String iphoneAgentId;
  final String androidAgentId;
  final String harmonyAgentId;
  final String iphonePartnerName;
  final String androidPartnerName;
  final String harmonyPartnerName;
  final String iphonePartnerMode;
  final String androidPartnerMode;
  final String harmonyPartnerMode;
  final String? decision;
  final Map<String, DevicePrompt> prompts;
  final List<DeviceHubMessage> messages;

  factory DeviceHubState.fromJson(Map<String, dynamic> j) {
    final devices = j['devices'] as Map<String, dynamic>? ?? const {};
    final mac = devices['mac'] as Map<String, dynamic>? ?? const {};
    final ip = devices['iphone'] as Map<String, dynamic>? ?? const {};
    final an = devices['android'] as Map<String, dynamic>? ?? const {};
    final hm = devices['harmony'] as Map<String, dynamic>? ?? const {};
    final msgs = (j['messages'] as List<dynamic>? ?? const [])
        .map((e) => DeviceHubMessage.fromJson(e as Map<String, dynamic>))
        .toList();
    final scs = (j['scenarios'] as List<dynamic>? ?? const [])
        .map((e) => DeviceScenarioMeta.fromJson(e as Map<String, dynamic>))
        .toList();
    final rawPrompts = j['prompts'] as Map<String, dynamic>? ?? const {};
    final parsedPrompts = <String, DevicePrompt>{};
    for (final entry in rawPrompts.entries) {
      if (entry.value is Map<String, dynamic>) {
        parsedPrompts[entry.key] = DevicePrompt.fromJson(entry.value as Map<String, dynamic>);
      }
    }
    return DeviceHubState(
      permissionsVersion: (j['permissionsVersion'] as num?)?.toInt() ?? 1,
      a2aVersion: (j['a2aVersion'] as num?)?.toInt() ?? 1,
      securityVersion: (j['securityVersion'] as num?)?.toInt() ?? 1,
      scenarioId: j['scenarioId'] as String? ?? 'l1',
      partnerRole: j['partnerRole'] as String? ?? 'ops',
      scenarios: scs,
      phase: j['phase'] as String? ?? 'idle',
      iphoneChecked: j['iphoneChecked'] == true,
      androidChecked: j['androidChecked'] == true,
      iphoneAcked: j['iphoneAcked'] == true,
      androidAcked: j['androidAcked'] == true,
      harmonyAcked: j['harmonyAcked'] == true,
      macOnline: mac['online'] == true,
      iphoneOnline: ip['online'] == true,
      androidOnline: an['online'] == true,
      harmonyOnline: hm['online'] == true,
      iphoneAgentId: ip['agentId'] as String? ?? 'semiconductor',
      androidAgentId: an['agentId'] as String? ?? 'compute',
      harmonyAgentId: hm['agentId'] as String? ?? 'terminal',
      iphonePartnerName: ip['partnerName'] as String? ?? '',
      androidPartnerName: an['partnerName'] as String? ?? '',
      harmonyPartnerName: hm['partnerName'] as String? ?? '',
      iphonePartnerMode: ip['partnerMode'] as String? ?? 'human',
      androidPartnerMode: an['partnerMode'] as String? ?? 'human',
      harmonyPartnerMode: hm['partnerMode'] as String? ?? 'human',
      decision: j['decision'] as String?,
      prompts: parsedPrompts,
      messages: msgs,
    );
  }
}

/// 单例协同终端引擎：负责 SSE 长连、神经网络语音播报、演示期后台保活与系统可操作通知。
class AgentHubController extends ChangeNotifier {
  AgentHubController._();

  static final AgentHubController instance = AgentHubController._();

  String macHost = '192.168.100.104';
  String role = AppPlatform.defaultDeviceRole;
  String agentId = AppPlatform.defaultAgentId;
  String accountId = AppPlatform.defaultAccountId;
  String authToken = '';
  int permissionsVersion = 1;
  int a2aVersion = 0;
  int securityVersion = 0;
  bool demoSeatFollow = true;
  PermissionManifest _manifest = _initialDefaultManifest();
  String activeContextId = '';
  List<AgentContextSummary> availableContexts = const [];
  List<ScopedMemoryItem> scopedMemories = const [];
  List<SeminarInvitation> seminarInvitations = const [];
  List<CertifiedExpertItem> channelExperts = const [];
  List<HitlApprovalItem> pendingApprovals = const [];
  final Set<String> _notifiedApprovalIds = <String>{};
  bool _hitlBaselineLoaded = false;
  int _hitlForbiddenVersion = 0;

  int get pendingSeminarInviteCount => seminarInvitations
      .where((i) => i.expertAccountId == accountId && i.isPendingForExpert)
      .length;

  int get pendingHitlCount =>
      pendingApprovals.where((a) => a.isPending).length;

  void _clearHitlState() {
    pendingApprovals = const [];
    securityVersion = 0;
    _notifiedApprovalIds.clear();
    _hitlBaselineLoaded = false;
    _hitlForbiddenVersion = 0;
  }

  static List<AgentContextSummary> _defaultContextsForManifest(
    PermissionManifest m,
  ) {
    final primary = AgentContextSummary(
      contextId: m.contextId,
      tier: m.tier,
      label: m.agentName,
      channelId: m.isChannelTier && m.channelIds.isNotEmpty
          ? m.channelIds.first
          : null,
      memoryNamespace: m.memoryNamespace,
    );
    if (m.isPersonalTier) return [primary];
    return [
      primary,
      AgentContextSummary(
        contextId: 'personal:${m.accountId}',
        tier: 'L2_PERSONAL',
        label: '${m.displayName}的个人分身',
        channelId: null,
        memoryNamespace: 'personal:${m.accountId}',
      ),
    ];
  }

  bool get hasMultipleContexts => availableContexts.length > 1;

  AgentContextSummary? get nextSwitchableContext {
    if (availableContexts.length <= 1) return null;
    final idx = availableContexts.indexWhere(
      (c) => c.contextId == (activeContextId.isNotEmpty ? activeContextId : _manifest.contextId),
    );
    return availableContexts[(idx + 1) % availableContexts.length];
  }

  String get contextSwitchShortLabel {
    final next = nextSwitchableContext;
    if (next == null) return '';
    if (next.isPersonal) return '切至个人分身';
    if (next.tier == 'L0_GLOBAL') return '切回全站总控';
    return '切回${next.label}';
  }

  static PermissionManifest _initialDefaultManifest() {
    if (_isHubWidgetTest) return PermissionManifest.adminDefault();
    if (AppPlatform.isIOS) {
      return PermissionManifest.channelLeadDefault(
        channelId: 'semiconductor',
        channelName: '半导体',
        mascotTitle: '晶圆小白熊',
        displayName: '陈明轩',
      );
    }
    if (AppPlatform.isHarmonyOS) {
      return PermissionManifest.channelLeadDefault(
        channelId: 'terminal',
        channelName: '终端',
        mascotTitle: '三折叠小熊猫',
        displayName: '叶明瑶',
      );
    }
    return PermissionManifest.channelLeadDefault(
      channelId: 'compute',
      channelName: '计算',
      mascotTitle: '昇腾小机器人',
      displayName: '周毅',
    );
  }

  PermissionManifest get manifest => _manifest;

  /// 仅当账号具备 sandbox.demo_seat 能力且用户开启跟随开关时生效。
  bool get effectiveDemoSeatFollow =>
      demoSeatFollow && _manifest.hasCapability('sandbox.demo_seat');

  bool hasCapability(String id) => _manifest.hasCapability(id);
  bool canMutate(String id) => _manifest.canMutate(id, online: connected);

  /// 仅供单测/Widget 测试注入指定角色 Manifest 与在线状态。
  void debugSetManifestForTest(
    PermissionManifest next, {
    bool isConnected = true,
    bool? seatFollow,
    List<AgentContextSummary>? contexts,
    List<ScopedMemoryItem>? memories,
  }) {
    _manifest = next;
    accountId = next.accountId;
    activeContextId = next.contextId;
    availableContexts = contexts ?? _defaultContextsForManifest(next);
    if (memories != null) scopedMemories = List.unmodifiable(memories);
    permissionsVersion = next.manifestVersion;
    connected = isConnected;
    if (seatFollow != null) demoSeatFollow = seatFollow;
    if (next.isChannelTier && next.channelIds.isNotEmpty) {
      agentId = next.channelIds.first;
    }
    notifyListeners();
  }

  void debugResetForTest() {
    scopedMemories = const [];
    seminarInvitations = const [];
    channelExperts = const [];
    a2aVersion = 0;
    _clearHitlState();
    debugSetManifestForTest(
      PermissionManifest.adminDefault(),
      isConnected: true,
      seatFollow: true,
    );
  }

  void debugSetSeminarInvitationsForTest(List<SeminarInvitation> next) {
    seminarInvitations = List.unmodifiable(next);
    notifyListeners();
  }

  void debugSetPendingApprovalsForTest(List<HitlApprovalItem> next) {
    pendingApprovals = List.unmodifiable(next);
    notifyListeners();
  }

  int get debugNotifiedApprovalCountForTest => _notifiedApprovalIds.length;

  /// 仅供单测验证换岗吊销（contextRevoked == true）优雅回落逻辑。
  Future<bool> debugApplyPermissionsPayloadForTest(
    Map<String, dynamic> decoded, {
    Future<bool> Function(String targetContextId)? onSwitchContext,
  }) {
    return _applyPermissionsMePayload(decoded, onSwitchContext: onSwitchContext);
  }

  void debugHandleRoomUpdateForTest(DeviceHubState next) => _handleRoomUpdate(next);

  bool connected = false;
  String? lastError;
  bool _probingLan = false;
  bool voiceEnabled = true; // 选项 2A：默认开启自动震动 + 神经语音播报
  bool keepAliveEnabled = true; // 演示期后台保活
  bool speaking = false;
  String subtitleText = '';
  bool subtitleVisible = false;

  DeviceHubState? room;
  Map<String, AgentChannelStat> stats = const {};

  http.Client? _sseClient;
  StreamSubscription<String>? _sseSub;
  Timer? _reconnectTimer;
  Timer? _subtitleTimer;
  AudioPlayer? _voicePlayer;
  AudioPlayer? _keepAlivePlayer;

  AudioPlayer get _voice => _voicePlayer ??= AudioPlayer();
  AudioPlayer get _keepAlive => _keepAlivePlayer ??= AudioPlayer();

  bool _loaded = false;
  bool _active = false;
  String _lastNotifiedKey = '';
  String _lastMsgId = '';

  AgentChannelSpec get mySpec => channelSpecOf(agentId);
  AgentChannelStat? get myStat => stats[agentId];
  String get peerAgentId {
    if (role == 'iphone') return room?.androidAgentId ?? 'compute';
    if (role == 'harmony') return room?.iphoneAgentId ?? 'semiconductor';
    return room?.iphoneAgentId ?? 'semiconductor';
  }
  DeviceScenarioMeta? get activeScenario {
    final r = room;
    if (r == null || r.scenarios.isEmpty) return null;
    for (final s in r.scenarios) {
      if (s.id == r.scenarioId) return s;
    }
    return r.scenarios.first;
  }

  String get myPartnerName {
    final raw = role == 'iphone'
        ? (room?.iphonePartnerName ?? '')
        : role == 'harmony'
            ? (room?.harmonyPartnerName ?? '')
            : (room?.androidPartnerName ?? '');
    if (raw.isNotEmpty) return raw;
    if (role == 'iphone') return '陈明轩';
    if (role == 'harmony') return '叶明瑶';
    return '周毅';
  }

  /// 去掉括号头衔后的纯姓名（优先读取已鉴权账号姓名，不再硬编码）。
  String get accountDisplayName {
    if (_manifest.displayName.isNotEmpty) return _manifest.displayName;
    final full = myPartnerName;
    final idx = full.indexOf('（');
    return idx > 0 ? full.substring(0, idx) : full;
  }

  String get accountRoleTitle {
    if (_manifest.title.isNotEmpty) return _manifest.title;
    final isExpert = (room?.partnerRole ?? 'ops') == 'expert';
    return isExpert ? '${mySpec.name}领域受邀专家' : '${mySpec.name}频道负责人';
  }

  bool get hasPendingCollab => _manifest.canCollabInbox && myPrompt.buttons.isNotEmpty;

  String get myPartnerMode => role == 'iphone'
      ? (room?.iphonePartnerMode ?? 'human')
      : role == 'harmony'
          ? (room?.harmonyPartnerMode ?? 'human')
          : (room?.androidPartnerMode ?? 'human');
  String get partnerRoleLabel => (room?.partnerRole ?? 'ops') == 'expert' ? '🎓 专家' : '👤 运营';

  DevicePrompt get myPrompt {
    final p = room?.prompts[role];
    if (p != null) return p;
    return const DevicePrompt(
      title: '在岗值守中',
      body: '已开启原生系统通知与语音值守。Mac 总控（小稼）或对端发起协同后，本机将立刻震动、响起神经网络语音并在系统消息中心弹出操作按钮。',
      copilotTip: '',
      notify: false,
      categoryId: '',
      buttons: [],
    );
  }

  Future<void> ensureInitialized() async {
    if (_loaded) return;
    _loaded = true;
    if (_isHubWidgetTest) {
      _manifest = PermissionManifest.adminDefault();
      activeContextId = _manifest.contextId;
      availableContexts = _defaultContextsForManifest(_manifest);
      notifyListeners();
      return;
    }
    await AgentNotificationService.instance.init();
    stats = await loadAgentChannelStats();
    final prefs = await SharedPreferences.getInstance();
    macHost = prefs.getString(kPrefMacHost) ?? macHost;
    role = prefs.getString(kPrefDeviceRole) ?? role;
    agentId = prefs.getString(kPrefAgentId) ?? agentId;
    accountId = prefs.getString(kPrefAccountId) ?? accountId;
    authToken = prefs.getString(kPrefAuthToken) ?? '';
    demoSeatFollow = prefs.getBool(kPrefDemoSeatFollow) ?? true;
    final cachedManifest = PermissionManifest.tryParseJsonString(
      prefs.getString(kPrefManifestJson),
    );
    if (cachedManifest != null) {
      _manifest = cachedManifest;
      permissionsVersion = cachedManifest.manifestVersion;
    }
    activeContextId =
        prefs.getString(kPrefActiveContextId) ?? _manifest.contextId;
    final rawCtxs = prefs.getString(kPrefAvailableContextsJson);
    if (rawCtxs != null && rawCtxs.isNotEmpty) {
      try {
        availableContexts = (jsonDecode(rawCtxs) as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(AgentContextSummary.fromJson)
            .toList();
      } catch (_) {}
    }
    if (availableContexts.isEmpty) {
      availableContexts = _defaultContextsForManifest(_manifest);
    }
    await _persistPrefs();

    _voice.onPlayerComplete.listen((_) {
      _scheduleHideSubtitle(1200);
    });
    notifyListeners();
  }

  Future<void> _persistPrefs() async {
    if (_isHubWidgetTest) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kPrefMacHost, macHost);
    await prefs.setString(kPrefDeviceRole, role);
    await prefs.setString(kPrefAgentId, agentId);
    await prefs.setString(kPrefAccountId, accountId);
    await prefs.setString(kPrefAuthToken, authToken);
    await prefs.setString(kPrefManifestJson, _manifest.toJsonString());
    await prefs.setBool(kPrefDemoSeatFollow, demoSeatFollow);
    await prefs.setString(
      kPrefActiveContextId,
      activeContextId.isNotEmpty ? activeContextId : _manifest.contextId,
    );
    await prefs.setString(
      kPrefAvailableContextsJson,
      jsonEncode(availableContexts.map((c) => c.toJson()).toList()),
    );
  }

  Future<void> setDemoSeatFollow(bool enabled) async {
    demoSeatFollow = enabled;
    await _persistPrefs();
    notifyListeners();
  }

  Future<bool> ensureAuthSession() async {
    if (_isHubWidgetTest) return true;
    if (authToken.isNotEmpty) {
      final ok = await refreshPermissions();
      if (ok) return true;
    }
    return switchDemoAccount(accountId);
  }

  void _parseContextsFromBundle(Map<String, dynamic> decoded) {
    final raw = decoded['availableContexts'];
    if (raw is List) {
      final parsed = raw
          .whereType<Map<String, dynamic>>()
          .map(AgentContextSummary.fromJson)
          .toList();
      if (parsed.isNotEmpty) {
        availableContexts = parsed;
      }
    }
    if (availableContexts.isEmpty) {
      availableContexts = _defaultContextsForManifest(_manifest);
    }
    final ctx = decoded['activeContextId'] as String?;
    activeContextId =
        (ctx != null && ctx.isNotEmpty) ? ctx : _manifest.contextId;
  }

  Future<bool> switchDemoAccount(String targetAccountId) async {
    if (_isHubWidgetTest) return true;
    try {
      final res = await http
          .post(
            Uri.parse('http://$macHost:5192/auth/switch-demo'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'accountId': targetAccountId}),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final tok = decoded['token'] as String? ?? '';
        final mJson = decoded['manifest'] as Map<String, dynamic>?;
        if (tok.isNotEmpty && mJson != null) {
          authToken = tok;
          _manifest = PermissionManifest.fromJson(mJson);
          accountId = _manifest.accountId;
          _parseContextsFromBundle(decoded);
          permissionsVersion =
              (decoded['permissionsVersion'] as num?)?.toInt() ??
                  _manifest.manifestVersion;
          if (_manifest.isChannelTier && _manifest.channelIds.isNotEmpty) {
            agentId = _manifest.channelIds.first;
          }
          await _persistPrefs();
          seminarInvitations = const [];
          channelExperts = const [];
          a2aVersion = 0;
          _clearHitlState();
          notifyListeners();
          unawaited(fetchScopedMemories());
          unawaited(fetchSeminarInvitations());
          if (_manifest.canViewAuditLog) {
            unawaited(fetchPendingApprovals(notifyNew: false));
          }
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  Future<bool> switchContext(String targetContextId) async {
    if (targetContextId.isEmpty) return false;
    if (_isHubWidgetTest) {
      activeContextId = targetContextId;
      notifyListeners();
      return true;
    }
    if (authToken.isEmpty) return false;
    try {
      final res = await http
          .post(
            Uri.parse('http://$macHost:5192/auth/session'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode({'contextId': targetContextId}),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final tok = decoded['token'] as String? ?? '';
        final mJson = decoded['manifest'] as Map<String, dynamic>?;
        if (tok.isNotEmpty && mJson != null) {
          authToken = tok;
          _manifest = PermissionManifest.fromJson(mJson);
          accountId = _manifest.accountId;
          _parseContextsFromBundle(decoded);
          permissionsVersion =
              (decoded['permissionsVersion'] as num?)?.toInt() ??
                  _manifest.manifestVersion;
          if (_manifest.isChannelTier && _manifest.channelIds.isNotEmpty) {
            agentId = _manifest.channelIds.first;
          }
          await _persistPrefs();
          seminarInvitations = const [];
          channelExperts = const [];
          a2aVersion = 0;
          _clearHitlState();
          notifyListeners();
          unawaited(fetchScopedMemories());
          unawaited(fetchSeminarInvitations());
          if (_manifest.canViewAuditLog) {
            unawaited(fetchPendingApprovals(notifyNew: false));
          }
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  Future<bool> _applyPermissionsMePayload(
    Map<String, dynamic> decoded, {
    Future<bool> Function(String targetContextId)? onSwitchContext,
  }) async {
    final mJson = decoded['manifest'] as Map<String, dynamic>?;
    if (mJson == null) return false;
    final nextManifest = PermissionManifest.fromJson(mJson);
    final revoked = decoded['contextRevoked'] == true;
    final fallbackCtx =
        (decoded['activeContextId'] as String?) ?? nextManifest.contextId;

    if (revoked && fallbackCtx.isNotEmpty) {
      final switcher = onSwitchContext ?? switchContext;
      final exchanged = await switcher(fallbackCtx);
      if (exchanged) return true;
    }

    _manifest = nextManifest;
    accountId = _manifest.accountId;
    _parseContextsFromBundle(decoded);
    permissionsVersion = (decoded['permissionsVersion'] as num?)?.toInt() ??
        _manifest.manifestVersion;
    if (_manifest.isChannelTier &&
        _manifest.channelIds.isNotEmpty &&
        !effectiveDemoSeatFollow) {
      agentId = _manifest.channelIds.first;
    }
    await _persistPrefs();
    seminarInvitations = const [];
    channelExperts = const [];
    a2aVersion = 0;
    _clearHitlState();
    notifyListeners();
    if (!_isHubWidgetTest) {
      unawaited(fetchScopedMemories());
      unawaited(fetchSeminarInvitations());
      if (_manifest.canViewAuditLog) {
        unawaited(fetchPendingApprovals(notifyNew: false));
      }
    }
    return true;
  }

  Future<bool> refreshPermissions() async {
    if (_isHubWidgetTest) return true;
    if (authToken.isEmpty) return false;
    try {
      final res = await http
          .get(
            Uri.parse('http://$macHost:5192/api/permissions/me'),
            headers: {'Authorization': 'Bearer $authToken'},
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        return await _applyPermissionsMePayload(decoded);
      } else if (res.statusCode == 401) {
        authToken = '';
        await _persistPrefs();
      }
    } catch (_) {}
    return false;
  }

  Future<List<ScopedMemoryItem>?> fetchScopedMemories() async {
    if (_isHubWidgetTest || authToken.isEmpty) return null;
    try {
      final ns = _manifest.memoryNamespace;
      final uri = Uri.http(
        '$macHost:5192',
        '/api/memories',
        ns.isNotEmpty ? {'namespace': ns} : null,
      );
      final res = await http
          .get(uri, headers: {'Authorization': 'Bearer $authToken'})
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        if (decoded['namespace'] == _manifest.memoryNamespace) {
          final items = (decoded['items'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(ScopedMemoryItem.fromJson)
              .toList();
          scopedMemories = List.unmodifiable(items);
          notifyListeners();
          return items;
        }
      } else if (res.statusCode == 403) {
        unawaited(refreshPermissions());
      }
    } catch (_) {}
    return null;
  }

  Future<List<ScopedMemoryItem>?> addScopedMemory(String text) async {
    final clean = text.trim();
    if (clean.isEmpty || _isHubWidgetTest || authToken.isEmpty) return null;
    try {
      final ns = _manifest.memoryNamespace;
      final res = await http
          .post(
            Uri.parse('http://$macHost:5192/api/memories'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode({'text': clean, 'namespace': ns}),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 201 || res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final items = (decoded['items'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(ScopedMemoryItem.fromJson)
            .toList();
        scopedMemories = List.unmodifiable(items);
        notifyListeners();
        return items;
      } else if (res.statusCode == 403) {
        unawaited(refreshPermissions());
      }
    } catch (_) {}
    return null;
  }

  Future<List<ScopedMemoryItem>?> deleteScopedMemory(String memoryId) async {
    if (memoryId.isEmpty || _isHubWidgetTest || authToken.isEmpty) return null;
    try {
      final ns = _manifest.memoryNamespace;
      final uri = Uri.http(
        '$macHost:5192',
        '/api/memories/${Uri.encodeComponent(memoryId)}',
        ns.isNotEmpty ? {'namespace': ns} : null,
      );
      final res = await http
          .delete(uri, headers: {'Authorization': 'Bearer $authToken'})
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final items = (decoded['items'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(ScopedMemoryItem.fromJson)
            .toList();
        scopedMemories = List.unmodifiable(items);
        notifyListeners();
        return items;
      } else if (res.statusCode == 403) {
        unawaited(refreshPermissions());
      }
    } catch (_) {}
    return null;
  }

  Future<List<CertifiedExpertItem>> fetchChannelExperts(String channelId) async {
    if (_isHubWidgetTest || authToken.isEmpty || !_manifest.canInviteExpert) {
      return const [];
    }
    try {
      final uri = Uri.http('$macHost:5192', '/api/a2a/experts', {
        if (channelId.isNotEmpty) 'channel': channelId,
      });
      final res = await http
          .get(uri, headers: {'Authorization': 'Bearer $authToken'})
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final list = (decoded['experts'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(CertifiedExpertItem.fromJson)
            .toList();
        channelExperts = List.unmodifiable(list);
        notifyListeners();
        return list;
      }
    } catch (_) {}
    return const [];
  }

  Future<List<SeminarInvitation>?> fetchSeminarInvitations() async {
    if (_isHubWidgetTest || authToken.isEmpty) return null;
    final expectedAccount = accountId;
    final expectedCtx = _manifest.contextId;
    try {
      final res = await http
          .get(
            Uri.parse('http://$macHost:5192/api/a2a/invitations'),
            headers: {'Authorization': 'Bearer $authToken'},
          )
          .timeout(const Duration(seconds: 4));
      if (accountId != expectedAccount || _manifest.contextId != expectedCtx) {
        return null;
      }
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final list = (decoded['invitations'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(SeminarInvitation.fromJson)
            .toList();
        seminarInvitations = List.unmodifiable(list);
        a2aVersion = (decoded['a2aVersion'] as num?)?.toInt() ?? a2aVersion;
        notifyListeners();
        return list;
      } else if (res.statusCode == 403) {
        unawaited(refreshPermissions());
      }
    } catch (_) {}
    return null;
  }

  Future<List<HitlApprovalItem>?> fetchPendingApprovals({
    bool notifyNew = false,
  }) async {
    if (_isHubWidgetTest || authToken.isEmpty || !_manifest.canViewAuditLog) {
      return null;
    }
    final expectedAccount = accountId;
    final expectedCtx = _manifest.contextId;
    try {
      final res = await http
          .get(
            Uri.http('$macHost:5192', '/api/security/overview'),
            headers: {'Authorization': 'Bearer $authToken'},
          )
          .timeout(const Duration(seconds: 4));
      if (accountId != expectedAccount || _manifest.contextId != expectedCtx) {
        return null;
      }
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final list = (decoded['approvals'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(HitlApprovalItem.fromJson)
            .toList();
        pendingApprovals = List.unmodifiable(list);
        securityVersion =
            (decoded['securityVersion'] as num?)?.toInt() ?? securityVersion;
        _hitlForbiddenVersion = 0;
        if (notifyNew && _hitlBaselineLoaded) {
          for (final item in list) {
            if (item.isPending &&
                item.id.isNotEmpty &&
                !_notifiedApprovalIds.contains(item.id)) {
              _notifiedApprovalIds.add(item.id);
              unawaited(AgentNotificationService.instance.notifyHitlApproval(item));
            }
          }
        } else {
          for (final item in list) {
            if (item.id.isNotEmpty) {
              _notifiedApprovalIds.add(item.id);
            }
          }
          _hitlBaselineLoaded = true;
        }
        notifyListeners();
        return list;
      } else if (res.statusCode == 403) {
        // 意外 403 同步记录已见版本号并熔断自动重拉，防 SSE 403 放大死循环
        _hitlForbiddenVersion =
            (room?.securityVersion ?? securityVersion) > 0
                ? (room?.securityVersion ?? securityVersion)
                : 1;
      }
    } catch (_) {}
    return null;
  }

  Future<String?> decideHitlApproval(String approvalId, String decision) async {
    if (_isHubWidgetTest) return null;
    if (!canMutate('admin.permissions.manage')) {
      return '离线或缺少 L0 人类管理员权限（Fail-Closed）';
    }
    if (!AgentNotificationService.isValidApprovalId(approvalId)) {
      return '审批单编号格式非法';
    }
    if (authToken.isEmpty) return '当前未登录权限中枢';
    try {
      final res = await http
          .post(
            Uri.http(
              '$macHost:5192',
              '/api/security/approvals/${Uri.encodeComponent(approvalId)}/decide',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode({'decision': decision}),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        await fetchPendingApprovals(notifyNew: false);
        return null;
      }
      try {
        final err = jsonDecode(res.body) as Map<String, dynamic>;
        return '审批失败 (${res.statusCode}: ${err['reason'] ?? err['error'] ?? 'error'})';
      } catch (_) {
        return '审批失败 (${res.statusCode})';
      }
    } catch (_) {
      return '网络异常，请稍后重试';
    }
  }

  Future<String?> createSeminarInvitation({
    required String channelId,
    required String expertAccountId,
    required String topic,
    String question = '',
  }) async {
    if (_isHubWidgetTest || authToken.isEmpty) return '当前处于离线模式';
    try {
      final res = await http
          .post(
            Uri.parse('http://$macHost:5192/api/a2a/invitations'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode({
              'channelId': channelId,
              'expertAccountId': expertAccountId,
              'topic': topic.trim(),
              'question': question.trim(),
            }),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 201) {
        await fetchSeminarInvitations();
        return null;
      }
      if (res.statusCode == 429) return '请求过于频繁，请稍后再试';
      if (res.statusCode == 403) return '权限不足或跨频道越权';
      return '发起邀请失败 (HTTP ${res.statusCode})';
    } catch (_) {
      return '网络不可达，请检查局域网连接';
    }
  }

  Future<SeminarInvitation?> preResearchInvitation(String invitationId) async {
    if (_isHubWidgetTest || authToken.isEmpty) return null;
    try {
      final res = await http
          .post(
            Uri.parse(
              'http://$macHost:5192/api/a2a/invitations/${Uri.encodeComponent(invitationId)}/pre-research',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: '{}',
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final invJson = decoded['invitation'] as Map<String, dynamic>?;
        await fetchSeminarInvitations();
        return invJson != null ? SeminarInvitation.fromJson(invJson) : null;
      }
    } catch (_) {}
    return null;
  }

  Future<String?> submitSeminarResponse(
    String invitationId,
    String finalText, {
    bool saveToPersonalMemory = true,
  }) async {
    if (_isHubWidgetTest || authToken.isEmpty) return '当前处于离线模式';
    try {
      final res = await http
          .post(
            Uri.parse(
              'http://$macHost:5192/api/a2a/invitations/${Uri.encodeComponent(invitationId)}/submit',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode({
              'finalText': finalText.trim(),
              'saveToPersonalMemory': saveToPersonalMemory,
            }),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        await fetchSeminarInvitations();
        if (saveToPersonalMemory) {
          unawaited(fetchScopedMemories());
        }
        return null;
      }
      if (res.statusCode == 429) return '提交频率超限，请稍后再试';
      return '回传研讨室失败 (HTTP ${res.statusCode})';
    } catch (_) {
      return '网络不可达';
    }
  }

  Future<String?> adoptSeminarResponse(String invitationId) async {
    if (_isHubWidgetTest || authToken.isEmpty) return '当前处于离线模式';
    try {
      final res = await http
          .post(
            Uri.parse(
              'http://$macHost:5192/api/a2a/invitations/${Uri.encodeComponent(invitationId)}/adopt',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: '{}',
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        await fetchSeminarInvitations();
        unawaited(fetchScopedMemories());
        return null;
      }
      if (res.statusCode == 409) return '该观点已采纳或尚未回传';
      return '采纳失败 (HTTP ${res.statusCode})';
    } catch (_) {
      return '网络不可达';
    }
  }

  Future<DemoDirectoryPage?> fetchDemoDirectory({
    String roleFilter = 'all',
    String channelFilter = 'all',
    String query = '',
    int page = 1,
    int pageSize = 20,
  }) async {
    if (_isHubWidgetTest) return null;
    try {
      final uri = Uri.http('$macHost:5192', '/auth/demo-directory', {
        if (roleFilter != 'all') 'role': roleFilter,
        if (channelFilter != 'all') 'channel': channelFilter,
        if (query.trim().isNotEmpty) 'q': query.trim(),
        'page': '$page',
        'pageSize': '$pageSize',
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        return DemoDirectoryPage.fromJson(
          jsonDecode(res.body) as Map<String, dynamic>,
        );
      }
    } catch (_) {}
    return null;
  }

  Future<void> startSession() async {
    await ensureInitialized();
    if (_isHubWidgetTest) return;
    _active = true;
    await _applyKeepAlive(keepAliveEnabled);
    unawaited(ensureAuthSession());
    _connectSse();
  }

  Future<void> stopKeepAliveIfNeeded() async {
    if (!keepAliveEnabled) {
      await _applyKeepAlive(false);
    }
  }

  Future<void> setKeepAlive(bool enabled) async {
    keepAliveEnabled = enabled;
    await _applyKeepAlive(enabled);
    notifyListeners();
  }

  Future<void> _applyKeepAlive(bool enabled) async {
    if (kIsWeb) return;
    try {
      if (enabled) {
        await WakelockPlus.enable();
        await _keepAlive.setReleaseMode(ReleaseMode.loop);
        await _keepAlive.setVolume(0.01);
        await _keepAlive.play(AssetSource('agent_sandbox/silence.wav'));
      } else {
        await WakelockPlus.disable();
        await _keepAlivePlayer?.stop();
      }
    } catch (_) {
      // 忽略模拟器/权限差异
    }
  }

  Future<void> updateConnection({required String host, String? newRole, String? newAgentId}) async {
    macHost = host.trim();
    if (newRole != null && (newRole == 'iphone' || newRole == 'android' || newRole == 'harmony')) {
      role = newRole;
    }
    if (newAgentId != null && newAgentId.isNotEmpty) agentId = newAgentId;
    await _persistPrefs();
    notifyListeners();
    if (_active) _connectSse();
  }

  Future<void> setAgent(String nextAgentId) async {
    agentId = nextAgentId;
    await _persistPrefs();
    notifyListeners();
    await postAction({'action': 'set_agent', 'device': role, 'agentId': nextAgentId});
  }

  void toggleVoice() {
    voiceEnabled = !voiceEnabled;
    if (!voiceEnabled) {
      _voicePlayer?.stop();
      _scheduleHideSubtitle(1000);
    }
    notifyListeners();
  }

  void dismissSubtitle() {
    _subtitleTimer?.cancel();
    _voicePlayer?.stop();
    subtitleVisible = false;
    speaking = false;
    notifyListeners();
  }

  /// 立即触发重连（用于 iOS 允许本地网络权限弹窗或锁屏唤醒后秒级恢复）
  void reconnectNow() {
    if (!_active) return;
    _reconnectTimer?.cancel();
    _connectSse();
  }
  void _connectSse() {
    _reconnectTimer?.cancel();
    _sseSub?.cancel();
    _sseClient?.close();

    final client = http.Client();
    _sseClient = client;
    final uri = Uri.parse('http://$macHost:5192/events?device=$role&agent=$agentId');

    () async {
      try {
        final req = http.Request('GET', uri);
        req.headers['Accept'] = 'text/event-stream';
        final resp = await client.send(req).timeout(const Duration(seconds: 6));
        if (resp.statusCode != 200) throw Exception('HTTP ${resp.statusCode}');
        connected = true;
        lastError = null;
        notifyListeners();

        _sseSub = resp.stream
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen(
          (line) {
            if (!line.startsWith('data: ')) return;
            final payload = line.substring(6).trim();
            if (payload.isEmpty) return;
            try {
              final next = DeviceHubState.fromJson(jsonDecode(payload) as Map<String, dynamic>);
              _handleRoomUpdate(next);
            } catch (_) {}
          },
          onError: (Object err) {
            lastError = _friendlyError(err);
            _scheduleReconnect();
          },
          onDone: _scheduleReconnect,
          cancelOnError: true,
        );
      } catch (err) {
        lastError = _friendlyError(err);
        _scheduleReconnect();
      }
    }();
  }

  String _friendlyError(Object err) {
    final s = err.toString();
    if (s.contains('errno = 65') || s.contains('No route to host') || s.contains('Operation not permitted')) {
      return 'iOS 本地网络权限未开启：请打开 iPhone「设置 → 稼先社区 → 本地网络」开关，并确认与 Mac 连同一 Wi-Fi';
    }
    if (s.contains('TimeoutException')) {
      return '连接 $macHost:5192 超时：请确认本机与 Mac 在同一 Wi-Fi（非蜂窝/访客网）';
    }
    if (s.contains('Connection refused')) {
      return 'Mac 协同中枢（$macHost:5192）未响应，请确认中枢已启动';
    }
    return '连接异常（$macHost:5192）：${s.length > 72 ? '${s.substring(0, 72)}…' : s}';
  }

  void _scheduleReconnect() {
    if (connected) {
      connected = false;
      notifyListeners();
    }
    if (!_active) return;
    if (!_probingLan) {
      unawaited(_autoDiscoverMacHost());
    }
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 3), _connectSse);
  }

  /// Wi-Fi 切换后自动扫描当前局域网 /24 网段的 Mac 中枢（:5192/health），无需手工改 IP 或重扫二维码。
  Future<void> _autoDiscoverMacHost() async {
    if (kIsWeb || _probingLan) return;
    _probingLan = true;
    try {
      final ifaces = await NetworkInterface.list(type: InternetAddressType.IPv4, includeLoopback: false);
      String? prefix;
      for (final iface in ifaces) {
        for (final addr in iface.addresses) {
          final ip = addr.address;
          if (ip.startsWith('192.168.') || ip.startsWith('10.') || ip.startsWith('172.')) {
            final parts = ip.split('.');
            if (parts.length == 4) {
              prefix = '${parts[0]}.${parts[1]}.${parts[2]}';
              break;
            }
          }
        }
        if (prefix != null) break;
      }
      if (prefix == null) return;

      final candidates = <String>[
        '192.168.3.44',
        for (var i = 1; i <= 254; i++) '$prefix.$i',
      ];
      String? found;
      const batchSize = 32;
      for (var i = 0; i < candidates.length && found == null; i += batchSize) {
        final batch = candidates.sublist(i, (i + batchSize).clamp(0, candidates.length));
        await Future.wait(batch.map((ip) async {
          if (found != null) return;
          try {
            final resp = await http
                .get(Uri.parse('http://$ip:5192/health'))
                .timeout(const Duration(milliseconds: 550));
            if (resp.statusCode == 200 && resp.body.contains('"ok"')) {
              found = ip;
            }
          } catch (_) {}
        }));
      }
      if (found != null && found != macHost) {
        macHost = found!;
        await _persistPrefs();
        lastError = null;
        notifyListeners();
        if (_active && !connected) _connectSse();
      }
    } catch (_) {
    } finally {
      _probingLan = false;
    }
  }

  String buildSelfCheckText() {
    final s = myStat;
    final name = mySpec.name;
    if (s == null) return '「$name」真机自查完成：频道内容与互动正常，随时配合协同。';
    final trend = s.viewChangePct >= 0
        ? '上升 ${s.viewChangePct.toStringAsFixed(1)}%'
        : '下降 ${s.viewChangePct.abs().toStringAsFixed(1)}%';
    final top = s.topTitle != null && s.topTitle!.isNotEmpty
        ? '；头号热帖《${s.topTitle!.length > 16 ? '${s.topTitle!.substring(0, 16)}…' : s.topTitle}》${s.topViews} 浏览'
        : '';
    return '「$name」真机自查：近 4 天发文 ${s.latePosts} 篇，窗口浏览 ${s.lateViews}（环比$trend）$top。';
  }

  String buildConsultText() {
    final peerName = agentDisplayName(peerAgentId);
    final top = myStat?.topTitle;
    final title = top != null && top.isNotEmpty
        ? '《${top.length > 15 ? '${top.substring(0, 15)}…' : top}》'
        : '本频道深度实战文';
    return '呼叫 $peerName：我这边 $title 读者与你高度重合，能否在你的热帖详情页挂个互推入口帮我引流？';
  }

  Future<void> triggerStep(String buttonId) async {
    final body = <String, dynamic>{
      'action': 'step',
      'device': role,
      'buttonId': buttonId,
    };
    String? localSpeech;
    if (buttonId == 'l1_check') {
      localSpeech = buildSelfCheckText();
      body['text'] = localSpeech;
    } else if (buttonId == 'l1_consult') {
      localSpeech = buildConsultText();
      body['text'] = localSpeech;
    }
    final next = await postAction(body);
    final spoken = localSpeech ?? (next != null && next.messages.isNotEmpty ? next.messages.last.text : null);
    if (spoken != null && spoken.isNotEmpty) {
      _speakAndShow(spoken);
    }
  }

  Future<void> setPartnerName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await postAction({'action': 'set_partner', 'device': role, 'name': trimmed});
  }

  Future<void> togglePartnerMode() async {
    final nextMode = myPartnerMode == 'human' ? 'agent' : 'human';
    await postAction({'action': 'set_mode', 'device': role, 'mode': nextMode});
  }

  Future<void> sendHumanMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await postAction({'action': 'human_speak', 'device': role, 'text': trimmed});
    _speakAndShow('「$myPartnerName」：$trimmed');
  }

  Future<DeviceHubState?> postAction(Map<String, dynamic> body) async {
    final act = body['action']?.toString() ?? '';
    final isHighRisk = act.startsWith('pdca_') ||
        act.startsWith('patrol_') ||
        act == 'switch_scenario' ||
        act == 'reset' ||
        act.startsWith('mac_');
    // 离线态 Fail-Closed：拒绝 L3/L4 高危写操作
    if (!connected && isHighRisk) {
      lastError = '策略中枢离线（Fail-Closed）：禁止执行高危操作';
      notifyListeners();
      return null;
    }
    if (authToken.isEmpty) {
      await ensureAuthSession();
      if (authToken.isEmpty) return null;
    }
    try {
      final res = await http
          .post(
            Uri.parse('http://$macHost:5192/action'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        return DeviceHubState.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
      } else if (res.statusCode == 403) {
        lastError = '当前账号无权执行该协同操作 (403)';
        notifyListeners();
      } else if (res.statusCode == 401) {
        authToken = '';
        await ensureAuthSession();
      }
    } catch (_) {}
    return null;
  }

  void _handleRoomUpdate(DeviceHubState next) {
    room = next;
    // 权限、A2A 研讨与 Phase 4 安全审计版本热更新：必须置于下方早退守卫之前
    if (next.permissionsVersion > permissionsVersion) {
      unawaited(refreshPermissions());
    }
    if (next.a2aVersion > a2aVersion && authToken.isNotEmpty) {
      unawaited(fetchSeminarInvitations());
    }
    if (next.securityVersion > securityVersion &&
        next.securityVersion > _hitlForbiddenVersion &&
        authToken.isNotEmpty &&
        _manifest.canViewAuditLog) {
      unawaited(fetchPendingApprovals(notifyNew: _hitlBaselineLoaded));
    }
    // 账号会话与演练席位解耦：仅当具备 sandbox.demo_seat 且开启跟随开关时，才同步席位 agentId
    final syncedAgent = role == 'iphone'
        ? next.iphoneAgentId
        : role == 'harmony'
            ? next.harmonyAgentId
            : next.androidAgentId;
    if (effectiveDemoSeatFollow && syncedAgent.isNotEmpty && syncedAgent != agentId) {
      agentId = syncedAgent;
      unawaited(_persistPrefs());
    }
    notifyListeners();

    // 非协同/无权限账号绝不触发越权语音与锁屏通知
    if (!_manifest.canCollabInbox) return;
    if (!effectiveDemoSeatFollow &&
        !_manifest.canViewGlobalMetrics &&
        !_manifest.channelIds.contains(syncedAgent)) {
      return;
    }

    // 1. 新消息到达 → 震动 + 神经语音播报 + 电影字幕
    if (next.messages.isNotEmpty) {
      final latest = next.messages.last;
      if (latest.id != _lastMsgId) {
        _lastMsgId = latest.id;
        if (latest.fromDevice != role && latest.toDevices.contains(role)) {
          HapticFeedback.heavyImpact();
          _speakAndShow('收到 ${agentDisplayName(latest.fromAgent)}：${latest.text}');
        }
      }
    }

    // 2. 数据驱动原生系统通知：只要当前场景提示本机可操作，立刻向 iOS/Android 通知栏推送动态按钮
    final prompt = next.prompts[role];
    if (prompt == null || !prompt.notify || prompt.buttons.isEmpty) {
      if (next.phase == 'idle' || next.phase == 'done') {
        _lastNotifiedKey = '';
      }
      return;
    }
    final btnKey = prompt.buttons.map((b) => b.id).join(',');
    final key = '${next.scenarioId}|${next.phase}|${prompt.categoryId}|$btnKey';
    if (key == _lastNotifiedKey) return;
    _lastNotifiedKey = key;

    final payload = {
      'agentName': mySpec.name,
      'selfCheckText': buildSelfCheckText(),
      'consultText': buildConsultText(),
    };
    final androidActions = [
      for (final b in prompt.buttons)
        AndroidNotificationAction(
          b.id,
          b.label,
          showsUserInterface: false,
          cancelNotification: true,
        ),
    ];
    unawaited(
      AgentNotificationService.instance.showActionable(
        id: 200 + (key.hashCode.abs() % 50),
        title: prompt.title,
        body: prompt.body,
        categoryId: prompt.categoryId.isNotEmpty ? prompt.categoryId : 'jiaxian_ack',
        androidActions: androidActions,
        payload: payload,
      ),
    );
  }

  void _speakAndShow(String text) {
    _subtitleTimer?.cancel();
    subtitleText = text;
    subtitleVisible = true;
    speaking = true;
    notifyListeners();

    if (!voiceEnabled) {
      _scheduleHideSubtitle(4200);
      return;
    }

    final clean = normalizeForNeuralSpeech(text);
    final uri = Uri.http('$macHost:5191', '/tts', {
      'text': clean,
      'voice': mySpec.neuralVoice,
      'rate': mySpec.neuralRate,
      'pitch': mySpec.neuralPitch,
    });

    () async {
      try {
        await _voice.stop();
        await _voice.setVolume(1.0);
        await _voice.play(UrlSource(uri.toString()));
        // 兜底防超时：最长 14 秒后若无完成回调也自动收起
        _scheduleHideSubtitle(14000);
      } catch (_) {
        _scheduleHideSubtitle(4200);
      }
    }();
  }

  void _scheduleHideSubtitle(int ms) {
    _subtitleTimer?.cancel();
    _subtitleTimer = Timer(Duration(milliseconds: ms), () {
      subtitleVisible = false;
      speaking = false;
      notifyListeners();
    });
  }
}
