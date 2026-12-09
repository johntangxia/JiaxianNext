import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/jiaxian_demo_data.dart';
import '../../data/jiaxian_models.dart';
import '../../data/jiaxian_store.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import 'ops_charts.dart';

/// Module 3: 访问流向 (Visit Flow) — Mobile entry cards + interactive pipe diagram
/// + One-tap Landscape Fullscreen Panoramic Canvas.
class OpsVisitFlowView extends StatefulWidget {
  const OpsVisitFlowView({super.key, required this.store});

  final JiaxianStore store;

  @override
  State<OpsVisitFlowView> createState() => _OpsVisitFlowViewState();
}

class _OpsVisitFlowViewState extends State<OpsVisitFlowView> {
  String? _selectedEntry;

  static const Map<String, String> _flowLabels = {
    'welink': 'WeLink 群',
    'w3': 'W3 网站',
    'app': '稼先应用号',
    'w3search': 'W3 搜索',
    'otherSite': '其他网站',
    'direct': '主动打开',
    'voice': '心声社区',
    'public': '稼先公众号',
    'content': '内容详情',
    'channel': '综合频道',
    'domain': '领域频道',
    'personal': '个人中心',
    'expert': '专家主页',
    'detailRecommend': '详情页推荐',
    'recommended': '推荐',
    'follow': '关注',
    'search': '一站式搜索',
    'followAccount': '关注账号',
    'reserve': '预约直播',
    'like': '点赞',
    'comment': '评论',
    'favorite': '收藏',
    'share': '转发',
    'end': '结束访问',
  };

  ({
    int totalVisits,
    int maxSteps,
    List<OpsVisitFlowEdge> edges,
    List<({String entry, String pathText, int steps, int count, double share})> fullPaths,
  }) _resolveFlowData() {
    final snap = widget.store.opsVisitFlowSnapshot;
    final rawVisits = snap?['visits'];
    if (snap != null && rawVisits is List && rawVisits.isNotEmpty) {
      final entryTotals = <String, int>{};
      final pairCounts = <String, ({String entry, String target, int count})>{};
      final parsedPaths = <({String entry, String pathText, int steps, int count})>[];
      var maxSteps = 0;
      var total = 0;

      for (final item in rawVisits.whereType<Map<String, dynamic>>()) {
        final rawPath = (item['path'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .toList();
        final cnt = (item['count'] as num?)?.toInt() ?? 0;
        if (rawPath.isEmpty || cnt <= 0) continue;
        total += cnt;
        final entryLabel = _flowLabels[rawPath.first] ?? rawPath.first;
        entryTotals[entryLabel] = (entryTotals[entryLabel] ?? 0) + cnt;
        final stepsCount = (rawPath.length - 1).clamp(0, 99);
        if (stepsCount > maxSteps) maxSteps = stepsCount;

        // First meaningful in-site destination for pipe diagram aggregation
        final targetKey = rawPath.length > 1 ? rawPath[1] : rawPath.first;
        final targetLabel = _flowLabels[targetKey] ?? targetKey;
        final pairKey = '$entryLabel|$targetLabel';
        final existing = pairCounts[pairKey];
        pairCounts[pairKey] = (
          entry: entryLabel,
          target: targetLabel,
          count: (existing?.count ?? 0) + cnt,
        );

        final pathText = rawPath.map((k) => _flowLabels[k] ?? k).join(' → ');
        parsedPaths.add((
          entry: entryLabel,
          pathText: pathText,
          steps: stepsCount,
          count: cnt,
        ));
      }

      final edges = pairCounts.values
          .map(
            (p) => OpsVisitFlowEdge(
              entryLabel: p.entry,
              targetLabel: p.target,
              visits: p.count,
              shareOfEntry: (p.count / (entryTotals[p.entry] ?? 1)).clamp(0.0, 1.0),
            ),
          )
          .toList()
        ..sort((a, b) => b.visits.compareTo(a.visits));

      final fullPaths = parsedPaths
          .map(
            (p) => (
              entry: p.entry,
              pathText: p.pathText,
              steps: p.steps,
              count: p.count,
              share: total > 0 ? p.count / total : 0.0,
            ),
          )
          .toList()
        ..sort((a, b) => b.count.compareTo(a.count));

      return (
        totalVisits: (snap['total'] as num?)?.toInt() ?? total,
        maxSteps: maxSteps,
        edges: edges,
        fullPaths: fullPaths,
      );
    }

    // Fallback to static edges only in headless unit tests without asset bundle
    final fallbackEdges = JiaxianDemoData.visitFlowEdges;
    final total = fallbackEdges.fold<int>(0, (s, e) => s + e.visits);
    return (
      totalVisits: total,
      maxSteps: 3,
      edges: fallbackEdges,
      fullPaths: fallbackEdges
          .map(
            (e) => (
              entry: e.entryLabel,
              pathText: '${e.entryLabel} → ${e.targetLabel}',
              steps: 2,
              count: e.visits,
              share: e.shareOfEntry,
            ),
          )
          .toList(),
    );
  }

  Future<void> _openLandscapePanorama(List<OpsVisitFlowEdge> edges) async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    if (!mounted) return;
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (ctx) => Scaffold(
            backgroundColor: JiaxianColors.canvas,
            appBar: AppBar(
              title: const Text('访问流向全景管道图（可双指缩放拖拽）'),
              leading: IconButton(
                icon: const Icon(CupertinoIcons.xmark),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
            body: SafeArea(
              child: InteractiveViewer(
                minScale: 0.85,
                maxScale: 2.6,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: JiaxianCard(
                    padding: const EdgeInsets.all(16),
                    child: VisitFlowPipeCanvas(
                      edges: edges,
                      selectedEntry: _selectedEntry,
                      height: 320,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    } finally {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final flow = _resolveFlowData();
    final edges = flow.edges;
    final entries = <String>{for (final p in flow.fullPaths) p.entry}.toList();
    final totalVisits = flow.totalVisits;
    final filteredPaths = _selectedEntry == null
        ? flow.fullPaths
        : flow.fullPaths.where((p) => p.entry == _selectedEntry).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Summary Strip (synced with PC Visit Flow)
        Row(
          children: [
            _FlowStatPill(
              label: '总访问次数',
              value: totalVisits >= 10000
                  ? '${(totalVisits / 10000).toStringAsFixed(1)}万'
                  : '$totalVisits 次',
            ),
            const SizedBox(width: 8),
            _FlowStatPill(label: '核心入口', value: '${entries.length} 个'),
            const SizedBox(width: 8),
            _FlowStatPill(
              label: '全量路径',
              value: '${flow.fullPaths.length} 条 · ${flow.maxSteps} 步',
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Inline interactive pipe diagram + Landscape fullscreen trigger
        JiaxianCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    '入口 → 频道流体管道图',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  OpticalWaterRipple(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => _openLandscapePanorama(edges),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: JiaxianColors.primarySoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.arrow_up_left_arrow_down_right,
                            size: 13,
                            color: JiaxianColors.primary,
                          ),
                          SizedBox(width: 4),
                          Text(
                            '横屏全景',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: JiaxianColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              VisitFlowPipeCanvas(
                edges: edges,
                selectedEntry: _selectedEntry,
                height: 250,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Entry Filter Chips
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _EntryChip(
                label: '全部入口',
                selected: _selectedEntry == null,
                onTap: () => setState(() => _selectedEntry = null),
              ),
              for (final entry in entries)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: _EntryChip(
                    label: entry,
                    selected: _selectedEntry == entry,
                    onTap: () => setState(() => _selectedEntry = entry),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Full-Step Path Cards (matching PC Visit Flow paths)
        for (final path in filteredPaths)
          JiaxianCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        path.pathText,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${path.count} 次',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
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
                    value: (path.share * 6).clamp(0.05, 1.0),
                    minHeight: 5,
                    color: JiaxianColors.primary,
                    backgroundColor: JiaxianColors.surfaceGrouped,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${path.steps} 步完整链路 · 占全站访问 ${(path.share * 100).toStringAsFixed(1)}%',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: JiaxianColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _FlowStatPill extends StatelessWidget {
  const _FlowStatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: JiaxianCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: JiaxianColors.inkMuted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                fontFeatures: JiaxianTheme.tabularFigures,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryChip extends StatelessWidget {
  const _EntryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? JiaxianColors.primary : JiaxianColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? JiaxianColors.primary : JiaxianColors.hairline,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : JiaxianColors.inkSecondary,
          ),
        ),
      ),
    );
  }
}

/// Module 4: 频道驾驶舱 & 竞赛榜 (1+2 Podium + 4-Dim Health Bars + Channel→Account→Blogger→Content Drilldown).
class OpsChannelContestView extends StatelessWidget {
  const OpsChannelContestView({super.key, required this.store});

  final JiaxianStore store;

  void _openChannelDrillSheet(BuildContext context, OpsManagedChannel ch) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        maxChildSize: 0.9,
        minChildSize: 0.45,
        builder: (_, sc) => Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          child: LiquidGlassSurface(
            radius: 28,
            padding: const EdgeInsets.all(18),
            child: ListView(
              controller: sc,
              children: [
                Text(
                  '${ch.name} · 频道下钻分析',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${ch.department} · 健康分 ${ch.healthScore.toStringAsFixed(1)} · 自主分发 ${(ch.selfDistributionShare * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: JiaxianColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                // 4-dimension scores
                JiaxianCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '四维健康诊断',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final pair in [
                        ('规模得分', ch.dimensionScores[0]),
                        ('增长动能', ch.dimensionScores[1]),
                        ('互动深度', ch.dimensionScores[2]),
                        ('自主分发', ch.dimensionScores[3]),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 64,
                                child: Text(
                                  pair.$1,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: JiaxianColors.inkSecondary,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: (pair.$2 / 100).clamp(0.0, 1.0),
                                    minHeight: 6,
                                    color: JiaxianColors.primary,
                                    backgroundColor:
                                        JiaxianColors.surfaceGrouped,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 32,
                                child: Text(
                                  pair.$2.toStringAsFixed(0),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: JiaxianTheme.tabularFigures,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  '下钻路径：频道 → 核心专栏账号 → 博主 → 爆款内容',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: JiaxianColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                for (final acc in ch.topAccounts)
                  JiaxianCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              acc.accountName,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'PV ${(acc.pv / 1000).toStringAsFixed(1)}K',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                fontFeatures: JiaxianTheme.tabularFigures,
                                color: JiaxianColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '主理博主：${acc.bloggerName} · 互动 ${acc.interactions} · 自主分发 ${(acc.selfShare * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                            fontSize: 12,
                            color: JiaxianColors.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: JiaxianColors.surfaceGrouped,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '代表内容：《${acc.topTitle}》',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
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
    final sorted = [...store.managedChannels]
      ..sort((a, b) => b.healthScore.compareTo(a.healthScore));
    final first = sorted[0];
    final second = sorted[1];
    final third = sorted[2];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '频道健康度竞赛领奖台',
          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        // 1 + 2 Mobile Podium (Full-width Champion + 2nd/3rd side-by-side)
        OpticalWaterRipple(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openChannelDrillSheet(context, first),
          child: JiaxianCard(
            padding: const EdgeInsets.all(16),
            borderColor: JiaxianColors.primary.withValues(alpha: 0.35),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: JiaxianColors.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    '1',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${first.name} · 综合冠军',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${first.department} · 自主分发 ${(first.selfDistributionShare * 100).toStringAsFixed(0)}%',
                        style: const TextStyle(
                          fontSize: 12,
                          color: JiaxianColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      first.healthScore.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        fontFeatures: JiaxianTheme.tabularFigures,
                        color: JiaxianColors.primary,
                      ),
                    ),
                    const Text(
                      '健康分',
                      style: TextStyle(
                        fontSize: 11,
                        color: JiaxianColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _PodiumMiniCard(
                rank: 2,
                ch: second,
                onTap: () => _openChannelDrillSheet(context, second),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PodiumMiniCard(
                rank: 3,
                ch: third,
                onTap: () => _openChannelDrillSheet(context, third),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Row(
          children: [
            Text(
              '全部 23 领域频道驾驶舱',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
            Spacer(),
            Text(
              '点击下钻账号与内容',
              style: TextStyle(fontSize: 11.5, color: JiaxianColors.inkMuted),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < sorted.length; i++)
          OpticalWaterRipple(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _openChannelDrillSheet(context, sorted[i]),
            child: JiaxianCard(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  SizedBox(
                    width: 26,
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        fontFeatures: JiaxianTheme.tabularFigures,
                        color: i < 3
                            ? JiaxianColors.primary
                            : JiaxianColors.inkMuted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              sorted[i].name,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: JiaxianColors.primarySoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '自主 ${(sorted[i].selfDistributionShare * 100).toStringAsFixed(0)}%',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: JiaxianColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'PV ${(sorted[i].pv / 1000).toStringAsFixed(1)}K · CTR ${(sorted[i].ctr * 100).toStringAsFixed(1)}% · ${sorted[i].activeCreators} 位活跃创作者',
                          style: const TextStyle(
                            fontSize: 12,
                            fontFeatures: JiaxianTheme.tabularFigures,
                            color: JiaxianColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        sorted[i].healthScore.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          fontFeatures: JiaxianTheme.tabularFigures,
                        ),
                      ),
                      const Icon(
                        CupertinoIcons.chevron_right,
                        size: 13,
                        color: JiaxianColors.inkMuted,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PodiumMiniCard extends StatelessWidget {
  const _PodiumMiniCard({
    required this.rank,
    required this.ch,
    required this.onTap,
  });

  final int rank;
  final OpsManagedChannel ch;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OpticalWaterRipple(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: JiaxianCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '#$rank ${ch.name}',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Text(
                  ch.healthScore.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    fontFeatures: JiaxianTheme.tabularFigures,
                    color: JiaxianColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '自主分发 ${(ch.selfDistributionShare * 100).toStringAsFixed(0)}% · PV ${(ch.pv / 1000).toStringAsFixed(1)}K',
              style: const TextStyle(
                fontSize: 11.5,
                color: JiaxianColors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
