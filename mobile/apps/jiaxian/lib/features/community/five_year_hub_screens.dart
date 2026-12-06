import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';

const Color _kBlue = Color(0xFF007AFF);
const Color _kGreen = Color(0xFF059669);
const Color _kAmber = Color(0xFFB45309);

/// Compact Liquid Glass strip in HomeTab for F05/F06/F07/F08/F09/F12.
class FiveYearHomeExtensions extends StatefulWidget {
  const FiveYearHomeExtensions({
    super.key,
    required this.channelKey,
    required this.channelLabel,
    required this.isDomainChannel,
  });

  final String channelKey;
  final String channelLabel;
  final bool isDomainChannel;

  @override
  State<FiveYearHomeExtensions> createState() => _FiveYearHomeExtensionsState();
}

class _FiveYearHomeExtensionsState extends State<FiveYearHomeExtensions> {
  bool _breakthroughOn = true;
  bool _agentExpanded = false;
  bool _agentSynced = false;

  void _push(Widget screen) {
    Navigator.of(context).push(CupertinoPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _HubChip(
                label: '作战沙盘',
                dotColor: _kBlue,
                onTap: () => _push(const WarroomScreen()),
              ),
              const SizedBox(width: 8),
              _HubChip(
                label: 'DIKW 图谱',
                dotColor: const Color(0xFF0EA5E9),
                onTap: () => _push(const DikwGraphScreen()),
              ),
              const SizedBox(width: 8),
              _HubChip(
                label: '创新雷达',
                dotColor: _kGreen,
                onTap: () => _push(const OpsRadarScreen()),
              ),
              const SizedBox(width: 8),
              _HubChip(
                label: '跨界碰撞榜',
                dotColor: _kAmber,
                onTap: () => _push(const CollisionBoardScreen()),
              ),
              const SizedBox(width: 8),
              _HubChip(
                label: 'L5 分身安全',
                dotColor: const Color(0xFF6366F1),
                onTap: () => _push(const SecurityCenterScreen()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (widget.channelKey == 'recommended')
          GestureDetector(
            onTap: () => setState(() => _breakthroughOn = !_breakthroughOn),
            child: LiquidGlassSurface(
              radius: 16,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    _breakthroughOn
                        ? CupertinoIcons.sparkles
                        : CupertinoIcons.circle,
                    size: 16,
                    color: _breakthroughOn ? _kBlue : JiaxianColors.inkMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _breakthroughOn
                          ? 'F09 · 70/30 破茧启发已开启（含 30% 跨产业异构帖）'
                          : '仅看本专业（点此开启 30% 破茧启发）',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _breakthroughOn ? _kBlue : JiaxianColors.inkMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (widget.isDomainChannel)
          LiquidGlassSurface(
            radius: 18,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _kBlue.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'F08 · ${widget.channelLabel}代言 Agent',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _kBlue,
                        ),
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () =>
                          setState(() => _agentExpanded = !_agentExpanded),
                      child: Text(
                        _agentExpanded ? '收起对照' : '同屏对照 ↗',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _kBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '检测到「${widget.channelLabel}」与兄弟产业频道存在 200kW 液冷热流 × 0.35mm 流道良率共振。',
                  style: const TextStyle(fontSize: 12.5, height: 1.45),
                ),
                if (_agentExpanded) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _MiniMetricBox(
                          tag: '本频道实测',
                          title: '200kW PUE 1.07',
                          sub: '进液 42℃ · 冗余 14%',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MiniMetricBox(
                          tag: '跨频道共振',
                          title: '0.35mm 良率 98.6%',
                          sub: '热点 112W/cm² 对齐',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      minimumSize: const Size(0, 28),
                      color: _agentSynced ? _kGreen : _kBlue,
                      borderRadius: BorderRadius.circular(99),
                      onPressed: () => setState(() => _agentSynced = true),
                      child: Text(
                        _agentSynced ? '已同步作战沙盘 ✓' : '同步至作战沙盘',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 10),
      ],
    );
  }
}

class _HubChip extends StatelessWidget {
  const _HubChip({
    required this.label,
    required this.dotColor,
    required this.onTap,
  });
  final String label;
  final Color dotColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: LiquidGlassSurface(
        radius: 99,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniMetricBox extends StatelessWidget {
  const _MiniMetricBox({
    required this.tag,
    required this.title,
    required this.sub,
  });
  final String tag;
  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _kBlue.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBlue.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tag,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: _kBlue,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          Text(
            sub,
            style: const TextStyle(fontSize: 11, color: JiaxianColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

/// F03: 人机双写副驾卡片 (Mounted in PublishTab)
class DualWriteCopilotCard extends StatefulWidget {
  const DualWriteCopilotCard({
    super.key,
    required this.onLoadSample,
    required this.onInsertCitation,
  });

  final VoidCallback onLoadSample;
  final ValueChanged<String> onInsertCitation;

  @override
  State<DualWriteCopilotCard> createState() => _DualWriteCopilotCardState();
}

class _DualWriteCopilotCardState extends State<DualWriteCopilotCard> {
  bool _verified = false;
  final Set<String> _inserted = {};

  static const _cards = [
    (
      id: 'ev1',
      ch: '制造频道 · 沈知微',
      title: '0.35mm 真空钎焊阶梯冷板量产良率 98.6%',
      note: '校验提示：0.25mm 流道量产良率仅 78%，建议改用 0.35mm 阶梯流道。',
      cite:
          '\n\n> [引用 · 制造频道 · 沈知微] 0.35mm 阶梯流道气密良率 98.6%，温升仅 +1.4℃（来源：#349）。',
    ),
    (
      id: 'ev2',
      ch: '光频道 · 陈景行',
      title: 'DWDM 800G 跨机柜全光互联 P99 延迟 -31%',
      note: '跨层补全：机柜布线槽需预留 ≥18mm 光纤弯折半径。',
      cite:
          '\n\n> [引用 · 光频道 · 陈景行] DWDM 800G P99 延迟降至 98μs (-31%)，需预留 18mm 弯折槽（来源：#347）。',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LiquidGlassSurface(
      radius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'F03 · 小稼人机双写副驾',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: _kBlue,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '跨 28 频道实测论据交叉校验',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: const Size(0, 32),
                color: _kBlue.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(99),
                onPressed: widget.onLoadSample,
                child: const Text(
                  '📋 载入 200kW 日志',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _kBlue,
                  ),
                ),
              ),
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: const Size(0, 32),
                color: _kBlue,
                borderRadius: BorderRadius.circular(99),
                onPressed: () => setState(() => _verified = true),
                child: const Text(
                  '🔍 跨频道交叉校验',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          if (_verified) ...[
            const SizedBox(height: 10),
            for (final c in _cards)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _kBlue.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.ch,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _kBlue,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      c.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      c.note,
                      style: const TextStyle(fontSize: 11.5, color: _kAmber),
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () {
                        if (_inserted.contains(c.id)) return;
                        setState(() => _inserted.add(c.id));
                        widget.onInsertCitation(c.cite);
                      },
                      child: Text(
                        _inserted.contains(c.id)
                            ? '✓ 已插入带出处引用卡'
                            : '➕ 一键插入带出处引用卡',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _inserted.contains(c.id) ? _kGreen : _kBlue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// F10: 直播与视频思想同传 × 帧级论据切片 (Mounted in VideoTab)
class LiveThoughtSliceCard extends StatefulWidget {
  const LiveThoughtSliceCard({super.key});

  @override
  State<LiveThoughtSliceCard> createState() => _LiveThoughtSliceCardState();
}

class _LiveThoughtSliceCardState extends State<LiveThoughtSliceCard> {
  int _idx = 0;
  final Set<int> _cited = {};

  static const _slices = [
    (
      ts: '04:12',
      ch: '能源',
      title: '200kW 全液冷冷板热流红外实拍帧',
      sub: '「思想同传」冷板进液 42℃ 仍可把 PUE 压在 1.07，但局部热点需算法配合。',
      metric: 'PUE 1.07 · 冗余 14%',
    ),
    (
      ts: '11:38',
      ch: '光',
      title: 'DWDM 800G 跨机柜眼图与尾延迟对比帧',
      sub: '「思想同传」跨柜 KV-Cache 切到全光直连，P99 尾延迟直接降至 98μs。',
      metric: 'P99 -31% · 功耗 -28%',
    ),
    (
      ts: '19:05',
      ch: '制造',
      title: '0.35mm 阶梯流道真空钎焊良率剖面帧',
      sub: '「思想同传」流道放宽至 0.35mm 后量产气密良率跃升至 98.6%。',
      metric: '量产良率 98.6%',
    ),
    (
      ts: '26:40',
      ch: '计算',
      title: '灵衢 2.0 统一总线万卡通信吞吐帧',
      sub: '「思想同传」消除跨节点拷贝后内存带宽利用率达到 91%。',
      metric: '带宽利用率 91%',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final active = _slices[_idx];
    return LiquidGlassSurface(
      radius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'F10 · 思想同传 × 帧级论据切片',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: _kBlue,
                ),
              ),
              const Spacer(),
              Text(
                '已引用 ${_cited.length} 帧',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _kGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0B162D), Color(0xFF132A52)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '● ${active.ts} · ${active.ch}频道 · ${active.metric}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF7DD3FC),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  active.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  active.sub,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFE2E8F0),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 30),
                  color: _cited.contains(_idx) ? _kGreen : _kBlue,
                  borderRadius: BorderRadius.circular(99),
                  onPressed: () => setState(() => _cited.add(_idx)),
                  child: Text(
                    _cited.contains(_idx) ? '已拖入提案引用 ✓' : '📎 一键拖入提案引用',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (int i = 0; i < _slices.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _idx = i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: i == _idx
                          ? _kBlue
                          : _kBlue.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${_slices[i].ts} ${_slices[i].ch}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: i == _idx ? Colors.white : _kBlue,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// F02 (Tradeoff Matrix) & F04 (08:30 Backstage Briefing) for XiaoJia Workbench
class XiaoJiaTradeoffMobileCard extends StatefulWidget {
  const XiaoJiaTradeoffMobileCard({super.key});

  @override
  State<XiaoJiaTradeoffMobileCard> createState() =>
      _XiaoJiaTradeoffMobileCardState();
}

class _XiaoJiaTradeoffMobileCardState extends State<XiaoJiaTradeoffMobileCard> {
  bool _generated = false;
  bool _drafted = false;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassSurface(
      radius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'F02 · 召唤形态 · 跨 28 频道多帖权衡矩阵',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: _kBlue,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '已勾选：光 DWDM 800G · 计算 灵衢 2.0 · 能源 200kW 液冷',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: const Size(0, 30),
                color: _kBlue,
                borderRadius: BorderRadius.circular(99),
                onPressed: () => setState(() => _generated = true),
                child: const Text(
                  '⚡ 生成五层权衡矩阵',
                  style: TextStyle(fontSize: 12, color: Colors.white),
                ),
              ),
              if (_generated)
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 30),
                  color: _kGreen,
                  borderRadius: BorderRadius.circular(99),
                  onPressed: () => setState(() => _drafted = true),
                  child: const Text(
                    '📝 生成发言草稿',
                    style: TextStyle(fontSize: 12, color: Colors.white),
                  ),
                ),
            ],
          ),
          if (_generated) ...[
            const SizedBox(height: 8),
            const Text(
              '• L3 光：P99 -31%（约束：18mm 弯折槽）\n• L2 计算：带宽 91%（约束：热点 112W/cm²）\n• L1 能源：PUE 1.07（约束：0.35mm 流道良率 98.6%）',
              style: TextStyle(fontSize: 12, height: 1.5),
            ),
          ],
          if (_drafted) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _kGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                '评审发言草稿已生成 ✓：建议采用 DWDM 800G + 0.35mm 阶梯冷板折中方案，兼顾 PUE 1.07 与 98.6% 量产良率。',
                style: TextStyle(fontSize: 12, color: _kGreen),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class XiaoJiaBackstageMobileCard extends StatefulWidget {
  const XiaoJiaBackstageMobileCard({super.key});

  @override
  State<XiaoJiaBackstageMobileCard> createState() =>
      _XiaoJiaBackstageMobileCardState();
}

class _XiaoJiaBackstageMobileCardState
    extends State<XiaoJiaBackstageMobileCard> {
  bool _approved = false;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassSurface(
      radius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'F04 · 幕后形态 · 08:30 异构早报',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0369A1),
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            '02:15 慕尼黑研究所硅光 CPO 拓扑更新 + 04:40 液冷泵阀交期预警',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: const Size(0, 30),
            color: _approved ? _kGreen : _kBlue,
            borderRadius: BorderRadius.circular(99),
            onPressed: () => setState(() => _approved = true),
            child: Text(
              _approved ? '跨部门撮合函已留痕发送 ✓' : '✓ 人工确认发送跨部门撮合函',
              style: const TextStyle(fontSize: 12, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// F07: 跨频道作战沙盘 Screen
class WarroomScreen extends StatefulWidget {
  const WarroomScreen({super.key});

  @override
  State<WarroomScreen> createState() => _WarroomScreenState();
}

class _WarroomScreenState extends State<WarroomScreen> {
  int _tab = 0;
  bool _resolved = false;
  bool _signed = false;

  static const _tabs = ['AI DC', '智能体网络', '乾崑智驾'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('F07 · 跨频道作战沙盘')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (int i = 0; i < _tabs.length; i++)
                ChoiceChip(
                  label: Text(_tabs[i]),
                  selected: _tab == i,
                  onSelected: (_) => setState(() {
                    _tab = i;
                    _resolved = false;
                    _signed = false;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 12),
          for (final row in const [
            ('L5 应用层', '终端 · 智驾 · 专利', '万卡仿真提速 +40%', null),
            ('L4 模型层', 'AI 研发 · 算法', 'MoE 稀疏路由压降热密度 -34%', null),
            ('L3 基础设施', '光 · 数通 · 存储', 'DWDM 800G P99 -31%', '需 18mm 弯折槽'),
            ('L2 芯片计算', '计算 · 半导体', '灵衢 2.0 带宽利用率 91%', '热点 112W/cm²'),
            ('L1 能源制造', '能源 · 制造', '200kW PUE 1.07', '0.35mm 良率 98.6%'),
          ])
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text('${row.$1} · ${row.$2}'),
                subtitle: Text(row.$3),
                trailing: row.$4 == null
                    ? const Text('✓ 对齐', style: TextStyle(color: _kGreen))
                    : Text(
                        _resolved ? '✓ 已收敛' : '⚠ ${row.$4}',
                        style: TextStyle(
                          color: _resolved ? _kGreen : Colors.red,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () => setState(() => _resolved = true),
            child: Text(_resolved ? '跨层冲突已收敛 ✓' : '⚖️ 一键收敛跨层参数冲突'),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => setState(() {
              _resolved = true;
              _signed = true;
            }),
            child: Text(_signed ? '五层联合会签已提交 ✓' : '✓ 在线联合会签立项'),
          ),
        ],
      ),
    );
  }
}

/// F05: DIKW 知识图谱演进 Screen
class DikwGraphScreen extends StatefulWidget {
  const DikwGraphScreen({super.key});

  @override
  State<DikwGraphScreen> createState() => _DikwGraphScreenState();
}

class _DikwGraphScreenState extends State<DikwGraphScreen> {
  int _stage = 0;
  bool _exported = false;
  static const _stages = [
    ('D · Data', '28 频道一线工程实测入湖', '200kW 液冷曲线 · 昇腾热流 · DWDM 800G 眼图'),
    ('I · Info', '20 万+ 专家实绩画像与参数台账', '周明远 × 沈知微 × 陈景行跨层互补识别'),
    ('K · Knowledge', '跨产业观点冲突与物理权衡图谱', '0.35mm 阶梯流道良率 98.6% 收敛冲突'),
    ('W · Wisdom', '组织级可立项联合预研 Idea', '联合提案 #PR-2026-0842（附 3 项系统专利）'),
  ];

  @override
  Widget build(BuildContext context) {
    final cur = _stages[_stage];
    return Scaffold(
      appBar: AppBar(title: const Text('F05 · DIKW 知识图谱演进')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (int i = 0; i < _stages.length; i++)
                ChoiceChip(
                  label: Text(_stages[i].$1),
                  selected: _stage == i,
                  onSelected: (_) => setState(() => _stage = i),
                ),
            ],
          ),
          const SizedBox(height: 16),
          LiquidGlassSurface(
            radius: 20,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cur.$2,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(cur.$3, style: const TextStyle(fontSize: 13.5, height: 1.5)),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () => setState(() => _exported = true),
                  child: Text(_exported ? '已萃取 DIKW 溯源立项卡 ✓' : '✦ 萃取当前链路为立项智慧卡'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// F06: 敏捷运营驾驶舱 & 创新雷达 Screen
class OpsRadarScreen extends StatefulWidget {
  const OpsRadarScreen({super.key});

  @override
  State<OpsRadarScreen> createState() => _OpsRadarScreenState();
}

class _OpsRadarScreenState extends State<OpsRadarScreen> {
  bool _attr = false;
  bool _sim = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('F06 · 敏捷运营与创新雷达')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const ListTile(
            title: Text('日活跃硬核专家 42,860 (+14.2%)'),
            subtitle: Text('23 产业跨界互访率 31.8% · 本月联合提案 29 份'),
          ),
          FilledButton(
            onPressed: () => setState(() => _attr = true),
            child: const Text('🔍 小稼 3 秒异常归因'),
          ),
          if (_attr)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                '✓ 归因结论：能源×计算跨界流量 +62%，无线/终端下滑 11%，已生成端云协同专题行动单。',
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => setState(() => _sim = true),
            child: const Text('🧪 KOL 预警仿真推演'),
          ),
          if (_sim)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                '✓ 仿真结果：小稼约稿 + 圆桌主宾方案可将 30 天 KOL 留存从 61% 提升至 94% (+33pp)。',
              ),
            ),
        ],
      ),
    );
  }
}

/// F09: 跨界碰撞榜 Screen
class CollisionBoardScreen extends StatelessWidget {
  const CollisionBoardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('F09 · 跨界碰撞榜')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          ListTile(
            leading: CircleAvatar(child: Text('1')),
            title: Text('AI DC 跨五层联合复盘：昇腾 × 200kW 液冷'),
            subtitle: Text('能源 × 计算 × 光 × 制造 · 98.4 烈度 · 428 人参与'),
          ),
          ListTile(
            leading: CircleAvatar(child: Text('2')),
            title: Text('DWDM 800G 全光互联跨机柜实测'),
            subtitle: Text('光 × 数通 × AI 研发 · 94.2 烈度 · 338 人参与'),
          ),
          ListTile(
            leading: CircleAvatar(child: Text('3')),
            title: Text('0.35mm 真空钎焊微流道量产良率边界'),
            subtitle: Text('制造 × 能源 × 供应链 · 91.7 烈度 · 296 人参与'),
          ),
        ],
      ),
    );
  }
}

/// F12: L5 专家数字分身 × 权限边界与安全审批中心 Screen
class SecurityCenterScreen extends StatefulWidget {
  const SecurityCenterScreen({super.key});

  @override
  State<SecurityCenterScreen> createState() => _SecurityCenterScreenState();
}

class _SecurityCenterScreenState extends State<SecurityCenterScreen> {
  bool _l2 = true;
  bool _l4Blocked = true;
  bool _approved = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('F12 · L5 分身与安全审批中心')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('L2 内部公开语料自动答疑'),
            value: _l2,
            onChanged: (v) => setState(() => _l2 = v),
          ),
          SwitchListTile(
            title: const Text('L4 绝密参数严格隔离（禁止分身读取）'),
            value: _l4Blocked,
            onChanged: (v) => setState(() => _l4Blocked = v),
          ),
          const Divider(),
          ListTile(
            title: const Text('待审批：向制造部沈知微发送 AI DC 联调邀约函'),
            subtitle: Text(_approved ? '已人工确认并写入审计日志 ✓' : '高风险跨部门写操作 · 需二次确认'),
            trailing: FilledButton(
              onPressed: () => setState(() => _approved = true),
              child: Text(_approved ? '已执行 ✓' : '同意执行'),
            ),
          ),
        ],
      ),
    );
  }
}
