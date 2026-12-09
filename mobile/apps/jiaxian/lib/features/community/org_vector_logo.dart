import 'dart:math' as math;
import 'package:flutter/material.dart';

class OrgLogoSpec {
  const OrgLogoSpec({
    required this.c1,
    required this.c2,
    required this.c3,
    required this.silhouette,
    required this.symbol,
    required this.accent,
    required this.rotationDeg,
  });

  final Color c1;
  final Color c2;
  final Color c3;
  final int silhouette;
  final int symbol;
  final int accent;
  final double rotationDeg;
}

const List<List<Color>> _orgPalettes = [
  [Color(0xFF007AFF), Color(0xFF00C6FF), Color(0xFFE0F2FE)], // Electric Blue
  [Color(0xFF4F46E5), Color(0xFF818CF8), Color(0xFFEEF2FF)], // Deep Indigo
  [Color(0xFF0EA5E9), Color(0xFF2DD4BF), Color(0xFFCCFBF1)], // Cyan Teal
  [Color(0xFF059669), Color(0xFF34D399), Color(0xFFD1FAE5)], // Emerald Mint
  [Color(0xFF7C3AED), Color(0xFFC084FC), Color(0xFFF3E8FF)], // Royal Violet
  [Color(0xFFEC4899), Color(0xFFF43F5E), Color(0xFFFFE4E6)], // Rose Coral
  [Color(0xFFEA580C), Color(0xFFFB923C), Color(0xFFFFEDD5)], // Solar Orange
  [Color(0xFFD97706), Color(0xFFFBBF24), Color(0xFFFEF3C7)], // Amber Gold
  [Color(0xFF2563EB), Color(0xFF7C3AED), Color(0xFFEDE9FE)], // Cobalt Purple
  [Color(0xFF0D9488), Color(0xFF3B82F6), Color(0xFFDBEAFE)], // Ocean Teal
  [Color(0xFFE11D48), Color(0xFFFB7185), Color(0xFFFFE4E6)], // Crimson
  [Color(0xFF0284C7), Color(0xFF38BDF8), Color(0xFFE0F2FE)], // Sky Azure
  [Color(0xFF6366F1), Color(0xFF06B6D4), Color(0xFFCFFAFE)], // Cyber Iris
  [Color(0xFF10B981), Color(0xFF0EA5E9), Color(0xFFE0F2FE)], // Aurora Green
  [Color(0xFF9333EA), Color(0xFFEC4899), Color(0xFFFCE7F3)], // Neon Plum
  [Color(0xFF334155), Color(0xFF0EA5E9), Color(0xFFE2E8F0)], // Titanium Blue
];

int _fnv1a(String str, [int seed = 2166136261]) {
  var h = seed & 0xFFFFFFFF;
  for (var i = 0; i < str.length; i++) {
    h ^= str.codeUnitAt(i);
    h = (h * 16777619) & 0xFFFFFFFF;
  }
  return h;
}

int _pickDomainSymbol(String name, int hash) {
  int pick(List<int> opts) => opts[hash % opts.length];
  if (RegExp(r'(大模型|诺亚|AI|智能体|算法|推演|感知|具身)').hasMatch(name)) {
    return pick([0, 10, 13]);
  }
  if (RegExp(r'(芯片|海思|EDA|半导体|封装|芯粒|硅|算力|超节点|昇腾)').hasMatch(name)) {
    return pick([1, 13, 9]);
  }
  if (RegExp(r'(云|Cloud|GaussDB|存储|数据|内核|容器|Serverless)').hasMatch(name)) {
    return pick([2, 13, 0]);
  }
  if (RegExp(r'(光|光学|激光|影像|XMAGE|视觉|信号)').hasMatch(name)) {
    return pick([3, 10, 9]);
  }
  if (RegExp(r'(无线|5G|6G|通信|网络|IP|ADN|骨干|接入|网管|微波)').hasMatch(name)) {
    return pick([4, 11, 7]);
  }
  if (RegExp(r'(鸿蒙|Harmony|仓颉|终端|座舱|交互|多端|折叠|声学)').hasMatch(name)) {
    return pick([5, 12, 13, 4]);
  }
  if (RegExp(r'(能源|绿电|储能|充电|微网|电力|热)').hasMatch(name)) {
    return pick([6, 10, 11]);
  }
  if (RegExp(r'(智驾|车|泊车|物流|低空)').hasMatch(name)) {
    return pick([7, 4, 9]);
  }
  if (RegExp(r'(安全|可信|合规|防|隐私|专利|知产|法务)').hasMatch(name)) {
    return pick([8, 9, 12]);
  }
  if (RegExp(r'(质量|评测|压测|制造|工艺|测试|可靠性|仿真|验证)').hasMatch(name)) {
    return pick([9, 11, 1]);
  }
  if (RegExp(r'(数学|科学|2012|基础|量子|物理|材料|前沿|研究)').hasMatch(name)) {
    return pick([10, 0, 3]);
  }
  if (RegExp(r'(运维|SRE|排障|交付|重保|保障|敏捷|先锋)').hasMatch(name)) {
    return pick([11, 7, 2]);
  }
  if (RegExp(r'(标准|生态|联盟|学院|讲堂|架构堂|技术堂|SIG)').hasMatch(name)) {
    return pick([12, 0, 5]);
  }
  return hash % 14;
}

OrgLogoSpec resolveOrgLogoSpec(String rawName) {
  final clean = (rawName.trim().isEmpty ? '稼先机构' : rawName)
      .replaceAll('（我）', '')
      .replaceAll('(我)', '')
      .trim();
  final h1 = _fnv1a(clean, 2166136261);
  final h2 = _fnv1a(clean, 374761393);
  final palette = _orgPalettes[h1 % _orgPalettes.length];
  final silhouette = (((h1 >> 4) & 0xFFFFFFFF) + (h2 & 0xf)) % 10;
  final symbol = _pickDomainSymbol(clean, (h2 >> 8) & 0xFFFFFFFF);
  final accent = ((h2 >> 16) & 0xFFFFFFFF) % 6;
  final rotationDeg = ((((h1 >> 12) & 0xFFFFFFFF) % 7) - 3) * 4.0;

  return OrgLogoSpec(
    c1: palette[0],
    c2: palette[1],
    c3: palette[2],
    silhouette: silhouette,
    symbol: symbol,
    accent: accent,
    rotationDeg: rotationDeg,
  );
}

/// Frameless, full-bleed deterministic vector emblem for org/column accounts.
class OrgVectorLogo extends StatelessWidget {
  const OrgVectorLogo({super.key, required this.name, required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final spec = resolveOrgLogoSpec(name);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _OrgVectorLogoPainter(spec),
      ),
    );
  }
}

class _OrgVectorLogoPainter extends CustomPainter {
  const _OrgVectorLogoPainter(this.spec);

  final OrgLogoSpec spec;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 40.0;
    canvas.save();
    canvas.scale(scale, scale);

    final rect = const Rect.fromLTWH(2, 2, 36, 36);
    final gradPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [spec.c1, spec.c2],
      ).createShader(rect);

    // 1. Frameless silhouette (rotated around 20,20)
    canvas.save();
    canvas.translate(20, 20);
    canvas.rotate(spec.rotationDeg * math.pi / 180.0);
    canvas.translate(-20, -20);

    switch (spec.silhouette) {
      case 0: // Faceted Hexagon
        final p = Path()
          ..moveTo(20, 1.5)
          ..lineTo(35.8, 10.7)
          ..lineTo(35.8, 29.3)
          ..lineTo(20, 38.5)
          ..lineTo(4.2, 29.3)
          ..lineTo(4.2, 10.7)
          ..close();
        canvas.drawPath(p, gradPaint);
        break;
      case 1: // Smooth Squircle-Star / Tri-Lobe
        final p = Path()
          ..moveTo(20, 1.5)
          ..cubicTo(27.5, 1.5, 31, 5, 35, 11.5)
          ..cubicTo(39, 18, 39, 22, 35, 28.5)
          ..cubicTo(31, 35, 27.5, 38.5, 20, 38.5)
          ..cubicTo(12.5, 38.5, 9, 35, 5, 28.5)
          ..cubicTo(1, 22, 1, 18, 5, 11.5)
          ..cubicTo(9, 5, 12.5, 1.5, 20, 1.5)
          ..close();
        canvas.drawPath(p, gradPaint);
        break;
      case 2: // Rotated Diamond Prism
        final p = Path()
          ..moveTo(20, 1.2)
          ..lineTo(38.8, 20)
          ..lineTo(20, 38.8)
          ..lineTo(1.2, 20)
          ..close();
        canvas.drawPath(p, gradPaint);
        break;
      case 3: // Octagon Crest
        final p = Path()
          ..moveTo(12.5, 2)
          ..lineTo(27.5, 2)
          ..lineTo(38, 12.5)
          ..lineTo(38, 27.5)
          ..lineTo(27.5, 38)
          ..lineTo(12.5, 38)
          ..lineTo(2, 27.5)
          ..lineTo(2, 12.5)
          ..close();
        canvas.drawPath(p, gradPaint);
        break;
      case 4: // Heraldic Shield
        final p = Path()
          ..moveTo(20, 1.5)
          ..lineTo(36, 7.2)
          ..lineTo(36, 19.5)
          ..cubicTo(36, 29.2, 28.8, 35.8, 20, 38.6)
          ..cubicTo(11.2, 35.8, 4, 29.2, 4, 19.5)
          ..lineTo(4, 7.2)
          ..close();
        canvas.drawPath(p, gradPaint);
        break;
      case 5: // Interlocking Orbital Rings
        canvas.drawCircle(const Offset(20, 20), 17.5, gradPaint);
        canvas.save();
        canvas.translate(20, 20);
        canvas.rotate(-32 * math.pi / 180.0);
        final orbitPaint = Paint()
          ..color = spec.c3.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2;
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 37, height: 18),
          orbitPaint,
        );
        canvas.restore();
        break;
      case 6: // 4-Point Rounded Star
        final p = Path()
          ..moveTo(20, 1)
          ..quadraticBezierTo(23.5, 11, 39, 20)
          ..quadraticBezierTo(23.5, 29, 20, 39)
          ..quadraticBezierTo(16.5, 29, 1, 20)
          ..quadraticBezierTo(16.5, 11, 20, 1)
          ..close();
        canvas.drawPath(p, gradPaint);
        break;
      case 7: // Twin Overlapping Discs
        canvas.drawCircle(const Offset(14.5, 20), 13, Paint()..color = spec.c1);
        canvas.drawCircle(
          const Offset(25.5, 20),
          13,
          Paint()..color = spec.c2.withValues(alpha: 0.88),
        );
        break;
      case 8: // Rounded Hexagon Badge
        final p = Path()
          ..moveTo(17.2, 2.4)
          ..quadraticBezierTo(20, 1.4, 22.8, 2.4)
          ..lineTo(34.4, 9.1)
          ..quadraticBezierTo(37.2, 10.1, 37.2, 13.9)
          ..lineTo(37.2, 26.1)
          ..quadraticBezierTo(37.2, 29.9, 34.4, 30.9)
          ..lineTo(22.8, 37.6)
          ..quadraticBezierTo(20, 38.6, 17.2, 37.6)
          ..lineTo(5.6, 30.9)
          ..quadraticBezierTo(2.8, 29.9, 2.8, 26.1)
          ..lineTo(2.8, 13.9)
          ..quadraticBezierTo(2.8, 10.1, 5.6, 9.1)
          ..close();
        canvas.drawPath(p, gradPaint);
        break;
      default: // Asymmetric Droplet / Blade
        final p = Path()
          ..moveTo(20, 1.5)
          ..arcToPoint(const Offset(38.5, 20), radius: const Radius.circular(18.5))
          ..lineTo(38.5, 32.5)
          ..arcToPoint(const Offset(32.5, 38.5), radius: const Radius.circular(6))
          ..lineTo(20, 38.5)
          ..arcToPoint(const Offset(1.5, 20), radius: const Radius.circular(18.5))
          ..arcToPoint(const Offset(20, 1.5), radius: const Radius.circular(18.5))
          ..close();
        canvas.drawPath(p, gradPaint);
        break;
    }

    // Subtle top-left sheen
    final sheen = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x56FFFFFF), Color(0x05FFFFFF)],
      ).createShader(Rect.fromCircle(center: const Offset(15, 13), radius: 12));
    canvas.drawCircle(const Offset(15, 13), 12, sheen);
    canvas.restore();

    // 2. Domain-specific white tech symbol
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fillWhite = Paint()..color = Colors.white;
    final fillGlass = Paint()..color = Colors.white.withValues(alpha: 0.24);

    switch (spec.symbol) {
      case 0: // Neural constellation
        final linkStroke = Paint()
          ..color = Colors.white.withValues(alpha: 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.1
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        final lines = Path()
          ..moveTo(13, 15)
          ..lineTo(20, 11)
          ..lineTo(27, 15)
          ..moveTo(13, 15)
          ..lineTo(20, 28)
          ..lineTo(27, 15)
          ..moveTo(13, 15)
          ..lineTo(27, 15);
        canvas.drawPath(lines, linkStroke);
        canvas.drawCircle(const Offset(20, 11), 2.2, fillWhite);
        canvas.drawCircle(const Offset(13, 15), 2.2, fillWhite);
        canvas.drawCircle(const Offset(27, 15), 2.2, fillWhite);
        canvas.drawCircle(const Offset(20, 28), 2.6, fillWhite);
        break;
      case 1: // Wafer / chip
        final die = RRect.fromRectAndRadius(
          const Rect.fromLTWH(13.5, 13.5, 13, 13),
          const Radius.circular(2.5),
        );
        canvas.drawRRect(die, fillGlass);
        canvas.drawRRect(die, stroke);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(17, 17, 6, 6), const Radius.circular(1)),
          fillWhite,
        );
        final pins = Path()
          ..moveTo(16.5, 10)
          ..lineTo(16.5, 13.5)
          ..moveTo(23.5, 10)
          ..lineTo(23.5, 13.5)
          ..moveTo(16.5, 26.5)
          ..lineTo(16.5, 30)
          ..moveTo(23.5, 26.5)
          ..lineTo(23.5, 30)
          ..moveTo(10, 16.5)
          ..lineTo(13.5, 16.5)
          ..moveTo(10, 23.5)
          ..lineTo(13.5, 23.5)
          ..moveTo(26.5, 16.5)
          ..lineTo(30, 16.5)
          ..moveTo(26.5, 23.5)
          ..lineTo(30, 23.5);
        canvas.drawPath(pins, stroke);
        break;
      case 2: // Data / Cloud layers
        final top = Path()
          ..moveTo(11.5, 16)
          ..lineTo(20, 11.5)
          ..lineTo(28.5, 16)
          ..lineTo(20, 20.5)
          ..close();
        canvas.drawPath(top, fillGlass);
        canvas.drawPath(top, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(11.5, 21)
            ..lineTo(20, 25.5)
            ..lineTo(28.5, 21)
            ..moveTo(11.5, 26)
            ..lineTo(20, 30.5)
            ..lineTo(28.5, 26),
          stroke,
        );
        break;
      case 3: // Prism / Optical aperture
        canvas.drawCircle(const Offset(20, 20), 8.5, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(20, 11.5)
            ..lineTo(24, 19.5)
            ..moveTo(27.5, 16)
            ..lineTo(20, 20)
            ..moveTo(25, 26.5)
            ..lineTo(17.5, 22)
            ..moveTo(12.5, 24)
            ..lineTo(20, 20),
          stroke,
        );
        canvas.drawCircle(const Offset(20, 20), 2.5, fillWhite);
        break;
      case 4: // Signal / 5G waves
        canvas.drawCircle(const Offset(20, 26), 2.3, fillWhite);
        canvas.drawPath(
          Path()
            ..moveTo(14.5, 21.5)
            ..cubicTo(16, 19.8, 17.9, 19, 20, 19)
            ..cubicTo(22.1, 19, 24, 19.8, 25.5, 21.5)
            ..moveTo(10.5, 17.5)
            ..cubicTo(13.1, 14.8, 16.4, 13.5, 20, 13.5)
            ..cubicTo(23.6, 13.5, 26.9, 14.8, 29.5, 17.5),
          stroke,
        );
        break;
      case 5: // Dual-device interlocking frames
        final r1 = RRect.fromRectAndRadius(
          const Rect.fromLTWH(11, 11, 11.5, 11.5),
          const Radius.circular(3),
        );
        final r2 = RRect.fromRectAndRadius(
          const Rect.fromLTWH(17.5, 17.5, 11.5, 11.5),
          const Radius.circular(3),
        );
        canvas.drawRRect(r1, fillGlass);
        canvas.drawRRect(r1, stroke);
        canvas.drawRRect(r2, fillGlass);
        canvas.drawRRect(r2, stroke);
        break;
      case 6: // Energy bolt
        final bolt = Path()
          ..moveTo(21.8, 10.5)
          ..lineTo(13, 21.5)
          ..lineTo(20, 21.5)
          ..lineTo(18.2, 29.5)
          ..lineTo(27, 18.5)
          ..lineTo(20, 18.5)
          ..close();
        canvas.drawPath(bolt, Paint()..color = Colors.white.withValues(alpha: 0.92));
        canvas.drawPath(bolt, stroke);
        break;
      case 7: // Trajectory / hub
        canvas.drawPath(
          Path()
            ..moveTo(11, 26)
            ..cubicTo(14, 17, 20, 14, 29, 14)
            ..moveTo(24, 10.5)
            ..lineTo(29, 14)
            ..lineTo(24.5, 18),
          stroke,
        );
        canvas.drawCircle(const Offset(12, 26), 2.5, fillWhite);
        break;
      case 8: // Security core / Keylock
        final box = RRect.fromRectAndRadius(
          const Rect.fromLTWH(13, 18, 14, 10.5),
          const Radius.circular(2.5),
        );
        canvas.drawRRect(box, fillGlass);
        canvas.drawRRect(box, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(16, 18)
            ..lineTo(16, 15)
            ..arcToPoint(const Offset(24, 15), radius: const Radius.circular(4))
            ..lineTo(24, 18),
          stroke,
        );
        canvas.drawCircle(const Offset(20, 23.2), 1.6, fillWhite);
        break;
      case 9: // Precision crosshair
        canvas.drawCircle(const Offset(20, 20), 7, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(20, 9.5)
            ..lineTo(20, 14)
            ..moveTo(20, 26)
            ..lineTo(20, 30.5)
            ..moveTo(9.5, 20)
            ..lineTo(14, 20)
            ..moveTo(26, 20)
            ..lineTo(30.5, 20),
          stroke,
        );
        canvas.drawCircle(const Offset(20, 20), 2, fillWhite);
        break;
      case 10: // Atom orbit
        for (final deg in [35.0, -35.0]) {
          canvas.save();
          canvas.translate(20, 20);
          canvas.rotate(deg * math.pi / 180.0);
          canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 20, height: 8.4), stroke);
          canvas.restore();
        }
        canvas.drawCircle(const Offset(20, 20), 2.2, fillWhite);
        break;
      case 11: // Pulse wave
        canvas.drawPath(
          Path()
            ..moveTo(9.5, 20.5)
            ..lineTo(14.5, 20.5)
            ..lineTo(17.5, 13)
            ..lineTo(22, 27)
            ..lineTo(25, 20.5)
            ..lineTo(30.5, 20.5),
          stroke,
        );
        break;
      case 12: // Open arch / Academy
        canvas.drawPath(
          Path()
            ..moveTo(11, 26)
            ..lineTo(11, 15)
            ..cubicTo(11, 13, 13, 12, 16, 13)
            ..lineTo(20, 14.5)
            ..lineTo(24, 13)
            ..cubicTo(27, 12, 29, 13, 29, 15)
            ..lineTo(29, 26)
            ..moveTo(20, 14.5)
            ..lineTo(20, 27),
          stroke,
        );
        break;
      default: // Isometric spark cube
        final hex = Path()
          ..moveTo(20, 11)
          ..lineTo(28, 15.5)
          ..lineTo(28, 24.5)
          ..lineTo(20, 29)
          ..lineTo(12, 24.5)
          ..lineTo(12, 15.5)
          ..close();
        canvas.drawPath(hex, fillGlass);
        canvas.drawPath(hex, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(12, 15.5)
            ..lineTo(20, 20)
            ..lineTo(28, 15.5)
            ..moveTo(20, 20)
            ..lineTo(20, 29),
          stroke,
        );
        break;
    }

    // 3. Micro accent variations
    if (spec.accent == 1) {
      canvas.drawCircle(const Offset(31.5, 9), 2.3, Paint()..color = spec.c3);
    } else if (spec.accent == 2) {
      canvas.drawCircle(const Offset(8.5, 31), 2.1, Paint()..color = spec.c3);
    } else if (spec.accent == 3) {
      canvas.drawPath(
        Path()
          ..moveTo(7, 9)
          ..lineTo(11, 7)
          ..moveTo(29, 33)
          ..lineTo(33, 31),
        Paint()
          ..color = spec.c3
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
    } else if (spec.accent == 4) {
      final ringPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      for (var i = 0; i < 12; i++) {
        final a1 = i * (2 * math.pi / 12);
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(20, 20), radius: 16.5),
          a1,
          math.pi / 14,
          false,
          ringPaint,
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OrgVectorLogoPainter oldDelegate) =>
      oldDelegate.spec != spec;
}
