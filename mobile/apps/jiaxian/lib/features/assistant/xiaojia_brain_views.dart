import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import '../agent_terminal/agent_hub_service.dart';
import 'hitl_approval_sheet.dart';
import 'xiaojia_avatar.dart';
import 'xiaojia_models.dart';
import 'xiaojia_store.dart';

/// Tab 3 of XiaoJia Workbench: 技能（WorkBuddy-style Experts/Skills + 4 Connected
/// Connectors + 6 Scheduled Automation Templates + Muse-style Growth Goals）.
class XiaoJiaSkillsView extends StatelessWidget {
  const XiaoJiaSkillsView({
    super.key,
    required this.store,
    required this.onRunPrompt,
  });

  final XiaoJiaStore store;
  final ValueChanged<String> onRunPrompt;

  @override
  Widget build(BuildContext context) {
    final hub = AgentHubController.instance;
    final canViewGlobalOps = hub.manifest.canViewGlobalMetrics;
    final canViewAnyOps = hub.manifest.canViewAnyOps;
    final visibleSkills = canViewGlobalOps
        ? XiaoJiaStore.builtinSkills
        : XiaoJiaStore.builtinSkills
            .where((s) => s.id != 'skill-ops-diag' && s.id != 'skill-weekly')
            .toList();
    final visibleAutomations = canViewGlobalOps
        ? store.automations
        : store.automations
            .where((a) => !a.title.contains('运营') && !a.title.contains('沉默读者'))
            .toList();
    final connectors = <String>[
      '26 领域频道内容库',
      '稼先热榜与直播',
      if (canViewAnyOps) '运营分析大盘 8081',
      '个人收藏与草稿箱',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Connected Internal Connectors (green online dot)
        JiaxianCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    CupertinoIcons.link,
                    size: 15,
                    color: JiaxianColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '已挂载稼先数据连接器 (${connectors.length})',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in connectors) _ConnectorPill(label: c),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        const Text(
          '稼先专家与技能库（点选即执行）',
          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final skill in visibleSkills)
          OpticalWaterRipple(
            borderRadius: BorderRadius.circular(18),
            onTap: () => onRunPrompt(skill.presetPrompt),
            child: JiaxianCard(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          skill.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        skill.usageCount,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: JiaxianColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: JiaxianColors.primarySoft,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      skill.roleTag,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: JiaxianColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    skill.description,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: JiaxianColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),

        const SizedBox(height: 14),
        const Text(
          '定时巡检与自动化模板（一键开关）',
          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final auto in visibleAutomations)
          JiaxianCard(
            margin: const EdgeInsets.only(bottom: 9),
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              auto.title,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${auto.schedule} · ${auto.description}',
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: JiaxianColors.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () => onRunPrompt(auto.prompt),
                        child: const Text(
                          '立即试跑一次 →',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: JiaxianColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Switch.adaptive(
                  value: auto.enabled,
                  activeTrackColor: JiaxianColors.primary,
                  onChanged: (v) => store.toggleAutomation(auto.id, v),
                ),
              ],
            ),
          ),

        const SizedBox(height: 14),
        const Text(
          '个人成长与运营目标（长期追踪）',
          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final g in store.goals)
          JiaxianCard(
            margin: const EdgeInsets.only(bottom: 9),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: JiaxianColors.surfaceGrouped,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        g.category,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: JiaxianColors.inkSecondary,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${(g.progress * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        fontFeatures: JiaxianTheme.tabularFigures,
                        color: JiaxianColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  g.title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  g.progressText,
                  style: const TextStyle(
                    fontSize: 12,
                    color: JiaxianColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: g.progress,
                    minHeight: 5,
                    color: JiaxianColors.primary,
                    backgroundColor: JiaxianColors.surfaceGrouped,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ConnectorPill extends StatelessWidget {
  const _ConnectorPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: JiaxianColors.surfaceGrouped,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: JiaxianColors.positive,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: JiaxianColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tab 4 of XiaoJia Workbench: 透明大脑（Avatar Studio + LLM Provider Setup
/// [DeepSeek / MiniMax / Qwen / Kimi] + SOUL & Memory Dual Cards + Approvals + Artifacts）.
class XiaoJiaBrainView extends StatefulWidget {
  const XiaoJiaBrainView({super.key, required this.store});

  final XiaoJiaStore store;

  @override
  State<XiaoJiaBrainView> createState() => _XiaoJiaBrainViewState();
}

class _XiaoJiaBrainViewState extends State<XiaoJiaBrainView> {
  late LlmProviderId _editingProvider = widget.store.providerId;
  late String _editingModel = widget.store.selectedModel;
  late final TextEditingController _apiKeyCtrl = TextEditingController(
    text: widget.store.apiKeyFor(widget.store.providerId),
  );
  bool _obscureKey = true;
  XiaoJiaAction _previewAction = XiaoJiaAction.idle;
  late String _syncedAccountId = widget.store.activeAccountId;
  late LlmProviderId _syncedProvider = widget.store.providerId;
  late String _syncedKey = widget.store.apiKeyFor(widget.store.providerId);

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_syncLlmFormFromStore);
    AgentHubController.instance.addListener(_syncLlmFormFromStore);
  }

  void _syncLlmFormFromStore() {
    if (!mounted) return;
    final acc = widget.store.activeAccountId;
    final prov = widget.store.providerId;
    final key = widget.store.apiKeyFor(prov);
    final accountChanged = acc != _syncedAccountId;
    if (accountChanged || prov != _syncedProvider || key != _syncedKey) {
      _syncedAccountId = acc;
      _syncedProvider = prov;
      _syncedKey = key;
      setState(() {
        _editingProvider = prov;
        _editingModel = widget.store.selectedModel;
        _apiKeyCtrl.text = key;
        if (accountChanged) {
          _obscureKey = true;
        }
      });
    }
  }

  @override
  void dispose() {
    widget.store.removeListener(_syncLlmFormFromStore);
    AgentHubController.instance.removeListener(_syncLlmFormFromStore);
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  void _selectProvider(LlmProviderId id) {
    final spec = LlmProviderSpec.byId(id);
    setState(() {
      _editingProvider = id;
      _editingModel = spec.models.first;
      _apiKeyCtrl.text = widget.store.apiKeyFor(id);
    });
    if (id == LlmProviderId.offline) {
      widget.store.configureLlm(
        provider: LlmProviderId.offline,
        model: spec.models.first,
      );
    }
  }

  void _openSoulEditor() {
    final ctrl = TextEditingController(text: widget.store.soulPrompt);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          12,
          0,
          12,
          MediaQuery.viewInsetsOf(ctx).bottom + 14,
        ),
        child: LiquidGlassSurface(
          radius: 26,
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '编辑小稼 SOUL（人格与协作原则）',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                maxLines: 5,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: JiaxianColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: JiaxianColors.primary,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () async {
                      await widget.store.updateSoul(ctrl.text);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: const Text('保存 SOUL'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openMemorySheet() {
    final ctrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ListenableBuilder(
        listenable: Listenable.merge([
          widget.store,
          AgentHubController.instance,
        ]),
        builder: (ctx, _) {
          final hub = AgentHubController.instance;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              12,
              0,
              12,
              MediaQuery.viewInsetsOf(ctx).bottom + 14,
            ),
            child: LiquidGlassSurface(
              radius: 26,
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${hub.manifest.agentName}的长期记忆 (${widget.store.memories.length})',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        key: const Key('xiaojia.memory_scope_badge'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: hub.manifest.isPersonalTier
                              ? const Color(0xFFDCFCE7)
                              : JiaxianColors.primarySoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          hub.manifest.memoryScopeLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: hub.manifest.isPersonalTier
                                ? const Color(0xFF15803D)
                                : JiaxianColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < widget.store.memories.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          if (i < widget.store.memoryEntries.length)
                            Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: JiaxianColors.primarySoft,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                widget.store.memoryEntries[i].sourceTagLabel,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: JiaxianColors.primary,
                                ),
                              ),
                            ),
                          Expanded(
                            child: Text(
                              widget.store.memories[i],
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              CupertinoIcons.trash,
                              size: 15,
                              color: JiaxianColors.inkMuted,
                            ),
                            onPressed: () => widget.store.removeMemoryAt(i),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: ctrl,
                          decoration: InputDecoration(
                            hintText: '补充一条当前空间隔离记忆…',
                            isDense: true,
                            filled: true,
                            fillColor: JiaxianColors.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: JiaxianColors.primary,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () async {
                          if (ctrl.text.trim().isEmpty) return;
                          await widget.store.addMemory(ctrl.text);
                          ctrl.clear();
                        },
                        child: const Text('记住'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = LlmProviderSpec.byId(_editingProvider);

    return ListenableBuilder(
      listenable: AgentHubController.instance,
      builder: (context, _) {
        final hub = AgentHubController.instance;
        final domainSpec = hub.mySpec;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. 领域子 Agent 唯一官方身份与 1+1 权限治理卡（无多皮肤切换，锁定沙盘同款形象）
            JiaxianCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          setState(() {
                            _previewAction = _previewAction == XiaoJiaAction.happy
                                ? XiaoJiaAction.run
                                : _previewAction == XiaoJiaAction.run
                                ? XiaoJiaAction.idle
                                : XiaoJiaAction.happy;
                          });
                        },
                        child: XiaoJiaAvatar(
                          store: widget.store,
                          size: 72,
                          actionOverride: _previewAction,
                          showGroundShadow: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hub.manifest.isChannelTier
                                  ? '${domainSpec.name} Agent · ${domainSpec.mascotTitle}'
                                  : '${hub.manifest.agentName} · ${widget.store.currentAvatar.name}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              hub.manifest.isChannelTier
                                  ? '直属总控：小稼 · 1+1 搭档：${hub.accountDisplayName}'
                                  : '${hub.manifest.roleTierLabel} · ${hub.accountDisplayName}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: JiaxianColors.inkSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 5,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: domainSpec.color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    hub.manifest.isChannelTier
                                        ? '🔒 只读「${domainSpec.name}」本频道'
                                        : (hub.manifest.canViewGlobalMetrics
                                            ? '🌐 全站总控权限 (L0)'
                                            : '🛡️ 个人私有数据域 (${hub.manifest.roleTierLabel})'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: domainSpec.color,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: hub.togglePartnerMode,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: hub.myPartnerMode == 'human'
                                          ? const Color(0xFFDCFCE7)
                                          : const Color(0xFFE2E8F0),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      hub.myPartnerMode == 'human' ? '🙋 负责人在席' : '🤖 Agent 托管中',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: hub.myPartnerMode == 'human'
                                            ? const Color(0xFF15803D)
                                            : const Color(0xFF475569),
                                      ),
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
                  const SizedBox(height: 12),
                  if (hub.manifest.allowSkinPicker) ...[
                    const Text(
                      '萌宠形象皮肤（总控 / 个人分身专享）',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: JiaxianColors.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.05,
                      children: [
                        for (final p in XiaoJiaAvatarPreset.presets)
                          GestureDetector(
                            key: Key('xiaojia.avatar.${p.id}'),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              widget.store.setAvatarPreset(p.id);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: widget.store.avatarPresetId == p.id
                                    ? JiaxianColors.primarySoft
                                    : JiaxianColors.surfaceGrouped,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: widget.store.avatarPresetId == p.id
                                      ? JiaxianColors.primary
                                      : Colors.transparent,
                                  width: 1.4,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  XiaoJiaAvatar(
                                    store: widget.store,
                                    presetOverride: p,
                                    size: 40,
                                    showGroundShadow: false,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    p.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                    decoration: BoxDecoration(
                      color: JiaxianColors.surfaceGrouped,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '🛡️ 领域治理护栏：当前形象为「${domainSpec.name}」官方唯一专属形象（与练秋湖沙盘一致）；所有发帖、互推与合规处置均须经 ${hub.accountDisplayName} 确认后生效。',
                      style: const TextStyle(fontSize: 11.5, height: 1.45, color: JiaxianColors.inkSecondary),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '领域浮宠待命模式',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    '默认侧边安静待命：不自动漫游，单击唤醒导读并展示悬浮窗，双击秒开本领域工作台',
                    style: TextStyle(fontSize: 11.5, color: JiaxianColors.inkMuted),
                  ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final entry in const [
                    (XiaoJiaPetMode.roam, '侧边待命·点击漫游'),
                    (XiaoJiaPetMode.peek, '仅角落探头'),
                    (XiaoJiaPetMode.hidden, '隐藏浮宠'),
                  ])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            widget.store.setPetMode(entry.$1);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: widget.store.petMode == entry.$1
                                  ? JiaxianColors.primary
                                  : JiaxianColors.surfaceGrouped,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              entry.$2,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: widget.store.petMode == entry.$1
                                    ? Colors.white
                                    : JiaxianColors.inkSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                '导读悬浮窗位置',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              const Text(
                '默认跟随萌宠身旁（对话气泡感）；也可设为底部居中固定，连续点「下一条」更顺手',
                style: TextStyle(fontSize: 11.5, color: JiaxianColors.inkMuted),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final entry in const [
                    (XiaoJiaGuidePosition.follow, '跟随萌宠（默认）'),
                    (XiaoJiaGuidePosition.dock, '底部居中固定'),
                  ])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            widget.store.setGuidePosition(entry.$1);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: widget.store.guidePosition == entry.$1
                                  ? JiaxianColors.primary
                                  : JiaxianColors.surfaceGrouped,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              entry.$2,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: widget.store.guidePosition == entry.$1
                                    ? Colors.white
                                    : JiaxianColors.inkSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. LLM Model Provider Configuration (Offline + DeepSeek / MiniMax / Qwen / Kimi)
        JiaxianCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    CupertinoIcons.sparkles,
                    size: 17,
                    color: JiaxianColors.primary,
                  ),
                  SizedBox(width: 8),
                  Text(
                    '推理引擎与大模型配置',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                widget.store.engineStatusNote,
                style: const TextStyle(
                  fontSize: 12,
                  color: JiaxianColors.inkSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in LlmProviderSpec.all)
                    ChoiceChip(
                      key: Key('xiaojia.provider.${p.id.name}'),
                      label: Text(p.displayName),
                      selected: _editingProvider == p.id,
                      onSelected: (_) => _selectProvider(p.id),
                    ),
                ],
              ),
              if (_editingProvider != LlmProviderId.offline) ...[
                const SizedBox(height: 12),
                Text(
                  '系统已预置接口地址：${spec.baseUrl}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: JiaxianColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final m in spec.models)
                      ChoiceChip(
                        label: Text(m, style: const TextStyle(fontSize: 12)),
                        selected: _editingModel == m,
                        onSelected: (_) => setState(() => _editingModel = m),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('xiaojia.api_key'),
                        controller: _apiKeyCtrl,
                        obscureText: _obscureKey,
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: spec.keyHint,
                          isDense: true,
                          filled: true,
                          fillColor: JiaxianColors.surfaceGrouped,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureKey
                                  ? CupertinoIcons.eye
                                  : CupertinoIcons.eye_slash,
                              size: 16,
                            ),
                            onPressed: () =>
                                setState(() => _obscureKey = !_obscureKey),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      key: const Key('xiaojia.save_llm'),
                      style: FilledButton.styleFrom(
                        backgroundColor: JiaxianColors.primary,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () async {
                        await widget.store.configureLlm(
                          provider: _editingProvider,
                          model: _editingModel,
                          apiKey: _apiKeyCtrl.text,
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '已切换至 ${spec.displayName}（$_editingModel）',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: const Text('启用'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Muse-inspired SOUL & Memory Transparent Dual Cards
        Row(
          children: [
            Expanded(
              child: OpticalWaterRipple(
                borderRadius: BorderRadius.circular(20),
                onTap: _openSoulEditor,
                child: Container(
                  height: 112,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFC02A3E), Color(0xFF8C1C2B)],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SOUL',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${hub.manifest.agentName}人格与协作原则\n点按自定义编辑',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OpticalWaterRipple(
                borderRadius: BorderRadius.circular(20),
                onTap: _openMemorySheet,
                child: Container(
                  height: 112,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1F38B8), Color(0xFF3E63D9)],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '记忆',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${hub.manifest.memoryScopeLabel}\n已记住 ${widget.store.memories.length} 条 · 点按增删',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Phase 4: L3_CONFIRM 跨端安全审批区（仅 L0 管理员渲染，非管理员零噪音）
        if (hub.manifest.canViewAuditLog) ...[
          HitlApprovalCard(
            approvals: hub.pendingApprovals,
            canOperate: hub.canMutate('admin.permissions.manage'),
          ),
          const SizedBox(height: 14),
        ],

        // 4. Artifacts Library (交付产物库)
        Text(
          '交付产物库 (${widget.store.artifacts.length})',
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final art in widget.store.artifacts)
          JiaxianCard(
            margin: const EdgeInsets.only(bottom: 9),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: JiaxianColors.primarySoft,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        art.category,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: JiaxianColors.primary,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      art.createdAt,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: JiaxianColors.inkMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  art.title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  art.content,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: JiaxianColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 14),
        // 5. Transparent Activity Trace
        Text(
          '后台活动轨迹 (${widget.store.activityLogs.length})',
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        JiaxianCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              for (var i = 0; i < widget.store.activityLogs.length; i++) ...[
                if (i > 0) const Divider(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      size: 16,
                      color: JiaxianColors.positive,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.store.activityLogs[i].title,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.store.activityLogs[i].detail,
                            style: const TextStyle(
                              fontSize: 12,
                              color: JiaxianColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      widget.store.activityLogs[i].timeLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: JiaxianColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
      },
    );
  }
}
