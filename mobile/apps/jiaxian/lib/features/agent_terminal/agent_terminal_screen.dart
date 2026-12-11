import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'agent_catalog.dart';
import 'agent_hub_service.dart';
import 'agent_qr_scanner_screen.dart';
import 'agent_sprite_widget.dart';

class AgentTerminalScreen extends StatefulWidget {
  const AgentTerminalScreen({super.key});

  static final ValueNotifier<bool> activeNotifier = ValueNotifier<bool>(false);
  static final ValueNotifier<int> modalSheetCount = ValueNotifier<int>(0);

  @override
  State<AgentTerminalScreen> createState() => _AgentTerminalScreenState();
}

class _AgentTerminalScreenState extends State<AgentTerminalScreen> with WidgetsBindingObserver {
  final AgentHubController _hub = AgentHubController.instance;
  final TextEditingController _humanCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    AgentTerminalScreen.activeNotifier.value = true;
    WidgetsBinding.instance.addObserver(this);
    _hub.startSession();
  }

  @override
  void dispose() {
    AgentTerminalScreen.activeNotifier.value = false;
    WidgetsBinding.instance.removeObserver(this);
    _humanCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_hub.connected) {
      _hub.reconnectNow();
    }
  }

  Future<void> _openScanner() async {
    final result = await Navigator.of(context).push<ScannedMacConfig>(
      CupertinoPageRoute(builder: (_) => const AgentQrScannerScreen()),
    );
    if (result != null) {
      await _hub.updateConnection(
        host: result.host,
        newRole: result.role,
        newAgentId: result.agentId,
      );
    }
  }

  Future<void> _openHostEditor() async {
    final ctrl = TextEditingController(text: _hub.macHost);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('配置 Mac 协同中枢 IP'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Mac 局域网 IP',
            hintText: '例如 192.168.100.104',
          ),
          keyboardType: TextInputType.url,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('连接')),
        ],
      ),
    );
    if (saved != null && saved.isNotEmpty) {
      await _hub.updateConnection(host: saved);
    }
  }

  Future<void> _openPartnerEditor() async {
    final ctrl = TextEditingController(text: _hub.myPartnerName);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('设置本机 1+1 ${_hub.partnerRoleLabel}姓名'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: '真实姓名或头衔',
            hintText: '例如 陈清川（全光互联首席）',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('保存')),
        ],
      ),
    );
    if (saved != null && saved.isNotEmpty) {
      await _hub.setPartnerName(saved);
    }
  }

  Future<void> _submitHumanNote() async {
    final text = _humanCtrl.text.trim();
    if (text.isEmpty) return;
    _humanCtrl.clear();
    await _hub.sendHumanMessage(text);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _hub,
      builder: (context, _) {
        final spec = _hub.mySpec;
        final stat = _hub.myStat;
        final room = _hub.room;

        return Scaffold(
          backgroundColor: const Color(0xFFF1F5F9),
          appBar: AppBar(
            backgroundColor: Colors.white.withValues(alpha: 0.94),
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            titleSpacing: 0,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: spec.color,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${_hub.accountDisplayName} × ${spec.name}',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 7),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _hub.connected ? const Color(0xFF22C55E) : const Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: GestureDetector(
                    onTap: _hub.connected ? null : _hub.reconnectNow,
                    child: Text(
                      '${_hub.manifest.roleTierLabel} · ${_hub.connected ? "1+1 在线" : "重连总控…"}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: _hub.voiceEnabled ? '已开启神经网络语音（点击静音）' : '已静音（点击开启语音）',
                icon: Icon(_hub.voiceEnabled ? CupertinoIcons.speaker_2_fill : CupertinoIcons.speaker_slash_fill),
                color: _hub.voiceEnabled ? spec.color : const Color(0xFF64748B),
                onPressed: _hub.toggleVoice,
              ),
              PopupMenuButton<String>(
                tooltip: '切换演示身份与联机设置',
                icon: const Icon(CupertinoIcons.ellipsis_circle),
                onSelected: (value) async {
                  if (value == 'scan') {
                    await _openScanner();
                  } else if (value == 'host') {
                    await _openHostEditor();
                  } else if (value == 'rename') {
                    await _openPartnerEditor();
                  } else if (value == 'seat_follow') {
                    await _hub.setDemoSeatFollow(!_hub.demoSeatFollow);
                  } else if (value.startsWith('demo:')) {
                    final parts = value.substring(5).split('|');
                    if (parts.length == 2) {
                      await _hub.setAgent(parts[0]);
                      await _hub.setPartnerName(parts[1]);
                    }
                  }
                },
                itemBuilder: (_) => [
                  if (_hub.hasCapability('sandbox.demo_seat'))
                    PopupMenuItem(
                      value: 'seat_follow',
                      child: Text(
                        _hub.demoSeatFollow
                            ? '✅ 演练席位跟随已开启（点此关闭）'
                            : '⬜ 开启 13 场景演练席位跟随',
                      ),
                    ),
                  if (_hub.hasCapability('sandbox.demo_seat') ||
                      _hub.hasCapability('sandbox.dispatch')) ...[
                    const PopupMenuDivider(),
                    const PopupMenuItem(value: 'demo:semiconductor|陈明轩', child: Text('👤 演练席位：陈明轩 · 半导体')),
                    const PopupMenuItem(value: 'demo:compute|周毅', child: Text('👤 演练席位：周毅 · 计算')),
                    const PopupMenuItem(value: 'demo:optical|徐明辰', child: Text('🎓 演练席位：徐明辰 · 光')),
                    const PopupMenuItem(value: 'demo:energy|方明凡', child: Text('🎓 演练席位：方明凡 · 能源')),
                    const PopupMenuItem(value: 'demo:terminal|叶明瑶', child: Text('🎓 演练席位：叶明瑶 · 终端')),
                    const PopupMenuItem(value: 'demo:automotive|顾承安', child: Text('🎓 演练席位：顾承安 · 智能汽车')),
                  ],
                  const PopupMenuDivider(),
                  const PopupMenuItem(value: 'rename', child: Text('✎ 自定义当前姓名/头衔')),
                  const PopupMenuItem(value: 'scan', child: Text('📷 扫码联机 Mac 总控')),
                  const PopupMenuItem(value: 'host', child: Text('🌐 手动配置 Mac IP')),
                ],
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 680;
                final stage = _buildStage(spec, stat);
                final deck = _buildDeck(spec, room);
                if (wide) {
                  // 华为 Mate XT 展开 / 横屏：左右双栏沉浸视界
                  return Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 11, child: stage),
                        const SizedBox(width: 14),
                        Expanded(flex: 10, child: SingleChildScrollView(child: deck)),
                      ],
                    ),
                  );
                }
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      stage,
                      const SizedBox(height: 12),
                      deck,
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildStage(AgentChannelSpec spec, AgentChannelStat? stat) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(spec.interiorAsset, fit: BoxFit.cover),
            // 顶部液态玻璃频道指标条
            Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.66),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: (_hub.hasCapability('sandbox.demo_seat') ||
                                  _hub.hasCapability('sandbox.dispatch'))
                              ? DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    isDense: true,
                                    isExpanded: true,
                                    value: spec.id,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                    ),
                                    items: [
                                      for (final item in kChannelAgents)
                                        DropdownMenuItem(
                                          value: item.id,
                                          child: Text(
                                            '${item.name} · ${item.mascotTitle}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                    ],
                                    onChanged: (v) {
                                      if (v != null) _hub.setAgent(v);
                                    },
                                  ),
                                )
                              : Text(
                                  '${spec.name} · ${spec.mascotTitle}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                        ),
                        if (stat != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            '${stat.lateViews} 浏览 · ${stat.viewChangePct >= 0 ? '+' : ''}${stat.viewChangePct.toStringAsFixed(1)}%',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: stat.viewChangePct >= 0 ? const Color(0xFF15803D) : const Color(0xFFDC2626),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // 中央 4 姿势精灵主角（无白框、接地阴影、常驻舒缓活态 + 播报活泼加速）
            Align(
              alignment: const Alignment(0, 0.36),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AgentSpriteAvatar(
                    assetPath: spec.spriteAsset,
                    size: 92,
                    animated: true,
                    cycleMs: _hub.speaking ? 1450 : 3200,
                  ),
                  Transform.translate(
                    offset: const Offset(0, -8),
                    child: Container(
                      width: 58,
                      height: 12,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: RadialGradient(
                          colors: [
                            Colors.black.withValues(alpha: 0.36),
                            Colors.black.withValues(alpha: 0.12),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // 底部液态玻璃电影字幕条（说完自动隐藏）
            if (_hub.subtitleVisible)
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: GestureDetector(
                  onTap: _hub.dismissSubtitle,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.78),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.88)),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          _hub.subtitleText,
                          style: const TextStyle(fontSize: 12.5, height: 1.45, color: Color(0xFF0F172A), fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeck(AgentChannelSpec spec, DeviceHubState? room) {
    final scenario = _hub.activeScenario;
    final prompt = _hub.myPrompt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 若未连线且存在诊断原因，顶部展示清晰排查提示（如 iOS 本地网络权限开关）
        if (!_hub.connected && _hub.lastError != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFDBA74)),
            ),
            child: Row(
              children: [
                const Icon(CupertinoIcons.exclamationmark_triangle_fill, color: Color(0xFFEA580C), size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _hub.lastError!,
                    style: const TextStyle(fontSize: 11.5, height: 1.4, color: Color(0xFF9A3412), fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: _hub.reconnectNow,
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  child: const Text('重试'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],

        // 三端在线态 + 1+1 真人名牌 + 亲临/代理切换 + 后台保活开关
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (scenario != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFDBEAFE),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  scenario.label,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF1D4ED8)),
                ),
              ),
            GestureDetector(
              onTap: _openPartnerEditor,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFF93C5FD)),
                ),
                child: Text(
                  '${_hub.partnerRoleLabel}：${_hub.myPartnerName} ✎',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF1D4ED8)),
                ),
              ),
            ),
            GestureDetector(
              onTap: _hub.togglePartnerMode,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: _hub.myPartnerMode == 'human' ? const Color(0xFFDCFCE7) : const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _hub.myPartnerMode == 'human' ? '🙋 真人在席' : '🤖 Agent 代理',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: _hub.myPartnerMode == 'human' ? const Color(0xFF15803D) : const Color(0xFF475569),
                  ),
                ),
              ),
            ),
            _presenceChip('💻 Mac 小稼', room?.macOnline ?? false),
            _presenceChip('🍎 iPhone', room?.iphoneOnline ?? false),
            _presenceChip('🤖 Android', room?.androidOnline ?? false),
            _presenceChip('🌸 HarmonyOS', room?.harmonyOnline ?? false),
            FilterChip(
              label: const Text('🛡️ 后台值守', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
              selected: _hub.keepAliveEnabled,
              onSelected: _hub.setKeepAlive,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        const SizedBox(height: 10),

        // 实时交互操作卡片（数据驱动 L1-L5 全场景动态按钮）
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: spec.color.withValues(alpha: 0.25), width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: _buildPromptCard(spec, prompt),
        ),
        const SizedBox(height: 12),

        // 三端实时消息流
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '四端实时消息流（${room?.messages.length ?? 0}）',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 8),
              if (room == null || room.messages.isEmpty)
                const Text('暂无消息。Mac 发起派单后将毫秒级同步到这里，并推送到系统通知中心。', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)))
              else
                for (final m in room.messages.reversed.take(8))
                  Container(
                    margin: const EdgeInsets.only(bottom: 7),
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: (m.senderMode == 'human' && m.fromDevice != 'mac')
                          ? const Color(0xFFEFF6FF)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border(left: BorderSide(color: spec.color, width: 3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${_devLabel(m.fromDevice)} · ${agentDisplayName(m.fromAgent)}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                              ),
                            ),
                            Text(
                              m.fromDevice == 'mac'
                                  ? m.topic
                                  : (m.senderMode == 'agent'
                                      ? '🤖 Agent代理'
                                      : '${m.partnerRole == 'expert' ? '🎓' : '👤'} ${m.humanName.isNotEmpty ? m.humanName : m.topic}'),
                              style: const TextStyle(fontSize: 10.5, color: Color(0xFF2563EB), fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(m.text, style: const TextStyle(fontSize: 12, height: 1.45, color: Color(0xFF334155))),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPromptCard(AgentChannelSpec spec, DevicePrompt prompt) {
    Color buttonColor(String tone) {
      if (tone == 'warn') return const Color(0xFFEA580C);
      if (tone == 'ghost') return const Color(0xFF475569);
      return spec.color;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(prompt.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text(
          prompt.body,
          style: const TextStyle(fontSize: 12.5, height: 1.5, color: Color(0xFF475569)),
        ),
        if (prompt.copilotTip.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border(left: BorderSide(color: spec.color, width: 3)),
            ),
            child: Text(
              prompt.copilotTip,
              style: const TextStyle(fontSize: 11.5, height: 1.45, color: Color(0xFF334155), fontWeight: FontWeight.w600),
            ),
          ),
        ],
        if (prompt.buttons.length == 1) ...[
          const SizedBox(height: 10),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: buttonColor(prompt.buttons.first.tone),
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            onPressed: () => _hub.triggerStep(prompt.buttons.first.id),
            child: Text(prompt.buttons.first.label, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ] else if (prompt.buttons.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < prompt.buttons.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: buttonColor(prompt.buttons[i].tone),
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                    ),
                    onPressed: () => _hub.triggerStep(prompt.buttons[i].id),
                    child: Text(
                      prompt.buttons[i].label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _humanCtrl,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _submitHumanNote(),
                style: const TextStyle(fontSize: 12.5),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                  hintText: (_hub.room?.partnerRole ?? 'ops') == 'expert'
                      ? '输入专家架构见解或反诘（同步三端）…'
                      : '输入运营批注或自定义回复（同步三端）…',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(width: 6),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0F172A),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
              onPressed: _submitHumanNote,
              child: const Text('发送', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _presenceChip(String label, bool online) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: online ? const Color(0xFFDCFCE7) : const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: online ? const Color(0xFF15803D) : const Color(0xFF64748B),
        ),
      ),
    );
  }

  String _devLabel(String d) {
    if (d == 'mac') return '💻 Mac';
    if (d == 'iphone') return '🍎 iPhone';
    if (d == 'harmony') return '🌸 HarmonyOS';
    return '🤖 Android';
  }
}
