import 'package:flutter/material.dart';

import 'expert_tier.dart';
import 'org_vector_logo.dart';

/// Photorealistic studio avatar for Jiaxian Community:
/// - 56 bespoke photorealistic studio headshots (1-to-1 per expert, zero duplicates).
/// - 7 photorealistic PBR 3D hardware emblems for official org columns & taskforces.
/// - Luxury Diamond / Gold / Silver watch-bezel optical rings & micro jewel emblems.
class CommunityAvatar extends StatelessWidget {
  const CommunityAvatar({
    super.key,
    required this.name,
    this.channelKey = '',
    this.size = 30,
    this.showTierRing = true,
  });

  final String name;
  final String channelKey;
  final double size;
  final bool showTierRing;

  static const Map<String, String> _exactAvatarMap = {
    // Organizations & Joint Taskforces (7 PBR 3D emblems)
    '能源 × 昇腾 × 光网联合专班': 'org_joint_taskforce',
    '乾崑智驾×鸿蒙座舱': 'org_smartcar_cockpit',
    '光网FTTR全光视界': 'org_optical_fttr',
    '华为云·CloudMatrix': 'org_cloudmatrix',
    '数字能源·光储实验室': 'org_digital_power',
    '昇腾超节点架构堂': 'org_ascend_supernode',
    '诺亚方舟·大模型前沿': 'org_noah_ark',

    // Male Senior Experts & Architects (43)
    '林致远': 'lin_zhiyuan',
    '陈稼先': 'lin_zhiyuan',
    '周明远': 'zhou_mingyuan',
    '陈景行': 'chen_jingxing',
    '顾长风': 'gu_changfeng',
    '贺明诚': 'he_mingcheng',
    '方知行': 'fang_zhixing',
    '程远山': 'cheng_yuanshan',
    '陆星河': 'lu_xinghe',
    '唐致远': 'tang_zhiyuan',
    '丁一鸣': 'ding_yiming',
    '冯越洋': 'feng_yueyang',
    '叶晨光': 'ye_chenguang',
    '姜守正': 'jiang_shouzheng',
    '孙致和': 'sun_zhihe',
    '徐子墨': 'xu_zimo',
    '曹清源': 'cao_qingyuan',
    '杜若衡': 'du_ruoheng',
    '梁思齐': 'liang_siqi',
    '潘启明': 'pan_qiming',
    '罗嘉木': 'luo_jiamu',
    '胡明澈': 'hu_mingche',
    '袁致宁': 'yuan_zhining',
    '谢清川': 'xie_qingchuan',
    '赵凌云': 'zhao_lingyun',
    '郑开元': 'zheng_kaiyuan',
    '钱景行': 'qian_jingxing',
    '高远帆': 'gao_yuanfan',
    '魏明朗': 'wei_minglang',
    '韩思远': 'han_siyuan',
    '何景澄': 'he_jingcheng',
    '叶清源': 'ye_qingyuan',
    '周明轩': 'zhou_mingxuan',
    '林远舟': 'lin_yuanzhou',
    '段明哲': 'duan_mingzhe',
    '沈沐风': 'shen_mufeng',
    '沈知行': 'shen_zhixing',
    '温景明': 'wen_jingming',
    '谢明川': 'xie_mingchuan',
    '赵景行': 'zhao_jingxing',
    '陈志远': 'chen_zhiyuan',
    '顾清扬': 'gu_qingyang',
    '齐衡远': 'qi_hengyuan',
    '苏砚白': 'su_yanbai',

    // European Overseas Lab Scientists (2)
    'Dr. Lukas Weber': 'dr_lukas_weber',
    'Dr. Weber': 'dr_lukas_weber',
    'Dr. Elena Rostova': 'dr_elena_rostova',

    // Female Senior Experts & Architects (11)
    '苏婉清': 'su_wanqing',
    '沈知微': 'shen_zhiwei',
    '林书瑶': 'lin_shuyao',
    '林知夏': 'lin_zhixia',
    '许清晏': 'xu_qingyan',
    '宋文澜': 'song_wenlan',
    '季安宁': 'ji_anning',
    '沈怀瑾': 'shen_huaijin',
    '程砚秋': 'cheng_yanqiu',
    '许嘉宁': 'xu_jianing',
    '陆知微': 'lu_zhiwei',
  };

  static const List<String> _personPool = [
    'lin_zhiyuan', 'zhou_mingyuan', 'chen_jingxing', 'gu_changfeng',
    'he_mingcheng', 'fang_zhixing', 'cheng_yuanshan', 'lu_xinghe',
    'tang_zhiyuan', 'su_wanqing', 'shen_zhiwei', 'lin_shuyao', 'lin_zhixia',
    'xu_qingyan', 'song_wenlan', 'ji_anning', 'shen_huaijin', 'ding_yiming',
    'feng_yueyang', 'ye_chenguang', 'jiang_shouzheng', 'sun_zhihe', 'xu_zimo',
    'cao_qingyuan', 'du_ruoheng', 'liang_siqi', 'pan_qiming', 'luo_jiamu',
    'hu_mingche', 'yuan_zhining', 'xie_qingchuan', 'zhao_lingyun',
    'zheng_kaiyuan', 'qian_jingxing', 'gao_yuanfan', 'wei_minglang',
    'han_siyuan', 'he_jingcheng', 'ye_qingyuan', 'zhou_mingxuan',
    'lin_yuanzhou', 'duan_mingzhe', 'shen_mufeng', 'shen_zhixing',
    'wen_jingming', 'xie_mingchuan', 'zhao_jingxing', 'chen_zhiyuan',
    'gu_qingyang', 'qi_hengyuan', 'su_yanbai', 'cheng_yanqiu', 'xu_jianing',
    'lu_zhiwei',
  ];

  static const List<String> _orgPool = [
    'org_joint_taskforce',
    'org_smartcar_cockpit',
    'org_optical_fttr',
    'org_cloudmatrix',
    'org_digital_power',
    'org_ascend_supernode',
    'org_noah_ark',
  ];

  static int _hash(String s) {
    var h = 2166136261;
    for (var i = 0; i < s.length; i++) {
      h ^= s.codeUnitAt(i);
      h = (h * 16777619) & 0xFFFFFFFF;
    }
    return h;
  }

  static bool isOrg(String n) => ExpertTierEngine.isOrg(n);

  static const Map<String, String> _orgExactMap = {
    '能源 × 昇腾 × 光网联合专班': 'org_joint_taskforce',
    '乾崑智驾×鸿蒙座舱': 'org_smartcar_cockpit',
    '光网FTTR全光视界': 'org_optical_fttr',
    '华为云·CloudMatrix': 'org_cloudmatrix',
    '数字能源·光储实验室': 'org_digital_power',
    '昇腾超节点架构堂': 'org_ascend_supernode',
    '诺亚方舟·大模型前沿': 'org_noah_ark',
  };

  static String _resolveAvatarId(String rawName, String channelKey) {
    final clean = rawName
        .replaceAll('（我）', '')
        .replaceAll('(我)', '')
        .trim();
    final h = _hash('$clean|$channelKey');

    // Hard rule: Non-personal accounts (organizations, labs, official columns) ALWAYS use institutional logos, NEVER human portraits.
    if (isOrg(clean)) {
      final exactOrg = _orgExactMap[clean];
      if (exactOrg != null) return exactOrg;
      if (clean.contains('·')) {
        final left = clean.split('·').first.trim();
        final hit = _orgExactMap[left];
        if (hit != null) return hit;
      }
      return _orgPool[h % _orgPool.length];
    }

    final direct = _exactAvatarMap[clean];
    if (direct != null) return direct;

    if (clean.contains('·')) {
      final left = clean.split('·').first.trim();
      final hit = _exactAvatarMap[left];
      if (hit != null) return hit;
    }

    return _personPool[h % _personPool.length];
  }

  @override
  Widget build(BuildContext context) {
    final org = isOrg(name);
    if (org) {
      return OrgVectorLogo(name: name, size: size);
    }
    final id = _resolveAvatarId(name, channelKey);
    final initial = name.trim().isNotEmpty ? name.trim().characters.first : '稼';

    return ValueListenableBuilder<ExpertTier>(
      valueListenable: ExpertTierEngine.viewerDemoTier,
      builder: (context, _, _) {
        final info = org ? null : ExpertTierEngine.resolve(name);
        final hasRing = !org && showTierRing && info != null;
        final ringPad = size >= 54 ? 3.0 : 2.0;

        final (ringGradient, glowColor) = switch (info?.tier) {
          ExpertTier.diamond => (
              const SweepGradient(
                colors: [
                  Color(0xFFE0F2FE),
                  Color(0xFF38BDF8),
                  Color(0xFF4F46E5),
                  Color(0xFFBAE6FD),
                  Color(0xFFFFFFFF),
                  Color(0xFF0284C7),
                  Color(0xFFE0F2FE),
                ],
              ) as Gradient?,
              const Color(0xFF2563EB).withValues(alpha: 0.28),
            ),
          ExpertTier.gold => (
              const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFAECC4),
                  Color(0xFFC89B3C),
                  Color(0xFFF4DD9E),
                  Color(0xFF956918),
                ],
              ) as Gradient?,
              const Color(0xFFB88628).withValues(alpha: 0.26),
            ),
          ExpertTier.silver => (
              const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFF8FAFC),
                  Color(0xFFB5C1D1),
                  Color(0xFFE2E8F0),
                  Color(0xFF8392A6),
                ],
              ) as Gradient?,
              const Color(0xFF475569).withValues(alpha: 0.16),
            ),
          null => (
              null,
              const Color(0xFF0F172A).withValues(alpha: 0.08),
            ),
        };

        final orgRadius = BorderRadius.circular(size * 0.26);
        final orgInnerRadius = BorderRadius.circular(size * 0.22);

        return Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(hasRing ? ringPad : (org ? 1.5 : 1.0)),
          decoration: BoxDecoration(
            shape: org ? BoxShape.rectangle : BoxShape.circle,
            borderRadius: org ? orgRadius : null,
            gradient: org
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFDBEAFE),
                      Color(0xFF93C5FD),
                      Color(0xFF3B82F6),
                    ],
                  )
                : (hasRing ? ringGradient : null),
            color: org || hasRing ? null : const Color(0xFFE2E8F0),
            boxShadow: [
              BoxShadow(
                color: org
                    ? const Color(0xFF2563EB).withValues(alpha: 0.16)
                    : glowColor,
                blurRadius: size * 0.20,
                offset: const Offset(0, 1.5),
              ),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(1.2),
            decoration: BoxDecoration(
              shape: org ? BoxShape.rectangle : BoxShape.circle,
              borderRadius: org ? orgInnerRadius : null,
              color: Colors.white,
            ),
            child: org
                ? ClipRRect(
                    borderRadius: orgInnerRadius,
                    child: Image.asset(
                      'assets/avatars/$id.jpg',
                      width: size,
                      height: size,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      filterQuality: FilterQuality.medium,
                      errorBuilder: (_, _, _) => Center(
                        child: Text(
                          initial,
                          style: TextStyle(
                            fontSize: size * 0.42,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF334155),
                          ),
                        ),
                      ),
                    ),
                  )
                : ClipOval(
                    child: Image.asset(
                      'assets/avatars/$id.jpg',
                      width: size,
                      height: size,
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -0.35),
                      filterQuality: FilterQuality.medium,
                      errorBuilder: (_, _, _) => Center(
                        child: Text(
                          initial,
                          style: TextStyle(
                            fontSize: size * 0.42,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF334155),
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }
}
