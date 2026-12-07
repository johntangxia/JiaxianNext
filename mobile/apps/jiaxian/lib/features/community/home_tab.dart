import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/jiaxian_demo_data.dart';
import '../../data/jiaxian_models.dart';
import '../../data/jiaxian_store.dart';
import '../../design/fluid_droplet_bar.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import '../assistant/xiaojia_avatar.dart';
import '../assistant/xiaojia_pet_room.dart';
import '../assistant/xiaojia_store.dart';
import 'ai_learning_channel_body.dart';
import 'community_avatar.dart';
import 'post_card.dart';
import 'post_detail_screen.dart';

/// Tab 1: 首页 — 28-channel FluidDropletBar + All-Channels glass sheet + Search pill
/// + Quick Clarity popover + XiaoJia entry + 4-layout feed + 稼先热榜 3-board view + 直播 preview.
class HomeTab extends StatefulWidget {
  const HomeTab({
    super.key,
    required this.store,
    required this.scrollController,
    required this.onScrollOffset,
    this.xiaoJiaStore,
    this.onOpenXiaoJia,
  });

  final JiaxianStore store;
  final XiaoJiaStore? xiaoJiaStore;
  final ScrollController scrollController;
  final ValueChanged<double> onScrollOffset;
  final void Function({String initialTab, String? initialPrompt})?
  onOpenXiaoJia;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  String _selectedChannel = 'recommended';
  int _channelDirection = 1;
  TrendingBoardKind _boardKind = TrendingBoardKind.all;
  bool _collisionBoard = false;
  bool _searching = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(_handleScroll);
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_handleScroll);
    _searchController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (widget.scrollController.hasClients) {
      widget.onScrollOffset(widget.scrollController.offset);
    }
  }

  void _selectChannel(String nextKey) {
    if (nextKey == _selectedChannel) return;
    final oldIdx = widget.store.channels.indexWhere(
      (c) => c.key == _selectedChannel,
    );
    final newIdx = widget.store.channels.indexWhere((c) => c.key == nextKey);
    setState(() {
      _channelDirection = newIdx >= oldIdx ? 1 : -1;
      _selectedChannel = nextKey;
    });
    if (widget.scrollController.hasClients &&
        widget.scrollController.offset > 60) {
      widget.scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _openPost(CommunityPost post) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => PostDetailScreen(
          post: post,
          store: widget.store,
          xiaoJiaStore: widget.xiaoJiaStore,
        ),
      ),
    );
  }

  void _openAllChannelsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final composite = widget.store.channels
            .where((c) => !c.isDomain)
            .toList();
        final domain = widget.store.channels.where((c) => c.isDomain).toList();
        return DraggableScrollableSheet(
          initialChildSize: 0.68,
          maxChildSize: 0.88,
          minChildSize: 0.45,
          builder: (_, sc) => Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: LiquidGlassSurface(
              radius: 28,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: ListView(
                controller: sc,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: JiaxianColors.hairlineStrong,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Row(
                    children: [
                      Text(
                        '全部 28 个频道',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: JiaxianColors.ink,
                        ),
                      ),
                      Spacer(),
                      Text(
                        '点按直达',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: JiaxianColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    '综合频道 (5)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: JiaxianColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildChannelChipWrap(composite, ctx),
                  const SizedBox(height: 18),
                  const Text(
                    '领域频道 (23)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: JiaxianColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildChannelChipWrap(domain, ctx),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChannelChipWrap(
    List<CommunityChannel> list,
    BuildContext sheetContext,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final ch in list)
          OpticalWaterRipple(
            borderRadius: BorderRadius.circular(999),
            onTap: () {
              _selectChannel(ch.key);
              Navigator.of(sheetContext).pop();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: ch.key == _selectedChannel
                    ? JiaxianColors.primary
                    : JiaxianColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: ch.key == _selectedChannel
                      ? JiaxianColors.primary
                      : JiaxianColors.hairline,
                ),
              ),
              child: Text(
                ch.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: ch.key == _selectedChannel
                      ? Colors.white
                      : JiaxianColors.ink,
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final topPadding = MediaQuery.paddingOf(context).top;
    final horizontalPadding = JiaxianLayout.pagePadding(width);
    final cols = JiaxianLayout.gridColumns(width);
    final reduce = LiquidGlassScope.shouldReduceMotion(context);

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final posts = widget.store.postsForChannel(
          _selectedChannel,
          query: _searchController.text,
        );

        return Stack(
          children: [
            CustomScrollView(
              key: const Key('screen.home'),
              controller: widget.scrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(child: SizedBox(height: topPadding + 114)),
                if (_selectedChannel == 'ai-learning' ||
                    _selectedChannel == 'trending' ||
                    _selectedChannel == 'live' ||
                    posts.isEmpty ||
                    cols > 1)
                  SliverPadding(
                    padding: horizontalPadding.copyWith(top: 4, bottom: 120),
                    sliver: SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: JiaxianLayout.contentMaxWidth(width),
                          ),
                          child: AnimatedSwitcher(
                            duration: reduce
                                ? Duration.zero
                                : const Duration(milliseconds: 210),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, anim) {
                              final slide = Tween<Offset>(
                                begin: Offset(0.03 * _channelDirection, 0),
                                end: Offset.zero,
                              ).animate(anim);
                              return FadeTransition(
                                opacity: anim,
                                child: SlideTransition(
                                  position: slide,
                                  child: child,
                                ),
                              );
                            },
                            child: KeyedSubtree(
                              key: ValueKey('ch.$_selectedChannel'),
                              child: _selectedChannel == 'ai-learning'
                                  ? const AiLearningChannelBody()
                                  : _selectedChannel == 'trending'
                                  ? _buildTrendingSection()
                                  : _selectedChannel == 'live'
                                  ? _buildLiveChannelSection()
                                  : posts.isEmpty
                                  ? const JiaxianCard(
                                      child: Center(
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(
                                            vertical: 28,
                                          ),
                                          child: Text(
                                            '当前筛选暂无匹配内容，试试切换频道或清空搜索关键词。',
                                            style: TextStyle(
                                              color: JiaxianColors.inkMuted,
                                            ),
                                          ),
                                        ),
                                      ),
                                    )
                                  : _buildAdaptiveFeedGrid(posts, cols),
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: horizontalPadding.copyWith(top: 4, bottom: 120),
                    sliver: SliverList.builder(
                      itemCount: posts.length,
                      itemBuilder: (context, index) {
                        final post = posts[index];
                        final guideSummary =
                            '${post.channelLabel}热帖（${post.likes}赞）：${post.summary.isNotEmpty ? post.summary : post.title}';
                        final guidePriority =
                            20 +
                            (post.likes ~/ 15) +
                            (post.featuredOrder > 0 ? 18 : 0) +
                            (index < 3 ? (6 - index * 2) : 0);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 11),
                          child: XiaoJiaPerchable(
                            id: 'feed.$_selectedChannel.${post.id}',
                            label: post.title,
                            summary: guideSummary,
                            priority: guidePriority,
                            child: CommunityPostCard(
                              key: ValueKey(
                                'feed.$_selectedChannel.${post.id}',
                              ),
                              post: post,
                              store: widget.store,
                              onTap: () => _openPost(post),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
            // Floating two-tier Apple iOS 27 Liquid Glass Header
            Positioned(
              top: topPadding + 6,
              left: horizontalPadding.left,
              right: horizontalPadding.right,
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: JiaxianLayout.contentMaxWidth(width),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildTopBar(),
                      const SizedBox(height: 8),
                      FluidDropletBar(
                        items: [
                          for (final ch in widget.store.channels)
                            FluidDropletItem(id: ch.key, label: ch.label),
                        ],
                        selectedId: _selectedChannel,
                        onSelected: _selectChannel,
                        trailing: OpticalWaterRipple(
                          borderRadius: BorderRadius.circular(999),
                          scrollSafe: false,
                          onTap: _openAllChannelsSheet,
                          child: Container(
                            key: const Key('home.all_channels'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: JiaxianColors.surfaceGrouped,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CupertinoIcons.square_grid_2x2,
                                  size: 13.5,
                                  color: JiaxianColors.inkSecondary,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  '全部',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: JiaxianColors.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar() {
    return LiquidGlassSurface(
      pill: true,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: JiaxianColors.primary,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Text(
              '稼',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (!_searching) ...[
            const Text(
              '稼先社区',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: JiaxianColors.ink,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OpticalWaterRipple(
                borderRadius: BorderRadius.circular(999),
                onTap: () => setState(() => _searching = true),
                child: Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: JiaxianColors.surfaceGrouped.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        CupertinoIcons.search,
                        size: 14,
                        color: JiaxianColors.inkMuted,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '搜万卡训练、Agent、三折叠…',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: JiaxianColors.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ] else
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 32,
                      child: TextField(
                        controller: _searchController,
                        autofocus: true,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(fontSize: 13.5),
                        decoration: InputDecoration(
                          hintText: '输入关键词实时过滤…',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          filled: true,
                          fillColor: JiaxianColors.surfaceGrouped,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () {
                      _searchController.clear();
                      setState(() => _searching = false);
                    },
                    child: const Text(
                      '取消',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: JiaxianColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (widget.xiaoJiaStore != null) ...[
            const SizedBox(width: 4),
            XiaoJiaAvatar(
              key: const Key('home.open_xiaojia'),
              store: widget.xiaoJiaStore!,
              size: 30,
              showOnlineDot: true,
              interactive: true,
              onTap: () => widget.onOpenXiaoJia?.call(initialTab: 'chat'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAdaptiveFeedGrid(List<CommunityPost> posts, int cols) {
    if (cols == 1) {
      return Column(
        children: [
          for (final post in posts) ...[
            CommunityPostCard(
              post: post,
              store: widget.store,
              onTap: () => _openPost(post),
            ),
            const SizedBox(height: 11),
          ],
        ],
      );
    }

    // Mate XT dual/tri-fold unfolded adaptive masonry-style grid!
    final rows = <Widget>[];
    for (var i = 0; i < posts.length; i += cols) {
      final slice = posts.skip(i).take(cols).toList();
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var j = 0; j < cols; j++) ...[
                if (j > 0) const SizedBox(width: 12),
                Expanded(
                  child: j < slice.length
                      ? CommunityPostCard(
                          post: slice[j],
                          store: widget.store,
                          onTap: () => _openPost(slice[j]),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _buildTrendingSection() {
    final boards = JiaxianDemoData.buildTrendingBoards();
    final entries = boards[_boardKind] ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FluidDropletBar(
          scrollable: true,
          height: 40,
          selectedId: _collisionBoard ? 'collision' : _boardKind.name,
          items: const [
            FluidDropletItem(id: 'all', label: '全站热榜'),
            FluidDropletItem(id: 'discussion', label: '技术讨论'),
            FluidDropletItem(id: 'video', label: '视频热榜'),
            FluidDropletItem(id: 'collision', label: '跨界碰撞榜'),
          ],
          onSelected: (id) => setState(() {
            if (id == 'collision') {
              _collisionBoard = true;
            } else {
              _collisionBoard = false;
              _boardKind = TrendingBoardKind.values.firstWhere(
                (e) => e.name == id,
              );
            }
          }),
        ),
        const SizedBox(height: 12),
        if (_collisionBoard)
          const JiaxianCard(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                ListTile(
                  leading: CircleAvatar(child: Text('1')),
                  title: Text('AI DC 跨五层联合复盘：昇腾 × 200kW 液冷'),
                  subtitle: Text('能源 × 计算 × 光 × 制造 · 98.4 烈度 · 428 人参与'),
                ),
                Divider(indent: 48, endIndent: 16),
                ListTile(
                  leading: CircleAvatar(child: Text('2')),
                  title: Text('DWDM 800G 全光互联跨机柜实测'),
                  subtitle: Text('光 × 数通 × AI 研发 · 94.2 烈度 · 338 人参与'),
                ),
                Divider(indent: 48, endIndent: 16),
                ListTile(
                  leading: CircleAvatar(child: Text('3')),
                  title: Text('0.35mm 真空钎焊微流道量产良率边界'),
                  subtitle: Text('制造 × 能源 × 供应链 · 91.7 烈度 · 296 人参与'),
                ),
              ],
            ),
          )
        else
        JiaxianCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                if (i > 0) const Divider(indent: 48, endIndent: 16),
                OpticalWaterRipple(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    final post = widget.store.postById(entries[i].postId);
                    if (post != null) _openPost(post);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 26,
                          child: Text(
                            '${entries[i].rank}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              fontFeatures: JiaxianTheme.tabularFigures,
                              color: entries[i].rank <= 3
                                  ? JiaxianColors.primary
                                  : JiaxianColors.inkMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entries[i].title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  height: 1.38,
                                  fontWeight: FontWeight.w600,
                                  color: JiaxianColors.ink,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  Text(
                                    '${entries[i].channelLabel} · ${entries[i].participants} 人参与',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontFeatures: JiaxianTheme.tabularFigures,
                                      color: JiaxianColors.inkMuted,
                                    ),
                                  ),
                                  if (entries[i].heatTag.isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: entries[i].heatTag == '爆'
                                            ? JiaxianColors.negative.withValues(
                                                alpha: 0.12,
                                              )
                                            : JiaxianColors.primarySoft,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        entries[i].heatTag,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: entries[i].heatTag == '爆'
                                              ? JiaxianColors.negative
                                              : JiaxianColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLiveChannelSection() {
    return Column(
      children: [
        for (final live in widget.store.liveSessions) ...[
          _LiveSessionCard(
            session: live,
            reserved: widget.store.isLiveReserved(live.id),
            onToggleReserve: () => widget.store.toggleReserveLive(live.id),
            onOpenReplay: () {
              final target = live.replayPostId != null
                  ? widget.store.postById(live.replayPostId!)
                  : null;
              if (target != null) _openPost(target);
            },
          ),
          const SizedBox(height: 11),
        ],
      ],
    );
  }
}

class _LiveSessionCard extends StatelessWidget {
  const _LiveSessionCard({
    required this.session,
    required this.reserved,
    required this.onToggleReserve,
    required this.onOpenReplay,
  });

  final CommunityLiveSession session;
  final bool reserved;
  final VoidCallback onToggleReserve;
  final VoidCallback onOpenReplay;

  @override
  Widget build(BuildContext context) {
    final badgeColor = switch (session.state) {
      LiveState.inProgress => JiaxianColors.negative,
      LiveState.upcoming => JiaxianColors.primary,
      LiveState.replay => JiaxianColors.inkSecondary,
    };
    final badgeText = switch (session.state) {
      LiveState.inProgress => '直播中',
      LiveState.upcoming => '预告',
      LiveState.replay => '回放',
    };

    return OpticalWaterRipple(
      borderRadius: BorderRadius.circular(20),
      onTap: onOpenReplay,
      child: JiaxianCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (session.coverAsset != null)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        session.coverAsset!,
                        fit: BoxFit.cover,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x66020617),
                              Color(0x00020617),
                              Color(0x55020617),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$badgeText · ${session.startsAt}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x990F172A),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${session.viewers} 观看',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              fontFeatures: JiaxianTheme.tabularFigures,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      CommunityAvatar(name: session.host, size: 24),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${session.host} · ${session.channelLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: JiaxianColors.inkSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (session.state == LiveState.upcoming)
                        OpticalWaterRipple(
                          borderRadius: BorderRadius.circular(999),
                          onTap: onToggleReserve,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: reserved
                                  ? JiaxianColors.surfaceGrouped
                                  : JiaxianColors.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              reserved ? '已预约' : '预约提醒',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: reserved
                                    ? JiaxianColors.inkSecondary
                                    : Colors.white,
                              ),
                            ),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: JiaxianColors.primarySoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            session.state == LiveState.inProgress
                                ? '进入直播间'
                                : '观看回放',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: JiaxianColors.primary,
                            ),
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
    );
  }
}
