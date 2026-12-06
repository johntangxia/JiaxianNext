import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/jiaxian_models.dart';
import '../../data/jiaxian_store.dart';
import '../../design/fluid_droplet_bar.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import 'post_detail_screen.dart';

/// Tab 4: 消息 — Interactive notifications center (评论回复 / 赞与收藏 / 系统与运营)
/// with live unread badges, mark-all-read, and direct deep-links to posts or Ops Cockpit.
class MessagesTab extends StatefulWidget {
  const MessagesTab({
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
  State<MessagesTab> createState() => _MessagesTabState();
}

class _MessagesTabState extends State<MessagesTab> {
  MessageCategory _category = MessageCategory.all;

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

  Future<void> _openMessage(CommunityMessageItem item) async {
    await widget.store.markMessageRead(item.id);
    if (!mounted) return;
    if (item.targetOpsTab != null) {
      widget.onOpenOperations(item.targetOpsTab);
      return;
    }
    if (item.targetPostId != null) {
      final post = widget.store.postById(item.targetPostId!);
      if (post != null) {
        await Navigator.of(context).push(
          CupertinoPageRoute<void>(
            builder: (_) => PostDetailScreen(post: post, store: widget.store),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final topPadding = MediaQuery.paddingOf(context).top;
    final horizontalPadding = JiaxianLayout.pagePadding(width);

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final all = widget.store.messages;
        final filtered = _category == MessageCategory.all
            ? all
            : all.where((m) => m.category == _category).toList();

        return Stack(
          children: [
            CustomScrollView(
              key: const Key('screen.messages'),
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
                              : const Duration(milliseconds: 190),
                          child: KeyedSubtree(
                            key: ValueKey('msg.${_category.name}'),
                            child: filtered.isEmpty
                                ? const JiaxianCard(
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 28,
                                      ),
                                      child: Center(
                                        child: Text(
                                          '该分类暂无新消息',
                                          style: TextStyle(
                                            color: JiaxianColors.inkMuted,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                : Column(
                                    children: [
                                      for (final msg in filtered) ...[
                                        _MessageCard(
                                          item: msg,
                                          onTap: () => _openMessage(msg),
                                        ),
                                        const SizedBox(height: 10),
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
                              CupertinoIcons.bell_fill,
                              size: 18,
                              color: JiaxianColors.primary,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              '消息通知',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (widget.store.unreadMessageCount > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: JiaxianColors.negative.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${widget.store.unreadMessageCount} 未读',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: JiaxianColors.negative,
                                  ),
                                ),
                              ),
                            ],
                            const Spacer(),
                            GestureDetector(
                              onTap: () => widget.store.markAllMessagesRead(),
                              child: const Text(
                                '全部已读',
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
                      const SizedBox(height: 8),
                      FluidDropletBar(
                        scrollable: false,
                        height: 40,
                        selectedId: _category.name,
                        items: const [
                          FluidDropletItem(id: 'all', label: '全部'),
                          FluidDropletItem(id: 'comment', label: '评论回复'),
                          FluidDropletItem(id: 'reaction', label: '赞与收藏'),
                          FluidDropletItem(id: 'system', label: '系统运营'),
                        ],
                        onSelected: (id) => setState(() {
                          _category = MessageCategory.values.firstWhere(
                            (e) => e.name == id,
                          );
                        }),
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
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.item, required this.onTap});

  final CommunityMessageItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, iconColor) = switch (item.category) {
      MessageCategory.comment => (
        CupertinoIcons.chat_bubble_2_fill,
        JiaxianColors.primary,
      ),
      MessageCategory.reaction => (
        CupertinoIcons.heart_fill,
        JiaxianColors.negative,
      ),
      MessageCategory.system => (
        CupertinoIcons.chart_bar_alt_fill,
        JiaxianColors.warning,
      ),
      MessageCategory.all => (CupertinoIcons.bell_fill, JiaxianColors.primary),
    };

    return OpticalWaterRipple(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: JiaxianCard(
        padding: const EdgeInsets.all(15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, size: 19, color: iconColor),
                ),
                if (item.unread)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: JiaxianColors.negative,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: item.unread
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: JiaxianColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        item.timeLabel,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: JiaxianColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    item.snippet,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: JiaxianColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        item.targetOpsTab != null ? '直达运营驾驶舱 ↗' : '查看详情 ↗',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: JiaxianColors.primary,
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
