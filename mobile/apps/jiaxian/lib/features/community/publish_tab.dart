import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/jiaxian_models.dart';
import '../../data/jiaxian_store.dart';
import '../../design/fluid_droplet_bar.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import 'five_year_hub_screens.dart';

/// Tab 3: 发布 — Mobile-native composer supporting Article & Video creation,
/// 23 domain channel selection, local draft persistence, and instant feed publish.
class PublishTab extends StatefulWidget {
  const PublishTab({
    super.key,
    required this.store,
    required this.scrollController,
    required this.onScrollOffset,
    required this.onPublished,
  });

  final JiaxianStore store;
  final ScrollController scrollController;
  final ValueChanged<double> onScrollOffset;
  final VoidCallback onPublished;

  @override
  State<PublishTab> createState() => _PublishTabState();
}

class _PublishTabState extends State<PublishTab> {
  PostType _type = PostType.article;
  String _channelKey = 'ai-learning';
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _tagsController = TextEditingController(text: '工程实践, 架构拆解');

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_onScroll);
    _titleController.dispose();
    _bodyController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (widget.scrollController.hasClients) {
      widget.onScrollOffset(widget.scrollController.offset);
    }
  }

  Future<void> _handleSaveDraft() async {
    if (_titleController.text.trim().isEmpty &&
        _bodyController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('请先输入标题或正文内容'),
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.fromLTRB(16, 0, 16, 92),
        ),
      );
      return;
    }
    HapticFeedback.lightImpact();
    await widget.store.saveDraft(
      channelKey: _channelKey,
      type: _type,
      title: _titleController.text,
      body: _bodyController.text,
      tags: _tagsController.text,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('草稿已保存至本地，重启 App 不丢失'),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.fromLTRB(16, 0, 16, 92),
      ),
    );
  }

  Future<void> _handlePublish() async {
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();
    if (title.isEmpty || body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('请填写完整标题与正文后再发布'),
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.fromLTRB(16, 0, 16, 92),
        ),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    await widget.store.publishPost(
      channelKey: _channelKey,
      type: _type,
      title: title,
      body: body,
      tags: _tagsController.text,
    );
    _titleController.clear();
    _bodyController.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('发布成功！已同步到首页信息流与「我的发布」'),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.fromLTRB(16, 0, 16, 92),
      ),
    );
    widget.onPublished();
  }

  void _loadDraft(CommunityDraft draft) {
    setState(() {
      _type = draft.type;
      _channelKey = draft.channelKey;
      _titleController.text = draft.title;
      _bodyController.text = draft.body;
      _tagsController.text = draft.tags;
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final topPadding = MediaQuery.paddingOf(context).top;
    final horizontalPadding = JiaxianLayout.pagePadding(width);
    final domainChannels = widget.store.channels
        .where((c) => c.isDomain)
        .toList();

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) => CustomScrollView(
        key: const Key('screen.publish'),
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
                      LiquidGlassSurface(
                        pill: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              CupertinoIcons.sparkles,
                              size: 18,
                              color: JiaxianColors.primary,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              '发布新内容',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Spacer(),
                            OpticalWaterRipple(
                              borderRadius: BorderRadius.circular(999),
                              onTap: _handleSaveDraft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: JiaxianColors.surfaceGrouped,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  '存草稿',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: JiaxianColors.inkSecondary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OpticalWaterRipple(
                              borderRadius: BorderRadius.circular(999),
                              rippleTint: Colors.white,
                              onTap: _handlePublish,
                              child: Container(
                                key: const Key('publish.submit'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: JiaxianColors.primary,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  '立即发布',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      FluidDropletBar(
                        scrollable: false,
                        height: 40,
                        selectedId: _type.name,
                        items: const [
                          FluidDropletItem(
                            id: 'article',
                            label: '图文专栏',
                            icon: CupertinoIcons.doc_text,
                          ),
                          FluidDropletItem(
                            id: 'video',
                            label: '短视频 / 演示',
                            icon: CupertinoIcons.videocam,
                          ),
                        ],
                        onSelected: (id) => setState(() {
                          _type = id == 'video'
                              ? PostType.video
                              : PostType.article;
                        }),
                      ),
                      const SizedBox(height: 12),
                      DualWriteCopilotCard(
                        onLoadSample: () => setState(() {
                          _channelKey = 'energy';
                          _titleController.text =
                              '200kW 全液冷单柜实测复盘：冷板散热与跨柜布线权衡';
                          _bodyController.text =
                              '本轮测试围绕单柜 200kW 全液冷展开，进液 42℃ 条件下整机 PUE 稳定在 1.07，初步采用 0.25mm 冷板微流道。';
                          _tagsController.text = 'AI DC, 200kW液冷, 跨层协同';
                        }),
                        onInsertCitation: (cite) => setState(() {
                          _bodyController.text =
                              _bodyController.text.trimRight() + cite;
                        }),
                      ),
                      const SizedBox(height: 12),
                      JiaxianCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '选择投递领域频道',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: JiaxianColors.inkSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 36,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: domainChannels.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 6),
                                itemBuilder: (_, i) {
                                  final ch = domainChannels[i];
                                  final selected = ch.key == _channelKey;
                                  return GestureDetector(
                                    onTap: () =>
                                        setState(() => _channelKey = ch.key),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? JiaxianColors.primary
                                            : JiaxianColors.surfaceGrouped,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        ch.label,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: selected
                                              ? Colors.white
                                              : JiaxianColors.inkSecondary,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              key: const Key('publish.title'),
                              controller: _titleController,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                              decoration: const InputDecoration(
                                hintText: '输入有洞察力的标题（如：压测复盘 / 架构拆解）',
                                border: InputBorder.none,
                              ),
                            ),
                            const Divider(),
                            TextField(
                              key: const Key('publish.body'),
                              controller: _bodyController,
                              minLines: 6,
                              maxLines: 12,
                              style: const TextStyle(fontSize: 15, height: 1.6),
                              decoration: InputDecoration(
                                hintText: _type == PostType.video
                                    ? '填写视频要点、时间轴目录或压测环境说明…'
                                    : '分享你的技术实践、关键指标对比或避坑清单…',
                                border: InputBorder.none,
                              ),
                            ),
                            const Divider(),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _tagsController,
                              style: const TextStyle(fontSize: 13.5),
                              decoration: InputDecoration(
                                prefixIcon: const Icon(
                                  CupertinoIcons.tag,
                                  size: 16,
                                  color: JiaxianColors.inkMuted,
                                ),
                                hintText: '标签（逗号分隔，最多 3 个）',
                                filled: true,
                                fillColor: JiaxianColors.surfaceGrouped,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.store.drafts.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Text(
                          '本地草稿箱 (${widget.store.drafts.length})',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: JiaxianColors.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final draft in widget.store.drafts)
                          JiaxianCard(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => _loadDraft(draft),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          draft.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${widget.store.channelByKey(draft.channelKey).label} · ${draft.updatedAt}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: JiaxianColors.inkMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    CupertinoIcons.trash,
                                    size: 17,
                                    color: JiaxianColors.inkMuted,
                                  ),
                                  onPressed: () =>
                                      widget.store.deleteDraft(draft.id),
                                ),
                              ],
                            ),
                          ),
                      ],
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
