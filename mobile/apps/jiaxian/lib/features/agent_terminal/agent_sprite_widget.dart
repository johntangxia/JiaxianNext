import 'package:flutter/material.dart';

bool get _isSpriteWidgetTest {
  try {
    return WidgetsBinding.instance.runtimeType.toString().contains('Test');
  } catch (_) {
    return false;
  }
}

/// 4 姿势横向动作精灵图（1024×256 -> 4 帧 256×256）原生帧动画组件。
/// 仅在 [animated] 为 true 时循环表演 4 个不同姿势，否则定格在第 0 帧标准站姿。
class AgentSpriteAvatar extends StatefulWidget {
  const AgentSpriteAvatar({
    super.key,
    required this.assetPath,
    this.size = 124,
    this.animated = false,
    this.cycleMs = 2000,
  });

  final String assetPath;
  final double size;
  final bool animated;
  final int cycleMs;

  @override
  State<AgentSpriteAvatar> createState() => _AgentSpriteAvatarState();
}

class _AgentSpriteAvatarState extends State<AgentSpriteAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.cycleMs),
    );
    if (widget.animated && !_isSpriteWidgetTest) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant AgentSpriteAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shouldAnim = widget.animated && !_isSpriteWidgetTest;
    if (oldWidget.cycleMs != widget.cycleMs) {
      _controller.duration = Duration(milliseconds: widget.cycleMs);
      if (shouldAnim) _controller.repeat();
    }
    if (shouldAnim && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!shouldAnim && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final frame = widget.animated ? (_controller.value * 4).floor().clamp(0, 3) : 0;
            return OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: widget.size * 4,
              maxWidth: widget.size * 4,
              minHeight: widget.size,
              maxHeight: widget.size,
              child: Transform.translate(
                offset: Offset(-frame * widget.size, 0),
                child: child,
              ),
            );
          },
          child: Image.asset(
            widget.assetPath,
            width: widget.size * 4,
            height: widget.size,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }
}
