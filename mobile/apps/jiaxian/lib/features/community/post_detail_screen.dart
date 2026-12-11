import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/jiaxian_models.dart';
import '../../data/jiaxian_store.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import '../agent_terminal/agent_hub_service.dart';
import '../assistant/xiaojia_store.dart';
import '../assistant/xiaojia_workbench_screen.dart';
import 'community_avatar.dart';
import 'expert_tier.dart';
import 'ai_roundtable_card.dart';
import 'post_card.dart';

/// Immersive article & video reader with floating bottom Liquid Glass reaction bar
/// and keyboard-safe comment reply modal.
class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({
    super.key,
    required this.post,
    required this.store,
    this.xiaoJiaStore,
  });

  final CommunityPost post;
  final JiaxianStore store;
  final XiaoJiaStore? xiaoJiaStore;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  bool _playingPreview = false;

  @override
  void initState() {
    super.initState();
    widget.store.refreshPostFromLive(widget.post.id);
  }

  void _openCommentSheet() {
    final controller = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(12, 0, 12, bottomInset + 12),
          child: LiquidGlassSurface(
            radius: 24,
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '发表技术评论',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: JiaxianColors.ink,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: controller,
                  autofocus: true,
                  maxLines: 3,
                  minLines: 2,
                  decoration: InputDecoration(
                    hintText: '分享你的实战经验、参数对比或追问…',
                    filled: true,
                    fillColor: JiaxianColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: JiaxianColors.hairline,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: JiaxianColors.hairline,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: JiaxianColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: const Text('取消'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: JiaxianColors.primary,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () async {
                        final text = controller.text.trim();
                        if (text.isEmpty) return;
                        await widget.store.addComment(widget.post.id, text);
                        if (sheetContext.mounted) {
                          Navigator.of(sheetContext).pop();
                        }
                      },
                      child: const Text('发送评论'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, AgentHubController.instance]),
      builder: (context, _) {
        final hub = AgentHubController.instance;
        final post = widget.post;
        final liked = widget.store.isLiked(post.id);
        final saved = widget.store.isSaved(post.id);
        final following = widget.store.isFollowing(post.accountId);
        final likes = widget.store.displayLikes(post);
        final comments = widget.store.commentsForPost(post.id);
        final width = MediaQuery.sizeOf(context).width;
        final maxReadWidth = width >= 720 ? 700.0 : width;

        return Scaffold(
          backgroundColor: JiaxianColors.canvas,
          body: Stack(
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    backgroundColor: JiaxianColors.canvas.withValues(
                      alpha: 0.92,
                    ),
                    leading: IconButton(
                      icon: const Icon(CupertinoIcons.chevron_back),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    title: Text(
                      post.channelLabel,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    actions: [
                      if (widget.xiaoJiaStore != null) ...[
                        IconButton(
                          key: const Key('post_detail.save_note'),
                          tooltip: hub.manifest.isPersonalTier ? '沉淀至个人笔记' : '沉淀至当前记忆',
                          icon: const Icon(
                            CupertinoIcons.bookmark_fill,
                            size: 19,
                            color: JiaxianColors.primary,
                          ),
                          onPressed: () async {
                            HapticFeedback.lightImpact();
                            final note =
                                '【读帖笔记 · ${post.channelLabel}】《${post.title}》（作者：${post.author}）';
                            await widget.xiaoJiaStore!.addMemory(note);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '已沉淀至「${hub.manifest.memoryScopeLabel}」✓',
                                ),
                                behavior: SnackBarBehavior.floating,
                                margin: const EdgeInsets.fromLTRB(16, 0, 16, 86),
                              ),
                            );
                          },
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              CupertinoPageRoute<void>(
                                builder: (_) => XiaoJiaWorkbenchScreen(
                                  store: widget.xiaoJiaStore!,
                                  initialTab: 'chat',
                                  initialPrompt:
                                      '请帮我用 3 个核心指标提炼《${post.title}》这篇文章的关键亮点和可落地建议',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(CupertinoIcons.sparkles, size: 15),
                          label: Text(
                            hub.manifest.isPersonalTier ? '个人分身' : '问小稼',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                      IconButton(
                        icon: const Icon(CupertinoIcons.share),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('已复制《${post.title}》社区链接'),
                              behavior: SnackBarBehavior.floating,
                              margin: const EdgeInsets.fromLTRB(16, 0, 16, 86),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxReadWidth),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                post.title,
                                style: const TextStyle(
                                  fontSize: 22,
                                  height: 1.32,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  color: JiaxianColors.ink,
                                ),
                              ),
                              const SizedBox(height: 14),
                              // Author strip + Follow button
                              JiaxianCard(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    CommunityAvatar(
                                      name: post.author,
                                      channelKey: post.channelKey,
                                      size: 40,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              ExpertTierBadge(
                                                name: post.author,
                                                full: true,
                                              ),
                                              if (ExpertTierEngine.resolve(
                                                    post.author,
                                                  ) !=
                                                  null)
                                                const SizedBox(width: 6),
                                              Flexible(
                                                child: Text(
                                                  post.author,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            '${post.authorRole} · ${post.publishedAt}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: JiaxianColors.inkMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    OpticalWaterRipple(
                                      borderRadius: BorderRadius.circular(999),
                                      onTap: () => widget.store.toggleFollow(
                                        post.accountId,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: following
                                              ? JiaxianColors.surfaceGrouped
                                              : JiaxianColors.primary,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          following ? '已关注' : '+ 关注',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: following
                                                ? JiaxianColors.inkSecondary
                                                : Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              if (post.type != PostType.video &&
                                  post.coverAsset != null &&
                                  post.coverAsset!.isNotEmpty) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: AspectRatio(
                                    aspectRatio: 16 / 9,
                                    child: Image.asset(
                                      post.coverAsset!,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                              if (post.type == PostType.video) ...[
                                GestureDetector(
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    setState(
                                      () => _playingPreview = !_playingPreview,
                                    );
                                  },
                                  child: AspectRatio(
                                    aspectRatio: 16 / 9,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        EditorialVisualThumb(
                                          label: _playingPreview
                                              ? '正在播放 · 1080P 60fps'
                                              : '${post.channelLabel} · 高清视频',
                                          accentIndex: post.accentIndex,
                                          imageAsset: post.coverAsset,
                                          isVideo: !_playingPreview,
                                          durationText: post.formattedDuration,
                                          radius: 20,
                                        ),
                                        if (_playingPreview)
                                          Positioned(
                                            left: 14,
                                            right: 14,
                                            bottom: 14,
                                            child: LiquidGlassSurface(
                                              pill: true,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 6,
                                                  ),
                                              child: Row(
                                                children: [
                                                  const Icon(
                                                    CupertinoIcons.pause_fill,
                                                    size: 16,
                                                    color:
                                                        JiaxianColors.primary,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Expanded(
                                                    child: ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            4,
                                                          ),
                                                      child:
                                                          const LinearProgressIndicator(
                                                            value: 0.36,
                                                            minHeight: 4,
                                                            color: JiaxianColors
                                                                .primary,
                                                            backgroundColor:
                                                                JiaxianColors
                                                                    .hairline,
                                                          ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    post.formattedDuration,
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontFeatures: JiaxianTheme
                                                          .tabularFigures,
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
                                const SizedBox(height: 16),
                              ],
                              JiaxianCard(
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      post.body,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        height: 1.75,
                                        color: JiaxianColors.ink,
                                      ),
                                    ),
                                    if (post.tags.isNotEmpty) ...[
                                      const SizedBox(height: 16),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          for (final tag in post.tags)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 5,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: JiaxianColors
                                                    .surfaceGrouped,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                '# $tag',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: JiaxianColors
                                                      .inkSecondary,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 22),
                              Row(
                                children: [
                                  Text(
                                    '全部评论 (${comments.length})',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: JiaxianColors.ink,
                                    ),
                                  ),
                                  const Spacer(),
                                  TextButton.icon(
                                    onPressed: _openCommentSheet,
                                    icon: const Icon(
                                      CupertinoIcons.pencil,
                                      size: 15,
                                    ),
                                    label: const Text('写评论'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              AiRoundtableCard(
                                postTitle: post.title,
                                commentCount: comments.length,
                                onExpertsJoined: (entries) {
                                  for (final text in entries) {
                                    widget.store.addComment(post.id, text);
                                  }
                                },
                              ),
                              if (comments.isEmpty)
                                const JiaxianCard(
                                  child: Text(
                                    '暂无评论，成为第一位参与讨论的同事吧。',
                                    style: TextStyle(
                                      color: JiaxianColors.inkMuted,
                                    ),
                                  ),
                                )
                              else
                                for (final c in comments)
                                  JiaxianCard(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              c.author,
                                              style: const TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              c.authorRole,
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: JiaxianColors.inkMuted,
                                              ),
                                            ),
                                            const Spacer(),
                                            Text(
                                              c.createdAt,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: JiaxianColors.inkMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          c.body,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            height: 1.55,
                                            color: JiaxianColors.ink,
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
                  ),
                ],
              ),
              // Floating bottom Liquid Glass reaction bar (thumb-friendly)
              Positioned(
                left: 14,
                right: 14,
                bottom: MediaQuery.paddingOf(context).bottom + 10,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: LiquidGlassSurface(
                      pill: true,
                      elevation: 1.2,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: OpticalWaterRipple(
                              borderRadius: BorderRadius.circular(999),
                              onTap: _openCommentSheet,
                              child: Container(
                                height: 38,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                alignment: Alignment.centerLeft,
                                decoration: BoxDecoration(
                                  color: JiaxianColors.surfaceGrouped,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  '写下你的看法或实战数据…',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: JiaxianColors.inkMuted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _ReactionButton(
                            icon: liked
                                ? CupertinoIcons.heart_fill
                                : CupertinoIcons.heart,
                            label: '$likes',
                            active: liked,
                            activeColor: JiaxianColors.negative,
                            onTap: () => widget.store.toggleLike(post.id),
                          ),
                          _ReactionButton(
                            icon: saved
                                ? CupertinoIcons.bookmark_fill
                                : CupertinoIcons.bookmark,
                            label: saved ? '已藏' : '收藏',
                            active: saved,
                            activeColor: JiaxianColors.primary,
                            onTap: () => widget.store.toggleSave(post.id),
                          ),
                          _ReactionButton(
                            icon: CupertinoIcons.chat_bubble,
                            label: '${comments.length}',
                            active: false,
                            activeColor: JiaxianColors.primary,
                            onTap: _openCommentSheet,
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
      },
    );
  }
}

class _ReactionButton extends StatelessWidget {
  const _ReactionButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OpticalWaterRipple(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: active ? activeColor : JiaxianColors.inkSecondary,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFeatures: JiaxianTheme.tabularFigures,
                color: active ? activeColor : JiaxianColors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
