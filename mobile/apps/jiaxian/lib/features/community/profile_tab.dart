import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/jiaxian_models.dart';
import '../../data/jiaxian_store.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import '../agent_terminal/agent_terminal_screen.dart';
import 'community_avatar.dart';
import 'expert_tier.dart';
import 'five_year_hub_screens.dart';
import 'post_detail_screen.dart';

/// Tab 5: 我的 — Personal profile, saved/following/published lists,
/// prominent Apple Blue「运营分析平台 ↗」portal card, live Liquid Glass clarity
/// slider, and Demo / Live dual-backend switcher (supporting physical LAN IP).
class ProfileTab extends StatefulWidget {
  const ProfileTab({
    super.key,
    required this.store,
    required this.scrollController,
    required this.onScrollOffset,
    required this.onOpenOperations,
  });

  final JiaxianStore store;
  final ScrollController scrollController;
  final ValueChanged<double> onScrollOffset;
  final ValueChanged<String?> onOpenOperations;

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  late final TextEditingController _hostController;

  @override
  void initState() {
    super.initState();
    _hostController = TextEditingController(text: widget.store.liveHost);
    widget.scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_onScroll);
    _hostController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (widget.scrollController.hasClients) {
      widget.onScrollOffset(widget.scrollController.offset);
    }
  }

  void _showCollectionSheet(String title, List<CommunityPost> posts) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        maxChildSize: 0.88,
        minChildSize: 0.4,
        builder: (_, sc) => Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          child: LiquidGlassSurface(
            radius: 26,
            padding: const EdgeInsets.all(16),
            child: ListView(
              controller: sc,
              children: [
                Text(
                  '$title (${posts.length})',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                if (posts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text(
                        '暂无记录',
                        style: TextStyle(color: JiaxianColors.inkMuted),
                      ),
                    ),
                  )
                else
                  for (final p in posts)
                    JiaxianCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      child: InkWell(
                        onTap: () {
                          Navigator.of(ctx).pop();
                          Navigator.of(context).push(
                            CupertinoPageRoute<void>(
                              builder: (_) => PostDetailScreen(
                                post: p,
                                store: widget.store,
                              ),
                            ),
                          );
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.title,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${p.author} · ${p.channelLabel} · ${p.publishedAt}',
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
            ),
          ),
        ),
      ),
    );
  }

  void _showFollowingSheet() {
    final authors = widget.store.followedAuthors;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          12,
          0,
          12,
          MediaQuery.paddingOf(ctx).bottom + 12,
        ),
        child: LiquidGlassSurface(
          radius: 26,
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '我的关注 (${authors.length})',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              for (final a in authors)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: JiaxianColors.primarySoft,
                        child: Text(
                          a.author.characters.first,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: JiaxianColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a.author,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              a.role,
                              style: const TextStyle(
                                fontSize: 12,
                                color: JiaxianColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          widget.store.toggleFollow(a.accountId);
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('取消关注'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final topPadding = MediaQuery.paddingOf(context).top;
    final horizontalPadding = JiaxianLayout.pagePadding(width);

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) => CustomScrollView(
        key: const Key('screen.profile'),
        controller: widget.scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: horizontalPadding.copyWith(
              top: topPadding + 10,
              bottom: 130,
            ),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: JiaxianLayout.contentMaxWidth(width),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 三端真机多智能体协同终端入口卡片
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            CupertinoPageRoute<void>(
                              builder: (_) => const AgentTerminalScreen(),
                            ),
                          );
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0A6CFF), Color(0xFF4F46E5)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF2563EB).withValues(alpha: 0.28),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Row(
                            children: [
                              Text('📱', style: TextStyle(fontSize: 24)),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '多智能体协同终端 · 三端真机联机',
                                      style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      '扫码直连 Mac 小稼 · 神经语音 + 系统通知中心操作',
                                      style: TextStyle(color: Color(0xFFE0E7FF), fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(CupertinoIcons.chevron_right, color: Colors.white, size: 18),
                            ],
                          ),
                        ),
                      ),
                      // Profile Identity Card (Apple Card-grade Expert Tier Card)
                      ValueListenableBuilder<ExpertTier>(
                        valueListenable: ExpertTierEngine.viewerDemoTier,
                        builder: (context, activeTier, _) {
                          final info = ExpertTierEngine.resolve('林致远')!;
                          final (cardBg, borderClr, accentClr) = switch (activeTier) {
                            ExpertTier.diamond => (
                                const [Color(0xFFF6FAFF), Color(0xFFEAF3FF)],
                                const Color(0xFF38BDF8).withValues(alpha: 0.42),
                                const Color(0xFF0B4AA2),
                              ),
                            ExpertTier.gold => (
                                const [Color(0xFFFFFDF7), Color(0xFFFAF0D4)],
                                const Color(0xFFC89B3C).withValues(alpha: 0.42),
                                const Color(0xFF8A5E14),
                              ),
                            ExpertTier.silver => (
                                const [Color(0xFFFAFCFF), Color(0xFFEEF2F7)],
                                const Color(0xFF94A3B8).withValues(alpha: 0.42),
                                const Color(0xFF334155),
                              ),
                          };
                          return Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: cardBg,
                              ),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: borderClr, width: 1),
                              boxShadow: [
                                BoxShadow(
                                  color: accentClr.withValues(alpha: 0.10),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const CommunityAvatar(
                                      name: '林致远',
                                      size: 62,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              const Text(
                                                '林致远',
                                                style: TextStyle(
                                                  fontSize: 19,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: -0.3,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              const ExpertTierBadge(
                                                name: '林致远',
                                                full: true,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '首席系统架构师 · ${info.points} 积分 (${info.percentile})',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: accentClr,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 12,
                                            children: [
                                              _ProfileMetric(
                                                label: '收藏',
                                                value:
                                                    '${widget.store.savedPosts.length}',
                                              ),
                                              _ProfileMetric(
                                                label: '关注',
                                                value:
                                                    '${widget.store.followedAuthors.length}',
                                              ),
                                              _ProfileMetric(
                                                label: '发布',
                                                value:
                                                    '${widget.store.myPublishedPosts.length}',
                                              ),
                                              _ProfileMetric(
                                                label: '草稿',
                                                value:
                                                    '${widget.store.drafts.length}',
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: info.progress,
                                    minHeight: 5,
                                    backgroundColor:
                                        Colors.black.withValues(alpha: 0.06),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      accentClr,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    const Text(
                                      '等级演示',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: JiaxianColors.inkMuted,
                                      ),
                                    ),
                                    const Spacer(),
                                    for (final entry in const [
                                      (ExpertTier.diamond, '钻石'),
                                      (ExpertTier.gold, '黄金'),
                                      (ExpertTier.silver, '白银'),
                                    ])
                                      Padding(
                                        padding: const EdgeInsets.only(left: 6),
                                        child: GestureDetector(
                                          onTap: () => ExpertTierEngine
                                              .viewerDemoTier
                                              .value = entry.$1,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: activeTier == entry.$1
                                                  ? Colors.white
                                                  : Colors.black
                                                      .withValues(alpha: 0.05),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              entry.$2,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: activeTier == entry.$1
                                                    ? accentClr
                                                    : JiaxianColors.inkSecondary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 12),

                      // B-side Operations & Governance tools (scoped to Operations portal)
                      const OperationsHubStrip(),
                      const SizedBox(height: 10),

                      // Prominent Apple Blue Operations Analytics Portal Card (matching Web UX!)
                      OpticalWaterRipple(
                        borderRadius: BorderRadius.circular(22),
                        rippleTint: Colors.white,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          widget.onOpenOperations(null);
                        },
                        child: Container(
                          key: const Key('profile.open_operations'),
                          padding: const EdgeInsets.all(18),
                          decoration: ShapeDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF007AFF), Color(0xFF0A62D0)],
                            ),
                            shape: JiaxianTheme.squircle(22),
                            shadows: [
                              BoxShadow(
                                color: JiaxianColors.primary.withValues(
                                  alpha: 0.28,
                                ),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: const Icon(
                                  CupertinoIcons.chart_bar_square_fill,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Row(
                                      children: [
                                        Text(
                                          '运营分析平台 ↗',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.2,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '管理者看板 · 访问流向 · 频道竞赛 · 人群360 · ${widget.store.openAlertCount} 条待处理告警',
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.88,
                                        ),
                                        fontSize: 12,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                CupertinoIcons.chevron_right,
                                color: Colors.white,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Personal Collections (Apple Settings grouped style)
                      JiaxianCard(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            _SettingsRow(
                              icon: CupertinoIcons.bookmark_fill,
                              iconColor: JiaxianColors.primary,
                              title: '我的收藏',
                              trailingText:
                                  '${widget.store.savedPosts.length} 篇',
                              onTap: () => _showCollectionSheet(
                                '我的收藏',
                                widget.store.savedPosts,
                              ),
                            ),
                            const Divider(indent: 52),
                            _SettingsRow(
                              icon: CupertinoIcons.person_2_fill,
                              iconColor: JiaxianColors.positive,
                              title: '我的关注',
                              trailingText:
                                  '${widget.store.followedAuthors.length} 位作者',
                              onTap: _showFollowingSheet,
                            ),
                            const Divider(indent: 52),
                            _SettingsRow(
                              icon: CupertinoIcons.doc_text_fill,
                              iconColor: JiaxianColors.purple,
                              title: '我的发布与草稿',
                              trailingText:
                                  '${widget.store.myPublishedPosts.length} 发布 · ${widget.store.drafts.length} 草稿',
                              onTap: () => _showCollectionSheet(
                                '我的发布',
                                widget.store.myPublishedPosts,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Liquid Glass Appearance Controls (120Hz zero-IO ValueListenable)
                      JiaxianCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ValueListenableBuilder<double>(
                              valueListenable: widget.store.clarityNotifier,
                              builder: (_, clarity, _) => Column(
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        CupertinoIcons.drop_fill,
                                        size: 17,
                                        color: JiaxianColors.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'iOS 27 液态玻璃通透度',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        '${(clarity * 100).round()}%',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures:
                                              JiaxianTheme.tabularFigures,
                                          color: JiaxianColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Slider.adaptive(
                                    value: clarity,
                                    activeColor: JiaxianColors.primary,
                                    onChanged: widget.store.previewGlassClarity,
                                    onChangeEnd: (v) {
                                      HapticFeedback.lightImpact();
                                      widget.store.setGlassClarity(v);
                                    },
                                  ),
                                ],
                              ),
                            ),
                            ValueListenableBuilder<bool>(
                              valueListenable:
                                  widget.store.reducedMotionNotifier,
                              builder: (_, reduced, _) => Row(
                                children: [
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '减弱流体与水波动效',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          '兼容省电与系统无障碍减弱动态效果设置',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: JiaxianColors.inkMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch.adaptive(
                                    value: reduced,
                                    activeTrackColor: JiaxianColors.primary,
                                    onChanged: (v) =>
                                        widget.store.setReducedMotion(v),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Dual Data Source Settings (Demo offline vs Live 8081/8082 backend)
                      JiaxianCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  CupertinoIcons.antenna_radiowaves_left_right,
                                  size: 17,
                                  color: JiaxianColors.primary,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  '数据源与后端联调',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              widget.store.liveStatusMessage,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: JiaxianColors.inkSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SegmentedButton<DataSourceMode>(
                              segments: const [
                                ButtonSegment(
                                  value: DataSourceMode.demo,
                                  label: Text('离线全模拟 Demo'),
                                ),
                                ButtonSegment(
                                  value: DataSourceMode.live,
                                  label: Text('真实后端 8081/8082'),
                                ),
                              ],
                              selected: {widget.store.dataMode},
                              onSelectionChanged: (set) {
                                widget.store.setDataMode(
                                  set.first,
                                  customHost: _hostController.text,
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _hostController,
                                    style: const TextStyle(fontSize: 13),
                                    decoration: InputDecoration(
                                      labelText: '后端主机 IP（真机填 Mac 局域网 IP）',
                                      isDense: true,
                                      filled: true,
                                      fillColor: JiaxianColors.surfaceGrouped,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide.none,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: JiaxianColors.primary,
                                    shape: const StadiumBorder(),
                                  ),
                                  onPressed: widget.store.syncingLive
                                      ? null
                                      : () => widget.store.setDataMode(
                                          DataSourceMode.live,
                                          customHost: _hostController.text,
                                        ),
                                  child: Text(
                                    widget.store.syncingLive ? '探测中' : '测试连接',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMetric extends StatelessWidget {
  const _ProfileMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            fontFeatures: JiaxianTheme.tabularFigures,
            color: JiaxianColors.ink,
          ),
        ),
        const SizedBox(width: 3),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: JiaxianColors.inkMuted),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.trailingText,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String trailingText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OpticalWaterRipple(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 16, color: iconColor),
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            Text(
              trailingText,
              style: const TextStyle(
                fontSize: 13,
                fontFeatures: JiaxianTheme.tabularFigures,
                color: JiaxianColors.inkMuted,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              CupertinoIcons.chevron_right,
              size: 15,
              color: JiaxianColors.inkMuted,
            ),
          ],
        ),
      ),
    );
  }
}
