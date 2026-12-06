import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Apple iOS 27 Liquid Glass 2.0 design tokens and responsive metrics.
///
/// Strict color discipline:
/// - Unified light canvas `#F5F5F7`, pure white elevated squircles `#FFFFFF`.
/// - Single primary interactive accent: Apple System Blue `#007AFF`.
/// - Zero blue hover/focus smog: glass reflections and ripples are purely colorless.
abstract final class JiaxianColors {
  static const canvas = Color(0xFFF5F5F7);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceGrouped = Color(0xFFF2F2F7);
  static const primary = Color(0xFF007AFF);
  static const primarySoft = Color(0x14007AFF);

  static const ink = Color(0xFF1D1D1F);
  static const inkSecondary = Color(0xFF515154);
  static const inkMuted = Color(0xFF86868B);
  static const hairline = Color(0x14000000);
  static const hairlineStrong = Color(0x1F000000);

  // Semantic colors strictly reserved for data delta, status & alert severity.
  static const positive = Color(0xFF34C759);
  static const warning = Color(0xFFFF9500);
  static const negative = Color(0xFFFF3B30);
  static const purple = Color(0xFF5856D6);
  static const teal = Color(0xFF30B0C7);
}

/// Responsive layout breakpoints covering iPhone 11 Pro Max (414pt),
/// standard Android phones (360-430dp), and Huawei Mate XT unfolded modes
/// (dual-screen ~680dp, tri-fold tablet ~960dp+).
class JiaxianLayout {
  const JiaxianLayout._();

  static bool isCompact(double width) => width < 600;
  static bool isExpanded(double width) => width >= 600;
  static bool isTriFoldWide(double width) => width >= 860;

  static int gridColumns(double width) {
    if (width >= 900) return 3;
    if (width >= 600) return 2;
    return 1;
  }

  static double contentMaxWidth(double width) {
    if (width >= 900) return 920;
    if (width >= 600) return 720;
    return width;
  }

  static EdgeInsets pagePadding(double width) {
    if (width >= 860) return const EdgeInsets.symmetric(horizontal: 24);
    if (width >= 600) return const EdgeInsets.symmetric(horizontal: 20);
    return const EdgeInsets.symmetric(horizontal: 14);
  }
}

/// Inherited scope distributing live Liquid Glass clarity (0.0 frosted .. 1.0 crystal)
/// and reduced-motion preference across all glass surfaces and fluid components.
class LiquidGlassScope extends InheritedWidget {
  const LiquidGlassScope({
    super.key,
    required this.clarity,
    required this.reducedMotion,
    required super.child,
  });

  /// 0.0 = high-contrast frosted glass, 1.0 = ultra-clear crystal refraction.
  final double clarity;
  final bool reducedMotion;

  static LiquidGlassScope of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<LiquidGlassScope>();
    return scope ??
        const LiquidGlassScope(
          clarity: 0.62,
          reducedMotion: false,
          child: SizedBox.shrink(),
        );
  }

  static bool shouldReduceMotion(BuildContext context) {
    final scope = of(context);
    return scope.reducedMotion || MediaQuery.disableAnimationsOf(context);
  }

  @override
  bool updateShouldNotify(LiquidGlassScope oldWidget) =>
      clarity != oldWidget.clarity || reducedMotion != oldWidget.reducedMotion;
}

class JiaxianTheme {
  const JiaxianTheme._();

  static const tabularFigures = [FontFeature.tabularFigures()];

  static ShapeBorder squircle(
    double radius, {
    BorderSide side = BorderSide.none,
  }) {
    return ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(radius * 2.15),
      side: side,
    );
  }

  static ThemeData buildTheme() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: JiaxianColors.canvas,
      colorScheme: ColorScheme.fromSeed(
        seedColor: JiaxianColors.primary,
        primary: JiaxianColors.primary,
        surface: JiaxianColors.surface,
        error: JiaxianColors.negative,
      ),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      cupertinoOverrideTheme: const CupertinoThemeData(
        primaryColor: JiaxianColors.primary,
        brightness: Brightness.light,
        scaffoldBackgroundColor: JiaxianColors.canvas,
      ),
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: JiaxianColors.ink,
        titleTextStyle: TextStyle(
          color: JiaxianColors.ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: JiaxianColors.hairline,
        thickness: 0.6,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: JiaxianColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: squircle(
          20,
          side: const BorderSide(color: JiaxianColors.hairline),
        ),
      ),
      textTheme: base.textTheme.apply(
        bodyColor: JiaxianColors.ink,
        displayColor: JiaxianColors.ink,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
    );
  }
}
