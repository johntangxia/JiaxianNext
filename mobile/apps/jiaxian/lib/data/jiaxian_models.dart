import 'package:flutter/foundation.dart';

enum ChannelType { composite, domain }

enum PostType { article, video }

enum PostCardLayout { textOnly, sideThumb, threeImages, videoLarge }

enum TrendingBoardKind { all, discussion, video }

enum LiveState { inProgress, upcoming, replay }

enum MessageCategory { all, comment, reaction, system }

enum DataSourceMode { demo, live }

enum OpsPeriod { week, month, quarter }

@immutable
class CommunityChannel {
  const CommunityChannel({
    required this.id,
    required this.key,
    required this.label,
    required this.type,
    required this.sortOrder,
    this.department = '公共平台部',
  });

  final int id;
  final String key;
  final String label;
  final ChannelType type;
  final int sortOrder;
  final String department;

  bool get isDomain => type == ChannelType.domain;
}

@immutable
class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.accountId,
    required this.author,
    required this.authorRole,
    required this.channelKey,
    required this.channelLabel,
    required this.type,
    required this.layout,
    required this.title,
    required this.summary,
    required this.body,
    required this.publishedAt,
    required this.likes,
    required this.replies,
    required this.views,
    this.durationSeconds,
    this.tags = const [],
    this.accentIndex = 0,
    this.featuredOrder = 0,
    this.isUserCreated = false,
    this.coverAsset,
    this.imageAssets = const [],
  });

  final int id;
  final int accountId;
  final String author;
  final String authorRole;
  final String channelKey;
  final String channelLabel;
  final PostType type;
  final PostCardLayout layout;
  final String title;
  final String summary;
  final String body;
  final String publishedAt;
  final int likes;
  final int replies;
  final int views;
  final int? durationSeconds;
  final List<String> tags;
  final int accentIndex;
  final int featuredOrder;
  final bool isUserCreated;
  final String? coverAsset;
  final List<String> imageAssets;

  String get formattedDuration {
    final sec = durationSeconds ?? 0;
    final m = sec ~/ 60;
    final s = sec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}

@immutable
class CommunityComment {
  const CommunityComment({
    required this.id,
    required this.postId,
    required this.author,
    required this.authorRole,
    required this.body,
    required this.createdAt,
    this.likes = 0,
  });

  final int id;
  final int postId;
  final String author;
  final String authorRole;
  final String body;
  final String createdAt;
  final int likes;

  Map<String, dynamic> toJson() => {
    'id': id,
    'postId': postId,
    'author': author,
    'authorRole': authorRole,
    'body': body,
    'createdAt': createdAt,
    'likes': likes,
  };

  factory CommunityComment.fromJson(Map<String, dynamic> json) =>
      CommunityComment(
        id: (json['id'] as num?)?.toInt() ?? 0,
        postId: (json['postId'] as num?)?.toInt() ?? 0,
        author: (json['author'] as String?) ?? '匿名同事',
        authorRole: (json['authorRole'] as String?) ?? '社区成员',
        body: (json['body'] as String?) ?? '',
        createdAt: (json['createdAt'] as String?) ?? '刚刚',
        likes: (json['likes'] as num?)?.toInt() ?? 0,
      );
}

@immutable
class CommunityDraft {
  const CommunityDraft({
    required this.id,
    required this.channelKey,
    required this.type,
    required this.title,
    required this.body,
    required this.tags,
    required this.updatedAt,
  });

  final String id;
  final String channelKey;
  final PostType type;
  final String title;
  final String body;
  final String tags;
  final String updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'channelKey': channelKey,
    'type': type.name,
    'title': title,
    'body': body,
    'tags': tags,
    'updatedAt': updatedAt,
  };

  factory CommunityDraft.fromJson(Map<String, dynamic> json) => CommunityDraft(
    id: (json['id'] as String?) ?? '',
    channelKey: (json['channelKey'] as String?) ?? 'ai-learning',
    type: (json['type'] as String?) == 'video'
        ? PostType.video
        : PostType.article,
    title: (json['title'] as String?) ?? '',
    body: (json['body'] as String?) ?? '',
    tags: (json['tags'] as String?) ?? '',
    updatedAt: (json['updatedAt'] as String?) ?? '刚刚',
  );
}

@immutable
class TrendingEntry {
  const TrendingEntry({
    required this.rank,
    required this.postId,
    required this.title,
    required this.channelLabel,
    required this.participants,
    required this.heatTag,
    required this.publishedAt,
  });

  final int rank;
  final int postId;
  final String title;
  final String channelLabel;
  final int participants;
  final String heatTag;
  final String publishedAt;
}

@immutable
class CommunityLiveSession {
  const CommunityLiveSession({
    required this.id,
    required this.title,
    required this.host,
    required this.channelLabel,
    required this.startsAt,
    required this.viewers,
    required this.state,
    this.replayPostId,
    this.coverAsset,
  });

  final int id;
  final String title;
  final String host;
  final String channelLabel;
  final String startsAt;
  final int viewers;
  final LiveState state;
  final int? replayPostId;
  final String? coverAsset;
}

@immutable
class CommunityMessageItem {
  const CommunityMessageItem({
    required this.id,
    required this.category,
    required this.actor,
    required this.title,
    required this.snippet,
    required this.timeLabel,
    required this.unread,
    this.targetPostId,
    this.targetOpsTab,
  });

  final String id;
  final MessageCategory category;
  final String actor;
  final String title;
  final String snippet;
  final String timeLabel;
  final bool unread;
  final int? targetPostId;
  final String? targetOpsTab;

  CommunityMessageItem copyWith({bool? unread}) => CommunityMessageItem(
    id: id,
    category: category,
    actor: actor,
    title: title,
    snippet: snippet,
    timeLabel: timeLabel,
    unread: unread ?? this.unread,
    targetPostId: targetPostId,
    targetOpsTab: targetOpsTab,
  );
}

// ============================================================================
// Operations Analytics Models (Full larger simulated dataset)
// ============================================================================

@immutable
class OpsKpiMetric {
  const OpsKpiMetric({
    required this.key,
    required this.label,
    required this.valueText,
    required this.deltaRate,
    required this.sparkline,
    required this.unit,
    this.isPrimary = false,
  });

  final String key;
  final String label;
  final String valueText;
  final double deltaRate; // +0.124 means +12.4%
  final List<double> sparkline;
  final String unit;
  final bool isPrimary;
}

@immutable
class OpsTrendPoint {
  const OpsTrendPoint({
    required this.label,
    required this.pv,
    required this.previousYearPv,
    required this.uv,
    required this.creators,
    required this.commenters,
    required this.interactionRate,
  });

  final String label;
  final double pv;
  final double previousYearPv;
  final double uv;
  final int creators;
  final int commenters;
  final double interactionRate;
}

@immutable
class OpsManagedChannel {
  const OpsManagedChannel({
    required this.channelId,
    required this.channelKey,
    required this.name,
    required this.department,
    required this.pv,
    required this.targetPv,
    required this.momDelta,
    required this.selfDistributionShare,
    required this.ctr,
    required this.healthScore,
    required this.contentCount,
    required this.activeCreators,
    required this.diagnosis,
    required this.dimensionScores,
    required this.topAccounts,
  });

  final int channelId;
  final String channelKey;
  final String name;
  final String department;
  final int pv;
  final int targetPv;
  final double momDelta;
  final double selfDistributionShare; // 0..1
  final double ctr; // 0..1
  final double healthScore; // 0..100
  final int contentCount;
  final int activeCreators;
  final String diagnosis;
  final List<double> dimensionScores; // 规模/增长/互动/自主分发 0..100
  final List<OpsAccountDrill> topAccounts;

  double get targetCompletion => targetPv <= 0 ? 0 : (pv / targetPv);

  OpsManagedChannel copyWith({String? department, int? targetPv}) =>
      OpsManagedChannel(
        channelId: channelId,
        channelKey: channelKey,
        name: name,
        department: department ?? this.department,
        pv: pv,
        targetPv: targetPv ?? this.targetPv,
        momDelta: momDelta,
        selfDistributionShare: selfDistributionShare,
        ctr: ctr,
        healthScore: healthScore,
        contentCount: contentCount,
        activeCreators: activeCreators,
        diagnosis: diagnosis,
        dimensionScores: dimensionScores,
        topAccounts: topAccounts,
      );
}

@immutable
class OpsAccountDrill {
  const OpsAccountDrill({
    required this.accountName,
    required this.bloggerName,
    required this.pv,
    required this.interactions,
    required this.topTitle,
    required this.selfShare,
  });

  final String accountName;
  final String bloggerName;
  final int pv;
  final int interactions;
  final String topTitle;
  final double selfShare;
}

@immutable
class OpsVisitFlowEdge {
  const OpsVisitFlowEdge({
    required this.entryLabel,
    required this.targetLabel,
    required this.visits,
    required this.shareOfEntry,
  });

  final String entryLabel;
  final String targetLabel;
  final int visits;
  final double shareOfEntry;
}

@immutable
class OpsCohortRow {
  const OpsCohortRow({
    required this.cohortLabel,
    required this.size,
    required this.retention, // W0..W6 values 0..1
  });

  final String cohortLabel;
  final int size;
  final List<double> retention;
}

@immutable
class OpsUser360 {
  const OpsUser360({
    required this.userId,
    required this.name,
    required this.department,
    required this.tier,
    required this.roleLabel,
    required this.totalPoints,
    required this.activePoints,
    required this.passivePoints,
    required this.reads90d,
    required this.posts90d,
    required this.comments90d,
    required this.weeklyActivity, // 12 weeks
    required this.favoriteChannels,
  });

  final int userId;
  final String name;
  final String department;
  final String tier; // 明星创作者 / 活跃贡献者 / 深度读者 / 潜水待激活
  final String roleLabel;
  final int totalPoints;
  final int activePoints;
  final int passivePoints;
  final int reads90d;
  final int posts90d;
  final int comments90d;
  final List<int> weeklyActivity;
  final List<String> favoriteChannels;
}

@immutable
class OpsAlertItem {
  const OpsAlertItem({
    required this.id,
    required this.severity, // HIGH / MEDIUM / INFO
    required this.channelName,
    required this.title,
    required this.metricDetail,
    required this.detectedAt,
    required this.status, // OPEN / ACK / RESOLVED
  });

  final int id;
  final String severity;
  final String channelName;
  final String title;
  final String metricDetail;
  final String detectedAt;
  final String status;

  OpsAlertItem copyWith({String? status}) => OpsAlertItem(
    id: id,
    severity: severity,
    channelName: channelName,
    title: title,
    metricDetail: metricDetail,
    detectedAt: detectedAt,
    status: status ?? this.status,
  );
}

@immutable
class OpsGrowthTask {
  const OpsGrowthTask({
    required this.id,
    required this.title,
    required this.taskType,
    required this.channelName,
    required this.owner,
    required this.status, // DOING / DONE / REVIEWED
    required this.dueDate,
    required this.baselineValue,
    required this.currentValue,
    required this.targetValue,
    required this.effectSeries,
    this.reviewSummary,
  });

  final int id;
  final String title;
  final String taskType;
  final String channelName;
  final String owner;
  final String status;
  final String dueDate;
  final double baselineValue;
  final double currentValue;
  final double targetValue;
  final List<double> effectSeries;
  final String? reviewSummary;

  double get progress {
    final span = targetValue - baselineValue;
    if (span <= 0) return 1.0;
    return ((currentValue - baselineValue) / span).clamp(0.0, 1.2);
  }

  OpsGrowthTask copyWith({String? status, String? reviewSummary}) =>
      OpsGrowthTask(
        id: id,
        title: title,
        taskType: taskType,
        channelName: channelName,
        owner: owner,
        status: status ?? this.status,
        dueDate: dueDate,
        baselineValue: baselineValue,
        currentValue: currentValue,
        targetValue: targetValue,
        effectSeries: effectSeries,
        reviewSummary: reviewSummary ?? this.reviewSummary,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'taskType': taskType,
    'channelName': channelName,
    'owner': owner,
    'status': status,
    'dueDate': dueDate,
    'baselineValue': baselineValue,
    'currentValue': currentValue,
    'targetValue': targetValue,
    'effectSeries': effectSeries,
    'reviewSummary': reviewSummary,
  };

  factory OpsGrowthTask.fromJson(Map<String, dynamic> json) => OpsGrowthTask(
    id: (json['id'] as num?)?.toInt() ?? 0,
    title: (json['title'] as String?) ?? '',
    taskType: (json['taskType'] as String?) ?? 'ENCOURAGE_POSTING',
    channelName: (json['channelName'] as String?) ?? 'AI学习',
    owner: (json['owner'] as String?) ?? '运营值班',
    status: (json['status'] as String?) ?? 'DOING',
    dueDate: (json['dueDate'] as String?) ?? '2026-12-20',
    baselineValue: (json['baselineValue'] as num?)?.toDouble() ?? 1000,
    currentValue: (json['currentValue'] as num?)?.toDouble() ?? 1120,
    targetValue: (json['targetValue'] as num?)?.toDouble() ?? 1500,
    effectSeries:
        (json['effectSeries'] as List<dynamic>?)
            ?.map((e) => (e as num).toDouble())
            .toList() ??
        const [1000, 1050, 1090, 1120],
    reviewSummary: json['reviewSummary'] as String?,
  );
}

@immutable
class OpsKolEntry {
  const OpsKolEntry({
    required this.rank,
    required this.name,
    required this.department,
    required this.tier, // 明星 / 稳定 / 预警
    required this.channelLabel,
    required this.activePoints,
    required this.passivePoints,
    required this.monthlyPv,
    required this.trendDelta,
  });

  final int rank;
  final String name;
  final String department;
  final String tier;
  final String channelLabel;
  final int activePoints;
  final int passivePoints;
  final int monthlyPv;
  final double trendDelta;

  int get totalPoints => activePoints + passivePoints;
}

@immutable
class OpsSimulationBatch {
  const OpsSimulationBatch({
    required this.id,
    required this.name,
    required this.dateRange,
    required this.members,
    required this.contents,
    required this.pvMultiplier,
    required this.summary,
  });

  final String id;
  final String name;
  final String dateRange;
  final int members;
  final int contents;
  final double pvMultiplier;
  final String summary;
}

/// Lightweight per-post engagement record parsed from the bundled real
/// community snapshot (`assets/community_data/<channel>.json`). Keeps the raw
/// ISO `publishedAt` (with year) so operations analytics can build exact
/// day windows.
@immutable
class OpsPostStat {
  const OpsPostStat({
    required this.channelKey,
    required this.publishedAt,
    required this.views,
    required this.likes,
    required this.replies,
    this.title = '',
  });

  factory OpsPostStat.fromJson(String channelKey, Map<String, dynamic> json) =>
      OpsPostStat(
        channelKey: channelKey,
        publishedAt: (json['publishedAt'] as String?) ?? '',
        views: (json['views'] as num?)?.toInt() ?? 0,
        likes: (json['likes'] as num?)?.toInt() ?? 0,
        replies: (json['replies'] as num?)?.toInt() ?? 0,
        title: (json['title'] as String?) ?? '',
      );

  final String channelKey;

  /// Raw ISO timestamp, e.g. `2026-12-07T14:39:00`.
  final String publishedAt;
  final int views;
  final int likes;
  final int replies;
  final String title;
}
