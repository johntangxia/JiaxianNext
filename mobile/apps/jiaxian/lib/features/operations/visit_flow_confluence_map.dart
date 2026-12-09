import 'dart:io' show Platform;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../design/liquid_glass_theme.dart';

/// Input path model matching PC `VisitFlowDelta.vue` & `deltaModel.ts`.
class ConfluencePathInput {
  const ConfluencePathInput({
    required this.key,
    required this.path,
    required this.count,
    required this.rank,
  });

  final String key;
  final List<String> path;
  final int count;
  final int rank;

  String get code => 'P${rank.toString().padLeft(2, '0')}';
}

/// 1:1 Vibrant palette from PC `web/frontend/src/visitFlow/pipeColor.ts`.
Color confluencePipeColor(String sourceId) {
  return switch (sourceId) {
    'welink' => const Color(0xFF007AFF), // System Blue
    'w3' => const Color(0xFF5856D6), // System Indigo
    'app' => const Color(0xFF30B0C7), // Vibrant Teal
    'w3search' => const Color(0xFFFF375F), // Coral Red
    'otherSite' => const Color(0xFFFF9500), // Solar Orange
    'direct' => const Color(0xFF28B454), // Vibrant Green
    'voice' => const Color(0xFFAF52DE), // Vibrant Purple
    'public' => const Color(0xFF00C7BE), // Mint
    _ => const Color(0xFF64748B), // Slate
  };
}

const Map<String, String> confluenceNodeLabels = {
  'welink': 'WeLink 群',
  'w3': 'W3 网站',
  'app': '稼先应用号',
  'w3search': 'W3 搜索',
  'otherSite': '其他网站',
  'direct': '主动打开',
  'voice': '心声社区',
  'public': '稼先公众号',
  'pending': '待确认',
  'content': '内容详情',
  'channel': '综合频道',
  'domain': '领域频道',
  'personal': '个人中心',
  'expert': '专家主页',
  'otherChannel': '其他频道',
  'detailRecommend': '详情页推荐',
  'oldHome': '旧首页',
  'browse': '继续浏览',
  'interact': '互动操作',
  'recommended': '推荐',
  'follow': '关注',
  'search': '一站式搜索',
  'publish': '发布',
  'followAccount': '关注账号',
  'unfollowAccount': '取消关注',
  'reserve': '预约直播',
  'cancelReservation': '取消预约',
  'like': '点赞',
  'comment': '评论',
  'favorite': '收藏',
  'share': '转发',
  'other': '其他',
  'end': '结束访问',
};

String confluenceLabel(String id) => confluenceNodeLabels[id] ?? id;

class _LayoutNode {
  const _LayoutNode({
    required this.key,
    required this.id,
    required this.step,
    required this.count,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final String key;
  final String id;
  final int step;
  final int count;
  final double x;
  final double y;
  final double width;
  final double height;
}

class _LayoutLink {
  const _LayoutLink({
    required this.pathKey,
    required this.fromX,
    required this.fromY,
    required this.toX,
    required this.toY,
    required this.width,
  });

  final String pathKey;
  final double fromX;
  final double fromY;
  final double toX;
  final double toY;
  final double width;
}

class _LayoutPipe {
  const _LayoutPipe({
    required this.input,
    required this.color,
    required this.width,
    required this.start,
    required this.end,
    required this.links,
    required this.centerPath,
  });

  final ConfluencePathInput input;
  final Color color;
  final double width;
  final Offset start;
  final Offset end;
  final List<_LayoutLink> links;
  final Path centerPath;
}

class _ConfluenceLayout {
  const _ConfluenceLayout({
    required this.width,
    required this.height,
    required this.stages,
    required this.nodes,
    required this.pipes,
  });

  final double width;
  final double height;
  final List<({int step, double x})> stages;
  final List<_LayoutNode> nodes;
  final List<_LayoutPipe> pipes;
}

/// 1:1 port of PC `layoutFlowGraph` in `deltaLayout.ts`.
_ConfluenceLayout _computeLayout(
  List<ConfluencePathInput> paths, {
  required double minWidth,
  required double minHeight,
}) {
  if (paths.isEmpty) {
    return _ConfluenceLayout(
      width: minWidth,
      height: minHeight,
      stages: const [],
      nodes: const [],
      pipes: const [],
    );
  }

  // 1. Build nodes & links across all steps
  final nodeMap = <String, ({String key, String id, int step, int count})>{};
  final rawLinks = <({String pathKey, String from, String to, int count})>[];
  var maxStep = 0;

  for (final row in paths) {
    String? prev;
    for (var step = 0; step < row.path.length; step++) {
      final id = row.path[step];
      if (step > maxStep) maxStep = step;
      final key = '$step:$id';
      final existing = nodeMap[key];
      nodeMap[key] = (
        key: key,
        id: id,
        step: step,
        count: (existing?.count ?? 0) + row.count,
      );
      if (prev != null) {
        rawLinks.add((pathKey: row.key, from: prev, to: key, count: row.count));
      }
      prev = key;
      if (id == 'end') break;
    }
  }

  final stageCount = maxStep + 1;
  const gutter = 104.0;
  final width = math.max(minWidth, gutter * 2 + (stageCount - 1) * 144.0);
  final stages = List.generate(
    stageCount,
    (index) => (
      step: index,
      x: stageCount == 1
          ? width / 2
          : gutter + index * (width - 2 * gutter) / (stageCount - 1),
    ),
  );

  const top = 50.0;
  const bottom = 28.0;
  const laneGap = 2.2;
  const nodeGap = 22.0;
  final total = paths.fold<int>(0, (sum, p) => sum + p.count).clamp(1, 1 << 30);
  final scale = 210.0 / total;

  var previousOrder = <String, int>{for (final p in paths) p.key: p.rank};
  final layers = <({
    List<({({String key, String id, int step, int count}) node, List<ConfluencePathInput> paths, double order, double height})> groups,
    double span,
  })>[];

  for (final stage in stages) {
    final stageNodes = nodeMap.values.where((n) => n.step == stage.step).toList();
    final groups = stageNodes.map((node) {
      final nodePaths = paths
          .where((p) => stage.step < p.path.length && p.path[stage.step] == node.id)
          .toList()
        ..sort((a, b) => (previousOrder[a.key] ?? 0).compareTo(previousOrder[b.key] ?? 0));
      final orderSum = nodePaths.fold<double>(
        0,
        (s, p) => s + (previousOrder[p.key] ?? 0) * p.count,
      );
      final order = node.count > 0 ? orderSum / node.count : 0.0;
      final h = node.count * scale + (nodePaths.length + 1) * laneGap;
      return (node: node, paths: nodePaths, order: order, height: h);
    }).toList();

    groups.sort((a, b) {
      if (stage.step == 0) {
        return b.node.count.compareTo(a.node.count);
      }
      final aEnd = a.node.id == 'end' ? 1 : 0;
      final bEnd = b.node.id == 'end' ? 1 : 0;
      if (aEnd != bEnd) return aEnd.compareTo(bEnd);
      return a.order.compareTo(b.order);
    });

    final nextOrder = <String, int>{};
    var idx = 0;
    for (final g in groups) {
      for (final p in g.paths) {
        nextOrder[p.key] = idx++;
      }
    }
    previousOrder = nextOrder;
    final span = groups.fold<double>(0, (s, g) => s + g.height) +
        math.max(0, groups.length - 1) * nodeGap;
    layers.add((groups: groups, span: span));
  }

  final maxLayerSpan = layers.fold<double>(0, (m, l) => math.max(m, l.span));
  final height = math.max(minHeight, (top + bottom + maxLayerSpan).ceilToDouble());

  final layoutNodes = <String, _LayoutNode>{};
  final centers = <String, Map<String, double>>{};

  for (var i = 0; i < stages.length; i++) {
    final stage = stages[i];
    final layer = layers[i];
    final isEdge = i == 0 || i == stages.length - 1;
    final nodeWidth = isEdge ? 16.0 : 32.0;
    var y = top + (height - top - bottom - layer.span) * 0.43;

    for (final group in layer.groups) {
      layoutNodes[group.node.key] = _LayoutNode(
        key: group.node.key,
        id: group.node.id,
        step: group.node.step,
        count: group.node.count,
        x: stage.x - nodeWidth / 2,
        y: y,
        width: nodeWidth,
        height: group.height,
      );
      var cursor = y + laneGap;
      final slots = <String, double>{};
      for (final p in group.paths) {
        final thickness = p.count * scale;
        slots[p.key] = cursor + thickness / 2;
        cursor += thickness + laneGap;
      }
      centers[group.node.key] = slots;
      y += group.height + nodeGap;
    }
  }

  final linksByPath = <String, List<_LayoutLink>>{};
  for (final link in rawLinks) {
    final fromNode = layoutNodes[link.from];
    final toNode = layoutNodes[link.to];
    if (fromNode == null || toNode == null) continue;
    final fromY = centers[link.from]?[link.pathKey];
    final toY = centers[link.to]?[link.pathKey];
    if (fromY == null || toY == null) continue;
    final seg = _LayoutLink(
      pathKey: link.pathKey,
      fromX: fromNode.x + fromNode.width,
      fromY: fromY,
      toX: toNode.x,
      toY: toY,
      width: link.count * scale,
    );
    linksByPath.putIfAbsent(link.pathKey, () => []).add(seg);
  }

  final pipes = <_LayoutPipe>[];
  for (final p in paths) {
    final firstKey = '0:${p.path.first}';
    final startNode = layoutNodes[firstKey];
    if (startNode == null) continue;
    final startY = centers[firstKey]?[p.key] ?? (startNode.y + startNode.height / 2);
    final start = Offset(startNode.x, startY);
    final segments = linksByPath[p.key] ?? const [];

    final centerPath = Path()..moveTo(start.dx, start.dy);
    var end = Offset(startNode.x + startNode.width, start.dy);
    centerPath.lineTo(end.dx, end.dy);

    for (final seg in segments) {
      final midX = (seg.fromX + seg.toX) / 2;
      centerPath.cubicTo(midX, seg.fromY, midX, seg.toY, seg.toX, seg.toY);
      final toNode = layoutNodes.values.firstWhere(
        (n) => (n.x - seg.toX).abs() < 0.1 && seg.toY >= n.y - 1 && seg.toY <= n.y + n.height + 1,
        orElse: () => startNode,
      );
      end = Offset(toNode.x + toNode.width, seg.toY);
      centerPath.lineTo(end.dx, end.dy);
    }

    pipes.add(
      _LayoutPipe(
        input: p,
        color: confluencePipeColor(p.path.first),
        width: p.count * scale,
        start: start,
        end: end,
        links: segments,
        centerPath: centerPath,
      ),
    );
  }

  return _ConfluenceLayout(
    width: width,
    height: height,
    stages: stages,
    nodes: layoutNodes.values.toList(),
    pipes: pipes,
  );
}

/// Interactive multi-stage Confluence Delta Map matching PC `VisitFlowDelta.vue`.
class VisitFlowConfluenceMap extends StatefulWidget {
  const VisitFlowConfluenceMap({
    super.key,
    required this.paths,
    this.selectedKey,
    this.selectedEntryLabel,
    this.onSelectPath,
    this.minHeight = 340,
    this.playing = true,
  });

  final List<ConfluencePathInput> paths;
  final String? selectedKey;
  final String? selectedEntryLabel;
  final ValueChanged<String>? onSelectPath;
  final double minHeight;
  final bool playing;

  @override
  State<VisitFlowConfluenceMap> createState() => _VisitFlowConfluenceMapState();
}

class _VisitFlowConfluenceMapState extends State<VisitFlowConfluenceMap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flowCtrl;

  bool get _shouldAnimate =>
      widget.playing && !Platform.environment.containsKey('FLUTTER_TEST');

  @override
  void initState() {
    super.initState();
    _flowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );
    if (_shouldAnimate) {
      _flowCtrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant VisitFlowConfluenceMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing != oldWidget.playing) {
      if (_shouldAnimate) {
        _flowCtrl.repeat();
      } else {
        _flowCtrl.stop();
      }
    }
  }

  @override
  void dispose() {
    _flowCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportW = constraints.maxWidth.isFinite ? constraints.maxWidth : 640.0;
        final layout = _computeLayout(
          widget.paths,
          minWidth: viewportW,
          minHeight: widget.minHeight,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                color: Colors.white.withValues(alpha: 0.95),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (details) => _handleTap(details.localPosition, layout),
                    child: AnimatedBuilder(
                      animation: _flowCtrl,
                      builder: (context, _) {
                        return CustomPaint(
                          size: Size(layout.width, layout.height),
                          painter: _ConfluencePainter(
                            layout: layout,
                            selectedKey: widget.selectedKey,
                            selectedEntryLabel: widget.selectedEntryLabel,
                            flowPhase: widget.playing ? _flowCtrl.value : 0.0,
                            playing: widget.playing,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Legend matching PC delta-legend
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F5FC).withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Wrap(
                spacing: 14,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const _LegendItem(
                    color: Color(0xFF007AFF),
                    label: '粗细表示访问次数',
                  ),
                  const _LegendItem(
                    color: Color(0xFFFF375F),
                    label: '交叉处留白',
                    striped: true,
                  ),
                  const _LegendItem(
                    color: Color(0xFF30B0C7),
                    label: '共享节点内分道',
                  ),
                  if (layout.width > viewportW + 4)
                    const Text(
                      '左右滑动查看全部步骤 →',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: JiaxianColors.inkMuted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _handleTap(Offset pos, _ConfluenceLayout layout) {
    if (widget.onSelectPath == null || layout.pipes.isEmpty) return;
    _LayoutPipe? best;
    var bestDist = 20.0;
    for (final pipe in layout.pipes) {
      for (final seg in pipe.links) {
        final d = _distToBezier(pos, seg);
        if (d < bestDist) {
          bestDist = d;
          best = pipe;
        }
      }
    }
    if (best != null) {
      widget.onSelectPath!(best.input.key);
    }
  }

  double _distToBezier(Offset p, _LayoutLink seg) {
    final midX = (seg.fromX + seg.toX) / 2;
    var minD = 9999.0;
    for (var t = 0.0; t <= 1.0; t += 0.1) {
      final omt = 1 - t;
      final x = omt * omt * omt * seg.fromX +
          3 * omt * omt * t * midX +
          3 * omt * t * t * midX +
          t * t * t * seg.toX;
      final y = omt * omt * omt * seg.fromY +
          3 * omt * omt * t * seg.fromY +
          3 * omt * t * t * seg.toY +
          t * t * t * seg.toY;
      final d = (Offset(x, y) - p).distance - seg.width / 2;
      if (d < minD) minD = d;
    }
    return math.max(0.0, minD);
  }
}

class _ConfluencePainter extends CustomPainter {
  _ConfluencePainter({
    required this.layout,
    required this.selectedKey,
    required this.selectedEntryLabel,
    required this.flowPhase,
    required this.playing,
  });

  final _ConfluenceLayout layout;
  final String? selectedKey;
  final String? selectedEntryLabel;
  final double flowPhase;
  final bool playing;

  @override
  void paint(Canvas canvas, Size size) {
    if (layout.nodes.isEmpty) return;

    // 1. Stage guide lines & headers
    final guidePaint = Paint()
      ..color = const Color(0xFF0F172A).withValues(alpha: 0.09)
      ..strokeWidth = 1.0;
    for (final stage in layout.stages) {
      _drawDashedVerticalLine(canvas, stage.x, 36, layout.height - 14, guidePaint);
      final title = stage.step == 0 ? '外部入口' : '第 ${stage.step} 步';
      _drawCenteredText(
        canvas,
        title,
        Offset(stage.x, 18),
        const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Color(0xFF526075),
        ),
      );
    }

    // 2. Shared node boxes
    final nodeFill = Paint()..color = const Color(0xFFF2F7FF);
    final nodeStroke = Paint()
      ..color = const Color(0xFF007AFF).withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (final node in layout.nodes) {
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(node.x, node.y, node.width, node.height),
        const Radius.circular(4),
      );
      canvas.drawRRect(rrect, nodeFill);
      canvas.drawRRect(rrect, nodeStroke);
    }

    // Sort pipes: selected & primary on top
    final sortedPipes = List.of(layout.pipes)
      ..sort((a, b) {
        final aSel = a.input.key == selectedKey ? 1 : 0;
        final bSel = b.input.key == selectedKey ? 1 : 0;
        if (aSel != bSel) return aSel.compareTo(bSel);
        final aPri = a.input.rank == 1 ? 1 : 0;
        final bPri = b.input.rank == 1 ? 1 : 0;
        if (aPri != bPri) return aPri.compareTo(bPri);
        return a.width.compareTo(b.width);
      });

    final hasSelection = selectedKey != null || selectedEntryLabel != null;

    // 3. Draw pipes with white cut-outs at crossings + vibrant ribbons + flowing dashed water
    for (final pipe in sortedPipes) {
      final isSelected = pipe.input.key == selectedKey ||
          (selectedEntryLabel != null &&
              confluenceLabel(pipe.input.path.first) == selectedEntryLabel);
      final opacity = !hasSelection
          ? (pipe.input.rank == 1 ? 0.94 : 0.78)
          : (isSelected ? 0.98 : 0.22);

      // White cut-out under each curve segment for clean overpass crossings
      final cutPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.butt
        ..strokeWidth = pipe.width + (isSelected ? 3.4 : 1.4);
      for (final seg in pipe.links) {
        final midX = (seg.fromX + seg.toX) / 2;
        final segPath = Path()
          ..moveTo(seg.fromX, seg.fromY)
          ..cubicTo(midX, seg.fromY, midX, seg.toY, seg.toX, seg.toY);
        canvas.drawPath(segPath, cutPaint);
      }

      // Colored ribbon
      final ribbonPaint = Paint()
        ..color = pipe.color.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.butt
        ..strokeWidth = pipe.width;
      canvas.drawPath(pipe.centerPath, ribbonPaint);

      // Animated dashed water texture along center
      if (pipe.width >= 1.6 && (!hasSelection || isSelected)) {
        final waterPaint = Paint()
          ..color = Colors.white.withValues(alpha: isSelected ? 0.95 : 0.72)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = math.min(isSelected ? 2.4 : 1.9, pipe.width * 0.52);
        _drawDashedPath(
          canvas,
          pipe.centerPath,
          waterPaint,
          dash: 5.0,
          gap: 13.0,
          offset: flowPhase * 36.0,
        );
      }
    }

    // 4. Node labels with crisp white halo stroke (never obscured by pipes)
    final lastStep = layout.stages.isNotEmpty ? layout.stages.last.step : 0;
    for (final node in layout.nodes) {
      final isFirst = node.step == 0;
      final isLast = node.step == lastStep;
      final label = confluenceLabel(node.id);
      final countText = '${node.count} 次';

      if (isFirst) {
        final x = node.x - 8;
        final y = node.y + node.height / 2;
        _drawHalodText(
          canvas,
          label,
          Offset(x, y - 7),
          TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: confluencePipeColor(node.id),
          ),
          alignRight: true,
        );
        _drawHalodText(
          canvas,
          countText,
          Offset(x, y + 7),
          const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
            color: Color(0xFF526075),
          ),
          alignRight: true,
        );
      } else if (isLast) {
        final x = node.x + node.width + 8;
        final y = node.y + node.height / 2;
        _drawHalodText(
          canvas,
          label,
          Offset(x, y - 7),
          const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        );
        _drawHalodText(
          canvas,
          countText,
          Offset(x, y + 7),
          const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
            color: Color(0xFF526075),
          ),
        );
      } else {
        _drawHalodText(
          canvas,
          label,
          Offset(node.x + node.width / 2, node.y - 10),
          const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
          center: true,
        );
      }
    }
  }

  void _drawDashedVerticalLine(
    Canvas canvas,
    double x,
    double y1,
    double y2,
    Paint paint,
  ) {
    var y = y1;
    while (y < y2) {
      canvas.drawLine(Offset(x, y), Offset(x, math.min(y + 3, y2)), paint);
      y += 8;
    }
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dash,
    required double gap,
    required double offset,
  }) {
    final period = dash + gap;
    final phase = offset % period;
    for (final metric in path.computeMetrics()) {
      var dist = phase - period;
      while (dist < metric.length) {
        final start = math.max(0.0, dist);
        final end = math.min(metric.length, dist + dash);
        if (end > start) {
          canvas.drawPath(metric.extractPath(start, end), paint);
        }
        dist += period;
      }
    }
  }

  void _drawCenteredText(Canvas canvas, String text, Offset center, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  void _drawHalodText(
    Canvas canvas,
    String text,
    Offset anchor,
    TextStyle style, {
    bool alignRight = false,
    bool center = false,
  }) {
    final haloPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;
    final haloTp = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(color: null, foreground: haloPaint),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    final fillTp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: ui.TextDirection.ltr,
    )..layout();

    final dx = center
        ? anchor.dx - fillTp.width / 2
        : (alignRight ? anchor.dx - fillTp.width : anchor.dx);
    final dy = anchor.dy - fillTp.height / 2;
    haloTp.paint(canvas, Offset(dx, dy));
    fillTp.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(covariant _ConfluencePainter old) =>
      old.layout != layout ||
      old.selectedKey != selectedKey ||
      old.selectedEntryLabel != selectedEntryLabel ||
      old.flowPhase != flowPhase ||
      old.playing != playing;
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    this.striped = false,
  });

  final Color color;
  final String label;
  final bool striped;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: striped ? 8 : 5,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              colors: striped
                  ? [color, Colors.white, color]
                  : [color, const Color(0xFF30B0C7)],
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: JiaxianColors.inkMuted,
          ),
        ),
      ],
    );
  }
}
