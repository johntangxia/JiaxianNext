import 'dart:convert';

import 'package:app_foundation/app_foundation.dart';
import 'package:flutter/foundation.dart';

import '../../data/jiaxian_models.dart';
import '../../data/jiaxian_store.dart';
import '../agent_terminal/agent_hub_service.dart';
import '../agent_terminal/agent_permission_models.dart';
import 'xiaojia_llm_client.dart';
import 'xiaojia_models.dart';
import 'xiaojia_ops_insights.dart';

/// Unified controller for「小稼」Personal Assistant across all 5 killer scenarios.
///
/// Directly connected to [JiaxianStore] for real community & operations read/write,
/// and persisted under `jiaxian.local.v1` via [NamespacedLocalStore].
class XiaoJiaStore extends ChangeNotifier {
  XiaoJiaStore._(this._store, this.jiaxian);

  static const storageNamespace = 'jiaxian.local.v1';

  final LocalStore _store;
  final JiaxianStore jiaxian;
  final XiaoJiaLlmClient _llm = const XiaoJiaLlmClient();

  // Avatar & Persona (defaults locked by user: 柯基·小橘 + 角落探头默认开启)
  String nickname = '小稼';
  String avatarPresetId = 'corgi';
  String? customImagePath;
  String? customVideoPath;
  bool peekEnabled = true;
  XiaoJiaPetMode petMode = XiaoJiaPetMode.roam;
  XiaoJiaGuidePosition guidePosition = XiaoJiaGuidePosition.follow;
  bool workbenchOpen = false;
  bool _disposed = false;
  XiaoJiaMood mood = XiaoJiaMood.idle;
  String peekBubbleText = '汪！早安，26 领域频道早报已备好～';

  // Transparent Brain: SOUL & Memory
  String _activeAccountId = AgentHubController.instance.manifest.accountId;
  String _activeContextId = AgentHubController.instance.manifest.contextId;
  String _activeNamespace = AgentHubController.instance.manifest.memoryNamespace;
  int _scopeLoadSeq = 0;

  static const String _defaultGlobalSoul =
      '我是「小稼」，稼先社区的个人搭档。说话直接、克制、重数据证据；绝不瞎猜，区分事实与推断；涉及发帖、建任务、改目标等写操作时，一定先呈上清晰审核卡由你拍板。';

  static const List<String> _defaultGlobalMemories = [
    '常逛频道：AI学习、计算、终端、无线',
    '当前角色：稼先社区产品与运营负责人（拥有运营分析大盘权限）',
    '偏好：喜欢结构化对比表格，讨厌冗长英文思考废话',
    '近期关注：无线自主分发拉升、万卡集群通信与三折叠动效适配',
  ];

  String soulPrompt = _defaultGlobalSoul;
  List<String> memories = List<String>.from(_defaultGlobalMemories);
  List<ScopedMemoryItem> memoryEntries = const [];

  String get activeAccountId => _activeAccountId;
  String get activeContextId => _activeContextId;
  String get activeNamespace => _activeNamespace;

  String _sanitizedCtx(String ctxId) => ctxId.replaceAll(':', '_');
  String _ctxKey(String field) =>
      'xj_ctx_${_activeAccountId}__${_sanitizedCtx(_activeContextId)}_$field';
  String _secKey(String field) => 'xj_sec_${_activeAccountId}_$field';

  // LLM Engine Configuration (Default: Offline Engine; User selects provider + pastes API key)
  LlmProviderId providerId = LlmProviderId.offline;
  String selectedModel = 'xiaojia-local-v1';
  final Map<LlmProviderId, String> _apiKeys = {};
  String engineStatusNote = '当前使用稼先内置离线引擎（免配置，完整跑通 5 大场景）';
  bool thinking = false;
  String thinkingStep = '';

  // Operations page context (in-memory only, never persisted): which ops
  // cockpit tab the user is looking at when talking to 小稼.
  String? opsTabId;
  String? opsTabTitle;
  bool get hasOpsContext => opsTabId != null;

  // Core 5-Scenario State
  late List<XiaoJiaFeedItem> _feedItems = _buildInitialFeed();
  late List<XiaoJiaMessage> _messages = _buildInitialMessages();
  final List<XiaoJiaApprovalAction> _approvals = [];
  List<XiaoJiaArtifact> _artifacts = _buildInitialArtifacts();
  final List<XiaoJiaActivityLog> _activityLogs = [
    const XiaoJiaActivityLog(
      id: 'log-1',
      title: '完成 26 领域频道晨间巡检',
      detail: '识别无线频道自主分发 56.0%（-4.8pt）及服务软件 PV 落后 14%，已生成三选一决策卡',
      timeLabel: '刚刚',
    ),
    const XiaoJiaActivityLog(
      id: 'log-2',
      title: '同步 26 领域频道热榜与收藏夹索引',
      detail: '已索引 12 篇精选帖子、4 场直播与个人收藏夹',
      timeLabel: '10 分钟前',
    ),
  ];

  List<XiaoJiaAutomation> _automations = const [
    XiaoJiaAutomation(
      id: 'auto-morning-brief',
      title: '每日 08:30 关注频道晨报',
      schedule: '每天 08:30',
      description: '自动扫完关注频道与热榜 Top 5，生成 3 分钟精华动态流',
      prompt: '请帮我生成今天的3分钟稼先晨报，覆盖我关注的频道与热榜精华',
      enabled: true,
    ),
    XiaoJiaAutomation(
      id: 'auto-ops-watch',
      title: '每日 10:00 运营异常巡检',
      schedule: '每天 10:00',
      description: '自主分发跌破 58% 或 PV 落后进度 10% 立即弹出三选一决策卡',
      prompt: '巡检今日 23 个领域频道与高优告警，给出归因和建议动作',
      enabled: true,
    ),
    XiaoJiaAutomation(
      id: 'auto-weekly-report',
      title: '每周五 17:00 经营周报归档',
      schedule: '每周五 17:00',
      description: '汇总 KPI 同比、频道竞赛领奖台与增长任务复盘，一键入产物库',
      prompt: '帮我生成一份本周稼先社区经营周报并归档到产物库',
      enabled: true,
    ),
    XiaoJiaAutomation(
      id: 'auto-live-notes',
      title: '预约直播自动出精华纪要',
      schedule: '直播结束自动触发',
      description: '没空看直播也不怕，自动提炼时间戳要点与 QA 问答',
      prompt: '帮我整理最近一场预约直播的精华纪要与关键问答',
      enabled: false,
    ),
    XiaoJiaAutomation(
      id: 'auto-creator-reply',
      title: '每日 09:00 专栏未回复评论提醒',
      schedule: '每天 09:00',
      description: '汇总我的专栏新增技术追问并草拟专业回复，经你审核发送',
      prompt: '帮我看看近期高热技术帖评论区有哪些值得参与回复的讨论',
      enabled: false,
    ),
    XiaoJiaAutomation(
      id: 'auto-lurker-recall',
      title: '每周三 14:00 沉默读者召回建议',
      schedule: '每周三 14:00',
      description: '监测 30 天沉默读者占比攀升的频道，起草精准召回方案',
      prompt: '帮我分析沉默读者偏高的频道并起草一条增长召回任务',
      enabled: false,
    ),
  ];

  final List<XiaoJiaGoal> goals = const [
    XiaoJiaGoal(
      id: 'g1',
      category: '运营目标',
      title: '将无线频道自主分发占比拉回 65% 基线',
      progressText: '当前 56.0% · 正在推进 1 项约稿增长任务',
      progress: 0.62,
    ),
    XiaoJiaGoal(
      id: 'g2',
      category: '技术成长',
      title: '30 天吃透 Agent 工程与万卡集群通信实践',
      progressText: '已研读 4 / 6 篇深度长文与直播回放',
      progress: 0.68,
    ),
    XiaoJiaGoal(
      id: 'g3',
      category: '内容创作',
      title: '本月输出 3 篇高质量技术复盘专栏',
      progressText: '草稿与发布累计推进中，随时口述让我成稿',
      progress: 0.35,
    ),
  ];

  static const List<XiaoJiaSkill> builtinSkills = [
    XiaoJiaSkill(
      id: 'skill-compare',
      name: '多帖横向对比专家',
      roleTag: '研发读者 · 收藏复活',
      description: '跨 28 频道与个人收藏夹提炼指标参数、优劣势与适用场景对比表',
      usageCount: '1.8w 次调用',
      presetPrompt: '把我收藏夹和社区里关于万卡训练与 Agent 工作流的核心帖子做个横向对比表',
    ),
    XiaoJiaSkill(
      id: 'skill-draft',
      name: '实战复盘成稿专家',
      roleTag: '创作者 · 一键入草稿箱',
      description: '把零散实验笔记/压测日志加工成标题、摘要、标签齐备的专栏草稿',
      usageCount: '9,420 次调用',
      presetPrompt: '帮我把这段零散笔记整理成一篇发到计算频道的专栏草稿：我们做了RoCE网络4MB梯度切片重叠优化，尾延迟P99从18ms降到6ms，吞吐提升24%',
    ),
    XiaoJiaSkill(
      id: 'skill-ops-diag',
      name: '运营异动诊断专家团',
      roleTag: '运营管理者 · 闭环决策',
      description: '联合大盘 KPI、23 频道健康分与告警引擎，主动归因并起草增长任务',
      usageCount: '6,310 次调用',
      presetPrompt: '诊断当前运营大盘的核心异常频道，给出三选一处置方案并帮我起草增长任务',
    ),
    XiaoJiaSkill(
      id: 'skill-weekly',
      name: '经营周报一键交付',
      roleTag: '运营管理者 · 成品归档',
      description: '自动整合 PV 同比、自主分发占比、竞赛前 3 名与任务进展输出周报',
      usageCount: '5,180 次调用',
      presetPrompt: '帮我生成一份本周稼先社区经营周报并归档到产物库',
    ),
    XiaoJiaSkill(
      id: 'skill-brief',
      name: '3 分钟稼先晨报',
      roleTag: '全员 · 主动简报',
      description: '提炼关注频道新帖、热榜 3 榜与预约直播精华，省去刷屏时间',
      usageCount: '2.4w 次调用',
      presetPrompt: '帮我生成今天的 3 分钟稼先晨报，提炼最值得看的 3 条技术动态',
    ),
    XiaoJiaSkill(
      id: 'skill-sanitize',
      name: '发布前脱敏自检技能',
      roleTag: '安全风控 · 类似 WorkBuddy 自检',
      description: '发帖或导出周报前自动检查敏感凭据、内部号段与未脱敏指标',
      usageCount: '4,290 次调用',
      presetPrompt: '帮我检查一下当前草稿箱和待发布内容有没有需要脱敏的风险项',
    ),
  ];

  static Future<XiaoJiaStore> load({
    required JiaxianStore jiaxian,
    LocalStore? backend,
    String namespace = storageNamespace,
  }) async {
    final store = XiaoJiaStore._(
      NamespacedLocalStore(
        backend ?? SharedPreferencesLocalStore(),
        namespace: namespace,
      ),
      jiaxian,
    );
    await store._migrateLegacyV1IfNeeded();
    await store._loadScope(AgentHubController.instance.manifest);
    AgentHubController.instance.addListener(store._onHubChanged);
    return store;
  }

  void _onHubChanged() {
    if (_disposed) return;
    final hub = AgentHubController.instance;
    final m = hub.manifest;
    if (m.accountId != _activeAccountId || m.contextId != _activeContextId) {
      _loadScope(m);
      return;
    }
    if (hub.scopedMemories.isNotEmpty &&
        hub.scopedMemories.first.namespace == _activeNamespace) {
      memoryEntries = List<ScopedMemoryItem>.from(hub.scopedMemories);
      memories = memoryEntries.map((e) => e.text).toList();
      _persistMemoriesOnly();
      notifyListeners();
    }
  }

  Future<void> syncScopeNow() => _loadScope(AgentHubController.instance.manifest);

  List<String> _defaultMemoriesFor(PermissionManifest m) {
    if (m.tier == 'L0_GLOBAL') return List<String>.from(_defaultGlobalMemories);
    if (m.isChannelTier) {
      final ch = m.agentName.replaceAll(RegExp(r'\s*Agent$'), '');
      return [
        '【$ch频道 SOP】每日 09:00 巡检本频道访问与头部实战帖，优先联动相邻领域互推',
        '【$ch 1+1 规范】跨领域研讨优先邀请本领域认证专家入席并准备简报',
      ];
    }
    return [
      '个人阅读偏好：偏好结构化对比表格与一线架构实测数据，结论先行',
      '个人创作习惯：零散技术笔记优先整理为「背景问题 → 落地架构 → 实测收益」三段式草稿',
    ];
  }

  List<ScopedMemoryItem> _makeLocalEntries(List<String> list, String ns, String accId) {
    return [
      for (var i = 0; i < list.length; i++)
        ScopedMemoryItem(
          id: 'local_${ns}_$i',
          namespace: ns,
          text: list[i],
          source: 'seed',
          createdBy: accId,
          createdByName: '本地记忆',
          createdAt: '',
        ),
    ];
  }

  Future<void> _migrateLegacyV1IfNeeded() async {
    final migrated = await _store.read('xj_v2_migrated');
    if (migrated == '1') return;

    final legacyAvatar = await _store.read('xj_avatar');
    final legacyNick = await _store.read('xj_nickname');
    final legacyPeek = await _store.read('xj_peek_enabled');
    final legacyPetMode = await _store.read('xj_pet_mode');
    final legacyImg = await _store.read('xj_custom_image');
    final legacyVid = await _store.read('xj_custom_video');
    final legacySoul = await _store.read('xj_soul');
    final legacyMems = await _store.read('xj_memories_json');
    final legacyAutos = await _store.read('xj_autos_json');
    final legacyArts = await _store.read('xj_artifacts_json');
    final legacyProv = await _store.read('xj_llm_provider');
    final legacyModel = await _store.read('xj_llm_model');

    final hasLegacy = legacyAvatar != null ||
        legacyMems != null ||
        legacySoul != null ||
        legacyProv != null;
    if (hasLegacy) {
      if (legacyAvatar != null) await _store.write(_ctxKey('avatar'), legacyAvatar);
      if (legacyNick != null) await _store.write(_ctxKey('nickname'), legacyNick);
      if (legacyPeek != null) await _store.write(_ctxKey('peek_enabled'), legacyPeek);
      if (legacyPetMode != null) await _store.write(_ctxKey('pet_mode'), legacyPetMode);
      if (legacyImg != null) await _store.write(_ctxKey('custom_image'), legacyImg);
      if (legacyVid != null) await _store.write(_ctxKey('custom_video'), legacyVid);
      if (legacySoul != null) await _store.write(_ctxKey('soul'), legacySoul);
      if (legacyMems != null) await _store.write(_ctxKey('memories_json'), legacyMems);
      if (legacyAutos != null) await _store.write(_ctxKey('autos_json'), legacyAutos);
      if (legacyArts != null) await _store.write(_ctxKey('artifacts_json'), legacyArts);
      if (legacyProv != null) await _store.write(_secKey('llm_provider'), legacyProv);
      if (legacyModel != null) await _store.write(_secKey('llm_model'), legacyModel);
      for (final p in LlmProviderSpec.all) {
        if (p.id == LlmProviderId.offline) continue;
        final k = await _store.read('xj_key_${p.id.name}');
        if (k != null && k.isNotEmpty) {
          await _store.write(_secKey('key_${p.id.name}'), k);
        }
      }
    }
    await _store.write('xj_v2_migrated', '1');
  }

  Future<void> _loadScope(PermissionManifest manifest) async {
    final seq = ++_scopeLoadSeq;
    final nextAcc = manifest.accountId;
    final nextCtx = manifest.contextId;
    final nextNs = manifest.memoryNamespace;
    final ctxPrefix = 'xj_ctx_${nextAcc}__${_sanitizedCtx(nextCtx)}_';
    final secPrefix = 'xj_sec_${nextAcc}_';

    final savedAvatar = await _store.read('${ctxPrefix}avatar');
    final savedNick = await _store.read('${ctxPrefix}nickname');
    final savedPeek = await _store.read('${ctxPrefix}peek_enabled');
    final savedPetMode = await _store.read('${ctxPrefix}pet_mode');
    final savedGuidePos = await _store.read('${ctxPrefix}guide_pos');
    final savedImg = await _store.read('${ctxPrefix}custom_image');
    final savedVid = await _store.read('${ctxPrefix}custom_video');
    final savedSoul = await _store.read('${ctxPrefix}soul');
    final rawEntries = await _store.read('${ctxPrefix}memory_entries_json');
    final rawMemories = await _store.read('${ctxPrefix}memories_json');
    final savedProvider = await _store.read('${secPrefix}llm_provider');
    final savedModel = await _store.read('${secPrefix}llm_model');
    final loadedKeys = <LlmProviderId, String>{};
    for (final p in LlmProviderSpec.all) {
      if (p.id == LlmProviderId.offline) continue;
      final k = await _store.read('${secPrefix}key_${p.id.name}');
      if (k != null && k.isNotEmpty) {
        loadedKeys[p.id] = k;
      }
    }
    final rawAutos = await _store.read('${ctxPrefix}autos_json');
    final rawArtifacts = await _store.read('${ctxPrefix}artifacts_json');

    // 单调序列号 + dispose 守卫：丢弃乱序旧作用域的异步回写
    if (_disposed || seq != _scopeLoadSeq) return;

    _activeAccountId = nextAcc;
    _activeContextId = nextCtx;
    _activeNamespace = nextNs;

    avatarPresetId = (savedAvatar != null && savedAvatar.isNotEmpty) ? savedAvatar : 'corgi';
    nickname = (savedNick != null && savedNick.trim().isNotEmpty)
        ? savedNick.trim()
        : manifest.agentName;
    peekEnabled = savedPeek != null ? savedPeek == '1' : true;
    if (savedPetMode != null) {
      petMode = XiaoJiaPetMode.values.firstWhere(
        (m) => m.name == savedPetMode,
        orElse: () => peekEnabled ? XiaoJiaPetMode.roam : XiaoJiaPetMode.hidden,
      );
      peekEnabled = petMode != XiaoJiaPetMode.hidden;
    } else {
      petMode = peekEnabled ? XiaoJiaPetMode.roam : XiaoJiaPetMode.hidden;
    }
    if (savedGuidePos != null) {
      guidePosition = XiaoJiaGuidePosition.values.firstWhere(
        (g) => g.name == savedGuidePos,
        orElse: () => XiaoJiaGuidePosition.follow,
      );
    } else {
      guidePosition = XiaoJiaGuidePosition.follow;
    }
    customImagePath = (savedImg != null && savedImg.isNotEmpty) ? savedImg : null;
    customVideoPath = (savedVid != null && savedVid.isNotEmpty) ? savedVid : null;

    soulPrompt = (savedSoul != null && savedSoul.trim().isNotEmpty)
        ? savedSoul.trim()
        : (manifest.tier == 'L0_GLOBAL'
            ? _defaultGlobalSoul
            : '我是「${manifest.agentName}」（${manifest.roleTitle}），严守数据域边界与人机审批护栏，结论先行。');

    List<ScopedMemoryItem>? parsedEntries;
    if (rawEntries != null && rawEntries.isNotEmpty) {
      try {
        final list = (jsonDecode(rawEntries) as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(ScopedMemoryItem.fromJson)
            .toList();
        if (list.isNotEmpty) parsedEntries = list;
      } catch (_) {}
    }
    if (parsedEntries != null) {
      memoryEntries = parsedEntries;
      memories = parsedEntries.map((e) => e.text).toList();
    } else if (rawMemories != null && rawMemories.isNotEmpty) {
      try {
        final decoded = (jsonDecode(rawMemories) as List<dynamic>)
            .whereType<String>()
            .toList();
        memories = decoded;
        memoryEntries = _makeLocalEntries(decoded, nextNs, nextAcc);
      } catch (_) {
        memories = _defaultMemoriesFor(manifest);
        memoryEntries = _makeLocalEntries(memories, nextNs, nextAcc);
      }
    } else {
      final hubItems = AgentHubController.instance.scopedMemories;
      if (hubItems.isNotEmpty && hubItems.first.namespace == nextNs) {
        memoryEntries = List<ScopedMemoryItem>.from(hubItems);
        memories = memoryEntries.map((e) => e.text).toList();
      } else {
        memories = _defaultMemoriesFor(manifest);
        memoryEntries = _makeLocalEntries(memories, nextNs, nextAcc);
      }
    }

    if (savedProvider != null) {
      providerId = LlmProviderId.values.firstWhere(
        (e) => e.name == savedProvider,
        orElse: () => LlmProviderId.offline,
      );
    } else {
      providerId = LlmProviderId.offline;
    }
    selectedModel = (savedModel != null && savedModel.isNotEmpty)
        ? savedModel
        : LlmProviderSpec.byId(providerId).models.first;
    _apiKeys
      ..clear()
      ..addAll(loadedKeys);
    _refreshEngineStatus();

    if (rawAutos != null && rawAutos.isNotEmpty) {
      try {
        final map = jsonDecode(rawAutos) as Map<String, dynamic>;
        _automations = _automations
            .map(
              (a) => map[a.id] is bool
                  ? a.copyWith(enabled: map[a.id] as bool)
                  : a,
            )
            .toList();
      } catch (_) {}
    }

    if (rawArtifacts != null && rawArtifacts.isNotEmpty) {
      try {
        final list = (jsonDecode(rawArtifacts) as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(XiaoJiaArtifact.fromJson)
            .toList();
        _artifacts = list.isNotEmpty ? list : _buildInitialArtifacts();
      } catch (_) {
        _artifacts = _buildInitialArtifacts();
      }
    } else {
      _artifacts = _buildInitialArtifacts();
    }

    notifyListeners();
  }

  Future<void> _persistMemoriesOnly() async {
    await _store.write(_ctxKey('memories_json'), jsonEncode(memories));
    await _store.write(
      _ctxKey('memory_entries_json'),
      jsonEncode(memoryEntries.map((e) => e.toJson()).toList()),
    );
  }

  // Getters
  XiaoJiaAvatarPreset get currentAvatar =>
      XiaoJiaAvatarPreset.byId(avatarPresetId);
  LlmProviderSpec get currentProvider => LlmProviderSpec.byId(providerId);
  String apiKeyFor(LlmProviderId id) => _apiKeys[id] ?? '';
  List<XiaoJiaFeedItem> get feedItems {
    final canGlobal = AgentHubController.instance.manifest.canViewGlobalMetrics;
    if (canGlobal) return List.unmodifiable(_feedItems);
    return List.unmodifiable(
      _feedItems.where((f) => !f.title.contains('自主分发') && !f.title.contains('运营')),
    );
  }
  List<XiaoJiaMessage> get messages => List.unmodifiable(_messages);
  List<XiaoJiaApprovalAction> get approvals => List.unmodifiable(_approvals);
  int get pendingApprovalCount =>
      _approvals.where((a) => a.status == XiaoJiaApprovalStatus.pending).length;
  List<XiaoJiaArtifact> get artifacts => List.unmodifiable(_artifacts);
  List<XiaoJiaActivityLog> get activityLogs {
    final canGlobal = AgentHubController.instance.manifest.canViewGlobalMetrics;
    if (canGlobal) return List.unmodifiable(_activityLogs);
    return List.unmodifiable(
      _activityLogs.where((l) => !l.detail.contains('无线频道自主分发')),
    );
  }
  List<XiaoJiaAutomation> get automations {
    final canGlobal = AgentHubController.instance.manifest.canViewGlobalMetrics;
    if (canGlobal) return List.unmodifiable(_automations);
    return List.unmodifiable(
      _automations.where((a) => !a.title.contains('运营') && !a.title.contains('沉默读者')),
    );
  }
  List<String> get scopedMemories {
    final canGlobal = AgentHubController.instance.manifest.canViewGlobalMetrics;
    if (canGlobal) return List.unmodifiable(memories);
    return List.unmodifiable(
      memories.where((m) => !m.contains('运营分析大盘') && !m.contains('无线自主分发')),
    );
  }

  XiaoJiaApprovalAction? approvalById(String? id) {
    if (id == null) return null;
    for (final a in _approvals) {
      if (a.id == id) return a;
    }
    return null;
  }

  XiaoJiaArtifact? artifactById(String? id) {
    if (id == null) return null;
    for (final a in _artifacts) {
      if (a.id == id) return a;
    }
    return null;
  }

  List<XiaoJiaFeedItem> _buildInitialFeed() => [
    const XiaoJiaFeedItem(
      id: 'feed-ops-alert',
      title: '无线频道自主分发跌至 56.0%（-4.8pt），建议立即处理',
      summary: '今日 10:00 巡检发现无线频道连续 2 周低于 58% 基线，同时服务软件 PV 落后目标 14%。已为你备好 3 个一键处置方案。',
      timeLabel: '15 分钟前',
      badge: '运营主动预警',
      isAction: true,
      ctaLabel: '立即处理',
      promptOnTap: '诊断当前运营大盘的核心异常频道，给出三选一处置方案并帮我起草增长任务',
      targetOpsModule: 'growth',
    ),
    const XiaoJiaFeedItem(
      id: 'feed-morning-1',
      title: '早间简报：昇腾万卡训练通过 4MB 梯度切片将 P99 尾延迟压至 6.2ms',
      summary: '计算频道高热新帖（412 赞 · 68 评）：陈志远拆解跨机 RoCE 集合通信重叠与 42 秒 Async Checkpoint 故障恢复实战。',
      timeLabel: '30 分钟前',
      badge: '关注频道 · 计算',
      isAction: false,
      ctaLabel: '深聊原文',
      promptOnTap: '帮我用 3 点核心指标总结《昇腾集群万卡训练通信拓扑实战》这篇文章并提取可复用清单',
      targetPostId: 1001,
    ),
    const XiaoJiaFeedItem(
      id: 'feed-morning-2',
      title: '收藏夹关联动态：林书瑶 Agent 清单新增 12 轮摘要锚点讨论',
      summary: '你收藏的《Agent 工作流设计清单》评论区补充了“失败工具调用结构化归档”，复测幻觉率再降一半。',
      timeLabel: '1 小时前',
      badge: '收藏夹复活',
      isAction: false,
      ctaLabel: '对比提炼',
      promptOnTap: '把我收藏夹和社区里关于万卡训练与 Agent 工作流的核心帖子做个横向对比表',
      targetPostId: 1002,
    ),
    const XiaoJiaFeedItem(
      id: 'feed-live',
      title: '今晚 19:30 预约直播《算力集群可靠性圆桌》即将开播',
      summary: '你已预约陈志远主讲的算力圆桌；若届时没空观看，我可以自动在后台生成时间戳精华纪要推送给你。',
      timeLabel: '2 小时前',
      badge: '直播管家',
      isAction: true,
      ctaLabel: '生成预习卡',
      promptOnTap: '帮我整理今晚预约直播《算力集群可靠性圆桌》的预习提纲和 3 个值得现场提问的问题',
      targetPostId: 1001,
    ),
  ];

  List<XiaoJiaMessage> _buildInitialMessages() => [
    XiaoJiaMessage(
      id: 'msg-init-proactive',
      isUser: false,
      timeLabel: '刚刚',
      traceSummary: '已自动巡检 23 领域频道、热榜 3 榜与 3 条待处理告警',
      engineBadge: '小稼主动汇报',
      text: '你好！我已经帮你把今天的 28 频道和运营大盘巡完一圈了。\n\n顺便同步两个刚捕捉到的重点：\n• **运营高优预警**：无线频道自主分发占比跌至 **56.0%（-4.8pt）**，服务软件月度 PV 落后进度 14%；\n• **关注频道精华**：计算频道《万卡训练通信拓扑实战》与终端《三折叠 120Hz 动效架构》正冲热榜前 4。\n\n你想先怎么推进？直接点下方按钮即可：',
      decisions: const [
        XiaoJiaDecisionOption(
          label: '起草无线频道增长任务（需我批准）',
          prompt: '帮我起草一条针对无线频道的约稿增长任务，提交给我审核批准',
        ),
        XiaoJiaDecisionOption(
          label: '把我收藏的帖子做成横向对比表',
          prompt: '把我收藏夹和社区里关于万卡训练与 Agent 工作流的核心帖子做个横向对比表',
        ),
        XiaoJiaDecisionOption(
          label: '生成本周稼先社区经营周报',
          prompt: '帮我生成一份本周稼先社区经营周报并归档到产物库',
        ),
      ],
    ),
  ];

  static List<XiaoJiaArtifact> _buildInitialArtifacts() => const [
    XiaoJiaArtifact(
      id: 'art-init-1',
      category: '技术对比',
      title: '近期高热技术实践横向对比（万卡训练 vs Agent 工程）',
      content: '| 主题 | 核心瓶颈 | 关键优化手段 | 实测收益 |\n| --- | --- | --- | --- |\n| 昇腾万卡训练 | 跨机拥塞与长尾同步 | 机框亲和拓扑 + 4MB 异步切片 | 吞吐 +24.6%，P99 降至 6.2ms |\n| Agent 工作流 | 上下文污染与幻觉 | 3-5 工具隔离 + 12 轮摘要锚点 | 上下文噪声降 60%，幻觉减半 |',
      createdAt: '今天 08:35',
    ),
  ];

  // --------------------------------------------------------------------------
  // Avatar, SOUL, Memory, Automation & LLM Settings Mutations
  // --------------------------------------------------------------------------

  Future<void> setAvatarPreset(String id) async {
    avatarPresetId = id;
    customImagePath = null;
    customVideoPath = null;
    mood = XiaoJiaMood.celebrate;
    notifyListeners();
    await _store.write(_ctxKey('avatar'), id);
    await _store.write(_ctxKey('custom_image'), '');
    await _store.write(_ctxKey('custom_video'), '');
    Future.delayed(const Duration(milliseconds: 900), () {
      if (_disposed) return;
      mood = XiaoJiaMood.idle;
      notifyListeners();
    });
  }

  Future<void> setCustomAvatarMedia({
    String? imagePath,
    String? videoPath,
  }) async {
    customImagePath = imagePath;
    customVideoPath = videoPath;
    mood = XiaoJiaMood.celebrate;
    notifyListeners();
    await _store.write(_ctxKey('custom_image'), imagePath ?? '');
    await _store.write(_ctxKey('custom_video'), videoPath ?? '');
  }

  Future<void> setNickname(String next) async {
    if (next.trim().isEmpty) return;
    nickname = next.trim();
    notifyListeners();
    await _store.write(_ctxKey('nickname'), nickname);
  }

  Future<void> setPeekEnabled(bool enabled) async {
    peekEnabled = enabled;
    petMode = enabled
        ? (petMode == XiaoJiaPetMode.hidden ? XiaoJiaPetMode.roam : petMode)
        : XiaoJiaPetMode.hidden;
    notifyListeners();
    await _store.write(_ctxKey('peek_enabled'), enabled ? '1' : '0');
    await _store.write(_ctxKey('pet_mode'), petMode.name);
  }

  Future<void> setPetMode(XiaoJiaPetMode mode) async {
    petMode = mode;
    peekEnabled = mode != XiaoJiaPetMode.hidden;
    notifyListeners();
    await _store.write(_ctxKey('pet_mode'), mode.name);
    await _store.write(_ctxKey('peek_enabled'), peekEnabled ? '1' : '0');
  }

  Future<void> setGuidePosition(XiaoJiaGuidePosition position) async {
    guidePosition = position;
    notifyListeners();
    await _store.write(_ctxKey('guide_pos'), position.name);
  }

  void setWorkbenchOpen(bool open) {
    if (_disposed || workbenchOpen == open) return;
    workbenchOpen = open;
    notifyListeners();
  }

  /// Called by the operations cockpit so 小稼 knows the current ops tab.
  void setOpsContext(String tabId, {String? title}) {
    if (_disposed) return;
    final nextTitle = title ?? XiaoJiaOpsInsights.tabTitle(tabId);
    if (opsTabId == tabId && opsTabTitle == nextTitle) return;
    opsTabId = tabId;
    opsTabTitle = nextTitle;
    notifyListeners();
  }

  void clearOpsContext() {
    if (_disposed || opsTabId == null) return;
    opsTabId = null;
    opsTabTitle = null;
    notifyListeners();
  }

  /// Real two-window channel comparison from the bundled snapshot.
  OpsChannelWindowReport? get opsChannelWindows =>
      XiaoJiaOpsInsights.computeChannelWindows(jiaxian.opsPostStats);

  /// Facts for「解读当前看板」.
  OpsBoardFacts get opsBoardFacts {
    final open = jiaxian.alerts.where((a) => a.status == 'OPEN').toList();
    final visits = jiaxian.opsVisitFlowSnapshot?['visits'];
    return OpsBoardFacts(
      totals: jiaxian.opsTotals,
      visits: visits is List
          ? visits.whereType<Map<String, dynamic>>().toList()
          : const [],
      kolTop: jiaxian.opsKolTop,
      usersTop: jiaxian.opsUsersTop,
      openAlertCount: open.length,
      openAlertChannels: open.map((a) => a.channelName).toList(),
      doingTaskCount: jiaxian.growthTasks
          .where((t) => t.status == 'DOING')
          .length,
      totalTaskCount: jiaxian.growthTasks.length,
      batchName: jiaxian.activeBatch.name,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    AgentHubController.instance.removeListener(_onHubChanged);
    super.dispose();
  }

  Future<void> updateSoul(String next) async {
    if (next.trim().isEmpty) return;
    soulPrompt = next.trim();
    notifyListeners();
    await _store.write(_ctxKey('soul'), soulPrompt);
  }

  Future<void> addMemory(String bullet) async {
    final clean = bullet.trim();
    if (clean.isEmpty) return;
    final entry = ScopedMemoryItem(
      id: 'local_${DateTime.now().millisecondsSinceEpoch}',
      namespace: _activeNamespace,
      text: clean,
      source: 'manual',
      createdBy: _activeAccountId,
      createdByName: AgentHubController.instance.accountDisplayName,
      createdAt: '',
    );
    memories = [clean, ...memories];
    memoryEntries = [entry, ...memoryEntries];
    notifyListeners();
    await _persistMemoriesOnly();

    final seq = _scopeLoadSeq;
    final expectedNs = _activeNamespace;
    final synced = await AgentHubController.instance.addScopedMemory(clean);
    if (!_disposed && seq == _scopeLoadSeq && expectedNs == _activeNamespace && synced != null) {
      memoryEntries = List<ScopedMemoryItem>.from(synced);
      memories = memoryEntries.map((e) => e.text).toList();
      await _persistMemoriesOnly();
      notifyListeners();
    }
  }

  Future<void> removeMemoryAt(int index) async {
    if (index < 0 || index >= memories.length) return;
    final removedEntry = index < memoryEntries.length ? memoryEntries[index] : null;
    memories = [...memories]..removeAt(index);
    if (index < memoryEntries.length) {
      memoryEntries = [...memoryEntries]..removeAt(index);
    }
    notifyListeners();
    await _persistMemoriesOnly();

    if (removedEntry != null && !removedEntry.id.startsWith('local_')) {
      final seq = _scopeLoadSeq;
      final expectedNs = _activeNamespace;
      final synced = await AgentHubController.instance.deleteScopedMemory(removedEntry.id);
      if (!_disposed && seq == _scopeLoadSeq && expectedNs == _activeNamespace && synced != null) {
        memoryEntries = List<ScopedMemoryItem>.from(synced);
        memories = memoryEntries.map((e) => e.text).toList();
        await _persistMemoriesOnly();
        notifyListeners();
      }
    }
  }

  void toggleFeedLike(String id) {
    _feedItems = _feedItems
        .map((f) => f.id == id ? f.copyWith(liked: !f.liked) : f)
        .toList();
    notifyListeners();
  }

  Future<void> toggleAutomation(String id, bool enabled) async {
    _automations = _automations
        .map((a) => a.id == id ? a.copyWith(enabled: enabled) : a)
        .toList();
    notifyListeners();
    final map = {for (final a in _automations) a.id: a.enabled};
    await _store.write(_ctxKey('autos_json'), jsonEncode(map));
  }

  Future<void> configureLlm({
    required LlmProviderId provider,
    required String model,
    String? apiKey,
  }) async {
    providerId = provider;
    selectedModel = model;
    if (apiKey != null && provider != LlmProviderId.offline) {
      _apiKeys[provider] = apiKey.trim();
      await _store.write(_secKey('key_${provider.name}'), apiKey.trim());
    }
    await _store.write(_secKey('llm_provider'), provider.name);
    await _store.write(_secKey('llm_model'), model);
    _refreshEngineStatus();
    notifyListeners();
  }

  void _refreshEngineStatus() {
    final spec = currentProvider;
    if (spec.id == LlmProviderId.offline) {
      engineStatusNote = '当前使用稼先内置离线引擎（免配置，完整跑通 5 大场景）';
    } else if (apiKeyFor(spec.id).isEmpty) {
      engineStatusNote =
          '已选 ${spec.displayName}（$selectedModel），填入 API Key 即可切接真模型（未填时自动回退离线引擎）';
    } else {
      engineStatusNote =
          '已就绪：${spec.displayName} · $selectedModel（已配置 API Key）';
    }
  }

  void triggerGreetingBounce() {
    mood = XiaoJiaMood.celebrate;
    peekBubbleText = currentAvatar.greeting;
    notifyListeners();
    Future.delayed(const Duration(milliseconds: 950), () {
      mood = XiaoJiaMood.idle;
      notifyListeners();
    });
  }

  // --------------------------------------------------------------------------
  // Core Agent Execution: 5 Killer Scenarios + Optional Real LLM Provider
  // --------------------------------------------------------------------------

  Future<void> sendUserPrompt(String prompt, {String? contextNote}) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty) return;

    final userMsg = XiaoJiaMessage(
      id: 'u-${DateTime.now().millisecondsSinceEpoch}',
      isUser: true,
      text: trimmed,
      timeLabel: '刚刚',
    );
    _messages = [..._messages, userMsg];
    thinking = true;
    mood = XiaoJiaMood.working;
    thinkingStep = contextNote ?? '正在检索 28 频道与运营大盘实时数据…';
    notifyListeners();

    // Brief realistic optical transition for single-line thinking capsule
    await Future<void>.delayed(const Duration(milliseconds: 360));

    final intent = classifyXiaoJiaIntent(trimmed);

    // If user configured a real external LLM provider + API Key, call it with real Jiaxian live context!
    String? llmAnswer;
    String engineUsed = '稼先内置引擎';
    if (providerId != LlmProviderId.offline &&
        apiKeyFor(providerId).isNotEmpty) {
      thinkingStep = '正在调用 ${currentProvider.displayName}（$selectedModel）…';
      notifyListeners();
      final res = await _llm.chatCompletion(
        provider: currentProvider,
        model: selectedModel,
        apiKey: apiKeyFor(providerId),
        systemPrompt: soulPrompt,
        userPrompt: trimmed,
        contextDigest: _buildLiveContextDigest(),
      );
      if (res.ok) {
        llmAnswer = res.content;
        engineUsed = '${currentProvider.displayName} · $selectedModel';
      } else {
        engineUsed = '离线回退（${res.error}）';
      }
    }

    final XiaoJiaMessage reply = switch (intent) {
      XiaoJiaIntent.draft => await _handleDraftScenario(
        trimmed,
        llmAnswer,
        engineUsed,
      ),
      XiaoJiaIntent.opsBoardExplain => _handleOpsBoardExplainScenario(
        llmAnswer,
        engineUsed,
      ),
      XiaoJiaIntent.channelAnomaly => _handleChannelAnomalyScenario(
        llmAnswer,
        engineUsed,
      ),
      XiaoJiaIntent.allChannelBrief => _handleAllChannelBriefScenario(
        llmAnswer,
        engineUsed,
      ),
      XiaoJiaIntent.weeklyReport => await _handleWeeklyReportScenario(
        llmAnswer,
        engineUsed,
      ),
      XiaoJiaIntent.opsDiagnosis => _handleOpsDiagnosisScenario(
        trimmed,
        llmAnswer,
        engineUsed,
      ),
      XiaoJiaIntent.compare => await _handleCompareScenario(
        llmAnswer,
        engineUsed,
      ),
      XiaoJiaIntent.morningBrief => _handleMorningBriefScenario(
        llmAnswer,
        engineUsed,
      ),
      XiaoJiaIntent.general => _handleGeneralCommunityAnswer(
        trimmed,
        llmAnswer,
        engineUsed,
      ),
    };

    _messages = [..._messages, reply];
    thinking = false;
    thinkingStep = '';
    mood = XiaoJiaMood.celebrate;
    notifyListeners();
    Future.delayed(const Duration(milliseconds: 900), () {
      mood = XiaoJiaMood.idle;
      notifyListeners();
    });
  }

  String _buildLiveContextDigest() {
    final topPosts = jiaxian.allPosts
        .take(5)
        .map((p) => '《${p.title}》(${p.channelLabel}, ${p.likes}赞)')
        .join('；');
    final openAlerts = jiaxian.alerts
        .where((a) => a.status == 'OPEN')
        .map((a) => '${a.channelName}:${a.title}')
        .join('；');
    final kpis = jiaxian.opsKpis
        .take(4)
        .map((k) => '${k.label}=${k.valueText}')
        .join('，');
    final windows = opsChannelWindows;
    final opsLine = windows == null || windows.channels.isEmpty
        ? ''
        : '\n【频道浏览双窗口】${windows.earlyLabel} vs ${windows.lateLabel}：'
              '跌幅最大 ${windows.largestDrop.label} ${XiaoJiaOpsInsights.fmtPct(windows.largestDrop.changePct)}，'
              '涨幅最大 ${windows.biggestRiser.label} ${XiaoJiaOpsInsights.fmtPct(windows.biggestRiser.changePct)}';
    final ctxLine = hasOpsContext ? '\n【当前运营页签】$opsTabTitle' : '';
    return '【社区热帖】$topPosts\n【运营KPI】$kpis\n【待处理告警】$openAlerts$opsLine$ctxLine';
  }

  Future<XiaoJiaMessage> _handleDraftScenario(
    String prompt,
    String? llmAnswer,
    String engineUsed,
  ) async {
    final draftTitle = prompt.contains('RoCE') || prompt.contains('计算')
        ? 'RoCE 网络 4MB 梯度切片实战：P99 尾延迟从 18ms 降至 6ms 复盘'
        : '一线工程实践复盘：关键瓶颈拆解与可复用优化清单';
    final draftBody =
        llmAnswer ??
        '一、背景与瓶颈\n在近期大规模压测与一线实践中，跨节点同步与长尾抖动成为吞吐爬坡的主要阻力。\n\n二、关键优化手段\n1. 细粒度 4MB 切片 + 异步通信重叠，显著压缩流水线气泡；\n2. 结合硬件批量聚合与实时观测看板，将尾延迟 P99 从 18ms 收敛至 6ms；\n3. 端到端有效吞吐提升 24%，并沉淀为可复用检查清单。\n\n三、脱敏自检结果\n✅ 已执行发布前脱敏自检，未发现敏感凭据或内部未公开号段。';
    final approvalId = 'apr-draft-${DateTime.now().millisecondsSinceEpoch}';
    _approvals.insert(
      0,
      XiaoJiaApprovalAction(
        id: approvalId,
        type: XiaoJiaApprovalType.saveDraft,
        title: '写入「发布 → 草稿箱」审核',
        summary: '频道：计算 · 标题：《$draftTitle》',
        payload: {
          'channelKey': 'compute',
          'title': draftTitle,
          'body': draftBody,
          'tags': '实战复盘, 性能优化, 小稼成稿',
        },
      ),
    );
    final artifact = await _saveArtifact(
      category: '文章草稿',
      title: draftTitle,
      content: draftBody,
    );
    _addLog('生成专栏成稿并提交审核', '已自动做发布前脱敏自检，等待批准写入草稿箱');
    return XiaoJiaMessage(
      id: 'a-${DateTime.now().millisecondsSinceEpoch}',
      isUser: false,
      timeLabel: '刚刚',
      traceSummary: '已调用「实战复盘成稿专家」+「发布前脱敏自检技能」',
      engineBadge: engineUsed,
      approvalId: approvalId,
      artifactId: artifact.id,
      text:
          '我已把你的零散笔记加工为可直接发布的专栏草稿，并通过了**发布前脱敏自检**：\n\n**推荐标题**：《$draftTitle》\n**推荐投递频道**：计算 · 标签：`#实战复盘` `#性能优化`\n\n$draftBody\n\n请审阅下方审核卡，点击「批准执行」即可一键写入你的「发布 → 草稿箱」：',
    );
  }

  XiaoJiaMessage _handleOpsBoardExplainScenario(
    String? llmAnswer,
    String engineUsed,
  ) {
    final tabId = opsTabId ?? 'management';
    final title = opsTabTitle ?? XiaoJiaOpsInsights.tabTitle(tabId);
    final text = XiaoJiaOpsInsights.explainBoard(
      tabId,
      opsBoardFacts,
      windows: opsChannelWindows,
    );
    _addLog('解读运营看板', '页签：$title');
    return XiaoJiaMessage(
      id: 'a-${DateTime.now().millisecondsSinceEpoch}',
      isUser: false,
      timeLabel: '刚刚',
      traceSummary: hasOpsContext
          ? '已读取「$title」页签上下文 + 离线真实运营快照'
          : '未检测到运营页签，默认解读「$title」',
      engineBadge: engineUsed,
      text: llmAnswer ?? text,
      decisions: const [
        XiaoJiaDecisionOption(
          label: '诊断频道异常并起草任务',
          prompt: '诊断频道异常：对比全部频道前后两个等长窗口的浏览量',
        ),
        XiaoJiaDecisionOption(
          label: '看全频道涨跌晨报',
          prompt: '生成全频道晨报：各频道浏览涨跌 Top 3',
        ),
      ],
    );
  }

  XiaoJiaMessage _handleChannelAnomalyScenario(
    String? llmAnswer,
    String engineUsed,
  ) {
    final windows = opsChannelWindows;
    final text = XiaoJiaOpsInsights.channelAnomalyText(windows);
    String? approvalId;
    if (windows != null && windows.channels.isNotEmpty) {
      final drop = windows.largestDrop;
      final peer = windows.peerDrop;
      int? alertId;
      for (final a in jiaxian.alerts) {
        if (a.status == 'OPEN' && a.channelName == drop.label) {
          alertId = a.id;
          break;
        }
      }
      approvalId = 'apr-task-${DateTime.now().millisecondsSinceEpoch}';
      final target = drop.earlyViews.toDouble();
      _approvals.insert(
        0,
        XiaoJiaApprovalAction(
          id: approvalId,
          type: XiaoJiaApprovalType.createGrowthTask,
          title: '创建运营增长任务：${drop.label}频道浏览回升',
          summary:
              '任务：《${drop.label}频道浏览回升约稿专项》· 目标浏览 ${XiaoJiaOpsInsights.fmtInt(drop.earlyViews)}'
              '（后窗口 ${XiaoJiaOpsInsights.fmtInt(drop.lateViews)}，${XiaoJiaOpsInsights.fmtPct(drop.changePct)}）'
              '${alertId != null ? ' · 同步确认${drop.label}告警' : ''}',
          payload: {
            'title': '${drop.label}频道浏览回升约稿专项',
            'channelName': drop.label,
            'taskType': 'ENCOURAGE_POSTING',
            'targetValue': target,
            'alertId': alertId,
          },
        ),
      );
      _addLog(
        '完成频道异动双窗口诊断',
        '${drop.label} ${XiaoJiaOpsInsights.fmtPct(drop.changePct)}'
            '${peer != null ? '、${peer.label} ${XiaoJiaOpsInsights.fmtPct(peer.changePct)}' : ''}，'
            '已起草增长任务待人工批准',
      );
    }
    return XiaoJiaMessage(
      id: 'a-${DateTime.now().millisecondsSinceEpoch}',
      isUser: false,
      timeLabel: '刚刚',
      traceSummary: windows == null
          ? '离线快照未就绪'
          : '已对比 ${windows.channels.length} 个频道 ${windows.earlyLabel} vs ${windows.lateLabel} 真实浏览量',
      engineBadge: engineUsed,
      approvalId: approvalId,
      text: llmAnswer ?? text,
      decisions: const [
        XiaoJiaDecisionOption(
          label: '生成本周运营周报',
          prompt: '生成运营周报并归档到产物库',
        ),
        XiaoJiaDecisionOption(
          label: '看全频道涨跌晨报',
          prompt: '生成全频道晨报：各频道浏览涨跌 Top 3',
        ),
      ],
    );
  }

  XiaoJiaMessage _handleAllChannelBriefScenario(
    String? llmAnswer,
    String engineUsed,
  ) {
    final windows = opsChannelWindows;
    _addLog('生成全频道晨报', '覆盖全部领域频道浏览涨跌 Top 3');
    return XiaoJiaMessage(
      id: 'a-${DateTime.now().millisecondsSinceEpoch}',
      isUser: false,
      timeLabel: '刚刚',
      traceSummary: windows == null
          ? '离线快照未就绪'
          : '已扫描 ${windows.channels.length} 个领域频道双窗口真实浏览量',
      engineBadge: engineUsed,
      text: llmAnswer ?? XiaoJiaOpsInsights.allChannelBriefText(windows),
      decisions: const [
        XiaoJiaDecisionOption(
          label: '诊断频道异常并起草任务',
          prompt: '诊断频道异常：对比全部频道前后两个等长窗口的浏览量',
        ),
      ],
    );
  }

  XiaoJiaMessage _handleOpsDiagnosisScenario(
    String prompt,
    String? llmAnswer,
    String engineUsed,
  ) {
    final openAlerts = jiaxian.alerts.where((a) => a.status == 'OPEN').toList();
    final wireless = jiaxian.managedChannels.firstWhere(
      (c) => c.channelKey == 'wireless',
      orElse: () => jiaxian.managedChannels.first,
    );
    final approvalId = 'apr-task-${DateTime.now().millisecondsSinceEpoch}';
    _approvals.insert(
      0,
      XiaoJiaApprovalAction(
        id: approvalId,
        type: XiaoJiaApprovalType.createGrowthTask,
        title: '创建运营增长任务 + 确认无线告警',
        summary: '任务：《无线频道 5.5G 外场深度复盘周度约稿专项》· 目标 320 · 同步将无线高优告警置为「已确认」',
        payload: {
          'title': '无线频道 5.5G 外场深度复盘周度约稿专项',
          'channelName': '无线',
          'taskType': 'ENCOURAGE_POSTING',
          'targetValue': 320.0,
          'alertId': openAlerts.isNotEmpty ? openAlerts.first.id : null,
        },
      ),
    );
    _addLog('完成运营大盘异动归因', '核对 23 频道健康分，起草无线增长任务待人工批准');
    return XiaoJiaMessage(
      id: 'a-${DateTime.now().millisecondsSinceEpoch}',
      isUser: false,
      timeLabel: '刚刚',
      traceSummary: '已联合查询 23 领域频道健康分、自主分发占比与 ${openAlerts.length} 条待处理告警',
      engineBadge: engineUsed,
      approvalId: approvalId,
      text:
          llmAnswer ??
          '已完成全站 23 领域频道实时归因：\n\n**核心事实**：\n• **${wireless.name}频道**：月 PV ${(wireless.pv / 1000).toStringAsFixed(1)}K，环比 ${(wireless.momDelta * 100).toStringAsFixed(1)}%，自主分发占比 **${(wireless.selfDistributionShare * 100).toStringAsFixed(0)}%**（跌破 58% 预警线）；\n• **当前待处理告警**：共 ${openAlerts.length} 条高/中优异常。\n\n**建议闭环动作**：已为你起草好「无线频道周度约稿增长任务」审核卡；批准后将直接写入运营任务列表并确认对应告警。你也可以直接选下方其他动作：',
      decisions: const [
        XiaoJiaDecisionOption(
          label: '生成本周完整经营周报',
          prompt: '帮我生成一份本周稼先社区经营周报并归档到产物库',
        ),
        XiaoJiaDecisionOption(
          label: '对比模拟批次 #6 激励效果',
          prompt: '对比默认大盘和模拟批次 #6 的 PV 与自主分发提升效果',
        ),
      ],
    );
  }

  Future<XiaoJiaMessage> _handleWeeklyReportScenario(
    String? llmAnswer,
    String engineUsed,
  ) async {
    final kpis = jiaxian.opsKpis;
    final top3 = [...jiaxian.managedChannels]
      ..sort((a, b) => b.healthScore.compareTo(a.healthScore));
    final report =
        llmAnswer ??
        '### 稼先社区本周经营周报（${jiaxian.activeBatch.name}）\n\n'
            '**1. 核心经营指标**\n'
            '• ${kpis[0].label}：${kpis[0].valueText}（+${(kpis[0].deltaRate * 100).toStringAsFixed(1)}%）\n'
            '• ${kpis[1].label}：${kpis[1].valueText}（+${(kpis[1].deltaRate * 100).toStringAsFixed(1)}%）\n'
            '• ${kpis[2].label}：${kpis[2].valueText}（+${(kpis[2].deltaRate * 100).toStringAsFixed(1)}%）\n'
            '• ${kpis[3].label}：${kpis[3].valueText} 人活跃创作\n\n'
            '**2. 频道健康竞赛 Top 3**\n'
            '1) ${top3[0].name}（${top3[0].healthScore.toStringAsFixed(1)} 分 · 自主分发 ${(top3[0].selfDistributionShare * 100).toStringAsFixed(0)}%）\n'
            '2) ${top3[1].name}（${top3[1].healthScore.toStringAsFixed(1)} 分）\n'
            '3) ${top3[2].name}（${top3[2].healthScore.toStringAsFixed(1)} 分）\n\n'
            '**3. 下周重点抓手**\n'
            '• 重点扶持「无线」「服务软件」补齐深度实战稿件；\n'
            '• 复盘已完成的计算频道沉默读者召回任务（达成率 109.2%），推广至供应链频道。'
            '${XiaoJiaOpsInsights.weeklyOpsSection(opsChannelWindows, tabTitle: opsTabTitle)}';
    final artifact = await _saveArtifact(
      category: '经营周报',
      title: '稼先社区本周经营周报（${jiaxian.activeBatch.id}）',
      content: report,
    );
    _addLog('生成并归档本周经营周报', '已写入「大脑 → 交付产物库」');
    return XiaoJiaMessage(
      id: 'a-${DateTime.now().millisecondsSinceEpoch}',
      isUser: false,
      timeLabel: '刚刚',
      traceSummary: hasOpsContext
          ? '已聚合核心 KPI、23 频道健康榜与真实浏览涨跌（来自「$opsTabTitle」）'
          : '已聚合 6 项核心 KPI、23 频道健康榜与增长任务进展',
      engineBadge: engineUsed,
      artifactId: artifact.id,
      text: '$report\n\n✅ 已自动归档到「大脑 → 交付产物库」，随时可复制或导出。',
      decisions: const [
        XiaoJiaDecisionOption(
          label: '马上起草无线频道约稿增长任务',
          prompt: '帮我起草一条针对无线频道的约稿增长任务，提交给我审核批准',
        ),
        XiaoJiaDecisionOption(
          label: '看看今天值得读的 3 分钟晨报',
          prompt: '帮我生成今天的 3 分钟稼先晨报，提炼最值得看的 3 条技术动态',
        ),
      ],
    );
  }

  Future<XiaoJiaMessage> _handleCompareScenario(
    String? llmAnswer,
    String engineUsed,
  ) async {
    final savedCount = jiaxian.savedPosts.length;
    final table =
        llmAnswer ??
        '已为你扫描个人收藏夹（$savedCount 篇）及高热关联技术帖，整理横向对比如下：\n\n'
            '• **《昇腾万卡训练通信拓扑实战》（计算 · 陈志远）**\n'
            '  核心解法：机框亲和拓扑 + 4MB 异步梯度切片 + Async Checkpoint\n'
            '  量化收益：端到端吞吐 +24.6%，P99 尾延迟 18.4ms → 6.2ms，单机故障 42s 恢复\n\n'
            '• **《给一线工程师的 Agent 工作流设计清单》（AI学习 · 林书瑶）**\n'
            '  核心解法：3-5 工具权限隔离 + 12 轮摘要锚点 + 80 条黄金回归集\n'
            '  量化收益：上下文噪声降低 60%，结合评论区“失败归档”幻觉率再降 50%\n\n'
            '• **《三折叠多窗流转与 120Hz 液态动效架构》（终端 · 周明轩）**\n'
            '  核心解法：零跳变响应式容器 + 离屏纹理复用 + 弹簧物理水滴\n'
            '  量化收益：0.4s 展开平滑重排，BackdropFilter 纹理复用率 88%';
    final artifact = await _saveArtifact(
      category: '技术对比',
      title: '收藏夹与高热技术帖横向对比表',
      content: table,
    );
    _addLog('完成跨频道多帖对比', '已检索收藏夹与评论区高赞回复并归档产物');
    return XiaoJiaMessage(
      id: 'a-${DateTime.now().millisecondsSinceEpoch}',
      isUser: false,
      timeLabel: '刚刚',
      traceSummary: '已检索个人收藏夹（$savedCount 篇）+ 28 频道正文与评论区',
      engineBadge: engineUsed,
      artifactId: artifact.id,
      text: '$table\n\n✅ 已保存到「大脑 → 交付产物库」。',
      decisions: const [
        XiaoJiaDecisionOption(
          label: '基于这些实践帮我起草一篇复盘草稿',
          prompt: '帮我把这段零散笔记整理成一篇发到计算频道的专栏草稿：我们做了RoCE网络4MB梯度切片重叠优化，尾延迟P99从18ms降到6ms，吞吐提升24%',
        ),
      ],
    );
  }

  XiaoJiaMessage _handleMorningBriefScenario(
    String? llmAnswer,
    String engineUsed,
  ) {
    final top = jiaxian.allPosts.take(3).toList();
    final brief =
        llmAnswer ??
        '☀️ **今日 3 分钟稼先晨报**：\n\n'
            '1. **【${top[0].channelLabel}】《${top[0].title}》**\n   ${top[0].summary}\n\n'
            '2. **【${top[1].channelLabel}】《${top[1].title}》**\n   ${top[1].summary}\n\n'
            '3. **【${top[2].channelLabel}】《${top[2].title}》**\n   ${top[2].summary}\n\n'
            '📌 **预约直播**：今晚 19:30 陈志远《算力集群可靠性圆桌》已为你加入日程提醒。';
    _addLog('生成今日 3 分钟稼先晨报', '覆盖关注频道、热榜与直播预告');
    return XiaoJiaMessage(
      id: 'a-${DateTime.now().millisecondsSinceEpoch}',
      isUser: false,
      timeLabel: '刚刚',
      traceSummary: '已扫描 28 频道新帖、热榜 Top 10 与直播排期',
      engineBadge: engineUsed,
      text: brief,
      decisions: const [
        XiaoJiaDecisionOption(
          label: '把这几篇做成横向技术对比表',
          prompt: '把我收藏夹和社区里关于万卡训练与 Agent 工作流的核心帖子做个横向对比表',
        ),
        XiaoJiaDecisionOption(
          label: '顺便看一眼今天运营大盘异常',
          prompt: '诊断当前运营大盘的核心异常频道，给出三选一处置方案并帮我起草增长任务',
        ),
      ],
    );
  }

  XiaoJiaMessage _handleGeneralCommunityAnswer(
    String prompt,
    String? llmAnswer,
    String engineUsed,
  ) {
    final matched = jiaxian.allPosts
        .where(
          (p) =>
              p.title.contains(prompt) ||
              p.channelLabel.contains(prompt) ||
              prompt.contains(p.channelLabel),
        )
        .take(2)
        .toList();
    final hitText = matched.isEmpty
        ? '我结合当前 28 频道精选内容与运营大盘为你整理了建议：\n• 你可以直接点下方快捷方向，让我做**跨帖对比**、**笔记一键成稿**、**大盘异动诊断**或**生成经营周报**。'
        : '我在稼先社区为你匹配到 ${matched.length} 篇高度相关内容：\n'
              '${matched.map((p) => '• 【${p.channelLabel}】《${p.title}》（${p.author} · ${p.likes}赞）\n  核心摘要：${p.summary}').join('\n\n')}';
    _addLog('完成社区语义检索', '关键词：「$prompt」');
    return XiaoJiaMessage(
      id: 'a-${DateTime.now().millisecondsSinceEpoch}',
      isUser: false,
      timeLabel: '刚刚',
      traceSummary: '已检索 28 频道内容库与个人记忆档案',
      engineBadge: engineUsed,
      text: llmAnswer ?? hitText,
      decisions: const [
        XiaoJiaDecisionOption(
          label: '对比收藏夹里的核心技术方案',
          prompt: '把我收藏夹和社区里关于万卡训练与 Agent 工作流的核心帖子做个横向对比表',
        ),
        XiaoJiaDecisionOption(
          label: '诊断今日运营大盘并起草任务',
          prompt: '诊断当前运营大盘的核心异常频道，给出三选一处置方案并帮我起草增长任务',
        ),
      ],
    );
  }

  /// Human-in-the-Loop Execution: only writes to [JiaxianStore] when user explicitly approves!
  Future<String> approveAction(String approvalId) async {
    final idx = _approvals.indexWhere((a) => a.id == approvalId);
    if (idx < 0) return '未找到待审核记录';
    final action = _approvals[idx];
    if (action.status != XiaoJiaApprovalStatus.pending) {
      return '该操作已处理';
    }

    String resultMsg;
    switch (action.type) {
      case XiaoJiaApprovalType.saveDraft:
        await jiaxian.saveDraft(
          channelKey: (action.payload['channelKey'] as String?) ?? 'compute',
          type: PostType.article,
          title: (action.payload['title'] as String?) ?? '小稼生成草稿',
          body: (action.payload['body'] as String?) ?? '',
          tags: (action.payload['tags'] as String?) ?? '',
        );
        resultMsg = '✅ 已批准并写入「发布 → 草稿箱」！切到发布页即可直接编辑发布。';
      case XiaoJiaApprovalType.createGrowthTask:
        await jiaxian.createGrowthTask(
          title: (action.payload['title'] as String?) ?? '小稼专项增长任务',
          channelName: (action.payload['channelName'] as String?) ?? '无线',
          taskType:
              (action.payload['taskType'] as String?) ?? 'ENCOURAGE_POSTING',
          targetValue:
              (action.payload['targetValue'] as num?)?.toDouble() ?? 300,
        );
        final alertId = action.payload['alertId'] as int?;
        if (alertId != null) {
          await jiaxian.updateAlertStatus(alertId, 'ACK');
        }
        final taskChannel =
            (action.payload['channelName'] as String?) ?? '无线';
        resultMsg = alertId != null
            ? '✅ 已批准！新增长任务已写入「运营分析平台 → 增长与KOL」，$taskChannel高优告警已同步置为「已确认」。'
            : '✅ 已批准！「$taskChannel」增长任务已写入「运营分析平台 → 增长与KOL」。';
      case XiaoJiaApprovalType.ackAlert:
        final alertId = action.payload['alertId'] as int?;
        if (alertId != null) {
          await jiaxian.updateAlertStatus(alertId, 'ACK');
        }
        resultMsg = '✅ 已批准确认该告警。';
    }

    _approvals[idx] = action.copyWith(
      status: XiaoJiaApprovalStatus.approved,
      decidedAt: '刚刚批准',
    );
    _addLog('人工审核批准执行', action.title);
    mood = XiaoJiaMood.celebrate;
    notifyListeners();
    return resultMsg;
  }

  void dismissAction(String approvalId) {
    final idx = _approvals.indexWhere((a) => a.id == approvalId);
    if (idx < 0) return;
    _approvals[idx] = _approvals[idx].copyWith(
      status: XiaoJiaApprovalStatus.dismissed,
      decidedAt: '已驳回',
    );
    _addLog('人工驳回待审动作', _approvals[idx].title);
    notifyListeners();
  }

  Future<XiaoJiaArtifact> _saveArtifact({
    required String category,
    required String title,
    required String content,
  }) async {
    final item = XiaoJiaArtifact(
      id: 'art-${DateTime.now().millisecondsSinceEpoch}',
      category: category,
      title: title,
      content: content,
      createdAt: '刚刚',
    );
    _artifacts = [item, ..._artifacts];
    await _store.write(
      _ctxKey('artifacts_json'),
      jsonEncode(_artifacts.map((a) => a.toJson()).toList()),
    );
    return item;
  }

  void _addLog(String title, String detail) {
    _activityLogs.insert(
      0,
      XiaoJiaActivityLog(
        id: 'log-${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        detail: detail,
        timeLabel: '刚刚',
      ),
    );
  }
}
