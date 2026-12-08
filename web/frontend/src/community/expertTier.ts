import { ref } from 'vue';

export type ExpertTier = 'diamond' | 'gold' | 'silver';

export interface ExpertTierInfo {
  tier: ExpertTier;
  points: number;
  label: string;
  shortLabel: string;
  percentile: string;
  nextTierLabel: string | null;
  nextTierPoints: number | null;
  progressPct: number;
  perks: string;
}

const STORAGE_KEY = 'jiaxian.viewerDemoTier';

function loadInitialDemoTier(): ExpertTier {
  try {
    const saved = window.localStorage.getItem(STORAGE_KEY);
    if (saved === 'diamond' || saved === 'gold' || saved === 'silver') return saved;
  } catch {
    // ignore storage errors in restricted environments
  }
  return 'diamond';
}

/** Reactive demo tier override for current viewer (林致远) so user can preview all 3 tiers live. */
export const viewerDemoTier = ref<ExpertTier>(loadInitialDemoTier());

export function setViewerDemoTier(tier: ExpertTier) {
  viewerDemoTier.value = tier;
  try {
    window.localStorage.setItem(STORAGE_KEY, tier);
  } catch {
    // ignore
  }
}

export const DEMO_TIER_POINTS: Record<ExpertTier, number> = {
  diamond: 18640,
  gold: 9820,
  silver: 3460,
};

// Realistic, seniority-matched personal expert point registry:
// Non-personal accounts (organizations, labs, official columns) NEVER receive expert badges.
const EXPERT_POINTS: Record<string, number> = {
  // Diamond (>= 15,000) — Top Chief Architects, Fellows & Overseas Lab Directors (11)
  '周明远': 19420,
  'Dr. Lukas Weber': 19150,
  'Dr. Weber': 19150,
  '林致远': 18640,
  '方知行': 18210,
  '陈景行': 17850,
  'Dr. Elena Rostova': 17460,
  '苏婉清': 16920,
  '贺明诚': 16580,
  '钱景行': 16320,
  '谢清川': 15840,

  // Gold (5,000 - 14,999) — Senior Principal Engineers & Domain Specialists (14)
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

  // Silver (1,000 - 4,999) — Experienced Contributors (12)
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

  // Unranked (< 1,000 — exactly ~1/3 of all experts, NO tier ring or badge!) (20)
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

function hashStr(s: string): number {
  let h = 2166136261;
  for (let i = 0; i < s.length; i++) {
    h ^= s.charCodeAt(i);
    h = Math.imul(h, 16777619);
  }
  return h >>> 0;
}

const ORG_KEYWORD_RE =
  /(官方专栏|官方技术专栏|官方号|联合专班|专班|实验室|研究院|学院|工程院|架构堂|技术堂|讲堂|委员会|工坊|工程部|技术部|研发部|产品线|纵队|先锋队|办公室|推进办|研究组|工作组|创新组|技术组|安全组|治理组|运维组|架构组|算法组|内核组|战略组|中心|团队|小组|研究所|分析室|联盟|视界|前沿|观察|一线|CloudMatrix|SIG|专栏)/;

const ORG_SUFFIX_RE = /(院|堂|部|室|组|所|队|办|社|坊|营|馆|站|网|处|局|厂|库|班)$/;

export function isOrgAccountName(rawName: string): boolean {
  const n = (rawName || '').replace(/（我）|\(我\)/g, '').trim();
  if (!n) return false;

  const hasSpacedDot = /\s+·\s+/.test(n);
  const parts = hasSpacedDot ? n.split(/\s+·\s+/) : [n];
  const left = (parts[0] || '').trim();
  const right = parts.slice(1).join(' · ').trim();

  // Explicit official column / org markers in right-hand subtitle
  if (/(官方专栏|官方技术专栏|官方号|专栏)/.test(right)) return true;

  // Compact dot without spaces (e.g. "诺亚方舟·大模型前沿", "华为云·CloudMatrix")
  if (!hasSpacedDot && n.includes('·')) return true;

  // Cross-domain joint taskforce in left name
  if (left.includes('×')) return true;

  // Org keywords in left name
  if (ORG_KEYWORD_RE.test(left)) return true;

  // Western / international individual researcher name (e.g. "Dr. Lukas Weber", "Prof. ...")
  if (/^(Dr\.|Prof\.|Mr\.|Ms\.)\s+/i.test(left)) return false;

  // Chinese personal name: 2-4 CJK characters not ending in institutional suffixes
  if (/^[\u4e00-\u9fa5]{2,4}$/.test(left)) {
    if (left.length >= 3 && ORG_SUFFIX_RE.test(left)) return true;
    return false;
  }

  // English full name (2-3 capitalized words without org words)
  if (/^[A-Z][a-z]+(\s+[A-Z][a-z]+){1,2}$/.test(left)) return false;

  // Fallback: institutional suffix or multi-word non-personal label
  if (ORG_SUFFIX_RE.test(left)) return true;
  return true;
}

export function tierInfoFromPoints(points: number, isOrg = false): ExpertTierInfo {
  const suffix = isOrg ? '机构' : '专家';
  if (points >= 15000) {
    return {
      tier: 'diamond',
      points,
      label: `钻石${suffix}`,
      shortLabel: '钻石',
      percentile: '全站 Top 1%',
      nextTierLabel: null,
      nextTierPoints: null,
      progressPct: 100,
      perks: isOrg
        ? '官方旗舰技术专班 · 跨产业权威认证 · 巅峰殿堂光学铭牌'
        : '跨产业技术评审席位 · 巅峰殿堂光学铭牌 · 提案优先直通',
    };
  }
  if (points >= 5000) {
    const pct = Math.min(99, Math.round(((points - 5000) / 10000) * 100));
    return {
      tier: 'gold',
      points,
      label: `黄金${suffix}`,
      shortLabel: '黄金',
      percentile: '全站 Top 8%',
      nextTierLabel: `钻石${suffix}`,
      nextTierPoints: 15000,
      progressPct: pct,
      perks: isOrg
        ? '核心技术实验室认证 · 香槟金缎面铭牌 · 专题联合发布权重'
        : '领域核心评审权限 · 香槟金缎面铭牌 · 跨界圆桌优先受邀',
    };
  }
  const pct = Math.min(99, Math.max(8, Math.round(((points - 1000) / 4000) * 100)));
  return {
    tier: 'silver',
    points,
    label: `白银${suffix}`,
    shortLabel: '白银',
    percentile: '全站 Top 25%',
    nextTierLabel: `黄金${suffix}`,
    nextTierPoints: 5000,
    progressPct: pct,
    perks: isOrg
      ? '认证技术专栏 · 铂银拉丝铭牌 · 社区共创积分加速'
      : '专业技术贡献认证 · 铂银拉丝铭牌 · 社区共创积分加速',
  };
}

export function resolveExpertTier(rawName: string): ExpertTierInfo | null {
  const clean = (rawName || '').replace(/（我）|\(我\)/g, '').trim();
  if (!clean) return null;

  // Hard rule: Non-personal accounts (organizations, labs, official columns) NEVER carry expert badges.
  if (isOrgAccountName(clean)) return null;

  // Viewer reactive demo override for 林致远
  if (clean.startsWith('林致远')) {
    return tierInfoFromPoints(DEMO_TIER_POINTS[viewerDemoTier.value], false);
  }

  let points = EXPERT_POINTS[clean];
  if (points === undefined && clean.includes('·')) {
    const left = clean.split('·')[0]!.trim();
    points = EXPERT_POINTS[left];
  }
  if (points === undefined) {
    const h = hashStr(clean) % 100;
    if (h < 50) return null; // exact 50% unranked, 50% badged among personal experts
    if (h < 62) points = 15200 + (hashStr(clean + 'p') % 4500);
    else if (h < 80) points = 5400 + (hashStr(clean + 'p') % 8800);
    else points = 1400 + (hashStr(clean + 'p') % 3200);
  }
  if (points < 1000) return null;
  return tierInfoFromPoints(points, false);
}
