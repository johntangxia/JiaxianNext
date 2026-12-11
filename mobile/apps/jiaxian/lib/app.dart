import 'package:app_foundation/app_foundation.dart';
import 'package:app_ui/app_ui.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/jiaxian_store.dart';
import 'design/liquid_bottom_dock.dart';
import 'design/liquid_glass_theme.dart';
import 'features/agent_terminal/agent_hub_service.dart';
import 'features/agent_terminal/agent_notifications.dart';
import 'features/agent_terminal/agent_terminal_screen.dart';
import 'features/assistant/hitl_approval_sheet.dart';
import 'features/assistant/xiaojia_avatar.dart';
import 'features/assistant/xiaojia_pet_room.dart';
import 'features/assistant/xiaojia_store.dart';
import 'features/assistant/xiaojia_workbench_screen.dart';
import 'features/community/home_tab.dart';
import 'features/community/messages_tab.dart';
import 'features/community/profile_tab.dart';
import 'features/community/publish_tab.dart';
import 'features/community/video_tab.dart';
import 'features/operations/ops_shell_screen.dart';

/// Root Flutter application for 稼先社区 × 运营分析看板 (iOS & Android).
///
/// Rendering architecture:
/// - [ThemeData] is built once (never recreated on state ticks or slider drags).
/// - [LiquidGlassScope] subscribes only to decoupled clarity/motion [ValueNotifier]s.
/// - Bottom dock scroll collapse is driven via [ValueNotifier<bool>] so scrolling
///   never triggers a full-shell or 5-tab rebuild.
class JiaxianApp extends StatefulWidget {
  const JiaxianApp({super.key, required this.store, this.xiaoJiaStore});

  final JiaxianStore store;
  final XiaoJiaStore? xiaoJiaStore;

  @override
  State<JiaxianApp> createState() => _JiaxianAppState();
}

class _JiaxianAppState extends State<JiaxianApp> {
  late final ThemeData _theme = JiaxianTheme.buildTheme();
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  final ValueNotifier<bool> _globalDockCollapsed = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _hideGlobalXiaoJia = ValueNotifier<bool>(false);
  XiaoJiaStore? _ownedXiaoJia;

  @override
  void initState() {
    super.initState();
    AgentNotificationService.instance.onOpenTerminal = _openAgentTerminal;
    AgentNotificationService.instance.onOpenHitlApproval = _openHitlApprovalSheet;
    AgentHubController.instance.startSession();
    if (widget.xiaoJiaStore == null) {
      XiaoJiaStore.load(
        jiaxian: widget.store,
        backend: MemoryLocalStore(),
      ).then((loaded) {
        if (!mounted) {
          loaded.dispose();
          return;
        }
        setState(() => _ownedXiaoJia = loaded);
      });
    }
  }

  @override
  void dispose() {
    _globalDockCollapsed.dispose();
    _hideGlobalXiaoJia.dispose();
    _ownedXiaoJia?.dispose();
    super.dispose();
  }

  void _openAgentTerminal() {
    final nav = _navKey.currentState;
    if (nav == null) return;
    _hideGlobalXiaoJia.value = true;
    nav
        .push(
          CupertinoPageRoute<void>(
            builder: (_) => const AgentTerminalScreen(),
          ),
        )
        .whenComplete(() => _hideGlobalXiaoJia.value = false);
  }

  void _openHitlApprovalSheet() {
    final ctx = _navKey.currentContext;
    if (ctx == null) return;
    if (!AgentHubController.instance.manifest.canViewAuditLog) return;
    showHitlApprovalSheet(ctx);
  }

  void _openGlobalXiaoJia(XiaoJiaStore xj, {String? initialPrompt}) {
    final nav = _navKey.currentState;
    if (nav == null) return;
    nav.push(
      CupertinoPageRoute<void>(
        builder: (_) => XiaoJiaWorkbenchScreen(
          store: xj,
          initialTab: initialPrompt != null ? 'chat' : 'feed',
          initialPrompt: initialPrompt,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final xj = widget.xiaoJiaStore ?? _ownedXiaoJia;
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.store.clarityNotifier,
        widget.store.reducedMotionNotifier,
      ]),
      builder: (context, child) => LiquidGlassScope(
        clarity: widget.store.glassClarity,
        reducedMotion: widget.store.reducedMotion,
        child: child!,
      ),
      child: MaterialApp(
        navigatorKey: _navKey,
        title: '稼先社区',
        debugShowCheckedModeBanner: false,
        theme: _theme,
        locale: const Locale('zh', 'CN'),
        supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          return Stack(
            children: [
              ?child,
              if (xj != null)
                ListenableBuilder(
                  listenable: Listenable.merge([
                    AgentTerminalScreen.activeNotifier,
                    AgentTerminalScreen.modalSheetCount,
                    _hideGlobalXiaoJia,
                  ]),
                  builder: (_, _) {
                    final hidden = AgentTerminalScreen.activeNotifier.value ||
                        AgentTerminalScreen.modalSheetCount.value > 0 ||
                        _hideGlobalXiaoJia.value;
                    return hidden
                        ? const SizedBox.shrink()
                        : Stack(
                            children: [
                            XiaoJiaPeekCompanion(
                              store: xj,
                              collapsedListenable: _globalDockCollapsed,
                              onOpenWorkbench: ({String? initialPrompt}) {
                                if (initialPrompt == null && AgentHubController.instance.hasPendingCollab) {
                                  _openAgentTerminal();
                                  return;
                                }
                                _openGlobalXiaoJia(xj, initialPrompt: initialPrompt);
                              },
                            ),
                            // 触点 3：收到 Mac 总控派单时，右下角悬浮小稼主动冒泡直达 1+1 工位
                            ListenableBuilder(
                              listenable: AgentHubController.instance,
                              builder: (_, _) {
                                final hub = AgentHubController.instance;
                                if (!hub.hasPendingCollab) return const SizedBox.shrink();
                                return Positioned(
                                  right: 16,
                                  bottom: 186,
                                  child: GestureDetector(
                                    onTap: _openAgentTerminal,
                                    child: Container(
                                      constraints: const BoxConstraints(maxWidth: 256),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [Color(0xFF0A6CFF), Color(0xFF4F46E5)],
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF2563EB).withValues(alpha: 0.32),
                                            blurRadius: 16,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Text('📡', style: TextStyle(fontSize: 15)),
                                          const SizedBox(width: 7),
                                          Flexible(
                                            child: Text(
                                              '${hub.accountDisplayName}，${hub.mySpec.name} Agent 收到总控协同单，点我直达 1+1 工位 ›',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                height: 1.35,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        );
                  },
                ),
            ],
          );
        },
        home: _JiaxianMainShell(
          store: widget.store,
          xiaoJiaStore: xj,
          dockCollapsed: _globalDockCollapsed,
        ),
      ),
    );
  }
}

class _JiaxianMainShell extends StatefulWidget {
  const _JiaxianMainShell({
    required this.store,
    required this.xiaoJiaStore,
    required this.dockCollapsed,
  });

  final JiaxianStore store;
  final XiaoJiaStore? xiaoJiaStore;
  final ValueNotifier<bool> dockCollapsed;

  @override
  State<_JiaxianMainShell> createState() => _JiaxianMainShellState();
}

class _JiaxianMainShellState extends State<_JiaxianMainShell> {
  static const _tabIds = ['home', 'video', 'publish', 'messages', 'profile'];

  String _selectedTab = 'home';
  late final List<ScrollController> _controllers = List.generate(
    _tabIds.length,
    (_) => ScrollController(),
  );
  // Generous 52px directional hysteresis + 36px top safe zone prevents micro-jitter collapse.
  final ScrollCollapseTracker _tracker = ScrollCollapseTracker(
    topZone: 36,
    hysteresis: 52,
  );
  ValueNotifier<bool> get _dockCollapsed => widget.dockCollapsed;

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _handleScroll(double offset) {
    final changed = _tracker.update(offset);
    if (changed != null && changed != _dockCollapsed.value) {
      // Updates ONLY LiquidBottomDock — zero rebuild on tabs!
      _dockCollapsed.value = changed;
    }
  }

  void _selectTab(String id) {
    final idx = _tabIds.indexOf(id);
    if (idx < 0) return;
    if (id == _selectedTab) {
      final controller = _controllers[idx];
      if (controller.hasClients && controller.offset > 0) {
        controller.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }
      _dockCollapsed.value = false;
      return;
    }
    _tracker.reset();
    _dockCollapsed.value = false;
    setState(() => _selectedTab = id);
  }

  void _openOperations(String? initialModule) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => OperationsCockpitScreen(
          store: widget.store,
          xiaoJiaStore: widget.xiaoJiaStore,
          initialModule: initialModule,
        ),
      ),
    );
  }

  void _openXiaoJia({String initialTab = 'chat', String? initialPrompt}) {
    final xj = widget.xiaoJiaStore;
    if (xj == null) return;
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => XiaoJiaWorkbenchScreen(
          store: xj,
          initialTab: initialTab,
          initialPrompt: initialPrompt,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeIndex = _tabIds.indexOf(_selectedTab);
    final navItems = [
      NavigationItemSpec(
        id: 'home',
        label: '首页',
        iconBuilder: (sel) => Icon(
          sel ? CupertinoIcons.house_fill : CupertinoIcons.house,
          size: 21,
          color: sel ? JiaxianColors.primary : JiaxianColors.inkSecondary,
        ),
      ),
      NavigationItemSpec(
        id: 'video',
        label: '视频',
        iconBuilder: (sel) => Icon(
          sel
              ? CupertinoIcons.play_rectangle_fill
              : CupertinoIcons.play_rectangle,
          size: 21,
          color: sel ? JiaxianColors.primary : JiaxianColors.inkSecondary,
        ),
      ),
      NavigationItemSpec(
        id: 'publish',
        label: '发布',
        iconBuilder: (_) =>
            const Icon(CupertinoIcons.add, size: 22, color: Colors.white),
      ),
      NavigationItemSpec(
        id: 'messages',
        label: '消息',
        iconBuilder: (sel) => Icon(
          sel
              ? CupertinoIcons.chat_bubble_2_fill
              : CupertinoIcons.chat_bubble_2,
          size: 21,
          color: sel ? JiaxianColors.primary : JiaxianColors.inkSecondary,
        ),
      ),
      NavigationItemSpec(
        id: 'profile',
        label: '我的',
        iconBuilder: (sel) => Icon(
          sel ? CupertinoIcons.person_fill : CupertinoIcons.person,
          size: 21,
          color: sel ? JiaxianColors.primary : JiaxianColors.inkSecondary,
        ),
      ),
    ];

    final pages = [
      HomeTab(
        store: widget.store,
        xiaoJiaStore: widget.xiaoJiaStore,
        scrollController: _controllers[0],
        onScrollOffset: _handleScroll,
        onOpenXiaoJia: _openXiaoJia,
      ),
      VideoTab(
        store: widget.store,
        xiaoJiaStore: widget.xiaoJiaStore,
        scrollController: _controllers[1],
        onScrollOffset: _handleScroll,
      ),
      PublishTab(
        store: widget.store,
        scrollController: _controllers[2],
        onScrollOffset: _handleScroll,
        onPublished: () => _selectTab('home'),
      ),
      MessagesTab(
        store: widget.store,
        xiaoJiaStore: widget.xiaoJiaStore,
        scrollController: _controllers[3],
        onScrollOffset: _handleScroll,
        onOpenOperations: _openOperations,
      ),
      ProfileTab(
        store: widget.store,
        xiaoJiaStore: widget.xiaoJiaStore,
        scrollController: _controllers[4],
        onScrollOffset: _handleScroll,
        onOpenOperations: _openOperations,
      ),
    ];

    return Scaffold(
      extendBody: true,
      backgroundColor: JiaxianColors.canvas,
      body: Stack(
        children: [
          _OpticalTabStack(activeIndex: activeIndex, children: pages),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ListenableBuilder(
              listenable: widget.store,
              builder: (context, _) => XiaoJiaPerchable(
                id: 'dock.bottom',
                label: '社区导航吧台',
                kind: XiaoJiaAnchorKind.dock,
                radius: 34,
                child: LiquidBottomDock(
                  items: navItems,
                  selectedId: _selectedTab,
                  collapsedListenable: _dockCollapsed,
                  unreadMessages: widget.store.unreadMessageCount,
                  onSelect: _selectTab,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Preserves scroll state across all 5 tabs while applying an iOS 27 optical
/// micro-fade + subtle scale settle (`0.988 -> 1.0`) when switching tabs,
/// pausing tickers on inactive tabs to save GPU/CPU cycles.
class _OpticalTabStack extends StatelessWidget {
  const _OpticalTabStack({required this.activeIndex, required this.children});

  final int activeIndex;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final reduce = LiquidGlassScope.shouldReduceMotion(context);
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 180);

    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < children.length; i++)
          _OpticalTabPane(
            active: i == activeIndex,
            duration: duration,
            child: children[i],
          ),
      ],
    );
  }
}

class _OpticalTabPane extends StatefulWidget {
  const _OpticalTabPane({
    required this.active,
    required this.duration,
    required this.child,
  });

  final bool active;
  final Duration duration;
  final Widget child;

  @override
  State<_OpticalTabPane> createState() => _OpticalTabPaneState();
}

class _OpticalTabPaneState extends State<_OpticalTabPane>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.active ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(_OpticalTabPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ctrl.duration = widget.duration;
    if (oldWidget.active != widget.active) {
      if (widget.duration == Duration.zero) {
        _ctrl.value = widget.active ? 1.0 : 0.0;
      } else if (widget.active) {
        _ctrl.forward();
      } else {
        _ctrl.reverse();
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final v = Curves.easeOutCubic.transform(_ctrl.value);
        final offstage = !widget.active && _ctrl.value == 0.0;
        return Offstage(
          offstage: offstage,
          child: IgnorePointer(
            ignoring: !widget.active,
            child: TickerMode(
              enabled: widget.active || _ctrl.isAnimating,
              child: Opacity(
                opacity: v,
                child: Transform.scale(scale: 0.988 + 0.012 * v, child: child),
              ),
            ),
          ),
        );
      },
      child: RepaintBoundary(child: widget.child),
    );
  }
}
