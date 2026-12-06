import 'package:flutter/material.dart';

/// Rich deterministic avatar for Jiaxian Community:
/// - Industry / org column accounts -> bespoke gradient industry logo badge + verified dot.
/// - Personal expert accounts -> procedural vector human portrait (varied hair, glasses, shirt, backdrop).
class CommunityAvatar extends StatelessWidget {
  const CommunityAvatar({
    super.key,
    required this.name,
    this.channelKey = '',
    this.size = 30,
  });

  final String name;
  final String channelKey;
  final double size;

  static int _hash(String s) {
    var h = 2166136261;
    for (var i = 0; i < s.length; i++) {
      h ^= s.codeUnitAt(i);
      h = (h * 16777619) & 0xFFFFFFFF;
    }
    return h;
  }

  static bool isOrg(String n) {
    if (n.contains('×')) return true;
    if (RegExp(r'^[\u4e00-\u9fa5]{2,3}\s+·\s+').hasMatch(n)) return false;
    if (RegExp(r'(院|堂|联盟|工坊|实验室|视界|社|坊|室|联席|小组|组|部|营|前沿|架构|观察|一线|CloudMatrix|研究)$')
        .hasMatch(n)) {
      return true;
    }
    if (n.contains('·') && !RegExp(r'\s+·\s+').hasMatch(n)) return true;
    return false;
  }

  static const List<List<Color>> _orgPalettes = [
    [Color(0xFF0B57D0), Color(0xFF38BDF8)],
    [Color(0xFF0F766E), Color(0xFF2DD4BF)],
    [Color(0xFFB45309), Color(0xFFFBBF24)],
    [Color(0xFF4338CA), Color(0xFF818CF8)],
    [Color(0xFFBE123C), Color(0xFFFB7185)],
    [Color(0xFF0369A1), Color(0xFF22D3EE)],
    [Color(0xFF15803D), Color(0xFF4ADE80)],
    [Color(0xFF6D28D9), Color(0xFFC084FC)],
    [Color(0xFFC2410C), Color(0xFFFB923C)],
    [Color(0xFF334155), Color(0xFF64748B)],
  ];

  static IconData _iconFor(String ch, String n) {
    switch (ch) {
      case 'wireless':
        return Icons.cell_tower_rounded;
      case 'cloud-core':
        return Icons.hub_rounded;
      case 'compute':
        return Icons.memory_rounded;
      case 'devices':
        return Icons.devices_rounded;
      case 'cloud':
        return Icons.cloud_done_rounded;
      case 'strategy':
        return Icons.explore_rounded;
      case 'delivery':
        return Icons.engineering_rounded;
      case 'supply-chain':
        return Icons.local_shipping_rounded;
      case 'datacom':
        return Icons.router_rounded;
      case 'adn':
        return Icons.radar_rounded;
      case 'service-software':
        return Icons.layers_rounded;
      case 'storage':
        return Icons.storage_rounded;
      case 'semiconductor':
        return Icons.developer_board_rounded;
      case 'optical':
        return Icons.wb_iridescent_rounded;
      case 'energy':
        return Icons.bolt_rounded;
      case 'smart-car':
        return Icons.directions_car_filled_rounded;
      case 'ai-learning':
        return Icons.auto_awesome_rounded;
      case 'ai-research':
        return Icons.psychology_rounded;
      case 'ip':
        return Icons.workspace_premium_rounded;
      case 'manufacturing':
        return Icons.precision_manufacturing_rounded;
      case 'quality':
        return Icons.verified_user_rounded;
      case 'overseas':
        return Icons.public_rounded;
      case '2012':
        return Icons.science_rounded;
    }
    if (n.contains('能源')) return Icons.bolt_rounded;
    if (n.contains('无线')) return Icons.cell_tower_rounded;
    if (n.contains('光')) return Icons.wb_iridescent_rounded;
    if (n.contains('云')) return Icons.cloud_done_rounded;
    if (n.contains('智驾') || n.contains('车')) return Icons.directions_car_filled_rounded;
    return Icons.auto_awesome_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final h = _hash('$name|$channelKey');
    if (isOrg(name)) {
      final pal = _orgPalettes[h % _orgPalettes.length];
      return SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size * 0.28),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: pal,
                ),
                boxShadow: [
                  BoxShadow(
                    color: pal.first.withValues(alpha: 0.24),
                    blurRadius: 4,
                    offset: const Offset(0, 1.5),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Icon(
                _iconFor(channelKey, name),
                size: size * 0.56,
                color: Colors.white,
              ),
            ),
            if (size >= 24)
              Positioned(
                right: -1.5,
                bottom: -1.5,
                child: Container(
                  width: size * 0.30,
                  height: size * 0.30,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A84FF),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _VectorPortraitPainter(hash: h),
      ),
    );
  }
}

class _VectorPortraitPainter extends CustomPainter {
  const _VectorPortraitPainter({required this.hash});
  final int hash;

  static const _bgs = [
    Color(0xFFE0F2FE), Color(0xFFDCFCE7), Color(0xFFFEF3C7), Color(0xFFEDE9FE),
    Color(0xFFFCE7F3), Color(0xFFE0E7FF), Color(0xFFCCFBF1), Color(0xFFFFEDD5),
    Color(0xFFF1F5F9), Color(0xFFDBEAFE),
  ];
  static const _shirts = [
    Color(0xFF1D4ED8), Color(0xFF0F766E), Color(0xFF4F46E5), Color(0xFFB45309),
    Color(0xFF334155), Color(0xFF0369A1), Color(0xFFBE185D), Color(0xFF15803D),
  ];
  static const _skins = [
    Color(0xFFF7D6BE), Color(0xFFF2C7A5), Color(0xFFEAC09E), Color(0xFFF9DFC8),
  ];
  static const _hairs = [
    Color(0xFF1E293B), Color(0xFF27272A), Color(0xFF3B2314), Color(0xFF1F2937),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 36.0;
    final bg = _bgs[hash % _bgs.length];
    final shirt = _shirts[(hash >> 4) % _shirts.length];
    final skin = _skins[(hash >> 8) % _skins.length];
    final hair = _hairs[(hash >> 11) % _hairs.length];
    final hairStyle = (hash >> 14) % 4;
    final glasses = ((hash >> 17) % 5) < 2;

    final center = Offset(18 * s, 18 * s);
    final radius = 17.5 * s;

    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: radius)));
    canvas.drawCircle(center, radius, Paint()..color = bg);

    // Long / bob back hair
    if (hairStyle == 2 || hairStyle == 3) {
      final backRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(9.5 * s, 8 * s, 17 * s, (hairStyle == 3 ? 22 : 16) * s),
        Radius.circular(8.5 * s),
      );
      canvas.drawRRect(backRect, Paint()..color = hair);
    }

    // Shoulders
    final bodyPath = Path()
      ..moveTo(5 * s, 36 * s)
      ..quadraticBezierTo(7 * s, 26 * s, 18 * s, 26 * s)
      ..quadraticBezierTo(29 * s, 26 * s, 31 * s, 36 * s)
      ..close();
    canvas.drawPath(bodyPath, Paint()..color = shirt);

    // Neck + Head
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(15.6 * s, 21.5 * s, 4.8 * s, 5.2 * s),
        Radius.circular(2.2 * s),
      ),
      Paint()..color = skin,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(18 * s, 16.8 * s), width: 12.4 * s, height: 14.2 * s),
      Paint()..color = skin,
    );

    // Front hair crown
    final crown = Path()
      ..moveTo(11.4 * s, 15.8 * s)
      ..quadraticBezierTo(12 * s, 8.8 * s, 18 * s, 8.8 * s)
      ..quadraticBezierTo(24 * s, 8.8 * s, 24.6 * s, 15.8 * s)
      ..quadraticBezierTo(21 * s, 12.6 * s, 18 * s, 12.8 * s)
      ..quadraticBezierTo(14.5 * s, 13.0 * s, 11.4 * s, 15.8 * s)
      ..close();
    canvas.drawPath(crown, Paint()..color = hair);

    // Eyes
    final eyePaint = Paint()..color = const Color(0xFF1E293B);
    canvas.drawCircle(Offset(15.6 * s, 17.2 * s), 1.0 * s, eyePaint);
    canvas.drawCircle(Offset(20.4 * s, 17.2 * s), 1.0 * s, eyePaint);

    // Friendly smile
    final smile = Path()
      ..moveTo(16.1 * s, 20.5 * s)
      ..quadraticBezierTo(18 * s, 22.0 * s, 19.9 * s, 20.5 * s);
    canvas.drawPath(
      smile,
      Paint()
        ..color = const Color(0xFF9A5B47)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15 * s
        ..strokeCap = StrokeCap.round,
    );

    // Optional glasses
    if (glasses) {
      final gp = Paint()
        ..color = const Color(0xFF334155)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05 * s;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(13.2 * s, 15.3 * s, 4.4 * s, 3.2 * s), Radius.circular(1.1 * s)),
        gp,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(18.4 * s, 15.3 * s, 4.4 * s, 3.2 * s), Radius.circular(1.1 * s)),
        gp,
      );
      canvas.drawLine(Offset(17.6 * s, 16.9 * s), Offset(18.4 * s, 16.9 * s), gp);
    }

    canvas.restore();

    // Subtle crisp border ring
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0x140F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _VectorPortraitPainter oldDelegate) => oldDelegate.hash != hash;
}
