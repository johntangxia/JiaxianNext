import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/jiaxian_demo_data.dart';
import '../../data/jiaxian_models.dart';
import '../../data/jiaxian_store.dart';
import '../../design/fluid_droplet_bar.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import 'ops_charts.dart';

/// Module 6: 增长闭环（告警中心 / 运营任务抽屉与复盘）+ KOL 分层 & 积分榜 + 模拟批次对比.
class OpsGrowthAndKolView extends StatefulWidget {
  const OpsGrowthAndKolView({super.key, required this.store});

  final JiaxianStore store;

  @override
  State<OpsGrowthAndKolView> createState() => _OpsGrowthAndKolViewState();
}

class _OpsGrowthAndKolViewState extends State<OpsGrowthAndKolView> {
  String _subTab = 'growth';
  String _alertFilter = 'ALL';
  String _kolTier = '全部';

  void _openTaskDetailSheet(OpsGrowthTask task) {
    final reviewCtrl = TextEditingController(text: task.reviewSummary ?? '');
    String status = task.status;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            12,
            0,
            12,
            MediaQuery.viewInsetsOf(ctx).bottom + 14,
          ),
          child: LiquidGlassSurface(
            radius: 28,
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${task.channelName} · ${task.owner} · 截止 ${task.dueDate}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: JiaxianColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 14),
                JiaxianCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '基线 ${task.baselineValue.toStringAsFixed(1)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: JiaxianColors.inkMuted,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '当前 ${task.currentValue.toStringAsFixed(1)} / 目标 ${task.targetValue.toStringAsFixed(1)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              fontFeatures: JiaxianTheme.tabularFigures,
                              color: JiaxianColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      MiniSparkline(
                        values: task.effectSeries,
                        height: 44,
                        color: JiaxianColors.primary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'DOING', label: Text('进行中')),
                    ButtonSegment(value: 'DONE', label: Text('已完成')),
                    ButtonSegment(value: 'REVIEWED', label: Text('已复盘')),
                  ],
                  selected: {status},
                  onSelectionChanged: (s) =>
                      setSheetState(() => status = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reviewCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: '任务效果复盘记录',
                    hintText: '填写拉新/召回/产能变化与经验沉淀…',
                    filled: true,
                    fillColor: JiaxianColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('关闭'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: JiaxianColors.primary,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () async {
                        await widget.store.updateGrowthTask(
                          task.id,
                          status: status,
                          reviewSummary: reviewCtrl.text.trim(),
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      child: const Text('保存更新'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openCreateTaskSheet() {
    final titleCtrl = TextEditingController();
    String channel = '无线';
    String taskType = 'ENCOURAGE_POSTING';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            12,
            0,
            12,
            MediaQuery.viewInsetsOf(ctx).bottom + 14,
          ),
          child: LiquidGlassSurface(
            radius: 26,
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '新建运营增长任务',
                  style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: '任务标题',
                    hintText: '如：无线频道周度深度拆解约稿专项',
                    filled: true,
                    fillColor: JiaxianColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final c in ['无线', '计算', 'AI学习', '华为云', '服务软件'])
                      ChoiceChip(
                        label: Text(c),
                        selected: channel == c,
                        onSelected: (_) => setSheetState(() => channel = c),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final t in [
                      ('ENCOURAGE_POSTING', '激励发文'),
                      ('RECALL_LURKERS', '沉默召回'),
                      ('IMPROVE_OWN_ENTRY', '自主入口优化'),
                    ])
                      ChoiceChip(
                        label: Text(t.$2),
                        selected: taskType == t.$1,
                        onSelected: (_) => setSheetState(() => taskType = t.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('取消'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: JiaxianColors.primary,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () async {
                        if (titleCtrl.text.trim().isEmpty) return;
                        await widget.store.createGrowthTask(
                          title: titleCtrl.text,
                          channelName: channel,
                          taskType: taskType,
                          targetValue: 300,
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      child: const Text('创建任务'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FluidDropletBar(
          scrollable: false,
          height: 40,
          selectedId: _subTab,
          items: [
            FluidDropletItem(
              id: 'growth',
              label: '告警与任务',
              badgeCount: widget.store.openAlertCount,
            ),
            const FluidDropletItem(id: 'kol', label: 'KOL与积分榜'),
            const FluidDropletItem(id: 'sim', label: '模拟批次'),
          ],
          onSelected: (id) => setState(() => _subTab = id),
        ),
        const SizedBox(height: 12),
        if (_subTab == 'growth')
          _buildGrowthSection()
        else if (_subTab == 'kol')
          _buildKolSection()
        else
          _buildSimulationSection(),
      ],
    );
  }

  Widget _buildGrowthSection() {
    final alerts = _alertFilter == 'ALL'
        ? widget.store.alerts
        : widget.store.alerts.where((a) => a.status == _alertFilter).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              '增长预警中心',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
            const Spacer(),
            for (final pair in [('ALL', '全部'), ('OPEN', '待处理'), ('ACK', '已确认')])
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: GestureDetector(
                  onTap: () => setState(() => _alertFilter = pair.$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _alertFilter == pair.$1
                          ? JiaxianColors.primary
                          : JiaxianColors.surface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      pair.$2,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _alertFilter == pair.$1
                            ? Colors.white
                            : JiaxianColors.inkSecondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        for (final alert in alerts)
          Dismissible(
            key: ValueKey('alert.${alert.id}.${alert.status}'),
            direction: alert.status == 'RESOLVED'
                ? DismissDirection.none
                : DismissDirection.endToStart,
            confirmDismiss: (_) async {
              HapticFeedback.lightImpact();
              await widget.store.updateAlertStatus(
                alert.id,
                alert.status == 'OPEN' ? 'ACK' : 'RESOLVED',
              );
              return false;
            },
            background: Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.centerRight,
              decoration: BoxDecoration(
                color: JiaxianColors.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '左滑快速确认',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            child: JiaxianCard(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _severityColor(alert.severity)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          alert.channelName,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _severityColor(alert.severity),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        alert.detectedAt,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: JiaxianColors.inkMuted,
                        ),
                      ),
                      const Spacer(),
                      _AlertStatusChip(
                        status: alert.status,
                        onTap: () => widget.store.updateAlertStatus(
                          alert.id,
                          alert.status == 'OPEN'
                              ? 'ACK'
                              : (alert.status == 'ACK' ? 'RESOLVED' : 'OPEN'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    alert.title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    alert.metricDetail,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: JiaxianColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            Text(
              '运营增长任务 (${widget.store.growthTasks.length})',
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            FilledButton.tonalIcon(
              onPressed: _openCreateTaskSheet,
              icon: const Icon(CupertinoIcons.add, size: 15),
              label: const Text('新建任务'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final task in widget.store.growthTasks)
          OpticalWaterRipple(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _openTaskDetailSheet(task),
            child: JiaxianCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          task.title,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: task.status == 'DOING'
                              ? JiaxianColors.primarySoft
                              : JiaxianColors.positive.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          task.status == 'DOING'
                              ? '进行中'
                              : (task.status == 'REVIEWED' ? '已复盘' : '已完成'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: task.status == 'DOING'
                                ? JiaxianColors.primary
                                : JiaxianColors.positive,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${task.channelName} · ${task.owner} · 当前 ${task.currentValue.toStringAsFixed(1)} / 目标 ${task.targetValue.toStringAsFixed(1)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontFeatures: JiaxianTheme.tabularFigures,
                      color: JiaxianColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: task.progress.clamp(0.0, 1.0),
                      minHeight: 5,
                      color: task.progress >= 1.0
                          ? JiaxianColors.positive
                          : JiaxianColors.primary,
                      backgroundColor: JiaxianColors.surfaceGrouped,
                    ),
                  ),
                  if (task.reviewSummary != null &&
                      task.reviewSummary!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      '复盘：${task.reviewSummary}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: JiaxianColors.inkMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildKolSection() {
    final syncedKols = widget.store.opsKolTop;
    final allKols = syncedKols.isNotEmpty
        ? syncedKols.map((k) {
            final seg = (k['segment'] as String?) ?? 'STEADY';
            final alert = k['churnAlert'] == true;
            final tier = alert
                ? '预警'
                : (seg == 'STAR_KOL' || seg == 'STAR' ? '明星' : '稳定');
            final pts = (k['points'] as num?)?.toInt() ?? 0;
            final active = (pts * 0.42).round();
            final passive = pts - active;
            final dept = (k['dept'] as String?) ?? '研发';
            return OpsKolEntry(
              rank: (k['rank'] as num?)?.toInt() ?? 1,
              name: (k['name'] as String?) ?? '',
              department: dept,
              tier: tier,
              channelLabel: dept,
              activePoints: active,
              passivePoints: passive,
              monthlyPv: 380 + (pts % 1600),
              trendDelta: alert ? -0.18 : 0.14,
            );
          }).toList()
        : JiaxianDemoData.kolLeaderboard;

    final list = _kolTier == '全部'
        ? allKols
        : allKols.where((k) => k.tier == _kolTier).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final tier in ['全部', '明星', '稳定', '预警'])
              ChoiceChip(
                label: Text(tier),
                selected: _kolTier == tier,
                onSelected: (_) => setState(() => _kolTier = tier),
              ),
          ],
        ),
        const SizedBox(height: 10),
        for (final k in list)
          JiaxianCard(
            margin: const EdgeInsets.only(bottom: 9),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 26,
                      child: Text(
                        '#${k.rank}',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          fontFeatures: JiaxianTheme.tabularFigures,
                          color: k.rank <= 3
                              ? JiaxianColors.primary
                              : JiaxianColors.inkMuted,
                        ),
                      ),
                    ),
                    Text(
                      k.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (k.tier == '预警'
                                    ? JiaxianColors.negative
                                    : JiaxianColors.primary)
                                .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        k.tier,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: k.tier == '预警'
                              ? JiaxianColors.negative
                              : JiaxianColors.primary,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${k.totalPoints} 分',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        fontFeatures: JiaxianTheme.tabularFigures,
                        color: JiaxianColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  '${k.department} · ${k.channelLabel} · 月PV ${(k.monthlyPv / 1000).toStringAsFixed(1)}K',
                  style: const TextStyle(
                    fontSize: 12,
                    color: JiaxianColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 8),
                // Active vs Passive dual-segment points bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 6,
                    child: Row(
                      children: [
                        Expanded(
                          flex: k.activePoints,
                          child: Container(color: JiaxianColors.primary),
                        ),
                        Expanded(
                          flex: k.passivePoints,
                          child: Container(
                            color: JiaxianColors.primary.withValues(
                              alpha: 0.28,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '主动积分 ${k.activePoints} · 被动获赞/阅读积分 ${k.passivePoints}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontFeatures: JiaxianTheme.tabularFigures,
                    color: JiaxianColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSimulationSection() {
    final active = widget.store.activeBatch;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        JiaxianCard(
          padding: const EdgeInsets.all(15),
          borderColor: JiaxianColors.primary.withValues(alpha: 0.3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '当前生效数据范围',
                style: TextStyle(fontSize: 12, color: JiaxianColors.inkMuted),
              ),
              const SizedBox(height: 4),
              Text(
                active.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: JiaxianColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${active.dateRange} · ${active.members} 成员 · ${active.contents} 篇内容',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: JiaxianColors.inkSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                active.summary,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: JiaxianColors.ink,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          '切换模拟批次（实时重算全站 KPI 与趋势）',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        for (final batch in JiaxianDemoData.simulationBatches)
          OpticalWaterRipple(
            borderRadius: BorderRadius.circular(18),
            onTap: () => widget.store.setActiveBatch(batch.id),
            child: JiaxianCard(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(14),
              borderColor: batch.id == active.id
                  ? JiaxianColors.primary
                  : JiaxianColors.hairline,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          batch.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          batch.summary,
                          style: const TextStyle(
                            fontSize: 12,
                            color: JiaxianColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    batch.id == active.id
                        ? CupertinoIcons.checkmark_circle_fill
                        : CupertinoIcons.circle,
                    color: batch.id == active.id
                        ? JiaxianColors.primary
                        : JiaxianColors.inkMuted,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Color _severityColor(String severity) => switch (severity) {
    'HIGH' => JiaxianColors.negative,
    'MEDIUM' => JiaxianColors.warning,
    _ => JiaxianColors.positive,
  };
}

class _AlertStatusChip extends StatelessWidget {
  const _AlertStatusChip({required this.status, required this.onTap});

  final String status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'OPEN' => ('待确认', JiaxianColors.negative),
      'ACK' => ('已确认', JiaxianColors.primary),
      _ => ('已闭环', JiaxianColors.positive),
    };
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }
}
