import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'liquid_glass_theme.dart';

/// Tier 3 Extreme Fluid touch container tuned for native iOS 27 scroll-safe feel:
/// - Scroll-arena guard (`60ms` hold check before depressing/rippling) so flicking
///   a feed NEVER flashes stray ripples or shrinks cards under your scrolling thumb.
/// - On a quick confirmed tap (< 60ms), triggers crisp colorless dual-ring optical
///   water ripple right at the exact tap origin + snappy spring release.
/// - Single clean haptic pulse (opt-out via [enableHaptic] to prevent double haptics).
class OpticalWaterRipple extends StatefulWidget {
  const OpticalWaterRipple({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.enableHaptic = true,
    this.pressScale = 0.972,
    this.rippleMaxRadius,
    this.rippleTint,
    this.scrollSafe = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius borderRadius;
  final bool enableHaptic;
  final double pressScale;
  final double? rippleMaxRadius;
  final Color? rippleTint;

  /// When true (default for feed cards), delays press depression by 60ms so
  /// vertical list drags resolve cleanly without false card shrink/ripple flashes.
  final bool scrollSafe;

  @override
  State<OpticalWaterRipple> createState() => _OpticalWaterRippleState();
}

class _OpticalWaterRippleState extends State<OpticalWaterRipple>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rippleController;
  Timer? _pressDelayTimer;
  Offset? _pendingOrigin;
  Offset? _tapOrigin;
  bool _pressed = false;
  bool _rippledOnDown = false;

  @override
  void initState() {
    super.initState();
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void dispose() {
    _pressDelayTimer?.cancel();
    _rippleController.dispose();
    super.dispose();
  }

  void _triggerRipple(Offset localPosition) {
    if (!mounted || LiquidGlassScope.shouldReduceMotion(context)) return;
    _tapOrigin = localPosition;
    _rippleController.forward(from: 0);
  }

  void _handleTapDown(TapDownDetails details) {
    _pendingOrigin = details.localPosition;
    _rippledOnDown = false;
    _pressDelayTimer?.cancel();
    if (!widget.scrollSafe) {
      setState(() => _pressed = true);
      _rippledOnDown = true;
      _triggerRipple(details.localPosition);
      return;
    }
    _pressDelayTimer = Timer(const Duration(milliseconds: 60), () {
      if (!mounted) return;
      setState(() => _pressed = true);
      if (_pendingOrigin != null) {
        _rippledOnDown = true;
        _triggerRipple(_pendingOrigin!);
      }
    });
  }

  void _handleRelease() {
    _pressDelayTimer?.cancel();
    if (_pressed) {
      setState(() => _pressed = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = LiquidGlassScope.shouldReduceMotion(context);
    final enabled = widget.onTap != null || widget.onLongPress != null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: !enabled ? null : _handleTapDown,
      onTapUp: !enabled ? null : (_) => _handleRelease(),
      onTapCancel: !enabled
          ? null
          : () {
              _pendingOrigin = null;
              _handleRelease();
            },
      onTap: widget.onTap == null
          ? null
          : () {
              if (!_rippledOnDown && _pendingOrigin != null) {
                _triggerRipple(_pendingOrigin!);
              }
              if (widget.enableHaptic) {
                HapticFeedback.selectionClick();
              }
              widget.onTap?.call();
            },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              if (widget.enableHaptic) {
                HapticFeedback.lightImpact();
              }
              widget.onLongPress?.call();
            },
      child: AnimatedScale(
        scale: (_pressed && !reduceMotion) ? widget.pressScale : 1.0,
        duration: Duration(milliseconds: _pressed ? 95 : 220),
        curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: ClipRRect(
          borderRadius: widget.borderRadius,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              widget.child,
              if (!reduceMotion)
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _rippleController,
                        builder: (context, _) {
                          if (_tapOrigin == null ||
                              _rippleController.value == 0 ||
                              _rippleController.value >= 1) {
                            return const SizedBox.shrink();
                          }
                          return CustomPaint(
                            painter: _OpticalWaterRipplePainter(
                              origin: _tapOrigin!,
                              progress: _rippleController.value,
                              maxRadiusOverride: widget.rippleMaxRadius,
                              tint: widget.rippleTint,
                            ),
                          );
                        },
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

class _OpticalWaterRipplePainter extends CustomPainter {
  _OpticalWaterRipplePainter({
    required this.origin,
    required this.progress,
    this.maxRadiusOverride,
    this.tint,
  });

  final Offset origin;
  final double progress;
  final double? maxRadiusOverride;
  final Color? tint;

  @override
  void paint(Canvas canvas, Size size) {
    final maxR =
        maxRadiusOverride ??
        math.min(math.max(size.width, size.height) * 0.62, 134.0);

    // Primary optical wave crest (0.0 -> 1.0)
    final p1 = Curves.easeOutCubic.transform(progress);
    final r1 = 8.0 + maxR * p1;
    final alpha1 = (1.0 - progress).clamp(0.0, 1.0);

    // Subtle dark refraction trough just outside the bright white crest.
    final troughPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = Colors.black.withValues(alpha: 0.05 * alpha1);
    canvas.drawCircle(origin, r1 + 1.3, troughPaint);

    // Primary crisp white meniscus highlight ring.
    final crestColor = tint ?? Colors.white;
    final crestPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = crestColor.withValues(alpha: 0.70 * alpha1);
    canvas.drawCircle(origin, r1, crestPaint);

    // Soft colorless internal sheen near tap point that dissipates quickly.
    if (progress < 0.42) {
      final sheenAlpha = (1.0 - progress / 0.42) * 0.12;
      final sheenPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: sheenAlpha),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: origin, radius: r1));
      canvas.drawCircle(origin, r1, sheenPaint);
    }

    // Secondary trailing harmonic ring delayed by ~80ms (progress > 0.15).
    if (progress > 0.15) {
      final rawP2 = ((progress - 0.15) / 0.85).clamp(0.0, 1.0);
      final p2 = Curves.easeOutQuart.transform(rawP2);
      final r2 = 6.0 + maxR * 0.76 * p2;
      final alpha2 = (1.0 - rawP2) * 0.48;

      final ring2Paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = crestColor.withValues(alpha: alpha2);
      canvas.drawCircle(origin, r2, ring2Paint);

      final ring2Trough = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = Colors.black.withValues(alpha: 0.028 * (1.0 - rawP2));
      canvas.drawCircle(origin, r2 + 1.0, ring2Trough);
    }
  }

  @override
  bool shouldRepaint(_OpticalWaterRipplePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.origin != origin;
}
