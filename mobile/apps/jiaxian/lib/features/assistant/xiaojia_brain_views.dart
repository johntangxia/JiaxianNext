import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Connected Internal Connectors (green online dot)
        JiaxianCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    CupertinoIcons.link,
                    size: 15,
                    color: JiaxianColors.primary,
                  ),
                  SizedBox(width: 6),
                  Text(
                    '已挂载稼先数据连接器 (4)',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [
                  _ConnectorPill(label: '28 频道内容库'),
                  _ConnectorPill(label: '稼先热榜与直播'),
                  _ConnectorPill(label: '运营分析大盘 8081'),
                  _ConnectorPill(label: '个人收藏与草稿箱'),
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
        for (final skill in XiaoJiaStore.builtinSkills)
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
        for (final auto in store.automations)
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

  @override
  void dispose() {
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
        listenable: widget.store,
        builder: (ctx, _) => Padding(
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
                Text(
                  '小稼的长期记忆 (${widget.store.memories.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                for (var i = 0; i < widget.store.memories.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '• ${widget.store.memories[i]}',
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
                          hintText: '补充一条偏好，或粘贴其他 AI 的记忆…',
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
        ),
      ),
    );
  }

  void _openCustomMediaDialog() {
    final imgCtrl = TextEditingController(
      text: widget.store.customImagePath ?? '',
    );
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
                '自定义小稼图片 / 视频路径',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                '填入本机图片路径（PNG/JPG）即可替换小稼形象；Web 端支持直接拖拽本地图片与 MP4 视频。',
                style: TextStyle(fontSize: 12, color: JiaxianColors.inkMuted),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: imgCtrl,
                decoration: InputDecoration(
                  hintText: '/path/to/custom_avatar.png',
                  filled: true,
                  fillColor: JiaxianColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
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
                      await widget.store.setCustomAvatarMedia(
                        imagePath: imgCtrl.text.trim(),
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: const Text('应用自定义形象'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = LlmProviderSpec.byId(_editingProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Avatar Studio (8 3D Companions + Liquid Crystal Orb + Peek Switch)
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
                          '${widget.store.nickname} · ${widget.store.currentAvatar.name}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.store.currentAvatar.personaTag,
                          style: const TextStyle(
                            fontSize: 12,
                            color: JiaxianColors.inkSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 5,
                          runSpacing: 4,
                          children: [
                            for (final entry in const [
                              (XiaoJiaAction.idle, '待机'),
                              (XiaoJiaAction.run, '跑动'),
                              (XiaoJiaAction.happy, '欢跃'),
                              (XiaoJiaAction.peek, '探头'),
                              (XiaoJiaAction.think, '思考'),
                            ])
                              GestureDetector(
                                onTap: () =>
                                    setState(() => _previewAction = entry.$1),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _previewAction == entry.$1
                                        ? JiaxianColors.primarySoft
                                        : JiaxianColors.surfaceGrouped,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: _previewAction == entry.$1
                                          ? JiaxianColors.primary
                                          : Colors.transparent,
                                    ),
                                  ),
                                  child: Text(
                                    entry.$2,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: _previewAction == entry.$1
                                          ? JiaxianColors.primary
                                          : JiaxianColors.inkSecondary,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _openCustomMediaDialog,
                    child: const Text('自定义'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: XiaoJiaAvatarPreset.presets.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 0.92,
                ),
                itemBuilder: (_, i) {
                  final p = XiaoJiaAvatarPreset.presets[i];
                  final selected =
                      widget.store.avatarPresetId == p.id &&
                      (widget.store.customImagePath?.isEmpty ?? true);
                  return GestureDetector(
                    key: Key('xiaojia.avatar.${p.id}'),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.store.setAvatarPreset(p.id);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: selected
                            ? JiaxianColors.primarySoft
                            : JiaxianColors.surfaceGrouped,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: selected
                              ? JiaxianColors.primary
                              : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          XiaoJiaAvatar(
                            store: widget.store,
                            size: 54,
                            presetOverride: p,
                            actionOverride: XiaoJiaAction.idle,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: selected
                                  ? JiaxianColors.primary
                                  : JiaxianColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              const Text(
                '全局小稼漫游模式',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              const Text(
                '默认侧边安静待命：不自动漫游，单击唤醒导读并展示悬浮窗，双击秒开工作台',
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
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SOUL',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        '小稼人格与协作原则\n点按自定义编辑',
                        style: TextStyle(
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
                        '已记住 ${widget.store.memories.length} 条偏好\n透明可增删',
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
          ],
        ),
        const SizedBox(height: 14),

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
  }
}
