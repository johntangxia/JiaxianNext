/**
 * 小稼 · 运营分析平台技能（页面感知 + 离线规则引擎）。
 * 运营平台中只出现小稼；频道子 Agent 仅以文字形式被提及，UI 实体只在协同沙盘中呈现。
 */
import { CHANNEL_AGENTS, DISTRICTS, GOVERNANCE_RULES, XIAOJIA_PROFILE, type ChannelAgent } from '../agents/roster';
import {
  formatNumber,
  formatPct,
  rankChannels,
  selectS1Cast,
  shortTitle,
  type ChannelStat,
  type SandboxDataset,
} from '../agents/sandboxData';
import { getGuidance, getPageGuidance } from '../guidance/catalog';
import type { GuidanceEntry } from '../guidance/types';
import { dashboardGroups, dashboardSection } from '../navigation/dashboardNavigation';
import type { XiaoJiaDecisionOption, XiaoJiaLink, XiaoJiaPageContext, XiaoJiaReplyDraft } from './types';

export const SANDBOX_PATH = '/agent-sandbox';
export const SANDBOX_S1 = `${SANDBOX_PATH}?scenario=s1`;
export const SANDBOX_S4 = `${SANDBOX_PATH}?scenario=s4`;

export type OpsIntent = 'explainBoard' | 'diagnoseChannels' | 'morningBrief' | 'weeklyReport' | 'crossChannel';

export const OPS_SKILLS: Record<OpsIntent, { label: string; prompt: string }> = {
  explainBoard: { label: '解读当前看板', prompt: '解读当前看板：这个页面看什么、怎么读、要注意什么' },
  diagnoseChannels: { label: '诊断频道异常', prompt: '诊断频道异常：找出流量下滑最明显的频道并给出联合诊断方案' },
  morningBrief: { label: '全频道晨报', prompt: '生成全频道晨报：哪些频道在涨、哪些在跌' },
  weeklyReport: { label: '生成运营周报', prompt: '生成运营周报：汇总大盘、频道涨跌与增长闭环进展' },
  crossChannel: { label: '发起跨频道协同', prompt: '发起跨频道协同：说明小稼如何调度频道子 Agent 以及治理规则' },
};

export const OPS_QUICK_PROMPTS: Array<{ label: string; prompt: string }> = (
  ['explainBoard', 'diagnoseChannels', 'morningBrief', 'weeklyReport', 'crossChannel'] as const
).map((id) => OPS_SKILLS[id]);

interface RouteLike {
  path: string;
  fullPath?: string;
  name?: string | symbol | null;
  meta?: Record<string | number | symbol, unknown>;
}

const SANDBOX_TITLE = '多智能体协同沙盘';

/** 由 vue-router 路由解析页面上下文（只依赖最小字段，便于测试）。 */
export function resolvePageContext(route: RouteLike): XiaoJiaPageContext {
  const meta = route.meta ?? {};
  const section = dashboardSection(route.path);
  const group = section ? dashboardGroups.find((g) => g.id === section.groupId) : undefined;
  const metaTitle = typeof meta.title === 'string' ? meta.title : '';
  const isSandbox = isSandboxPath(route.path);
  return {
    path: route.path,
    fullPath: route.fullPath ?? route.path,
    routeName: typeof route.name === 'string' ? route.name : '',
    title: metaTitle || (isSandbox ? SANDBOX_TITLE : '运营看板'),
    groupId: group?.id ?? null,
    groupLabel: group?.label ?? (isSandbox ? '多智能体' : null),
    isOps: meta.community !== true,
  };
}

function isSandboxPath(path: string): boolean {
  return path === SANDBOX_PATH || path.startsWith(`${SANDBOX_PATH}/`);
}

/** 运营意图路由；返回 null 表示交给原有社区规则引擎。 */
export function detectOpsIntent(prompt: string, ctx: XiaoJiaPageContext | null): OpsIntent | null {
  const q = prompt.toLowerCase();
  if (/草稿|笔记|专栏|润色|整理成一篇/.test(q)) return null;
  if (/频道异常|联合诊断|诊断频道|流量异常|跨频道.{0,6}诊断/.test(q)) return 'diagnoseChannels';
  if (/晨报|晨间|全频道简报/.test(q)) return 'morningBrief';
  if (/周报/.test(q)) return 'weeklyReport';
  if (/跨频道协同|发起协同|协同沙盘|子\s*agent|子智能体|多智能体/.test(q)) return 'crossChannel';
  if (/解读.{0,6}(看板|页面|页)|当前看板|这个看板|这个页面|看板.{0,4}(怎么看|怎么读|说明)/.test(q)) return 'explainBoard';
  if (ctx?.isOps && /异常|异动/.test(q)) return 'diagnoseChannels';
  return null;
}

interface BoardGuide {
  focus: string;
  steps: [string, string, string];
  /** 是否附上沙盘真实频道信号 */
  signal?: boolean;
}

const BOARD_GUIDES: Record<string, BoardGuide> = {
  '/': {
    focus: '社区整体浏览量（PV）走势、环比 / 同比与预测区间',
    steps: ['先看 PV 总量与环比，判断大盘在涨还是在跌', '再看趋势线：实际值跑出预测区间即为异动信号', '用频道、账号筛选定位贡献来源；有异动可让我「诊断频道异常」'],
    signal: true,
  },
  '/management': {
    focus: '面向管理者的核心经营指标、达成情况与待决策事项',
    steps: ['先看核心 KPI 是否达标、偏离多少', '再看预警项落在哪些频道与部门', '需要跨频道动作时交给小稼发起协同，写操作仍由你审批'],
    signal: true,
  },
  '/channels': {
    focus: '自主入口与综合入口的分发效率，以及各领域频道内容 PV',
    steps: ['先比较自主入口和综合入口的曝光、点击', '再看各领域频道 PV 环比，锁定跌幅最大的频道', '点击频道进入详情，下钻账号与内容找原因'],
    signal: true,
  },
  '/visit-flow': {
    focus: '读者从外部入口进入社区后的多步访问路径',
    steps: ['先看主干：哪个入口带来最多访问', '再看快速离开的分支，定位断点页面', '比较频道间流入流出，判断读者是否被其他频道承接'],
    signal: true,
  },
  '/users': {
    focus: '成员生命周期、价值分层、兴趣偏好与名单',
    steps: ['先看各生命周期阶段的规模', '再看活跃转沉默、沉默转回流的流向', '对高价值沉默成员制定定向召回动作'],
  },
  '/growth': {
    focus: '告警 → 增长任务 → 复盘的运营闭环',
    steps: ['先在告警中心核实触发原因与数据', '确认后由小稼起草增长任务，你审批后写入', '跟踪任务进度，到期后复盘效果'],
  },
  '/kol': {
    focus: '近一年高积分成员的 R/F/M 分层与流失预警',
    steps: ['先看明星、稳定、成长潜力、流失预警的分布', '优先处理流失预警名单', '为成长潜力作者安排约稿或曝光扶持'],
  },
  '/readers': {
    focus: '读者活跃、留存、转化漏斗与分群',
    steps: ['先看 DAU / WAU / MAU 与活跃率趋势', '再看留存曲线与漏斗中流失最多的环节', '用分群找出需要定向运营的读者'],
  },
  '/creators': {
    focus: '创作者规模、发帖、同期群留存、排行与集中度',
    steps: ['先看活跃创作者与发帖趋势', '再看同期群留存，判断新作者能否持续产出', '关注头部集中度，避免供给过度依赖少数作者'],
  },
  '/contest': {
    focus: '领域频道与综合入口的多维健康分排名',
    steps: ['先选同类榜单与统计周期', '再看维度分数与排名变化', '进步榜用于激励，退步频道可让小稼联合诊断'],
    signal: true,
  },
  [SANDBOX_PATH]: {
    focus: `小稼如何派单、调度 ${CHANNEL_AGENTS.length} 个频道子 Agent 协同完成任务`,
    steps: ['选择场景：S1 跨频道流量异常联合诊断，或 S4 晨间全频道简报', '观察小稼派单、子 Agent 之间咨询交接与小稼仲裁', '所有写操作（任务 / 草稿 / 告警）仍需你在审批卡片中确认'],
    signal: true,
  },
};

function guideKey(ctx: XiaoJiaPageContext): string | null {
  if (isSandboxPath(ctx.path)) return SANDBOX_PATH;
  const sectionPath = dashboardSection(ctx.path)?.path;
  if (sectionPath && BOARD_GUIDES[sectionPath]) return sectionPath;
  return BOARD_GUIDES[ctx.path] ? ctx.path : null;
}

function guidanceFor(ctx: XiaoJiaPageContext): GuidanceEntry | null {
  const id = ctx.routeName ? getPageGuidance(ctx.routeName) : null;
  if (!id) return null;
  try {
    return getGuidance(id);
  } catch {
    return null;
  }
}

function agentOf(id: string): ChannelAgent | undefined {
  return CHANNEL_AGENTS.find((a) => a.id === id);
}

function channelLabel(data: SandboxDataset, id: string): string {
  return agentOf(id)?.name ?? data.channels[id]?.label ?? id;
}

function windowLabel(data: SandboxDataset): string {
  const [es, ee] = data.window.early;
  const [ls, le] = data.window.late;
  return `${es.slice(5)}~${ee.slice(5)} → ${ls.slice(5)}~${le.slice(5)}`;
}

function viewsLine(stat: ChannelStat): string {
  return `浏览量 ${formatNumber(stat.early.views)} → ${formatNumber(stat.late.views)}（${formatPct(stat.viewChangePct)}）`;
}

const SKILL_DECISIONS: Record<OpsIntent, XiaoJiaDecisionOption> = {
  explainBoard: { id: 'ops_explain', label: '解读当前看板', prompt: OPS_SKILLS.explainBoard.prompt },
  diagnoseChannels: { id: 'ops_diagnose', label: '诊断频道异常（联合诊断）', prompt: OPS_SKILLS.diagnoseChannels.prompt },
  morningBrief: { id: 'ops_brief', label: '看全频道晨报', prompt: OPS_SKILLS.morningBrief.prompt },
  weeklyReport: { id: 'ops_weekly', label: '生成运营周报', prompt: OPS_SKILLS.weeklyReport.prompt },
  crossChannel: { id: 'ops_cross', label: '发起跨频道协同', prompt: OPS_SKILLS.crossChannel.prompt },
};

function decisionsExcept(intent: OpsIntent, ...ids: OpsIntent[]): XiaoJiaDecisionOption[] {
  return ids.filter((id) => id !== intent).map((id) => SKILL_DECISIONS[id]);
}

const SANDBOX_S1_LINK: XiaoJiaLink = { label: '在沙盘中查看协同过程', to: SANDBOX_S1 };
const SANDBOX_S4_LINK: XiaoJiaLink = { label: '在沙盘中查看晨报协同', to: SANDBOX_S4 };

export function buildExplainBoardReply(ctx: XiaoJiaPageContext, data: SandboxDataset | null): XiaoJiaReplyDraft {
  const key = guideKey(ctx);
  const guide = key ? BOARD_GUIDES[key] : null;
  const guidance = guidanceFor(ctx);
  const lines: string[] = [`### 解读「${ctx.title}」`];
  if (ctx.groupLabel) lines.push(`- **所属分组**：${ctx.groupLabel}`);
  lines.push(`- **看什么**：${guide?.focus ?? guidance?.meaning ?? `「${ctx.title}」页面的核心运营指标`}`);
  if (guidance?.calculation) lines.push(`- **怎么算**：${guidance.calculation}`);
  lines.push('', '### 三步读懂');
  const steps = guide?.steps ?? [
    guidance?.analysis ?? '先看页面顶部的汇总指标与环比变化',
    '再看趋势或明细表，定位变化最大的对象',
    '有异动时让小稼诊断原因，需要动作时由小稼起草、你来审批',
  ];
  steps.forEach((s, i) => lines.push(`${i + 1}. ${s}`));
  if (guidance?.caution) lines.push('', `- **留意**：${guidance.caution}`);

  if (guide?.signal && data) {
    const ranks = rankChannels(data);
    const up = ranks.rising[0];
    const down = ranks.falling[0];
    if (up && down) {
      lines.push(
        '',
        `### 小稼看到的实时信号（${windowLabel(data)}）`,
        `- 跌幅最大：「${channelLabel(data, down)}」${viewsLine(data.channels[down]!)}`,
        `- 涨幅最大：「${channelLabel(data, up)}」${viewsLine(data.channels[up]!)}`,
      );
    }
  }

  const links: XiaoJiaLink[] = key === SANDBOX_PATH ? [SANDBOX_S1_LINK, SANDBOX_S4_LINK] : [];
  return {
    thinkingSummary: `已识别当前页面「${ctx.title}」${ctx.groupLabel ? ` · ${ctx.groupLabel}` : ''} · 0.1s`,
    content: lines.join('\n'),
    decisions: decisionsExcept('explainBoard', 'diagnoseChannels', 'morningBrief', 'weeklyReport'),
    links: links.length ? links : undefined,
  };
}

export function buildDiagnoseReply(data: SandboxDataset): XiaoJiaReplyDraft {
  const { alert, peer, riser } = selectS1Cast(data);
  const a = data.channels[alert.id]!;
  const p = data.channels[peer.id]!;
  const r = data.channels[riser.id]!;
  const district = DISTRICTS.find((d) => d.id === alert.district)?.label ?? '同片区';
  const lateTop = r.lateTopPosts[0];
  const content = [
    `### 跨频道流量异常 · 联合诊断预案`,
    `- **告警频道**：「${alert.name}」${viewsLine(a)}，发帖 ${a.early.posts} → ${a.late.posts} 篇${a.lateSilentDays > 0 ? `，近窗口有 ${a.lateSilentDays} 天无新帖` : ''}`,
    `- **同片区对照**：「${peer.name}」（${district}）${viewsLine(p)}`,
    `- **疑似承接方**：「${riser.name}」${viewsLine(r)}${lateTop ? `，热帖《${shortTitle(lateTop.title)}》` : ''}`,
    '',
    `### 小稼的派单计划`,
    `1. 派单「${alert.name}」子 Agent：拆解本频道发帖节奏与头部内容表现；`,
    `2. 「${alert.name}」咨询同片区「${peer.name}」，核对是否为${district}片区共性下滑；`,
    `3. 派单「${riser.name}」子 Agent：核对是否承接了流失读者、有哪些可复制的选题；`,
    `4. 小稼汇总仲裁，形成增长任务；写操作在下方审批卡片中由你确认。`,
    '',
    `数据口径：${data.metricNote}（截至 ${data.asOf}，窗口 ${windowLabel(data)}）`,
  ].join('\n');

  return {
    thinkingSummary: `已读取 ${Object.keys(data.channels).length} 个频道真实帖子数据，锁定「${alert.name}」· 0.3s`,
    content,
    decisions: decisionsExcept('diagnoseChannels', 'morningBrief', 'crossChannel'),
    approval: {
      type: 'createGrowthTask',
      title: `创建增长任务：「${alert.name}」频道浏览量回升专项`,
      targetSummary: `将写入运营后台增长任务列表（频道 #${alert.channelId} · 周期 7 天），由「${alert.name}」子 Agent 跟进`,
      payload: {
        title: `「${alert.name}」频道浏览量回升专项（${formatPct(a.viewChangePct)}）`,
        alertId: null,
        entityType: 'CHANNEL',
        entityId: alert.channelId,
        metric: 'organic_rate',
        targetValue: 0.6,
      },
    },
    artifact: {
      title: `联合诊断 · 「${alert.name}」浏览量 ${formatPct(a.viewChangePct)}`,
      kind: 'diagnosis',
      content,
    },
    links: [SANDBOX_S1_LINK],
  };
}

export function buildMorningBriefReply(data: SandboxDataset): XiaoJiaReplyDraft {
  const { rising, falling } = rankChannels(data);
  const fmt = (id: string, i: number) => `${i + 1}. **${channelLabel(data, id)}** — ${viewsLine(data.channels[id]!)}`;
  const content = [
    `### 全频道晨报（${Object.keys(data.channels).length} 个频道 · ${windowLabel(data)}）`,
    `全站累计浏览 ${formatNumber(data.totals.pv)} · 内容 ${formatNumber(data.totals.contents)} 篇 · 评论 ${formatNumber(data.totals.comments)} 条`,
    '',
    `### 上升最快`,
    ...rising.map(fmt),
    '',
    `### 下滑最多`,
    ...falling.map(fmt),
    '',
    `晨报由小稼向各频道子 Agent 广播采集后汇总；下滑频道建议今天发起联合诊断。`,
  ].join('\n');
  return {
    thinkingSummary: `已汇总 ${Object.keys(data.channels).length} 个频道窗口浏览量变化 · 0.2s`,
    content,
    decisions: decisionsExcept('morningBrief', 'diagnoseChannels', 'weeklyReport'),
    artifact: { title: `全频道晨报 · ${data.asOf}`, kind: 'brief', content },
    links: [SANDBOX_S4_LINK],
  };
}

export interface OpsSnapshotLike {
  departmentsSummary: string;
  openAlertCount: number;
  taskCount: number;
  syncedAt: string;
}

export function buildWeeklyReportReply(data: SandboxDataset | null, snapshot: OpsSnapshotLike): XiaoJiaReplyDraft {
  const lines: string[] = ['### 运营周报'];
  if (data) {
    const t = data.totals;
    const { rising, falling } = rankChannels(data);
    const { alert } = selectS1Cast(data);
    lines.push(
      `- **大盘**：浏览 ${formatNumber(t.pv)} · 访客 ${formatNumber(t.uv)} · 内容 ${formatNumber(t.contents)} 篇 · 点赞 ${formatNumber(t.likes)} · 评论 ${formatNumber(t.comments)}`,
      `- **上升频道**：${rising.map((id) => `${channelLabel(data, id)} ${formatPct(data.channels[id]!.viewChangePct)}`).join('、')}`,
      `- **下滑频道**：${falling.map((id) => `${channelLabel(data, id)} ${formatPct(data.channels[id]!.viewChangePct)}`).join('、')}`,
    );
    lines.push(
      '',
      '### 增长闭环',
      `- 开放预警 ${snapshot.openAlertCount} 条 · 增长任务 ${snapshot.taskCount} 项`,
      `- ${snapshot.departmentsSummary}`,
      '',
      '### 下周建议',
      `1. 对「${channelLabel(data, alert.id)}」发起联合诊断并落地增长任务；`,
      `2. 复制「${channelLabel(data, rising[0]!)}」的高热选题到下滑频道；`,
      '3. 周一晨会用全频道晨报对齐各频道目标。',
      '',
      `数据口径：${data.metricNote}（截至 ${data.asOf}）`,
    );
  } else {
    lines.push(
      '- 沙盘频道数据暂不可用，以下基于运营后台实时快照：',
      `- 开放预警 ${snapshot.openAlertCount} 条 · 增长任务 ${snapshot.taskCount} 项`,
      `- ${snapshot.departmentsSummary}`,
    );
  }
  const content = lines.join('\n');
  return {
    thinkingSummary: `已汇总频道数据与运营快照（${snapshot.syncedAt}）· 0.3s`,
    content,
    decisions: decisionsExcept('weeklyReport', 'diagnoseChannels', 'morningBrief'),
    artifact: { title: `运营周报${data ? ` · ${data.asOf}` : ''}`, kind: 'brief', content },
    links: [{ label: '前往增长闭环', to: '/growth' }],
  };
}

export function buildCrossChannelReply(): XiaoJiaReplyDraft {
  const content = [
    `### 跨频道协同 · 小稼如何调度`,
    `小稼是**总 Agent**：${XIAOJIA_PROFILE.duty}。`,
    `${CHANNEL_AGENTS.length} 个领域频道各有一个同名子 Agent（如「${CHANNEL_AGENTS[0]!.name}」「${CHANNEL_AGENTS[4]!.name}」），它们只在多智能体协同沙盘中现身。`,
    '',
    `### 治理规则`,
    ...GOVERNANCE_RULES.map((rule, i) => `${i + 1}. ${rule}`),
    '',
    `选择一个场景，我会在沙盘里演示完整协同过程：`,
  ].join('\n');
  return {
    thinkingSummary: '已载入多智能体治理规则与频道名册 · 0.1s',
    content,
    decisions: decisionsExcept('crossChannel', 'diagnoseChannels', 'morningBrief'),
    links: [
      { label: 'S1 跨频道流量异常联合诊断', to: SANDBOX_S1 },
      { label: 'S4 晨间全频道简报', to: SANDBOX_S4 },
    ],
  };
}

/** 统一入口：需要真实数据却拿不到时返回 null，交回原规则引擎。 */
export function buildOpsReply(
  intent: OpsIntent,
  ctx: XiaoJiaPageContext | null,
  data: SandboxDataset | null,
  snapshot: OpsSnapshotLike,
): XiaoJiaReplyDraft | null {
  switch (intent) {
    case 'explainBoard':
      return buildExplainBoardReply(
        ctx ?? { path: '/', fullPath: '/', routeName: 'overview', title: '总览看板', groupId: 'management', groupLabel: '管理看板', isOps: true },
        data,
      );
    case 'diagnoseChannels':
      return data ? buildDiagnoseReply(data) : null;
    case 'morningBrief':
      return data ? buildMorningBriefReply(data) : null;
    case 'weeklyReport':
      return buildWeeklyReportReply(data, snapshot);
    case 'crossChannel':
      return buildCrossChannelReply();
  }
}

/** 写入 LLM 系统提示词的页面上下文段落。 */
export function describePageContext(ctx: XiaoJiaPageContext | null): string {
  if (!ctx) return '用户当前页面：未知';
  if (!ctx.isOps) return `用户当前在稼先社区页面：${ctx.title}（${ctx.path}）`;
  const key = guideKey(ctx);
  const focus = key ? BOARD_GUIDES[key]!.focus : null;
  return [
    `用户当前在运营分析平台页面：「${ctx.title}」（${ctx.fullPath}${ctx.groupLabel ? ` · ${ctx.groupLabel}` : ''}）。`,
    focus ? `该页面关注：${focus}。` : '',
    `运营平台中只有你（小稼）面向用户；频道子 Agent 只在协同沙盘 ${SANDBOX_PATH} 中出现，你可以用文字说明会派单给哪些频道子 Agent。`,
  ]
    .filter(Boolean)
    .join('\n');
}
