import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../design/liquid_glass_theme.dart';
import '../agent_terminal/agent_catalog.dart';
import 'xiaojia_models.dart';

bool get _isHabitatWidgetTest =>
    WidgetsBinding.instance.runtimeType.toString().contains('Test');

enum XiaoJiaHabitatMotion {
  breeze,
  shimmer,
  petals,
  sparks,
  bubbles,
  circuit,
  cushion,
}

/// Exclusive 3D miniature micro-habitat specification.
/// Strictly 8 pets x 8 exclusive habitats = 64 non-reusable habitats.
@immutable
class XiaoJiaHabitatSpec {
  const XiaoJiaHabitatSpec({
    required this.id,
    required this.petId,
    required this.slot,
    required this.name,
    required this.assetPath,
    required this.motionStyle,
    required this.particleGlyph,
    required this.matchedAction,
    required this.sceneCue,
  });

  final String id;
  final String petId;
  final int slot;
  final String name;
  final String assetPath;
  final XiaoJiaHabitatMotion motionStyle;
  final String particleGlyph;
  final XiaoJiaAction matchedAction;
  final String sceneCue;
}

List<XiaoJiaHabitatSpec> _makeDomainHabitats(
  String agentId,
  List<(String, XiaoJiaHabitatMotion, String, XiaoJiaAction, String)> defs,
) {
  return [
    for (var i = 0; i < defs.length; i++)
      XiaoJiaHabitatSpec(
        id: 'domain.$agentId.h${i + 1}',
        petId: agentId,
        slot: i + 1,
        name: defs[i].$1,
        assetPath: 'assets/agent_sandbox/habitats/$agentId/h${i + 1}.webp',
        motionStyle: defs[i].$2,
        particleGlyph: defs[i].$3,
        matchedAction: defs[i].$4,
        sceneCue: defs[i].$5,
      ),
  ];
}

/// 26 个领域频道子 Agent × 2 套专属 3D 透明微缩栖息地 = 52 套不复用微景观。
final Map<String, List<XiaoJiaHabitatSpec>> domainHabitatCatalog = {
  'semiconductor': _makeDomainHabitats('semiconductor', const [
    ('炫彩硅晶圆洁净无尘台', XiaoJiaHabitatMotion.shimmer, '◈', XiaoJiaAction.happy, '晶圆洁净台就绪'),
    ('极地光刻冰晶微缩底座', XiaoJiaHabitatMotion.sparks, '❄️', XiaoJiaAction.think, '光刻冰晶校准中'),
  ]),
  'compute': _makeDomainHabitats('compute', const [
    ('迷你昇腾超节点机柜台', XiaoJiaHabitatMotion.circuit, '⚡', XiaoJiaAction.happy, '超节点算力满格'),
    ('蓝色全息算力矩阵充电座', XiaoJiaHabitatMotion.circuit, '✦', XiaoJiaAction.think, '算力矩阵巡检中'),
  ]),
  'lab-2012': _makeDomainHabitats('lab-2012', const [
    ('紫晶前沿物理微缩实验台', XiaoJiaHabitatMotion.sparks, '🔬', XiaoJiaAction.think, '前沿实验推演中'),
    ('经典木质草稿书桌微缩台', XiaoJiaHabitatMotion.petals, '📐', XiaoJiaAction.idle, '手稿蓝图已铺开'),
  ]),
  'terminal': _makeDomainHabitats('terminal', const [
    ('三折叠旗舰极简展台', XiaoJiaHabitatMotion.shimmer, '📱', XiaoJiaAction.happy, '旗舰展台已点亮'),
    ('鸿蒙全场景桌面生态坞', XiaoJiaHabitatMotion.breeze, '🌿', XiaoJiaAction.idle, '全场景生态互联'),
  ]),
  'trending': _makeDomainHabitats('trending', const [
    ('炽焰热榜红毯播报台', XiaoJiaHabitatMotion.sparks, '🔥', XiaoJiaAction.happy, '全站热榜播报中'),
  ]),
  'videos': _makeDomainHabitats('videos', const [
    ('紫调微缩电影片场导演台', XiaoJiaHabitatMotion.shimmer, '🎬', XiaoJiaAction.happy, '导演片场开机啦'),
    ('复古胶片放映机剪辑台', XiaoJiaHabitatMotion.sparks, '🎞️', XiaoJiaAction.think, '精选片单剪辑中'),
  ]),
  'live': _makeDomainHabitats('live', const [
    ('柔光环形灯微缩直播间', XiaoJiaHabitatMotion.shimmer, '🎙️', XiaoJiaAction.happy, '直播柔光灯就位'),
    ('霓虹声卡麦克风演播台', XiaoJiaHabitatMotion.bubbles, '🎧', XiaoJiaAction.happy, '演播声卡调音完毕'),
  ]),
  'cloud': [
    const XiaoJiaHabitatSpec(
      id: 'domain.cloud.h2',
      petId: 'cloud',
      slot: 2,
      name: '红色云端数据胶囊基站',
      assetPath: 'assets/agent_sandbox/habitats/cloud/h2.webp',
      motionStyle: XiaoJiaHabitatMotion.circuit,
      particleGlyph: '🚀',
      matchedAction: XiaoJiaAction.think,
      sceneCue: '云端数据同步中',
    ),
  ],
  'ai-rd': _makeDomainHabitats('ai-rd', const [
    ('紫光神经节点全息工作台', XiaoJiaHabitatMotion.circuit, '🧠', XiaoJiaAction.think, '神经网络推理中'),
    ('极客代码终端暖灯毯台', XiaoJiaHabitatMotion.shimmer, '⌨️', XiaoJiaAction.idle, '代码工位已就绪'),
  ]),
  'ai-learning': _makeDomainHabitats('ai-learning', const [
    ('极地书架学士微缩讲台', XiaoJiaHabitatMotion.breeze, '🎓', XiaoJiaAction.happy, '极地讲台开课啦'),
  ]),
  'wireless': _makeDomainHabitats('wireless', const [
    ('5G-A 毫米波绿荫基站台', XiaoJiaHabitatMotion.breeze, '📡', XiaoJiaAction.happy, '5G-A 信号满格'),
    ('翠绿射频天线微缩天台', XiaoJiaHabitatMotion.circuit, '📶', XiaoJiaAction.think, '射频频谱巡检中'),
  ]),
  'storage': _makeDomainHabitats('storage', const [
    ('闪存阵列黄金坚果仓台', XiaoJiaHabitatMotion.cushion, '💾', XiaoJiaAction.happy, '闪存坚果仓满载'),
    ('冰蓝固态盘金库微缩垫', XiaoJiaHabitatMotion.circuit, '🔐', XiaoJiaAction.think, '冷热数据校验中'),
  ]),
  'datacom': _makeDomainHabitats('datacom', const [
    ('蓝紫交换机端口跳线台', XiaoJiaHabitatMotion.circuit, '🔀', XiaoJiaAction.happy, '核心交换低时延'),
    ('彩虹光纤路由微缩码头', XiaoJiaHabitatMotion.shimmer, '🌈', XiaoJiaAction.idle, '光纤路由通畅中'),
  ]),
  'optical': _makeDomainHabitats('optical', const [
    ('彩虹光学棱镜折射台', XiaoJiaHabitatMotion.shimmer, '💎', XiaoJiaAction.happy, '光棱镜折射就绪'),
    ('晶莹海底光缆珊瑚座', XiaoJiaHabitatMotion.bubbles, '🫧', XiaoJiaAction.idle, '海底光缆稳态中'),
  ]),
  'core-net': _makeDomainHabitats('core-net', const [
    ('云朵中枢流量调度台', XiaoJiaHabitatMotion.cushion, '☁️', XiaoJiaAction.happy, '云核流量均衡中'),
    ('星际信号枢纽控制台', XiaoJiaHabitatMotion.circuit, '✦', XiaoJiaAction.think, '核心网信令巡检'),
  ]),
  'adn': _makeDomainHabitats('adn', const [
    ('智驾网络全景雷达台', XiaoJiaHabitatMotion.circuit, '🦉', XiaoJiaAction.think, '自智网络雷达扫描'),
    ('紫罗兰夜间巡检瞭望枝', XiaoJiaHabitatMotion.sparks, '🌙', XiaoJiaAction.idle, '夜间巡检零告警'),
  ]),
  'automotive': [
    const XiaoJiaHabitatSpec(
      id: 'domain.automotive.h2',
      petId: 'automotive',
      slot: 2,
      name: '迷你快充桩与赛道停机坪',
      assetPath: 'assets/agent_sandbox/habitats/automotive/h2.webp',
      motionStyle: XiaoJiaHabitatMotion.sparks,
      particleGlyph: '⚡',
      matchedAction: XiaoJiaAction.happy,
      sceneCue: '超充赛道已点亮',
    ),
  ],
  'energy': _makeDomainHabitats('energy', const [
    ('琥珀光伏板储能阳光台', XiaoJiaHabitatMotion.shimmer, '☀️', XiaoJiaAction.happy, '光伏储能满电中'),
    ('绿色液冷超充能源站', XiaoJiaHabitatMotion.breeze, '⚡', XiaoJiaAction.happy, '绿电液冷高效运行'),
  ]),
  'manufacturing': _makeDomainHabitats('manufacturing', const [
    ('精工机械臂微缩产线台', XiaoJiaHabitatMotion.circuit, '🦾', XiaoJiaAction.happy, '精工机械臂就位'),
    ('暖木精加工机床工作台', XiaoJiaHabitatMotion.sparks, '⚙️', XiaoJiaAction.think, '精密工艺巡检中'),
  ]),
  'supply-chain': _makeDomainHabitats('supply-chain', const [
    ('智慧分拣传送带栈板台', XiaoJiaHabitatMotion.breeze, '📦', XiaoJiaAction.happy, '智慧分拣高效运转'),
    ('迷你集装箱全球货运码头', XiaoJiaHabitatMotion.shimmer, '⚓', XiaoJiaAction.think, '全球货运准点调度'),
  ]),
  'quality': _makeDomainHabitats('quality', const [
    ('黄金放大镜质检档案台', XiaoJiaHabitatMotion.shimmer, '🔍', XiaoJiaAction.think, '零缺陷质检核验中'),
    ('暖灯精密天平检测台', XiaoJiaHabitatMotion.cushion, '⚖️', XiaoJiaAction.idle, '精密天平已校准'),
  ]),
  'service-software': _makeDomainHabitats('service-software', const [
    ('翡翠全栈代码极客工位台', XiaoJiaHabitatMotion.circuit, '💻', XiaoJiaAction.happy, '服务软件全栈在线'),
    ('绿光云原生终端咖啡角', XiaoJiaHabitatMotion.breeze, '☕', XiaoJiaAction.idle, '云原生咖啡角待命'),
  ]),
  'delivery': _makeDomainHabitats('delivery', const [
    ('橄榄绿全球交付工具箱台', XiaoJiaHabitatMotion.breeze, '🧰', XiaoJiaAction.happy, '一线交付装备齐备'),
    ('现场勘测蓝图沙盘台', XiaoJiaHabitatMotion.shimmer, '🗺️', XiaoJiaAction.think, '交付蓝图精准落地'),
  ]),
  'strategy': _makeDomainHabitats('strategy', const [
    ('玫瑰金航海罗盘舵轮台', XiaoJiaHabitatMotion.shimmer, '🧭', XiaoJiaAction.think, '战略罗盘定向中'),
    ('旗舰舰桥全景沙盘甲板', XiaoJiaHabitatMotion.sparks, '⚓', XiaoJiaAction.happy, '全景舰桥洞察大势'),
  ]),
  'ip': [
    const XiaoJiaHabitatSpec(
      id: 'domain.ip.h2',
      petId: 'ip',
      slot: 2,
      name: '玉玺火漆珍藏展柜台',
      assetPath: 'assets/agent_sandbox/habitats/ip/h2.webp',
      motionStyle: XiaoJiaHabitatMotion.shimmer,
      particleGlyph: '📜',
      matchedAction: XiaoJiaAction.think,
      sceneCue: '知识产权档案核验',
    ),
  ],
  'overseas': _makeDomainHabitats('overseas', const [
    ('樱花粉复古地球仪书桌台', XiaoJiaHabitatMotion.petals, '🌍', XiaoJiaAction.happy, '全球情报同步中'),
    ('欧洲古堡拱窗明信片台', XiaoJiaHabitatMotion.breeze, '✉️', XiaoJiaAction.idle, '海外研究所早茶时光'),
  ]),
};

List<XiaoJiaHabitatSpec> getDomainHabitats(AgentChannelSpec spec) =>
    domainHabitatCatalog[spec.id] ?? domainHabitatCatalog['semiconductor']!;

/// 兼容单次获取默认栖息地。
XiaoJiaHabitatSpec domainHabitatFor(AgentChannelSpec spec) =>
    getDomainHabitats(spec).first;

/// 领域子 Agent 双栖息地交替轮换器（h1 ↔ h2 每次点击/落座不重复）。
class DomainHabitatDeck {
  final Map<String, int> _cursor = {};

  XiaoJiaHabitatSpec nextFor(AgentChannelSpec spec) {
    final list = getDomainHabitats(spec);
    final idx = (_cursor[spec.id] ?? 0) % list.length;
    _cursor[spec.id] = idx + 1;
    return list[idx];
  }
}

List<XiaoJiaHabitatSpec> _makeHabitats(
  String petId,
  List<(String, XiaoJiaHabitatMotion, String, XiaoJiaAction, String)> defs,
) {
  return [
    for (var i = 0; i < defs.length; i++)
      XiaoJiaHabitatSpec(
        id: '$petId.h${i + 1}',
        petId: petId,
        slot: i + 1,
        name: defs[i].$1,
        assetPath: 'assets/xiaojia/habitats/$petId/h${i + 1}.webp',
        motionStyle: defs[i].$2,
        particleGlyph: defs[i].$3,
        matchedAction: defs[i].$4,
        sceneCue: defs[i].$5,
      ),
  ];
}

/// 8 Pets x 8 Exclusive 3D Micro-Habitats = 64 non-reusable habitats.
final Map<String, List<XiaoJiaHabitatSpec>> xiaoJiaHabitatCatalog = {
  'corgi': _makeHabitats('corgi', const [
    (
      '北欧原木软垫飘窗',
      XiaoJiaHabitatMotion.cushion,
      '🐾',
      XiaoJiaAction.happy,
      '软垫铺好啦',
    ),
    (
      '阳光野餐草垫',
      XiaoJiaHabitatMotion.breeze,
      '🌼',
      XiaoJiaAction.happy,
      '野餐草坪就位',
    ),
    ('暖橙丝绒圆狗窝', XiaoJiaHabitatMotion.cushion, '✨', XiaoJiaAction.idle, '窝进狗窝啦'),
    ('木质小狗屋门廊', XiaoJiaHabitatMotion.breeze, '🔔', XiaoJiaAction.idle, '门廊巡视中'),
    (
      '蜜糖格纹玩具毯',
      XiaoJiaHabitatMotion.breeze,
      '🐾',
      XiaoJiaAction.happy,
      '小黄鸭陪看',
    ),
    (
      '秋日公园红砖步道',
      XiaoJiaHabitatMotion.petals,
      '🍁',
      XiaoJiaAction.think,
      '红砖步道复盘',
    ),
    (
      '露营帆布暖灯甲板',
      XiaoJiaHabitatMotion.shimmer,
      '✦',
      XiaoJiaAction.think,
      '提灯照重点',
    ),
    (
      '晴空云朵木秋千',
      XiaoJiaHabitatMotion.sparks,
      '✨',
      XiaoJiaAction.happy,
      '云朵高台俯瞰',
    ),
  ]),
  'panda': _makeHabitats('panda', const [
    (
      '竹篱青苔苹果草坪',
      XiaoJiaHabitatMotion.breeze,
      '🍃',
      XiaoJiaAction.happy,
      '竹林草坪啃苹果',
    ),
    (
      '溪畔鹅卵石竹泉台',
      XiaoJiaHabitatMotion.shimmer,
      '💧',
      XiaoJiaAction.idle,
      '竹泉边静读',
    ),
    (
      '手工藤编大竹篮窝',
      XiaoJiaHabitatMotion.cushion,
      '🍃',
      XiaoJiaAction.happy,
      '竹篮软窝坐稳',
    ),
    (
      '暖木独木桥竹笋台',
      XiaoJiaHabitatMotion.breeze,
      '🌱',
      XiaoJiaAction.idle,
      '独木桥歇脚',
    ),
    (
      '国风青瓦小亭檐',
      XiaoJiaHabitatMotion.shimmer,
      '🏮',
      XiaoJiaAction.think,
      '亭檐下细看',
    ),
    (
      '丰收果园红苹果箱',
      XiaoJiaHabitatMotion.petals,
      '🍎',
      XiaoJiaAction.happy,
      '红苹果满筐',
    ),
    (
      '雪松冬日暖绒茶垫',
      XiaoJiaHabitatMotion.shimmer,
      '❄️',
      XiaoJiaAction.think,
      '热茶配干货',
    ),
    (
      '晨雾山石苔藓观景台',
      XiaoJiaHabitatMotion.breeze,
      '🍃',
      XiaoJiaAction.think,
      '晨雾观大盘',
    ),
  ]),
  'cat': _makeHabitats('cat', const [
    (
      '麻花针织流苏飘窗毯',
      XiaoJiaHabitatMotion.breeze,
      '🎾',
      XiaoJiaAction.happy,
      '软毯拍网球',
    ),
    (
      '剑麻猫抓柱羽毛台',
      XiaoJiaHabitatMotion.breeze,
      '🪶',
      XiaoJiaAction.happy,
      '抓柱雷达锁定',
    ),
    (
      '复古藤编薰衣草猫窝',
      XiaoJiaHabitatMotion.petals,
      '💜',
      XiaoJiaAction.idle,
      '薰衣草窝打盹',
    ),
    (
      '日落木窗台小鱼干碟',
      XiaoJiaHabitatMotion.shimmer,
      '🐟',
      XiaoJiaAction.happy,
      '小鱼干加餐',
    ),
    (
      '瓦楞纸猫抓小沙发',
      XiaoJiaHabitatMotion.cushion,
      '🧶',
      XiaoJiaAction.idle,
      '猫抓沙发巡视',
    ),
    (
      '星空天鹅绒弯月灯垫',
      XiaoJiaHabitatMotion.sparks,
      '🌙',
      XiaoJiaAction.think,
      '月灯下细查',
    ),
    (
      '法式雕花阳台铁艺架',
      XiaoJiaHabitatMotion.petals,
      '🌸',
      XiaoJiaAction.idle,
      '阳台吹风看帖',
    ),
    (
      '精装书堆暖光台灯角',
      XiaoJiaHabitatMotion.shimmer,
      '✨',
      XiaoJiaAction.think,
      '书桌台灯研读',
    ),
  ]),
  'box_pura': _makeHabitats('box_pura', const [
    (
      '实木货运栈板红蜡封',
      XiaoJiaHabitatMotion.breeze,
      '📦',
      XiaoJiaAction.happy,
      '木栈板拆箱',
    ),
    (
      '滚轮传送带迷你驿站',
      XiaoJiaHabitatMotion.circuit,
      '⚡',
      XiaoJiaAction.think,
      '扫码核验中',
    ),
    (
      '瓦楞纸封箱工作台',
      XiaoJiaHabitatMotion.breeze,
      '✂️',
      XiaoJiaAction.happy,
      '打包干货中',
    ),
    (
      '港口集装箱微缩顶棚',
      XiaoJiaHabitatMotion.shimmer,
      '⚓',
      XiaoJiaAction.think,
      '集装箱瞭望',
    ),
    (
      '铝制手推车货板',
      XiaoJiaHabitatMotion.shimmer,
      '📋',
      XiaoJiaAction.think,
      '面单核对完毕',
    ),
    (
      '复古绿铁邮政信箱顶',
      XiaoJiaHabitatMotion.breeze,
      '✉️',
      XiaoJiaAction.happy,
      '航空速递重点',
    ),
    (
      '气泡膜充气软垫台',
      XiaoJiaHabitatMotion.cushion,
      '🫧',
      XiaoJiaAction.happy,
      '气泡垫防震护航',
    ),
    (
      '无人配送小车停机坪',
      XiaoJiaHabitatMotion.circuit,
      '✦',
      XiaoJiaAction.think,
      '停机坪精准投递',
    ),
  ]),
  'pineapple': _makeHabitats('pineapple', const [
    (
      '热带暖沙贝壳小椰坪',
      XiaoJiaHabitatMotion.breeze,
      '🐚',
      XiaoJiaAction.happy,
      '暖沙海滩蹦跳',
    ),
    (
      '冲浪板沙滩遮阳伞台',
      XiaoJiaHabitatMotion.breeze,
      '🏖️',
      XiaoJiaAction.happy,
      '冲浪板追热点',
    ),
    (
      '冰镇果冻泳池浮排',
      XiaoJiaHabitatMotion.bubbles,
      '🫧',
      XiaoJiaAction.happy,
      '浮排气泡满格',
    ),
    (
      '热带水果木摊果汁台',
      XiaoJiaHabitatMotion.shimmer,
      '🍍',
      XiaoJiaAction.happy,
      '鲜榨干货来啦',
    ),
    (
      '珊瑚礁玻璃浅水台',
      XiaoJiaHabitatMotion.shimmer,
      '⭐',
      XiaoJiaAction.think,
      '透视珊瑚细节',
    ),
    (
      '棕榈树荫吊床鸡蛋花',
      XiaoJiaHabitatMotion.petals,
      '🌼',
      XiaoJiaAction.idle,
      '吊床悠闲导读',
    ),
    (
      '彩石海滨栈道小灯塔',
      XiaoJiaHabitatMotion.shimmer,
      '✨',
      XiaoJiaAction.think,
      '灯塔指明重点',
    ),
    (
      '龟背竹巨叶露珠露台',
      XiaoJiaHabitatMotion.bubbles,
      '💧',
      XiaoJiaAction.happy,
      '雨林叶露清新',
    ),
  ]),
  'mint_mate': _makeHabitats('mint_mate', const [
    (
      '四叶草晨露星光绒坪',
      XiaoJiaHabitatMotion.sparks,
      '✨',
      XiaoJiaAction.happy,
      '星光四叶草坪',
    ),
    (
      '薄荷蘑菇树桩萤火台',
      XiaoJiaHabitatMotion.sparks,
      '✦',
      XiaoJiaAction.happy,
      '萤火树桩发现',
    ),
    (
      '晨露玻璃微景生态盖',
      XiaoJiaHabitatMotion.shimmer,
      '💧',
      XiaoJiaAction.think,
      '生态缸细观',
    ),
    (
      '蓝白运动跑道黄星台',
      XiaoJiaHabitatMotion.breeze,
      '⭐',
      XiaoJiaAction.happy,
      '跑道冲刺热帖',
    ),
    (
      '浅薄荷风铃水滴木檐',
      XiaoJiaHabitatMotion.breeze,
      '💧',
      XiaoJiaAction.idle,
      '风铃轻响提示',
    ),
    (
      '编织野餐草帽雏菊台',
      XiaoJiaHabitatMotion.petals,
      '🌼',
      XiaoJiaAction.happy,
      '雏菊花环导读',
    ),
    (
      '森系苔藓窗台浇水壶',
      XiaoJiaHabitatMotion.breeze,
      '🌱',
      XiaoJiaAction.idle,
      '苔藓窗台慢读',
    ),
    (
      '薄荷泡泡云星星糖台',
      XiaoJiaHabitatMotion.bubbles,
      '🫧',
      XiaoJiaAction.happy,
      '星星糖灵感来啦',
    ),
  ]),
  'geek_pura': _makeHabitats('geek_pura', const [
    (
      'Apple 液态玻璃芯片台',
      XiaoJiaHabitatMotion.circuit,
      '✦',
      XiaoJiaAction.think,
      '芯片台扫描完毕',
    ),
    (
      '透明机械键盘键帽台',
      XiaoJiaHabitatMotion.circuit,
      '⚡',
      XiaoJiaAction.happy,
      '键帽敲出结论',
    ),
    (
      '碳纤维晶圆光波台',
      XiaoJiaHabitatMotion.circuit,
      '✦',
      XiaoJiaAction.think,
      '晶圆级指标拆解',
    ),
    (
      '铝制微服务器机柜顶',
      XiaoJiaHabitatMotion.circuit,
      '•',
      XiaoJiaAction.think,
      '节点状态巡检',
    ),
    (
      '蓝宝石光学棱镜台',
      XiaoJiaHabitatMotion.shimmer,
      '✨',
      XiaoJiaAction.think,
      '棱镜折射洞察',
    ),
    (
      '钛金属航天轨道甲板',
      XiaoJiaHabitatMotion.sparks,
      '✦',
      XiaoJiaAction.happy,
      '轨道雷达锁定',
    ),
    (
      '暗蓝全息网格晶体座',
      XiaoJiaHabitatMotion.circuit,
      '✦',
      XiaoJiaAction.think,
      '全息建模完毕',
    ),
    (
      '黑胡桃 MagSafe 拓展坞',
      XiaoJiaHabitatMotion.shimmer,
      '⚡',
      XiaoJiaAction.idle,
      '桌面坞高效直连',
    ),
  ]),
  'cream_mate': _makeHabitats('cream_mate', const [
    (
      '奶油蕾丝珍珠云朵枕',
      XiaoJiaHabitatMotion.cushion,
      '🌸',
      XiaoJiaAction.idle,
      '云朵枕软萌陪读',
    ),
    (
      '法式马卡龙陶瓷茶盘',
      XiaoJiaHabitatMotion.shimmer,
      '🎀',
      XiaoJiaAction.happy,
      '下午茶配干货',
    ),
    (
      '樱花粉天鹅绒梳妆凳',
      XiaoJiaHabitatMotion.petals,
      '🌸',
      XiaoJiaAction.idle,
      '丝绒凳温柔解读',
    ),
    (
      '奶油羊羔毛香薰蜡烛垫',
      XiaoJiaHabitatMotion.shimmer,
      '✨',
      XiaoJiaAction.idle,
      '暖烛柔光伴读',
    ),
    (
      '蕾丝花边水彩画架台',
      XiaoJiaHabitatMotion.sparks,
      '⭐',
      XiaoJiaAction.happy,
      '调色盘提炼灵感',
    ),
    (
      '糖果针织毛线篮丝带',
      XiaoJiaHabitatMotion.cushion,
      '🎀',
      XiaoJiaAction.happy,
      '针织篮收好重点',
    ),
    (
      '梦幻陶瓷浴缸珠光泡台',
      XiaoJiaHabitatMotion.bubbles,
      '🫧',
      XiaoJiaAction.happy,
      '珠光泡泡好轻盈',
    ),
    (
      '柔粉羽毛云端秋千台',
      XiaoJiaHabitatMotion.sparks,
      '✨',
      XiaoJiaAction.happy,
      '云端秋千轻飘飘',
    ),
  ]),
};

List<XiaoJiaHabitatSpec> getXiaoJiaHabitats(String petId) =>
    xiaoJiaHabitatCatalog[petId] ?? xiaoJiaHabitatCatalog['corgi']!;

/// Non-repeating exclusive deck rotator for each pet's 8 habitats.
class XiaoJiaHabitatDeck {
  final Map<String, List<int>> _queues = {};
  final Map<String, String> _lastIds = {};

  XiaoJiaHabitatSpec nextFor(String petId) {
    final list = getXiaoJiaHabitats(petId);
    var queue = _queues[petId];
    if (queue == null || queue.isEmpty) {
      queue = List<int>.generate(list.length, (i) => i);
      final lastId = _lastIds[petId];
      if (lastId != null &&
          list[queue.first].id == lastId &&
          queue.length > 1) {
        queue.add(queue.removeAt(0));
      }
      _queues[petId] = queue;
    }
    final idx = queue.removeAt(0);
    final picked = list[idx];
    _lastIds[petId] = picked.id;
    return picked;
  }

  void reset([String? petId]) {
    if (petId != null) {
      _queues.remove(petId);
      _lastIds.remove(petId);
    } else {
      _queues.clear();
      _lastIds.clear();
    }
  }
}

/// Localized 3D Micro-Habitat Stage rendered right under the pet's paws
/// straddling the card's top rim — zero whole-card border pollution!
class XiaoJiaHabitatStage extends StatefulWidget {
  const XiaoJiaHabitatStage({
    super.key,
    required this.habitat,
    required this.visible,
    this.width = 138,
    this.height = 66,
  });

  final XiaoJiaHabitatSpec? habitat;
  final bool visible;
  final double width;
  final double height;

  @override
  State<XiaoJiaHabitatStage> createState() => _XiaoJiaHabitatStageState();
}

class _XiaoJiaHabitatStageState extends State<XiaoJiaHabitatStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambient;

  @override
  void initState() {
    super.initState();
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
    if (!_isHabitatWidgetTest) {
      _ambient.repeat();
    }
  }

  @override
  void dispose() {
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce =
        LiquidGlassScope.shouldReduceMotion(context) || _isHabitatWidgetTest;
    final hab = widget.habitat;

    return IgnorePointer(
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: AnimatedSwitcher(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 340),
          reverseDuration: reduce
              ? Duration.zero
              : const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutBack,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: (child, anim) {
            return FadeTransition(
              opacity: anim,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.72, end: 1.0).animate(anim),
                alignment: Alignment.bottomCenter,
                child: child,
              ),
            );
          },
          child: (widget.visible && hab != null)
              ? _buildDiorama(hab, reduce)
              : const SizedBox.shrink(key: ValueKey('hab.empty')),
        ),
      ),
    );
  }

  Widget _buildDiorama(XiaoJiaHabitatSpec hab, bool reduce) {
    final img = Image.asset(
      hab.assetPath,
      width: widget.width - 4,
      height: widget.height,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );

    if (reduce) {
      return Stack(
        key: ValueKey('hab.${hab.id}'),
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [_contactShadow(), img],
      );
    }

    return AnimatedBuilder(
      key: ValueKey('hab.${hab.id}'),
      animation: _ambient,
      builder: (_, child) {
        final t = _ambient.value;
        final wave = math.sin(t * math.pi * 2);
        final pulse = (math.sin(t * math.pi * 2) + 1) * 0.5;
        final drift = (t + 0.15) % 1.0;

        Matrix4 transform = Matrix4.identity();
        switch (hab.motionStyle) {
          case XiaoJiaHabitatMotion.cushion:
            transform = Matrix4.diagonal3Values(
              1.0 + 0.016 * wave,
              1.0 - 0.014 * wave,
              1.0,
            );
          case XiaoJiaHabitatMotion.shimmer:
          case XiaoJiaHabitatMotion.circuit:
            transform = Matrix4.translationValues(0, -1.6 * pulse, 0);
          case XiaoJiaHabitatMotion.breeze:
          case XiaoJiaHabitatMotion.petals:
          case XiaoJiaHabitatMotion.sparks:
          case XiaoJiaHabitatMotion.bubbles:
            transform = Matrix4.identity()
              ..setEntry(0, 1, 0.022 * wave)
              ..scaleByDouble(1.0, 1.0 + 0.014 * pulse, 1.0, 1.0);
        }

        final showParticle =
            hab.motionStyle == XiaoJiaHabitatMotion.breeze ||
            hab.motionStyle == XiaoJiaHabitatMotion.petals ||
            hab.motionStyle == XiaoJiaHabitatMotion.sparks ||
            hab.motionStyle == XiaoJiaHabitatMotion.bubbles;

        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            _contactShadow(),
            Transform(
              alignment: Alignment.bottomCenter,
              transform: transform,
              child: child,
            ),
            if (hab.motionStyle == XiaoJiaHabitatMotion.circuit)
              Positioned(
                bottom: 14,
                child: Opacity(
                  opacity: 0.25 + 0.55 * pulse,
                  child: Transform.translate(
                    offset: Offset(18 * wave, 0),
                    child: Container(
                      width: 66,
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0x00007AFF),
                            Color(0x70007AFF),
                            Color(0x00007AFF),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (hab.motionStyle == XiaoJiaHabitatMotion.shimmer)
              Positioned(
                bottom: 18,
                child: Opacity(
                  opacity: 0.2 + 0.55 * pulse,
                  child: Container(
                    width: 44,
                    height: 12,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: const RadialGradient(
                        colors: [Color(0xCCFFFFFF), Color(0x00FFFFFF)],
                      ),
                    ),
                  ),
                ),
              ),
            if (showParticle)
              Positioned(
                right: 12,
                bottom: 24 + drift * 22,
                child: Opacity(
                  opacity: (math.sin(drift * math.pi)).clamp(0.0, 0.9),
                  child: Transform.translate(
                    offset: Offset(math.sin(drift * math.pi * 2) * 5, 0),
                    child: Text(
                      hab.particleGlyph,
                      style: const TextStyle(
                        fontSize: 11,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
      child: img,
    );
  }

  Widget _contactShadow() {
    return Positioned(
      bottom: 2,
      child: Container(
        width: widget.width * 0.72,
        height: 10,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: RadialGradient(
            colors: [
              Colors.black.withValues(alpha: 0.18),
              Colors.black.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cute pet personality metadata (voice lines, macaron theme, badge, CTA)
/// shared across all 8 transparent 3D characters + Liquid Crystal Orb.
@immutable
class XiaoJiaPetPersona {
  const XiaoJiaPetPersona({
    required this.id,
    required this.badge,
    required this.ctaLabel,
    required this.accentColor,
    required this.softBg,
    required this.playLines,
    required this.floorLines,
    required this.peekLines,
    required this.cardPrefix,
  });

  final String id;
  final String badge;
  final String ctaLabel;
  final Color accentColor;
  final Color softBg;
  final List<String> playLines;
  final List<String> floorLines;
  final List<String> peekLines;
  final String cardPrefix;

  String onCardLine(String cardTitle) {
    final short = cardTitle.length > 14
        ? '${cardTitle.substring(0, 14)}…'
        : cardTitle;
    return '$cardPrefix「$short」，要一起看看吗？';
  }

  /// Purposeful content spotlight introduction combining habitat scene cue
  /// with the actual card's real title/summary!
  String buildGuidedIntro({
    required String cardTitle,
    String? summary,
    XiaoJiaHabitatSpec? habitat,
  }) {
    final cue = habitat != null ? '${habitat.sceneCue}·' : '$cardPrefix ';
    final cleanSummary = summary?.trim() ?? '';
    if (cleanSummary.isNotEmpty) {
      final clip = cleanSummary.length > 34
          ? '${cleanSummary.substring(0, 34)}…'
          : cleanSummary;
      return '$cue$clip';
    }
    final shortTitle = cardTitle.length > 20
        ? '${cardTitle.substring(0, 20)}…'
        : cardTitle;
    return '$cue重点看《$shortTitle》';
  }

  String promptForCard(String cardTitle, {String? summary}) {
    final ctx = (summary != null && summary.trim().isNotEmpty)
        ? '（摘录：${summary.trim()}）'
        : '';
    return '帮我结合《$cardTitle》$ctx的核心内容或指标，提炼 3 点精华与建议';
  }

  static XiaoJiaPetPersona byId(String id) => _map[id] ?? _map['corgi']!;

  static const Map<String, XiaoJiaPetPersona> _map = {
    'corgi': XiaoJiaPetPersona(
      id: 'corgi',
      badge: '🐾',
      ctaLabel: '摸头深挖',
      accentColor: Color(0xFFFF9500),
      softBg: Color(0xF7FFFAF2),
      playLines: ['汪呜～刚叼住大骨头，带你去下一条高热内容！', '哒哒哒～本汪发现一条超有料的帖子！'],
      floorLines: ['汪！本汪刚巡完 28 频道，点我听重点早报～', '本汪叼来一条新动态，要听汇报吗？'],
      peekLines: ['这屏重点都讲完啦，往下滑我再跳出来陪你汪～', '扒在边边等你翻页，点我立刻挑下一条！'],
      cardPrefix: '汪！快看',
    ),
    'panda': XiaoJiaPetPersona(
      id: 'panda',
      badge: '🍎',
      ctaLabel: '找团子拆解',
      accentColor: Color(0xFF34C759),
      softBg: Color(0xF7F4FDF6),
      playLines: ['咔嚓啃口红苹果🍎… 带你去看下一条干货～', '慢悠悠四脚爬过去给你划重点～'],
      floorLines: ['抱好竹篮坐稳啦，随时喊团子拆长文～', '慢慢看别太累，团子帮你挑重点哦。'],
      peekLines: ['本屏重点划完啦，滑动页面团子再出来陪你🍎'],
      cardPrefix: '咔嚓🍎',
    ),
    'cat': XiaoJiaPetPersona(
      id: 'cat',
      badge: '🎾',
      ctaLabel: '叫米粒细查',
      accentColor: Color(0xFF7B61FF),
      softBg: Color(0xF7F8F5FF),
      playLines: ['喵呜～顺手帮你锁定下一条硬核热帖🎾！', '才不是特意跳去提醒你呢喵～'],
      floorLines: ['舔舔爪子… 要不要本喵帮你做多帖对比？', '喵～收藏夹里的硬核文章该复活啦！'],
      peekLines: ['猫耳雷达休眠中… 往下滑本喵立刻帮你扫新帖～'],
      cardPrefix: '喵～锁定',
    ),
    'box_pura': XiaoJiaPetPersona(
      id: 'box_pura',
      badge: '📦',
      ctaLabel: '开箱细看',
      accentColor: Color(0xFFB8763C),
      softBg: Color(0xF7FFF9F2),
      playLines: ['[开箱啦📦] 马上投递下一条高价值干货～', '纸箱已起跳，带你拆解重点内容！'],
      floorLines: ['纸箱已摆正，随时开箱出对比表和周报。'],
      peekLines: ['本屏速递已完成📦 滑出新内容我再来派送～'],
      cardPrefix: '📦 速递',
    ),
    'pineapple': XiaoJiaPetPersona(
      id: 'pineapple',
      badge: '🍍',
      ctaLabel: '一起细聊',
      accentColor: Color(0xFFFF8A3D),
      softBg: Color(0xF7FFFAF3),
      playLines: ['嘣叽！Q 弹起跳去下一条热榜啦🍍！', '果冻能量满格，马上为你导读新亮点！'],
      floorLines: ['菠萝果冻能量满满，点我一起看精选～'],
      peekLines: ['露个小叶冠歇会🍍 往下滑我再蹦出来！'],
      cardPrefix: '嘣叽🍍',
    ),
    'mint_mate': XiaoJiaPetPersona(
      id: 'mint_mate',
      badge: '✨',
      ctaLabel: '收下灵感',
      accentColor: Color(0xFF2FA47F),
      softBg: Color(0xF7F3FDF9),
      playLines: ['咻～抖抖薄荷毛，带你捕获下一颗灵感星✨！', '踩着小蓝鞋哒哒跑去下一条热帖啦～'],
      floorLines: ['毛绒绒待机中✨ 点我开启 3 分钟早报～'],
      peekLines: ['这一屏灵感收齐啦✨ 往下滑继续寻宝～'],
      cardPrefix: '✨ 发现',
    ),
    'geek_pura': XiaoJiaPetPersona(
      id: 'geek_pura',
      badge: '👓',
      ctaLabel: '架构拆解',
      accentColor: Color(0xFF007AFF),
      softBg: Color(0xF7F3F8FF),
      playLines: ['扶扶圆框眼镜👓 正在切换至下一个高价值节点！', '</> 发现关键架构结论，马上跳转～'],
      floorLines: ['极客模式在线👓 擅长万卡架构对比与归因。'],
      peekLines: ['当前视口扫描完成👓 滚动后自动续扫…'],
      cardPrefix: '👓 扫描',
    ),
    'cream_mate': XiaoJiaPetPersona(
      id: 'cream_mate',
      badge: '🌸',
      ctaLabel: '温柔细读',
      accentColor: Color(0xFFFF6B8B),
      softBg: Color(0xF7FFF5F8),
      playLines: ['Wink～陪你轻飘飘跳去下一篇好文哦🌸', '晃晃粉红小皮鞋，带你发现新灵感啦～'],
      floorLines: ['奶呼呼地坐在角落等你🌸 一起看早报吧～'],
      peekLines: ['在边边乖乖歇息🌸 滑动页面我就回来陪你～'],
      cardPrefix: '🌸 推荐',
    ),
    'crystal': XiaoJiaPetPersona(
      id: 'crystal',
      badge: '✦',
      ctaLabel: '进入小稼',
      accentColor: Color(0xFF007AFF),
      softBg: Color(0xF5FFFFFF),
      playLines: ['小稼液态晶球已就绪，随时响应提问。'],
      floorLines: ['小稼在线，点我查看今日社区与运营简报。'],
      peekLines: ['小稼在侧边候命，随时唤醒。'],
      cardPrefix: '✦ 聚焦',
    ),
  };
}

enum XiaoJiaAnchorKind { card, dock }

class XiaoJiaAnchorEntry {
  XiaoJiaAnchorEntry({
    required this.id,
    required this.label,
    required this.kind,
    required this.key,
    this.summary,
    this.priority = 10,
  });

  final String id;
  final String label;
  final XiaoJiaAnchorKind kind;
  final GlobalKey key;
  final String? summary;
  final int priority;
}

class XiaoJiaResolvedAnchor {
  const XiaoJiaResolvedAnchor({
    required this.id,
    required this.label,
    required this.kind,
    required this.rect,
    this.summary,
    this.priority = 10,
  });

  final String id;
  final String label;
  final XiaoJiaAnchorKind kind;
  final Rect rect;
  final String? summary;
  final int priority;
}

/// Global room registry allowing UI cards & bottom dock to host localized
/// 3D micro-habitats with subtle landing squish (zero whole-card recoloring!).
class XiaoJiaPerchRegistry extends ChangeNotifier {
  XiaoJiaPerchRegistry._();
  static final XiaoJiaPerchRegistry instance = XiaoJiaPerchRegistry._();

  final Map<String, XiaoJiaAnchorEntry> _entries = {};
  String? _perchedId;
  Color _perchColor = const Color(0xFFFF9500);
  int _landTick = 0;

  String? get perchedId => _perchedId;
  Color get perchColor => _perchColor;
  int get landTick => _landTick;

  void register(XiaoJiaAnchorEntry entry) {
    _entries[entry.id] = entry;
  }

  void unregister(String id) {
    _entries.remove(id);
    if (_perchedId == id) {
      _perchedId = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifyListeners();
      });
    }
  }

  void setPerched(String? id, {Color? accentColor}) {
    if (accentColor != null) _perchColor = accentColor;
    if (_perchedId == id && id == null) return;
    _perchedId = id;
    if (id != null) _landTick++;
    notifyListeners();
  }

  List<XiaoJiaResolvedAnchor> visibleAnchors(
    Size screenSize,
    EdgeInsets padding,
  ) {
    final result = <XiaoJiaResolvedAnchor>[];
    for (final entry in _entries.values) {
      final ctx = entry.key.currentContext;
      if (ctx == null) continue;
      final ro = ctx.findRenderObject();
      if (ro is! RenderBox || !ro.attached || !ro.hasSize) continue;
      final topLeft = ro.localToGlobal(Offset.zero);
      final rect = topLeft & ro.size;
      if (rect.width < 120 || rect.height < 42) continue;
      if (rect.top < padding.top + 108 ||
          rect.top > screenSize.height - padding.bottom - 56) {
        continue;
      }
      if (rect.left < -10 || rect.right > screenSize.width + 10) continue;
      result.add(
        XiaoJiaResolvedAnchor(
          id: entry.id,
          label: entry.label,
          kind: entry.kind,
          rect: rect,
          summary: entry.summary,
          priority: entry.priority,
        ),
      );
    }
    return result;
  }

  XiaoJiaResolvedAnchor? resolveById(String id) {
    final entry = _entries[id];
    if (entry == null) return null;
    final ctx = entry.key.currentContext;
    if (ctx == null) return null;
    final ro = ctx.findRenderObject();
    if (ro is! RenderBox || !ro.attached || !ro.hasSize) return null;
    final rect = ro.localToGlobal(Offset.zero) & ro.size;
    return XiaoJiaResolvedAnchor(
      id: entry.id,
      label: entry.label,
      kind: entry.kind,
      rect: rect,
      summary: entry.summary,
      priority: entry.priority,
    );
  }
}

/// Wraps any card or bar so XiaoJia can leap onto its top edge with subtle
/// 2.2px cushioned landing squish while keeping the card 100% pure Apple white!
class XiaoJiaPerchable extends StatefulWidget {
  const XiaoJiaPerchable({
    super.key,
    required this.id,
    required this.label,
    required this.child,
    this.summary,
    this.priority = 10,
    this.kind = XiaoJiaAnchorKind.card,
    this.radius = 20,
  });

  final String id;
  final String label;
  final Widget child;
  final String? summary;
  final int priority;
  final XiaoJiaAnchorKind kind;
  final double radius;

  @override
  State<XiaoJiaPerchable> createState() => _XiaoJiaPerchableState();
}

class _XiaoJiaPerchableState extends State<XiaoJiaPerchable> {
  final GlobalKey _anchorKey = GlobalKey();
  int _lastTick = -1;
  bool _squishing = false;
  Timer? _squishTimer;

  void _syncRegistration() {
    XiaoJiaPerchRegistry.instance.register(
      XiaoJiaAnchorEntry(
        id: widget.id,
        label: widget.label,
        kind: widget.kind,
        key: _anchorKey,
        summary: widget.summary,
        priority: widget.priority,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _syncRegistration();
    XiaoJiaPerchRegistry.instance.addListener(_onRegistryChanged);
  }

  @override
  void didUpdateWidget(covariant XiaoJiaPerchable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      XiaoJiaPerchRegistry.instance.unregister(oldWidget.id);
    }
    _syncRegistration();
  }

  void _onRegistryChanged() {
    final reg = XiaoJiaPerchRegistry.instance;
    if (reg.perchedId == widget.id && reg.landTick != _lastTick) {
      _lastTick = reg.landTick;
      _squishTimer?.cancel();
      if (mounted) {
        setState(() => _squishing = true);
        _squishTimer = Timer(const Duration(milliseconds: 220), () {
          if (mounted) setState(() => _squishing = false);
        });
      }
    }
  }

  @override
  void dispose() {
    _squishTimer?.cancel();
    XiaoJiaPerchRegistry.instance.removeListener(_onRegistryChanged);
    XiaoJiaPerchRegistry.instance.unregister(widget.id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: XiaoJiaPerchRegistry.instance,
      builder: (context, child) {
        // Zero whole-card glow/recoloring: keep card 100% pure Apple white,
        // only subtle 2.2px physical cushioned landing squish.
        return KeyedSubtree(
          key: _anchorKey,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutBack,
            transform: Matrix4.translationValues(0, _squishing ? 2.2 : 0, 0),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
