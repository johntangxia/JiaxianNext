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

  @override
  State<AgentTerminalScreen> createState() => _AgentTerminalScreenState();
}

class _AgentTerminalScreenState extends State<AgentTerminalScreen> with WidgetsBindingObserver {
  final AgentHubController _hub = AgentHubController.instance;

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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _hub,
      builder: (context, _) {
        final spec = _hub.mySpec;
        final stat = _hub.myStat;
        final room = _hub.room;
        final phase = room?.phase ?? 'idle';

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
                    _hub.role == 'iphone' ? '🍎 iPhone' : '🤖 Android',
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
                      _hub.connected ? '已连线 Mac' : '重连中（点重试）',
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
              IconButton(
                tooltip: '扫描 Mac 二维码',
                icon: const Icon(CupertinoIcons.qrcode_viewfinder),
                onPressed: _openScanner,
              ),
              IconButton(
                tooltip: '手动输入 Mac IP',
                icon: const Icon(CupertinoIcons.wifi),
                onPressed: _openHostEditor,
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 680;
                final stage = _buildStage(spec, stat);
                final deck = _buildDeck(spec, room, phase);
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              isDense: true,
                              value: spec.id,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                              items: [
                                for (final item in kChannelAgents)
                                  DropdownMenuItem(value: item.id, child: Text('${item.name} · ${item.mascotTitle}')),
                              ],
                              onChanged: (v) {
                                if (v != null) _hub.setAgent(v);
                              },
                            ),
                          ),
                        ),
                        if (stat != null)
                          Text(
                            '${stat.lateViews} 浏览 · ${stat.viewChangePct >= 0 ? '+' : ''}${stat.viewChangePct.toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: stat.viewChangePct >= 0 ? const Color(0xFF15803D) : const Color(0xFFDC2626),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // 中央 4 姿势精灵主角
            Align(
              alignment: const Alignment(0, 0.42),
              child: AgentSpriteAvatar(
                assetPath: spec.spriteAsset,
                size: 132,
                animated: _hub.speaking,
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

  Widget _buildDeck(AgentChannelSpec spec, DeviceHubState? room, String phase) {
    final peerName = agentDisplayName(_hub.peerAgentId);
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

        // 三端在线态 + 演示期后台保活开关
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _presenceChip('💻 Mac 小稼', room?.macOnline ?? false),
            _presenceChip('🍎 iPhone ${agentDisplayName(room?.iphoneAgentId ?? 'semiconductor')}', room?.iphoneOnline ?? false),
            _presenceChip('🤖 Android ${agentDisplayName(room?.androidAgentId ?? 'compute')}', room?.androidOnline ?? false),
            FilterChip(
              label: const Text('🛡️ 后台值守', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
              selected: _hub.keepAliveEnabled,
              onSelected: _hub.setKeepAlive,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        const SizedBox(height: 10),

        // 实时交互操作卡片
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: spec.color.withValues(alpha: 0.25), width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: _buildPhaseContent(spec, phase, peerName, room),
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
                '三端实时消息流（${room?.messages.length ?? 0}）',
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
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border(left: BorderSide(color: spec.color, width: 3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${_devLabel(m.fromDevice)} · ${agentDisplayName(m.fromAgent)}',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                            ),
                            Text(m.topic, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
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

  Widget _buildPhaseContent(AgentChannelSpec spec, String phase, String peerName, DeviceHubState? room) {
    switch (phase) {
      case 'idle':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('在岗值守中', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              '已开启原生系统通知与语音值守。Mac 总控（小稼）派单后，本机将立刻震动、响起神经网络语音并在系统消息中心弹出操作按钮。',
              style: const TextStyle(fontSize: 12.5, height: 1.5, color: Color(0xFF475569)),
            ),
          ],
        );
      case 'dispatched':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('📡 收到 Mac 小稼派单！', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text(
              _hub.myChecked
                  ? '✅ 你已上报自查结果，等待另一台手机（$peerName）完成自查…'
                  : '请基于 OpenGauss 真实快照完成「${spec.name}」自查并上报（也可在系统通知栏直接点按钮）。',
              style: const TextStyle(fontSize: 12.5, height: 1.5, color: Color(0xFF475569)),
            ),
            if (!_hub.myChecked) ...[
              const SizedBox(height: 10),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: spec.color, padding: const EdgeInsets.symmetric(vertical: 13)),
                onPressed: _hub.sendSelfCheck,
                child: Text('📊 上报「${spec.name}」真实自查', style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ],
        );
      case 'self-checked':
        if (_hub.role == 'iphone') {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('💬 跨端协同：咨询 Android', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              Text('双机自查完毕！向 Android（$peerName）发起跨频道互推咨询（自动抄送 Mac 小稼）。', style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569))),
              const SizedBox(height: 10),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: spec.color, padding: const EdgeInsets.symmetric(vertical: 13)),
                onPressed: _hub.sendConsult,
                child: Text('💬 向 Android（$peerName）发起互推咨询', style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          );
        }
        return Text('⏳ 双机自查已完成，等待 iPhone（$peerName）发起跨频道咨询…', style: const TextStyle(fontSize: 13, color: Color(0xFF475569)));
      case 'consulted':
        if (_hub.role == 'android') {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('🤝 收到 iPhone（$peerName）跨端咨询', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              const Text('你可以现场二选一回复——选「提议搬运」将触发 Mac 总控小稼介入仲裁！', style: TextStyle(fontSize: 12.5, color: Color(0xFF475569))),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: spec.color, padding: const EdgeInsets.symmetric(vertical: 12)),
                      onPressed: () => _hub.sendAndroidReply('mutual'),
                      child: const Text('🤝 同意互推', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEA580C), padding: const EdgeInsets.symmetric(vertical: 12)),
                      onPressed: () => _hub.sendAndroidReply('move'),
                      child: const Text('📦 提议搬运', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          );
        }
        return Text('⏳ 咨询已发出并抄送 Mac 小稼，等待 Android（$peerName）回复…', style: const TextStyle(fontSize: 13, color: Color(0xFF475569)));
      case 'replied':
        return const Text('⚖️ 两台手机协商完毕，等待 Mac 总控小稼仲裁…', style: TextStyle(fontSize: 13, color: Color(0xFF475569)));
      case 'pending-approval':
        return const Text('🏛️ 小稼已提交 VIP 岛，等待运营负责人在 Mac 上拍板…', style: TextStyle(fontSize: 13, color: Color(0xFF475569)));
      case 'approved':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('🚀 VIP 岛已批准，下发执行！', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text(
              _hub.myAcked ? '✅ 你已发送执行回执，等待另一台手机确认…' : '联合方案已生效，请发送执行回执给 Mac 小稼。',
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
            ),
            if (!_hub.myAcked) ...[
              const SizedBox(height: 10),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: spec.color, padding: const EdgeInsets.symmetric(vertical: 13)),
                onPressed: _hub.sendAck,
                child: const Text('🫡 发送执行回执', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ],
        );
      default:
        return Text(
          room?.decision == 'rejected' ? '⏸️ 方案已暂缓，已安全回岗值守。' : '✅ 本次三端协同已全部闭环执行！',
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF15803D)),
        );
    }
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

  String _devLabel(String d) => d == 'mac' ? '💻 Mac' : d == 'iphone' ? '🍎 iPhone' : '🤖 Android';
}
