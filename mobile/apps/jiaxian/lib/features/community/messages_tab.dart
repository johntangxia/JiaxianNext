import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/jiaxian_models.dart';
import '../../data/jiaxian_store.dart';
import '../../design/fluid_droplet_bar.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import '../agent_terminal/agent_hub_service.dart';
import '../agent_terminal/agent_sprite_widget.dart';
import '../agent_terminal/agent_terminal_screen.dart';
import '../assistant/hitl_approval_sheet.dart';
import '../assistant/seminar_collab_sheet.dart';
import '../assistant/xiaojia_store.dart';
import 'post_detail_screen.dart';

/// Tab 4: 消息 — Interactive notifications center (评论回复 / 赞与收藏 / 系统与运营)
/// with live unread badges, mark-all-read, and direct deep-links to posts or Ops Cockpit.
class MessagesTab extends StatefulWidget {
  const MessagesTab({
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
      if (AgentHubController.instance.manifest.canViewAnyOps) {
        widget.onOpenOperations(item.targetOpsTab);
      }
      return;
    }
    if (item.targetPostId != null) {
      final post = widget.store.postById(item.targetPostId!);
      if (post != null) {
        await Navigator.of(context).push(
          CupertinoPageRoute<void>(
            builder: (_) => PostDetailScreen(
              post: post,
              store: widget.store,
              xiaoJiaStore: widget.xiaoJiaStore,
            ),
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
      listenable: Listenable.merge([widget.store, AgentHubController.instance]),
      builder: (context, _) {
        final hub = AgentHubController.instance;
        final spec = hub.mySpec;
        final latestHubMsg = (hub.room?.messages.isNotEmpty ?? false) ? hub.room!.messages.last : null;
        final all = hub.manifest.canViewAnyOps
            ? widget.store.messages
            : widget.store.messages.where((m) => m.targetOpsTab == null).toList();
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
                // Phase 4: L3_CONFIRM 跨端安全审批置顶卡（严格门控：仅 L0 管理员且有审批单时渲染，非管理员零噪音）
                if (hub.manifest.canViewAuditLog && hub.pendingApprovals.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding.left,
                        0,
                        horizontalPadding.right,
                        10,
                      ),
                      child: GestureDetector(
                        key: const Key('messages.hitl_card'),
                        onTap: () => showHitlApprovalSheet(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF59E0B).withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  CupertinoIcons.shield_lefthalf_fill,
                                  color: Color(0xFFB45309),
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      hub.pendingHitlCount > 0
                                          ? '🛡 ${hub.pendingHitlCount} 条 L3 高危动作待你确认'
                                          : '🛡 L3 安全审批队列（已同步）',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF92400E),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      hub.pendingApprovals
                                          .firstWhere(
                                            (a) => a.isPending,
                                            orElse: () => hub.pendingApprovals.first,
                                          )
                                          .action,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF78350F),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                CupertinoIcons.chevron_right,
                                size: 16,
                                color: Color(0xFFB45309),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                // Phase 3: L1↔L2 课题研讨邀请置顶卡（严格门控：仅认证专家 L2+ 或 L1/L0 且有邀请时显示，普通用户零噪音）
                if ((hub.manifest.canParticipateSeminar ||
                        hub.manifest.canInviteExpert) &&
                    hub.seminarInvitations.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding.left,
                        0,
                        horizontalPadding.right,
                        10,
                      ),
                      child: GestureDetector(
                        key: const Key('messages.seminar_card'),
                        onTap: () => showSeminarCollabSheet(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFEEF2FF), Color(0xFFF5F3FF)],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: JiaxianColors.primary.withValues(alpha: 0.35),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                CupertinoIcons.sparkles,
                                color: JiaxianColors.primary,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '🎓 1+1 课题研讨邀请 (${hub.seminarInvitations.length})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '《${hub.seminarInvitations.first.topic}》· ${hub.seminarInvitations.first.statusLabel}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: JiaxianColors.inkSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                CupertinoIcons.chevron_right,
                                size: 15,
                                color: JiaxianColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                // 触点 2：底部「消息」Tab 置顶 1+1 频道协同指令卡（受 PermissionManifest 门控）
                if (hub.manifest.canCollabInbox && (hub.hasPendingCollab || latestHubMsg != null))
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(horizontalPadding.left, 0, horizontalPadding.right, 10),
                      child: GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            CupertinoPageRoute<void>(builder: (_) => const AgentTerminalScreen()),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: hub.hasPendingCollab
                                  ? [const Color(0xFFFFF7ED), const Color(0xFFEFF6FF)]
                                  : [const Color(0xFFF8FAFC), const Color(0xFFEFF6FF)],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: hub.hasPendingCollab
                                  ? const Color(0xFFFB923C)
                                  : spec.color.withValues(alpha: 0.35),
                              width: 1.2,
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
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            '${spec.name} Agent · 1+1 协同收件箱',
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: hub.hasPendingCollab
                                                ? const Color(0xFFEA580C)
                                                : const Color(0xFF2563EB),
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            hub.hasPendingCollab ? '待签收/决策' : '实时同步',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      hub.hasPendingCollab
                                          ? '${hub.myPrompt.title} — ${hub.myPrompt.body}'
                                          : (latestHubMsg?.text ?? '已与 Mac 总控保持 1+1 实时联机'),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        height: 1.4,
                                        color: Color(0xFF334155),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(CupertinoIcons.chevron_right, size: 16, color: spec.color),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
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
