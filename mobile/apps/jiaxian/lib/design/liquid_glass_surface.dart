import 'dart:ui';

import 'package:flutter/material.dart';

import 'liquid_glass_theme.dart';

/// Pure colorless Apple iOS 27 Liquid Glass surface isolated in its own
/// [RepaintBoundary] for 120Hz scroll compositing.
///
/// Reacts in real time to [LiquidGlassScope.clarity] (0.0 frosted .. 1.0 crystal)
/// with top-edge meniscus specular highlight, [TileMode.clamp] blur edges (zero
/// dark halo bleed), and crisp neutral containment.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.radius = 22,
    this.padding = EdgeInsets.zero,
    this.condensed = false,
    this.pill = false,
    this.elevation = 1.0,
    this.tintColor,
    this.borderColor,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool condensed;
  final bool pill;
  final double elevation;
  final Color? tintColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final scope = LiquidGlassScope.of(context);
    final clarity = scope.clarity.clamp(0.0, 1.0);
    // Frosted (0.0) -> higher opacity & softer blur; Crystal (1.0) -> clear lens & crisp blur.
    final baseAlpha =
        lerpDouble(0.90, 0.58, clarity)! + (condensed ? 0.06 : 0.0);
    final blurSigma = lerpDouble(15, 22, clarity)!;
    final borderRadius = BorderRadius.circular(pill ? 999 : radius);

    final surfaceColor = tintColor != null
        ? tintColor!.withValues(alpha: baseAlpha.clamp(0.45, 0.96))
        : Colors.white.withValues(alpha: baseAlpha.clamp(0.45, 0.96));

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: elevation <= 0
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.055 * elevation),
                    blurRadius: 20 * elevation,
                    offset: Offset(0, 7 * elevation),
                    spreadRadius: -4,
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.028 * elevation),
                    blurRadius: 4 * elevation,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: blurSigma,
              sigmaY: blurSigma,
              tileMode: TileMode.clamp,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                color: surfaceColor,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(
                      alpha: (lerpDouble(0.58, 0.80, clarity)!).clamp(0.0, 1.0),
                    ),
                    surfaceColor,
                    Colors.white.withValues(
                      alpha: (baseAlpha * 0.88).clamp(0.35, 0.95),
                    ),
                  ],
                  stops: const [0.0, 0.24, 1.0],
                ),
                border: Border.all(
                  color:
                      borderColor ??
                      Colors.white.withValues(
                        alpha: lerpDouble(0.76, 0.94, clarity)!,
                      ),
                  width: 1.0,
                ),
              ),
              child: Stack(
                children: [
                  // Subtle top-rim meniscus highlight for optical glass depth.
                  Positioned(
                    left: pill ? 14 : 10,
                    right: pill ? 14 : 10,
                    top: 0.5,
                    height: 1.2,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.0),
                              Colors.white.withValues(alpha: 0.95),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(padding: padding, child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Elevated pure white Apple squircle card isolated in its own [RepaintBoundary]
/// so scrolling feeds composite at 120Hz with zero redundant card repaints.
class JiaxianCard extends StatelessWidget {
  const JiaxianCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.color = JiaxianColors.surface,
    this.borderColor,
    this.margin = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final Color? borderColor;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Padding(
        padding: margin,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: color,
            shape: JiaxianTheme.squircle(
              radius,
              side: BorderSide(
                color: borderColor ?? JiaxianColors.hairline,
                width: 0.8,
              ),
            ),
            shadows: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.032),
                blurRadius: 16,
                offset: const Offset(0, 4),
                spreadRadius: -2,
              ),
            ],
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
