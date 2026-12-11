import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/jiaxian_models.dart';
import '../../data/jiaxian_store.dart';
import '../../design/fluid_droplet_bar.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import '../assistant/xiaojia_store.dart';
import 'community_avatar.dart';
import 'five_year_hub_screens.dart';
import 'post_card.dart';
import 'post_detail_screen.dart';

/// Tab 2: 视频 — Dedicated video & live replay channel with FluidDropletBar segments.
class VideoTab extends StatefulWidget {
  const VideoTab({
    super.key,
    required this.store,
    this.xiaoJiaStore,
    required this.scrollController,
    required this.onScrollOffset,
  });

  final JiaxianStore store;
  final XiaoJiaStore? xiaoJiaStore;
  final ScrollController scrollController;
  final ValueChanged<double> onScrollOffset;

  @override
  State<VideoTab> createState() => _VideoTabState();
}

class _VideoTabState extends State<VideoTab> {
  String _segment = 'featured';

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    if (widget.scrollController.hasClients) {
      widget.onScrollOffset(widget.scrollController.offset);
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

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final topPadding = MediaQuery.paddingOf(context).top;
    final horizontalPadding = JiaxianLayout.pagePadding(width);

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final videoPosts = widget.store.allPosts
            .where((p) => p.type == PostType.video)
            .toList();

        return Stack(
          children: [
            CustomScrollView(
              key: const Key('screen.video'),
              controller: widget.scrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(child: SizedBox(height: topPadding + 104)),
                SliverPadding(
                  padding: horizontalPadding.copyWith(top: 6, bottom: 120),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: JiaxianLayout.contentMaxWidth(width),
                        ),
                        child: AnimatedSwitcher(
                          duration: LiquidGlassScope.shouldReduceMotion(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                          switchInCurve: Curves.easeOutCubic,
                          child: KeyedSubtree(
                            key: ValueKey('video.$_segment'),
                            child: Column(
                              children: [
                                const LiveThoughtSliceCard(),
                                const SizedBox(height: 12),
                                if (_segment == 'live')
                                  _buildLiveList()
                                else
                                  for (final post
                                      in _segment == 'tech'
                                          ? videoPosts.reversed
                                          : videoPosts) ...[
                                    CommunityPostCard(
                                      post: post,
                                      store: widget.store,
                                      onTap: () => _openPost(post),
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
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
                      LiquidGlassSurface(
                        pill: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              CupertinoIcons.play_rectangle_fill,
                              color: JiaxianColors.primary,
                              size: 19,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              '稼先视频与直播',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${videoPosts.length} 部高清 · ${widget.store.liveSessions.length} 场直播',
                              style: const TextStyle(
                                fontSize: 12,
                                color: JiaxianColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      FluidDropletBar(
                        scrollable: false,
                        height: 40,
                        selectedId: _segment,
                        items: const [
                          FluidDropletItem(id: 'featured', label: '推荐视频'),
                          FluidDropletItem(id: 'live', label: '直播与回放'),
                          FluidDropletItem(id: 'tech', label: '领域拆解'),
                        ],
                        onSelected: (id) => setState(() => _segment = id),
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

  Widget _buildLiveList() {
    return Column(
      children: [
        for (final live in widget.store.liveSessions) ...[
          OpticalWaterRipple(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              final target = live.replayPostId != null
                  ? widget.store.postById(live.replayPostId!)
                  : null;
              if (target != null) _openPost(target);
            },
            child: JiaxianCard(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: live.coverAsset != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(
                                  live.coverAsset!,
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
                                      color: live.state == LiveState.inProgress
                                          ? const Color(0xE0EF4444)
                                          : const Color(0xCC0F172A),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      live.state == LiveState.inProgress
                                          ? 'LIVE · 正在直播'
                                          : live.startsAt,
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
                                      '${live.viewers} 人在看',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : EditorialVisualThumb(
                            label: live.state == LiveState.inProgress
                                ? 'LIVE · 正在直播'
                                : live.startsAt,
                            accentIndex: live.id % 6,
                            isVideo: true,
                            durationText: '${live.viewers} 人在看',
                            radius: 15,
                          ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    live.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      CommunityAvatar(name: live.host, size: 24),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${live.host} · ${live.channelLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: JiaxianColors.inkSecondary,
                          ),
                        ),
                      ),
                      if (live.state == LiveState.upcoming)
                        OpticalWaterRipple(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => widget.store.toggleReserveLive(live.id),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: widget.store.isLiveReserved(live.id)
                                  ? JiaxianColors.surfaceGrouped
                                  : JiaxianColors.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              widget.store.isLiveReserved(live.id)
                                  ? '已预约'
                                  : '一键预约',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: widget.store.isLiveReserved(live.id)
                                    ? JiaxianColors.inkSecondary
                                    : Colors.white,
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
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
