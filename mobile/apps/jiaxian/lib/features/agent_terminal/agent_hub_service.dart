import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'agent_catalog.dart';
import 'agent_notifications.dart';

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
    required this.scenarioId,
    required this.partnerRole,
    required this.scenarios,
    required this.phase,
    required this.iphoneChecked,
    required this.androidChecked,
    required this.iphoneAcked,
    required this.androidAcked,
    required this.macOnline,
    required this.iphoneOnline,
    required this.androidOnline,
    required this.iphoneAgentId,
    required this.androidAgentId,
    required this.iphonePartnerName,
    required this.androidPartnerName,
    required this.iphonePartnerMode,
    required this.androidPartnerMode,
    required this.decision,
    required this.prompts,
    required this.messages,
  });

  final String scenarioId;
  final String partnerRole;
  final List<DeviceScenarioMeta> scenarios;
  final String phase;
  final bool iphoneChecked;
  final bool androidChecked;
  final bool iphoneAcked;
  final bool androidAcked;
  final bool macOnline;
  final bool iphoneOnline;
  final bool androidOnline;
  final String iphoneAgentId;
  final String androidAgentId;
  final String iphonePartnerName;
  final String androidPartnerName;
  final String iphonePartnerMode;
  final String androidPartnerMode;
  final String? decision;
  final Map<String, DevicePrompt> prompts;
  final List<DeviceHubMessage> messages;

  factory DeviceHubState.fromJson(Map<String, dynamic> j) {
    final devices = j['devices'] as Map<String, dynamic>? ?? const {};
    final mac = devices['mac'] as Map<String, dynamic>? ?? const {};
    final ip = devices['iphone'] as Map<String, dynamic>? ?? const {};
    final an = devices['android'] as Map<String, dynamic>? ?? const {};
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
      scenarioId: j['scenarioId'] as String? ?? 'l1',
      partnerRole: j['partnerRole'] as String? ?? 'ops',
      scenarios: scs,
      phase: j['phase'] as String? ?? 'idle',
      iphoneChecked: j['iphoneChecked'] == true,
      androidChecked: j['androidChecked'] == true,
      iphoneAcked: j['iphoneAcked'] == true,
      androidAcked: j['androidAcked'] == true,
      macOnline: mac['online'] == true,
      iphoneOnline: ip['online'] == true,
      androidOnline: an['online'] == true,
      iphoneAgentId: ip['agentId'] as String? ?? 'semiconductor',
      androidAgentId: an['agentId'] as String? ?? 'compute',
      iphonePartnerName: ip['partnerName'] as String? ?? '',
      androidPartnerName: an['partnerName'] as String? ?? '',
      iphonePartnerMode: ip['partnerMode'] as String? ?? 'human',
      androidPartnerMode: an['partnerMode'] as String? ?? 'human',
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

  String macHost = '192.168.3.44';
  String role = !kIsWeb && Platform.isIOS ? 'iphone' : 'android';
  String agentId = !kIsWeb && Platform.isIOS ? 'semiconductor' : 'compute';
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
  final AudioPlayer _voicePlayer = AudioPlayer();
  final AudioPlayer _keepAlivePlayer = AudioPlayer();

  bool _loaded = false;
  bool _active = false;
  String _lastNotifiedKey = '';
  String _lastMsgId = '';

  AgentChannelSpec get mySpec => channelSpecOf(agentId);
  AgentChannelStat? get myStat => stats[agentId];
  String get peerAgentId => role == 'iphone' ? (room?.androidAgentId ?? 'compute') : (room?.iphoneAgentId ?? 'semiconductor');
  DeviceScenarioMeta? get activeScenario {
    final r = room;
    if (r == null || r.scenarios.isEmpty) return null;
    for (final s in r.scenarios) {
      if (s.id == r.scenarioId) return s;
    }
    return r.scenarios.first;
  }

  String get myPartnerName {
    final raw = role == 'iphone' ? (room?.iphonePartnerName ?? '') : (room?.androidPartnerName ?? '');
    if (raw.isNotEmpty) return raw;
    return role == 'iphone' ? '林致远' : '许嘉禾';
  }

  /// 去掉括号头衔后的纯姓名（用于个人名片与小稼称呼）。
  String get accountDisplayName {
    final full = myPartnerName;
    final idx = full.indexOf('（');
    return idx > 0 ? full.substring(0, idx) : full;
  }

  String get accountRoleTitle {
    final isExpert = (room?.partnerRole ?? 'ops') == 'expert';
    return isExpert ? '${mySpec.name}领域受邀专家' : '${mySpec.name}频道负责人';
  }

  bool get hasPendingCollab => myPrompt.buttons.isNotEmpty;

  String get myPartnerMode => role == 'iphone' ? (room?.iphonePartnerMode ?? 'human') : (room?.androidPartnerMode ?? 'human');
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
    await AgentNotificationService.instance.init();
    stats = await loadAgentChannelStats();
    final prefs = await SharedPreferences.getInstance();
    macHost = prefs.getString(kPrefMacHost) ?? macHost;
    role = prefs.getString(kPrefDeviceRole) ?? role;
    agentId = prefs.getString(kPrefAgentId) ?? agentId;
    await _persistPrefs();

    _voicePlayer.onPlayerComplete.listen((_) {
      _scheduleHideSubtitle(1200);
    });
    notifyListeners();
  }

  Future<void> _persistPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kPrefMacHost, macHost);
    await prefs.setString(kPrefDeviceRole, role);
    await prefs.setString(kPrefAgentId, agentId);
  }

  Future<void> startSession() async {
    await ensureInitialized();
    _active = true;
    await _applyKeepAlive(keepAliveEnabled);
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
        await _keepAlivePlayer.setReleaseMode(ReleaseMode.loop);
        await _keepAlivePlayer.setVolume(0.01);
        await _keepAlivePlayer.play(AssetSource('agent_sandbox/silence.wav'));
      } else {
        await WakelockPlus.disable();
        await _keepAlivePlayer.stop();
      }
    } catch (_) {
      // 忽略模拟器/权限差异
    }
  }

  Future<void> updateConnection({required String host, String? newRole, String? newAgentId}) async {
    macHost = host.trim();
    if (newRole != null && (newRole == 'iphone' || newRole == 'android')) role = newRole;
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
      _voicePlayer.stop();
      _scheduleHideSubtitle(1000);
    }
    notifyListeners();
  }

  void dismissSubtitle() {
    _subtitleTimer?.cancel();
    _voicePlayer.stop();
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
      return '连接 $macHost:5192 超时：请确认 iPhone 与 Mac 在同一 Wi-Fi（非蜂窝/访客网）';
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
    try {
      final res = await http
          .post(
            Uri.parse('http://$macHost:5192/action'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        return DeviceHubState.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  void _handleRoomUpdate(DeviceHubState next) {
    room = next;
    final syncedAgent = role == 'iphone' ? next.iphoneAgentId : next.androidAgentId;
    if (syncedAgent.isNotEmpty && syncedAgent != agentId) {
      agentId = syncedAgent;
      unawaited(_persistPrefs());
    }
    notifyListeners();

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
        await _voicePlayer.stop();
        await _voicePlayer.setVolume(1.0);
        await _voicePlayer.play(UrlSource(uri.toString()));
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
