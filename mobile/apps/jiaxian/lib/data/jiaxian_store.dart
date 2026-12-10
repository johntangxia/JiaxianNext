import 'dart:async';
import 'dart:convert';

import 'package:app_foundation/app_foundation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'jiaxian_demo_data.dart';
import 'jiaxian_live_api.dart';
import 'jiaxian_models.dart';

/// Unified state & persistence controller for Jiaxian Community + Mobile Operations Cockpit.
///
/// Uses `app_foundation`'s [NamespacedLocalStore] under `jiaxian.local.v1` so every user
/// interaction (clarity slider, likes, saves, follows, comments, published posts, drafts,
/// reserved lives, read messages, handled alerts, growth task updates/reviews, active
/// simulation batch, and Live API host config) survives cold restarts.
class JiaxianStore extends ChangeNotifier {
  JiaxianStore._(this._store);

  static const identity = AppIdentity(appId: 'jiaxian', displayName: '稼先社区');
  static const storageNamespace = 'jiaxian.local.v1';

  final LocalStore _store;

  // Appearance & Platform Preferences (decoupled ValueNotifiers for 120Hz zero-jank updates)
  final ValueNotifier<double> clarityNotifier = ValueNotifier<double>(0.62);
  final ValueNotifier<bool> reducedMotionNotifier = ValueNotifier<bool>(false);

  double get glassClarity => clarityNotifier.value;
  bool get reducedMotion => reducedMotionNotifier.value;

  DataSourceMode dataMode = DataSourceMode.demo;
  String liveHost = JiaxianLiveApi.defaultHostForPlatform();
  String liveStatusMessage = '离线全模拟 Demo 模式（开箱即用，本地持久化）';
  bool syncingLive = false;

  // Community State
  final List<CommunityChannel> channels = List.unmodifiable(
    JiaxianDemoData.channels,
  );
  List<CommunityPost> _posts = List.of(JiaxianDemoData.initialPosts);
  final List<CommunityPost> _livePosts = const [];
  List<CommunityLiveSession> _lives = List.of(JiaxianDemoData.initialLives);
  bool _disposed = false;
  JiaxianLiveApi? _liveApi;
  final Map<int, int> _liveLikeCountOverrides = {};
  Map<String, dynamic>? _opsSnapshot;
  List<OpsPostStat> _opsPostStats = const [];
  List<CommunityComment> _comments = List.of(JiaxianDemoData.initialComments);
  List<CommunityDraft> _drafts = const [];
  List<CommunityMessageItem> _messages = List.of(
    JiaxianDemoData.initialMessages,
  );
  final Set<int> _likedPostIds = {1001, 1003};
  final Set<int> _savedPostIds = {1002};
  final Set<int> _followedAccountIds = {201, 202, 203};
  final Set<int> _reservedLiveIds = {302};

  // Operations State
  OpsPeriod opsPeriod = OpsPeriod.month;
  String activeBatchId = JiaxianDemoData.simulationBatches.first.id;
  late List<OpsManagedChannel> _managedChannels =
      JiaxianDemoData.buildManagedChannels();
  List<OpsAlertItem> _alerts = List.of(JiaxianDemoData.initialAlerts);
  List<OpsGrowthTask> _growthTasks = List.of(
    JiaxianDemoData.initialGrowthTasks,
  );

  static Future<JiaxianStore> load({
    LocalStore? backend,
    String namespace = storageNamespace,
  }) async {
    final store = JiaxianStore._(
      NamespacedLocalStore(
        backend ?? SharedPreferencesLocalStore(),
        namespace: namespace,
      ),
    );
    await store._restore();
    return store;
  }

  Future<void> _restore() async {
    clarityNotifier.value =
        (double.tryParse(await _store.read('glass_clarity') ?? '') ?? 0.62)
            .clamp(0.0, 1.0);
    reducedMotionNotifier.value = (await _store.read('reduced_motion')) == '1';
    final savedMode = await _store.read('data_mode');
    if (savedMode == DataSourceMode.live.name) {
      dataMode = DataSourceMode.live;
    }
    final savedHost = await _store.read('live_host');
    if (savedHost != null && savedHost.trim().isNotEmpty) {
      liveHost = savedHost.trim();
    }
    final savedBatch = await _store.read('active_batch');
    if (savedBatch != null &&
        JiaxianDemoData.simulationBatches.any((b) => b.id == savedBatch)) {
      activeBatchId = savedBatch;
    }

    await _restoreIntSet('liked_posts', _likedPostIds);
    await _restoreIntSet('saved_posts', _savedPostIds);
    await _restoreIntSet('followed_accounts', _followedAccountIds);
    await _restoreIntSet('reserved_lives', _reservedLiveIds);

    final rawReadMsgs = await _store.read('read_messages');
    if (rawReadMsgs != null && rawReadMsgs.isNotEmpty) {
      final readIds = rawReadMsgs.split(',').toSet();
      _messages = _messages
          .map((m) => readIds.contains(m.id) ? m.copyWith(unread: false) : m)
          .toList();
    }

    final rawDrafts = await _store.read('drafts_json');
    if (rawDrafts != null && rawDrafts.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawDrafts) as List<dynamic>;
        _drafts = decoded
            .whereType<Map<String, dynamic>>()
            .map(CommunityDraft.fromJson)
            .toList();
      } catch (_) {}
    }

    final rawUserPosts = await _store.read('user_posts_json');
    if (rawUserPosts != null && rawUserPosts.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawUserPosts) as List<dynamic>;
        final userPosts = decoded.whereType<Map<String, dynamic>>().map((j) {
          final type = (j['type'] as String?) == 'video'
              ? PostType.video
              : PostType.article;
          return CommunityPost(
            id: (j['id'] as num).toInt(),
            accountId: 999,
            author: '陈稼先（我）',
            authorRole: '社区核心成员 · 运营负责人',
            channelKey: (j['channelKey'] as String?) ?? 'ai-learning',
            channelLabel: (j['channelLabel'] as String?) ?? 'AI学习',
            type: type,
            layout: type == PostType.video
                ? PostCardLayout.videoLarge
                : PostCardLayout.sideThumb,
            title: (j['title'] as String?) ?? '',
            summary: (j['summary'] as String?) ?? '',
            body: (j['body'] as String?) ?? '',
            publishedAt: (j['publishedAt'] as String?) ?? '刚刚',
            likes: 1,
            replies: 0,
            views: 12,
            durationSeconds: type == PostType.video ? 185 : null,
            tags: ((j['tags'] as String?) ?? '')
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList(),
            accentIndex: ((j['id'] as num).toInt()).abs() % 6,
            isUserCreated: true,
          );
        }).toList();
        _posts = [...userPosts, ..._posts];
      } catch (_) {}
    }

    final rawComments = await _store.read('user_comments_json');
    if (rawComments != null && rawComments.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawComments) as List<dynamic>;
        final extra = decoded
            .whereType<Map<String, dynamic>>()
            .map(CommunityComment.fromJson)
            .toList();
        _comments = [...extra, ..._comments];
      } catch (_) {}
    }

    final rawAlertStatus = await _store.read('alert_status_json');
    if (rawAlertStatus != null && rawAlertStatus.isNotEmpty) {
      try {
        final map = jsonDecode(rawAlertStatus) as Map<String, dynamic>;
        _alerts = _alerts
            .map(
              (a) => map['${a.id}'] is String
                  ? a.copyWith(status: map['${a.id}'] as String)
                  : a,
            )
            .toList();
      } catch (_) {}
    }

    final rawTasks = await _store.read('growth_tasks_json');
    if (rawTasks != null && rawTasks.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawTasks) as List<dynamic>;
        final parsed = decoded
            .whereType<Map<String, dynamic>>()
            .map(OpsGrowthTask.fromJson)
            .toList();
        if (parsed.isNotEmpty) _growthTasks = parsed;
      } catch (_) {}
    }

    unawaited(_loadBundledCommunityData());
    unawaited(_autoProbeUnifiedBackend());
  }

  Future<void> _autoProbeUnifiedBackend() async {
    try {
      final api = _ensureLiveApi();
      final probe = await api.probeHealth();
      if (_disposed) return;
      if (probe.communityOk || probe.opsOk) {
        dataMode = DataSourceMode.live;
        liveStatusMessage = probe.summary;
        await _pullLiveSnapshots(api, probe);
        if (!_disposed) notifyListeners();
      }
    } catch (_) {}
  }

  JiaxianLiveApi _ensureLiveApi() {
    if (_liveApi != null && _liveApi!.host == liveHost) return _liveApi!;
    _liveApi = JiaxianLiveApi(host: liveHost);
    return _liveApi!;
  }

  Future<void> _pullLiveSnapshots(
    JiaxianLiveApi api,
    ({bool communityOk, bool opsOk, String summary}) probe,
  ) async {
    if (probe.communityOk) {
      try {
        final vf = await api.fetchVisitFlowFull(
          from: '2026-12-03',
          to: '2026-12-09',
        );
        if (vf != null && (vf['visits'] is List)) {
          _opsSnapshot = {
            ...(_opsSnapshot ?? {}),
            'visitFlow': vf,
          };
        }
      } catch (_) {}
    }
    if (probe.opsOk) {
      try {
        final kols = await api.fetchKolTop(limit: 30);
        if (kols.isNotEmpty) {
          _opsSnapshot = {
            ...(_opsSnapshot ?? {}),
            'kolTop': kols
                .map(
                  (k) => {
                    'rank': k['rankNo'] ?? k['rank'] ?? 0,
                    'name': k['name'] ?? '',
                    'dept': k['dept'] ?? '研发',
                    'segment': k['segmentLabel'] ?? k['segment'] ?? 'STEADY',
                    'points': k['rollingPoints12m'] ?? k['points'] ?? 0,
                    'churnAlert': k['churnAlert'] == true,
                  },
                )
                .toList(),
          };
        }
      } catch (_) {}
    }
  }

  Future<void> _loadBundledCommunityData() async {
    try {
      final manifestRaw = await rootBundle
          .loadString('assets/community_data/manifest.json')
          .timeout(const Duration(seconds: 3));
      final manifest = jsonDecode(manifestRaw) as Map<String, dynamic>;
      final channelKeys = (manifest['channels'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList();

      final bundled = <CommunityPost>[];
      final bundledStats = <OpsPostStat>[];
      final bundledComments = <CommunityComment>[];
      var accentSeed = 0;
      for (final chKey in channelKeys) {
        try {
          final raw = await rootBundle.loadString(
            'assets/community_data/$chKey.json',
          );
          final list = jsonDecode(raw) as List<dynamic>;
          for (final item in list.whereType<Map<String, dynamic>>()) {
            bundledStats.add(OpsPostStat.fromJson(chKey, item));
            final isVideo = (item['type'] as String?) == 'VIDEO';
            final images = (item['imageUrls'] as List<dynamic>? ?? const [])
                .whereType<String>()
                .toList();
            final cover = item['coverUrl'] as String?;
            final authorRaw = (item['author'] as String?) ?? '社区专家';
            final parts = authorRaw.split(' · ');
            final authorName = parts.first.trim();
            final authorRole = parts.length > 1
                ? parts.sublist(1).join(' · ').trim()
                : '${item['channelLabel'] ?? ''}专家';
            final fullBody = (item['body'] as String?) ?? '';
            final summaryLine = fullBody
                .replaceAll('\n', ' ')
                .trim();
            final summary = summaryLine.length > 120
                ? '${summaryLine.substring(0, 120)}…'
                : summaryLine;
            final pubRaw = (item['publishedAt'] as String?) ?? '';
            final pubShort = pubRaw.length >= 10
                ? pubRaw.substring(5, 10)
                : '刚刚';
            final layout = isVideo
                ? PostCardLayout.videoLarge
                : images.length >= 3
                ? PostCardLayout.threeImages
                : PostCardLayout.sideThumb;
            final id = (item['id'] as num?)?.toInt() ?? (2000 + accentSeed);
            final replies = (item['replies'] as num?)?.toInt() ?? 24;
            final likes = (item['likes'] as num?)?.toInt() ?? (24 + (id * 13) % 49);
            final views = (item['views'] as num?)?.toInt() ?? (1800 + (id * 211) % 14500);
            final rawCmts = item['sampleComments'];
            if (rawCmts is List) {
              for (final cm in rawCmts.whereType<Map<String, dynamic>>()) {
                bundledComments.add(CommunityComment.fromJson(cm));
              }
            }
            bundled.add(
              CommunityPost(
                id: id,
                accountId: (item['accountId'] as num?)?.toInt() ?? (5000 + id),
                author: authorName,
                authorRole: authorRole,
                channelKey: chKey,
                channelLabel: (item['channelLabel'] as String?) ?? chKey,
                type: isVideo ? PostType.video : PostType.article,
                layout: layout,
                title: (item['title'] as String?) ?? '',
                summary: summary,
                body: fullBody,
                publishedAt: pubShort,
                likes: likes,
                replies: replies,
                views: views,
                durationSeconds: (item['durationSeconds'] as num?)?.toInt(),
                tags: [(item['channelLabel'] as String?) ?? chKey],
                accentIndex: accentSeed++,
                featuredOrder: (item['featuredOrder'] as num?)?.toInt() ?? 100,
                coverAsset: cover,
                imageAssets: images,
              ),
            );
          }
        } catch (_) {}
      }

      if (bundledStats.isNotEmpty) {
        _opsPostStats = List.unmodifiable(bundledStats);
      }
      if (bundled.isNotEmpty) {
        final userPosts = _posts.where((p) => p.isUserCreated).toList();
        final aiLearning = JiaxianDemoData.initialPosts
            .where((p) => p.channelKey == 'ai-learning')
            .toList();
        bundled.sort((a, b) => a.featuredOrder.compareTo(b.featuredOrder));
        _posts = [...userPosts, ...aiLearning, ...bundled];
      }

      final livesRaw = await rootBundle.loadString(
        'assets/community_data/lives.json',
      );
      final livesList = jsonDecode(livesRaw) as List<dynamic>;
      final parsedLives = <CommunityLiveSession>[];
      const liveCovers = [
        'assets/live/live_01.jpg',
        'assets/live/live_02.jpg',
        'assets/live/live_03.jpg',
      ];
      for (var i = 0; i < livesList.length; i++) {
        final m = livesList[i];
        if (m is! Map<String, dynamic>) continue;
        final stStr = (m['state'] as String?) ?? 'UPCOMING';
        final st = switch (stStr) {
          'IN_PROGRESS' => LiveState.inProgress,
          'REPLAY' => LiveState.replay,
          _ => LiveState.upcoming,
        };
        final starts = (m['startsAt'] as String?) ?? '即将开播';
        final startsShort = starts.length >= 16
            ? '${starts.substring(5, 10)} ${starts.substring(11, 16)}'
            : starts;
        parsedLives.add(
          CommunityLiveSession(
            id: (m['id'] as num?)?.toInt() ?? (300 + i),
            title: (m['title'] as String?) ?? '',
            host: (m['host'] as String?) ?? '稼先专家团',
            channelLabel: '专题直播',
            startsAt: startsShort,
            viewers: 1200 + i * 380,
            state: st,
            replayPostId: (m['replayContentId'] as num?)?.toInt(),
            coverAsset: liveCovers[i % liveCovers.length],
          ),
        );
      }
      if (parsedLives.isNotEmpty) {
        _lives = parsedLives;
      }
      if (bundledComments.isNotEmpty) {
        final userCmts = _comments.where((c) => c.author == '陈稼先（我）' || c.author == '林致远').toList();
        _comments = [...userCmts, ...bundledComments, ...JiaxianDemoData.initialComments];
      }
      try {
        final opsRaw = await rootBundle.loadString(
          'assets/community_data/ops_snapshot.json',
        );
        final decodedOps = jsonDecode(opsRaw);
        if (decodedOps is Map<String, dynamic>) {
          _opsSnapshot = decodedOps;
        }
      } catch (_) {}
      if (!_disposed) {
        notifyListeners();
      }
    } catch (_) {
      // Keep default in-memory demo posts in headless unit tests if asset bundle is absent.
    }
  }

  Future<void> _restoreIntSet(String key, Set<int> target) async {
    final raw = await _store.read(key);
    if (raw == null) return;
    target
      ..clear()
      ..addAll(raw.split(',').map(int.tryParse).whereType<int>());
  }

  Future<void> _saveIntSet(String key, Set<int> set) =>
      _store.write(key, set.join(','));

  // --------------------------------------------------------------------------
  // Getters
  // --------------------------------------------------------------------------

  List<CommunityPost> get allPosts =>
      dataMode == DataSourceMode.live && _livePosts.isNotEmpty
      ? [..._posts.where((p) => p.isUserCreated), ..._livePosts]
      : _posts;

  List<CommunityDraft> get drafts => List.unmodifiable(_drafts);
  List<CommunityMessageItem> get messages => List.unmodifiable(_messages);
  int get unreadMessageCount => _messages.where((m) => m.unread).length;
  List<CommunityLiveSession> get liveSessions => List.unmodifiable(_lives);

  List<CommunityPost> postsForChannel(String channelKey, {String query = ''}) {
    final q = query.trim().toLowerCase();
    Iterable<CommunityPost> source = allPosts;
    if (channelKey == 'following') {
      source = source.where(
        (p) => _followedAccountIds.contains(p.accountId) || p.isUserCreated,
      );
    } else if (channelKey == 'video') {
      source = source.where((p) => p.type == PostType.video);
    } else if (channelKey != 'recommended' &&
        channelKey != 'trending' &&
        channelKey != 'live') {
      final exact = source.where((p) => p.channelKey == channelKey).toList();
      if (exact.isNotEmpty) {
        source = exact;
      } else {
        // Curated channel view falls back smoothly to domain-tagged showcase items.
        final label = channelByKey(channelKey).label;
        source = source
            .take(5)
            .map(
              (p) => CommunityPost(
                id: p.id,
                accountId: p.accountId,
                author: p.author,
                authorRole: p.authorRole,
                channelKey: channelKey,
                channelLabel: label,
                type: p.type,
                layout: p.layout,
                title: p.title,
                summary: p.summary,
                body: p.body,
                publishedAt: p.publishedAt,
                likes: p.likes,
                replies: p.replies,
                views: p.views,
                durationSeconds: p.durationSeconds,
                tags: [label, ...p.tags.take(2)],
                accentIndex: p.accentIndex,
              ),
            );
      }
    }
    if (q.isNotEmpty) {
      source = source.where(
        (p) =>
            p.title.toLowerCase().contains(q) ||
            p.summary.toLowerCase().contains(q) ||
            p.author.toLowerCase().contains(q) ||
            p.channelLabel.toLowerCase().contains(q),
      );
    }
    return source.toList();
  }

  CommunityChannel channelByKey(String key) =>
      channels.firstWhere((c) => c.key == key, orElse: () => channels[1]);

  CommunityPost? postById(int id) {
    for (final p in allPosts) {
      if (p.id == id) return p;
    }
    return null;
  }

  bool isLiked(int postId) => _likedPostIds.contains(postId);
  bool isSaved(int postId) => _savedPostIds.contains(postId);
  bool isFollowing(int accountId) => _followedAccountIds.contains(accountId);
  bool isLiveReserved(int liveId) => _reservedLiveIds.contains(liveId);

  int displayLikes(CommunityPost post) {
    if (_liveLikeCountOverrides.containsKey(post.id)) {
      return _liveLikeCountOverrides[post.id]!;
    }
    final likedNow = _likedPostIds.contains(post.id);
    if (likedNow) return post.likes + 1;
    return post.likes;
  }

  Map<String, dynamic>? get opsVisitFlowSnapshot =>
      _opsSnapshot?['visitFlow'] as Map<String, dynamic>?;

  List<Map<String, dynamic>> get opsKolTop {
    final list = _opsSnapshot?['kolTop'];
    if (list is List) return list.whereType<Map<String, dynamic>>().toList();
    return const [];
  }

  List<Map<String, dynamic>> get opsUsersTop {
    final list = _opsSnapshot?['usersTop'];
    if (list is List) return list.whereType<Map<String, dynamic>>().toList();
    return const [];
  }

  Map<String, dynamic> get opsTotals {
    final m = _opsSnapshot?['totals'];
    return m is Map<String, dynamic> ? m : const {};
  }

  /// Real per-post engagement records (raw publish timestamps) from the
  /// bundled community snapshot, used by 小稼 operations analytics.
  List<OpsPostStat> get opsPostStats => _opsPostStats;

  /// Test hook: seed the offline operations snapshot without an asset bundle.
  @visibleForTesting
  void debugSeedOpsData({
    List<OpsPostStat>? postStats,
    Map<String, dynamic>? snapshot,
  }) {
    if (postStats != null) _opsPostStats = List.unmodifiable(postStats);
    if (snapshot != null) _opsSnapshot = snapshot;
    notifyListeners();
  }

  List<CommunityComment> commentsForPost(int postId) =>
      _comments.where((c) => c.postId == postId).toList();

  List<CommunityPost> get savedPosts =>
      allPosts.where((p) => _savedPostIds.contains(p.id)).toList();

  List<CommunityPost> get myPublishedPosts =>
      _posts.where((p) => p.isUserCreated).toList();

  List<({int accountId, String author, String role})> get followedAuthors {
    final seen = <int>{};
    final result = <({int accountId, String author, String role})>[];
    for (final p in allPosts) {
      if (_followedAccountIds.contains(p.accountId) && seen.add(p.accountId)) {
        result.add((
          accountId: p.accountId,
          author: p.author,
          role: p.authorRole,
        ));
      }
    }
    return result;
  }

  // Operations Getters
  OpsSimulationBatch get activeBatch =>
      JiaxianDemoData.simulationBatches.firstWhere(
        (b) => b.id == activeBatchId,
        orElse: () => JiaxianDemoData.simulationBatches.first,
      );

  List<OpsKpiMetric> get opsKpis =>
      JiaxianDemoData.buildKpis(activeBatch.pvMultiplier, opsPeriod);

  List<OpsTrendPoint> get opsTrend =>
      JiaxianDemoData.buildTrendPoints(activeBatch.pvMultiplier);

  List<OpsManagedChannel> get managedChannels =>
      List.unmodifiable(_managedChannels);
  List<OpsAlertItem> get alerts => List.unmodifiable(_alerts);
  List<OpsGrowthTask> get growthTasks => List.unmodifiable(_growthTasks);
  int get openAlertCount => _alerts.where((a) => a.status == 'OPEN').length;

  // --------------------------------------------------------------------------
  // Mutations (persisted to NamespacedLocalStore)
  // --------------------------------------------------------------------------

  /// 120Hz in-memory clarity preview while dragging slider (zero disk I/O, zero data rebuild).
  void previewGlassClarity(double value) {
    final clamped = value.clamp(0.0, 1.0);
    if ((clarityNotifier.value - clamped).abs() < 0.001) return;
    clarityNotifier.value = clamped;
  }

  Future<void> setGlassClarity(double value) async {
    clarityNotifier.value = value.clamp(0.0, 1.0);
    await _store.write(
      'glass_clarity',
      clarityNotifier.value.toStringAsFixed(3),
    );
  }

  Future<void> setReducedMotion(bool value) async {
    reducedMotionNotifier.value = value;
    await _store.write('reduced_motion', value ? '1' : '0');
  }

  @override
  void dispose() {
    _disposed = true;
    clarityNotifier.dispose();
    reducedMotionNotifier.dispose();
    super.dispose();
  }

  Future<void> setDataMode(DataSourceMode mode, {String? customHost}) async {
    dataMode = mode;
    if (customHost != null && customHost.trim().isNotEmpty) {
      liveHost = customHost.trim();
      await _store.write('live_host', liveHost);
    }
    await _store.write('data_mode', mode.name);
    if (mode == DataSourceMode.demo) {
      liveStatusMessage = '离线全模拟 Demo 模式（开箱即用，本地持久化）';
      notifyListeners();
      return;
    }
    await syncFromLiveBackend();
  }

  Future<void> syncFromLiveBackend() async {
    syncingLive = true;
    liveStatusMessage = '正在探测 $liveHost:8081…';
    notifyListeners();
    final api = _ensureLiveApi();
    final probe = await api.probeHealth();
    liveStatusMessage = probe.summary;
    await _pullLiveSnapshots(api, probe);
    syncingLive = false;
    notifyListeners();
  }

  Future<void> refreshPostFromLive(int postId) async {
    if (dataMode != DataSourceMode.live) return;
    final api = _ensureLiveApi();
    try {
      final inter = await api.fetchInteraction(postId);
      if (inter != null) {
        if (inter.liked) {
          _likedPostIds.add(postId);
        } else {
          _likedPostIds.remove(postId);
        }
        if (inter.saved) {
          _savedPostIds.add(postId);
        } else {
          _savedPostIds.remove(postId);
        }
        _liveLikeCountOverrides[postId] = inter.likes;
      }
      final liveCmts = await api.fetchComments(postId);
      if (liveCmts.isNotEmpty) {
        _comments = [
          ...liveCmts,
          ..._comments.where((c) => c.postId != postId),
        ];
      }
      if (!_disposed) notifyListeners();
    } catch (_) {}
  }

  Future<void> toggleLike(int postId) async {
    final nowActive = !_likedPostIds.contains(postId);
    if (nowActive) {
      _likedPostIds.add(postId);
    } else {
      _likedPostIds.remove(postId);
    }
    if (_liveLikeCountOverrides.containsKey(postId)) {
      _liveLikeCountOverrides[postId] =
          (_liveLikeCountOverrides[postId]! + (nowActive ? 1 : -1))
              .clamp(0, 999999);
    }
    notifyListeners();
    await _saveIntSet('liked_posts', _likedPostIds);
    if (dataMode == DataSourceMode.live) {
      try {
        final state = await _ensureLiveApi().sendReaction(
          postId,
          kind: 'LIKE',
          active: nowActive,
        );
        if (state != null) {
          _liveLikeCountOverrides[postId] = state.likes;
          if (!_disposed) notifyListeners();
        }
      } catch (_) {}
    }
  }

  Future<void> toggleSave(int postId) async {
    final nowActive = !_savedPostIds.contains(postId);
    if (nowActive) {
      _savedPostIds.add(postId);
    } else {
      _savedPostIds.remove(postId);
    }
    notifyListeners();
    await _saveIntSet('saved_posts', _savedPostIds);
    if (dataMode == DataSourceMode.live) {
      try {
        await _ensureLiveApi().sendReaction(
          postId,
          kind: 'FAVORITE',
          active: nowActive,
        );
      } catch (_) {}
    }
  }

  Future<void> toggleFollow(int accountId) async {
    final nowActive = !_followedAccountIds.contains(accountId);
    if (nowActive) {
      _followedAccountIds.add(accountId);
    } else {
      _followedAccountIds.remove(accountId);
    }
    notifyListeners();
    await _saveIntSet('followed_accounts', _followedAccountIds);
    if (dataMode == DataSourceMode.live) {
      try {
        await _ensureLiveApi().setFollow(accountId, nowActive);
      } catch (_) {}
    }
  }

  Future<void> toggleReserveLive(int liveId) async {
    if (!_reservedLiveIds.remove(liveId)) {
      _reservedLiveIds.add(liveId);
    }
    notifyListeners();
    await _saveIntSet('reserved_lives', _reservedLiveIds);
  }

  Future<void> addComment(int postId, String body) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return;
    final opKey = 'mob-${DateTime.now().millisecondsSinceEpoch}';
    var comment = CommunityComment(
      id: DateTime.now().millisecondsSinceEpoch % 10000000,
      postId: postId,
      author: dataMode == DataSourceMode.live ? '林致远' : '陈稼先（我）',
      authorRole: '社区核心成员',
      body: trimmed,
      createdAt: '刚刚',
      likes: 1,
    );
    _comments = [comment, ..._comments];
    notifyListeners();
    final userComments = _comments
        .where((c) => c.author == '陈稼先（我）' || c.author == '林致远')
        .map((c) => c.toJson())
        .toList();
    await _store.write('user_comments_json', jsonEncode(userComments));
    if (dataMode == DataSourceMode.live) {
      try {
        final saved = await _ensureLiveApi().postComment(postId, trimmed, opKey);
        if (saved != null) {
          _comments = [saved, ..._comments.where((c) => c.id != comment.id)];
          if (!_disposed) notifyListeners();
        }
      } catch (_) {}
    }
  }

  Future<CommunityPost> publishPost({
    required String channelKey,
    required PostType type,
    required String title,
    required String body,
    required String tags,
  }) async {
    final ch = channelByKey(channelKey);
    final id = 9000 + DateTime.now().millisecondsSinceEpoch % 90000;
    final cleanBody = body.trim();
    final summary = cleanBody.length > 84
        ? '${cleanBody.substring(0, 84)}…'
        : cleanBody;
    final post = CommunityPost(
      id: id,
      accountId: 999,
      author: '陈稼先（我）',
      authorRole: '社区核心成员 · 运营负责人',
      channelKey: ch.key,
      channelLabel: ch.label,
      type: type,
      layout: type == PostType.video
          ? PostCardLayout.videoLarge
          : PostCardLayout.sideThumb,
      title: title.trim(),
      summary: summary.isEmpty ? '社区新发布内容' : summary,
      body: cleanBody,
      publishedAt: '刚刚',
      likes: 1,
      replies: 0,
      views: 1,
      durationSeconds: type == PostType.video ? 185 : null,
      tags: tags
          .split(RegExp(r'[,，\s]+'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .take(3)
          .toList(),
      accentIndex: id % 6,
      isUserCreated: true,
    );
    _posts = [post, ..._posts];
    notifyListeners();
    await _persistUserPosts();
    return post;
  }

  Future<void> _persistUserPosts() async {
    final data = _posts
        .where((p) => p.isUserCreated)
        .map(
          (p) => {
            'id': p.id,
            'channelKey': p.channelKey,
            'channelLabel': p.channelLabel,
            'type': p.type.name,
            'title': p.title,
            'summary': p.summary,
            'body': p.body,
            'publishedAt': p.publishedAt,
            'tags': p.tags.join(','),
          },
        )
        .toList();
    await _store.write('user_posts_json', jsonEncode(data));
  }

  Future<void> saveDraft({
    required String channelKey,
    required PostType type,
    required String title,
    required String body,
    required String tags,
  }) async {
    final draft = CommunityDraft(
      id: 'draft-${DateTime.now().millisecondsSinceEpoch}',
      channelKey: channelKey,
      type: type,
      title: title.trim().isEmpty ? '未命名草稿' : title.trim(),
      body: body.trim(),
      tags: tags.trim(),
      updatedAt: '刚刚保存',
    );
    _drafts = [draft, ..._drafts];
    notifyListeners();
    await _store.write(
      'drafts_json',
      jsonEncode(_drafts.map((d) => d.toJson()).toList()),
    );
  }

  Future<void> deleteDraft(String draftId) async {
    _drafts = _drafts.where((d) => d.id != draftId).toList();
    notifyListeners();
    await _store.write(
      'drafts_json',
      jsonEncode(_drafts.map((d) => d.toJson()).toList()),
    );
  }

  Future<void> markMessageRead(String messageId) async {
    _messages = _messages
        .map((m) => m.id == messageId ? m.copyWith(unread: false) : m)
        .toList();
    notifyListeners();
    await _persistReadMessages();
  }

  Future<void> markAllMessagesRead() async {
    _messages = _messages.map((m) => m.copyWith(unread: false)).toList();
    notifyListeners();
    await _persistReadMessages();
  }

  Future<void> _persistReadMessages() async {
    final ids = _messages.where((m) => !m.unread).map((m) => m.id).join(',');
    await _store.write('read_messages', ids);
  }

  // Operations Mutations
  void setOpsPeriod(OpsPeriod period) {
    opsPeriod = period;
    notifyListeners();
  }

  Future<void> setActiveBatch(String batchId) async {
    activeBatchId = batchId;
    notifyListeners();
    await _store.write('active_batch', batchId);
  }

  void updateManagedChannel(
    int channelId, {
    String? department,
    int? targetPv,
  }) {
    _managedChannels = _managedChannels
        .map(
          (c) => c.channelId == channelId
              ? c.copyWith(department: department, targetPv: targetPv)
              : c,
        )
        .toList();
    notifyListeners();
  }

  Future<void> updateAlertStatus(int alertId, String nextStatus) async {
    _alerts = _alerts
        .map((a) => a.id == alertId ? a.copyWith(status: nextStatus) : a)
        .toList();
    notifyListeners();
    final map = {for (final a in _alerts) '${a.id}': a.status};
    await _store.write('alert_status_json', jsonEncode(map));
  }

  Future<void> createGrowthTask({
    required String title,
    required String channelName,
    required String taskType,
    required double targetValue,
  }) async {
    final nextId =
        (_growthTasks.map((t) => t.id).fold(10, (a, b) => a > b ? a : b)) + 1;
    final baseline = (targetValue * 0.72).roundToDouble();
    final task = OpsGrowthTask(
      id: nextId,
      title: title.trim(),
      taskType: taskType,
      channelName: channelName,
      owner: '陈稼先（我）',
      status: 'DOING',
      dueDate: '2026-12-28',
      baselineValue: baseline,
      currentValue: (baseline * 1.05).roundToDouble(),
      targetValue: targetValue,
      effectSeries: [
        baseline,
        baseline * 1.02,
        baseline * 1.03,
        baseline * 1.05,
      ],
    );
    _growthTasks = [task, ..._growthTasks];
    notifyListeners();
    await _persistTasks();
  }

  Future<void> updateGrowthTask(
    int taskId, {
    String? status,
    String? reviewSummary,
  }) async {
    _growthTasks = _growthTasks
        .map(
          (t) => t.id == taskId
              ? t.copyWith(status: status, reviewSummary: reviewSummary)
              : t,
        )
        .toList();
    notifyListeners();
    await _persistTasks();
  }

  Future<void> _persistTasks() async {
    await _store.write(
      'growth_tasks_json',
      jsonEncode(_growthTasks.map((t) => t.toJson()).toList()),
    );
  }
}
