export interface OrgLogoSpec {
  uid: string;
  c1: string;
  c2: string;
  c3: string;
  silhouette: number; // 0..9
  symbol: number; // 0..13
  accent: number; // 0..5
  rotation: number; // subtle -15..15 deg for organic variety
}

const PALETTES: ReadonlyArray<readonly [string, string, string]> = [
  ['#007AFF', '#00C6FF', '#E0F2FE'], // Electric Blue
  ['#4F46E5', '#818CF8', '#EEF2FF'], // Deep Indigo
  ['#0EA5E9', '#2DD4BF', '#CCFBF1'], // Cyan Teal
  ['#059669', '#34D399', '#D1FAE5'], // Emerald Mint
  ['#7C3AED', '#C084FC', '#F3E8FF'], // Royal Violet
  ['#EC4899', '#F43F5E', '#FFE4E6'], // Rose Coral
  ['#EA580C', '#FB923C', '#FFEDD5'], // Solar Orange
  ['#D97706', '#FBBF24', '#FEF3C7'], // Amber Gold
  ['#2563EB', '#7C3AED', '#EDE9FE'], // Cobalt Purple
  ['#0D9488', '#3B82F6', '#DBEAFE'], // Ocean Teal
  ['#E11D48', '#FB7185', '#FFE4E6'], // Crimson
  ['#0284C7', '#38BDF8', '#E0F2FE'], // Sky Azure
  ['#6366F1', '#06B6D4', '#CFFAFE'], // Cyber Iris
  ['#10B981', '#0EA5E9', '#E0F2FE'], // Aurora Green
  ['#9333EA', '#EC4899', '#FCE7F3'], // Neon Plum
  ['#334155', '#0EA5E9', '#E2E8F0'], // Titanium Blue
];

function fnv1a(str: string, seed = 2166136261): number {
  let h = seed >>> 0;
  for (let i = 0; i < str.length; i++) {
    h ^= str.charCodeAt(i);
    h = Math.imul(h, 16777619);
  }
  return h >>> 0;
}

function pickDomainSymbol(name: string, hash: number): number {
  const pick = (opts: number[]) => opts[hash % opts.length]!;
  if (/(大模型|诺亚|AI|智能体|算法|推演|感知|具身)/.test(name)) return pick([0, 10, 13]);
  if (/(芯片|海思|EDA|半导体|封装|芯粒|硅|算力|超节点|昇腾)/.test(name)) return pick([1, 13, 9]);
  if (/(云|Cloud|GaussDB|存储|数据|内核|容器|Serverless)/.test(name)) return pick([2, 13, 0]);
  if (/(光|光学|激光|影像|XMAGE|视觉|信号)/.test(name)) return pick([3, 10, 9]);
  if (/(无线|5G|6G|通信|网络|IP|ADN|骨干|接入|网管|微波)/.test(name)) return pick([4, 11, 7]);
  if (/(鸿蒙|Harmony|仓颉|终端|座舱|交互|多端|折叠|声学)/.test(name)) return pick([5, 12, 13, 4]);
  if (/(能源|绿电|储能|充电|微网|电力|热)/.test(name)) return pick([6, 10, 11]);
  if (/(智驾|车|泊车|物流|低空)/.test(name)) return pick([7, 4, 9]);
  if (/(安全|可信|合规|防|隐私|专利|知产|法务)/.test(name)) return pick([8, 9, 12]);
  if (/(质量|评测|压测|制造|工艺|测试|可靠性|仿真|验证)/.test(name)) return pick([9, 11, 1]);
  if (/(数学|科学|2012|基础|量子|物理|材料|前沿|研究)/.test(name)) return pick([10, 0, 3]);
  if (/(运维|SRE|排障|交付|重保|保障|敏捷|先锋)/.test(name)) return pick([11, 7, 2]);
  if (/(标准|生态|联盟|学院|讲堂|架构堂|技术堂|SIG)/.test(name)) return pick([12, 0, 5]);
  return hash % 14;
}

export function resolveOrgLogoSpec(rawName: string): OrgLogoSpec {
  const clean = (rawName || '稼先机构')
    .replace(/（我）|\(我\)/g, '')
    .trim();
  const h1 = fnv1a(clean, 2166136261);
  const h2 = fnv1a(clean, 374761393);
  const palette = PALETTES[h1 % PALETTES.length]!;
  const silhouette = ((h1 >>> 4) + (h2 & 0xf)) % 10;
  const symbol = pickDomainSymbol(clean, h2 >>> 8);
  const accent = (h2 >>> 16) % 6;
  const rotation = (((h1 >>> 12) % 7) - 3) * 4; // -12..+12 deg

  return {
    uid: `${h1.toString(36)}_${h2.toString(36)}`,
    c1: palette[0],
    c2: palette[1],
    c3: palette[2],
    silhouette,
    symbol,
    accent,
    rotation,
  };
}
