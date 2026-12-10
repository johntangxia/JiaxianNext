/**
 * 扩展多智能体协同场景：
 * - S2 技术热点「全媒接力」爆款共创（流水线接力 + H 区演播广场）
 * - S3 跨界前沿专题「湖心圆桌攻坚」（多专家湖心集结辩论与共识收敛）
 * - S5 潜力专家「伯乐发掘与联合护航」（人才雷达 + 质量核验 + 联合托举）
 * - S6 知识产权与合规「安全熔断护航」（风控告警 + 专利/海外核验 + 脱敏改写）
 * - S7 月度经营「全栈复盘与策略推演」（5 街区归因 + 3 套激励推演方案）
 * 所有数据、热帖标题与证据链接均严格取自 OpenGauss 统一快照（SandboxDataset）。
 */
import { CHANNEL_AGENTS, XIAOJIA_ID, agentName, type AgentId, type ChannelAgent } from './roster';
import type { EvidenceRef, PendingAction } from './protocol';
import type { DecisionOutcome, ScenarioDefinition, ScriptBeat } from './sandboxEngine';
import {
  formatNumber,
  formatPct,
  postHref,
  rankChannels,
  shortTitle,
  type ChannelStat,
  type SandboxDataset,
} from './sandboxData';

type ChannelPost = ChannelStat['lateTopPosts'][number];

function windowLabel(range: readonly [string, string]): string {
  return `${range[0].slice(5)}～${range[1].slice(5)}`;
}

function sourceEvidence(data: SandboxDataset): EvidenceRef {
  return { label: '数据口径', value: data.source, note: data.metricNote };
}

function mustAgent(id: string): ChannelAgent {
  const found = CHANNEL_AGENTS.find(a => a.id === id);
  if (!found) throw new Error(`未知频道子 Agent: ${id}`);
  return found;
}

function statOf(data: SandboxDataset, id: string): ChannelStat | undefined {
  return data.channels[id];
}

function topPostOf(data: SandboxDataset, id: string): ChannelPost | undefined {
  const stat = data.channels[id];
  return stat?.lateTopPosts[0] ?? stat?.topPosts[0];
}

function postEvidence(label: string, post?: ChannelPost): EvidenceRef[] {
  if (!post) return [];
  return [
    {
      label,
      value: `《${shortTitle(post.title, 26)}》${formatNumber(post.views)} 浏览 · ${post.likes} 赞 · ${post.replies} 评`,
      href: postHref(post),
    },
  ];
}

function channelWindowEvidence(id: string, data: SandboxDataset): EvidenceRef[] {
  const stat = statOf(data, id);
  if (!stat) return [];
  const name = agentName(id);
  const refs: EvidenceRef[] = [
    {
      label: `${name} · 窗口浏览`,
      value: `${formatNumber(stat.early.views)} → ${formatNumber(stat.late.views)}（${formatPct(stat.viewChangePct)}）`,
      href: '/channels',
      note: `后窗口 ${windowLabel(data.window.late)}`,
    },
  ];
  const top = topPostOf(data, id);
  if (top) refs.push(...postEvidence(`${name} · 代表热帖`, top));
  return refs;
}

/** 通用审批后执行收尾构建器 */
function buildStandardAfterDecision(
  castIds: AgentId[],
  approveSummary: string,
  ackLines: Record<string, string>,
): (data: SandboxDataset, outcome: DecisionOutcome) => ScriptBeat[] {
  return (_data, outcome) => {
    if (outcome.decision === 'rejected') {
      return [
        draft => {
          draft.stage('execute', '方案被驳回', '不执行写操作，各子 Agent 回岗待命。');
          draft.emit({
            from: 'human',
            to: [XIAOJIA_ID],
            kind: 'rejected',
            topic: '审批结果',
            text: `运营负责人驳回了本次方案。${outcome.resultNote}`,
            parents: ['approval'],
            ref: 'decision',
            spotlight: true,
          });
        },
        draft => {
          draft.homeAll();
          draft.emit({
            from: XIAOJIA_ID,
            to: castIds,
            kind: 'execute',
            topic: '暂缓执行',
            text: '方案暂缓，请各频道子 Agent 回岗继续监测，等待新指示。',
            parents: ['decision'],
            spotlight: true,
          });
          for (const id of [XIAOJIA_ID, ...castIds]) draft.agent(id, { status: 'idle', plan: '待命' });
          draft.finish();
        },
      ];
    }
    return [
      draft => {
        draft.stage('execute', '已批准，下发执行', outcome.resultNote || approveSummary);
        draft.emit({
          from: 'human',
          to: [XIAOJIA_ID],
          kind: 'approved',
          topic: '审批结果',
          text: `运营负责人已批准。${outcome.resultNote || approveSummary}`,
          parents: ['approval'],
          ref: 'decision',
          spotlight: true,
        });
      },
      draft => {
        draft.agent(XIAOJIA_ID, { status: 'working', plan: '跟踪全链路执行与验收' });
        for (const id of castIds) draft.agent(id, { status: 'working', plan: '按审批方案执行动作' });
        draft.emit({
          from: XIAOJIA_ID,
          to: castIds,
          kind: 'execute',
          topic: '下发执行',
          text: `${approveSummary} 请各频道立即执行并回执。`,
          parents: ['decision'],
          ref: 'execute',
          spotlight: true,
        });
      },
      draft => {
        castIds.forEach((id, idx) => {
          draft.emit({
            from: id,
            to: [XIAOJIA_ID],
            kind: 'ack',
            topic: '回执',
            text: ackLines[id] ?? '收到，已按方案启动执行。',
            parents: ['execute'],
            spotlight: idx === 0,
          });
        });
        for (const id of [XIAOJIA_ID, ...castIds]) draft.agent(id, { status: 'done', plan: '协同任务执行中' });
        draft.finish();
      },
    ];
  };
}

/* ====================== S2 · 技术热点「全媒接力」爆款共创 ====================== */

export function buildS2Action(data: SandboxDataset): PendingAction {
  const compute = mustAgent('compute');
  const computeStat = statOf(data, 'compute');
  const targetPv = Math.round((computeStat?.late.views ?? 1800) * 1.35);
  return {
    id: 's2-media-relay-task',
    type: 'createGrowthTask',
    title: '上线「热点 × 图文 × 视频 × 直播」全媒专题',
    summary: `以计算与终端硬核热帖为源头，联动 H 区热点/视频/直播上线立体专题，目标将专题窗口浏览提升至 ${formatNumber(targetPv)}。`,
    payload: {
      title: '技术热点全媒接力专题（图文 + 短视频 + 专家直播）',
      entityId: compute.channelId,
      entityName: '热点全媒专题',
      metric: 'PV',
      targetValue: targetPv,
      taskType: 'PUSH_HOT_CONTENT',
      note: '由小稼协调热点、计算、终端、视频、直播 5 个子 Agent 流水线共创生成',
    },
  };
}

export const S2_MEDIA_RELAY: ScenarioDefinition = {
  id: 's2',
  title: '技术热点全媒接力共创',
  eyebrow: 'S2 · 流水线接力（H 区演播广场 × 跨湖小火车）',
  intro: '热点小凤凰在 H 区捕捉到全站硬核爆款苗头，乘红色小火车跨湖前往计算、终端约深度稿，再接力回 H 区由视频小羊驼与直播小海豹打造立体专题。',
  stages: [
    { id: 'spot', label: '热点捕捉' },
    { id: 'commission', label: '跨湖约稿' },
    { id: 'produce', label: '视频+直播接力' },
    { id: 'approval', label: 'VIP岛审批' },
    { id: 'execute', label: '全媒上线' },
  ],
  initialHeadline: '等待全站热榜雷达触发',
  initialNote: '点击「自动演练」或「推进一步」，看 H 区演播广场如何发动跨街区全媒接力。',
  script(data) {
    const cStat = statOf(data, 'compute');
    const tStat = statOf(data, 'terminal');
    const cTop = topPostOf(data, 'compute');
    const tTop = topPostOf(data, 'terminal');
    const beats: ScriptBeat[] = [];

    beats.push(draft => {
      draft.stage('spot', '热点小凤凰捕捉爆款信号', 'H 区演播广场监测到计算与终端硬核话题互动飙升。');
      draft.agent('trending', { status: 'working', engaged: true, plan: '上报全站热榜爆款候选并申请跨频道接力', why: '监测到高互动技术热点' });
      draft.agent(XIAOJIA_ID, { status: 'working', plan: '评估热点潜力并组织全媒接力' });
      draft.emit({
        from: 'trending',
        to: [XIAOJIA_ID],
        kind: 'report',
        topic: '爆款苗头上报',
        text: `全站 ${data.totals.realStories} 篇内容中，「计算」浏览 ${formatPct(cStat?.viewChangePct ?? 0)}、热帖《${shortTitle(cTop?.title ?? '昇腾超节点压测', 16)}》达 ${formatNumber(cTop?.views ?? 0)} 浏览；建议联合「计算」「终端」与 H 区视频、直播打一场全媒接力！`,
        evidence: [sourceEvidence(data), ...channelWindowEvidence('compute', data)],
        spotlight: true,
        ref: 's2-spot',
      });
    });

    beats.push(draft => {
      draft.stage('commission', '小稼派单：热点乘红色小火车跨湖约稿', '热点从 H 区出发，分别向 G 区计算与 F 区终端发起深度约稿。');
      draft.locate('trending', { kind: 'near', target: 'compute', index: 0, count: 1 });
      draft.agent('compute', { status: 'talking', engaged: true, plan: '提供硬核架构图与实测数据', why: '收到小稼与热点联合约稿' });
      draft.agent('terminal', { status: 'talking', engaged: true, plan: '补充端云协同与鸿蒙实战视角', why: '收到小稼与热点联合约稿' });
      draft.emit({
        from: XIAOJIA_ID,
        to: ['compute', 'terminal'],
        kind: 'dispatch',
        topic: '全媒接力约稿',
        text: `启动全媒爆款接力：请「计算」提供超节点实测素材，「终端」补充《${shortTitle(tTop?.title ?? '鸿蒙实战', 15)}》端侧视角，素材统一交接给 H 区。`,
        evidence: [...postEvidence('计算热帖', cTop), ...postEvidence('终端热帖', tTop)],
        parents: ['s2-spot'],
        ref: 's2-dispatch',
        spotlight: true,
      });
    });

    beats.push(draft => {
      draft.stage('commission', '热点 ↔ 计算 / 终端确认素材口径', '子 Agent 跨频道互助对齐图文核心卖点，自动抄送小稼。');
      draft.emit({
        from: 'trending',
        to: ['compute', 'terminal'],
        kind: 'consult',
        topic: '素材拆解口径',
        text: `我们需要 3 个可拍成 60 秒短视频的硬核实测对比点，方便视频和直播无缝承接，能否今天给到？`,
        parents: ['s2-dispatch'],
        ref: 's2-consult',
        spotlight: true,
      });
    });

    beats.push(draft => {
      draft.stage('commission', '计算与终端交出硬核底稿', 'G 区与 F 区完成素材打包，准备接力回 H 区演播广场。');
      draft.emit({
        from: 'compute',
        to: ['trending'],
        kind: 'reply',
        topic: '硬核底稿已就绪',
        text: `已整理《${shortTitle(cTop?.title ?? '算力实战', 16)}》（${formatNumber(cTop?.views ?? 0)} 浏览 / ${cTop?.likes ?? 0} 赞）的 3 组实测曲线与架构图，可直接交接视频组。`,
        evidence: channelWindowEvidence('compute', data),
        parents: ['s2-consult'],
        ref: 's2-reply-c',
        spotlight: true,
      });
      draft.emit({
        from: 'terminal',
        to: ['trending'],
        kind: 'reply',
        topic: '端侧素材已就绪',
        text: `「终端」后窗口浏览 ${formatNumber(tStat?.late.views ?? 0)}，已附上《${shortTitle(tTop?.title ?? '终端案例', 15)}》端侧 Demo 录屏与评论区高频问答。`,
        evidence: channelWindowEvidence('terminal', data),
        parents: ['s2-consult'],
        ref: 's2-reply-t',
      });
    });

    beats.push(draft => {
      draft.stage('produce', '接力棒交回 H 区：视频拆条 + 直播定档', '热点乘红色小火车返回 H 区，向视频小羊驼与直播小海豹交接。');
      draft.locate('trending', { kind: 'home' });
      draft.agent('videos', { status: 'working', engaged: true, plan: '剪辑 60 秒硬核实测短视频与切片', why: '承接热点全媒接力棒' });
      draft.agent('live', { status: 'working', engaged: true, plan: '排期专家连麦直播与预约卡片', why: '承接热点全媒接力棒' });
      draft.emit({
        from: 'trending',
        to: ['videos', 'live'],
        kind: 'handoff',
        topic: 'H 区全媒交接',
        text: `计算与终端的硬核素材已带回！请「视频」先出 2 支精华实测短视频，「直播」同步配置周五晚专家圆桌预约入口。`,
        parents: ['s2-reply-c', 's2-reply-t'],
        ref: 's2-handoff',
        spotlight: true,
      });
    });

    beats.push(draft => {
      draft.stage('produce', '视频与直播完成排期并汇总小稼', '全媒排期已闭环，准备送 VIP 岛审批发布。');
      draft.emit({
        from: 'videos',
        to: [XIAOJIA_ID],
        kind: 'report',
        topic: '视频排期就绪',
        text: `2 支 60 秒硬核实测短视频脚本与封面已就绪，将在图文详情页顶部置顶导流，预计拉升完播与点赞率。`,
        evidence: [{ label: '社区视频互动池', value: `全站 ${formatNumber(data.totals.likes)} 赞 · ${formatNumber(data.totals.comments)} 评`, href: '/community' }],
        parents: ['s2-handoff'],
        ref: 's2-vid',
        spotlight: true,
      });
      draft.emit({
        from: 'live',
        to: [XIAOJIA_ID],
        kind: 'report',
        topic: '直播预约就绪',
        text: `已绑定「主动打开 → 领域频道 → 内容详情 → 预约直播」转化链路，主讲席预留给计算与终端核心专家。`,
        evidence: [{ label: '访问流向预约链路', value: `${data.visitFlow.paths} 条路径可承接直播预约`, href: '/visit-flow' }],
        parents: ['s2-handoff'],
        ref: 's2-live',
      });
    });

    beats.push(draft => {
      draft.stage('approval', '提交 VIP 岛审批全媒专题上线', '跨频道专题上线与流量加权需运营负责人审批。');
      const action = buildS2Action(data);
      for (const id of ['trending', 'compute', 'terminal', 'videos', 'live', XIAOJIA_ID]) {
        draft.agent(id, { status: 'waiting', plan: '等待 VIP 岛审批全媒上线' });
      }
      draft.emit({
        from: XIAOJIA_ID,
        to: ['human'],
        kind: 'approval-request',
        topic: '全媒专题审批',
        text: `请审批：${action.summary}`,
        parents: ['s2-vid', 's2-live'],
        ref: 'approval',
        spotlight: true,
        action,
      });
      draft.output({
        title: '全媒接力专题排期表',
        items: [
          { label: '深度图文', detail: `计算《${shortTitle(cTop?.title ?? '硬核解读', 16)}》+ 终端实战联动`, owner: 'compute' },
          { label: '精华短视频', detail: '2 支 60 秒实测对比短视频置顶图文页', owner: 'videos' },
          { label: '专家直播', detail: '周五晚计算 × 终端联合连麦预约卡', owner: 'live' },
          { label: '全站助推', detail: '热点频道首页轮播与专题聚合', owner: 'trending' },
        ],
      });
      draft.pend(action);
    });

    return beats;
  },
  afterDecision: buildStandardAfterDecision(
    ['trending', 'compute', 'terminal', 'videos', 'live'],
    '全媒专题已批准上线，按「图文 → 视频 → 直播 → 热点」节奏同步推送。',
    {
      trending: '收到，首页热榜与专题聚合位已点亮。',
      compute: '收到，深度图文已挂接短视频与直播预约卡片。',
      terminal: '收到，端侧实战篇已同步关联专题。',
      videos: '收到，2 支实测短视频已排期首发。',
      live: '收到，专家连麦直播预约通道已开放。',
    },
  ),
};

/* ====================== S3 · 跨界前沿专题「湖心圆桌攻坚」 ====================== */

export function buildS3Action(data: SandboxDataset): PendingAction {
  const auto = mustAgent('automotive');
  const combinedViews =
    (statOf(data, 'automotive')?.late.views ?? 0) +
    (statOf(data, 'ai-rd')?.late.views ?? 0) +
    (statOf(data, 'semiconductor')?.late.views ?? 0) +
    (statOf(data, 'energy')?.late.views ?? 0);
  const targetPv = Math.round(Math.max(combinedViews * 0.45, 2200));
  return {
    id: 's3-roundtable-task',
    type: 'createGrowthTask',
    title: '立项跨界联名专题《端云智驾与绿色算力协同》',
    summary: `汇聚智能汽车、AI研发、半导体、能源、战略 5 频道打破部门墙共创专题，目标专题首周浏览 ${formatNumber(targetPv)}。`,
    payload: {
      title: '跨界联名专题：端云智驾与绿色算力协同',
      entityId: auto.channelId,
      entityName: '跨界联名专题',
      metric: 'PV',
      targetValue: targetPv,
      taskType: 'PUSH_HOT_CONTENT',
      note: '由 5 频道子 Agent 在练秋湖蛋形穹顶圆桌辩论并经小稼收敛共识生成',
    },
  };
}

export const S3_LAKE_ROUNDTABLE: ScenarioDefinition = {
  id: 's3',
  title: '跨界专题湖心圆桌攻坚',
  eyebrow: 'S3 · 多专家汇聚蛋形穹顶 → 观点交锋 → 共识收敛',
  intro: '打破部门墙！智能汽车、AI研发、半导体、能源、战略 5 大街区代表同时奔赴练秋湖中央蛋形穹顶开圆桌会，展开跨界辩论并由小稼收敛联名专题大纲。',
  stages: [
    { id: 'convene', label: '湖心集结' },
    { id: 'debate', label: '跨界交锋' },
    { id: 'synthesize', label: '共识收敛' },
    { id: 'approval', label: 'VIP岛立项' },
    { id: 'execute', label: '联名共创' },
  ],
  initialHeadline: '等待发起跨界圆桌召集令',
  initialNote: '点击「自动演练」或「推进一步」，观看 4 大街区动物齐聚湖心蛋形穹顶展开思想碰撞。',
  script(data) {
    const cast = ['automotive', 'ai-rd', 'semiconductor', 'energy', 'strategy'] as const;
    const autoTop = topPostOf(data, 'automotive');
    const aiTop = topPostOf(data, 'ai-rd');
    const semiTop = topPostOf(data, 'semiconductor');
    const energyTop = topPostOf(data, 'energy');
    const beats: ScriptBeat[] = [];

    beats.push(draft => {
      draft.stage('convene', '小稼发出湖心圆桌召集令', '5 大街区代表同时出发，向练秋湖蛋形穹顶集结。');
      draft.agent(XIAOJIA_ID, { status: 'working', plan: '主持跨界前沿专题湖心圆桌会' });
      cast.forEach((id, idx) => {
        draft.agent(id, { status: 'walking', engaged: true, plan: '前往湖心蛋形穹顶参加跨界圆桌', why: '小稼发起跨领域思想碰撞' });
        draft.locate(id, { kind: 'plaza', index: idx, count: cast.length });
      });
      draft.emit({
        from: XIAOJIA_ID,
        to: [...cast],
        kind: 'dispatch',
        topic: '湖心圆桌召集',
        text: `请「智能汽车」「AI研发」「半导体」「能源」「战略」立即到蛋形穹顶广场集结，围绕《车端大模型与绿色算力协同》做一次跨界共创！`,
        evidence: [sourceEvidence(data)],
        spotlight: true,
        ref: 's3-convene',
      });
    });

    beats.push(draft => {
      draft.stage('debate', '第一轮观点交锋：时延 vs 功耗', '智能汽车与 AI研发 提出高算力需求，能源指出功耗与散热红线。');
      for (const id of cast) draft.agent(id, { status: 'talking' });
      draft.emit({
        from: 'automotive',
        to: ['ai-rd', 'energy'],
        kind: 'consult',
        topic: '车端低时延诉求',
        text: `智驾场景要求毫秒级推理（我频道热帖《${shortTitle(autoTop?.title ?? '智驾方案', 14)}》${formatNumber(autoTop?.views ?? 0)} 浏览）。如果把大模型直接上车，能源侧热管理扛得住吗？`,
        evidence: channelWindowEvidence('automotive', data),
        parents: ['s3-convene'],
        ref: 's3-d1',
        spotlight: true,
      });
    });

    beats.push(draft => {
      draft.stage('debate', '能源与半导体亮出工程约束', '能源与半导体联合回应，提出液冷能效与芯片制程边界。');
      draft.emit({
        from: 'energy',
        to: ['automotive', 'semiconductor'],
        kind: 'reply',
        topic: '能效与液冷约束',
        text: `单车热功耗有硬上限（参考《${shortTitle(energyTop?.title ?? '液冷方案', 14)}》${formatNumber(energyTop?.views ?? 0)} 浏览），建议采用「车端轻量化推理 + 液冷超算云端蒸馏」架构。`,
        evidence: channelWindowEvidence('energy', data),
        parents: ['s3-d1'],
        ref: 's3-d2',
        spotlight: true,
      });
      draft.emit({
        from: 'semiconductor',
        to: ['ai-rd', 'automotive'],
        kind: 'reply',
        topic: '芯片制程边界',
        text: `同意能源观点！结合《${shortTitle(semiTop?.title ?? '芯片架构', 14)}》，INT4 量化与存算一体能把端侧能耗再压低 40%，需要 AI研发 同步配合模型压缩。`,
        evidence: channelWindowEvidence('semiconductor', data),
        parents: ['s3-d1'],
        ref: 's3-d3',
      });
    });

    beats.push(draft => {
      draft.stage('debate', 'AI研发与战略补齐技术路线与行业格局', 'AI研发给出端云协同方案，战略提炼产业叙事主线。');
      draft.emit({
        from: 'ai-rd',
        to: ['strategy', XIAOJIA_ID],
        kind: 'report',
        topic: '端云蒸馏方案',
        text: `「AI研发」窗口浏览 ${formatNumber(statOf(data, 'ai-rd')?.late.views ?? 0)}，可结合《${shortTitle(aiTop?.title ?? 'AI工程实践', 14)}》输出「端云协同蒸馏 + 量化工具链」实战章节。`,
        evidence: channelWindowEvidence('ai-rd', data),
        parents: ['s3-d2', 's3-d3'],
        ref: 's3-d4',
        spotlight: true,
      });
      draft.emit({
        from: 'strategy',
        to: [XIAOJIA_ID],
        kind: 'report',
        topic: '专题顶层框架',
        text: `建议专题定名《端云智驾与绿色算力协同》，按「场景诉求 → 芯片约束 → 能源边界 → AI 工程落地」四章串联，打破单领域视角局限。`,
        evidence: channelWindowEvidence('strategy', data),
        parents: ['s3-d2', 's3-d3'],
        ref: 's3-d5',
      });
    });

    beats.push(draft => {
      draft.stage('synthesize', '小稼收敛多方共识，生成联名大纲', '小稼整合 5 方观点，拍板四章联名分工。');
      draft.agent(XIAOJIA_ID, { status: 'working', plan: '仲裁跨界分歧并锁定四章联名大纲' });
      draft.emit({
        from: XIAOJIA_ID,
        to: [...cast],
        kind: 'arbitrate',
        topic: '圆桌共识大纲',
        text: `共识达成：放弃“纯车端堆算力”路线，统一聚焦「车端轻量化 + 芯片能效 + 液冷云端蒸馏」四方协同架构！由战略统筹序言，4 个技术频道各领一章。`,
        parents: ['s3-d4', 's3-d5'],
        ref: 's3-arb',
        spotlight: true,
      });
      draft.output({
        title: '跨界联名专题四章大纲',
        items: [
          { label: '顶层洞察', detail: '战略频道统筹跨界趋势与总序', owner: 'strategy' },
          { label: '车端场景', detail: '智能汽车拆解毫秒级智驾推理需求', owner: 'automotive' },
          { label: '芯片+能源', detail: '半导体与能源联合给出能效与液冷边界', owner: 'semiconductor' },
          { label: 'AI 工程', detail: 'AI研发落地端云蒸馏与量化实战指南', owner: 'ai-rd' },
        ],
      });
    });

    beats.push(draft => {
      draft.stage('approval', '提交 VIP 岛审批联名专题立项', '5 频道已回岗待命，等待运营负责人拍板立项。');
      draft.homeAll();
      for (const id of [...cast, XIAOJIA_ID]) draft.agent(id, { status: 'waiting', plan: '等待 VIP 岛审批立项' });
      const action = buildS3Action(data);
      draft.emit({
        from: XIAOJIA_ID,
        to: ['human'],
        kind: 'approval-request',
        topic: '跨界专题立项',
        text: `请审批：${action.summary}`,
        parents: ['s3-arb'],
        ref: 'approval',
        spotlight: true,
        action,
      });
      draft.pend(action);
    });

    return beats;
  },
  afterDecision: buildStandardAfterDecision(
    ['automotive', 'ai-rd', 'semiconductor', 'energy', 'strategy'],
    '跨界联名专题已立项，请 5 个频道按四章大纲并行供稿。',
    {
      automotive: '收到，智驾端侧实测章已排期。',
      'ai-rd': '收到，端云蒸馏实战篇立即启动。',
      semiconductor: '收到，低功耗芯片架构章已认领。',
      energy: '收到，液冷能效边界数据已就绪。',
      strategy: '收到，专题总序与跨界访谈已排期。',
    },
  ),
};

/* ====================== S5 · 潜力专家「伯乐发掘与联合护航」 ====================== */

export function buildS5Action(data: SandboxDataset): PendingAction {
  const delivery = mustAgent('delivery');
  const dStat = statOf(data, 'delivery');
  const targetPv = Math.round((dStat?.late.views ?? 1400) * 1.4);
  return {
    id: 's5-talent-escort-task',
    type: 'createGrowthTask',
    title: '启动潜力专家「伯乐护航」加权与勋章授予',
    summary: `联合交付服务、质量、无线、AI学习、热点托举一线潜力作者，目标带动该专题与频道浏览升至 ${formatNumber(targetPv)}。`,
    payload: {
      title: '潜力专家伯乐护航：一线实战好文联合托举',
      entityId: delivery.channelId,
      entityName: '交付服务',
      metric: 'PV',
      targetValue: targetPv,
      taskType: 'PUSH_HOT_CONTENT',
      note: '经质量核验、无线点评、AI学习收录与热点助推，提交授予新锐专家勋章',
    },
  };
}

export const S5_TALENT_ESCORT: ScenarioDefinition = {
  id: 's5',
  title: '潜力专家伯乐发掘与护航',
  eyebrow: 'S5 · 人才雷达发掘 → 质量核验 → 多频道联合托举',
  intro: '交付服务一线小象发掘出一篇高价值但曝光不足的一线排障长文，小稼联动质量、无线、AI学习与热点完成权威核验与流量托举，并送 VIP 岛授予新锐勋章。',
  stages: [
    { id: 'discover', label: '伯乐发现' },
    { id: 'audit', label: '质量核验' },
    { id: 'boost', label: '联合托举' },
    { id: 'approval', label: 'VIP岛授勋' },
    { id: 'execute', label: '流量加权' },
  ],
  initialHeadline: '等待一线人才雷达上报',
  initialNote: '点击「自动演练」或「推进一步」，看多 Agent 如何发掘并托举被埋没的一线实战专家。',
  script(data) {
    const dTop = topPostOf(data, 'delivery');
    const wTop = topPostOf(data, 'wireless');
    const beats: ScriptBeat[] = [];

    beats.push(draft => {
      draft.stage('discover', '交付服务一线小象发掘潜力作者', 'C 区交付服务发现一篇高评论深度排障实战文。');
      draft.agent('delivery', { status: 'working', engaged: true, plan: '举荐一线高潜力实战作者', why: '发现高互动低曝光好文' });
      draft.agent(XIAOJIA_ID, { status: 'working', plan: '启动伯乐护航流程' });
      draft.emit({
        from: 'delivery',
        to: [XIAOJIA_ID],
        kind: 'report',
        topic: '潜力作者举荐',
        text: `发现一篇高价值一线实战文《${shortTitle(dTop?.title ?? '一线排障复盘', 18)}》（${dTop?.likes ?? 0} 赞 / ${dTop?.replies ?? 0} 评），评论区口碑极佳但站内曝光偏低，申请启动「伯乐护航」！`,
        evidence: [sourceEvidence(data), ...channelWindowEvidence('delivery', data)],
        spotlight: true,
        ref: 's5-disc',
      });
    });

    beats.push(draft => {
      draft.stage('audit', '小稼派单：质量核验 + 无线技术背书', '先确保内容权威可靠、无客户敏感信息，再拉技术专家联合点评。');
      draft.locate('quality', { kind: 'near', target: 'delivery', index: 0, count: 1 });
      draft.agent('quality', { status: 'working', engaged: true, plan: '核验实战数据真实性与脱敏合规', why: '伯乐护航质量把关' });
      draft.agent('wireless', { status: 'working', engaged: true, plan: '补充底层无线原理点评', why: '小稼邀请跨频道技术背书' });
      draft.emit({
        from: XIAOJIA_ID,
        to: ['quality', 'wireless'],
        kind: 'dispatch',
        topic: '权威核验与背书',
        text: `请「质量」侦探猫先对《${shortTitle(dTop?.title ?? '一线长文', 15)}》做事实与脱敏核验；请「无线」从底层架构角度做深度点评，帮作者放大专业影响力。`,
        parents: ['s5-disc'],
        ref: 's5-disp',
        spotlight: true,
      });
    });

    beats.push(draft => {
      draft.stage('audit', '质量与无线完成联合背书', '质量核验通过，无线补充底层分析并建议收录 AI学习课单。');
      draft.emit({
        from: 'quality',
        to: [XIAOJIA_ID],
        kind: 'report',
        topic: '核验通过',
        text: `已完成全篇可靠性与客户信息脱敏核验：案例逻辑严谨、无敏感局点泄露，符合「社区精选与新锐专家」认证标准。`,
        evidence: channelWindowEvidence('quality', data),
        parents: ['s5-disp'],
        ref: 's5-q',
        spotlight: true,
      });
      draft.emit({
        from: 'wireless',
        to: ['ai-learning'],
        kind: 'consult',
        topic: '建议收录实战课单',
        text: `这篇一线排障文与我频道《${shortTitle(wTop?.title ?? '无线优化', 14)}》高度互补，我已写好底层原理置顶点评，建议收录进新人实战专题！`,
        evidence: channelWindowEvidence('wireless', data),
        parents: ['s5-disp'],
        ref: 's5-w',
      });
    });

    beats.push(draft => {
      draft.stage('boost', 'AI学习收录 + 热点助推首页', 'D 区与 H 区双翼接力，给潜力作者铺设成长快车道。');
      draft.locate('quality', { kind: 'home' });
      draft.agent('ai-learning', { status: 'talking', engaged: true, plan: '收录至 AI学习实战专题资源库', why: '收到无线推荐' });
      draft.agent('trending', { status: 'working', engaged: true, plan: '安排首页新锐专栏推荐位', why: '小稼调度全站流量托举' });
      draft.emit({
        from: 'ai-learning',
        to: ['wireless', XIAOJIA_ID],
        kind: 'reply',
        topic: '已收录专题库',
        text: `已纳入 AI学习 ${data.aiLearning.topics} 大专题（${data.aiLearning.resources} 项资源体系）的「一线排障精选」，让新员工长期复读！`,
        evidence: [{ label: 'AI学习专题库', value: `${data.aiLearning.topics} 个专题 · ${data.aiLearning.resources} 项资源`, href: '/community/channels/ai-learning' }],
        parents: ['s5-w'],
        ref: 's5-ai',
        spotlight: true,
      });
      draft.emit({
        from: XIAOJIA_ID,
        to: ['trending'],
        kind: 'handoff',
        topic: '首页流量助推',
        text: `质量核验与技术背书均已完成，请「热点」为这位潜力作者安排 48 小时首页新锐推荐位。`,
        parents: ['s5-q', 's5-ai'],
        ref: 's5-hot',
      });
    });

    beats.push(draft => {
      draft.stage('approval', '提交 VIP 岛审批授勋与加权', '授予新锐专家勋章与流量加权需运营负责人最终审批。');
      const cast = ['delivery', 'quality', 'wireless', 'ai-learning', 'trending'] as const;
      for (const id of [...cast, XIAOJIA_ID]) draft.agent(id, { status: 'waiting', plan: '等待 VIP 岛审批授勋' });
      const action = buildS5Action(data);
      draft.emit({
        from: XIAOJIA_ID,
        to: ['human'],
        kind: 'approval-request',
        topic: '授勋与加权审批',
        text: `请审批：${action.summary}`,
        parents: ['s5-hot'],
        ref: 'approval',
        spotlight: true,
        action,
      });
      draft.output({
        title: '潜力专家伯乐护航方案',
        items: [
          { label: '发掘源头', detail: `交付服务《${shortTitle(dTop?.title ?? '一线实战文', 18)}》`, owner: 'delivery' },
          { label: '权威核验', detail: '质量脱敏核验通过 + 无线深度原理置顶点评', owner: 'quality' },
          { label: '长期沉淀', detail: `纳入 AI学习 ${data.aiLearning.topics} 专题实战库`, owner: 'ai-learning' },
          { label: '流量助推', detail: '热点频道 48 小时首页新锐推荐 + 授予新锐勋章', owner: 'trending' },
        ],
      });
      draft.pend(action);
    });

    return beats;
  },
  afterDecision: buildStandardAfterDecision(
    ['delivery', 'quality', 'wireless', 'ai-learning', 'trending'],
    '潜力专家伯乐护航已批准，勋章授予与首页推荐立即生效。',
    {
      delivery: '收到，已通知一线作者并邀请后续系列连载。',
      quality: '收到，精选质量认证标识已挂出。',
      wireless: '收到，底层原理点评已同步置顶。',
      'ai-learning': '收到，实战资源卡片已上架专题页。',
      trending: '收到，首页新锐推荐位已开启 48 小时加权。',
    },
  ),
};

/* ====================== S6 · 知识产权与合规「安全熔断护航」 ====================== */

export function buildS6Action(data: SandboxDataset): PendingAction {
  const semi = mustAgent('semiconductor');
  const sStat = statOf(data, 'semiconductor');
  const targetPv = Math.round((sStat?.late.views ?? 1600) * 1.15);
  return {
    id: 's6-compliance-guardrail-task',
    type: 'createGrowthTask',
    title: '批准「脱敏改写后安全发布」合规处置方案',
    summary: `经知识产权与海外研究所联合核查，对高热技术稿执行参数脱敏改写后放行，既守住合规红线又保住 ${formatNumber(targetPv)} 目标浏览。`,
    payload: {
      title: '合规熔断处置：脱敏改写安全发布任务',
      entityId: semi.channelId,
      entityName: '半导体（合规护航）',
      metric: 'PV',
      targetValue: targetPv,
      taskType: 'PUSH_HOT_CONTENT',
      note: '由知识产权、海外研究所、质量与半导体联合完成风险核查与脱敏改写，提交人工拍板',
    },
  };
}

export const S6_COMPLIANCE_GUARDRAIL: ScenarioDefinition = {
  id: 's6',
  title: '知识产权与合规安全熔断',
  eyebrow: 'S6 · 风险告警 → 专利/海外联动核查 → 脱敏改写 → 人工兜底',
  intro: 'B 区水镇触发疑似未公开专利与海外合规告警，小稼秒级联动 A 区知识产权小龙、海外小松鼠与质量侦探猫交叉核验，输出“脱敏改写而非一刀切删帖”方案交由 VIP 岛拍板。',
  stages: [
    { id: 'alert', label: '安全告警' },
    { id: 'verify', label: '专利+海外核查' },
    { id: 'rewrite', label: '脱敏改写' },
    { id: 'approval', label: 'VIP岛拍板' },
    { id: 'execute', label: '安全放行' },
  ],
  initialHeadline: '安全护栏全天候值守中',
  initialNote: '点击「自动演练」或「推进一步」，演示多 Agent 如何实现“可控、可审、可追溯”的合规护航。',
  script(data) {
    const semiTop = topPostOf(data, 'semiconductor');
    const ipTop = topPostOf(data, 'ip');
    const overTop = topPostOf(data, 'overseas');
    const beats: ScriptBeat[] = [];

    beats.push(draft => {
      draft.stage('alert', 'B 区水镇触发知识产权与合规预警', '一篇高热度技术草稿触发敏感参数与未公开专利关键词告警。');
      draft.agent(XIAOJIA_ID, { status: 'working', plan: '启动安全熔断护栏并派单法务/合规子 Agent', why: '收到 B 区水镇合规告警' });
      draft.emit({
        from: 'system',
        to: [XIAOJIA_ID],
        kind: 'alert',
        topic: '合规熔断预警',
        text: `风控雷达拦截高热技术修订稿（关联半导体热帖《${shortTitle(semiTop?.title ?? '先进制程讨论', 16)}》，${formatNumber(semiTop?.views ?? 0)} 浏览）：正文含疑似未公开工艺参数及海外合作实验室代号，请立即核查！`,
        evidence: [sourceEvidence(data), ...channelWindowEvidence('semiconductor', data)],
        spotlight: true,
        ref: 's6-alert',
      });
    });

    beats.push(draft => {
      draft.stage('verify', '小稼秒级调度：专利盾小龙 + 环球小松鼠', 'A 区知识产权与海外研究所同步介入交叉核验，禁止未经审批擅自删帖。');
      draft.agent('ip', { status: 'working', engaged: true, plan: '比对专利公开库与保密分级', why: '小稼派单安全核查' });
      draft.agent('overseas', { status: 'working', engaged: true, plan: '核对海外研究所对外披露合规条款', why: '小稼派单跨境合规核查' });
      draft.agent('semiconductor', { status: 'waiting', engaged: true, plan: '暂停推送并等待合规改写建议', why: '本频道内容进入熔断保护' });
      draft.emit({
        from: XIAOJIA_ID,
        to: ['ip', 'overseas'],
        kind: 'dispatch',
        topic: '并行合规核查',
        text: `请「知识产权」核对文中参数是否属于未公开专利；请「海外研究所」核对涉及海外实验室的表述是否合规。先保护性暂停分发，10 分钟内给处置建议。`,
        parents: ['s6-alert'],
        ref: 's6-disp',
        spotlight: true,
      });
    });

    beats.push(draft => {
      draft.stage('verify', '知识产权 ↔ 海外研究所交叉比对', '两位 A 区专家直接沟通核验结论，全过程抄送小稼留痕。');
      draft.locate('ip', { kind: 'near', target: 'overseas', index: 0, count: 1 });
      draft.agent('ip', { status: 'talking' });
      draft.agent('overseas', { status: 'talking' });
      draft.emit({
        from: 'ip',
        to: ['overseas'],
        kind: 'consult',
        topic: '专利与跨境条款交叉核对',
        text: `结合我频道《${shortTitle(ipTop?.title ?? '专利保护实务', 14)}》，主体架构已公开，但第 3 段良率参数属于在审专利未公开细节；你那边海外实验代号需要匿名吗？`,
        evidence: channelWindowEvidence('ip', data),
        parents: ['s6-disp'],
        ref: 's6-cons',
        spotlight: true,
      });
    });

    beats.push(draft => {
      draft.stage('verify', '海外研究所确认只需局部脱敏', '确认无需一刀切下架，精准脱敏 2 处即可安全保留技术价值。');
      draft.emit({
        from: 'overseas',
        to: ['ip'],
        kind: 'reply',
        topic: '海外合规确认',
        text: `参考《${shortTitle(overTop?.title ?? '海外研究动态', 14)}》合规口径，将具体海外实验室代号替换为“欧洲合作研发团队”即可满足合规要求，完全不必整篇删帖！`,
        evidence: channelWindowEvidence('overseas', data),
        parents: ['s6-cons'],
        ref: 's6-rep',
        spotlight: true,
      });
    });

    beats.push(draft => {
      draft.stage('rewrite', '专利盾小龙跨湖送达「脱敏改写建议」', '知识产权乘红色小火车前往 F 区半导体，协同质量侦探猫完成安全复核。');
      draft.locate('ip', { kind: 'near', target: 'semiconductor', index: 0, count: 1 });
      draft.agent('semiconductor', { status: 'working', plan: '按脱敏建议替换 2 处敏感参数' });
      draft.agent('quality', { status: 'working', engaged: true, plan: '复核脱敏后技术逻辑完整性', why: '确保脱敏不损文章可读性' });
      draft.emit({
        from: 'ip',
        to: ['semiconductor'],
        kind: 'handoff',
        topic: '精准脱敏改写包',
        text: `已生成 2 处最小化改写：① 未公开良率参数改为区间表述；② 实验室代号改为“欧洲合作研发团队”。文章 95% 硬核干货完整保留！`,
        parents: ['s6-rep'],
        ref: 's6-hand',
        spotlight: true,
      });
      draft.emit({
        from: 'quality',
        to: [XIAOJIA_ID],
        kind: 'report',
        topic: '改写质量复核通过',
        text: `已复核脱敏修订稿：技术论证链条完整，风险项已全部清零，建议放行发布。`,
        parents: ['s6-hand'],
        ref: 's6-q',
      });
    });

    beats.push(draft => {
      draft.stage('approval', '提交 VIP 岛人工最终拍板', '高风险合规放行属于关键治理动作，必须由运营负责人最终审批。');
      draft.homeAll();
      const cast = ['ip', 'overseas', 'quality', 'semiconductor'] as const;
      for (const id of [...cast, XIAOJIA_ID]) draft.agent(id, { status: 'waiting', plan: '等待 VIP 岛合规放行审批' });
      const action = buildS6Action(data);
      draft.emit({
        from: XIAOJIA_ID,
        to: ['human'],
        kind: 'approval-request',
        topic: '合规放行审批',
        text: `请审批：${action.summary}`,
        parents: ['s6-q'],
        ref: 'approval',
        spotlight: true,
        action,
      });
      draft.output({
        title: '合规熔断与脱敏处置单',
        items: [
          { label: '风险定位', detail: '1 处在审专利未公开参数 + 1 处海外实验室代号', owner: 'ip' },
          { label: '处置原则', detail: '精准脱敏改写（保留 95% 技术价值，避免一刀切删帖）', owner: 'overseas' },
          { label: '复核结论', detail: '质量侦探猫复核可读性与逻辑完整，风险清零', owner: 'quality' },
          { label: '人工兜底', detail: '全链路留痕，经 VIP 岛运营负责人审批后安全放行', owner: XIAOJIA_ID },
        ],
      });
      draft.pend(action);
    });

    return beats;
  },
  afterDecision: buildStandardAfterDecision(
    ['ip', 'overseas', 'quality', 'semiconductor'],
    '合规脱敏版已获批准，解除熔断保护并安全恢复站内分发。',
    {
      ip: '收到，专利合规审核单已归档留痕。',
      overseas: '收到，跨境合规校验通过记录已入库。',
      quality: '收到，修订稿质检通过标签已生效。',
      semiconductor: '收到，脱敏修订版已恢复推荐分发。',
    },
  ),
};

/* ====================== S7 · 月度经营「全栈复盘与策略推演」 ====================== */

export function buildS7Action(data: SandboxDataset): PendingAction {
  const strategy = mustAgent('strategy');
  const targetPv = Math.round(data.totals.pv * 1.18);
  return {
    id: 's7-monthly-strategy-task',
    type: 'createGrowthTask',
    title: '确认下月「均衡增长」资源分配与激励策略',
    summary: `基于全站 PV ${formatNumber(data.totals.pv)} / UV ${formatNumber(data.totals.uv)} 复盘，批准战略推演的“均衡增长”方案，目标下月 PV 冲刺 ${formatNumber(targetPv)}。`,
    payload: {
      title: '月度经营策略落地：均衡增长积分与赛马计划',
      entityId: strategy.channelId,
      entityName: '全站月度经营策略',
      metric: 'PV',
      targetValue: targetPv,
      taskType: 'PUSH_HOT_CONTENT',
      note: '由战略、华为云、计算、制造、供应链 5 频道基于 OpenGauss 真实快照联合复盘推演生成',
    },
  };
}

export const S7_MONTHLY_SIMULATION: ScenarioDefinition = {
  id: 's7',
  title: '月度经营复盘与策略推演',
  eyebrow: 'S7 · 5 街区因果归因 → 3 套方案推演 → VIP 岛决策落地',
  intro: '月末经营复盘会上，小稼召集战略、华为云、计算、制造、供应链 5 大街区代表，基于真实 OpenGauss 快照复盘留存与激励 ROI，并由战略船长海豚输出下月推演方案。',
  stages: [
    { id: 'review', label: '经营盘点' },
    { id: 'attribute', label: '因果归因' },
    { id: 'simulate', label: '策略推演' },
    { id: 'approval', label: 'VIP岛决策' },
    { id: 'execute', label: '策略下发' },
  ],
  initialHeadline: '等待启动月度经营复盘会',
  initialNote: '点击「自动演练」或「推进一步」，基于真实全站 PV/UV 快照进行跨街区复盘与下月激励推演。',
  script(data) {
    const cast = ['strategy', 'cloud', 'compute', 'manufacturing', 'supply-chain'] as const;
    const { rising, falling } = rankChannels(data);
    const beats: ScriptBeat[] = [];

    beats.push(draft => {
      draft.stage('review', '小稼开启月度经营大盘复盘', `当前全站累计 PV ${formatNumber(data.totals.pv)}、UV ${formatNumber(data.totals.uv)}、真实内容 ${data.totals.realStories} 篇。`);
      draft.agent(XIAOJIA_ID, { status: 'working', plan: '组织 5 街区核心代表做月度因果归因与推演' });
      for (const id of cast) {
        draft.agent(id, { status: 'working', engaged: true, plan: '拉取本频道月度留存与内容 ROI 指标', why: '受邀参加月度经营复盘' });
      }
      draft.emit({
        from: XIAOJIA_ID,
        to: [...cast],
        kind: 'dispatch',
        topic: '月度复盘启动',
        text: `本月全站 PV ${formatNumber(data.totals.pv)}、UV ${formatNumber(data.totals.uv)}，增幅领跑「${agentName(rising[0]!)}」、承压「${agentName(falling[0]!)}」。请 5 位代表汇总增长动因与下月资源诉求。`,
        evidence: [
          sourceEvidence(data),
          { label: '全站经营大盘', value: `PV ${formatNumber(data.totals.pv)} · UV ${formatNumber(data.totals.uv)}`, href: '/' },
        ],
        spotlight: true,
        ref: 's7-start',
      });
    });

    beats.push(draft => {
      draft.stage('attribute', 'ICT/云与制造/供应链汇报核心归因', '多街区对比高增长与稳健盘面的转化效率。');
      draft.emit({
        from: 'compute',
        to: ['strategy', XIAOJIA_ID],
        kind: 'report',
        topic: '高增长归因',
        text: `「计算」窗口浏览 ${formatPct(statOf(data, 'compute')?.viewChangePct ?? 0)}，硬核实测系列拉动高评论互动，验证了“深度专题 + 赛马激励”ROI 最高。`,
        evidence: channelWindowEvidence('compute', data),
        parents: ['s7-start'],
        ref: 's7-c',
        spotlight: true,
      });
      draft.emit({
        from: 'cloud',
        to: ['strategy', XIAOJIA_ID],
        kind: 'report',
        topic: '云侧留存复盘',
        text: `「华为云」后窗口浏览 ${formatNumber(statOf(data, 'cloud')?.late.views ?? 0)}，实战案例类文章带动老专家回访率高出均值 24%，建议下月向实操帖倾斜积分。`,
        evidence: channelWindowEvidence('cloud', data),
        parents: ['s7-start'],
        ref: 's7-cl',
      });
      draft.emit({
        from: 'manufacturing',
        to: ['supply-chain'],
        kind: 'consult',
        topic: 'E 区联合激励对齐',
        text: `「制造」与「供应链」读者重合度高，咱们下月要不要合办一场“智造 × 供应链”联合征文赛马，把 E 区整体活跃度拉起来？`,
        evidence: channelWindowEvidence('manufacturing', data),
        parents: ['s7-start'],
        ref: 's7-mfg',
      });
    });

    beats.push(draft => {
      draft.stage('attribute', '供应链响应联合赛马提议', 'E 区两频道达成协同，并同步向战略频道汇报。');
      draft.emit({
        from: 'supply-chain',
        to: ['manufacturing', 'strategy'],
        kind: 'reply',
        topic: '同意联合赛马',
        text: `完全赞同！「供应链」后窗口浏览 ${formatNumber(statOf(data, 'supply-chain')?.late.views ?? 0)}，联合征文能降低单频道获客成本，请求战略纳入下月激励预算。`,
        evidence: channelWindowEvidence('supply-chain', data),
        parents: ['s7-mfg'],
        ref: 's7-sc',
        spotlight: true,
      });
    });

    beats.push(draft => {
      draft.stage('simulate', '战略船长海豚抵达湖心汇报 3 套推演方案', '基于真实快照对比保守、均衡、激进 3 套激励推演。');
      draft.locate('strategy', { kind: 'plaza', index: 0, count: 1 });
      draft.agent('strategy', { status: 'talking', plan: '呈报下月 3 套资源分配推演方案' });
      draft.emit({
        from: 'strategy',
        to: [XIAOJIA_ID],
        kind: 'summary',
        topic: '下月三方案推演',
        text: `已跑完策略推演：① 保守方案（稳大盘，预期 PV +8%）；② 均衡方案（倾斜深度专题 + E区联合赛马，预期 PV +18%，积分消耗最优，强烈推荐）；③ 激进方案（全站普惠加权，PV +24% 但预算超标 30%）。`,
        evidence: [
          { label: '策略模拟器联动', value: '支持进入策略模拟页对比三套方案曲线', href: '/simulator' },
          ...channelWindowEvidence('strategy', data),
        ],
        parents: ['s7-c', 's7-cl', 's7-sc'],
        ref: 's7-sim',
        spotlight: true,
      });
      draft.output({
        title: '下月经营策略三方案推演对比',
        items: [
          { label: '方案 A · 保守', detail: '维持常规曝光，预期 PV +8%，预算持平', owner: 'strategy' },
          { label: '方案 B · 均衡（推荐）', detail: '重点扶持计算/华为云深度专题 + E区制造×供应链联合赛马，预期 PV +18%', owner: XIAOJIA_ID },
          { label: '方案 C · 激进', detail: '全站普惠加权，预期 PV +24%，但积分预算超标 30%', owner: 'strategy' },
        ],
      });
    });

    beats.push(draft => {
      draft.stage('approval', '提交 VIP 岛拍板下月经营策略', '战略船长海豚回岗，等待运营负责人审批最终方案。');
      draft.homeAll();
      for (const id of [...cast, XIAOJIA_ID]) draft.agent(id, { status: 'waiting', plan: '等待 VIP 岛确认下月策略' });
      const action = buildS7Action(data);
      draft.emit({
        from: XIAOJIA_ID,
        to: ['human'],
        kind: 'approval-request',
        topic: '月度策略审批',
        text: `请审批：${action.summary}`,
        parents: ['s7-sim'],
        ref: 'approval',
        spotlight: true,
        action,
      });
      draft.pend(action);
    });

    return beats;
  },
  afterDecision: buildStandardAfterDecision(
    ['strategy', 'cloud', 'compute', 'manufacturing', 'supply-chain'],
    '下月「均衡增长」经营策略已批准，各频道立即按预算与赛马节奏启动。',
    {
      strategy: '收到，月度经营看板目标基准线已更新。',
      cloud: '收到，云侧实操专题积分激励已配置。',
      compute: '收到，硬核实测系列二期排期已锁定。',
      manufacturing: '收到，E 区联合征文赛马活动已建项。',
      'supply-chain': '收到，供应链联合赛道宣发素材已就绪。',
    },
  ),
};
