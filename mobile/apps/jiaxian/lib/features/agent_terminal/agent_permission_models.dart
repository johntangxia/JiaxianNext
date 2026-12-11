import 'dart:convert';
import 'package:flutter/foundation.dart';

enum AgentAutonomyLevel {
  l1Auto('L1_AUTO'),
  l2Draft('L2_DRAFT'),
  l3Confirm('L3_CONFIRM'),
  l4Forbidden('L4_FORBIDDEN');

  const AgentAutonomyLevel(this.wire);
  final String wire;

  static AgentAutonomyLevel parse(String? raw) {
    for (final v in values) {
      if (v.wire == raw) return v;
    }
    return AgentAutonomyLevel.l1Auto;
  }
}

@immutable
class DemoAccountItem {
  const DemoAccountItem({
    required this.accountId,
    required this.displayName,
    required this.title,
    required this.roleBucket,
    required this.tierLabel,
    required this.primaryChannel,
    required this.primaryChannelName,
  });

  final String accountId;
  final String displayName;
  final String title;
  final String roleBucket;
  final String tierLabel;
  final String primaryChannel;
  final String primaryChannelName;

  factory DemoAccountItem.fromJson(Map<String, dynamic> j) => DemoAccountItem(
        accountId: j['accountId'] as String? ?? '',
        displayName: j['displayName'] as String? ?? '',
        title: j['title'] as String? ?? '',
        roleBucket: j['roleBucket'] as String? ?? 'member',
        tierLabel: j['tierLabel'] as String? ?? '普通用户 (L2)',
        primaryChannel: j['primaryChannel'] as String? ?? '',
        primaryChannelName: j['primaryChannelName'] as String? ?? '',
      );
}

@immutable
class DemoDirectoryPage {
  const DemoDirectoryPage({
    required this.featured,
    required this.items,
    required this.total,
    required this.counts,
  });

  final List<DemoAccountItem> featured;
  final List<DemoAccountItem> items;
  final int total;
  final Map<String, int> counts;

  factory DemoDirectoryPage.fromJson(Map<String, dynamic> j) {
    final rawCounts = j['counts'] as Map<String, dynamic>? ?? const {};
    return DemoDirectoryPage(
      featured: (j['featured'] as List<dynamic>? ?? const [])
          .map((e) => DemoAccountItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      items: (j['items'] as List<dynamic>? ?? const [])
          .map((e) => DemoAccountItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: (j['total'] as num?)?.toInt() ?? 0,
      counts: {
        for (final entry in rawCounts.entries)
          entry.key: (entry.value as num?)?.toInt() ?? 0,
      },
    );
  }
}

@immutable
class AgentContextSummary {
  const AgentContextSummary({
    required this.contextId,
    required this.tier,
    required this.label,
    required this.channelId,
    required this.memoryNamespace,
  });

  final String contextId;
  final String tier;
  final String label;
  final String? channelId;
  final String memoryNamespace;

  bool get isPersonal => tier == 'L2_PERSONAL';

  factory AgentContextSummary.fromJson(Map<String, dynamic> j) =>
      AgentContextSummary(
        contextId: j['contextId'] as String? ?? '',
        tier: j['tier'] as String? ?? 'L2_PERSONAL',
        label: j['label'] as String? ?? '',
        channelId: j['channelId'] as String?,
        memoryNamespace: j['memoryNamespace'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'contextId': contextId,
        'tier': tier,
        'label': label,
        'channelId': channelId,
        'memoryNamespace': memoryNamespace,
      };
}

@immutable
class ScopedMemoryItem {
  const ScopedMemoryItem({
    required this.id,
    required this.namespace,
    required this.text,
    required this.source,
    required this.createdBy,
    required this.createdByName,
    required this.createdAt,
  });

  final String id;
  final String namespace;
  final String text;
  final String source;
  final String createdBy;
  final String createdByName;
  final String createdAt;

  String get sourceTagLabel => switch (source) {
        'pdca_playbook' => 'PDCA 战果',
        'handover' => '换岗交接',
        'seminar_adopted' => '研讨采纳',
        'seminar_note' => '研讨笔记',
        'manual' => '手动',
        _ => '默认',
      };

  factory ScopedMemoryItem.fromJson(Map<String, dynamic> j) => ScopedMemoryItem(
        id: j['id'] as String? ?? '',
        namespace: j['namespace'] as String? ?? '',
        text: j['text'] as String? ?? '',
        source: j['source'] as String? ?? 'manual',
        createdBy: j['createdBy'] as String? ?? '',
        createdByName: j['createdByName'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'namespace': namespace,
        'text': text,
        'source': source,
        'createdBy': createdBy,
        'createdByName': createdByName,
        'createdAt': createdAt,
      };
}

@immutable
class CertifiedExpertItem {
  const CertifiedExpertItem({
    required this.accountId,
    required this.displayName,
    required this.title,
    required this.channelId,
    required this.channelName,
  });

  final String accountId;
  final String displayName;
  final String title;
  final String channelId;
  final String channelName;

  factory CertifiedExpertItem.fromJson(Map<String, dynamic> j) =>
      CertifiedExpertItem(
        accountId: j['accountId'] as String? ?? '',
        displayName: j['displayName'] as String? ?? '',
        title: j['title'] as String? ?? '',
        channelId: j['channelId'] as String? ?? '',
        channelName: j['channelName'] as String? ?? '',
      );
}

@immutable
class SeminarInvitation {
  const SeminarInvitation({
    required this.id,
    required this.channelId,
    required this.channelName,
    required this.topic,
    required this.question,
    required this.inviterAccountId,
    required this.inviterName,
    required this.expertAccountId,
    required this.expertName,
    required this.status,
    required this.draftText,
    required this.referencedMemoryCount,
    required this.finalText,
    required this.createdAt,
  });

  final String id;
  final String channelId;
  final String channelName;
  final String topic;
  final String question;
  final String inviterAccountId;
  final String inviterName;
  final String expertAccountId;
  final String expertName;
  final String status; // invited | draft_ready | submitted | adopted
  final String draftText;
  final int referencedMemoryCount;
  final String finalText;
  final String createdAt;

  bool get isPendingForExpert => status == 'invited' || status == 'draft_ready';

  String get statusLabel => switch (status) {
        'invited' => '待预研',
        'draft_ready' => '私密草稿就绪',
        'submitted' => '专家已确认回传',
        'adopted' => '已采纳入频道资产',
        _ => status,
      };

  factory SeminarInvitation.fromJson(Map<String, dynamic> j) =>
      SeminarInvitation(
        id: j['id'] as String? ?? '',
        channelId: j['channelId'] as String? ?? '',
        channelName: j['channelName'] as String? ?? '',
        topic: j['topic'] as String? ?? '',
        question: j['question'] as String? ?? '',
        inviterAccountId: j['inviterAccountId'] as String? ?? '',
        inviterName: j['inviterName'] as String? ?? '',
        expertAccountId: j['expertAccountId'] as String? ?? '',
        expertName: j['expertName'] as String? ?? '',
        status: j['status'] as String? ?? 'invited',
        draftText: j['draftText'] as String? ?? '',
        referencedMemoryCount:
            (j['referencedMemoryCount'] as num?)?.toInt() ?? 0,
        finalText: j['finalText'] as String? ?? '',
        createdAt: j['createdAt'] as String? ?? '',
      );
}

@immutable
class HitlApprovalItem {
  const HitlApprovalItem({
    required this.id,
    required this.action,
    required this.scope,
    required this.capability,
    required this.actionType,
    required this.requesterAccountId,
    required this.requesterName,
    required this.requesterActorType,
    required this.payloadSummary,
    required this.status,
    this.createdAt = '',
  });

  final String id;
  final String action;
  final String scope;
  final String capability;
  final String actionType;
  final String requesterAccountId;
  final String requesterName;
  final String requesterActorType;
  final String payloadSummary;
  final String status; // pending | approved | consumed | rejected
  final String createdAt;

  bool get isPending => status == 'pending';

  String get statusLabel {
    switch (status) {
      case 'pending':
        return '待你确认';
      case 'approved':
        return '已批准执行 ✓';
      case 'consumed':
        return '已核销执行 ✓';
      case 'rejected':
      default:
        return '已驳回';
    }
  }

  factory HitlApprovalItem.fromJson(Map<String, dynamic> j) => HitlApprovalItem(
        id: j['id'] as String? ?? '',
        action: j['action'] as String? ?? '',
        scope: j['scope'] as String? ?? 'L3_CONFIRM',
        capability: j['capability'] as String? ?? '',
        actionType: j['actionType'] as String? ?? '',
        requesterAccountId: j['requesterAccountId'] as String? ?? '',
        requesterName: j['requesterName'] as String? ?? '',
        requesterActorType: j['requesterActorType'] as String? ?? 'agent',
        payloadSummary: j['payloadSummary'] as String? ?? '',
        status: j['status'] as String? ?? 'pending',
        createdAt: j['createdAt'] as String? ?? '',
      );
}

@immutable
class PermissionManifest {
  const PermissionManifest({
    required this.accountId,
    required this.displayName,
    required this.title,
    required this.roleBucket,
    required this.roleTierLabel,
    required this.contextId,
    required this.tier,
    required this.manifestVersion,
    required this.memoryNamespace,
    required this.dataScopeLevel,
    required this.channelIds,
    required this.canViewGlobalMetrics,
    required this.canViewAuditLog,
    required this.capabilities,
    required this.actionPolicy,
    required this.agentName,
    required this.roleTitle,
    required this.mascotType,
    required this.mascotId,
    required this.allowSkinPicker,
    required this.allowedTabs,
  });

  final String accountId;
  final String displayName;
  final String title;
  final String roleBucket;
  final String roleTierLabel;
  final String contextId;
  final String tier; // L0_GLOBAL | L1_CHANNEL | L2_PERSONAL
  final int manifestVersion;
  final String memoryNamespace;
  final String dataScopeLevel; // all | channel | self
  final List<String> channelIds;
  final bool canViewGlobalMetrics;
  final bool canViewAuditLog;
  final Set<String> capabilities;
  final Map<String, AgentAutonomyLevel> actionPolicy;
  final String agentName;
  final String roleTitle;
  final String mascotType; // xiaojia | channel | personal
  final String mascotId;
  final bool allowSkinPicker;
  final List<String> allowedTabs;

  bool hasCapability(String id) => capabilities.contains(id);

  /// 离线态强制执行 Fail-Closed：断网时对 L3_CONFIRM / L4_FORBIDDEN 写能力恒返 false。
  bool canMutate(String id, {required bool online}) {
    if (!hasCapability(id)) return false;
    final level = actionPolicy[id] ?? AgentAutonomyLevel.l1Auto;
    if (!online &&
        (level == AgentAutonomyLevel.l3Confirm ||
            level == AgentAutonomyLevel.l4Forbidden)) {
      return false;
    }
    return true;
  }

  bool get isChannelTier => tier == 'L1_CHANNEL';
  bool get isPersonalTier => tier == 'L2_PERSONAL';
  bool get canViewAnyOps =>
      hasCapability('analytics.global.read') ||
      hasCapability('analytics.channel.read');
  bool get canViewSandbox => hasCapability('sandbox.view');
  bool get canCollabInbox =>
      hasCapability('sandbox.view') || hasCapability('pdca.channel.execute');
  bool get canInviteExpert => hasCapability('seminar.invite_expert');
  bool get canParticipateSeminar => hasCapability('seminar.participate');

  String get memoryScopeLabel {
    if (memoryNamespace == 'global') return '🌐 全站组织记忆';
    if (memoryNamespace.startsWith('channel:')) {
      final ch = agentName.replaceAll(RegExp(r'\s*Agent$'), '');
      return '🏢 ${ch.isNotEmpty ? ch : memoryNamespace.substring(8)}频道组织资产';
    }
    return '🔒 个人私有记忆';
  }

  factory PermissionManifest.fromJson(Map<String, dynamic> j) {
    final ds = j['dataScope'] as Map<String, dynamic>? ?? const {};
    final ui = j['uiProfile'] as Map<String, dynamic>? ?? const {};
    final rawPolicy = j['actionPolicy'] as Map<String, dynamic>? ?? const {};
    final caps = (j['capabilities'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toSet();
    return PermissionManifest(
      accountId: j['accountId'] as String? ?? 'acc_admin_01',
      displayName: j['displayName'] as String? ?? '林致远',
      title: j['title'] as String? ?? '社区成员',
      roleBucket: j['roleBucket'] as String? ?? 'member',
      roleTierLabel: j['roleTierLabel'] as String? ?? '普通用户 (L2)',
      contextId: j['contextId'] as String? ?? 'personal:default',
      tier: j['tier'] as String? ?? 'L2_PERSONAL',
      manifestVersion: (j['manifestVersion'] as num?)?.toInt() ?? 1,
      memoryNamespace: j['memoryNamespace'] as String? ?? 'personal:default',
      dataScopeLevel: ds['level'] as String? ?? 'self',
      channelIds: (ds['channelIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      canViewGlobalMetrics: ds['canViewGlobalMetrics'] == true,
      canViewAuditLog: ds['canViewAuditLog'] == true,
      capabilities: caps,
      actionPolicy: {
        for (final entry in rawPolicy.entries)
          entry.key: AgentAutonomyLevel.parse(entry.value?.toString()),
      },
      agentName: ui['agentName'] as String? ?? '小稼',
      roleTitle: ui['roleTitle'] as String? ?? '稼先社区助手',
      mascotType: ui['mascotType'] as String? ?? 'xiaojia',
      mascotId: ui['mascotId'] as String? ?? 'corgi',
      allowSkinPicker: ui['allowSkinPicker'] == true,
      allowedTabs: (ui['allowedTabs'] as List<dynamic>? ??
              const ['feed', 'chat', 'skills', 'brain'])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'accountId': accountId,
        'displayName': displayName,
        'title': title,
        'roleBucket': roleBucket,
        'roleTierLabel': roleTierLabel,
        'contextId': contextId,
        'tier': tier,
        'manifestVersion': manifestVersion,
        'memoryNamespace': memoryNamespace,
        'dataScope': {
          'level': dataScopeLevel,
          'channelIds': channelIds,
          'canViewGlobalMetrics': canViewGlobalMetrics,
          'canViewAuditLog': canViewAuditLog,
        },
        'capabilities': capabilities.toList(),
        'actionPolicy': {
          for (final e in actionPolicy.entries) e.key: e.value.wire,
        },
        'uiProfile': {
          'agentName': agentName,
          'roleTitle': roleTitle,
          'mascotType': mascotType,
          'mascotId': mascotId,
          'allowSkinPicker': allowSkinPicker,
          'allowedTabs': allowedTabs,
        },
      };

  String toJsonString() => jsonEncode(toJson());

  static PermissionManifest? tryParseJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return PermissionManifest.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  /// 确定性管理员默认 Manifest（用于 Widget 测试环境及初始兼容）。
  factory PermissionManifest.adminDefault() => const PermissionManifest(
        accountId: 'acc_admin_01',
        displayName: '林致远',
        title: '社区总负责人 · 社区管理员',
        roleBucket: 'admin',
        roleTierLabel: '管理员 (L0)',
        contextId: 'global:xiaojia',
        tier: 'L0_GLOBAL',
        manifestVersion: 1,
        memoryNamespace: 'global',
        dataScopeLevel: 'all',
        channelIds: ['*'],
        canViewGlobalMetrics: true,
        canViewAuditLog: true,
        capabilities: {
          'analytics.global.read',
          'analytics.channel.read',
          'sandbox.view',
          'sandbox.dispatch',
          'sandbox.demo_seat',
          'pdca.global.manage',
          'pdca.channel.execute',
          'seminar.invite_expert',
          'seminar.participate',
          'personal.assistant',
          'admin.permissions.manage',
        },
        actionPolicy: {
          'analytics.global.read': AgentAutonomyLevel.l1Auto,
          'analytics.channel.read': AgentAutonomyLevel.l1Auto,
          'sandbox.view': AgentAutonomyLevel.l1Auto,
          'sandbox.dispatch': AgentAutonomyLevel.l3Confirm,
          'sandbox.demo_seat': AgentAutonomyLevel.l1Auto,
          'pdca.global.manage': AgentAutonomyLevel.l3Confirm,
          'pdca.channel.execute': AgentAutonomyLevel.l2Draft,
          'seminar.invite_expert': AgentAutonomyLevel.l2Draft,
          'seminar.participate': AgentAutonomyLevel.l1Auto,
          'personal.assistant': AgentAutonomyLevel.l1Auto,
          'admin.permissions.manage': AgentAutonomyLevel.l4Forbidden,
        },
        agentName: '小稼',
        roleTitle: '稼先社区总控智能体',
        mascotType: 'xiaojia',
        mascotId: 'corgi',
        allowSkinPicker: true,
        allowedTabs: ['feed', 'chat', 'pdca', 'skills', 'brain'],
      );

  /// 离线降级或真机启动前的频道负责人本地预置 Manifest。
  factory PermissionManifest.channelLeadDefault({
    required String channelId,
    required String channelName,
    required String mascotTitle,
    required String displayName,
  }) =>
      PermissionManifest(
        accountId: 'acc_lead_$channelId',
        displayName: displayName,
        title: '$channelName频道负责人',
        roleBucket: 'lead',
        roleTierLabel: '频道负责人 (L1)',
        contextId: 'channel:$channelId',
        tier: 'L1_CHANNEL',
        manifestVersion: 1,
        memoryNamespace: 'channel:$channelId',
        dataScopeLevel: 'channel',
        channelIds: [channelId],
        canViewGlobalMetrics: false,
        canViewAuditLog: false,
        capabilities: const {
          'analytics.channel.read',
          'sandbox.view',
          'sandbox.demo_seat',
          'pdca.channel.execute',
          'seminar.invite_expert',
          'seminar.participate',
          'personal.assistant',
        },
        actionPolicy: const {
          'analytics.channel.read': AgentAutonomyLevel.l1Auto,
          'sandbox.view': AgentAutonomyLevel.l1Auto,
          'sandbox.demo_seat': AgentAutonomyLevel.l1Auto,
          'pdca.channel.execute': AgentAutonomyLevel.l2Draft,
          'seminar.invite_expert': AgentAutonomyLevel.l2Draft,
          'seminar.participate': AgentAutonomyLevel.l1Auto,
          'personal.assistant': AgentAutonomyLevel.l1Auto,
        },
        agentName: '$channelName Agent',
        roleTitle: '$channelName频道负责人 1+1 搭档 · $mascotTitle',
        mascotType: 'channel',
        mascotId: channelId,
        allowSkinPicker: false,
        allowedTabs: const ['feed', 'chat', 'pdca', 'skills', 'brain'],
      );

  /// 普通社区用户默认 Manifest（零运营权限）。
  factory PermissionManifest.memberDefault({
    String accountId = 'acc_member_ai-rd_01',
    String displayName = '苏晴',
    String title = 'AI研发社区全栈开发者',
  }) =>
      PermissionManifest(
        accountId: accountId,
        displayName: displayName,
        title: title,
        roleBucket: 'member',
        roleTierLabel: '普通用户 (L2)',
        contextId: 'personal:$accountId',
        tier: 'L2_PERSONAL',
        manifestVersion: 1,
        memoryNamespace: 'personal:$accountId',
        dataScopeLevel: 'self',
        channelIds: const [],
        canViewGlobalMetrics: false,
        canViewAuditLog: false,
        capabilities: const {'personal.assistant'},
        actionPolicy: const {'personal.assistant': AgentAutonomyLevel.l1Auto},
        agentName: '$displayName的个人分身',
        roleTitle: '稼先社区个人助手',
        mascotType: 'personal',
        mascotId: 'corgi',
        allowSkinPicker: true,
        allowedTabs: const ['feed', 'chat', 'skills', 'brain'],
      );
}
