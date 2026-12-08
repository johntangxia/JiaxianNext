import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/jiaxian_models.dart';
import '../../data/jiaxian_store.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import 'community_avatar.dart';
import 'expert_tier.dart';

/// Museum-grade procedural editorial cover artwork so every card renders
/// crisply offline with Apple-restrained cool silver/blue glass tonalities
/// and zero broken network placeholders.
class EditorialVisualThumb extends StatelessWidget {
  const EditorialVisualThumb({
    super.key,
    required this.label,
    required this.accentIndex,
    this.isVideo = false,
    this.durationText,
    this.radius = 14,
    this.height,
    this.width,
    this.variant = 0,
    this.imageAsset,
  });

  final String label;
  final int accentIndex;
  final bool isVideo;
  final String? durationText;
  final double radius;
  final double? height;
  final double? width;
  final int variant;
  final String? imageAsset;

  static const _palettes = [
    [Color(0xFFEAF2FF), Color(0xFFD6E6FF), Color(0xFF007AFF)],
    [Color(0xFFEDF4F8), Color(0xFFDCEBF2), Color(0xFF2B6CB0)],
    [Color(0xFFF1F2F7), Color(0xFFE2E5EF), Color(0xFF3A4F7A)],
    [Color(0xFFEDF6F3), Color(0xFFD8ECE5), Color(0xFF247A63)],
    [Color(0xFFF2F1F8), Color(0xFFE4E2F3), Color(0xFF5856D6)],
    [Color(0xFFF4F3EF), Color(0xFFE7E4DC), Color(0xFF4A5568)],
  ];

  @override
  Widget build(BuildContext context) {
    final p = _palettes[(accentIndex + variant) % _palettes.length];
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [p[0], p[1]],
            ),
            border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (imageAsset != null && imageAsset!.isNotEmpty)
                Image.asset(
                  imageAsset!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => CustomPaint(
                    painter: _EditorialGlassGridPainter(
                      accent: p[2],
                      seed: accentIndex * 7 + variant * 3,
                    ),
                  ),
                )
              else
                CustomPaint(
                  painter: _EditorialGlassGridPainter(
                    accent: p[2],
                    seed: accentIndex * 7 + variant * 3,
                  ),
                ),
              if (isVideo) ...[
                Center(
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.86),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.4),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      CupertinoIcons.play_fill,
                      color: JiaxianColors.ink,
                      size: 20,
                    ),
                  ),
                ),
                if (durationText != null)
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.58),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        durationText!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          fontFeatures: JiaxianTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ),
              ],
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.82),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: p[2],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorialGlassGridPainter extends CustomPainter {
  _EditorialGlassGridPainter({required this.accent, required this.seed});

  final Color accent;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = accent.withValues(alpha: 0.14);

    final cx = size.width * (0.64 + (seed % 3) * 0.08);
    final cy = size.height * (0.46 + (seed % 2) * 0.12);
    for (var i = 1; i <= 3; i++) {
      canvas.drawCircle(
        Offset(cx, cy),
        size.shortestSide * (0.22 * i),
        ringPaint,
      );
    }

    final barPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.1,
          size.height * 0.64,
          size.width * 0.42,
          size.height * 0.18,
        ),
        const Radius.circular(8),
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(_EditorialGlassGridPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.seed != seed;
}

/// Mobile-first single-column feed card supporting all 4 Jiaxian editorial layouts:
/// pure text, right thumbnail, 3-image gallery, and 16:9 large video card.
class CommunityPostCard extends StatelessWidget {
  const CommunityPostCard({
    super.key,
    required this.post,
    required this.store,
    required this.onTap,
  });

  final CommunityPost post;
  final JiaxianStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final liked = store.isLiked(post.id);
    final saved = store.isSaved(post.id);
    final likeCount = store.displayLikes(post);

    return OpticalWaterRipple(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: JiaxianCard(
        key: Key('post.card.${post.id}'),
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildAuthorHeader(),
            const SizedBox(height: 10),
            switch (post.layout) {
              PostCardLayout.textOnly => _buildTextBody(),
              PostCardLayout.sideThumb => _buildSideThumbBody(),
              PostCardLayout.threeImages => _buildThreeImagesBody(),
              PostCardLayout.videoLarge => _buildVideoLargeBody(),
            },
            const SizedBox(height: 12),
            _buildMetaFooter(liked: liked, saved: saved, likeCount: likeCount),
          ],
        ),
      ),
    );
  }

  Widget _buildAuthorHeader() {
    return Row(
      children: [
        CommunityAvatar(
          name: post.author,
          channelKey: post.channelKey,
          size: 30,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExpertTierBadge(name: post.author),
                  if (ExpertTierEngine.resolve(post.author) != null)
                    const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      post.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: JiaxianColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                '${post.authorRole} · ${post.publishedAt}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: JiaxianColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: JiaxianColors.surfaceGrouped,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            post.channelLabel,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: JiaxianColors.inkSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          post.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 16.5,
            height: 1.38,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.25,
            color: JiaxianColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          post.summary,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.5,
            color: JiaxianColors.inkSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildSideThumbBody() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                post.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.38,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.25,
                  color: JiaxianColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                post.summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.48,
                  color: JiaxianColors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        EditorialVisualThumb(
          label: post.tags.isNotEmpty ? post.tags.first : post.channelLabel,
          accentIndex: post.accentIndex,
          imageAsset: post.coverAsset,
          width: 108,
          height: 82,
          radius: 14,
        ),
      ],
    );
  }

  Widget _buildThreeImagesBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          post.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 16,
            height: 1.38,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.25,
            color: JiaxianColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: EditorialVisualThumb(
                  label: i < post.tags.length ? post.tags[i] : '图 ${i + 1}',
                  accentIndex: post.accentIndex,
                  imageAsset: i < post.imageAssets.length
                      ? post.imageAssets[i]
                      : (i == 0 ? post.coverAsset : null),
                  variant: i,
                  height: 78,
                  radius: 12,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildVideoLargeBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          post.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 16,
            height: 1.38,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.25,
            color: JiaxianColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        AspectRatio(
          aspectRatio: 16 / 9,
          child: EditorialVisualThumb(
            label: '${post.channelLabel} · 视频',
            accentIndex: post.accentIndex,
            imageAsset: post.coverAsset,
            isVideo: true,
            durationText: post.formattedDuration,
            radius: 16,
          ),
        ),
      ],
    );
  }

  Widget _buildMetaFooter({
    required bool liked,
    required bool saved,
    required int likeCount,
  }) {
    return Row(
      children: [
        _MiniStat(
          icon: CupertinoIcons.eye,
          label: post.views >= 1000
              ? '${(post.views / 1000).toStringAsFixed(1)}k'
              : '${post.views}',
        ),
        const SizedBox(width: 14),
        _MiniStat(
          icon: CupertinoIcons.chat_bubble,
          label: '${post.replies + store.commentsForPost(post.id).length}',
        ),
        const Spacer(),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => store.toggleLike(post.id),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Row(
              children: [
                Icon(
                  liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                  size: 15,
                  color: liked
                      ? JiaxianColors.negative
                      : JiaxianColors.inkMuted,
                ),
                const SizedBox(width: 4),
                Text(
                  '$likeCount',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFeatures: JiaxianTheme.tabularFigures,
                    color: liked
                        ? JiaxianColors.negative
                        : JiaxianColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => store.toggleSave(post.id),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Icon(
              saved ? CupertinoIcons.bookmark_fill : CupertinoIcons.bookmark,
              size: 15,
              color: saved ? JiaxianColors.primary : JiaxianColors.inkMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: JiaxianColors.inkMuted),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontFeatures: JiaxianTheme.tabularFigures,
            color: JiaxianColors.inkMuted,
          ),
        ),
      ],
    );
  }
}
