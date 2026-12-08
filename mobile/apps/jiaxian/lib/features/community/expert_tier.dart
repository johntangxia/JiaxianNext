import 'package:flutter/material.dart';

enum ExpertTier { diamond, gold, silver }

class ExpertTierInfo {
  const ExpertTierInfo({
    required this.tier,
    required this.points,
    required this.label,
    required this.shortLabel,
    required this.percentile,
    required this.progress,
    required this.perks,
    this.nextTierLabel,
    this.nextTierPoints,
  });

  final ExpertTier tier;
  final int points;
  final String label;
  final String shortLabel;
  final String percentile;
  final double progress;
  final String perks;
  final String? nextTierLabel;
  final int? nextTierPoints;
}

/// Shared tier engine for all 56 personal experts & 7 organizations.
class ExpertTierEngine {
  static final ValueNotifier<ExpertTier> viewerDemoTier =
      ValueNotifier<ExpertTier>(ExpertTier.diamond);

  static const Map<ExpertTier, int> demoTierPoints = {
    ExpertTier.diamond: 18640,
    ExpertTier.gold: 9820,
    ExpertTier.silver: 3460,
  };

  static const Map<String, int> _pointsMap = {
    // Non-personal accounts (organizations, labs, official columns) NEVER receive expert badges.
    // Diamond (>= 15,000)
    '周明远': 19420,
    'Dr. Lukas Weber': 19150,
    'Dr. Weber': 19150,
    '林致远': 18640,
    '陈稼先': 18640,
    '方知行': 18210,
    '陈景行': 17850,
    'Dr. Elena Rostova': 17460,
    '苏婉清': 16920,
    '贺明诚': 16580,
    '钱景行': 16320,
    '谢清川': 15840,

    // Gold (5,000 - 14,999)
    '顾长风': 13150,
    '沈知微': 12480,
    '沈怀瑾': 11620,
    '宋文澜': 11200,
    '姜守正': 10840,
    '赵凌云': 10490,
    '丁一鸣': 9820,
    '梁思齐': 9420,
    '高远帆': 9180,
    '林书瑶': 8960,
    '沈知行': 8650,
    '段明哲': 8220,
    '潘启明': 7850,
    '冯越洋': 7440,

    // Silver (1,000 - 4,999)
    '程远山': 4120,
    '唐致远': 3850,
    '孙致和': 3620,
    '曹清源': 3480,
    '魏明朗': 3290,
    '郑开元': 2940,
    '叶清源': 2750,
    '陈志远': 2540,
    '谢明川': 2360,
    '陆知微': 2180,
    '何景澄': 1920,
    '苏砚白': 1640,

    // Unranked (< 1,000 — ~1/3 of all experts, no ring/badge)
    '陆星河': 680,
    '许清晏': 740,
    '季安宁': 620,
    '林知夏': 810,
    '叶晨光': 590,
    '徐子墨': 650,
    '杜若衡': 520,
    '罗嘉木': 780,
    '胡明澈': 460,
    '袁致宁': 640,
    '韩思远': 590,
    '周明轩': 740,
    '林远舟': 520,
    '沈沐风': 680,
    '温景明': 490,
    '赵景行': 780,
    '顾清扬': 540,
    '齐衡远': 610,
    '程砚秋': 760,
    '许嘉宁': 520,
  };

  static final RegExp _orgKeywordRe = RegExp(
    r'(官方专栏|官方技术专栏|官方号|联合专班|专班|实验室|研究院|学院|工程院|架构堂|技术堂|讲堂|委员会|工坊|工程部|技术部|研发部|产品线|纵队|先锋队|办公室|推进办|研究组|工作组|创新组|技术组|安全组|治理组|运维组|架构组|算法组|内核组|战略组|中心|团队|小组|研究所|分析室|联盟|视界|前沿|观察|一线|CloudMatrix|SIG|专栏)',
  );

  static final RegExp _orgSuffixRe = RegExp(
    r'(院|堂|部|室|组|所|队|办|社|坊|营|馆|站|网|处|局|厂|库|班)$',
  );

  static bool isOrg(String rawName) {
    final n = rawName
        .replaceAll('（我）', '')
        .replaceAll('(我)', '')
        .trim();
    if (n.isEmpty) return false;

    final hasSpacedDot = RegExp(r'\s+·\s+').hasMatch(n);
    final parts = hasSpacedDot ? n.split(RegExp(r'\s+·\s+')) : [n];
    final left = parts.first.trim();
    final right = parts.length > 1 ? parts.sublist(1).join(' · ').trim() : '';

    if (RegExp(r'(官方专栏|官方技术专栏|官方号|专栏)').hasMatch(right)) {
      return true;
    }
    if (!hasSpacedDot && n.contains('·')) return true;
    if (left.contains('×')) return true;
    if (_orgKeywordRe.hasMatch(left)) return true;

    if (RegExp(r'^(Dr\.|Prof\.|Mr\.|Ms\.)\s+', caseSensitive: false)
        .hasMatch(left)) {
      return false;
    }
    if (RegExp(r'^[\u4e00-\u9fa5]{2,4}$').hasMatch(left)) {
      if (left.length >= 3 && _orgSuffixRe.hasMatch(left)) return true;
      return false;
    }
    if (RegExp(r'^[A-Z][a-z]+(\s+[A-Z][a-z]+){1,2}$').hasMatch(left)) {
      return false;
    }
    return true;
  }

  static int _hash(String s) {
    var h = 2166136261;
    for (var i = 0; i < s.length; i++) {
      h ^= s.codeUnitAt(i);
      h = (h * 16777619) & 0xFFFFFFFF;
    }
    return h;
  }

  static ExpertTierInfo fromPoints(int points, {bool isOrg = false}) {
    final suffix = isOrg ? '机构' : '专家';
    if (points >= 15000) {
      return ExpertTierInfo(
        tier: ExpertTier.diamond,
        points: points,
        label: '钻石$suffix',
        shortLabel: '钻石',
        percentile: '全站 Top 1%',
        progress: 1.0,
        perks: isOrg
            ? '官方旗舰技术专班 · 跨产业权威认证'
            : '跨产业技术评审席位 · 巅峰殿堂光学铭牌',
      );
    }
    if (points >= 5000) {
      return ExpertTierInfo(
        tier: ExpertTier.gold,
        points: points,
        label: '黄金$suffix',
        shortLabel: '黄金',
        percentile: '全站 Top 8%',
        progress: ((points - 5000) / 10000).clamp(0.08, 0.99),
        nextTierLabel: '钻石$suffix',
        nextTierPoints: 15000,
        perks: isOrg
            ? '核心技术实验室认证 · 香槟金缎面铭牌'
            : '领域核心评审权限 · 香槟金缎面铭牌',
      );
    }
    return ExpertTierInfo(
      tier: ExpertTier.silver,
      points: points,
      label: '白银$suffix',
      shortLabel: '白银',
      percentile: '全站 Top 25%',
      progress: ((points - 1000) / 4000).clamp(0.08, 0.99),
      nextTierLabel: '黄金$suffix',
      nextTierPoints: 5000,
      perks: isOrg
          ? '认证技术专栏 · 铂银拉丝铭牌'
          : '专业技术贡献认证 · 铂银拉丝铭牌',
    );
  }

  static ExpertTierInfo? resolve(String rawName) {
    final clean = rawName
        .replaceAll('（我）', '')
        .replaceAll('(我)', '')
        .trim();
    if (clean.isEmpty) return null;

    // Hard rule: Non-personal accounts (organizations, labs, official columns) NEVER carry expert badges.
    if (isOrg(clean)) return null;

    if (clean.startsWith('林致远') || clean.startsWith('陈稼先')) {
      return fromPoints(demoTierPoints[viewerDemoTier.value]!, isOrg: false);
    }

    int? pts = _pointsMap[clean];
    if (pts == null && clean.contains('·')) {
      pts = _pointsMap[clean.split('·').first.trim()];
    }
    if (pts == null) {
      final h = _hash(clean) % 100;
      if (h < 50) return null; // exact 50% unranked, 50% badged among personal experts
      if (h < 62) {
        pts = 15200 + (_hash('${clean}p') % 4500);
      } else if (h < 80) {
        pts = 5400 + (_hash('${clean}p') % 8800);
      } else {
        pts = 1400 + (_hash('${clean}p') % 3200);
      }
    }
    if (pts < 1000) return null;
    return fromPoints(pts, isOrg: false);
  }
}

/// Direction B: Heraldic Breaking 3D Crest + Slanted Metallic Relief Nameplate.
class ExpertTierBadge extends StatelessWidget {
  const ExpertTierBadge({
    super.key,
    required this.name,
    this.full = false,
  });

  final String name;
  final bool full;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ExpertTier>(
      valueListenable: ExpertTierEngine.viewerDemoTier,
      builder: (context, _, _) {
        final info = ExpertTierEngine.resolve(name);
        if (info == null) return const SizedBox.shrink();

        final (shellColors, barColors, textColor, crestAsset) = switch (info.tier) {
          ExpertTier.diamond => (
              const [Color(0xFFFFFFFF), Color(0xFF8FAAD0), Color(0xFF5B7BA8)],
              const [Color(0xFFF4F9FF), Color(0xFFD5E3F4), Color(0xFFB2C8E2)],
              const Color(0xFF163B72),
              'assets/badges/crest_diamond.png',
            ),
          ExpertTier.gold => (
              const [Color(0xFFFFF8DE), Color(0xFFB88A2E), Color(0xFF8A6214)],
              const [Color(0xFFFBF0CB), Color(0xFFE6C675), Color(0xFFC99F44)],
              const Color(0xFF5B3B06),
              'assets/badges/crest_gold.png',
            ),
          ExpertTier.silver => (
              const [Color(0xFFFFFFFF), Color(0xFF8F9CAD), Color(0xFF697586)],
              const [Color(0xFFF3F6FA), Color(0xFFD5DDE7), Color(0xFFB3BECD)],
              const Color(0xFF334155),
              'assets/badges/crest_silver.png',
            ),
        };

        final crestSize = full ? 30.0 : 23.0;
        final barHeight = full ? 22.0 : 18.0;
        final slant = full ? 8.0 : 6.0;

        return SizedBox(
          height: crestSize,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.centerLeft,
            children: [
              Padding(
                padding: EdgeInsets.only(left: crestSize * 0.52),
                child: ClipPath(
                  clipper: _SlantedPlaqueClipper(slant),
                  child: Container(
                    height: barHeight,
                    padding: const EdgeInsets.all(1.2),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: shellColors,
                      ),
                    ),
                    child: ClipPath(
                      clipper: _SlantedPlaqueClipper(slant - 1),
                      child: Container(
                        alignment: Alignment.centerLeft,
                        padding: EdgeInsets.only(
                          left: crestSize * 0.54,
                          right: full ? 14 : 11,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: barColors,
                          ),
                        ),
                        child: Text(
                          full ? info.label : info.shortLabel,
                          style: TextStyle(
                            fontSize: full ? 11.5 : 10.2,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            color: textColor,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Image.asset(
                crestAsset,
                width: crestSize,
                height: crestSize,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SlantedPlaqueClipper extends CustomClipper<Path> {
  const _SlantedPlaqueClipper(this.slant);
  final double slant;

  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width - slant, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant _SlantedPlaqueClipper oldClipper) =>
      oldClipper.slant != slant;
}
