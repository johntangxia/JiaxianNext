import '../../data/jiaxian_models.dart';

/// Pure, unit-testable operations analytics for「小稼」(phase 1 of the
/// multi-agent architecture).
///
/// 小稼 is the orchestrator. Each domain channel has a sub-agent named after the
/// channel, but on mobile those sub-agents are never rendered as UI entities:
/// 小稼 only *mentions* that it would dispatch them; the collaboration demo
/// lives in the Web「多智能体协同沙盘」.
///
/// Everything here is grounded in the bundled real snapshot
/// (`assets/community_data/*.json`, `ops_snapshot.json`).

/// High-level intent of a user prompt sent to 小稼.
enum XiaoJiaIntent {
  draft,
  opsBoardExplain,
  channelAnomaly,
  allChannelBrief,
  weeklyReport,
  opsDiagnosis,
  compare,
  morningBrief,
  general,
}

/// Routes a prompt to one of 小稼's scenarios (order matters).
XiaoJiaIntent classifyXiaoJiaIntent(String prompt) {
  final p = prompt.trim();
  final lower = p.toLowerCase();
  bool has(String s) => p.contains(s);

  if (has('成稿') || has('草稿') || has('笔记') || has('写一篇')) {
    return XiaoJiaIntent.draft;
  }
  if (has('解读') &&
      (has('看板') || has('当前页') || has('这页') || has('页面') || has('大盘'))) {
    return XiaoJiaIntent.opsBoardExplain;
  }
  if (has('频道异常') ||
      has('诊断频道') ||
      (has('频道') && (has('异动') || has('下滑') || has('掉量')))) {
    return XiaoJiaIntent.channelAnomaly;
  }
  if ((has('全频道') && (has('晨报') || has('简报') || has('涨跌'))) || has('涨跌榜')) {
    return XiaoJiaIntent.allChannelBrief;
  }
  if (has('周报') || has('经营')) return XiaoJiaIntent.weeklyReport;
  if (has('增长任务') || has('起草') || has('诊断') || has('预警') || has('无线')) {
    return XiaoJiaIntent.opsDiagnosis;
  }
  if (has('对比') || has('收藏') || lower.contains('agent')) {
    return XiaoJiaIntent.compare;
  }
  if (has('晨报') || has('简报')) return XiaoJiaIntent.morningBrief;
  return XiaoJiaIntent.general;
}

/// One of the 6 tabs of the mobile operations cockpit.
class OpsTabInfo {
  const OpsTabInfo(this.id, this.title);
  final String id;
  final String title;
}

/// A quick ops skill chip shown in the workbench while an ops context is active.
class OpsQuickSkill {
  const OpsQuickSkill({
    required this.id,
    required this.label,
    required this.prompt,
    required this.description,
  });
  final String id;
  final String label;
  final String prompt;
  final String description;
}

/// Per-channel comparison of two equal-length windows.
class ChannelWindowStat {
  const ChannelWindowStat({
    required this.key,
    required this.label,
    required this.district,
    required this.posts,
    required this.totalViews,
    required this.totalLikes,
    required this.totalReplies,
    required this.earlyPosts,
    required this.earlyViews,
    required this.latePosts,
    required this.lateViews,
    required this.lateSilentDays,
  });

  final String key;
  final String label;
  final String district;
  final int posts;
  final int totalViews;
  final int totalLikes;
  final int totalReplies;
  final int earlyPosts;
  final int earlyViews;
  final int latePosts;
  final int lateViews;

  /// Days inside the late window without any new post.
  final int lateSilentDays;

  int get deltaViews => lateViews - earlyViews;

  /// Percentage change late vs early, rounded to 1 decimal (0 if no baseline).
  double get changePct => earlyViews == 0
      ? 0
      : ((lateViews - earlyViews) / earlyViews * 1000).round() / 10;
}

/// Result of the two-window computation across all channels.
class OpsChannelWindowReport {
  OpsChannelWindowReport({
    required this.earlyStart,
    required this.earlyEnd,
    required this.lateStart,
    required this.lateEnd,
    required this.halfDays,
    required List<ChannelWindowStat> channels,
  }) : channels = List.unmodifiable(
         [...channels]..sort((a, b) {
           final c = a.changePct.compareTo(b.changePct);
           return c != 0 ? c : a.deltaViews.compareTo(b.deltaViews);
         }),
       );

  final DateTime earlyStart;
  final DateTime earlyEnd;
  final DateTime lateStart;
  final DateTime lateEnd;
  final int halfDays;

  /// Sorted ascending by [ChannelWindowStat.changePct] (largest drop first).
  final List<ChannelWindowStat> channels;

  ChannelWindowStat get largestDrop => channels.first;
  ChannelWindowStat get biggestRiser => channels.last;

  /// Same-district peer with the next-largest drop after [largestDrop].
  ChannelWindowStat? get peerDrop {
    final lead = largestDrop;
    for (final c in channels) {
      if (c.key != lead.key && c.district == lead.district) return c;
    }
    return null;
  }

  List<ChannelWindowStat> topFallers(int n) => channels.take(n).toList();
  List<ChannelWindowStat> topRisers(int n) =>
      channels.reversed.take(n).toList();

  int get earlyTotalViews => channels.fold(0, (s, c) => s + c.earlyViews);
  int get lateTotalViews => channels.fold(0, (s, c) => s + c.lateViews);
  double get totalChangePct => earlyTotalViews == 0
      ? 0
      : ((lateTotalViews - earlyTotalViews) / earlyTotalViews * 1000).round() /
            10;

  String get earlyLabel =>
      '${XiaoJiaOpsInsights.md(earlyStart)}~${XiaoJiaOpsInsights.md(earlyEnd)}';
  String get lateLabel =>
      '${XiaoJiaOpsInsights.md(lateStart)}~${XiaoJiaOpsInsights.md(lateEnd)}';
}

/// Facts the board explanations draw from (filled from [JiaxianStore]).
class OpsBoardFacts {
  const OpsBoardFacts({
    this.totals = const {},
    this.visits = const [],
    this.kolTop = const [],
    this.usersTop = const [],
    this.openAlertCount = 0,
    this.openAlertChannels = const [],
    this.doingTaskCount = 0,
    this.totalTaskCount = 0,
    this.batchName = '',
  });

  /// `ops_snapshot.totals` (pv, uv, contents, realStories, likes, comments, employees).
  final Map<String, dynamic> totals;

  /// `ops_snapshot.visitFlow.visits` ({path: [...], count}).
  final List<Map<String, dynamic>> visits;
  final List<Map<String, dynamic>> kolTop;
  final List<Map<String, dynamic>> usersTop;
  final int openAlertCount;
  final List<String> openAlertChannels;
  final int doingTaskCount;
  final int totalTaskCount;
  final String batchName;

  int total(String key) => (totals[key] as num?)?.toInt() ?? 0;
  bool get hasSnapshot => totals.isNotEmpty;
}

class XiaoJiaOpsInsights {
  XiaoJiaOpsInsights._();

  static const List<OpsTabInfo> tabs = [
    OpsTabInfo('management', '管理者看板'),
    OpsTabInfo('overview', '总览趋势'),
    OpsTabInfo('visit-flow', '访问流向'),
    OpsTabInfo('channels', '频道与竞赛'),
    OpsTabInfo('people', '人群360'),
    OpsTabInfo('growth', '增长与KOL'),
  ];

  static String tabTitle(String? id) {
    for (final t in tabs) {
      if (t.id == id) return t.title;
    }
    return tabs.first.title;
  }

  static const List<OpsQuickSkill> opsSkills = [
    OpsQuickSkill(
      id: 'ops-explain',
      label: '解读当前看板',
      prompt: '解读当前看板',
      description: '按你正在看的运营页签，用真实快照数据讲清楚关键数字与含义',
    ),
    OpsQuickSkill(
      id: 'ops-anomaly',
      label: '诊断频道异常',
      prompt: '诊断频道异常：对比全部频道前后两个等长窗口的浏览量',
      description: '找出跌幅最大的频道与同片区次跌频道、最大涨幅频道，并起草增长任务',
    ),
    OpsQuickSkill(
      id: 'ops-brief',
      label: '全频道晨报',
      prompt: '生成全频道晨报：各频道浏览涨跌 Top 3',
      description: '全部领域频道浏览涨跌 Top 3 与全站走势，一屏看完',
    ),
    OpsQuickSkill(
      id: 'ops-weekly',
      label: '生成运营周报',
      prompt: '生成运营周报并归档到产物库',
      description: '核心 KPI + 频道健康榜 + 真实浏览涨跌，一键归档',
    ),
  ];

  /// Chinese labels of the domain channels (bundled asset keys).
  static const Map<String, String> channelLabels = {
    'compute': '计算',
    'devices': '终端',
    'wireless': '无线',
    'cloud-core': '云核',
    'storage': '存储',
    'semiconductor': '半导体',
    'datacom': '数通',
    'optical': '光',
    'cloud': '华为云',
    'adn': 'ADN',
    'ai-research': 'AI研发',
    'ai-learning': 'AI学习',
    'smart-car': '智能汽车',
    'energy': '能源',
    'service-software': '服务软件',
    'delivery': '交付服务',
    'strategy': '战略',
    'supply-chain': '供应链',
    'manufacturing': '制造',
    'ip': '知识产权',
    'quality': '质量',
    '2012': '2012',
    'overseas': '海外研究所',
  };

  /// District grouping of channels.
  static const Map<String, List<String>> districts = {
    'ICT基础设施': [
      'compute',
      'storage',
      'datacom',
      'optical',
      'wireless',
      'cloud-core',
      'adn',
    ],
    '云与AI': ['cloud', 'ai-research', 'ai-learning'],
    '终端与汽车': ['devices', 'smart-car', 'semiconductor'],
    '能源与制造': ['energy', 'manufacturing', 'supply-chain', 'quality'],
    '服务与交付': ['service-software', 'delivery'],
    '战略与研究': ['strategy', 'ip', '2012', 'overseas'],
  };

  static String labelOf(String key) => channelLabels[key] ?? key;

  static String districtOf(String key) {
    for (final e in districts.entries) {
      if (e.value.contains(key)) return e.key;
    }
    return '其他';
  }

  static DateTime? _day(String iso) {
    if (iso.length < 10) return null;
    final y = int.tryParse(iso.substring(0, 4));
    final m = int.tryParse(iso.substring(5, 7));
    final d = int.tryParse(iso.substring(8, 10));
    if (y == null || m == null || d == null) return null;
    return DateTime.utc(y, m, d);
  }

  static String md(DateTime d) =>
      '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String fmtInt(int v) {
    final neg = v < 0;
    final s = v.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return neg ? '-$buf' : buf.toString();
  }

  static String fmtPct(double v) =>
      '${v > 0 ? '+' : ''}${v.toStringAsFixed(1)}%';

  /// Two equal-length windows ending at the latest publish day:
  /// span = days between first and last publish day (inclusive),
  /// N = floor(span / 2); late = last N days, early = the preceding N days.
  /// Window views = cumulative views of posts *published* in the window.
  static OpsChannelWindowReport? computeChannelWindows(
    Iterable<OpsPostStat> stats,
  ) {
    final byChannel = <String, List<(DateTime, OpsPostStat)>>{};
    for (final s in stats) {
      final d = _day(s.publishedAt);
      if (d == null) continue;
      byChannel.putIfAbsent(s.channelKey, () => []).add((d, s));
    }
    if (byChannel.isEmpty) return null;
    final allDays = [
      for (final list in byChannel.values)
        for (final e in list) e.$1,
    ]..sort();
    final first = allDays.first;
    final last = allDays.last;
    final span = last.difference(first).inDays + 1;
    final half = span ~/ 2;
    if (half < 1) return null;
    final lateStart = last.subtract(Duration(days: half - 1));
    final earlyEnd = lateStart.subtract(const Duration(days: 1));
    final earlyStart = earlyEnd.subtract(Duration(days: half - 1));

    final out = <ChannelWindowStat>[];
    byChannel.forEach((key, list) {
      var earlyPosts = 0, earlyViews = 0, latePosts = 0, lateViews = 0;
      var views = 0, likes = 0, replies = 0;
      final lateDays = <DateTime>{};
      for (final (d, s) in list) {
        views += s.views;
        likes += s.likes;
        replies += s.replies;
        if (!d.isBefore(lateStart)) {
          latePosts++;
          lateViews += s.views;
          lateDays.add(d);
        } else if (!d.isBefore(earlyStart) && !d.isAfter(earlyEnd)) {
          earlyPosts++;
          earlyViews += s.views;
        }
      }
      out.add(
        ChannelWindowStat(
          key: key,
          label: labelOf(key),
          district: districtOf(key),
          posts: list.length,
          totalViews: views,
          totalLikes: likes,
          totalReplies: replies,
          earlyPosts: earlyPosts,
          earlyViews: earlyViews,
          latePosts: latePosts,
          lateViews: lateViews,
          lateSilentDays: half - lateDays.length,
        ),
      );
    });
    return OpsChannelWindowReport(
      earlyStart: earlyStart,
      earlyEnd: earlyEnd,
      lateStart: lateStart,
      lateEnd: last,
      halfDays: half,
      channels: out,
    );
  }

  static String _windowNote(OpsChannelWindowReport r) =>
      '口径：对比前窗口 ${r.earlyLabel} 与后窗口 ${r.lateLabel}（各 ${r.halfDays} 天，截止最新发布日）内发布帖子的累计浏览量。';

  static String _line(ChannelWindowStat c) =>
      '${c.label}（${c.district}）${fmtInt(c.earlyViews)} → ${fmtInt(c.lateViews)}，**${fmtPct(c.changePct)}**';

  static const String _noData = '离线真实快照尚未加载完成（assets/community_data），请稍后再试一次。';

  /// 「诊断频道异常」text.
  static String channelAnomalyText(OpsChannelWindowReport? r) {
    if (r == null || r.channels.isEmpty) return _noData;
    final drop = r.largestDrop;
    final peer = r.peerDrop;
    final riser = r.biggestRiser;
    final b = StringBuffer()
      ..writeln('已完成 ${r.channels.length} 个领域频道真实浏览量的双窗口对比：')
      ..writeln(_windowNote(r))
      ..writeln()
      ..writeln('**核心发现**：')
      ..writeln(
        '• 跌幅最大：${_line(drop)}'
        '${drop.lateSilentDays > 0 ? '；后窗口有 ${drop.lateSilentDays} 天无新帖' : ''}',
      );
    if (peer != null) {
      b.writeln('• 同片区次跌：${_line(peer)}');
    }
    b
      ..writeln('• 涨幅最大：${_line(riser)}')
      ..writeln(
        '• 全站：${fmtInt(r.earlyTotalViews)} → ${fmtInt(r.lateTotalViews)}（${fmtPct(r.totalChangePct)}）',
      )
      ..writeln()
      ..writeln(
        '**小稼的编排**：我会调度「${drop.label}」'
        '${peer != null ? '与「${peer.label}」' : ''}频道子智能体做联合诊断'
        '（内容供给、发帖节奏、${drop.district}片区读者流向），'
        '并请「${riser.label}」频道子智能体分享拉升做法。'
        '完整协同过程可在 Web 端「多智能体协同沙盘」查看，移动端由我统一汇报结论。',
      )
      ..writeln()
      ..write(
        '**建议闭环**：已为你起草「${drop.label}」频道浏览回升约稿任务审核卡，'
        '目标是把后窗口浏览拉回前窗口的 ${fmtInt(drop.earlyViews)}；批准后写入「增长与KOL」任务列表。',
      );
    return b.toString();
  }

  /// 「全频道晨报」text.
  static String allChannelBriefText(OpsChannelWindowReport? r) {
    if (r == null || r.channels.isEmpty) return _noData;
    final b = StringBuffer()
      ..writeln('☀️ **全频道晨报**（${r.channels.length} 个领域频道）')
      ..writeln(_windowNote(r))
      ..writeln()
      ..writeln('📈 **上涨 Top 3**');
    var i = 1;
    for (final c in r.topRisers(3)) {
      b.writeln('$i. ${_line(c)}');
      i++;
    }
    b
      ..writeln()
      ..writeln('📉 **下滑 Top 3**');
    i = 1;
    for (final c in r.topFallers(3)) {
      b.writeln('$i. ${_line(c)}');
      i++;
    }
    b
      ..writeln()
      ..write(
        '🌐 全站：${fmtInt(r.earlyTotalViews)} → ${fmtInt(r.lateTotalViews)}（${fmtPct(r.totalChangePct)}）。'
        '需要的话我可以继续「诊断频道异常」，调度下滑频道的子智能体做联合归因。',
      );
    return b.toString();
  }

  /// Extra section appended to the weekly report.
  static String weeklyOpsSection(
    OpsChannelWindowReport? r, {
    String? tabTitle,
  }) {
    if (r == null || r.channels.isEmpty) return '';
    final risers = r
        .topRisers(3)
        .map((c) => '${c.label} ${fmtPct(c.changePct)}')
        .join('、');
    final fallers = r
        .topFallers(3)
        .map((c) => '${c.label} ${fmtPct(c.changePct)}')
        .join('、');
    return '\n\n**4. 频道真实浏览涨跌（${r.earlyLabel} vs ${r.lateLabel}）**\n'
        '• 全站：${fmtInt(r.earlyTotalViews)} → ${fmtInt(r.lateTotalViews)}（${fmtPct(r.totalChangePct)}）\n'
        '• 上涨 Top 3：$risers\n'
        '• 下滑 Top 3：$fallers'
        '${tabTitle != null ? '\n• 生成自运营分析平台「$tabTitle」页签上下文' : ''}';
  }

  // ---------------------------------------------------------------------------
  // 「解读当前看板」
  // ---------------------------------------------------------------------------

  static const Map<String, String> _entryLabels = {
    'app': 'App',
    'direct': '直接访问',
    'otherSite': '外站引流',
    'public': '公网',
    'voice': '心声',
    'w3': 'W3 门户',
    'w3search': 'W3 搜索',
    'welink': 'WeLink',
  };

  static const Set<String> _interactionNodes = {
    'like',
    'comment',
    'share',
    'favorite',
    'follow',
    'followAccount',
    'reserve',
  };

  static List<String> _path(Map<String, dynamic> v) =>
      (v['path'] as List<dynamic>? ?? const []).whereType<String>().toList();
  static int _count(Map<String, dynamic> v) =>
      (v['count'] as num?)?.toInt() ?? 0;

  /// Tab-specific explanation of the current ops board.
  static String explainBoard(
    String? tabId,
    OpsBoardFacts f, {
    OpsChannelWindowReport? windows,
  }) {
    final id = tabs.any((t) => t.id == tabId) ? tabId! : 'management';
    final title = tabTitle(id);
    if (!f.hasSnapshot && windows == null) {
      return '「$title」解读：$_noData';
    }
    final body = switch (id) {
      'overview' => _explainOverview(f, windows),
      'visit-flow' => _explainVisitFlow(f),
      'channels' => _explainChannels(windows),
      'people' => _explainPeople(f),
      'growth' => _explainGrowth(f, windows),
      _ => _explainManagement(f, windows),
    };
    return '📊 **「$title」看板解读**（基于离线真实快照）\n\n$body';
  }

  static String _explainManagement(OpsBoardFacts f, OpsChannelWindowReport? w) {
    final pv = f.total('pv'), uv = f.total('uv');
    final contents = f.total('contents'), stories = f.total('realStories');
    final likes = f.total('likes'), comments = f.total('comments');
    final b = StringBuffer()
      ..writeln(
        '**规模**：累计 PV ${fmtInt(pv)}、UV ${fmtInt(uv)}，'
        '内容 ${fmtInt(contents)} 篇（其中真实故事 ${fmtInt(stories)} 篇）。',
      )
      ..writeln(
        '**互动**：点赞 ${fmtInt(likes)}、评论 ${fmtInt(comments)}，'
        '篇均 ${contents == 0 ? '0' : (likes / contents).toStringAsFixed(1)} 赞 / '
        '${contents == 0 ? '0' : (comments / contents).toStringAsFixed(1)} 评。',
      )
      ..writeln(
        '**待处置**：${f.openAlertCount} 条告警'
        '${f.openAlertChannels.isNotEmpty ? '（${f.openAlertChannels.join('、')}）' : ''}，'
        '${f.doingTaskCount} 个增长任务进行中（共 ${f.totalTaskCount} 个）。',
      );
    if (w != null && w.channels.isNotEmpty) {
      b.writeln(
        '**近期动向**：${w.lateLabel} 全站新帖浏览 ${fmtPct(w.totalChangePct)}；'
        '跌幅最大「${w.largestDrop.label}」${fmtPct(w.largestDrop.changePct)}，'
        '涨幅最大「${w.biggestRiser.label}」${fmtPct(w.biggestRiser.changePct)}。',
      );
    }
    b.write('👉 建议下一步：点「诊断频道异常」让我做归因并起草任务。');
    return b.toString();
  }

  static String _explainOverview(OpsBoardFacts f, OpsChannelWindowReport? w) {
    final pv = f.total('pv'), uv = f.total('uv');
    final likes = f.total('likes'), comments = f.total('comments');
    final employees = f.total('employees');
    final b = StringBuffer()
      ..writeln(
        '**访问深度**：PV ${fmtInt(pv)} / UV ${fmtInt(uv)}，'
        '人均 ${uv == 0 ? '0' : (pv / uv).toStringAsFixed(1)} 次浏览；'
        'UV 覆盖 ${employees == 0 ? '-' : '${(uv / employees * 100).toStringAsFixed(1)}%'} 的在册成员（${fmtInt(employees)} 人）。',
      )
      ..writeln(
        '**互动率**：每百次浏览 ${pv == 0 ? '0' : (likes / pv * 100).toStringAsFixed(1)} 个赞、'
        '${pv == 0 ? '0' : (comments / pv * 100).toStringAsFixed(1)} 条评论。',
      );
    if (w != null && w.channels.isNotEmpty) {
      b.writeln(
        '**趋势**：前窗口 ${w.earlyLabel} 新帖累计浏览 ${fmtInt(w.earlyTotalViews)}，'
        '后窗口 ${w.lateLabel} ${fmtInt(w.lateTotalViews)}（${fmtPct(w.totalChangePct)}）；'
        '上涨频道 ${w.channels.where((c) => c.changePct > 0).length} 个，'
        '下滑 ${w.channels.where((c) => c.changePct < 0).length} 个。',
      );
    }
    b.write(
      '说明：12 个月同比曲线为模拟批次口径（${f.batchName.isEmpty ? '默认大盘' : f.batchName}），以上数字来自真实快照。',
    );
    return b.toString();
  }

  static String _explainVisitFlow(OpsBoardFacts f) {
    if (f.visits.isEmpty) return '访问流向快照为空。';
    final sessions = f.visits.fold<int>(0, (s, v) => s + _count(v));
    final entries = <String, int>{};
    var interacted = 0, quickExit = 0, steps = 0;
    for (final v in f.visits) {
      final p = _path(v);
      final c = _count(v);
      if (p.isEmpty) continue;
      entries[p.first] = (entries[p.first] ?? 0) + c;
      steps += p.length * c;
      if (p.any(_interactionNodes.contains)) interacted += c;
      if (p.last == 'end' && p.length <= 3) quickExit += c;
    }
    final top = entries.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    String share(int n) =>
        sessions == 0 ? '0%' : '${(n / sessions * 100).toStringAsFixed(1)}%';
    final topText = top
        .take(3)
        .map(
          (e) =>
              '${_entryLabels[e.key] ?? e.key} ${e.value} 次（${share(e.value)}）',
        )
        .join('、');
    return '**规模**：${fmtInt(sessions)} 次访问会话、${f.visits.length} 条完整路径、${entries.length} 个入口，'
        '平均 ${sessions == 0 ? '0' : (steps / sessions).toStringAsFixed(1)} 步。\n'
        '**入口 Top 3**：$topText。\n'
        '**转化**：${share(interacted)} 的会话走到点赞/评论/分享/收藏/关注等互动节点；'
        '3 步内直接离开的仅 $quickExit 次。\n'
        '👉 解读：入口集中在${top.take(2).map((e) => _entryLabels[e.key] ?? e.key).join('与')}，'
        '提升频道页的推荐承接能进一步放大互动。';
  }

  static String _explainChannels(OpsChannelWindowReport? w) {
    if (w == null || w.channels.isEmpty) return _noData;
    final byViews = [...w.channels]
      ..sort((a, b) => b.totalViews.compareTo(a.totalViews));
    final districtAgg = <String, (int, int)>{};
    for (final c in w.channels) {
      final cur = districtAgg[c.district] ?? (0, 0);
      districtAgg[c.district] = (cur.$1 + c.earlyViews, cur.$2 + c.lateViews);
    }
    final districtText = districtAgg.entries
        .map((e) {
          final pct = e.value.$1 == 0
              ? 0.0
              : ((e.value.$2 - e.value.$1) / e.value.$1 * 1000).round() / 10;
          return '${e.key} ${fmtPct(pct)}';
        })
        .join('、');
    return '**规模榜**：${w.channels.length} 个领域频道，累计浏览前 3 为 '
        '${byViews.take(3).map((c) => '${c.label} ${fmtInt(c.totalViews)}').join('、')}。\n'
        '**竞赛动能**（${w.earlyLabel} vs ${w.lateLabel}）：领涨 '
        '${w.topRisers(3).map((c) => '${c.label} ${fmtPct(c.changePct)}').join('、')}；领跌 '
        '${w.topFallers(3).map((c) => '${c.label} ${fmtPct(c.changePct)}').join('、')}。\n'
        '**片区**：$districtText。\n'
        '👉 点「诊断频道异常」，我会调度领跌频道的子智能体做联合归因。';
  }

  static String _explainPeople(OpsBoardFacts f) {
    final employees = f.total('employees'), uv = f.total('uv');
    final users = f.usersTop;
    final depts = <String, int>{};
    for (final u in users) {
      final d = (u['dept'] as String?) ?? '其他';
      depts[d] = (depts[d] ?? 0) + 1;
    }
    final deptTop = depts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top3 = users
        .take(3)
        .map(
          (u) =>
              '${u['name']}（${u['dept']} · ${fmtInt((u['points'] as num?)?.toInt() ?? 0)} 分）',
        )
        .join('、');
    return '**覆盖**：在册成员 ${fmtInt(employees)} 人，访问 UV ${fmtInt(uv)}'
        '${employees == 0 ? '' : '（覆盖 ${(uv / employees * 100).toStringAsFixed(1)}%）'}。\n'
        '**积分 Top 3**：${top3.isEmpty ? '暂无' : top3}。\n'
        '**活跃部门**：积分前 ${users.length} 名中 '
        '${deptTop.take(3).map((e) => '${e.key} ${e.value} 人').join('、')}。\n'
        '👉 解读：头部活跃集中在少数部门，可让这些成员带动下滑频道的约稿与互动。';
  }

  static String _explainGrowth(OpsBoardFacts f, OpsChannelWindowReport? w) {
    final kols = f.kolTop;
    final segs = <String, int>{};
    var churn = 0;
    for (final k in kols) {
      final s = (k['segment'] as String?) ?? 'STEADY';
      segs[s] = (segs[s] ?? 0) + 1;
      if (k['churnAlert'] == true) churn++;
    }
    final top3 = kols
        .take(3)
        .map(
          (k) =>
              '${k['name']}（${k['dept']} · ${fmtInt((k['points'] as num?)?.toInt() ?? 0)} 分）',
        )
        .join('、');
    final b = StringBuffer()
      ..writeln(
        '**KOL 榜**：Top ${kols.length}，前 3 为 ${top3.isEmpty ? '暂无' : top3}；'
        '明星 KOL ${segs['STAR_KOL'] ?? 0} 人、稳定贡献 ${segs['STEADY'] ?? 0} 人，流失预警 $churn 人。',
      )
      ..writeln(
        '**告警与任务**：${f.openAlertCount} 条待处理告警，'
        '${f.doingTaskCount}/${f.totalTaskCount} 个增长任务进行中。',
      );
    if (w != null && w.channels.isNotEmpty) {
      final drop = w.largestDrop;
      final kol = kols.where((k) => k['dept'] == drop.label).toList();
      b.writeln(
        '**联动建议**：「${drop.label}」近期浏览 ${fmtPct(drop.changePct)}，'
        '${kol.isNotEmpty ? '可邀请同部门 KOL ${kol.first['name']} 参与约稿' : '榜单暂无同部门 KOL，建议跨片区邀请明星 KOL 约稿'}。',
      );
    }
    b.write('👉 需要的话我可以直接起草增长任务，由你审核批准。');
    return b.toString();
  }
}
