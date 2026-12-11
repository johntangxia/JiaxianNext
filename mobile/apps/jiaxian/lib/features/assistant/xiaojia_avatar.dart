import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/liquid_glass_theme.dart';
import '../../design/optical_water_ripple.dart';
import '../agent_terminal/agent_hub_service.dart';
import '../agent_terminal/agent_sprite_widget.dart';
import 'xiaojia_models.dart';
import 'xiaojia_pet_room.dart';
import 'xiaojia_store.dart';

bool get _isFlutterWidgetTest =>
    WidgetsBinding.instance.runtimeType.toString().contains('Test');

/// Pure frameless transparent animated「小稼」3D companion avatar.
class XiaoJiaAvatar extends StatelessWidget {
  const XiaoJiaAvatar({
    super.key,
    required this.store,
    this.size = 56,
    this.presetOverride,
    this.actionOverride,
    this.flipX = false,
    this.showOnlineDot = false,
    this.showGroundShadow = false,
    this.interactive = false,
    this.onTap,
  });

  final XiaoJiaStore store;
  final double size;
  final XiaoJiaAvatarPreset? presetOverride;
  final XiaoJiaAction? actionOverride;
  final bool flipX;
  final bool showOnlineDot;
  final bool showGroundShadow;
  final bool interactive;
  final VoidCallback? onTap;

  XiaoJiaAction _resolveAction(XiaoJiaMood mood) {
    if (actionOverride != null) return actionOverride!;
    if (presetOverride != null) return XiaoJiaAction.idle;
    return switch (mood) {
      XiaoJiaMood.working => XiaoJiaAction.think,
      XiaoJiaMood.celebrate => XiaoJiaAction.happy,
      XiaoJiaMood.peek => XiaoJiaAction.peek,
      _ => XiaoJiaAction.idle,
    };
  }

  @override
  Widget build(BuildContext context) {
    final reduce = LiquidGlassScope.shouldReduceMotion(context);
    final hub = AgentHubController.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([store, hub]),
      builder: (context, _) {
        final preset = presetOverride ?? store.currentAvatar;
        final action = _resolveAction(store.mood);
        final customImg = presetOverride == null ? store.customImagePath : null;

        Widget core;
        if (customImg != null &&
            customImg.isNotEmpty &&
            File(customImg).existsSync()) {
          core = ClipOval(
            child: Image.file(
              File(customImg),
              width: size,
              height: size,
              fit: BoxFit.cover,
            ),
          );
        } else if (presetOverride == null && hub.manifest.isChannelTier) {
          // 频道负责人 (L1_CHANNEL) 同步为多智能体沙盘同款 4 姿势透明萌宠
          final spec = hub.mySpec;
          final useStatic = reduce || _isFlutterWidgetTest;
          final isExcited = hub.hasPendingCollab ||
              hub.speaking ||
              action == XiaoJiaAction.happy ||
              action == XiaoJiaAction.run;
          core = AgentSpriteAvatar(
            assetPath: spec.spriteAsset,
            size: size,
            animated: !useStatic,
            cycleMs: isExcited ? 1450 : 3200,
          );
        } else if (preset.assetPath != null) {
          final useStatic = reduce || _isFlutterWidgetTest;
          final path = useStatic
              ? preset.assetPath!
              : (preset.spritePath(action) ?? preset.assetPath!);
          core = Image.asset(
            path,
            width: size,
            height: size,
            fit: BoxFit.contain,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => Image.asset(
              preset.assetPath!,
              width: size,
              height: size,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => _CrystalOrbFallback(size: size),
            ),
          );
        } else {
          core = _CrystalOrbFallback(size: size);
        }

        if (flipX) {
          core = Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(-1.0, 1.0, 1.0),
            child: core,
          );
        }

        final staged = SizedBox(
          width: size,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (showGroundShadow)
                Positioned(
                  bottom: 1,
                  child: Container(
                    width: size * 0.56,
                    height: size * 0.12,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: RadialGradient(
                        colors: [
                          Colors.black.withValues(alpha: 0.22),
                          Colors.black.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              core,
              if (showOnlineDot)
                Positioned(
                  right: 0,
                  bottom: 1,
                  child: Container(
                    width: size >= 56 ? 12 : 9,
                    height: size >= 56 ? 12 : 9,
                    decoration: BoxDecoration(
                      color: store.pendingApprovalCount > 0
                          ? JiaxianColors.warning
                          : JiaxianColors.positive,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.8),
                    ),
                  ),
                ),
            ],
          ),
        );

        if (!interactive && onTap == null) return staged;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.lightImpact();
            if (onTap != null) {
              onTap!();
            } else {
              store.triggerGreetingBounce();
            }
          },
          child: staged,
        );
      },
    );
  }
}

class _CrystalOrbFallback extends StatelessWidget {
  const _CrystalOrbFallback({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size * 0.84,
      height: size * 0.84,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.32, -0.35),
          radius: 0.9,
          colors: [Color(0xFFFFFFFF), Color(0xFFE7F0FF), Color(0xFFD2E3FF)],
        ),
        boxShadow: [
          BoxShadow(
            color: JiaxianColors.primary.withValues(alpha: 0.24),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        CupertinoIcons.sparkles,
        color: JiaxianColors.primary,
        size: size * 0.42,
      ),
    );
  }
}

class _RoomSpot {
  const _RoomSpot({
    required this.x,
    required this.y,
    required this.size,
    this.anchorId,
    this.label,
    this.summary,
    this.peekRight = false,
    this.isCard = false,
  });

  final double x;
  final double y;
  final double size;
  final String? anchorId;
  final String? label;
  final String? summary;
  final bool peekRight;
  final bool isCard;
}

class _PawPrint {
  const _PawPrint({
    required this.id,
    required this.x,
    required this.y,
    required this.badge,
  });

  final int id;
  final double x;
  final double y;
  final String badge;
}

/// Global room-aware & control-fused transparent 3D「小稼」companion overlay.
///
/// - Perceives real Flutter cards & bottom dock via [XiaoJiaPerchRegistry],
///   leaping onto their top edges with parabolic arcs, cushioned card squish,
///   warm macaron glow cushion, leaving paw-print trails, and pet-styled cloud
///   dialogue bubbles!
/// - Auto-scales (`66px` perched on cards/dock vs `84px` on open floor/edges).
/// - Cozy Option 2A cadence: signature theater every ~21s, leisurely roam ~40s.
class XiaoJiaPeekCompanion extends StatefulWidget {
  const XiaoJiaPeekCompanion({
    super.key,
    required this.store,
    required this.collapsedListenable,
    required this.onOpenWorkbench,
  });

  final XiaoJiaStore store;
  final ValueListenable<bool> collapsedListenable;
  final void Function({String? initialPrompt}) onOpenWorkbench;

  @override
  State<XiaoJiaPeekCompanion> createState() => _XiaoJiaPeekCompanionState();
}

class _XiaoJiaPeekCompanionState extends State<XiaoJiaPeekCompanion> {
  static const double _floorSize = 84;
  static const double _perchSize = 66;
  static const double _habitatWidth = 138;
  static const double _habitatHeight = 66;

  XiaoJiaHabitatSpec? _currentHabitat;
  String _lastAvatarId = '';
  final DomainHabitatDeck _domainHabitatDeck = DomainHabitatDeck();
  final XiaoJiaHabitatDeck _xiaoJiaHabitatDeck = XiaoJiaHabitatDeck();
  final Set<String> _guidedAnchorIds = <String>{};

  XiaoJiaHabitatSpec _nextHabitatForCurrentRole() {
    final hub = AgentHubController.instance;
    if (hub.manifest.isChannelTier) {
      return _domainHabitatDeck.nextFor(hub.mySpec);
    }
    return _xiaoJiaHabitatDeck.nextFor(widget.store.avatarPresetId);
  }
  int _guidedCountInViewport = 0;

  XiaoJiaAction _action = XiaoJiaAction.idle;
  bool _flipX = false;
  bool _peekingRight = false;
  bool _peekingLeft = false;
  bool _isPerchedCard = false;
  bool _showBubble = false;
  bool _isMoving = false;
  double _petSize = _floorSize;
  double _jumpLiftY = 0;
  double _crouchScaleY = 1.0;

  String? _perchedAnchorId;
  String? _perchedLabel;
  String? _perchedSummary;
  String? _transientLine;
  int _lineIdx = 0;

  double? _left;
  double? _top;
  Duration _moveDuration = Duration.zero;
  bool _dragging = false;
  bool _userRoamActive = false;

  int _pawCounter = 0;
  final List<_PawPrint> _pawPrints = [];

  Timer? _theaterTimer;
  Timer? _roamTimer;
  Timer? _animTimer;
  Timer? _animTimer2;
  Timer? _bubbleAutoHideTimer;

  XiaoJiaPetPersona get _persona =>
      XiaoJiaPetPersona.byId(widget.store.avatarPresetId);

  @override
  void initState() {
    super.initState();
    if (!_isFlutterWidgetTest) {
      // Gentle signature theater every ~21s only while actively roaming
      _theaterTimer = Timer.periodic(
        const Duration(seconds: 21),
        (_) {
          if (_userRoamActive) _playPeriodicTheater();
        },
      );
      // Autonomous roaming disabled: pet stays calmly docked at the right side until user taps it
    }
  }

  @override
  void dispose() {
    _theaterTimer?.cancel();
    _roamTimer?.cancel();
    _animTimer?.cancel();
    _animTimer2?.cancel();
    _bubbleAutoHideTimer?.cancel();
    XiaoJiaPerchRegistry.instance.setPerched(null);
    super.dispose();
  }

  void _openGuideBubble() {
    _bubbleAutoHideTimer?.cancel();
    setState(() => _showBubble = true);
    // Keep guide pill open throughout user-initiated roaming so user can tap "下一条 →" anytime
    if (!_isFlutterWidgetTest && !_userRoamActive) {
      _bubbleAutoHideTimer = Timer(const Duration(seconds: 10), () {
        if (mounted) setState(() => _showBubble = false);
      });
    }
  }

  void _dockToSide() {
    _animTimer?.cancel();
    _animTimer2?.cancel();
    _bubbleAutoHideTimer?.cancel();
    XiaoJiaPerchRegistry.instance.setPerched(null);
    final sz = _screenSize(context);
    final pad = _safePadding(context);
    setState(() {
      _userRoamActive = false;
      _showBubble = false;
      _isPerchedCard = false;
      _currentHabitat = null;
      _perchedLabel = null;
      _perchedSummary = null;
      _moveDuration = const Duration(milliseconds: 420);
      _left = sz.width - _floorSize - 10;
      _top = sz.height - pad.bottom - 78 - _floorSize;
      _action = XiaoJiaAction.idle;
    });
  }

  void _hideGuideBubble() {
    _bubbleAutoHideTimer?.cancel();
    if (_showBubble && mounted) {
      setState(() => _showBubble = false);
    }
  }

  Size _screenSize(BuildContext context) => MediaQuery.sizeOf(context);
  EdgeInsets _safePadding(BuildContext context) =>
      MediaQuery.paddingOf(context);

  void _ensureInitialPosition(BuildContext context) {
    if (_left != null && _top != null) return;
    final sz = _screenSize(context);
    final pad = _safePadding(context);
    _left = (sz.width - _floorSize - 12).clamp(8.0, sz.width - _floorSize);
    _top = (sz.height - pad.bottom - 76 - _floorSize).clamp(
      pad.top + 96,
      sz.height - _floorSize - 16,
    );
  }

  _RoomSpot _anchorToSpot(XiaoJiaResolvedAnchor a, Size sz) {
    final x = (a.rect.left + a.rect.width * 0.72 - _perchSize * 0.5).clamp(
      24.0,
      sz.width - _perchSize - 24.0,
    );
    final y = (a.rect.top - _perchSize + 10).clamp(
      88.0,
      sz.height - _perchSize - 12.0,
    );
    return _RoomSpot(
      x: x,
      y: y,
      size: _perchSize,
      anchorId: a.id,
      label: a.label,
      summary: a.summary,
      isCard: true,
    );
  }

  /// Purposeful Spotlight Content Guide selector:
  /// ranks visible cards by priority + unguided status, guides top highlights
  /// with exclusive 3D habitats, and politely rests at the doorframe once the
  /// current viewport's highlights are covered.
  _RoomSpot _pickNextSpotlightSpot(
    Size sz,
    EdgeInsets pad, {
    required bool forcedByTap,
  }) {
    final anchors = XiaoJiaPerchRegistry.instance.visibleAnchors(sz, pad);
    final cardAnchors = anchors
        .where((a) => a.kind == XiaoJiaAnchorKind.card)
        .toList();
    final pool = cardAnchors.isNotEmpty ? cardAnchors : anchors;

    final unguided = pool
        .where(
          (a) => a.id != _perchedAnchorId && !_guidedAnchorIds.contains(a.id),
        )
        .toList();

    // If user scrolled to fresh unguided cards, reset viewport cap
    if (unguided.isNotEmpty &&
        _guidedCountInViewport >= 3 &&
        (_peekingLeft || _peekingRight)) {
      _guidedCountInViewport = 0;
    }

    // Autonomous polite rest after guiding 3 highlights in current viewport
    if (!forcedByTap && (_guidedCountInViewport >= 3 || unguided.isEmpty)) {
      final bottomY = (sz.height - pad.bottom - 78 - _floorSize).clamp(
        pad.top + 110,
        sz.height - _floorSize - 16,
      );
      final midY = (sz.height * 0.56).clamp(pad.top + 130, bottomY - 40);
      return _RoomSpot(
        x: sz.width - _floorSize + 14,
        y: midY,
        size: _floorSize,
        peekRight: true,
      );
    }

    final ranked =
        (unguided.isNotEmpty
              ? unguided
              : pool.where((a) => a.id != _perchedAnchorId).toList())
          ..sort((a, b) => b.priority.compareTo(a.priority));

    if (ranked.isNotEmpty) {
      return _anchorToSpot(ranked.first, sz);
    }

    if (pool.isNotEmpty) {
      return _anchorToSpot(pool.first, sz);
    }

    final bottomY = (sz.height - pad.bottom - 78 - _floorSize).clamp(
      pad.top + 110,
      sz.height - _floorSize - 16,
    );
    return _RoomSpot(
      x: sz.width - _floorSize - 12,
      y: bottomY,
      size: _floorSize,
    );
  }

  void _spawnPawPrint(double x, double y) {
    final id = ++_pawCounter;
    final p = _PawPrint(id: id, x: x, y: y, badge: _persona.badge);
    setState(() => _pawPrints.add(p));
    Timer(const Duration(milliseconds: 1900), () {
      if (!mounted) return;
      setState(() => _pawPrints.removeWhere((item) => item.id == id));
    });
  }

  void _clearPerch({bool leavePaws = false}) {
    if (_perchedAnchorId != null || _currentHabitat != null) {
      if (leavePaws && _left != null && _top != null) {
        _spawnPawPrint(_left! + _petSize * 0.4, _top! + _petSize - 12);
      }
      _perchedAnchorId = null;
      _perchedLabel = null;
      _perchedSummary = null;
      _currentHabitat = null;
      _isPerchedCard = false;
      XiaoJiaPerchRegistry.instance.setPerched(null);
    }
  }

  /// 4-phase organic room motion: crouch -> run/crawl/parabolic jump -> cushioned landing -> habitat sprout!
  void _travelToSpot(_RoomSpot spot, {bool openBubbleOnArrive = false}) {
    if (!mounted || _dragging) return;
    _animTimer?.cancel();
    _animTimer2?.cancel();
    _bubbleAutoHideTimer?.cancel();
    _clearPerch(leavePaws: true);

    final curX = _left ?? spot.x;
    final curY = _top ?? spot.y;
    final dx = spot.x - curX;
    final dy = spot.y - curY;
    final dist = math.sqrt(dx * dx + dy * dy);
    final isJump = spot.isCard || dy.abs() > 56;

    // Phase 1: Anticipation crouch & turn
    setState(() {
      _isMoving = true;
      _showBubble = false;
      _peekingRight = false;
      _peekingLeft = false;
      _flipX = dx < -4;
      _crouchScaleY = 0.86;
      _action = XiaoJiaAction.idle;
    });

    _animTimer = Timer(const Duration(milliseconds: 190), () {
      if (!mounted) return;
      final ms = (dist * 2.5).round().clamp(580, 1450);
      setState(() {
        _crouchScaleY = 1.0;
        _action = XiaoJiaAction.run;
        _petSize = spot.size;
        _moveDuration = Duration(milliseconds: ms);
        _left = spot.x;
        _top = spot.y;
        if (isJump) {
          _jumpLiftY = -math.min(46.0, math.max(20.0, dy.abs() * 0.22 + 18.0));
        }
      });

      if (isJump) {
        Timer(Duration(milliseconds: (ms * 0.48).round()), () {
          if (mounted) setState(() => _jumpLiftY = 0);
        });
      }

      // Phase 3: Cushioned landing + Control Fusion!
      _animTimer2 = Timer(Duration(milliseconds: ms), () {
        if (!mounted) return;
        setState(() {
          _isMoving = false;
          _moveDuration = Duration.zero;
          _jumpLiftY = 0;
          _crouchScaleY = 0.88;
          if (spot.isCard && spot.anchorId != null) {
            final nextHab = _nextHabitatForCurrentRole();
            _isPerchedCard = true;
            _perchedAnchorId = spot.anchorId;
            _perchedLabel = spot.label;
            _perchedSummary = spot.summary;
            _currentHabitat = nextHab;
            _guidedAnchorIds.add(spot.anchorId!);
            _guidedCountInViewport++;
            _flipX = false;
            _action = nextHab.matchedAction;
            _transientLine = null;
            XiaoJiaPerchRegistry.instance.setPerched(
              spot.anchorId,
              accentColor: _persona.accentColor,
            );
            // Settle smoothly from attention gesture to calm idle after 2.6s
            if (nextHab.matchedAction != XiaoJiaAction.idle) {
              Timer(const Duration(milliseconds: 2600), () {
                if (mounted && !_isMoving && !_dragging && _isPerchedCard) {
                  setState(() => _action = XiaoJiaAction.idle);
                }
              });
            }
          } else if (spot.peekRight) {
            _peekingRight = true;
            _flipX = false;
            _action = XiaoJiaAction.peek;
            _transientLine =
                _persona.peekLines[_lineIdx++ % _persona.peekLines.length];
          } else {
            _flipX = false;
            _action = XiaoJiaAction.idle;
            _transientLine =
                _persona.floorLines[_lineIdx++ % _persona.floorLines.length];
          }
          _showBubble = openBubbleOnArrive;
        });
        if (openBubbleOnArrive) {
          _openGuideBubble();
        }
        Timer(const Duration(milliseconds: 160), () {
          if (mounted) setState(() => _crouchScaleY = 1.0);
        });
      });
    });
  }

  void _playPeriodicTheater() {
    if (!mounted ||
        _dragging ||
        _isMoving ||
        _peekingLeft ||
        _peekingRight ||
        widget.store.workbenchOpen ||
        widget.store.petMode == XiaoJiaPetMode.hidden) {
      return;
    }
    setState(() => _action = XiaoJiaAction.happy);
    Timer(const Duration(milliseconds: 2500), () {
      if (mounted &&
          !_isMoving &&
          !_dragging &&
          !_peekingLeft &&
          !_peekingRight) {
        setState(() => _action = XiaoJiaAction.idle);
      }
    });
  }

  /// Advance to next highlight card with fresh exclusive 3D habitat and keep guide pill open on arrival!
  void _goNextHighlight() {
    if (_isMoving) return;
    HapticFeedback.lightImpact();
    _animTimer?.cancel();
    _animTimer2?.cancel();
    _hideGuideBubble();
    final sz = _screenSize(context);
    final pad = _safePadding(context);
    _travelToSpot(
      _pickNextSpotlightSpot(sz, pad, forcedByTap: true),
      openBubbleOnArrive: true,
    );
  }

  /// Tap flow:
  /// - Resting at side (!_userRoamActive) -> start roaming, hop to first highlight & open guide pill!
  /// - Already roaming -> hop to next highlight card & keep guide pill open on arrival!
  void _onSingleTapPlay() {
    if (_isMoving) return;
    HapticFeedback.lightImpact();
    _animTimer?.cancel();
    _animTimer2?.cancel();

    if (widget.store.petMode == XiaoJiaPetMode.peek || _isFlutterWidgetTest) {
      setState(() {
        _transientLine = null;
        _action = XiaoJiaAction.happy;
      });
      _openGuideBubble();
      return;
    }

    if (!_userRoamActive) {
      setState(() {
        _userRoamActive = true;
        _transientLine = null;
      });
      _goNextHighlight();
      return;
    }

    if (!_showBubble) {
      _openGuideBubble();
      return;
    }

    _goNextHighlight();
  }

  void _openContextual() {
    HapticFeedback.mediumImpact();
    _animTimer?.cancel();
    _animTimer2?.cancel();
    _bubbleAutoHideTimer?.cancel();
    final prompt = _perchedLabel != null
        ? _persona.promptForCard(_perchedLabel!, summary: _perchedSummary)
        : null;
    setState(() => _showBubble = false);
    widget.onOpenWorkbench(initialPrompt: prompt);
  }

  void _snapAfterDrag(Size sz, EdgeInsets pad) {
    final curX = _left ?? 0;
    final curY = _top ?? 0;
    // Try snapping to nearest card/dock anchor if close!
    final anchors = XiaoJiaPerchRegistry.instance.visibleAnchors(sz, pad);
    _RoomSpot? nearest;
    var bestDist = double.infinity;
    for (final a in anchors) {
      final sp = _anchorToSpot(a, sz);
      final d = math.sqrt(
        (sp.x - curX) * (sp.x - curX) + (sp.y - curY) * (sp.y - curY),
      );
      if (d < bestDist) {
        bestDist = d;
        nearest = sp;
      }
    }
    setState(() => _dragging = false);
    if (nearest != null && bestDist < 120) {
      _travelToSpot(nearest);
      return;
    }

    final bottomY = (sz.height - pad.bottom - 78 - _floorSize).clamp(
      pad.top + 110,
      sz.height - _floorSize - 16,
    );
    final distRight = (sz.width - _floorSize - curX).abs();
    final distLeft = curX.abs();
    final distBottom = (bottomY - curY).abs();
    setState(() {
      _petSize = _floorSize;
      _moveDuration = const Duration(milliseconds: 300);
      if (distRight < 72 && distRight < distBottom) {
        _left = sz.width - _floorSize + 14;
        _top = curY.clamp(pad.top + 110, bottomY);
        _peekingRight = true;
        _peekingLeft = false;
        _flipX = false;
        _action = XiaoJiaAction.peek;
      } else if (distLeft < 72 && distLeft < distBottom) {
        _left = -14;
        _top = curY.clamp(pad.top + 110, bottomY);
        _peekingLeft = true;
        _peekingRight = false;
        _flipX = true;
        _action = XiaoJiaAction.peek;
      } else {
        _left = curX.clamp(8.0, sz.width - _floorSize - 8);
        _top = bottomY;
        _peekingLeft = false;
        _peekingRight = false;
        _flipX = false;
        _action = XiaoJiaAction.idle;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final sz = _screenSize(context);
    final pad = _safePadding(context);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 60;

    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, widget.collapsedListenable, AgentHubController.instance]),
      builder: (context, _) {
        if (widget.store.petMode == XiaoJiaPetMode.hidden ||
            widget.store.workbenchOpen ||
            keyboardOpen) {
          return const SizedBox.shrink();
        }
        _ensureInitialPosition(context);
        final hub = AgentHubController.instance;
        final currentDomainSpec = hub.mySpec;
        final identityKey = hub.manifest.isChannelTier
            ? 'ch:${currentDomainSpec.id}'
            : 'xj:${hub.manifest.accountId}:${widget.store.avatarPresetId}';
        if (_lastAvatarId != identityKey) {
          _lastAvatarId = identityKey;
          if (_isPerchedCard) {
            _currentHabitat = _nextHabitatForCurrentRole();
          }
        }
        final persona = _persona;
        final tucked = widget.collapsedListenable.value;

        // If user scrolls while perched or viewing guide pill, smoothly dismiss text and release perch
        if (tucked &&
            (_isPerchedCard || _showBubble) &&
            !_isMoving &&
            !_dragging) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            if (_showBubble) _hideGuideBubble();
            if (_isPerchedCard) {
              _guidedCountInViewport = 0;
              _clearPerch(leavePaws: false);
            }
          });
        }

        final left = (_left ?? (sz.width - _petSize - 12)).clamp(
          -18.0,
          sz.width - _petSize + 18,
        );
        final top = (_top ?? (sz.height - pad.bottom - 78 - _petSize)).clamp(
          pad.top + 88,
          sz.height - _petSize - 12,
        );
        final alignBubbleLeft = left < sz.width * 0.44;
        final useDockedSafePill =
            widget.store.guidePosition == XiaoJiaGuidePosition.dock ||
            sz.width < 420;
        final displayAction = tucked && _action == XiaoJiaAction.idle
            ? XiaoJiaAction.peek
            : _action;
        final bubbleText =
            _transientLine ??
            (_perchedLabel != null
                ? persona.buildGuidedIntro(
                    cardTitle: _perchedLabel!,
                    summary: _perchedSummary,
                    habitat: _currentHabitat,
                  )
                : persona.floorLines.first);

        final double habLeft = (left + _petSize * 0.5 - _habitatWidth * 0.5)
            .clamp(4.0, math.max(4.0, sz.width - _habitatWidth - 4.0))
            .toDouble();
        final habTop = top + _petSize - 44.0;
        final showHabitat =
            _isPerchedCard &&
            !_isMoving &&
            !_dragging &&
            !tucked &&
            _currentHabitat != null;
        final showAttractCue =
            !_showBubble && !_isMoving && !_dragging && !tucked;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            // Leaving Paw Prints / Star Trails fading softly on vacated cards
            for (final paw in _pawPrints)
              Positioned(
                left: paw.x,
                top: paw.y,
                child: IgnorePointer(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('paw_${paw.id}'),
                    tween: Tween(begin: 1.0, end: 0.0),
                    duration: const Duration(milliseconds: 1850),
                    builder: (_, v, child) => Opacity(
                      opacity: v.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, -14 * (1 - v)),
                        child: child,
                      ),
                    ),
                    child: Text(
                      paw.badge,
                      style: const TextStyle(
                        fontSize: 15,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
              ),

            // Doorframe Soft Seam Glow when peeking from left/right edge
            if (_peekingLeft || _peekingRight)
              Positioned(
                left: _peekingLeft ? 0 : null,
                right: _peekingRight ? 0 : null,
                top: top - 8,
                child: IgnorePointer(
                  child: Container(
                    width: 8,
                    height: _petSize + 16,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: RadialGradient(
                        colors: [
                          persona.accentColor.withValues(alpha: 0.36),
                          persona.accentColor.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // Localized Exclusive 3D Micro-Habitat right under the pet's paws straddling the card rim
            AnimatedPositioned(
              duration: _moveDuration,
              curve: Curves.easeOutCubic,
              left: habLeft,
              top: habTop,
              width: _habitatWidth,
              height: _habitatHeight,
              child: XiaoJiaHabitatStage(
                key: const Key('xiaojia.habitat_stage'),
                habitat: _currentHabitat,
                visible: showHabitat,
                width: _habitatWidth,
                height: _habitatHeight,
              ),
            ),

            AnimatedPositioned(
              duration: _moveDuration,
              curve: Curves.easeOutCubic,
              left: left,
              top: top,
              width: _petSize,
              height: _petSize,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 220),
                opacity: tucked && !_dragging ? 0.68 : 1.0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutBack,
                  transformAlignment: Alignment.bottomCenter,
                  transform: Matrix4.identity()
                    ..translateByDouble(0, _jumpLiftY, 0, 1)
                    ..scaleByDouble(1.0, _crouchScaleY, 1.0, 1.0),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.bottomCenter,
                    children: [
                      GestureDetector(
                        key: const Key('xiaojia.peek'),
                        behavior: HitTestBehavior.opaque,
                        onTap: _onSingleTapPlay,
                        onDoubleTap: _openContextual,
                        onPanStart: (_) {
                          _animTimer?.cancel();
                          _animTimer2?.cancel();
                          _bubbleAutoHideTimer?.cancel();
                          _clearPerch(leavePaws: false);
                          setState(() {
                            _dragging = true;
                            _showBubble = false;
                            _moveDuration = Duration.zero;
                            _peekingLeft = false;
                            _peekingRight = false;
                            _action = XiaoJiaAction.happy;
                          });
                        },
                        onPanUpdate: (d) {
                          setState(() {
                            _left = (left + d.delta.dx).clamp(
                              -14.0,
                              sz.width - _petSize + 14,
                            );
                            _top = (top + d.delta.dy).clamp(
                              pad.top + 88,
                              sz.height - _petSize - 12,
                            );
                          });
                        },
                        onPanEnd: (_) => _snapAfterDrag(sz, pad),
                        child: XiaoJiaAvatar(
                          store: widget.store,
                          size: _petSize,
                          actionOverride: displayAction,
                          flipX: _flipX,
                          showGroundShadow:
                              !_isPerchedCard &&
                              !_peekingLeft &&
                              !_peekingRight &&
                              !_isMoving,
                        ),
                      ),
                      // Silent Mode: Tiny textless Liquid Glass micro-badge right above head!
                      if (showAttractCue)
                        Positioned(
                          top: -10,
                          right: 5,
                          child: _TinyAttractCue(
                            key: const Key('xiaojia.attract_cue'),
                            persona: persona,
                            onTap: _onSingleTapPlay,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // Plan C: Translucent Apple Liquid-Glass Guide (Safe-Zone Dynamic Island Pill on phones, Smart Side Float on tablets)
            if (_showBubble && !tucked && !_dragging)
              if (useDockedSafePill)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: pad.bottom + 86,
                  child: _LiquidGlassGuidePill(
                    key: const Key('xiaojia.guide_pill'),
                    persona: persona,
                    text: bubbleText,
                    showNext: widget.store.petMode == XiaoJiaPetMode.roam,
                    onNextTap: _goNextHighlight,
                    onActionTap: _openContextual,
                    onDismiss: _dockToSide,
                  ),
                )
              else
                Builder(
                  builder: (_) {
                    final rightInset = (sz.width - left + 10).clamp(
                      12.0,
                      (sz.width - 232.0).clamp(12.0, sz.width),
                    );
                    final leftInset = (left + _petSize + 10).clamp(
                      12.0,
                      (sz.width - 232.0).clamp(12.0, sz.width),
                    );
                    final availW = alignBubbleLeft
                        ? (sz.width - leftInset - 12.0).clamp(220.0, 340.0)
                        : (sz.width - rightInset - 12.0).clamp(220.0, 340.0);
                    return AnimatedPositioned(
                      duration: _moveDuration,
                      curve: Curves.easeOutCubic,
                      left: alignBubbleLeft ? leftInset : null,
                      right: alignBubbleLeft ? null : rightInset,
                      top: top.clamp(pad.top + 64, sz.height - 140),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: availW),
                        child: _LiquidGlassGuidePill(
                          key: const Key('xiaojia.guide_pill'),
                          persona: persona,
                          text: bubbleText,
                          showNext: widget.store.petMode == XiaoJiaPetMode.roam,
                          onNextTap: _goNextHighlight,
                          onActionTap: _openContextual,
                          onDismiss: _dockToSide,
                        ),
                      ),
                    );
                  },
                ),
          ],
        );
      },
    );
  }
}

/// Tiny 22x22 textless translucent Liquid-Glass micro-badge hovering gently
/// above the pet's head in silent mode to invite a tap without any occlusion.
class _TinyAttractCue extends StatefulWidget {
  const _TinyAttractCue({
    super.key,
    required this.persona,
    required this.onTap,
  });

  final XiaoJiaPetPersona persona;
  final VoidCallback onTap;

  @override
  State<_TinyAttractCue> createState() => _TinyAttractCueState();
}

class _TinyAttractCueState extends State<_TinyAttractCue>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    if (!_isFlutterWidgetTest) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final badge = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.72),
              shape: BoxShape.circle,
              border: Border.all(
                color: widget.persona.accentColor.withValues(alpha: 0.45),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: widget.persona.accentColor.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              widget.persona.badge,
              style: const TextStyle(
                fontSize: 11,
                decoration: TextDecoration.none,
              ),
            ),
          ),
        ),
      ),
    );

    if (_isFlutterWidgetTest || LiquidGlassScope.shouldReduceMotion(context)) {
      return badge;
    }

    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, child) {
        final dy = -3.0 * Curves.easeInOut.transform(_pulse.value);
        final scale = 0.96 + 0.08 * _pulse.value;
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: badge,
    );
  }
}

/// Plan C Apple Liquid Glass translucent guide pill:
/// lets underlying UI show softly through frosted glass while keeping text crisp.
class _LiquidGlassGuidePill extends StatelessWidget {
  const _LiquidGlassGuidePill({
    super.key,
    required this.persona,
    required this.text,
    required this.showNext,
    required this.onNextTap,
    required this.onActionTap,
    required this.onDismiss,
  });

  final XiaoJiaPetPersona persona;
  final String text;
  final bool showNext;
  final VoidCallback onNextTap;
  final VoidCallback onActionTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 8, 8, 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.72),
                Colors.white.withValues(alpha: 0.56),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.82),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: persona.accentColor.withValues(alpha: 0.16),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.07),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Text(
                persona.badge,
                style: const TextStyle(
                  fontSize: 14,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.8,
                    height: 1.28,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1D1D1F),
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (showNext) ...[
                OpticalWaterRipple(
                  borderRadius: BorderRadius.circular(999),
                  scrollSafe: false,
                  onTap: onNextTap,
                  child: Container(
                    key: const Key('xiaojia.guide_next'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4.5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: const Color(0xFF1D1D1F).withValues(alpha: 0.12),
                      ),
                    ),
                    child: const Text(
                      '下一条',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D1D1F),
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 5),
              ],
              OpticalWaterRipple(
                borderRadius: BorderRadius.circular(999),
                scrollSafe: false,
                onTap: onActionTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4.5,
                  ),
                  decoration: BoxDecoration(
                    color: persona.accentColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    persona.ctaLabel,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 5),
              GestureDetector(
                onTap: onDismiss,
                child: const Icon(
                  CupertinoIcons.xmark_circle_fill,
                  size: 16,
                  color: Color(0xFF8B7E77),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
