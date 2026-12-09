import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/jiaxian_demo_data.dart';
import '../../data/jiaxian_models.dart';
import '../../data/jiaxian_store.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import 'visit_flow_confluence_map.dart';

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
  String? _selectedPathKey;
  bool _showAllSteps = true;
  bool _playing = true;

  ({
    int totalVisits,
    int maxSteps,
    List<ConfluencePathInput> confluencePaths,
    List<({String key, String entry, String pathText, int steps, int count, double share, Color color})> cards,
  }) _resolveFlowData() {
    final snap = widget.store.opsVisitFlowSnapshot;
    final rawVisits = snap?['visits'];
    final rawList = <({List<String> path, int count})>[];

    if (snap != null && rawVisits is List && rawVisits.isNotEmpty) {
      for (final item in rawVisits.whereType<Map<String, dynamic>>()) {
        final rawPath = (item['path'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .toList();
        final cnt = (item['count'] as num?)?.toInt() ?? 0;
        if (rawPath.isNotEmpty && cnt > 0) {
          rawList.add((path: rawPath, count: cnt));
        }
      }
    } else {
      // Headless unit test fallback
      for (final e in JiaxianDemoData.visitFlowEdges) {
        rawList.add((path: [e.entryLabel, e.targetLabel, 'end'], count: e.visits));
      }
    }

    // Group paths with optional 3-step truncation matching PC `rankFlowPaths`
    final grouped = <String, ({List<String> path, int count})>{};
    var total = 0;
    for (final v in rawList) {
      final sliced = _showAllSteps ? v.path : v.path.take(4).toList();
      final key = sliced.join('|');
      final existing = grouped[key];
      grouped[key] = (path: sliced, count: (existing?.count ?? 0) + v.count);
      total += v.count;
    }

    final sorted = grouped.entries.toList()
      ..sort((a, b) => b.value.count.compareTo(a.value.count));

    final confluencePaths = <ConfluencePathInput>[];
    final cards = <({
      String key,
      String entry,
      String pathText,
      int steps,
      int count,
      double share,
      Color color,
    })>[];
    var maxSteps = 0;

    for (var i = 0; i < sorted.length; i++) {
      final entry = sorted[i];
      final p = entry.value.path;
      final cnt = entry.value.count;
      final stepsCount = (p.length - 1).clamp(0, 99);
      if (stepsCount > maxSteps) maxSteps = stepsCount;
      confluencePaths.add(
        ConfluencePathInput(
          key: entry.key,
          path: p,
          count: cnt,
          rank: i + 1,
        ),
      );
      final entryLabel = confluenceLabel(p.first);
      cards.add((
        key: entry.key,
        entry: entryLabel,
        pathText: p.map(confluenceLabel).join(' → '),
        steps: stepsCount,
        count: cnt,
        share: total > 0 ? cnt / total : 0.0,
        color: confluencePipeColor(p.first),
      ));
    }

    return (
      totalVisits: (snap?['total'] as num?)?.toInt() ?? total,
      maxSteps: maxSteps,
      confluencePaths: confluencePaths,
      cards: cards,
    );
  }

  Future<void> _openLandscapePanorama(
    List<ConfluencePathInput> paths,
  ) async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    if (!mounted) return;
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setModalState) => Scaffold(
              backgroundColor: JiaxianColors.canvas,
              appBar: AppBar(
                title: const Text('访问流向全量汇流地图（可横向滑动与双指缩放）'),
                leading: IconButton(
                  icon: const Icon(CupertinoIcons.xmark),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      setState(() => _playing = !_playing);
                      setModalState(() {});
                    },
                    child: Text(_playing ? '暂停水流' : '播放水流'),
                  ),
                ],
              ),
              body: SafeArea(
                child: InteractiveViewer(
                  minScale: 0.75,
                  maxScale: 2.6,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(14),
                    child: JiaxianCard(
                      padding: const EdgeInsets.all(14),
                      child: VisitFlowConfluenceMap(
                        paths: paths,
                        selectedKey: _selectedPathKey,
                        selectedEntryLabel: _selectedEntry,
                        playing: _playing,
                        minHeight: 380,
                        onSelectPath: (k) {
                          setState(() {
                            _selectedPathKey = _selectedPathKey == k ? null : k;
                          });
                          setModalState(() {});
                        },
                      ),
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
    final entries = <String>{for (final c in flow.cards) c.entry}.toList();
    final totalVisits = flow.totalVisits;
    final filteredCards = _selectedEntry == null
        ? flow.cards
        : flow.cards.where((c) => c.entry == _selectedEntry).toList();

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
              value: '${flow.cards.length} 条 · ${flow.maxSteps} 步',
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Inline interactive PC-parity Confluence Map + Controls + Landscape Panorama trigger
        JiaxianCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '入口 → 频道流体管道图',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _showAllSteps = !_showAllSteps),
                    child: Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: JiaxianColors.surfaceGrouped,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _showAllSteps ? '仅看前 3 步' : '展开全部步骤',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: JiaxianColors.ink,
                        ),
                      ),
                    ),
                  ),
                  OpticalWaterRipple(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => _openLandscapePanorama(flow.confluencePaths),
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
              VisitFlowConfluenceMap(
                paths: flow.confluencePaths,
                selectedKey: _selectedPathKey,
                selectedEntryLabel: _selectedEntry,
                playing: _playing,
                minHeight: 330,
                onSelectPath: (k) => setState(() {
                  _selectedPathKey = _selectedPathKey == k ? null : k;
                }),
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
                onTap: () => setState(() {
                  _selectedEntry = null;
                  _selectedPathKey = null;
                }),
              ),
              for (final entry in entries)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: _EntryChip(
                    label: entry,
                    selected: _selectedEntry == entry,
                    onTap: () => setState(() {
                      _selectedEntry = entry;
                      _selectedPathKey = null;
                    }),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Full-Step Path Cards (interactive highlight sync with map)
        for (final path in filteredCards)
          GestureDetector(
            onTap: () => setState(() {
              _selectedPathKey =
                  _selectedPathKey == path.key ? null : path.key;
            }),
            child: JiaxianCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(top: 5, right: 8),
                        decoration: BoxDecoration(
                          color: path.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          path.pathText,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: _selectedPathKey == path.key
                                ? FontWeight.w800
                                : FontWeight.w700,
                            height: 1.35,
                            color: _selectedPathKey == path.key
                                ? path.color
                                : JiaxianColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${path.count} 次',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          fontFeatures: JiaxianTheme.tabularFigures,
                          color: path.color,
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
                      color: path.color,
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
