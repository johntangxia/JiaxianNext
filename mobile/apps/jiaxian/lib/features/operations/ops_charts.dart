import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/jiaxian_models.dart';
import '../../design/liquid_glass_theme.dart';

/// Compact sparkline used inside KPI cards and Growth Task drawers.
class MiniSparkline extends StatelessWidget {
  const MiniSparkline({
    super.key,
    required this.values,
    this.color = JiaxianColors.primary,
    this.height = 28,
  });

  final List<double> values;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SparklinePainter(values: values, color: color),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final span = math.max(maxV - minV, 0.001);

    final path = Path();
    final fillPath = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * (i / (values.length - 1));
      final norm = (values[i] - minV) / span;
      final y = size.height - norm * (size.height - 6) - 3;
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath
      ..lineTo(size.width, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0.0)],
      ).createShader(Offset.zero & size);
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(_SparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}

/// Interactive Apple-style dual-series trend chart (Current PV vs Previous Year PV).
/// Drag or tap anywhere on the chart to inspect exact monthly values with a live crosshair.
class InteractivePvTrendChart extends StatefulWidget {
  const InteractivePvTrendChart({
    super.key,
    required this.points,
    this.height = 190,
  });

  final List<OpsTrendPoint> points;
  final double height;

  @override
  State<InteractivePvTrendChart> createState() =>
      _InteractivePvTrendChartState();
}

class _InteractivePvTrendChartState extends State<InteractivePvTrendChart> {
  int? _activeIndex;

  void _updateIndex(double localX, double width) {
    if (widget.points.isEmpty || width <= 0) return;
    final ratio = (localX / width).clamp(0.0, 1.0);
    final idx = (ratio * (widget.points.length - 1)).round();
    if (idx != _activeIndex) {
      setState(() => _activeIndex = idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeIndex != null && _activeIndex! < widget.points.length
        ? widget.points[_activeIndex!]
        : widget.points.last;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '${active.label}  PV ${(active.pv / 10000).toStringAsFixed(1)}万',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                fontFeatures: JiaxianTheme.tabularFigures,
                color: JiaxianColors.ink,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '去年 ${(active.previousYearPv / 10000).toStringAsFixed(1)}万',
              style: const TextStyle(
                fontSize: 12,
                fontFeatures: JiaxianTheme.tabularFigures,
                color: JiaxianColors.inkMuted,
              ),
            ),
            const Spacer(),
            Text(
              'UV ${(active.uv / 10000).toStringAsFixed(1)}万',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFeatures: JiaxianTheme.tabularFigures,
                color: JiaxianColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) => GestureDetector(
            onTapDown: (d) =>
                _updateIndex(d.localPosition.dx, constraints.maxWidth),
            onHorizontalDragUpdate: (d) =>
                _updateIndex(d.localPosition.dx, constraints.maxWidth),
            child: SizedBox(
              height: widget.height,
              width: constraints.maxWidth,
              child: CustomPaint(
                painter: _PvTrendPainter(
                  points: widget.points,
                  activeIndex: _activeIndex ?? (widget.points.length - 1),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              widget.points.first.label,
              style: const TextStyle(
                fontSize: 11,
                color: JiaxianColors.inkMuted,
              ),
            ),
            Text(
              widget.points[widget.points.length ~/ 2].label,
              style: const TextStyle(
                fontSize: 11,
                color: JiaxianColors.inkMuted,
              ),
            ),
            Text(
              widget.points.last.label,
              style: const TextStyle(
                fontSize: 11,
                color: JiaxianColors.inkMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PvTrendPainter extends CustomPainter {
  _PvTrendPainter({required this.points, required this.activeIndex});

  final List<OpsTrendPoint> points;
  final int activeIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final allVals = [
      for (final p in points) ...[p.pv, p.previousYearPv],
    ];
    final minV = allVals.reduce(math.min) * 0.9;
    final maxV = allVals.reduce(math.max) * 1.06;
    final span = math.max(maxV - minV, 1.0);

    // Subtle horizontal guide lines
    final gridPaint = Paint()
      ..color = JiaxianColors.hairline
      ..strokeWidth = 0.8;
    for (var i = 0; i < 4; i++) {
      final y = size.height * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    Offset pt(int i, double val) {
      final x = size.width * (i / (points.length - 1));
      final y = size.height - ((val - minV) / span) * (size.height - 16) - 8;
      return Offset(x, y);
    }

    // Previous year dashed-feel subtle silver line
    final prevPath = Path();
    for (var i = 0; i < points.length; i++) {
      final o = pt(i, points[i].previousYearPv);
      if (i == 0) {
        prevPath.moveTo(o.dx, o.dy);
      } else {
        prevPath.lineTo(o.dx, o.dy);
      }
    }
    canvas.drawPath(
      prevPath,
      Paint()
        ..color = JiaxianColors.inkMuted.withValues(alpha: 0.45)
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke,
    );

    // Current PV smooth curve + Apple Blue translucent area fill
    final curPath = Path();
    final fillPath = Path();
    for (var i = 0; i < points.length; i++) {
      final o = pt(i, points[i].pv);
      if (i == 0) {
        curPath.moveTo(o.dx, o.dy);
        fillPath.moveTo(o.dx, size.height);
        fillPath.lineTo(o.dx, o.dy);
      } else {
        curPath.lineTo(o.dx, o.dy);
        fillPath.lineTo(o.dx, o.dy);
      }
    }
    fillPath
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            JiaxianColors.primary.withValues(alpha: 0.18),
            JiaxianColors.primary.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      curPath,
      Paint()
        ..color = JiaxianColors.primary
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Crosshair & focus dot
    final idx = activeIndex.clamp(0, points.length - 1);
    final focus = pt(idx, points[idx].pv);
    canvas.drawLine(
      Offset(focus.dx, 0),
      Offset(focus.dx, size.height),
      Paint()
        ..color = JiaxianColors.primary.withValues(alpha: 0.25)
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(
      focus,
      6.5,
      Paint()..color = JiaxianColors.primary.withValues(alpha: 0.18),
    );
    canvas.drawCircle(focus, 4.0, Paint()..color = JiaxianColors.primary);
    canvas.drawCircle(focus, 1.8, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_PvTrendPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.activeIndex != activeIndex;
}

/// Interactive Visit Flow multi-pipe canvas (Sankey-inspired smooth Bezier pipes),
/// used both in compact inline preview and fullscreen landscape InteractiveViewer!
class VisitFlowPipeCanvas extends StatelessWidget {
  const VisitFlowPipeCanvas({
    super.key,
    required this.edges,
    this.selectedEntry,
    this.height = 280,
  });

  final List<OpsVisitFlowEdge> edges;
  final String? selectedEntry;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _VisitFlowPainter(edges: edges, selectedEntry: selectedEntry),
      ),
    );
  }
}

class _VisitFlowPainter extends CustomPainter {
  _VisitFlowPainter({required this.edges, this.selectedEntry});

  final List<OpsVisitFlowEdge> edges;
  final String? selectedEntry;

  @override
  void paint(Canvas canvas, Size size) {
    final entries = <String>[];
    final targets = <String>[];
    for (final e in edges) {
      if (!entries.contains(e.entryLabel)) entries.add(e.entryLabel);
      if (!targets.contains(e.targetLabel)) targets.add(e.targetLabel);
    }
    if (entries.isEmpty || targets.isEmpty) return;

    const leftWidth = 96.0;
    const rightWidth = 76.0;
    final leftX = leftWidth + 6;
    final rightX = size.width - rightWidth - 6;

    double entryY(int i) =>
        26 +
        (size.height - 52) *
            (entries.length == 1 ? 0.5 : i / (entries.length - 1));
    double targetY(int i) =>
        20 +
        (size.height - 40) *
            (targets.length == 1 ? 0.5 : i / (targets.length - 1));

    final maxVisits = edges.map((e) => e.visits).reduce(math.max).toDouble();

    // Draw Bezier flow pipes
    for (final e in edges) {
      final ei = entries.indexOf(e.entryLabel);
      final ti = targets.indexOf(e.targetLabel);
      final p0 = Offset(leftX, entryY(ei));
      final p3 = Offset(rightX, targetY(ti));
      final midX = (leftX + rightX) / 2;

      final highlighted =
          selectedEntry == null || selectedEntry == e.entryLabel;
      final stroke = 2.0 + (e.visits / maxVisits) * 11.0;

      final path = Path()
        ..moveTo(p0.dx, p0.dy)
        ..cubicTo(midX, p0.dy, midX, p3.dy, p3.dx, p3.dy);

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = JiaxianColors.primary.withValues(
          alpha: highlighted ? (0.14 + 0.34 * (e.visits / maxVisits)) : 0.06,
        );
      canvas.drawPath(path, paint);
    }

    // Draw Entry nodes (left)
    for (var i = 0; i < entries.length; i++) {
      final y = entryY(i);
      final active = selectedEntry == null || selectedEntry == entries[i];
      final rect = Rect.fromLTWH(2, y - 13, leftWidth - 4, 26);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(13)),
        Paint()
          ..color = active
              ? JiaxianColors.primary
              : JiaxianColors.surfaceGrouped,
      );
      _drawText(
        canvas,
        entries[i],
        rect.center,
        color: active ? Colors.white : JiaxianColors.inkSecondary,
        fontSize: 11,
        bold: true,
      );
    }

    // Draw Target Channel nodes (right)
    for (var i = 0; i < targets.length; i++) {
      final y = targetY(i);
      final rect = Rect.fromLTWH(
        size.width - rightWidth + 2,
        y - 11,
        rightWidth - 4,
        22,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(11)),
        Paint()..color = JiaxianColors.surfaceGrouped,
      );
      _drawText(
        canvas,
        targets[i],
        rect.center,
        color: JiaxianColors.ink,
        fontSize: 10.5,
        bold: true,
      );
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center, {
    required Color color,
    required double fontSize,
    bool bold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_VisitFlowPainter oldDelegate) =>
      oldDelegate.edges != edges || oldDelegate.selectedEntry != selectedEntry;
}
