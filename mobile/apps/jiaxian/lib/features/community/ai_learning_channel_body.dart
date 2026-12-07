import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/fluid_droplet_bar.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';

const Color _kAppleBlue = Color(0xFF007AFF);
const Color _kEmerald = Color(0xFF059669);

class AiLearningResource {
  const AiLearningResource({
    required this.id,
    required this.board,
    required this.level,
    required this.title,
    required this.difficulty,
    required this.platform,
    required this.media,
    required this.description,
    required this.recommended,
    required this.views,
    required this.publishedAt,
    required this.recommendationReason,
    required this.url,
    required this.videos,
    this.episodes,
    this.coverAsset,
  });

  final String id;
  final String board;
  final String level;
  final String title;
  final String difficulty;
  final String platform;
  final String media;
  final String description;
  final bool recommended;
  final int views;
  final String publishedAt;
  final String recommendationReason;
  final String url;
  final List<Map<String, dynamic>> videos;
  final int? episodes;
  final String? coverAsset;

  factory AiLearningResource.fromJson(Map<String, dynamic> j) {
    return AiLearningResource(
      id: (j['id'] ?? '').toString(),
      board: (j['board'] ?? 'basics').toString(),
      level: (j['level'] ?? 'L1').toString(),
      title: (j['title'] ?? '').toString(),
      difficulty: (j['difficulty'] ?? '入门').toString(),
      platform: (j['platform'] ?? '').toString(),
      media: (j['media'] ?? 'video').toString(),
      description: (j['description'] ?? '').toString(),
      recommended: j['recommended'] == true,
      views: (j['views'] is num) ? (j['views'] as num).toInt() : 0,
      publishedAt: (j['publishedAt'] ?? '').toString(),
      recommendationReason: (j['recommendationReason'] ?? '').toString(),
      url: (j['url'] ?? '').toString(),
      episodes: j['episodes'] is num ? (j['episodes'] as num).toInt() : null,
      coverAsset: j['coverAsset'] as String?,
      videos: (j['videos'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList(),
    );
  }
}

class AiLearningPathItem {
  const AiLearningPathItem({
    required this.id,
    required this.title,
    required this.audience,
    required this.level,
    required this.goal,
    required this.itemMatches,
  });

  final String id;
  final String title;
  final String audience;
  final String level;
  final String goal;
  final List<String> itemMatches;

  factory AiLearningPathItem.fromJson(Map<String, dynamic> j) {
    return AiLearningPathItem(
      id: (j['id'] ?? '').toString(),
      title: (j['title'] ?? '').toString(),
      audience: (j['audience'] ?? '').toString(),
      level: (j['level'] ?? 'L1').toString(),
      goal: (j['goal'] ?? '').toString(),
      itemMatches: (j['itemMatches'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class _AiLearningCatalog {
  const _AiLearningCatalog({
    required this.heroAsset,
    required this.boardLabels,
    required this.paths,
    required this.resources,
  });

  final String? heroAsset;
  final Map<String, String> boardLabels;
  final List<AiLearningPathItem> paths;
  final List<AiLearningResource> resources;
}

/// Native Apple Liquid Glass「AI学习」频道主体，1:1 同步 jiaxianAILearning 全部课程、路径、打卡与榜单。
class AiLearningChannelBody extends StatefulWidget {
  const AiLearningChannelBody({super.key});

  @override
  State<AiLearningChannelBody> createState() => _AiLearningChannelBodyState();
}

class _AiLearningChannelBodyState extends State<AiLearningChannelBody> {
  static _AiLearningCatalog? _cached;

  _AiLearningCatalog? _catalog;
  String _tab = 'recommend';
  bool _aiDcTopic = false;
  String _query = '';
  bool _signedToday = false;
  int _studySeconds = 720;
  int _bannerPage = 0;
  final PageController _bannerCtrl = PageController();
  Timer? _bannerTimer;
  final Set<String> _bookmarks = {};
  final Set<String> _completed = {};

  @override
  void initState() {
    super.initState();
    _loadCatalog();
    _bannerTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_bannerCtrl.hasClients) return;
      final next = (_bannerPage + 1) % 4;
      _bannerCtrl.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    if (_cached != null) {
      setState(() => _catalog = _cached);
      return;
    }
    final raw = await rootBundle.loadString('assets/ai_learning/catalog.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final boardsList = (data['boards'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>();
    final boardLabels = {
      for (final b in boardsList)
        (b['id'] ?? '').toString(): (b['short'] ?? b['name'] ?? '').toString(),
    };
    final paths = (data['paths'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(AiLearningPathItem.fromJson)
        .toList();
    final resources = (data['resources'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(AiLearningResource.fromJson)
        .toList();
    final parsed = _AiLearningCatalog(
      heroAsset: data['heroAsset'] as String?,
      boardLabels: boardLabels,
      paths: paths,
      resources: resources,
    );
    _cached = parsed;
    if (mounted) setState(() => _catalog = parsed);
  }

  List<AiLearningResource> _filteredResources(_AiLearningCatalog cat) {
    var list = List<AiLearningResource>.from(cat.resources);
    if (_tab == 'recommend') {
      list.sort(
        (a, b) => (b.recommended ? 1 : 0).compareTo(a.recommended ? 1 : 0),
      );
    } else if (_tab == 'hot') {
      list.sort((a, b) => b.views.compareTo(a.views));
    } else if (_tab == 'new') {
      list = list.reversed.toList();
    } else if (_tab == 'fav') {
      list = list.where((r) => _bookmarks.contains(r.id)).toList();
    } else if (['basics', 'tools', 'dev', 'strategy'].contains(_tab)) {
      list = list.where((r) => r.board == _tab).toList();
    }
    if (_aiDcTopic) {
      list = list
          .where(
            (r) =>
                r.board == 'dev' ||
                r.board == 'strategy' ||
                r.title.toLowerCase().contains('ai'),
          )
          .toList();
    }
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list
          .where(
            (r) =>
                r.title.toLowerCase().contains(q) ||
                r.description.toLowerCase().contains(q) ||
                r.platform.toLowerCase().contains(q),
          )
          .toList();
    }
    return list;
  }

  void _openPlayer(AiLearningResource resource) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => _AiLearningPlayerScreen(
          resource: resource,
          boardLabel: _catalog?.boardLabels[resource.board] ?? resource.board,
          isBookmarked: _bookmarks.contains(resource.id),
          isCompleted: _completed.contains(resource.id),
          onToggleBookmark: () => setState(() {
            if (!_bookmarks.add(resource.id)) _bookmarks.remove(resource.id);
          }),
          onToggleCompleted: () => setState(() {
            if (!_completed.add(resource.id)) _completed.remove(resource.id);
          }),
          onStudyTick: (sec) => setState(() {
            _studySeconds += sec;
            _signedToday = true;
          }),
        ),
      ),
    );
  }

  void _showMyLearningSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        child: LiquidGlassSurface(
          radius: 26,
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '我的 AI 学习中心',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _StatTile(
                      label: '今日签到',
                      value: _signedToday ? '已签到 ✓' : '未签到',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatTile(
                      label: '累计时长',
                      value: '${(_studySeconds / 60).round()} 分钟',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatTile(
                      label: '已学课程',
                      value: '${_completed.length} 门',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                '今日学习榜',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const _RankRow(rank: 1, name: '苏婉清 · 昇腾计算', time: '90 分钟'),
              const _RankRow(rank: 2, name: '陆星河 · AI 研发', time: '72 分钟'),
              _RankRow(
                rank: 3,
                name: '林致远（我）',
                time: '${(_studySeconds / 60).round()} 分钟',
                highlight: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cat = _catalog;
    if (cat == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            '正在加载 AI 学习课程…',
            style: TextStyle(color: JiaxianColors.inkMuted, fontSize: 13),
          ),
        ),
      );
    }
    final items = _filteredResources(cat);

    final boardKeys = const ['basics', 'tools', 'dev', 'strategy'];
    final bannerPages = [
      for (final bk in boardKeys)
        cat.resources.where((r) => r.board == bk).take(3).toList(),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Original HomeBanner: 4-board paginated featured course carousel (Apple Liquid Glass skin)
        SizedBox(
          height: 176,
          child: PageView.builder(
            controller: _bannerCtrl,
            itemCount: bannerPages.length,
            onPageChanged: (i) => setState(() => _bannerPage = i),
            itemBuilder: (_, pageIdx) {
              final pg = bannerPages[pageIdx];
              if (pg.isEmpty) return const SizedBox.shrink();
              final lead = pg.first;
              return GestureDetector(
                onTap: () => _openPlayer(lead),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (lead.coverAsset != null)
                        Image.asset(lead.coverAsset!, fit: BoxFit.cover)
                      else
                        Container(color: const Color(0xFF0B1E3F)),
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x140A0E1E),
                              Color(0xD80A0E1E),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 14,
                        right: 14,
                        bottom: 14,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${lead.platform} · ${cat.boardLabels[lead.board] ?? lead.board}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFBAE6FD),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    lead.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _kAppleBlue.withValues(alpha: 0.9),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    lead.difficulty,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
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
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (int i = 0; i < bannerPages.length; i++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: _bannerPage == i ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _bannerPage == i
                      ? _kAppleBlue
                      : JiaxianColors.inkMuted.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // 2. Original HomeToolbar: 收藏/推荐/最热/最新 + 基础/应用/开发/前沿
        FluidDropletBar(
          scrollable: true,
          height: 40,
          selectedId: _tab,
          items: const [
            FluidDropletItem(id: 'fav', label: '收藏'),
            FluidDropletItem(id: 'recommend', label: '推荐'),
            FluidDropletItem(id: 'hot', label: '最热'),
            FluidDropletItem(id: 'new', label: '最新'),
            FluidDropletItem(id: 'basics', label: '基础'),
            FluidDropletItem(id: 'tools', label: '应用'),
            FluidDropletItem(id: 'dev', label: '开发'),
            FluidDropletItem(id: 'strategy', label: '前沿'),
          ],
          onSelected: (id) => setState(() {
            _tab = id;
            _aiDcTopic = false;
          }),
        ),
        const SizedBox(height: 10),

        // 3. Original HomeToolbar secondary row: 🔥 AI DC + 搜索合集 + 我的学习
        Row(
          children: [
            GestureDetector(
              onTap: () => setState(() => _aiDcTopic = !_aiDcTopic),
              child: LiquidGlassSurface(
                radius: 99,
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                child: Text(
                  '🔥 AI DC',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _aiDcTopic ? _kAppleBlue : JiaxianColors.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: LiquidGlassSurface(
                radius: 99,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.search,
                      size: 15,
                      color: JiaxianColors.inkMuted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(
                          hintText: '搜索合集',
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                        style: const TextStyle(fontSize: 13),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              minimumSize: const Size(0, 32),
              color: _kAppleBlue.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(99),
              onPressed: _showMyLearningSheet,
              child: const Text(
                '我的学习',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _kAppleBlue,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 4. Course Cards Grid/List
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text(
                '暂无匹配的 AI 学习课程',
                style: TextStyle(color: JiaxianColors.inkMuted),
              ),
            ),
          )
        else
          // 4B. Course Cards List
          for (final r in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: () => _openPlayer(r),
                child: LiquidGlassSurface(
                  radius: 20,
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (r.coverAsset != null)
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                          child: AspectRatio(
                            aspectRatio: 16 / 9,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(r.coverAsset!, fit: BoxFit.cover),
                                Positioned(
                                  left: 10,
                                  top: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.65,
                                      ),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      '${r.difficulty} · ${r.level}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                if (_completed.contains(r.id))
                                  Positioned(
                                    right: 10,
                                    top: 10,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _kEmerald,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: const Text(
                                        '已学 ✓',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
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
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _kAppleBlue.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    cat.boardLabels[r.board] ?? r.board,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: _kAppleBlue,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    r.platform,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: JiaxianColors.inkMuted,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => setState(() {
                                    if (!_bookmarks.add(r.id)) {
                                      _bookmarks.remove(r.id);
                                    }
                                  }),
                                  child: Icon(
                                    _bookmarks.contains(r.id)
                                        ? CupertinoIcons.heart_fill
                                        : CupertinoIcons.heart,
                                    size: 18,
                                    color: _bookmarks.contains(r.id)
                                        ? Colors.redAccent
                                        : JiaxianColors.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              r.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              r.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: JiaxianColors.inkSecondary,
                                height: 1.45,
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
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _kAppleBlue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: JiaxianColors.inkMuted),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.rank,
    required this.name,
    required this.time,
    this.highlight = false,
  });
  final int rank;
  final String name;
  final String time;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: highlight
            ? _kAppleBlue.withValues(alpha: 0.12)
            : Colors.black.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(
            '#$rank',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: _kAppleBlue,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
          Text(
            time,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: _kAppleBlue,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _AiLearningPlayerScreen extends StatefulWidget {
  const _AiLearningPlayerScreen({
    required this.resource,
    required this.boardLabel,
    required this.isBookmarked,
    required this.isCompleted,
    required this.onToggleBookmark,
    required this.onToggleCompleted,
    required this.onStudyTick,
  });

  final AiLearningResource resource;
  final String boardLabel;
  final bool isBookmarked;
  final bool isCompleted;
  final VoidCallback onToggleBookmark;
  final VoidCallback onToggleCompleted;
  final ValueChanged<int> onStudyTick;

  @override
  State<_AiLearningPlayerScreen> createState() =>
      _AiLearningPlayerScreenState();
}

class _AiLearningPlayerScreenState extends State<_AiLearningPlayerScreen> {
  late bool _bookmarked = widget.isBookmarked;
  late bool _completed = widget.isCompleted;
  bool _playing = true;
  int _sessionSec = 0;
  int _epIdx = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_playing || !mounted) return;
      setState(() => _sessionSec++);
      widget.onStudyTick(1);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.resource;
    return Scaffold(
      appBar: AppBar(title: Text('${widget.boardLabel} · 课程学习')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (r.coverAsset != null)
                    Image.asset(r.coverAsset!, fit: BoxFit.cover)
                  else
                    Container(color: const Color(0xFF0B162D)),
                  Container(
                    color: Colors.black.withValues(alpha: 0.45),
                    child: Center(
                      child: CupertinoButton(
                        color: _kAppleBlue,
                        borderRadius: BorderRadius.circular(99),
                        onPressed: () => setState(() => _playing = !_playing),
                        child: Text(
                          _playing
                              ? '❚❚ 学习计时中 ${_sessionSec}s'
                              : '▶ 继续学习 (${_sessionSec}s)',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            r.title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            '${r.platform} · ${r.difficulty} · ${r.level}',
            style: const TextStyle(
              fontSize: 12.5,
              color: _kAppleBlue,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            r.description,
            style: const TextStyle(fontSize: 14, height: 1.55),
          ),
          if (r.recommendationReason.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _kAppleBlue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '✦ 推荐理由：${r.recommendationReason}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: _kAppleBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    setState(() => _completed = !_completed);
                    widget.onToggleCompleted();
                  },
                  child: Text(_completed ? '✓ 已完成学习' : '标记为已学'),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () {
                  setState(() => _bookmarked = !_bookmarked);
                  widget.onToggleBookmark();
                },
                child: Text(_bookmarked ? '♥ 已收藏' : '♡ 收藏'),
              ),
            ],
          ),
          if (r.videos.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              '合集目录（${r.videos.length} 节）',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < r.videos.length; i++)
              ListTile(
                dense: true,
                selected: _epIdx == i,
                leading: Text(
                  '${i + 1}'.padLeft(2, '0'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                title: Text((r.videos[i]['title'] ?? '').toString()),
                onTap: () => setState(() => _epIdx = i),
              ),
          ],
        ],
      ),
    );
  }
}
