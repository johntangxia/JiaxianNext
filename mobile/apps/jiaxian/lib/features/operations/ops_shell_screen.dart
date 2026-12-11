import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/jiaxian_demo_data.dart';
import '../../data/jiaxian_store.dart';
import '../../design/fluid_droplet_bar.dart';
import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import '../assistant/xiaojia_avatar.dart';
import '../assistant/xiaojia_ops_insights.dart';
import '../assistant/xiaojia_store.dart';
import '../assistant/xiaojia_workbench_screen.dart';
import 'ops_growth_views.dart';
import 'ops_overview_views.dart';
import 'ops_people_views.dart';
import 'ops_traffic_views.dart';

/// Mobile Operations Analytics Cockpit entered from「我的 → 运营分析平台 ↗」
/// or from an operational alert message in「消息」.
class OperationsCockpitScreen extends StatefulWidget {
  const OperationsCockpitScreen({
    super.key,
    required this.store,
    this.xiaoJiaStore,
    this.initialModule,
  });

  final JiaxianStore store;
  final XiaoJiaStore? xiaoJiaStore;
  final String? initialModule;

  @override
  State<OperationsCockpitScreen> createState() =>
      _OperationsCockpitScreenState();
}

class _OperationsCockpitScreenState extends State<OperationsCockpitScreen> {
  static const _moduleOrder = [
    'management',
    'overview',
    'visit-flow',
    'channels',
    'people',
    'growth',
  ];

  late String _module = widget.initialModule ?? 'management';
  int _moduleDir = 1;
  final ScrollController _scrollController = ScrollController();

  static String _titleOf(String id) => XiaoJiaOpsInsights.tabTitle(id);

  @override
  void initState() {
    super.initState();
    final xj = widget.xiaoJiaStore;
    if (xj != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) xj.setOpsContext(_module, title: _titleOf(_module));
      });
    }
  }

  @override
  void dispose() {
    final xj = widget.xiaoJiaStore;
    if (xj != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        xj.clearOpsContext();
      });
    }
    _scrollController.dispose();
    super.dispose();
  }

  void _selectModule(String next) {
    if (next == _module) return;
    final oldIdx = _moduleOrder.indexOf(_module);
    final newIdx = _moduleOrder.indexOf(next);
    setState(() {
      _moduleDir = newIdx >= oldIdx ? 1 : -1;
      _module = next;
    });
    widget.xiaoJiaStore?.setOpsContext(next, title: _titleOf(next));
    if (_scrollController.hasClients && _scrollController.offset > 24) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _openBatchQuickPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          12,
          0,
          12,
          MediaQuery.paddingOf(ctx).bottom + 12,
        ),
        child: LiquidGlassSurface(
          radius: 26,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '切换数据范围 / 模拟批次',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              for (final b in JiaxianDemoData.simulationBatches)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    b.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    b.dateRange,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: widget.store.activeBatchId == b.id
                      ? const Icon(
                          CupertinoIcons.checkmark_circle_fill,
                          color: JiaxianColors.primary,
                        )
                      : null,
                  onTap: () async {
                    await widget.store.setActiveBatch(b.id);
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final width = MediaQuery.sizeOf(context).width;
        final topPadding = MediaQuery.paddingOf(context).top;
        final horizontalPadding = JiaxianLayout.pagePadding(width);

        return Scaffold(
          key: const Key('screen.operations'),
          backgroundColor: JiaxianColors.canvas,
          body: Stack(
            children: [
              CustomScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(child: SizedBox(height: topPadding + 114)),
                  SliverPadding(
                    padding: horizontalPadding.copyWith(top: 4, bottom: 48),
                    sliver: SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: JiaxianLayout.contentMaxWidth(width),
                          ),
                          child: AnimatedSwitcher(
                            duration:
                                LiquidGlassScope.shouldReduceMotion(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 210),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, anim) {
                              final slide = Tween<Offset>(
                                begin: Offset(0.035 * _moduleDir, 0),
                                end: Offset.zero,
                              ).animate(anim);
                              return FadeTransition(
                                opacity: anim,
                                child: SlideTransition(
                                  position: slide,
                                  child: child,
                                ),
                              );
                            },
                            child: KeyedSubtree(
                              key: ValueKey('ops.$_module'),
                              child: switch (_module) {
                                'management' => OpsManagementView(
                                  store: widget.store,
                                  onJumpToAlerts: () => _selectModule('growth'),
                                ),
                                'overview' => OpsOverviewTrendsView(
                                  store: widget.store,
                                ),
                                'visit-flow' => OpsVisitFlowView(
                                  store: widget.store,
                                ),
                                'channels' => OpsChannelContestView(
                                  store: widget.store,
                                ),
                                'people' => OpsPeopleView(store: widget.store),
                                'growth' => OpsGrowthAndKolView(
                                  store: widget.store,
                                ),
                                _ => OpsManagementView(
                                  store: widget.store,
                                  onJumpToAlerts: () => _selectModule('growth'),
                                ),
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // Floating Liquid Glass Operations Header + Module FluidDropletBar
              Positioned(
                top: topPadding + 6,
                left: horizontalPadding.left,
                right: horizontalPadding.right,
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
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              OpticalWaterRipple(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () => Navigator.of(context).pop(),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        CupertinoIcons.chevron_back,
                                        size: 18,
                                        color: JiaxianColors.primary,
                                      ),
                                      Text(
                                        '社区',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: JiaxianColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Expanded(
                                child: Text(
                                  '运营分析平台',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              if (widget.xiaoJiaStore != null) ...[
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: OpticalWaterRipple(
                                    key: const Key('ops.open_xiaojia'),
                                    borderRadius: BorderRadius.circular(999),
                                    scrollSafe: false,
                                    onTap: () {
                                      final xj = widget.xiaoJiaStore!;
                                      xj.setOpsContext(
                                        _module,
                                        title: _titleOf(_module),
                                      );
                                      Navigator.of(context).push(
                                        CupertinoPageRoute<void>(
                                          builder: (_) =>
                                              XiaoJiaWorkbenchScreen(
                                                store: xj,
                                                initialTab: 'chat',
                                                initialPrompt: '解读当前看板',
                                              ),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.fromLTRB(
                                        4,
                                        3,
                                        9,
                                        3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: JiaxianColors.primarySoft,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          XiaoJiaAvatar(
                                            store: widget.xiaoJiaStore!,
                                            size: 22,
                                          ),
                                          const SizedBox(width: 4),
                                          const Text(
                                            '解读',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: JiaxianColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              OpticalWaterRipple(
                                borderRadius: BorderRadius.circular(999),
                                onTap: _openBatchQuickPicker,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: JiaxianColors.surfaceGrouped,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        CupertinoIcons.layers_alt,
                                        size: 13,
                                        color: JiaxianColors.primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        widget.store.activeBatch.id.startsWith(
                                              'sim',
                                            )
                                            ? '模拟批次'
                                            : '默认大盘',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: JiaxianColors.inkSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        FluidDropletBar(
                          selectedId: _module,
                          onSelected: _selectModule,
                          items: [
                            const FluidDropletItem(
                              id: 'management',
                              label: '管理者看板',
                            ),
                            const FluidDropletItem(
                              id: 'overview',
                              label: '总览趋势',
                            ),
                            const FluidDropletItem(
                              id: 'visit-flow',
                              label: '访问流向',
                            ),
                            const FluidDropletItem(
                              id: 'channels',
                              label: '频道与竞赛',
                            ),
                            const FluidDropletItem(
                              id: 'people',
                              label: '人群360',
                            ),
                            FluidDropletItem(
                              id: 'growth',
                              label: '增长与KOL',
                              badgeCount: widget.store.openAlertCount,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
