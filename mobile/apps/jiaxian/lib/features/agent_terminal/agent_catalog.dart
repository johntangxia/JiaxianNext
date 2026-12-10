import 'dart:convert';
import 'package:flutter/services.dart';

class AgentChannelSpec {
  const AgentChannelSpec({
    required this.id,
    required this.name,
    required this.mascotTitle,
    required this.district,
    required this.color,
    required this.neuralVoice,
    required this.neuralRate,
    required this.neuralPitch,
  });

  final String id;
  final String name;
  final String mascotTitle;
  final String district;
  final Color color;
  final String neuralVoice;
  final String neuralRate;
  final String neuralPitch;

  String get spriteAsset => 'assets/agent_sandbox/sprites/$id.webp';
  String get interiorAsset => 'assets/agent_sandbox/interiors/$district.webp';
}

class AgentChannelStat {
  const AgentChannelStat({
    required this.latePosts,
    required this.earlyPosts,
    required this.lateViews,
    required this.earlyViews,
    required this.viewChangePct,
    required this.topTitle,
    required this.topViews,
  });

  final int latePosts;
  final int earlyPosts;
  final int lateViews;
  final int earlyViews;
  final double viewChangePct;
  final String? topTitle;
  final int topViews;
}

const List<AgentChannelSpec> kChannelAgents = [
  AgentChannelSpec(id: 'semiconductor', name: '半导体', mascotTitle: '晶圆小白熊', district: 'device-auto', color: Color(0xFF475569), neuralVoice: 'zh-CN-YunxiNeural', neuralRate: '+5%', neuralPitch: '+2Hz'),
  AgentChannelSpec(id: 'compute', name: '计算', mascotTitle: '昇腾小机器人', district: 'ict', color: Color(0xFF2563EB), neuralVoice: 'zh-CN-YunxiNeural', neuralRate: '+5%', neuralPitch: '+2Hz'),
  AgentChannelSpec(id: 'lab-2012', name: '2012', mascotTitle: '科学家小兔', district: 'research', color: Color(0xFFA21CAF), neuralVoice: 'zh-CN-XiaoyiNeural', neuralRate: '+6%', neuralPitch: '+4Hz'),
  AgentChannelSpec(id: 'terminal', name: '终端', mascotTitle: '三折叠小熊猫', district: 'device-auto', color: Color(0xFF0F766E), neuralVoice: 'zh-CN-XiaoyiNeural', neuralRate: '+6%', neuralPitch: '+4Hz'),
  AgentChannelSpec(id: 'trending', name: '热点', mascotTitle: '火焰小凤凰', district: 'media', color: Color(0xFFF43F5E), neuralVoice: 'zh-CN-XiaoyiNeural', neuralRate: '+6%', neuralPitch: '+4Hz'),
  AgentChannelSpec(id: 'videos', name: '视频', mascotTitle: '导演小羊驼', district: 'media', color: Color(0xFF8B5CF6), neuralVoice: 'zh-CN-XiaoyiNeural', neuralRate: '+6%', neuralPitch: '+4Hz'),
  AgentChannelSpec(id: 'live', name: '直播', mascotTitle: '主播小海豹', district: 'media', color: Color(0xFFEC4899), neuralVoice: 'zh-CN-XiaoyiNeural', neuralRate: '+6%', neuralPitch: '+4Hz'),
  AgentChannelSpec(id: 'cloud', name: '华为云', mascotTitle: '宇航小考拉', district: 'cloud-ai', color: Color(0xFFE11D48), neuralVoice: 'zh-CN-YunxiNeural', neuralRate: '+5%', neuralPitch: '+2Hz'),
  AgentChannelSpec(id: 'ai-rd', name: 'AI研发', mascotTitle: '神经网络小狐狸', district: 'cloud-ai', color: Color(0xFF9333EA), neuralVoice: 'zh-CN-YunxiNeural', neuralRate: '+5%', neuralPitch: '+2Hz'),
  AgentChannelSpec(id: 'ai-learning', name: 'AI学习', mascotTitle: '学士小企鹅', district: 'cloud-ai', color: Color(0xFFC026D3), neuralVoice: 'zh-CN-XiaoyiNeural', neuralRate: '+6%', neuralPitch: '+4Hz'),
  AgentChannelSpec(id: 'wireless', name: '无线', mascotTitle: '5G-A 小长颈鹿', district: 'ict', color: Color(0xFF0D9488), neuralVoice: 'zh-CN-YunxiNeural', neuralRate: '+5%', neuralPitch: '+2Hz'),
  AgentChannelSpec(id: 'storage', name: '存储', mascotTitle: '硬盘小仓鼠', district: 'ict', color: Color(0xFF0891B2), neuralVoice: 'zh-CN-XiaoyiNeural', neuralRate: '+6%', neuralPitch: '+4Hz'),
  AgentChannelSpec(id: 'datacom', name: '数通', mascotTitle: '光纤小章鱼', district: 'ict', color: Color(0xFF4F46E5), neuralVoice: 'zh-CN-YunxiNeural', neuralRate: '+5%', neuralPitch: '+2Hz'),
  AgentChannelSpec(id: 'optical', name: '光', mascotTitle: '水晶小水母', district: 'ict', color: Color(0xFF0EA5E9), neuralVoice: 'zh-CN-XiaoyiNeural', neuralRate: '+6%', neuralPitch: '+4Hz'),
  AgentChannelSpec(id: 'core-net', name: '云核', mascotTitle: '调度云朵精灵', district: 'ict', color: Color(0xFF6366F1), neuralVoice: 'zh-CN-XiaoyiNeural', neuralRate: '+6%', neuralPitch: '+4Hz'),
  AgentChannelSpec(id: 'adn', name: 'ADN', mascotTitle: '雷达小猫头鹰', district: 'ict', color: Color(0xFF7C3AED), neuralVoice: 'zh-CN-YunxiNeural', neuralRate: '+5%', neuralPitch: '+2Hz'),
  AgentChannelSpec(id: 'automotive', name: '智能汽车', mascotTitle: '智驾 Q 版小车', district: 'device-auto', color: Color(0xFF059669), neuralVoice: 'zh-CN-YunxiNeural', neuralRate: '+5%', neuralPitch: '+2Hz'),
  AgentChannelSpec(id: 'energy', name: '能源', mascotTitle: '光伏闪电小狮', district: 'energy-mfg', color: Color(0xFFEA580C), neuralVoice: 'zh-CN-YunxiNeural', neuralRate: '+5%', neuralPitch: '+2Hz'),
  AgentChannelSpec(id: 'manufacturing', name: '制造', mascotTitle: '机械臂小河狸', district: 'energy-mfg', color: Color(0xFFB45309), neuralVoice: 'zh-CN-YunxiNeural', neuralRate: '+5%', neuralPitch: '+2Hz'),
  AgentChannelSpec(id: 'supply-chain', name: '供应链', mascotTitle: '物流小袋鼠', district: 'energy-mfg', color: Color(0xFFD97706), neuralVoice: 'zh-CN-XiaoyiNeural', neuralRate: '+6%', neuralPitch: '+4Hz'),
  AgentChannelSpec(id: 'quality', name: '质量', mascotTitle: '侦探三花猫', district: 'energy-mfg', color: Color(0xFFCA8A04), neuralVoice: 'zh-CN-YunyangNeural', neuralRate: '+3%', neuralPitch: '+0Hz'),
  AgentChannelSpec(id: 'service-software', name: '服务软件', mascotTitle: '极客小浣熊', district: 'service', color: Color(0xFF16A34A), neuralVoice: 'zh-CN-YunxiNeural', neuralRate: '+5%', neuralPitch: '+2Hz'),
  AgentChannelSpec(id: 'delivery', name: '交付服务', mascotTitle: '一线小象', district: 'service', color: Color(0xFF65A30D), neuralVoice: 'zh-CN-YunxiNeural', neuralRate: '+5%', neuralPitch: '+2Hz'),
  AgentChannelSpec(id: 'strategy', name: '战略', mascotTitle: '船长小海豚', district: 'research', color: Color(0xFFBE185D), neuralVoice: 'zh-CN-YunyangNeural', neuralRate: '+3%', neuralPitch: '+0Hz'),
  AgentChannelSpec(id: 'ip', name: '知识产权', mascotTitle: '专利盾小龙', district: 'research', color: Color(0xFFDB2777), neuralVoice: 'zh-CN-YunyangNeural', neuralRate: '+3%', neuralPitch: '+0Hz'),
  AgentChannelSpec(id: 'overseas', name: '海外研究所', mascotTitle: '环球小松鼠', district: 'research', color: Color(0xFFE11D74), neuralVoice: 'zh-CN-XiaoyiNeural', neuralRate: '+6%', neuralPitch: '+4Hz'),
];

AgentChannelSpec channelSpecOf(String id) {
  for (final item in kChannelAgents) {
    if (item.id == id) return item;
  }
  return kChannelAgents.first;
}

String agentDisplayName(String id) {
  if (id == 'xiaojia') return '小稼';
  for (final item in kChannelAgents) {
    if (item.id == id) return item.name;
  }
  return id;
}

Future<Map<String, AgentChannelStat>> loadAgentChannelStats() async {
  try {
    final raw = await rootBundle.loadString('assets/agent_sandbox/channel-stats.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final channels = decoded['channels'] as Map<String, dynamic>? ?? const {};
    final out = <String, AgentChannelStat>{};
    for (final entry in channels.entries) {
      final v = entry.value as Map<String, dynamic>;
      final late = v['late'] as Map<String, dynamic>? ?? const {};
      final early = v['early'] as Map<String, dynamic>? ?? const {};
      final lateTop = (v['lateTopPosts'] as List<dynamic>? ?? const []);
      final allTop = (v['topPosts'] as List<dynamic>? ?? const []);
      final top = (lateTop.isNotEmpty ? lateTop.first : (allTop.isNotEmpty ? allTop.first : null)) as Map<String, dynamic>?;
      out[entry.key] = AgentChannelStat(
        latePosts: (late['posts'] as num?)?.toInt() ?? 0,
        earlyPosts: (early['posts'] as num?)?.toInt() ?? 0,
        lateViews: (late['views'] as num?)?.toInt() ?? 0,
        earlyViews: (early['views'] as num?)?.toInt() ?? 0,
        viewChangePct: (v['viewChangePct'] as num?)?.toDouble() ?? 0,
        topTitle: top?['title'] as String?,
        topViews: (top?['views'] as num?)?.toInt() ?? 0,
      );
    }
    return out;
  } catch (_) {
    return const {};
  }
}

String normalizeForNeuralSpeech(String raw) {
  return raw
      .replaceAllMapped(RegExp(r'(\d),(\d{3})'), (m) => '${m[1]}${m[2]}')
      .replaceAllMapped(RegExp(r'\+(\d+(?:\.\d+)?)%'), (m) => '上升百分之${m[1]}')
      .replaceAllMapped(RegExp(r'-(\d+(?:\.\d+)?)%'), (m) => '下降百分之${m[1]}')
      .replaceAllMapped(RegExp(r'(\d+(?:\.\d+)?)%'), (m) => '百分之${m[1]}')
      .replaceAll(RegExp(r'[「」『』《》【】]'), '')
      .replaceAll('×', '和')
      .replaceAll('——', '，')
      .trim();
}
