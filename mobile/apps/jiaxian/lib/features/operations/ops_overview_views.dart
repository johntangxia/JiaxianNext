import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/jiaxian_models.dart';
import '../../data/jiaxian_store.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import 'ops_charts.dart';

/// Module 1 & 2: 管理者看板 (Management Dashboard) & PV 总览 (Overview Trends).
/// Mobile-first 2×3 KPI grid, collapsible Focus Alert banner, touch-interactive
/// trend chart, and department-filtered channel cards with target/owner editing.
class OpsManagementView extends StatefulWidget {
  const OpsManagementView({
    super.key,
    required this.store,
    required this.onJumpToAlerts,
  });

  final JiaxianStore store;
  final VoidCallback onJumpToAlerts;

  @override
  State<OpsManagementView> createState() => _OpsManagementViewState();
}

class _OpsManagementViewState extends State<OpsManagementView> {
  String _selectedDepartment = '全部部门';
  bool _focusExpanded = true;

  void _openEditChannelSheet(OpsManagedChannel ch) {
    final targetCtrl = TextEditingController(text: '${ch.targetPv}');
    final deptCtrl = TextEditingController(text: ch.department);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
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
              Text(
                '编辑频道经营目标 · ${ch.name}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: deptCtrl,
                decoration: InputDecoration(
                  labelText: '责任部门',
                  filled: true,
                  fillColor: JiaxianColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: targetCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: '月度目标 PV',
                  filled: true,
                  fillColor: JiaxianColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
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
                    onPressed: () {
                      final parsed = int.tryParse(targetCtrl.text.trim());
                      widget.store.updateManagedChannel(
                        ch.channelId,
                        department: deptCtrl.text.trim().isEmpty
                            ? ch.department
                            : deptCtrl.text.trim(),
                        targetPv: parsed ?? ch.targetPv,
                      );
                      Navigator.of(ctx).pop();
                    },
                    child: const Text('保存配置'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kpis = widget.store.opsKpis;
    final trend = widget.store.opsTrend;
    final channels = widget.store.managedChannels;
    final departments = [
      '全部部门',
      ...{for (final c in channels) c.department},
    ];
    final filteredChannels = _selectedDepartment == '全部部门'
        ? channels
        : channels.where((c) => c.department == _selectedDepartment).toList();
    final width = MediaQuery.sizeOf(context).width;
    final kpiCols = width >= 720 ? 3 : 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Period switcher
        Row(
          children: [
            const Text(
              '统计周期',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: JiaxianColors.inkSecondary,
              ),
            ),
            const Spacer(),
            SegmentedButton<OpsPeriod>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: OpsPeriod.week, label: Text('周')),
                ButtonSegment(value: OpsPeriod.month, label: Text('月')),
                ButtonSegment(value: OpsPeriod.quarter, label: Text('季')),
              ],
              selected: {widget.store.opsPeriod},
              onSelectionChanged: (s) => widget.store.setOpsPeriod(s.first),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 2x3 (or 3x2 on Mate XT wide) Compact KPI Grid
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: kpis.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: kpiCols,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: width >= 720 ? 1.55 : 1.38,
          ),
          itemBuilder: (_, i) => _KpiTile(metric: kpis[i]),
        ),
        const SizedBox(height: 12),

        // Collapsible Focus Alert Banner
        JiaxianCard(
          padding: const EdgeInsets.all(14),
          borderColor: JiaxianColors.warning.withValues(alpha: 0.35),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () => setState(() => _focusExpanded = !_focusExpanded),
                child: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.exclamationmark_triangle_fill,
                      size: 16,
                      color: JiaxianColors.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '本期重点关注（${widget.store.openAlertCount} 项待处置）',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Icon(
                      _focusExpanded
                          ? CupertinoIcons.chevron_up
                          : CupertinoIcons.chevron_down,
                      size: 15,
                      color: JiaxianColors.inkMuted,
                    ),
                  ],
                ),
              ),
              if (_focusExpanded) ...[
                const SizedBox(height: 8),
                const Text(
                  '无线频道自主分发占比跌至 56.0%（-4.8pt），服务软件月度 PV 落后进度 14%；AI学习与计算保持高增。',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: JiaxianColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: widget.onJumpToAlerts,
                    child: const Text('前往增长闭环处理 →'),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Interactive PV Trend Chart
        JiaxianCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Text(
                    '12 个月 PV 同比趋势',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  Spacer(),
                  Text(
                    '手指滑动查看数值',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: JiaxianColors.inkMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              InteractivePvTrendChart(points: trend),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Department Filter + Channel Cards (replaces cramped 9-col desktop table)
        Row(
          children: [
            Text(
              '频道经营晾晒 (${filteredChannels.length})',
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            const Text(
              '点卡片改目标/部门',
              style: TextStyle(fontSize: 11.5, color: JiaxianColors.inkMuted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: departments.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final d = departments[i];
              final sel = d == _selectedDepartment;
              return GestureDetector(
                onTap: () => setState(() => _selectedDepartment = d),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: sel ? JiaxianColors.primary : JiaxianColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: sel
                          ? JiaxianColors.primary
                          : JiaxianColors.hairline,
                    ),
                  ),
                  child: Text(
                    d,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: sel ? Colors.white : JiaxianColors.inkSecondary,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        for (final ch in filteredChannels.take(10))
          OpticalWaterRipple(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _openEditChannelSheet(ch),
            child: JiaxianCard(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        ch.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: JiaxianColors.surfaceGrouped,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          ch.department,
                          style: const TextStyle(
                            fontSize: 11,
                            color: JiaxianColors.inkSecondary,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${ch.momDelta >= 0 ? '+' : ''}${(ch.momDelta * 100).toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          fontFeatures: JiaxianTheme.tabularFigures,
                          color: ch.momDelta >= 0
                              ? JiaxianColors.positive
                              : JiaxianColors.negative,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        'PV ${(ch.pv / 1000).toStringAsFixed(1)}K / 目标 ${(ch.targetPv / 1000).toStringAsFixed(1)}K',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontFeatures: JiaxianTheme.tabularFigures,
                          color: JiaxianColors.inkSecondary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '自主分发 ${(ch.selfDistributionShare * 100).toStringAsFixed(0)}%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          fontFeatures: JiaxianTheme.tabularFigures,
                          color: JiaxianColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: ch.targetCompletion.clamp(0.0, 1.0),
                      minHeight: 5,
                      color: ch.targetCompletion >= 0.95
                          ? JiaxianColors.positive
                          : JiaxianColors.primary,
                      backgroundColor: JiaxianColors.surfaceGrouped,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    ch.diagnosis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: JiaxianColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.metric});

  final OpsKpiMetric metric;

  @override
  Widget build(BuildContext context) {
    final up = metric.deltaRate >= 0;
    return JiaxianCard(
      padding: const EdgeInsets.all(13),
      borderColor: metric.isPrimary
          ? JiaxianColors.primary.withValues(alpha: 0.25)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  metric.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: JiaxianColors.inkSecondary,
                  ),
                ),
              ),
              Text(
                '${up ? '+' : ''}${(metric.deltaRate * 100).toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  fontFeatures: JiaxianTheme.tabularFigures,
                  color: up ? JiaxianColors.positive : JiaxianColors.negative,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            metric.valueText,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              fontFeatures: JiaxianTheme.tabularFigures,
              color: metric.isPrimary
                  ? JiaxianColors.primary
                  : JiaxianColors.ink,
            ),
          ),
          const Spacer(),
          MiniSparkline(
            values: metric.sparkline,
            height: 24,
            color: metric.isPrimary
                ? JiaxianColors.primary
                : (up ? JiaxianColors.positive : JiaxianColors.warning),
          ),
        ],
      ),
    );
  }
}

/// Module 2: 总览趋势 (Overview PV & Creator Engagement).
class OpsOverviewTrendsView extends StatelessWidget {
  const OpsOverviewTrendsView({super.key, required this.store});

  final JiaxianStore store;

  @override
  Widget build(BuildContext context) {
    final trend = store.opsTrend;
    final latest = trend.last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        JiaxianCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '全站流量与访问规模总览',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                '当前批次：${store.activeBatch.name}',
                style: const TextStyle(
                  fontSize: 12,
                  color: JiaxianColors.inkMuted,
                ),
              ),
              const SizedBox(height: 14),
              InteractivePvTrendChart(points: trend, height: 210),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: JiaxianCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '月度活跃创作者',
                      style: TextStyle(
                        fontSize: 12,
                        color: JiaxianColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${latest.creators} 人',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        fontFeatures: JiaxianTheme.tabularFigures,
                      ),
                    ),
                    const SizedBox(height: 8),
                    MiniSparkline(
                      values: trend.map((e) => e.creators.toDouble()).toList(),
                      color: JiaxianColors.primary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: JiaxianCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '月度互动评论者',
                      style: TextStyle(
                        fontSize: 12,
                        color: JiaxianColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${latest.commenters} 人',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        fontFeatures: JiaxianTheme.tabularFigures,
                      ),
                    ),
                    const SizedBox(height: 8),
                    MiniSparkline(
                      values: trend
                          .map((e) => e.commenters.toDouble())
                          .toList(),
                      color: JiaxianColors.positive,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        JiaxianCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '月度明细快照（近 6 期）',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              for (final p in trend.reversed.take(6))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 56,
                        child: Text(
                          p.label,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            fontFeatures: JiaxianTheme.tabularFigures,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'PV ${(p.pv / 10000).toStringAsFixed(1)}万 · UV ${(p.uv / 10000).toStringAsFixed(1)}万',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontFeatures: JiaxianTheme.tabularFigures,
                            color: JiaxianColors.inkSecondary,
                          ),
                        ),
                      ),
                      Text(
                        '互动 ${p.interactionRate.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          fontFeatures: JiaxianTheme.tabularFigures,
                          color: JiaxianColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
