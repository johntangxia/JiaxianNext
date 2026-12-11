/**
 * 稼先多智能体名册：小稼（总 Agent）+ 26 个频道子 Agent（23 领域频道 + 热点/视频/直播）。
 * 子 Agent 直接使用频道名，形象为职责化身 3D 高清卡通吉祥物（/agent-sandbox/mascots/<id>.webp）。
 * 子 Agent 只在多智能体协同沙盘（/agent-sandbox）中出现。
 */

export const XIAOJIA_ID = 'xiaojia' as const;

export type DistrictId = 'ict' | 'cloud-ai' | 'device-auto' | 'media' | 'energy-mfg' | 'service' | 'research';

export interface District {
  id: DistrictId;
  label: string;
  /** 对应的华为练秋湖研发中心街区 */
  lianqiuZone: string;
  stationId: string;
  tint: string;
}

export const DISTRICTS: readonly District[] = [
  { id: 'ict', label: 'ICT 基础设施', lianqiuZone: 'G 区城市街区', stationId: 'station-g', tint: '#e6f0ff' },
  { id: 'cloud-ai', label: '云与 AI', lianqiuZone: 'D 区城市大学院落', stationId: 'station-d', tint: '#efe9ff' },
  { id: 'device-auto', label: '终端与汽车', lianqiuZone: 'F 区广场小镇', stationId: 'station-f', tint: '#e5f7f4' },
  { id: 'media', label: '内容传播中心', lianqiuZone: 'H 区演播广场', stationId: 'station-h', tint: '#ffeaf3' },
  { id: 'energy-mfg', label: '能源与制造', lianqiuZone: 'E 区森林小镇', stationId: 'station-e', tint: '#fff3e2' },
  { id: 'service', label: '服务与交付', lianqiuZone: 'C 区城市经典轴线', stationId: 'station-c', tint: '#e9f6e6' },
  { id: 'research', label: '战略与研究', lianqiuZone: 'A 区山顶聚落', stationId: 'station-a', tint: '#fbeaf1' },
];

/** 24×24 线性图标路径（作为卡通图加载前的兜底）。 */
export const AGENT_ICONS = {
  hub: 'M12 3v3M12 18v3M3 12h3M18 12h3M6 6l2 2M16 16l2 2M6 18l2-2M16 8l2-2M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6',
  cpu: 'M7 7h10v10H7zM10 10h4v4h-4zM9 3v4M15 3v4M9 17v4M15 17v4M3 9h4M3 15h4M17 9h4M17 15h4',
  phone: 'M8 3h8a1 1 0 0 1 1 1v16a1 1 0 0 1-1 1H8a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1zM11 18h2',
  antenna: 'M12 12v9M9 21h6M12 12a1.5 1.5 0 1 0 0-.01M8 8a5.5 5.5 0 0 0 0 8M16 8a5.5 5.5 0 0 1 0 8M5 5a10 10 0 0 0 0 14M19 5a10 10 0 0 1 0 14',
  coreNet: 'M12 4a2 2 0 1 0 0 .01M5 17a2 2 0 1 0 0 .01M19 17a2 2 0 1 0 0 .01M12 6v5M12 11l-6 5M12 11l6 5M7 17h10',
  database: 'M5 6c0-1.7 3.1-3 7-3s7 1.3 7 3-3.1 3-7 3-7-1.3-7-3zM5 6v12c0 1.7 3.1 3 7 3s7-1.3 7-3V6M5 12c0 1.7 3.1 3 7 3s7-1.3 7-3',
  chip: 'M6 6h12v12H6zM9 9h6v6H9zM4 9h2M4 15h2M18 9h2M18 15h2M9 4v2M15 4v2M9 18v2M15 18v2',
  router: 'M3 14h18v5H3zM7 16.5h.01M11 16.5h.01M8 10a6 6 0 0 1 8 0M5.5 7.5a9.5 9.5 0 0 1 13 0M12 14v-2',
  fiber: 'M3 8c3 0 3 4 6 4s3-4 6-4 3 4 6 4M3 15c3 0 3 4 6 4s3-4 6-4 3 4 6 4',
  cloud: 'M7 18h10a4 4 0 0 0 .5-8A6 6 0 0 0 6 9.5 4.3 4.3 0 0 0 7 18z',
  autoNet: 'M12 3l7 4v6c0 4-3 7-7 8-4-1-7-4-7-8V7zM9 12l2 2 4-4',
  sparkle: 'M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8zM19 16l.7 2 2 .7-2 .7-.7 2-.7-2-2-.7 2-.7z',
  cap: 'M2 9l10-5 10 5-10 5zM6 11v5c0 1.5 2.7 3 6 3s6-1.5 6-3v-5M22 9v6',
  car: 'M5 16h14M6 16l1.5-5h9L18 16M5 16v3h2v-2M19 16v3h-2v-2M8 13.5h.01M16 13.5h.01M7.5 11L9 7h6l1.5 4',
  bolt: 'M13 2L5 14h6l-1 8 8-12h-6z',
  code: 'M8 8l-4 4 4 4M16 8l4 4-4 4M13.5 6l-3 12',
  truck: 'M3 6h11v10H3zM14 10h4l3 3v3h-7M7 18a1.5 1.5 0 1 0 0-.01M17 18a1.5 1.5 0 1 0 0-.01',
  compass: 'M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M15.5 8.5l-2 5-5 2 2-5z',
  boxes: 'M3 13h8v8H3zM13 13h8v8h-8zM8 3h8v8H8z',
  factory: 'M3 21V10l6 4V10l6 4V6h3l1 15zM3 21h18',
  shield: 'M12 3l8 3v6c0 4.5-3.4 8-8 9-4.6-1-8-4.5-8-9V6zM12 8v4M12 15.5h.01',
  badge: 'M12 3l2.4 1.8 3 .2.9 2.8 2.2 2-.9 2.9.9 2.8-2.2 2-.9 2.8-3 .2L12 21l-2.4-1.5-3-.2-.9-2.8-2.2-2 .9-2.8-.9-2.9 2.2-2 .9-2.8 3-.2zM9 12l2 2 4-4',
  flask: 'M9 3h6M10 3v6l-5 9a2 2 0 0 0 1.8 3h10.4a2 2 0 0 0 1.8-3l-5-9V3M7.5 15h9',
  globe: 'M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M3 12h18M12 3c2.5 2.5 3.5 5.5 3.5 9s-1 6.5-3.5 9M12 3c-2.5 2.5-3.5 5.5-3.5 9s1 6.5 3.5 9',
  flame: 'M12 2c2 3.5 6 6.2 6 11a6 6 0 1 1-12 0c0-2.5 1.2-4.6 2.5-6.2.3 1.8 1.5 2.7 2.5 2.7C10.5 6.8 11 4.4 12 2z',
  video: 'M3 7h12a2 2 0 0 1 2 2v6a2 2 0 0 1-2 2H3a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2zm14 3.5L22 7v10l-5-3.5z',
  radio: 'M12 12a2 2 0 1 0 0 .01M8.5 8.5a5 5 0 0 0 0 7M15.5 8.5a5 5 0 0 1 0 7M5.5 5.5a9.2 9.2 0 0 0 0 13M18.5 5.5a9.2 9.2 0 0 1 0 13',
} as const;

export type AgentIcon = keyof typeof AGENT_ICONS;

export interface ChannelAgent {
  /** 与社区频道 key 一致 */
  id: string;
  /** 社区频道 ID（用于增长任务的 entityId） */
  channelId: number;
  /** 子 Agent 名称 = 频道名 */
  name: string;
  district: DistrictId;
  color: string;
  icon: AgentIcon;
  /** 吉祥物角色简称 */
  mascotTitle: string;
  /** 职责一句话 */
  duty: string;
}

export const CHANNEL_AGENTS: readonly ChannelAgent[] = [
  { id: 'compute', channelId: 102, name: '计算', district: 'ict', color: '#2563eb', icon: 'cpu', mascotTitle: '昇腾小机器人', duty: '算力、昇腾与超节点内容运营' },
  { id: 'storage', channelId: 106, name: '存储', district: 'ict', color: '#0891b2', icon: 'database', mascotTitle: '硬盘小仓鼠', duty: '数据存储与 AI 数据湖内容运营' },
  { id: 'datacom', channelId: 108, name: '数通', district: 'ict', color: '#4f46e5', icon: 'router', mascotTitle: '光纤小章鱼', duty: '数据通信与智算网络内容运营' },
  { id: 'optical', channelId: 109, name: '光', district: 'ict', color: '#0ea5e9', icon: 'fiber', mascotTitle: '水晶小水母', duty: '光网络与全光联接内容运营' },
  { id: 'wireless', channelId: 104, name: '无线', district: 'ict', color: '#0d9488', icon: 'antenna', mascotTitle: '5G-A 小长颈鹿', duty: '5G-A 与无线网络内容运营' },
  { id: 'core-net', channelId: 105, name: '云核', district: 'ict', color: '#6366f1', icon: 'coreNet', mascotTitle: '调度云朵精灵', duty: '云核心网内容运营' },
  { id: 'adn', channelId: 111, name: 'ADN', district: 'ict', color: '#7c3aed', icon: 'autoNet', mascotTitle: '雷达小猫头鹰', duty: '自动驾驶网络内容运营' },
  { id: 'cloud', channelId: 110, name: '华为云', district: 'cloud-ai', color: '#e11d48', icon: 'cloud', mascotTitle: '宇航小考拉', duty: '华为云与云服务内容运营' },
  { id: 'ai-rd', channelId: 112, name: 'AI研发', district: 'cloud-ai', color: '#9333ea', icon: 'sparkle', mascotTitle: '神经网络小狐狸', duty: 'AI 研发工具与工程实践内容运营' },
  { id: 'ai-learning', channelId: 101, name: 'AI学习', district: 'cloud-ai', color: '#c026d3', icon: 'cap', mascotTitle: '学士小企鹅', duty: 'AI 学习专题与资源运营' },
  { id: 'terminal', channelId: 103, name: '终端', district: 'device-auto', color: '#0f766e', icon: 'phone', mascotTitle: '三折叠小熊猫', duty: '终端与鸿蒙生态内容运营' },
  { id: 'automotive', channelId: 113, name: '智能汽车', district: 'device-auto', color: '#059669', icon: 'car', mascotTitle: '智驾 Q 版小车', duty: '智能汽车与智驾内容运营' },
  { id: 'semiconductor', channelId: 107, name: '半导体', district: 'device-auto', color: '#475569', icon: 'chip', mascotTitle: '晶圆小白熊', duty: '芯片与半导体内容运营' },
  { id: 'trending', channelId: 3, name: '热点', district: 'media', color: '#f43f5e', icon: 'flame', mascotTitle: '火焰小凤凰', duty: '全站热榜选题追踪与爆款话题放大' },
  { id: 'videos', channelId: 5, name: '视频', district: 'media', color: '#8b5cf6', icon: 'video', mascotTitle: '导演小羊驼', duty: '硬核技术视频编排与高完播推荐' },
  { id: 'live', channelId: 4, name: '直播', district: 'media', color: '#ec4899', icon: 'radio', mascotTitle: '主播小海豹', duty: '专家直播预约、连麦与回放运营' },
  { id: 'energy', channelId: 114, name: '能源', district: 'energy-mfg', color: '#ea580c', icon: 'bolt', mascotTitle: '光伏闪电小狮', duty: '数字能源与液冷内容运营' },
  { id: 'manufacturing', channelId: 119, name: '制造', district: 'energy-mfg', color: '#b45309', icon: 'factory', mascotTitle: '机械臂小河狸', duty: '智能制造内容运营' },
  { id: 'supply-chain', channelId: 118, name: '供应链', district: 'energy-mfg', color: '#d97706', icon: 'boxes', mascotTitle: '物流小袋鼠', duty: '供应链内容运营' },
  { id: 'quality', channelId: 121, name: '质量', district: 'energy-mfg', color: '#ca8a04', icon: 'badge', mascotTitle: '侦探三花猫', duty: '质量与可靠性内容运营' },
  { id: 'service-software', channelId: 115, name: '服务软件', district: 'service', color: '#16a34a', icon: 'code', mascotTitle: '极客小浣熊', duty: '服务软件内容运营' },
  { id: 'delivery', channelId: 116, name: '交付服务', district: 'service', color: '#65a30d', icon: 'truck', mascotTitle: '一线小象', duty: '交付与一线服务内容运营' },
  { id: 'strategy', channelId: 117, name: '战略', district: 'research', color: '#be185d', icon: 'compass', mascotTitle: '船长小海豚', duty: '战略洞察内容运营' },
  { id: 'ip', channelId: 120, name: '知识产权', district: 'research', color: '#db2777', icon: 'shield', mascotTitle: '专利盾小龙', duty: '知识产权内容运营' },
  { id: 'lab-2012', channelId: 122, name: '2012', district: 'research', color: '#a21caf', icon: 'flask', mascotTitle: '科学家小兔', duty: '2012 实验室前沿研究内容运营' },
  { id: 'overseas', channelId: 123, name: '海外研究所', district: 'research', color: '#e11d74', icon: 'globe', mascotTitle: '环球小松鼠', duty: '海外研究所内容运营' },
];

export type AgentId = typeof XIAOJIA_ID | string;

export interface AgentProfile {
  id: AgentId;
  name: string;
  color: string;
  icon: AgentIcon;
  mascotUrl?: string;
  spriteUrl?: string;
  spriteDurationMs?: number;
  mascotTitle?: string;
  role: 'orchestrator' | 'channel';
  district?: DistrictId;
  duty: string;
  channelId?: number;
}

export const XIAOJIA_PROFILE: AgentProfile = {
  id: XIAOJIA_ID,
  name: '小稼',
  color: '#ff7a1a',
  icon: 'hub',
  role: 'orchestrator',
  duty: '总 Agent：坐镇练秋湖畔蛋形穹顶中枢，派单、仲裁、汇总，写操作提交人工审批',
};

/** 全部 26 个频道子 Agent 的专属 4 姿势（2×2 切帧）动作精灵图与错峰节奏 */
const SPRITE_CADENCE_MS: Record<string, number> = {
  compute: 2000,
  storage: 2180,
  datacom: 1920,
  optical: 2340,
  wireless: 2100,
  'core-net': 2260,
  adn: 2040,
  cloud: 2500,
  'ai-rd': 1880,
  'ai-learning': 2220,
  terminal: 2300,
  automotive: 1820,
  semiconductor: 2380,
  trending: 1750,
  videos: 2150,
  live: 1950,
  energy: 1850,
  manufacturing: 2080,
  'supply-chain': 1900,
  quality: 2280,
  'service-software': 1980,
  delivery: 2120,
  strategy: 2360,
  ip: 2440,
  'lab-2012': 2250,
  overseas: 2400,
};

const channelProfiles: AgentProfile[] = CHANNEL_AGENTS.map(agent => ({
  id: agent.id,
  name: agent.name,
  color: agent.color,
  icon: agent.icon,
  mascotUrl: `/agent-sandbox/mascots/${agent.id}.webp`,
  spriteUrl: SPRITE_CADENCE_MS[agent.id] ? `/agent-sandbox/sprites/${agent.id}.webp` : undefined,
  spriteDurationMs: SPRITE_CADENCE_MS[agent.id],
  mascotTitle: agent.mascotTitle,
  role: 'channel',
  district: agent.district,
  duty: agent.duty,
  channelId: agent.channelId,
}));

export const ALL_AGENTS: readonly AgentProfile[] = [XIAOJIA_PROFILE, ...channelProfiles];

const byId = new Map(ALL_AGENTS.map(agent => [agent.id, agent]));

export function agentProfile(id: AgentId): AgentProfile | undefined {
  return byId.get(id);
}

export function agentName(id: AgentId): string {
  return byId.get(id)?.name ?? id;
}

export function agentsInDistrict(district: DistrictId): ChannelAgent[] {
  return CHANNEL_AGENTS.filter(agent => agent.district === district);
}

export function districtOf(id: AgentId): District | undefined {
  const agent = CHANNEL_AGENTS.find(item => item.id === id);
  return agent ? DISTRICTS.find(d => d.id === agent.district) : undefined;
}

/** 治理规则：沙盘「治理」面板与小稼说明共用。 */
export const GOVERNANCE_RULES: readonly string[] = [
  '小稼是总 Agent（常驻练秋湖蛋形穹顶），可派单、广播、仲裁、召回全部 26 个频道子 Agent。',
  '子 Agent 各自常驻对应街区大楼，只读本频道数据，只对本频道事务负责。',
  '子 Agent 之间可以咨询和交接（跨街区乘坐橙红色环形小火车），消息自动抄送小稼留痕。',
  '跨频道动作必须经小稼批准；写操作（任务、草稿、告警）必须送达 VIP 岛经人工审批。',
];
