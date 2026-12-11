import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/jiaxian_models.dart';
import '../../data/jiaxian_store.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import '../agent_terminal/agent_hub_service.dart';
import '../agent_terminal/agent_permission_models.dart';
import '../agent_terminal/agent_sprite_widget.dart';
import '../agent_terminal/agent_terminal_screen.dart';
import '../assistant/xiaojia_store.dart';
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
    this.xiaoJiaStore,
    required this.scrollController,
    required this.onScrollOffset,
    required this.onOpenOperations,
  });

  final JiaxianStore store;
  final XiaoJiaStore? xiaoJiaStore;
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

  void _showAccountSwitcherSheet() {
    final hub = AgentHubController.instance;
    final searchCtrl = TextEditingController();
    String roleFilter = 'all';
    DemoDirectoryPage? dirPage;
    bool loading = true;
    bool initialized = false;

    const fallbackFeatured = [
      DemoAccountItem(accountId: 'acc_admin_01', displayName: '林致远', title: '社区总负责人 · 社区管理员', roleBucket: 'admin', tierLabel: '管理员 (L0)', primaryChannel: 'xiaojia', primaryChannelName: '全站'),
      DemoAccountItem(accountId: 'acc_lead_semiconductor', displayName: '陈明轩', title: '半导体频道负责人', roleBucket: 'lead', tierLabel: '频道负责人 (L1)', primaryChannel: 'semiconductor', primaryChannelName: '半导体'),
      DemoAccountItem(accountId: 'acc_lead_compute', displayName: '周毅', title: '计算频道负责人', roleBucket: 'lead', tierLabel: '频道负责人 (L1)', primaryChannel: 'compute', primaryChannelName: '计算'),
      DemoAccountItem(accountId: 'acc_lead_ai-rd', displayName: '陆知行', title: 'AI研发频道负责人', roleBucket: 'lead', tierLabel: '频道负责人 (L1)', primaryChannel: 'ai-rd', primaryChannelName: 'AI研发'),
      DemoAccountItem(accountId: 'acc_expert_ai-rd_01', displayName: '何叙白', title: 'AI研发钻石认证专家', roleBucket: 'expert', tierLabel: '认证专家 (L2+)', primaryChannel: 'ai-rd', primaryChannelName: 'AI研发'),
      DemoAccountItem(accountId: 'acc_member_ai-rd_01', displayName: '苏晴', title: 'AI研发社区全栈开发者', roleBucket: 'member', tierLabel: '普通用户 (L2)', primaryChannel: 'ai-rd', primaryChannelName: 'AI研发'),
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> reload() async {
            setSheetState(() => loading = true);
            final res = await hub.fetchDemoDirectory(
              roleFilter: roleFilter,
              query: searchCtrl.text,
              page: 1,
              pageSize: 20,
            );
            if (!ctx.mounted) return;
            setSheetState(() {
              dirPage = res;
              loading = false;
            });
          }

          if (!initialized) {
            initialized = true;
            Future.microtask(reload);
          }

          final featured = dirPage?.featured.isNotEmpty == true ? dirPage!.featured : fallbackFeatured;
          final listItems = dirPage?.items ?? fallbackFeatured;
          final counts = dirPage?.counts ?? const {'all': 417, 'admin': 1, 'lead': 26, 'expert': 130, 'member': 260};

          Future<void> pick(String targetId) async {
            final ok = await hub.switchDemoAccount(targetId);
            if (ctx.mounted) {
              Navigator.of(ctx).pop();
            }
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  ok
                      ? '已切换至 ${hub.accountDisplayName}（${hub.manifest.roleTierLabel}）'
                      : '策略中枢离线，请确认 Mac 局域网连接后重试',
                ),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }

          return DraggableScrollableSheet(
            initialChildSize: 0.78,
            maxChildSize: 0.92,
            minChildSize: 0.5,
            builder: (_, sc) => Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: LiquidGlassSurface(
                radius: 26,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '切换账号与 Agent 权限（417 人目录）',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(CupertinoIcons.xmark_circle_fill, size: 22),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    Text(
                      '当前：${hub.accountDisplayName} · ${hub.manifest.roleTierLabel} · ${hub.manifest.capabilities.length} 项能力',
                      style: const TextStyle(fontSize: 12, color: JiaxianColors.inkSecondary),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final item in featured.take(6))
                          ActionChip(
                            label: Text('${item.displayName} · ${item.tierLabel.split(" ").first}'),
                            backgroundColor: item.accountId == hub.accountId
                                ? JiaxianColors.primarySoft
                                : Colors.white,
                            onPressed: () => pick(item.accountId),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final tab in [
                            ('all', '全部 ${counts['all'] ?? 417}'),
                            ('admin', '管理员 ${counts['admin'] ?? 1}'),
                            ('lead', '负责人 ${counts['lead'] ?? 26}'),
                            ('expert', '专家 ${counts['expert'] ?? 130}'),
                            ('member', '普通 ${counts['member'] ?? 260}'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(tab.$2),
                                selected: roleFilter == tab.$1,
                                onSelected: (_) {
                                  roleFilter = tab.$1;
                                  reload();
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    CupertinoSearchTextField(
                      controller: searchCtrl,
                      placeholder: '搜索 417 位账号姓名或频道…',
                      onSubmitted: (_) => reload(),
                      onChanged: (_) => reload(),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: loading
                          ? const Center(child: CupertinoActivityIndicator())
                          : ListView.builder(
                              controller: sc,
                              itemCount: listItems.length,
                              itemBuilder: (_, idx) {
                                final acc = listItems[idx];
                                final isCur = acc.accountId == hub.accountId;
                                return ListTile(
                                  dense: true,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                                  title: Text(
                                    '${acc.displayName}  (${acc.tierLabel})',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: isCur ? FontWeight.w800 : FontWeight.w600,
                                      color: isCur ? JiaxianColors.primary : JiaxianColors.ink,
                                    ),
                                  ),
                                  subtitle: Text('${acc.title} · ${acc.accountId}', style: const TextStyle(fontSize: 11.5)),
                                  trailing: isCur
                                      ? const Icon(CupertinoIcons.checkmark_alt_circle_fill, color: JiaxianColors.primary, size: 18)
                                      : const Icon(CupertinoIcons.chevron_right, size: 14),
                                  onTap: () => pick(acc.accountId),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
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
                                xiaoJiaStore: widget.xiaoJiaStore,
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
                      // Profile Identity Card + 融合「我的 1+1 频道搭档」联席栏
                      ValueListenableBuilder<ExpertTier>(
                        valueListenable: ExpertTierEngine.viewerDemoTier,
                        builder: (context, activeTier, _) {
                          return ListenableBuilder(
                            listenable: AgentHubController.instance,
                            builder: (context, _) {
                          final hub = AgentHubController.instance;
                          final spec = hub.mySpec;
                          final stat = hub.myStat;
                          final userName = hub.accountDisplayName;
                          final info = ExpertTierEngine.resolve(userName) ?? ExpertTierEngine.resolve('林致远')!;
                          final hasExpertBadge = ExpertTierEngine.resolve(userName) != null;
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
                                    CommunityAvatar(
                                      name: userName,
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
                                              Flexible(
                                                child: Text(
                                                  userName,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 19,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: -0.3,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              if (hasExpertBadge)
                                                ExpertTierBadge(
                                                  name: userName,
                                                  full: true,
                                                )
                                              else
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: accentClr.withValues(alpha: 0.12),
                                                    borderRadius: BorderRadius.circular(999),
                                                  ),
                                                  child: Text(
                                                    hub.manifest.roleTierLabel,
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w700,
                                                      color: accentClr,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  '${hub.accountRoleTitle} · ${hub.manifest.capabilities.length} 项权限',
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: accentClr,
                                                  ),
                                                ),
                                              ),
                                              GestureDetector(
                                                key: const Key('profile.switch_account'),
                                                onTap: _showAccountSwitcherSheet,
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white.withValues(alpha: 0.92),
                                                    borderRadius: BorderRadius.circular(999),
                                                    border: Border.all(color: accentClr.withValues(alpha: 0.3)),
                                                  ),
                                                  child: Text(
                                                    '切换账号 ▾',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w700,
                                                      color: accentClr,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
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
                                // Phase 2: 公私视角一键切换芯片置于 canViewSandbox 之外，确保切到个人分身后仍可一键切回岗位 Agent
                                if (hub.hasMultipleContexts &&
                                    hub.nextSwitchableContext != null) ...[
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '当前视角：${hub.manifest.agentName}（${hub.manifest.memoryScopeLabel}）',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: accentClr,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      GestureDetector(
                                        key: const Key('profile.context_switcher'),
                                        onTap: () async {
                                          final target = hub.nextSwitchableContext;
                                          if (target == null) return;
                                          final ok = await hub.switchContext(target.contextId);
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                ok
                                                    ? '已切换至 ${hub.manifest.agentName}（${hub.manifest.memoryScopeLabel}）'
                                                    : '策略中枢离线，请确认局域网连接',
                                              ),
                                              behavior: SnackBarBehavior.floating,
                                            ),
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(alpha: 0.94),
                                            borderRadius: BorderRadius.circular(999),
                                            border: Border.all(
                                              color: accentClr.withValues(alpha: 0.35),
                                            ),
                                          ),
                                          child: Text(
                                            '⇄ ${hub.contextSwitchShortLabel}',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: accentClr,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                if (hub.manifest.canViewSandbox) ...[
                                  const SizedBox(height: 12),
                                  // 触点 1：账号原生绑定的「我的 1+1 频道搭档」联席栏（受 PermissionManifest 门控）
                                  GestureDetector(
                                  onTap: () {
                                    Navigator.of(context).push(
                                      CupertinoPageRoute<void>(
                                        builder: (_) => const AgentTerminalScreen(),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.86),
                                      borderRadius: BorderRadius.circular(15),
                                      border: Border.all(
                                        color: hub.hasPendingCollab
                                            ? const Color(0xFFEA580C).withValues(alpha: 0.5)
                                            : spec.color.withValues(alpha: 0.28),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        AgentSpriteAvatar(
                                          assetPath: spec.spriteAsset,
                                          size: 46,
                                          animated: true,
                                          cycleMs: hub.hasPendingCollab ? 1500 : 3200,
                                        ),
                                        const SizedBox(width: 9),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      hub.manifest.tier == 'L0_GLOBAL'
                                                          ? '小稼总控 × 演练席位：${spec.name}'
                                                          : '${spec.name}频道 Agent · ${spec.mascotTitle}',
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 12.5,
                                                        fontWeight: FontWeight.w800,
                                                        color: Color(0xFF0F172A),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Container(
                                                    width: 7,
                                                    height: 7,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: hub.connected
                                                          ? const Color(0xFF22C55E)
                                                          : const Color(0xFF94A3B8),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                hub.hasPendingCollab
                                                    ? '📡 有待处理总控协同指令 · 点击立即响应'
                                                    : (stat != null
                                                        ? '1+1 守护中 · 近 4 天 ${stat.lateViews} 浏览'
                                                        : '1+1 在岗值守 · 随时响应总控协同'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: hub.hasPendingCollab
                                                      ? const Color(0xFFEA580C)
                                                      : const Color(0xFF64748B),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        GestureDetector(
                                          onTap: hub.togglePartnerMode,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: hub.myPartnerMode == 'human'
                                                  ? const Color(0xFFDCFCE7)
                                                  : const Color(0xFFE2E8F0),
                                              borderRadius: BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              hub.myPartnerMode == 'human' ? '🙋 在席' : '🤖 托管',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                                color: hub.myPartnerMode == 'human'
                                                    ? const Color(0xFF15803D)
                                                    : const Color(0xFF475569),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(CupertinoIcons.chevron_right, size: 15, color: spec.color),
                                      ],
                                    ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 12),

                      // B-side Operations & Governance tools + Ops Portal (strictly gated by PermissionManifest)
                      ListenableBuilder(
                        listenable: AgentHubController.instance,
                        builder: (context, _) {
                          final hub = AgentHubController.instance;
                          if (!hub.manifest.canViewAnyOps) {
                            return const SizedBox.shrink();
                          }
                          return Column(
                            children: [
                              const OperationsHubStrip(),
                              const SizedBox(height: 10),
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
                                              hub.manifest.canViewGlobalMetrics
                                                  ? '管理者看板 · 访问流向 · 频道竞赛 · 人群360 · ${widget.store.openAlertCount} 条待处理告警'
                                                  : '${hub.mySpec.name}频道数据驾驶舱 · 频道趋势与热帖监控',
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
                            ],
                          );
                        },
                      ),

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
