import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'liquid_glass_theme.dart';

class FluidDropletItem {
  const FluidDropletItem({
    required this.id,
    required this.label,
    this.badgeCount = 0,
    this.icon,
  });

  final String id;
  final String label;
  final int badgeCount;
  final IconData? icon;
}

/// iOS 27 Spring-Physics 3D Crystal Droplet Bar for 28-channel feeds & segmented pills.
///
/// Key smoothness upgrades over piecewise cubic/sine curves:
/// - **Zero 1-frame lag**: starts the spring synchronously on tap before parent rebuild.
/// - **True C²-continuous interruptible [SpringSimulation]**: rapid A -> B -> C taps
///   carry live momentum smoothly with zero teleport or derivative kink.
/// - **Velocity-coupled optics**: real physical speed (`px/s`) directly drives
///   volume-preserving stretch and the translucent liquid wake bridge.
class FluidDropletBar extends StatefulWidget {
  const FluidDropletBar({
    super.key,
    required this.items,
    required this.selectedId,
    required this.onSelected,
    this.scrollable = true,
    this.height = 42,
    this.padding = const EdgeInsets.all(4),
    this.trailing,
  });

  final List<FluidDropletItem> items;
  final String selectedId;
  final ValueChanged<String> onSelected;
  final bool scrollable;
  final double height;
  final EdgeInsets padding;
  final Widget? trailing;

  @override
  State<FluidDropletBar> createState() => _FluidDropletBarState();
}

class _FluidDropletBarState extends State<FluidDropletBar>
    with TickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1.0,
    stiffness: 350.0,
    damping: 26.5,
  );

  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _itemKeys = {};
  final GlobalKey _rowKey = GlobalKey();

  late final AnimationController _xController;
  late final AnimationController _wController;
  double _dropletTop = 0;
  double _dropletHeight = 34;
  bool _hasMeasured = false;
  String? _inFlightTargetId;

  @override
  void initState() {
    super.initState();
    _xController = AnimationController.unbounded(vsync: this);
    _wController = AnimationController.unbounded(vsync: this);
    _syncKeys();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureInitial());
  }

  @override
  void didUpdateWidget(FluidDropletBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncKeys();
    if (oldWidget.selectedId != widget.selectedId) {
      if (_inFlightTargetId == widget.selectedId) {
        _inFlightTargetId = null;
      } else {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _animateSpringTo(widget.selectedId),
        );
      }
    } else if (oldWidget.items.length != widget.items.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureInitial());
    }
  }

  @override
  void dispose() {
    _xController.dispose();
    _wController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _syncKeys() {
    for (final item in widget.items) {
      _itemKeys.putIfAbsent(item.id, GlobalKey.new);
    }
  }

  Rect? _measureItemRect(String id) {
    final rowBox = _rowKey.currentContext?.findRenderObject() as RenderBox?;
    final itemBox =
        _itemKeys[id]?.currentContext?.findRenderObject() as RenderBox?;
    if (rowBox == null ||
        itemBox == null ||
        !rowBox.hasSize ||
        !itemBox.hasSize) {
      return null;
    }
    final offset = itemBox.localToGlobal(Offset.zero, ancestor: rowBox);
    return offset & itemBox.size;
  }

  void _measureInitial() {
    if (!mounted) return;
    final target = _measureItemRect(widget.selectedId);
    if (target != null) {
      _xController.value = target.center.dx;
      _wController.value = target.width;
      setState(() {
        _dropletTop = target.top;
        _dropletHeight = target.height;
        _hasMeasured = true;
      });
      _centerSelectedItem(target, animate: false);
    }
  }

  void _animateSpringTo(String targetId) {
    if (!mounted) return;
    final target = _measureItemRect(targetId);
    if (target == null) return;

    _dropletTop = target.top;
    _dropletHeight = target.height;

    if (!_hasMeasured || LiquidGlassScope.shouldReduceMotion(context)) {
      _xController.value = target.center.dx;
      _wController.value = target.width;
      if (!_hasMeasured) {
        setState(() => _hasMeasured = true);
      }
      _centerSelectedItem(target, animate: false);
      return;
    }

    final currentX = _xController.value;
    final currentVx = _xController.velocity;
    final currentW = _wController.value;
    final currentVw = _wController.velocity;

    _xController.animateWith(
      SpringSimulation(_spring, currentX, target.center.dx, currentVx),
    );
    _wController.animateWith(
      SpringSimulation(_spring, currentW, target.width, currentVw),
    );

    _centerSelectedItem(target, animate: true);
  }

  void _centerSelectedItem(Rect target, {required bool animate}) {
    if (!widget.scrollable || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final desired = (target.center.dx - pos.viewportDimension * 0.48).clamp(
      0.0,
      pos.maxScrollExtent,
    );
    if (!animate) {
      _scrollController.jumpTo(desired);
    } else {
      _scrollController.animateTo(
        desired,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _handleTapItem(FluidDropletItem item) {
    if (item.id == widget.selectedId) {
      widget.onSelected(item.id);
      return;
    }
    HapticFeedback.selectionClick();
    // Start spring synchronously on Frame 0 so droplet & text move in lockstep.
    _inFlightTargetId = item.id;
    _animateSpringTo(item.id);
    widget.onSelected(item.id);
  }

  @override
  Widget build(BuildContext context) {
    final clarity = LiquidGlassScope.of(context).clarity;
    final trackAlpha = lerpDouble(0.84, 0.58, clarity)!;
    final blurSigma = lerpDouble(15, 22, clarity)!;

    final trackChild = Stack(
      key: _rowKey,
      clipBehavior: Clip.none,
      children: [
        // Real spring-driven liquid wake + 3D convex crystal droplet layer
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: Listenable.merge([_xController, _wController]),
                builder: (context, _) {
                  if (!_hasMeasured) return const SizedBox.shrink();
                  return CustomPaint(
                    painter: _SpringCrystalDropletPainter(
                      centerX: _xController.value,
                      width: _wController.value,
                      top: _dropletTop,
                      height: _dropletHeight,
                      velocityX: _xController.velocity,
                      clarity: clarity,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        Row(
          mainAxisSize: widget.scrollable ? MainAxisSize.min : MainAxisSize.max,
          children: [
            for (final item in widget.items)
              widget.scrollable
                  ? _buildItem(item)
                  : Expanded(child: _buildItem(item)),
          ],
        ),
      ],
    );

    final innerContent = widget.scrollable
        ? SingleChildScrollView(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: widget.padding,
            child: trackChild,
          )
        : Padding(padding: widget.padding, child: trackChild);

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: blurSigma,
            sigmaY: blurSigma,
            tileMode: TileMode.clamp,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: Colors.white.withValues(alpha: trackAlpha),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.90),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.045),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: SizedBox(
              height: widget.height,
              child: Row(
                children: [
                  Expanded(child: innerContent),
                  if (widget.trailing != null) ...[
                    Container(
                      width: 1,
                      height: 20,
                      color: JiaxianColors.hairlineStrong,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 4, left: 2),
                      child: widget.trailing!,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(FluidDropletItem item) {
    final selected = item.id == widget.selectedId;
    return GestureDetector(
      key: _itemKeys[item.id],
      behavior: HitTestBehavior.opaque,
      onTap: () => _handleTapItem(item),
      child: Container(
        key: Key('droplet.${item.id}'),
        height: widget.height - widget.padding.vertical,
        padding: EdgeInsets.symmetric(horizontal: widget.scrollable ? 14 : 6),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (item.icon != null) ...[
              Icon(
                item.icon,
                size: 14,
                color: selected
                    ? JiaxianColors.primary
                    : JiaxianColors.inkSecondary,
              ),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  letterSpacing: -0.1,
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
            if (item.badgeCount > 0) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? JiaxianColors.primary.withValues(alpha: 0.12)
                      : JiaxianColors.negative,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.badgeCount > 99 ? '99+' : '${item.badgeCount}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    fontFeatures: JiaxianTheme.tabularFigures,
                    color: selected ? JiaxianColors.primary : Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SpringCrystalDropletPainter extends CustomPainter {
  _SpringCrystalDropletPainter({
    required this.centerX,
    required this.width,
    required this.top,
    required this.height,
    required this.velocityX,
    required this.clarity,
  });

  final double centerX;
  final double width;
  final double top;
  final double height;
  final double velocityX;
  final double clarity;

  @override
  void paint(Canvas canvas, Size size) {
    if (width <= 1 || height <= 1) return;

    // Velocity-coupled volume-preserving stretch (C² continuous with zero kink!)
    final speed = velocityX.abs();
    final speedNorm = (speed / 1200.0).clamp(0.0, 1.0);
    final stretchX = 1.0 + speedNorm * 0.22;
    final squashY = 1.0 - speedNorm * 0.085;

    final w = width * stretchX;
    final h = height * squashY;
    final centerY = top + height / 2;
    final dropletRect = Rect.fromCenter(
      center: Offset(centerX, centerY),
      width: w,
      height: h,
    );
    final dropletRRect = RRect.fromRectAndRadius(
      dropletRect,
      Radius.circular(h / 2),
    );

    // 1. Velocity-driven translucent liquid wake trailing behind the droplet.
    if (speedNorm > 0.04) {
      final trailLen = (speedNorm * 46.0).clamp(6.0, 48.0);
      final dir = velocityX >= 0 ? -1.0 : 1.0;
      final wakeRect = Rect.fromLTRB(
        dir < 0 ? dropletRect.left - trailLen : dropletRect.left + 6,
        dropletRect.top + 3.5,
        dir > 0 ? dropletRect.right + trailLen : dropletRect.right - 6,
        dropletRect.bottom - 3.5,
      );
      final wakeRRect = RRect.fromRectAndRadius(
        wakeRect,
        Radius.circular(wakeRect.height / 2),
      );
      final wakeAlpha = (speedNorm * 0.44).clamp(0.0, 0.44);
      final wakePaint = Paint()
        ..shader = LinearGradient(
          begin: dir < 0 ? Alignment.centerLeft : Alignment.centerRight,
          end: dir < 0 ? Alignment.centerRight : Alignment.centerLeft,
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: wakeAlpha),
          ],
        ).createShader(wakeRect);
      canvas.drawRRect(wakeRRect, wakePaint);
    }

    // 2. Soft neutral caustic shadow below convex crystal lens.
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.072)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.5);
    canvas.drawRRect(dropletRRect.shift(const Offset(0, 2.2)), shadowPaint);

    // 3. Convex 3D colorless crystal droplet fill.
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: lerpDouble(0.98, 0.93, clarity)!),
          Colors.white.withValues(alpha: lerpDouble(0.91, 0.79, clarity)!),
          const Color(0xFFF3F4F6)
              .withValues(alpha: lerpDouble(0.88, 0.73, clarity)!),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(dropletRect);
    canvas.drawRRect(dropletRRect, fillPaint);

    // 4. Crisp optical rim border (pure white top, neutral micro-refraction bottom).
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.98),
          Colors.black.withValues(alpha: 0.06),
        ],
      ).createShader(dropletRect);
    canvas.drawRRect(dropletRRect, borderPaint);

    // 5. Top meniscus specular highlight arc (signature liquid lens curvature).
    final meniscusRect = Rect.fromLTRB(
      dropletRect.left + dropletRect.width * 0.16,
      dropletRect.top + 1.6,
      dropletRect.right - dropletRect.width * 0.16,
      dropletRect.top + dropletRect.height * 0.42,
    );
    final meniscusPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.92),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(meniscusRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        meniscusRect,
        Radius.circular(math.max(meniscusRect.height, 1)),
      ),
      meniscusPaint,
    );
  }

  @override
  bool shouldRepaint(_SpringCrystalDropletPainter oldDelegate) =>
      oldDelegate.centerX != centerX ||
      oldDelegate.width != width ||
      oldDelegate.velocityX != velocityX ||
      oldDelegate.clarity != clarity;
}
