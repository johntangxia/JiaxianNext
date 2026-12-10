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
  });

  final String id;
  final String fromDevice;
  final String fromAgent;
  final List<String> toDevices;
  final String topic;
  final String text;

  factory DeviceHubMessage.fromJson(Map<String, dynamic> j) => DeviceHubMessage(
        id: j['id'] as String? ?? '',
        fromDevice: j['fromDevice'] as String? ?? 'mac',
        fromAgent: j['fromAgent'] as String? ?? 'xiaojia',
        toDevices: (j['toDevices'] as List<dynamic>? ?? const []).map((e) => e.toString()).toList(),
        topic: j['topic'] as String? ?? '',
        text: j['text'] as String? ?? '',
      );
}

class DeviceHubState {
  const DeviceHubState({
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
    required this.decision,
    required this.messages,
  });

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
  final String? decision;
  final List<DeviceHubMessage> messages;

  factory DeviceHubState.fromJson(Map<String, dynamic> j) {
    final devices = j['devices'] as Map<String, dynamic>? ?? const {};
    final mac = devices['mac'] as Map<String, dynamic>? ?? const {};
    final ip = devices['iphone'] as Map<String, dynamic>? ?? const {};
    final an = devices['android'] as Map<String, dynamic>? ?? const {};
    final msgs = (j['messages'] as List<dynamic>? ?? const [])
        .map((e) => DeviceHubMessage.fromJson(e as Map<String, dynamic>))
        .toList();
    return DeviceHubState(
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
      decision: j['decision'] as String?,
      messages: msgs,
    );
  }
}

/// 单例协同终端引擎：负责 SSE 长连、神经网络语音播报、演示期后台保活与系统可操作通知。
class AgentHubController extends ChangeNotifier {
  AgentHubController._();

  static final AgentHubController instance = AgentHubController._();

  String macHost = '192.168.100.104';
  String role = !kIsWeb && Platform.isIOS ? 'iphone' : 'android';
  String agentId = !kIsWeb && Platform.isIOS ? 'semiconductor' : 'compute';
  bool connected = false;
  String? lastError;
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
  bool get myChecked => role == 'iphone' ? (room?.iphoneChecked ?? false) : (room?.androidChecked ?? false);
  bool get myAcked => role == 'iphone' ? (room?.iphoneAcked ?? false) : (room?.androidAcked ?? false);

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
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 3), _connectSse);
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

  Future<void> sendSelfCheck() async {
    final text = buildSelfCheckText();
    await postAction({'action': 'device_self_check', 'device': role, 'text': text});
    _speakAndShow(text);
  }

  Future<void> sendConsult() async {
    final text = buildConsultText();
    await postAction({'action': 'iphone_consult', 'text': text});
    _speakAndShow(text);
  }

  Future<void> sendAndroidReply(String choice) async {
    final peerName = agentDisplayName(peerAgentId);
    final text = choice == 'move'
        ? '「${mySpec.name}」回复 $peerName：我可以帮你导流，但建议把你的硬核文章直接搬运发到「${mySpec.name}」频道，曝光会更大！'
        : '「${mySpec.name}」回复 $peerName：完全支持！我今天就在头号热帖详情页挂上「$peerName」推荐链接，助你读者回流！';
    await postAction({'action': 'android_reply', 'choice': choice, 'text': text});
    _speakAndShow(text);
  }

  Future<void> sendAck() async {
    final text = '「${mySpec.name}」已收到 VIP 岛审批指令，联合行动方案立即执行！';
    await postAction({'action': 'device_ack', 'device': role, 'text': text});
    _speakAndShow(text);
  }

  Future<void> postAction(Map<String, dynamic> body) async {
    try {
      await http
          .post(
            Uri.parse('http://$macHost:5192/action'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  void _handleRoomUpdate(DeviceHubState next) {
    final prevPhase = room?.phase;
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

    // 2. 阶段推进 → 推送 iOS / Android 原生可操作通知到系统消息中心
    final key = '${next.phase}|${next.iphoneChecked}|${next.androidChecked}|${next.iphoneAcked}|${next.androidAcked}';
    if (key == _lastNotifiedKey && prevPhase == next.phase) return;
    _lastNotifiedKey = key;

    final payload = {
      'agentName': mySpec.name,
      'selfCheckText': buildSelfCheckText(),
      'consultText': buildConsultText(),
    };

    if (next.phase == 'dispatched' && !myChecked) {
      unawaited(
        AgentNotificationService.instance.showActionable(
          id: 101,
          title: '📡 小稼总控 · 三端派单（${mySpec.name}）',
          body: '请立即基于真实快照完成「${mySpec.name}」自查并上报 Mac 总控。',
          categoryId: kCatDispatch,
          androidActions: const [
            AndroidNotificationAction(kActionSelfCheck, '📊 上报真实自查', showsUserInterface: false, cancelNotification: true),
          ],
          payload: payload,
        ),
      );
    } else if (next.phase == 'self-checked' && role == 'iphone') {
      unawaited(
        AgentNotificationService.instance.showActionable(
          id: 102,
          title: '💬 协同就绪 · 向 ${agentDisplayName(peerAgentId)} 发起咨询',
          body: '双机自查已完成，点击下方按钮直接向 Android 发起互推咨询（自动抄送小稼）。',
          categoryId: kCatSelfChecked,
          androidActions: const [
            AndroidNotificationAction(kActionConsult, '💬 发起互推咨询', showsUserInterface: false, cancelNotification: true),
          ],
          payload: payload,
        ),
      );
    } else if (next.phase == 'consulted' && role == 'android') {
      unawaited(
        AgentNotificationService.instance.showActionable(
          id: 103,
          title: '🤝 来自 iPhone（${agentDisplayName(peerAgentId)}）的跨端咨询',
          body: '请求在热帖详情页挂互推入口，请直接在通知栏二选一回复！',
          categoryId: kCatConsulted,
          androidActions: const [
            AndroidNotificationAction(kActionReplyMutual, '🤝 同意互推', showsUserInterface: false, cancelNotification: true),
            AndroidNotificationAction(kActionReplyMove, '📦 提议搬运', showsUserInterface: false, cancelNotification: true),
          ],
          payload: payload,
        ),
      );
    } else if (next.phase == 'approved' && !myAcked) {
      unawaited(
        AgentNotificationService.instance.showActionable(
          id: 104,
          title: '🚀 VIP 岛已批准 · 下发执行（${mySpec.name}）',
          body: '联合行动方案已生效，点击下方按钮立即向 Mac 小稼发送执行回执。',
          categoryId: kCatApproved,
          androidActions: const [
            AndroidNotificationAction(kActionAck, '🫡 发送执行回执', showsUserInterface: false, cancelNotification: true),
          ],
          payload: payload,
        ),
      );
    }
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
