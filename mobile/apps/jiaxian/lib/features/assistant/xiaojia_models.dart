import 'package:flutter/material.dart';

enum XiaoJiaMood { idle, peek, listening, working, celebrate }

enum XiaoJiaAction { idle, run, happy, peek, think }

enum XiaoJiaPetMode { roam, peek, hidden }

enum XiaoJiaGuidePosition { follow, dock }

enum LlmProviderId { offline, deepseek, minimax, qwen, kimi }

enum XiaoJiaApprovalType { saveDraft, createGrowthTask, ackAlert }

enum XiaoJiaApprovalStatus { pending, approved, dismissed }

@immutable
class XiaoJiaAvatarPreset {
  const XiaoJiaAvatarPreset({
    required this.id,
    required this.name,
    required this.personaTag,
    required this.greeting,
    required this.accentColor,
    this.assetPath,
    this.hasVideoMotion = false,
  });

  final String id;
  final String name;
  final String personaTag;
  final String greeting;
  final Color accentColor;
  final String? assetPath;
  final bool hasVideoMotion;

  String? spritePath(XiaoJiaAction action) {
    if (assetPath == null) return null;
    return 'assets/xiaojia/sprites/$id/${action.name}.webp';
  }

  static const List<XiaoJiaAvatarPreset> presets = [
    XiaoJiaAvatarPreset(
      id: 'corgi',
      name: '柯基·小橘',
      personaTag: '阳光机灵 · 主动报喜报忧',
      greeting: '汪！早安，我已经帮你把 28 频道和运营大盘巡完一圈啦～',
      accentColor: Color(0xFFE68A2E),
      assetPath: 'assets/xiaojia/corgi.png',
      hasVideoMotion: true,
    ),
    XiaoJiaAvatarPreset(
      id: 'panda',
      name: '熊猫·团子',
      personaTag: '憨厚稳重 · 深度研报伴读',
      greeting: '慢下来别急，长文和复杂指标我替你拆好重点了。',
      accentColor: Color(0xFF6B9E3E),
      assetPath: 'assets/xiaojia/panda.png',
    ),
    XiaoJiaAvatarPreset(
      id: 'mint_mate',
      name: '星芽毛球',
      personaTag: '元气探索 · 频道雷达',
      greeting: '叮咚！今天有 3 篇高热技术实战帖很合你胃口哦！',
      accentColor: Color(0xFF2FA47F),
      assetPath: 'assets/xiaojia/mint_mate.png',
    ),
    XiaoJiaAvatarPreset(
      id: 'geek_pura',
      name: '极客蓝球',
      personaTag: '学霸架构师 · 技术拆解',
      greeting: '准备就绪，随时可以对比架构参数、核对指标与代码逻辑。',
      accentColor: Color(0xFF3E4CC9),
      assetPath: 'assets/xiaojia/geek_pura.png',
    ),
    XiaoJiaAvatarPreset(
      id: 'cream_mate',
      name: '奶霜白球',
      personaTag: '温柔细致 · 创作排版助手',
      greeting: '把零散灵感丢给我，帮你打磨成可直接发布的专栏草稿～',
      accentColor: Color(0xFFD98E54),
      assetPath: 'assets/xiaojia/cream_mate.png',
    ),
    XiaoJiaAvatarPreset(
      id: 'cat',
      name: '奶牛猫·星瞳',
      personaTag: '敏锐高冷 · 运营异动侦探',
      greeting: '哼，无线频道的自主分发刚跌破基线就被我抓个正着。',
      accentColor: Color(0xFF6E62C7),
      assetPath: 'assets/xiaojia/cat.png',
    ),
    XiaoJiaAvatarPreset(
      id: 'box_pura',
      name: '纸箱仔·PURA',
      personaTag: '极客冷幽默 · 数据分析搭档',
      greeting: '纸箱里装着 18 个月运营数据，随时开箱做下钻归因。',
      accentColor: Color(0xFFC28C57),
      assetPath: 'assets/xiaojia/box_pura.png',
    ),
    XiaoJiaAvatarPreset(
      id: 'pineapple',
      name: '菠萝仔·果冻',
      personaTag: '创意灵感 · 热点捕捉',
      greeting: '今天热榜上三折叠和 Agent 很火，要不要蹭个实战选题？',
      accentColor: Color(0xFFE09F3E),
      assetPath: 'assets/xiaojia/pineapple.png',
    ),
    XiaoJiaAvatarPreset(
      id: 'crystal',
      name: '液态水晶球',
      personaTag: 'iOS 27 极简无色折射态',
      greeting: '小稼已连接，随时协助检索社区与诊断运营大盘。',
      accentColor: Color(0xFF007AFF),
    ),
  ];

  static XiaoJiaAvatarPreset byId(String id) =>
      presets.firstWhere((p) => p.id == id, orElse: () => presets.first);
}

@immutable
class LlmProviderSpec {
  const LlmProviderSpec({
    required this.id,
    required this.displayName,
    required this.subtitle,
    required this.baseUrl,
    required this.models,
    required this.keyHint,
  });

  final LlmProviderId id;
  final String displayName;
  final String subtitle;
  final String baseUrl;
  final List<String> models;
  final String keyHint;

  static const List<LlmProviderSpec> all = [
    LlmProviderSpec(
      id: LlmProviderId.offline,
      displayName: '稼先内置引擎（离线）',
      subtitle: '免配置开箱即用 · 真实读写社区与运营大盘',
      baseUrl: 'local://xiaojia-engine',
      models: ['xiaojia-local-v1'],
      keyHint: '无需 API Key',
    ),
    LlmProviderSpec(
      id: LlmProviderId.deepseek,
      displayName: 'DeepSeek',
      subtitle: '深度求索 · 强推理与技术代码分析',
      baseUrl: 'https://api.deepseek.com/v1',
      models: ['deepseek-chat', 'deepseek-reasoner'],
      keyHint: '输入 DeepSeek API Key (sk-...)',
    ),
    LlmProviderSpec(
      id: LlmProviderId.minimax,
      displayName: 'MiniMax',
      subtitle: '稀宇科技 · 长上下文中文办公与总结',
      baseUrl: 'https://api.minimax.chat/v1',
      models: ['MiniMax-Text-01', 'MiniMax-M1', 'abab6.5s-chat'],
      keyHint: '输入 MiniMax API Key',
    ),
    LlmProviderSpec(
      id: LlmProviderId.qwen,
      displayName: 'Qwen（通义千问）',
      subtitle: '阿里云百炼兼容模式 · 中文全能',
      baseUrl: 'https://dashscope.aliyuncs.com/compatible-mode/v1',
      models: ['qwen-plus', 'qwen-max', 'qwen-turbo'],
      keyHint: '输入 DashScope API Key (sk-...)',
    ),
    LlmProviderSpec(
      id: LlmProviderId.kimi,
      displayName: 'Kimi（月之暗面）',
      subtitle: 'Moonshot AI · 超长文档与多帖研读',
      baseUrl: 'https://api.moonshot.cn/v1',
      models: ['kimi-k2-0711-preview', 'moonshot-v1-32k', 'moonshot-v1-8k'],
      keyHint: '输入 Moonshot API Key (sk-...)',
    ),
  ];

  static LlmProviderSpec byId(LlmProviderId id) =>
      all.firstWhere((p) => p.id == id, orElse: () => all.first);
}

@immutable
class XiaoJiaFeedItem {
  const XiaoJiaFeedItem({
    required this.id,
    required this.title,
    required this.summary,
    required this.timeLabel,
    required this.badge,
    required this.isAction,
    required this.ctaLabel,
    required this.promptOnTap,
    this.liked = false,
    this.targetPostId,
    this.targetOpsModule,
  });

  final String id;
  final String title;
  final String summary;
  final String timeLabel;
  final String badge;
  final bool isAction;
  final String ctaLabel;
  final String promptOnTap;
  final bool liked;
  final int? targetPostId;
  final String? targetOpsModule;

  XiaoJiaFeedItem copyWith({bool? liked}) => XiaoJiaFeedItem(
    id: id,
    title: title,
    summary: summary,
    timeLabel: timeLabel,
    badge: badge,
    isAction: isAction,
    ctaLabel: ctaLabel,
    promptOnTap: promptOnTap,
    liked: liked ?? this.liked,
    targetPostId: targetPostId,
    targetOpsModule: targetOpsModule,
  );
}

@immutable
class XiaoJiaDecisionOption {
  const XiaoJiaDecisionOption({required this.label, required this.prompt});

  final String label;
  final String prompt;
}

@immutable
class XiaoJiaApprovalAction {
  const XiaoJiaApprovalAction({
    required this.id,
    required this.type,
    required this.title,
    required this.summary,
    required this.payload,
    this.status = XiaoJiaApprovalStatus.pending,
    this.decidedAt,
  });

  final String id;
  final XiaoJiaApprovalType type;
  final String title;
  final String summary;
  final Map<String, dynamic> payload;
  final XiaoJiaApprovalStatus status;
  final String? decidedAt;

  XiaoJiaApprovalAction copyWith({
    XiaoJiaApprovalStatus? status,
    String? decidedAt,
  }) => XiaoJiaApprovalAction(
    id: id,
    type: type,
    title: title,
    summary: summary,
    payload: payload,
    status: status ?? this.status,
    decidedAt: decidedAt ?? this.decidedAt,
  );
}

@immutable
class XiaoJiaMessage {
  const XiaoJiaMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.timeLabel,
    this.traceSummary,
    this.decisions = const [],
    this.approvalId,
    this.artifactId,
    this.engineBadge,
  });

  final String id;
  final bool isUser;
  final String text;
  final String timeLabel;
  final String? traceSummary;
  final List<XiaoJiaDecisionOption> decisions;
  final String? approvalId;
  final String? artifactId;
  final String? engineBadge;
}

@immutable
class XiaoJiaSkill {
  const XiaoJiaSkill({
    required this.id,
    required this.name,
    required this.roleTag,
    required this.description,
    required this.usageCount,
    required this.presetPrompt,
  });

  final String id;
  final String name;
  final String roleTag;
  final String description;
  final String usageCount;
  final String presetPrompt;
}

@immutable
class XiaoJiaAutomation {
  const XiaoJiaAutomation({
    required this.id,
    required this.title,
    required this.schedule,
    required this.description,
    required this.prompt,
    required this.enabled,
  });

  final String id;
  final String title;
  final String schedule;
  final String description;
  final String prompt;
  final bool enabled;

  XiaoJiaAutomation copyWith({bool? enabled}) => XiaoJiaAutomation(
    id: id,
    title: title,
    schedule: schedule,
    description: description,
    prompt: prompt,
    enabled: enabled ?? this.enabled,
  );
}

@immutable
class XiaoJiaGoal {
  const XiaoJiaGoal({
    required this.id,
    required this.category,
    required this.title,
    required this.progressText,
    required this.progress,
  });

  final String id;
  final String category;
  final String title;
  final String progressText;
  final double progress;
}

@immutable
class XiaoJiaArtifact {
  const XiaoJiaArtifact({
    required this.id,
    required this.category, // 技术对比 / 文章草稿 / 经营周报 / 直播纪要
    required this.title,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String category;
  final String title;
  final String content;
  final String createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category,
    'title': title,
    'content': content,
    'createdAt': createdAt,
  };

  factory XiaoJiaArtifact.fromJson(Map<String, dynamic> j) => XiaoJiaArtifact(
    id: (j['id'] as String?) ?? '',
    category: (j['category'] as String?) ?? '技术对比',
    title: (j['title'] as String?) ?? '',
    content: (j['content'] as String?) ?? '',
    createdAt: (j['createdAt'] as String?) ?? '刚刚',
  );
}

@immutable
class XiaoJiaActivityLog {
  const XiaoJiaActivityLog({
    required this.id,
    required this.title,
    required this.detail,
    required this.timeLabel,
  });

  final String id;
  final String title;
  final String detail;
  final String timeLabel;
}
