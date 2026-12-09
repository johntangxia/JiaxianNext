import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/jiaxian_demo_data.dart';
import '../../data/jiaxian_models.dart';
import '../../data/jiaxian_store.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';

/// Module 5: 人群分析（读者同期群热力表 + 创作者分层 + 生命周期流转矩阵 + 用户 360）.
/// Uses Apple Blue opacity scale with frozen-first-column horizontal scroll so wide
/// heatmaps stay ultra legible on phones.
class OpsPeopleView extends StatefulWidget {
  const OpsPeopleView({super.key, this.store});

  final JiaxianStore? store;

  @override
  State<OpsPeopleView> createState() => _OpsPeopleViewState();
}

class _OpsPeopleViewState extends State<OpsPeopleView> {
  String _selectedCellTooltip = '点按任意热力格查看精确留存人数与占比';

  void _openUser360(OpsUser360 user) {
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
                // Apple Contact-style User 360 Header
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: JiaxianColors.primary,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Text(
                      user.name.characters.first,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    user.name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Center(
                  child: Text(
                    '${user.department} · ${user.roleLabel}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: JiaxianColors.inkSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: JiaxianColors.primarySoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${user.tier} · 总积分 ${user.totalPoints}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: JiaxianColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _MiniMetricCard(label: '90日阅读', value: '${user.reads90d}'),
                    const SizedBox(width: 8),
                    _MiniMetricCard(label: '90日发文', value: '${user.posts90d}'),
                    const SizedBox(width: 8),
                    _MiniMetricCard(
                      label: '90日评论',
                      value: '${user.comments90d}',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                JiaxianCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '近 12 周活跃轨迹',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 92,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (var i = 0; i < user.weeklyActivity.length; i++)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2.5,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Expanded(
                                        child: Align(
                                          alignment: Alignment.bottomCenter,
                                          child: FractionallySizedBox(
                                            heightFactor:
                                                (user.weeklyActivity[i] / 36)
                                                    .clamp(0.08, 1.0),
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: JiaxianColors.primary
                                                    .withValues(
                                                      alpha:
                                                          0.35 +
                                                          (i / 12) * 0.65,
                                                    ),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'W${i + 1}',
                                        style: const TextStyle(
                                          fontSize: 9.5,
                                          color: JiaxianColors.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final ch in user.favoriteChannels)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: JiaxianColors.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: JiaxianColors.hairline),
                        ),
                        child: Text(
                          '常逛频道 · $ch',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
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
    final cohorts = JiaxianDemoData.readerCohorts;
    const roles = JiaxianDemoData.transitionRoles;
    const matrix = JiaxianDemoData.transitionMatrix;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Reader & Creator Summary Strip
        const Row(
          children: [
            _MiniMetricCard(label: '1,000 成员大盘', value: '82.4% 活跃'),
            SizedBox(width: 8),
            _MiniMetricCard(label: '月均创作者', value: '318 人'),
            SizedBox(width: 8),
            _MiniMetricCard(label: '30日留存', value: '60.4%'),
          ],
        ),
        const SizedBox(height: 12),

        // Frozen-first-column Cohort Retention Heatmap (pure Apple Blue scale)
        JiaxianCard(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '读者同期群留存热力表（W0 ~ W6）',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                _selectedCellTooltip,
                style: const TextStyle(
                  fontSize: 12,
                  color: JiaxianColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Frozen first column
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(
                        height: 26,
                        width: 86,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '同期群',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: JiaxianColors.inkMuted,
                            ),
                          ),
                        ),
                      ),
                      for (final row in cohorts)
                        SizedBox(
                          height: 34,
                          width: 86,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              row.cohortLabel,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  // Horizontally scrollable retention cells
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              for (var w = 0; w < 7; w++)
                                SizedBox(
                                  width: 46,
                                  height: 26,
                                  child: Center(
                                    child: Text(
                                      'W$w',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: JiaxianColors.inkMuted,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          for (final row in cohorts)
                            Row(
                              children: [
                                for (var w = 0; w < row.retention.length; w++)
                                  GestureDetector(
                                    onTap: () {
                                      final pct = (row.retention[w] * 100)
                                          .toStringAsFixed(1);
                                      final count =
                                          (row.size * row.retention[w]).round();
                                      setState(() {
                                        _selectedCellTooltip =
                                            '${row.cohortLabel} · W$w 留存 $count / ${row.size} 人（$pct%）';
                                      });
                                    },
                                    child: Container(
                                      width: 42,
                                      height: 28,
                                      margin: const EdgeInsets.all(2),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: JiaxianColors.primary.withValues(
                                          alpha: (row.retention[w] * 0.85)
                                              .clamp(0.10, 0.90),
                                        ),
                                        borderRadius: BorderRadius.circular(7),
                                      ),
                                      child: Text(
                                        '${(row.retention[w] * 100).round()}%',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures:
                                              JiaxianTheme.tabularFigures,
                                          color: row.retention[w] >= 0.52
                                              ? Colors.white
                                              : JiaxianColors.ink,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 4x4 Lifecycle Transition Matrix
        JiaxianCard(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '用户角色季度流转矩阵（1,000 成员）',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: 68),
                        for (final r in roles)
                          SizedBox(
                            width: 64,
                            child: Center(
                              child: Text(
                                r,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: JiaxianColors.inkMuted,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (var i = 0; i < roles.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 68,
                              child: Text(
                                roles[i],
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            for (var j = 0; j < roles.length; j++)
                              Container(
                                width: 60,
                                height: 30,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: JiaxianColors.primary.withValues(
                                    alpha: (matrix[i][j] / 250).clamp(
                                      0.08,
                                      0.85,
                                    ),
                                  ),
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  '${matrix[i][j]}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: JiaxianTheme.tabularFigures,
                                    color: matrix[i][j] > 110
                                        ? Colors.white
                                        : JiaxianColors.ink,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // User 360 Profile Drilldown List
        const Row(
          children: [
            Text(
              '用户 360 档案抽样',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
            Spacer(),
            Text(
              '点按查看 12 周轨迹',
              style: TextStyle(fontSize: 11.5, color: JiaxianColors.inkMuted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final u in ((widget.store?.opsUsersTop ?? const []).isNotEmpty
            ? widget.store!.opsUsersTop.map((m) {
                final pts = (m['points'] as num?)?.toInt() ?? 0;
                final active = (pts * 0.42).round();
                final dept = (m['dept'] as String?) ?? '研发';
                final role = (m['role'] as String?) ?? '社区成员';
                return OpsUser360(
                  userId: (m['id'] as num?)?.toInt() ?? 0,
                  name: (m['name'] as String?) ?? '',
                  department: dept,
                  tier: pts >= 10000 ? '明星创作者' : '活跃成员',
                  roleLabel: '$dept · $role',
                  totalPoints: pts,
                  activePoints: active,
                  passivePoints: pts - active,
                  reads90d: 90 + (pts % 180),
                  posts90d: 4 + (pts % 16),
                  comments90d: 18 + (pts % 75),
                  weeklyActivity: const [
                    12, 16, 14, 19, 22, 18, 24, 21, 26, 23, 28, 31,
                  ],
                  favoriteChannels: [dept, '华为云', 'AI研发'],
                );
              }).toList()
            : JiaxianDemoData.sampleUsers360))
          OpticalWaterRipple(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _openUser360(u),
            child: JiaxianCard(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: JiaxianColors.primarySoft,
                    child: Text(
                      u.name.characters.first,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: JiaxianColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              u.name,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: JiaxianColors.surfaceGrouped,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                u.tier,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: JiaxianColors.inkSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${u.department} · 90日读 ${u.reads90d} / 发 ${u.posts90d} / 评 ${u.comments90d}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: JiaxianColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${u.totalPoints}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      fontFeatures: JiaxianTheme.tabularFigures,
                      color: JiaxianColors.primary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    CupertinoIcons.chevron_right,
                    size: 14,
                    color: JiaxianColors.inkMuted,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _MiniMetricCard extends StatelessWidget {
  const _MiniMetricCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: JiaxianCard(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: JiaxianColors.inkMuted,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14.5,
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
