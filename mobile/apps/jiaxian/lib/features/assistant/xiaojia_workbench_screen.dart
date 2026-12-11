import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/fluid_droplet_bar.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import '../agent_terminal/agent_hub_service.dart';
import '../agent_terminal/agent_terminal_screen.dart';
import '../community/five_year_hub_screens.dart';
import 'seminar_collab_sheet.dart';
import 'xiaojia_avatar.dart';
import 'xiaojia_brain_views.dart';
import 'xiaojia_models.dart';
import 'xiaojia_ops_insights.dart';
import 'xiaojia_store.dart';

/// Fullscreen iOS 27 Liquid Glass「小稼」Personal Assistant Workbench.
///
/// 4 Spring-Droplet Tabs:
/// - `动态`: Muse-style proactive brief Feed (action cards + 28-channel morning brief)
/// - `对话`: WorkBuddy preset prompt pills + Muse 3-option dashed decision cards + Human-in-the-Loop Approval Cards
/// - `技能`: 4 mounted data connectors + 6 built-in skills + 6 scheduled templates + growth goals
/// - `大脑`: Avatar Studio (8 3D companions + Crystal Orb + custom) + LLM Provider setup (DeepSeek/MiniMax/Qwen/Kimi) + SOUL & Memory + Artifacts + Activity Trace
class XiaoJiaWorkbenchScreen extends StatefulWidget {
  const XiaoJiaWorkbenchScreen({
    super.key,
    required this.store,
    this.initialTab = 'chat',
    this.initialPrompt,
  });

  final XiaoJiaStore store;
  final String initialTab;
  final String? initialPrompt;

  @override
  State<XiaoJiaWorkbenchScreen> createState() => _XiaoJiaWorkbenchScreenState();
}

class _XiaoJiaWorkbenchScreenState extends State<XiaoJiaWorkbenchScreen> {
  late String _tab = widget.initialTab;
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _chatScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.store.setWorkbenchOpen(true);
    });
    if (widget.initialPrompt != null &&
        widget.initialPrompt!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _sendPrompt(widget.initialPrompt!);
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.store.setWorkbenchOpen(false);
    });
    _inputCtrl.dispose();
    _chatScroll.dispose();
    super.dispose();
  }

  Future<void> _sendPrompt(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    setState(() => _tab = 'chat');
    _inputCtrl.clear();
    await widget.store.sendUserPrompt(clean);
    if (_chatScroll.hasClients) {
      await _chatScroll.animateTo(
        _chatScroll.position.maxScrollExtent + 180,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _approve(String approvalId) async {
    HapticFeedback.mediumImpact();
    final msg = await widget.store.approveAction(approvalId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, AgentHubController.instance]),
      builder: (context, _) {
        final hub = AgentHubController.instance;
        final showBackstageOps =
            hub.manifest.canViewAnyOps || hub.manifest.canParticipateSeminar;
        final width = MediaQuery.sizeOf(context).width;
        final topPadding = MediaQuery.paddingOf(context).top;
        final bottomPadding = MediaQuery.paddingOf(context).bottom;
        final horizontalPadding = JiaxianLayout.pagePadding(width);

        return Scaffold(
          key: const Key('screen.xiaojia'),
          backgroundColor: JiaxianColors.canvas,
          body: Column(
            children: [
              // Pinned Liquid Glass Header + 4-Tab Spring Droplet Bar (zero scroll bleed!)
              Container(
                width: double.infinity,
                color: JiaxianColors.canvas,
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding.left,
                  topPadding + 6,
                  horizontalPadding.right,
                  8,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: JiaxianLayout.contentMaxWidth(width),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LiquidGlassSurface(
                          pill: true,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          child: Row(
                            children: [
                              OpticalWaterRipple(
                                borderRadius: BorderRadius.circular(999),
                                scrollSafe: false,
                                onTap: () => Navigator.of(context).pop(),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  child: Icon(
                                    CupertinoIcons.chevron_back,
                                    size: 19,
                                    color: JiaxianColors.primary,
                                  ),
                                ),
                              ),
                              XiaoJiaAvatar(
                                store: widget.store,
                                size: 32,
                                showOnlineDot: true,
                                interactive: true,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ListenableBuilder(
                                  listenable: AgentHubController.instance,
                                  builder: (_, _) {
                                    final hub = AgentHubController.instance;
                                    final spec = hub.mySpec;
                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          hub.manifest.isChannelTier
                                              ? '${spec.name} Agent · ${spec.mascotTitle}'
                                              : '${hub.manifest.agentName} · ${widget.store.currentAvatar.name}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.2,
                                          ),
                                        ),
                                        Text(
                                          hub.manifest.isChannelTier
                                              ? '${hub.accountDisplayName} 的 1+1 搭档 · ${widget.store.currentProvider.displayName}'
                                              : '${hub.manifest.memoryScopeLabel} · ${widget.store.currentProvider.displayName}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            color: JiaxianColors.inkMuted,
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                              OpticalWaterRipple(
                                borderRadius: BorderRadius.circular(999),
                                scrollSafe: false,
                                onTap: () => setState(() => _tab = 'brain'),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: JiaxianColors.surfaceGrouped,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Text(
                                    '模型 / 治理',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: JiaxianColors.inkSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Phase 2: 独立紧凑公私视角切换微条（避免 375px 窄屏顶栏 RenderFlex 溢出）
                        ListenableBuilder(
                          listenable: AgentHubController.instance,
                          builder: (_, _) {
                            final hub = AgentHubController.instance;
                            final nextCtx = hub.nextSwitchableContext;
                            if (!hub.hasMultipleContexts || nextCtx == null) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '当前空间：${hub.manifest.memoryScopeLabel}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: JiaxianColors.inkSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    key: const Key('xiaojia.context_switcher'),
                                    onTap: () async {
                                      HapticFeedback.selectionClick();
                                      final ok = await hub.switchContext(nextCtx.contextId);
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            ok
                                                ? '已切换至「${hub.manifest.agentName}」（${hub.manifest.memoryScopeLabel}）'
                                                : '切换视角失败，请检查局域网中枢连接',
                                          ),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: JiaxianColors.primarySoft,
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                          color: JiaxianColors.primary.withValues(alpha: 0.25),
                                        ),
                                      ),
                                      child: Text(
                                        '⇄ ${hub.contextSwitchShortLabel}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: JiaxianColors.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        FluidDropletBar(
                          scrollable: false,
                          height: 40,
                          selectedId: _tab,
                          onSelected: (id) => setState(() => _tab = id),
                          items: [
                            const FluidDropletItem(id: 'feed', label: '动态'),
                            const FluidDropletItem(id: 'chat', label: '对话'),
                            const FluidDropletItem(id: 'skills', label: '技能'),
                            FluidDropletItem(
                              id: 'brain',
                              label: '大脑',
                              badgeCount: widget.store.pendingApprovalCount,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ClipRect(
                  child: _tab == 'chat'
                      ? _buildChatBody(
                          width: width,
                          topPadding: topPadding,
                          bottomPadding: bottomPadding,
                          horizontalPadding: horizontalPadding,
                        )
                      : CustomScrollView(
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          slivers: [
                            SliverPadding(
                              padding: horizontalPadding.copyWith(
                                top: 6,
                                bottom: 48,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth: JiaxianLayout.contentMaxWidth(
                                        width,
                                      ),
                                    ),
                                    child: switch (_tab) {
                                      'feed' => _buildFeedView(),
                                      'skills' => Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (widget.store.hasOpsContext) ...[
                                            _OpsSkillsCard(
                                              tabTitle:
                                                  widget.store.opsTabTitle ??
                                                  '',
                                              onRunPrompt: _sendPrompt,
                                            ),
                                            const SizedBox(height: 12),
                                          ],
                                          if (showBackstageOps) ...[
                                            const XiaoJiaTradeoffMobileCard(),
                                            const SizedBox(height: 12),
                                          ],
                                          XiaoJiaSkillsView(
                                            store: widget.store,
                                            onRunPrompt: _sendPrompt,
                                          ),
                                        ],
                                      ),
                                      'brain' => XiaoJiaBrainView(
                                        store: widget.store,
                                      ),
                                      _ => _buildFeedView(),
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFeedView() {
    final hub = AgentHubController.instance;
    final domainSpec = hub.mySpec;
    final stat = hub.myStat;
    final isPersonal = hub.manifest.isPersonalTier;
    final showBackstageOps =
        hub.manifest.canViewAnyOps || hub.manifest.canParticipateSeminar;
    final briefLine = isPersonal
        ? '${hub.accountDisplayName}，我是你的个人分身（${widget.store.currentAvatar.name}），专注帖子导读、个人知识沉淀与专栏润色，零后台运营打扰。'
        : stat != null
            ? '${hub.accountDisplayName}，我刚巡检完「${domainSpec.name}」本频道：近 4 天发文 ${stat.latePosts} 篇，窗口浏览 ${stat.lateViews}（环比 ${stat.viewChangePct >= 0 ? '+' : ''}${stat.viewChangePct.toStringAsFixed(1)}%）。'
            : '${hub.accountDisplayName}，我是「${domainSpec.name}」专属子 Agent（${domainSpec.mascotTitle}），已与总控小稼保持 1+1 实时联机。';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 个人分身 / 领域子 Agent 头卡（严格按 PermissionManifest 门控，普通用户零后台噪音）
        JiaxianCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  XiaoJiaAvatar(
                    store: widget.store,
                    size: 64,
                    showOnlineDot: true,
                    interactive: true,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPersonal
                              ? '${hub.manifest.agentName} · 个人简报'
                              : '${domainSpec.name} Agent · 本频道简报',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          briefLine,
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.45,
                            color: JiaxianColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (hub.manifest.canViewSandbox && !isPersonal) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: hub.hasPendingCollab
                          ? const Color(0xFFFFF7ED)
                          : domainSpec.color.withValues(alpha: 0.12),
                      foregroundColor: hub.hasPendingCollab
                          ? const Color(0xFFEA580C)
                          : domainSpec.color,
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        CupertinoPageRoute<void>(builder: (_) => const AgentTerminalScreen()),
                      );
                    },
                    icon: Icon(
                      hub.hasPendingCollab ? CupertinoIcons.bell_fill : CupertinoIcons.house_fill,
                      size: 16,
                    ),
                    label: Text(
                      hub.hasPendingCollab
                          ? '📡 收到总控协同指令 · 立即进入 1+1 室内工位'
                          : '进入「${domainSpec.name}」2.5D 1+1 室内工位',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (hub.manifest.canInviteExpert || hub.manifest.canParticipateSeminar) ...[
          const SizedBox(height: 12),
          const SeminarCollabCard(),
        ],
        if (showBackstageOps) ...[
          const SizedBox(height: 12),
          const XiaoJiaBackstageMobileCard(),
        ],
        const SizedBox(height: 12),

        for (final item in widget.store.feedItems)
          JiaxianCard(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(15),
            borderColor: item.isAction
                ? JiaxianColors.primary.withValues(alpha: 0.25)
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: item.isAction
                            ? JiaxianColors.primarySoft
                            : JiaxianColors.surfaceGrouped,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        item.badge,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: item.isAction
                              ? JiaxianColors.primary
                              : JiaxianColors.inkSecondary,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      item.timeLabel,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: JiaxianColors.inkMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  item.summary,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: JiaxianColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => widget.store.toggleFeedLike(item.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Icon(
                          item.liked
                              ? CupertinoIcons.heart_fill
                              : CupertinoIcons.heart,
                          size: 18,
                          color: item.liked
                              ? JiaxianColors.negative
                              : JiaxianColors.inkMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OpticalWaterRipple(
                      borderRadius: BorderRadius.circular(999),
                      scrollSafe: false,
                      onTap: () => _sendPrompt(item.promptOnTap),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: item.isAction
                              ? JiaxianColors.primary
                              : JiaxianColors.surfaceGrouped,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              item.isAction
                                  ? CupertinoIcons.sparkles
                                  : CupertinoIcons.chat_bubble,
                              size: 13.5,
                              color: item.isAction
                                  ? Colors.white
                                  : JiaxianColors.ink,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              item.ctaLabel,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: item.isAction
                                    ? Colors.white
                                    : JiaxianColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildChatBody({
    required double width,
    required double topPadding,
    required double bottomPadding,
    required EdgeInsets horizontalPadding,
  }) {
    final ch = AgentHubController.instance.mySpec.name;
    final presets = [
      ('本频道诊断', '诊断「$ch」频道近 4 天流量与互动变化，给出 3 个可执行的 1+1 改进建议'),
      ('长文润色', '帮我把这段「$ch」实战笔记润色成结构清晰的技术专栏草稿，突出架构与实测数据'),
      ('跨频道互推', '帮我起草一份向总控小稼提报的「$ch」跨频道详情页互推申请方案'),
      ('本频道周报', '生成一份「$ch」频道本周运营与内容周报，总结头号热帖与下周重点'),
      ('课题预研', '围绕「$ch」当前最热技术议题，帮我整理一份跨领域 1+1 研讨预研简报'),
    ];

    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _chatScroll,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: horizontalPadding.copyWith(
              top: 6,
              bottom: 18,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: JiaxianLayout.contentMaxWidth(width),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.store.hasOpsContext) ...[
                        _OpsContextChips(
                          tabTitle: widget.store.opsTabTitle ?? '',
                          onRunPrompt: _sendPrompt,
                        ),
                        const SizedBox(height: 8),
                      ],
                      // WorkBuddy-style quick scenario chips
                      SizedBox(
                        height: 34,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: presets.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 7),
                          itemBuilder: (_, i) => GestureDetector(
                            onTap: () => _sendPrompt(presets[i].$2),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: JiaxianColors.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: JiaxianColors.hairline,
                                ),
                              ),
                              child: Text(
                                presets[i].$1,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: JiaxianColors.inkSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      for (final msg in widget.store.messages)
                        _buildMessageBubble(msg),

                      if (widget.store.thinking)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: LiquidGlassSurface(
                              pill: true,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const CupertinoActivityIndicator(radius: 8),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      widget.store.thinkingStep,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: JiaxianColors.inkSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // Bottom Liquid Glass Composer
        Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding.left,
            6,
            horizontalPadding.right,
            (bottomPadding > 0 ? bottomPadding : 10) +
                MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: JiaxianLayout.contentMaxWidth(width),
              ),
              child: LiquidGlassSurface(
                pill: true,
                elevation: 1.15,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    XiaoJiaAvatar(
                      store: widget.store,
                      size: 32,
                      interactive: true,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        key: const Key('xiaojia.input'),
                        controller: _inputCtrl,
                        textInputAction: TextInputAction.send,
                        onSubmitted: _sendPrompt,
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          hintText: '问${widget.store.nickname}：读帖、成稿、查异常、出周报…',
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    OpticalWaterRipple(
                      borderRadius: BorderRadius.circular(999),
                      scrollSafe: false,
                      rippleTint: Colors.white,
                      onTap: () => _sendPrompt(_inputCtrl.text),
                      child: Container(
                        key: const Key('xiaojia.send'),
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: JiaxianColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          CupertinoIcons.arrow_up,
                          color: Colors.white,
                          size: 17,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMessageBubble(XiaoJiaMessage msg) {
    if (msg.isUser) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Align(
          alignment: Alignment.centerRight,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: JiaxianColors.primary,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                msg.text,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final approval = widget.store.approvalById(msg.approvalId);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: JiaxianCard(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Collapsed single-line transparent reasoning pill (zero raw English CoT wall!)
            if (msg.traceSummary != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: JiaxianColors.surfaceGrouped,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      CupertinoIcons.checkmark_seal_fill,
                      size: 13,
                      color: JiaxianColors.positive,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        msg.traceSummary!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: JiaxianColors.inkSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            _buildRichMessageText(msg.text),
            // Human-in-the-Loop Approval Card (Muse Shield)
            if (approval != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: JiaxianColors.surfaceGrouped,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: approval.status == XiaoJiaApprovalStatus.pending
                        ? JiaxianColors.primary.withValues(alpha: 0.35)
                        : JiaxianColors.hairline,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          CupertinoIcons.shield_lefthalf_fill,
                          size: 16,
                          color: JiaxianColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            approval.title,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      approval.summary,
                      style: const TextStyle(
                        fontSize: 12,
                        color: JiaxianColors.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (approval.status == XiaoJiaApprovalStatus.pending)
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  widget.store.dismissAction(approval.id),
                              child: const Text('暂不执行'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              key: Key('xiaojia.approve.${approval.type.name}'),
                              style: FilledButton.styleFrom(
                                backgroundColor: JiaxianColors.primary,
                              ),
                              onPressed: () => _approve(approval.id),
                              child: const Text('批准执行'),
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        approval.status == XiaoJiaApprovalStatus.approved
                            ? '✅ 已批准执行（${approval.decidedAt ?? ''}）'
                            : '已驳回（${approval.decidedAt ?? ''}）',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color:
                              approval.status == XiaoJiaApprovalStatus.approved
                              ? JiaxianColors.positive
                              : JiaxianColors.inkMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ],
            // Muse-style 3 one-tap dashed decision cards
            if (msg.decisions.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (final opt in msg.decisions)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: OpticalWaterRipple(
                    borderRadius: BorderRadius.circular(12),
                    scrollSafe: false,
                    onTap: () => _sendPrompt(opt.prompt),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: JiaxianColors.canvas,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: JiaxianColors.hairlineStrong),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              opt.label,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: JiaxianColors.ink,
                              ),
                            ),
                          ),
                          const Icon(
                            CupertinoIcons.arrow_up_right,
                            size: 14,
                            color: JiaxianColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
            if (msg.engineBadge != null) ...[
              const SizedBox(height: 8),
              Text(
                '${msg.engineBadge} · ${msg.timeLabel}',
                style: const TextStyle(
                  fontSize: 10.5,
                  color: JiaxianColors.inkMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRichMessageText(String raw) {
    const baseStyle = TextStyle(
      fontSize: 14,
      height: 1.58,
      color: JiaxianColors.ink,
    );
    final spans = <InlineSpan>[];
    final pattern = RegExp(r'\*\*(.+?)\*\*|`([^`]+)`');
    var start = 0;
    for (final match in pattern.allMatches(raw)) {
      if (match.start > start) {
        spans.add(TextSpan(text: raw.substring(start, match.start)));
      }
      final bold = match.group(1);
      final code = match.group(2);
      if (bold != null) {
        spans.add(
          TextSpan(
            text: bold.trim(),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: JiaxianColors.ink,
            ),
          ),
        );
      } else if (code != null) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: JiaxianColors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                code.trim(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: JiaxianColors.primary,
                  height: 1.2,
                ),
              ),
            ),
          ),
        );
      }
      start = match.end;
    }
    if (start < raw.length) {
      spans.add(TextSpan(text: raw.substring(start)));
    }
    return Text.rich(TextSpan(style: baseStyle, children: spans));
  }
}

/// Ops quick-skill chips shown in the chat while an ops cockpit tab is active.
class _OpsContextChips extends StatelessWidget {
  const _OpsContextChips({required this.tabTitle, required this.onRunPrompt});

  final String tabTitle;
  final ValueChanged<String> onRunPrompt;

  @override
  Widget build(BuildContext context) {
    const skills = XiaoJiaOpsInsights.opsSkills;
    return Column(
      key: const Key('xiaojia.ops_context'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              CupertinoIcons.chart_bar_alt_fill,
              size: 13,
              color: JiaxianColors.primary,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                '运营分析 · 当前看板「$tabTitle」',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: JiaxianColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: skills.length,
            separatorBuilder: (_, _) => const SizedBox(width: 7),
            itemBuilder: (_, i) => GestureDetector(
              key: Key('xiaojia.ops_skill.${skills[i].id}'),
              onTap: () => onRunPrompt(skills[i].prompt),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: JiaxianColors.primarySoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  skills[i].label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: JiaxianColors.primary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Ops skills card shown on the 技能 tab while an ops cockpit tab is active.
class _OpsSkillsCard extends StatelessWidget {
  const _OpsSkillsCard({required this.tabTitle, required this.onRunPrompt});

  final String tabTitle;
  final ValueChanged<String> onRunPrompt;

  @override
  Widget build(BuildContext context) {
    return JiaxianCard(
      key: const Key('xiaojia.ops_skills_card'),
      padding: const EdgeInsets.all(14),
      borderColor: JiaxianColors.primary.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '运营分析技能 · 当前看板「$tabTitle」',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            '基于离线真实快照（帖子浏览/点赞/评论、访问流向、KOL 榜）即时计算',
            style: TextStyle(fontSize: 11.5, color: JiaxianColors.inkMuted),
          ),
          const SizedBox(height: 8),
          for (final s in XiaoJiaOpsInsights.opsSkills)
            OpticalWaterRipple(
              borderRadius: BorderRadius.circular(12),
              scrollSafe: false,
              onTap: () => onRunPrompt(s.prompt),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        CupertinoIcons.sparkles,
                        size: 14,
                        color: JiaxianColors.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.label,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            s.description,
                            style: const TextStyle(
                              fontSize: 11.5,
                              height: 1.4,
                              color: JiaxianColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
