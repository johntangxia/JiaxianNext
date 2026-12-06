import 'dart:math' as math;
import 'dart:ui';

import 'package:app_ui/app_ui.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'liquid_glass_surface.dart';
import 'liquid_glass_theme.dart';
import 'optical_water_ripple.dart';

/// Floating 5-Tab iOS 27 Liquid Glass Bottom Dock (`首页 / 视频 / 发布 / 消息 / 我的`).
///
/// Benchmarked against iPhone iOS 27 native Tab Bar:
/// - **Single gliding 3D convex crystal droplet** driven by [SpringSimulation]
///   (`stiffness: 380, damping: 28`), gliding smoothly across tabs with velocity stretch.
/// - **1:1 horizontal drag-scrub**: press & drag across the dock to glide the crystal
///   droplet directly under your thumb and snap into any tab with haptic feedback.
/// - **Silky Option-A scroll collapse**: listens to [collapsedListenable] directly
///   (zero parent shell rebuild!) and morphs height + label opacity continuously via
///   [AnimationController] without hard-unmounting text widgets.
class LiquidBottomDock extends StatefulWidget {
  const LiquidBottomDock({
    super.key,
    required this.items,
    required this.selectedId,
    required this.collapsedListenable,
    required this.unreadMessages,
    required this.onSelect,
  });

  final List<NavigationItemSpec> items;
  final String selectedId;
  final ValueListenable<bool> collapsedListenable;
  final int unreadMessages;
  final ValueChanged<String> onSelect;

  @override
  State<LiquidBottomDock> createState() => _LiquidBottomDockState();
}

class _LiquidBottomDockState extends State<LiquidBottomDock>
    with TickerProviderStateMixin {
  static const _dropletSpring = SpringDescription(
    mass: 1.0,
    stiffness: 380.0,
    damping: 28.0,
  );

  late final AnimationController _indexCtrl;
  late final AnimationController _collapseCtrl;
  late final AnimationController _scrubScaleCtrl;

  bool _dragging = false;
  int? _hoverDragIndex;
  double _lastDragVelocity = 0;

  int get _selectedIndex {
    final i = widget.items.indexWhere((e) => e.id == widget.selectedId);
    return i < 0 ? 0 : i;
  }

  @override
  void initState() {
    super.initState();
    _indexCtrl = AnimationController.unbounded(
      vsync: this,
      value: _selectedIndex.toDouble(),
    );
    _collapseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      value: widget.collapsedListenable.value ? 1.0 : 0.0,
    );
    _scrubScaleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: 0.0,
    );
    widget.collapsedListenable.addListener(_handleCollapseChange);
  }

  @override
  void didUpdateWidget(LiquidBottomDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collapsedListenable != widget.collapsedListenable) {
      oldWidget.collapsedListenable.removeListener(_handleCollapseChange);
      widget.collapsedListenable.addListener(_handleCollapseChange);
      _handleCollapseChange();
    }
    if (oldWidget.selectedId != widget.selectedId && !_dragging) {
      _springToIndex(_selectedIndex);
    }
  }

  @override
  void dispose() {
    widget.collapsedListenable.removeListener(_handleCollapseChange);
    _indexCtrl.dispose();
    _collapseCtrl.dispose();
    _scrubScaleCtrl.dispose();
    super.dispose();
  }

  void _handleCollapseChange() {
    final target = widget.collapsedListenable.value ? 1.0 : 0.0;
    if (!mounted) return;
    if (LiquidGlassScope.shouldReduceMotion(context)) {
      _collapseCtrl.value = target;
    } else {
      _collapseCtrl.animateTo(
        target,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _springToIndex(int targetIndex, {double? initialVelocity}) {
    if (!mounted) return;
    if (LiquidGlassScope.shouldReduceMotion(context)) {
      _indexCtrl.value = targetIndex.toDouble();
      return;
    }
    _indexCtrl.animateWith(
      SpringSimulation(
        _dropletSpring,
        _indexCtrl.value,
        targetIndex.toDouble(),
        initialVelocity ?? _indexCtrl.velocity,
      ),
    );
  }

  void _handleTabTap(int index) {
    final item = widget.items[index];
    HapticFeedback.selectionClick();
    _springToIndex(index);
    widget.onSelect(item.id);
  }

  void _onDragStart(DragStartDetails details, double trackWidth) {
    if (trackWidth <= 0) return;
    _dragging = true;
    _lastDragVelocity = 0;
    _scrubScaleCtrl.animateTo(1.0, curve: Curves.easeOutCubic);
    _updateDragPosition(details.localPosition.dx, trackWidth);
  }

  void _onDragUpdate(DragUpdateDetails details, double trackWidth) {
    if (trackWidth <= 0) return;
    _lastDragVelocity = (details.primaryDelta ?? 0) / (trackWidth / 5) * 30;
    _updateDragPosition(details.localPosition.dx, trackWidth);
  }

  void _updateDragPosition(double dx, double trackWidth) {
    final slotWidth = trackWidth / widget.items.length;
    final fractional = ((dx / slotWidth) - 0.5).clamp(
      0.0,
      (widget.items.length - 1).toDouble(),
    );
    _indexCtrl.value = fractional;
    final nearest = fractional.round();
    if (nearest != _hoverDragIndex) {
      _hoverDragIndex = nearest;
      HapticFeedback.selectionClick();
      setState(() {});
    }
  }

  void _onDragEnd(DragEndDetails details) {
    _dragging = false;
    _scrubScaleCtrl.animateTo(0.0, curve: Curves.easeOutCubic);
    final target = (_hoverDragIndex ?? _indexCtrl.value.round()).clamp(
      0,
      widget.items.length - 1,
    );
    _hoverDragIndex = null;
    HapticFeedback.lightImpact();
    _springToIndex(target, initialVelocity: _lastDragVelocity.clamp(-8.0, 8.0));
    widget.onSelect(widget.items[target].id);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final width = MediaQuery.sizeOf(context).width;
    final maxDockWidth = width >= 600 ? 460.0 : width - 24;
    final clarity = LiquidGlassScope.of(context).clarity;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        12,
        4,
        12,
        bottomInset > 0 ? bottomInset + 4 : 12,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxDockWidth),
          child: AnimatedBuilder(
            animation: _collapseCtrl,
            builder: (context, _) {
              final collapseT = _collapseCtrl.value;
              final dockHeight = lerpDouble(62, 50, collapseT)!;
              return LiquidGlassSurface(
                pill: true,
                condensed: collapseT > 0.5,
                elevation: lerpDouble(1.25, 1.0, collapseT)!,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                child: SizedBox(
                  height: dockHeight - 10,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final trackWidth = constraints.maxWidth;
                      final visualActiveIdx =
                          _dragging && _hoverDragIndex != null
                          ? _hoverDragIndex!
                          : _selectedIndex;

                      return GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onHorizontalDragStart: (d) =>
                            _onDragStart(d, trackWidth),
                        onHorizontalDragUpdate: (d) =>
                            _onDragUpdate(d, trackWidth),
                        onHorizontalDragEnd: _onDragEnd,
                        onHorizontalDragCancel: () {
                          _dragging = false;
                          _hoverDragIndex = null;
                          _scrubScaleCtrl.animateTo(0.0);
                          _springToIndex(_selectedIndex);
                          setState(() {});
                        },
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // Gliding 3D convex crystal droplet behind tabs
                            Positioned.fill(
                              child: IgnorePointer(
                                child: RepaintBoundary(
                                  child: AnimatedBuilder(
                                    animation: Listenable.merge([
                                      _indexCtrl,
                                      _scrubScaleCtrl,
                                    ]),
                                    builder: (context, _) => CustomPaint(
                                      painter: _DockCrystalDropletPainter(
                                        fractionalIndex: _indexCtrl.value,
                                        itemCount: widget.items.length,
                                        velocitySlotsPerSec: _dragging
                                            ? _lastDragVelocity
                                            : _indexCtrl.velocity,
                                        scrubLift: _scrubScaleCtrl.value,
                                        clarity: clarity,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                for (var i = 0; i < widget.items.length; i++)
                                  Expanded(
                                    child: _DockTabButton(
                                      item: widget.items[i],
                                      selected: i == visualActiveIdx,
                                      collapseT: collapseT,
                                      isPublish:
                                          widget.items[i].id == 'publish',
                                      badgeCount:
                                          widget.items[i].id == 'messages'
                                          ? widget.unreadMessages
                                          : 0,
                                      onTap: () => _handleTabTap(i),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DockCrystalDropletPainter extends CustomPainter {
  _DockCrystalDropletPainter({
    required this.fractionalIndex,
    required this.itemCount,
    required this.velocitySlotsPerSec,
    required this.scrubLift,
    required this.clarity,
  });

  final double fractionalIndex;
  final int itemCount;
  final double velocitySlotsPerSec;
  final double scrubLift;
  final double clarity;

  @override
  void paint(Canvas canvas, Size size) {
    if (itemCount <= 0 || size.width <= 0 || size.height <= 0) return;

    // Smoothly fade the white crystal droplet right over the center blue `+` button (index 2)
    // so it never clashes with the solid Apple Blue publish pill.
    final publishIdx = itemCount == 5 ? 2.0 : -10.0;
    final distFromPublish = (fractionalIndex - publishIdx).abs();
    final visibility = distFromPublish >= 0.45
        ? 1.0
        : Curves.easeOut.transform((distFromPublish / 0.45).clamp(0.0, 1.0));
    if (visibility <= 0.02) return;

    final slotW = size.width / itemCount;
    final centerX = (fractionalIndex + 0.5) * slotW;
    final speedNorm = (velocitySlotsPerSec.abs() / 11.0).clamp(0.0, 1.0);

    final stretchX = 1.0 + speedNorm * 0.20 + scrubLift * 0.06;
    final squashY = (1.0 - speedNorm * 0.07) + scrubLift * 0.05;

    final w = (slotW - 4) * stretchX;
    final h = (size.height - 2) * squashY;
    final rect = Rect.fromCenter(
      center: Offset(centerX, size.height / 2),
      width: w,
      height: h,
    );
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(h / 2));

    // Velocity-coupled liquid wake bridge
    if (speedNorm > 0.06) {
      final trail = (speedNorm * slotW * 0.55).clamp(6.0, slotW * 0.65);
      final dir = velocitySlotsPerSec >= 0 ? -1.0 : 1.0;
      final wakeRect = Rect.fromLTRB(
        dir < 0 ? rect.left - trail : rect.left + 8,
        rect.top + 4,
        dir > 0 ? rect.right + trail : rect.right - 8,
        rect.bottom - 4,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          wakeRect,
          Radius.circular(math.max(wakeRect.height / 2, 1)),
        ),
        Paint()
          ..shader = LinearGradient(
            begin: dir < 0 ? Alignment.centerLeft : Alignment.centerRight,
            end: dir < 0 ? Alignment.centerRight : Alignment.centerLeft,
            colors: [
              Colors.white.withValues(alpha: 0.0),
              Colors.white.withValues(alpha: 0.36 * speedNorm * visibility),
            ],
          ).createShader(wakeRect),
      );
    }

    // Soft caustic shadow
    canvas.drawRRect(
      rrect.shift(Offset(0, 2.0 + scrubLift * 1.5)),
      Paint()
        ..color = Colors.black.withValues(
          alpha: (0.068 + scrubLift * 0.03) * visibility,
        )
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 7 + scrubLift * 3),
    );

    // 3D convex colorless crystal fill
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(
              alpha: lerpDouble(0.98, 0.92, clarity)! * visibility,
            ),
            Colors.white.withValues(
              alpha: lerpDouble(0.90, 0.78, clarity)! * visibility,
            ),
            const Color(
              0xFFF3F4F6,
            ).withValues(alpha: lerpDouble(0.86, 0.72, clarity)! * visibility),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );

    // Crisp rim + top meniscus arc
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.98 * visibility),
            Colors.black.withValues(alpha: 0.055 * visibility),
          ],
        ).createShader(rect),
    );

    final meniscus = Rect.fromLTRB(
      rect.left + rect.width * 0.16,
      rect.top + 1.8,
      rect.right - rect.width * 0.16,
      rect.top + rect.height * 0.40,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        meniscus,
        Radius.circular(math.max(meniscus.height, 1)),
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.90 * visibility),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(meniscus),
    );
  }

  @override
  bool shouldRepaint(_DockCrystalDropletPainter oldDelegate) =>
      oldDelegate.fractionalIndex != fractionalIndex ||
      oldDelegate.velocitySlotsPerSec != velocitySlotsPerSec ||
      oldDelegate.scrubLift != scrubLift ||
      oldDelegate.clarity != clarity;
}

class _DockTabButton extends StatelessWidget {
  const _DockTabButton({
    required this.item,
    required this.selected,
    required this.collapseT,
    required this.isPublish,
    required this.badgeCount,
    required this.onTap,
  });

  final NavigationItemSpec item;
  final bool selected;
  final double collapseT;
  final bool isPublish;
  final int badgeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (isPublish) {
      final pillH = lerpDouble(44, 38, collapseT)!;
      final pillW = lerpDouble(56, 48, collapseT)!;
      return Semantics(
        selected: selected,
        button: true,
        label: item.label,
        child: OpticalWaterRipple(
          borderRadius: BorderRadius.circular(999),
          rippleTint: Colors.white,
          enableHaptic: false,
          scrollSafe: false,
          pressScale: 0.93,
          onTap: onTap,
          child: Center(
            child: Container(
              key: Key('tab.${item.id}'),
              height: pillH,
              width: pillW,
              decoration: BoxDecoration(
                color: JiaxianColors.primary,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: JiaxianColors.primary.withValues(alpha: 0.28),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                CupertinoIcons.add,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ),
      );
    }

    final labelFactor = (1.0 - collapseT * 1.15).clamp(0.0, 1.0);

    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      child: OpticalWaterRipple(
        borderRadius: BorderRadius.circular(999),
        enableHaptic: false,
        scrollSafe: false,
        pressScale: 0.95,
        onTap: onTap,
        child: SizedBox.expand(
          key: Key('tab.${item.id}'),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.06 : 1.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    item.iconBuilder(selected),
                    if (badgeCount > 0)
                      Positioned(
                        right: -8,
                        top: -4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4.5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: JiaxianColors.negative,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.white, width: 1.2),
                          ),
                          child: Text(
                            badgeCount > 99 ? '99+' : '$badgeCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              fontFeatures: JiaxianTheme.tabularFigures,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Continuous height & opacity morph (NEVER hard-unmounts text!)
              ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: labelFactor,
                  child: Opacity(
                    opacity: labelFactor,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2.5),
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selected
                              ? JiaxianColors.primary
                              : JiaxianColors.inkSecondary,
                        ),
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
