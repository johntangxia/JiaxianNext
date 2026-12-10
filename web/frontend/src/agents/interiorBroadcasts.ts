/**
 * 全 27 个 Agent（小稼 + 26 个频道子 Agent）室内电影字幕开场问候与 4 大可点选播报主题库。
 * 所有数据均实时取自 OpenGauss 统一快照（SandboxDataset）与当前演练状态（SandboxSnapshot）。
 */
import { XIAOJIA_ID, agentName, agentProfile, type AgentId } from './roster';
import { AGENT_STATUS_LABELS, type SandboxSnapshot } from './protocol';
import { formatNumber, formatPct, rankChannels, shortTitle, type SandboxDataset } from './sandboxData';

export interface BroadcastTopic {
  id: string;
  icon: string;
  label: string;
  text: string;
}

function engagedChannelCount(snapshot: SandboxSnapshot): number {
  return Object.values(snapshot.agents).filter(a => a.engaged && a.id !== XIAOJIA_ID).length;
}

export function buildOpeningGreeting(
  agentId: AgentId,
  snapshot: SandboxSnapshot,
  dataset: SandboxDataset | null,
): string {
  const profile = agentProfile(agentId);
  const state = snapshot.agents[agentId];
  const name = profile?.name ?? String(agentId);
  const title = profile?.mascotTitle ? `${profile.mascotTitle}` : name;

  if (agentId === XIAOJIA_ID) {
    const active = engagedChannelCount(snapshot);
    const pv = dataset ? formatNumber(dataset.totals.pv) : '—';
    return active > 0
      ? `欢迎来到蛋形穹顶总控大厅！当前全站累计 PV ${pv}，我正调度 ${active} 个频道子 Agent 协同作业，点我可以听更多大盘简报。`
      : `你好，我是总 Agent 小稼！这里统筹全园区 26 个频道子 Agent，当前全站累计 PV ${pv}，随时点我选择话题播报。`;
  }

  const stat = dataset?.channels[agentId];
  const statusLabel = AGENT_STATUS_LABELS[state?.status ?? 'idle'];
  if (state?.engaged && state.plan) {
    return `你好！我是「${name}」${title}，当前正处于「${statusLabel}」：${state.plan}。`;
  }
  if (stat) {
    const trend = stat.viewChangePct >= 0 ? `上升 ${stat.viewChangePct.toFixed(1)}%` : `下降 ${Math.abs(stat.viewChangePct).toFixed(1)}%`;
    return `欢迎走进「${name}」频道楼！我是${title}，近 4 天浏览 ${formatNumber(stat.late.views)}（环比${trend}），点我可以挑话题听详细播报。`;
  }
  if (agentId === 'ai-learning' && dataset) {
    return `欢迎来到「AI学习」院落！我是${title}，当前守护 ${dataset.aiLearning.topics} 大专题与 ${dataset.aiLearning.resources} 项实战资源，随时点我聊一聊。`;
  }
  if (dataset) {
    return `欢迎来到「${name}」演播工位！我是${title}，正实时联动全站 ${dataset.totals.realStories} 篇真实内容，点我可以选话题播报。`;
  }
  return `欢迎来到「${name}」频道楼！我是${title}，当前${statusLabel}，随时点我听取本频道动态。`;
}

export function buildBroadcastTopics(
  agentId: AgentId,
  snapshot: SandboxSnapshot,
  dataset: SandboxDataset | null,
): BroadcastTopic[] {
  const profile = agentProfile(agentId);
  const state = snapshot.agents[agentId];
  const name = profile?.name ?? String(agentId);

  // 1. 总控 Agent「小稼」专属 4 主题
  if (agentId === XIAOJIA_ID) {
    const active = engagedChannelCount(snapshot);
    const ranked = dataset ? rankChannels(dataset) : null;
    const topRise = ranked?.rising[0];
    const topFall = ranked?.falling[0];
    const riseText =
      topRise && dataset
        ? `「${agentName(topRise)}」领跑（${formatPct(dataset.channels[topRise]!.viewChangePct)}）`
        : '各频道稳步运行';
    const fallText =
      topFall && dataset
        ? `「${agentName(topFall)}」承压（${formatPct(dataset.channels[topFall]!.viewChangePct)}）`
        : '暂无显著下滑频道';

    return [
      {
        id: 'overview',
        icon: '🌐',
        label: '全站大盘',
        text: dataset
          ? `全站经营大盘：累计 PV ${formatNumber(dataset.totals.pv)}、UV ${formatNumber(dataset.totals.uv)}，共沉淀 ${dataset.totals.realStories} 篇真实专家内容与 ${formatNumber(dataset.totals.likes)} 次点赞。`
          : '正在同步全站经营大盘快照数据。',
      },
      {
        id: 'ranking',
        icon: '📈',
        label: '涨跌红黑榜',
        text: `近 4 天频道波动红黑榜：${riseText}；${fallText}。已准备好随时发起跨频道互推与补更协同。`,
      },
      {
        id: 'orchestration',
        icon: '🧭',
        label: '当前编排',
        text: `当前沙盘阶段「${snapshot.headline}」，已调度 ${active} 个子 Agent 参与协同，待人工审批项 ${snapshot.pending ? 1 : 0} 条。`,
      },
      {
        id: 'governance',
        icon: '🛡️',
        label: '治理原则',
        text: '多 Agent 治理红线：子 Agent 仅只读本频道数据；跨街区协作乘红火车并自动抄送小稼留痕；所有写操作必须送 VIP 岛人工拍板。',
      },
    ];
  }

  const stat = dataset?.channels[agentId];
  const recentIds = new Set(state?.memory ?? []);
  const latestEv = snapshot.timeline.filter(e => recentIds.has(e.id)).slice(-1)[0];

  // 2. 内容传播与学习频道（trending / videos / live / ai-learning）
  if (!stat) {
    const ranked = dataset ? rankChannels(dataset) : null;
    const topCh = ranked?.rising[0];
    const topChPost = topCh && dataset ? dataset.channels[topCh]?.lateTopPosts[0] : undefined;
    const totalStories = dataset?.totals.realStories ?? 0;
    const totalLikes = dataset ? formatNumber(dataset.totals.likes) : '0';
    const totalComments = dataset ? formatNumber(dataset.totals.comments) : '0';
    const aiTopics = dataset?.aiLearning.topics ?? 0;
    const aiRes = dataset?.aiLearning.resources ?? 0;

    return [
      {
        id: 'hot',
        icon: '🔥',
        label: '全站热榜',
        text:
          topCh && topChPost
            ? `全站热榜雷达：共监测 ${totalStories} 篇真实内容（${totalLikes} 赞 / ${totalComments} 评），当前头名来自「${agentName(topCh)}」《${shortTitle(topChPost.title, 18)}》。`
            : `全站热榜雷达实时监测 ${totalStories} 篇真实内容与 ${totalLikes} 次点赞互动。`,
      },
      {
        id: 'media',
        icon: '🎬',
        label: '视频与直播',
        text: `H 区演播联动：精选硬核实拍与压测短视频互动率领先图文，同时访问流向 ${dataset?.visitFlow.paths ?? 0} 条路径稳定承接专家直播预约转化。`,
      },
      {
        id: 'learning',
        icon: '📚',
        label: '专题资源',
        text: `AI学习专题体系：已建设 ${aiTopics} 大核心专题与 ${aiRes} 项实战学习资源，持续将各频道高价值长文沉淀为长期课单。`,
      },
      {
        id: 'collab',
        icon: '🤝',
        label: '协同状态',
        text: latestEv
          ? `最新协同动态：「${latestEv.topic}」——${shortTitle(latestEv.text, 52)}`
          : `当前处于「${AGENT_STATUS_LABELS[state?.status ?? 'idle']}」，随时准备承接小稼派单与其他街区的全媒接力。`,
      },
    ];
  }

  // 3. 22 个领域频道子 Agent 专属 4 主题
  const topPost = stat.lateTopPosts[0] ?? stat.topPosts[0];
  const isRising = stat.viewChangePct >= 0;
  const trendStr = isRising
    ? `上升 ${stat.viewChangePct.toFixed(1)}%`
    : `下降 ${Math.abs(stat.viewChangePct).toFixed(1)}%`;

  const adviceText = isRising
    ? `「${name}」近 4 天势头强劲（${formatPct(stat.viewChangePct)}），建议乘势联动 H 区热点与视频出 60 秒精华切片，同时在热帖详情页反哺相邻频道！`
    : `「${name}」近 4 天浏览承压（${formatPct(stat.viewChangePct)}），且有 ${stat.lateSilentDays} 天断更，建议本周补更 2~3 篇实战帖并申请相邻高热频道互推回流。`;

  return [
    {
      id: 'traffic',
      icon: '📊',
      label: '流量快报',
      text: `「${name}」实时流量快报：近 4 天发文 ${stat.late.posts} 篇（前 4 天 ${stat.early.posts} 篇），窗口浏览 ${formatNumber(stat.late.views)}，环比${trendStr}。`,
    },
    {
      id: 'hotpost',
      icon: '🔥',
      label: '头号热帖',
      text: topPost
        ? `本频道头号热帖是《${shortTitle(topPost.title, 22)}》，已获 ${formatNumber(topPost.views)} 浏览、${topPost.likes} 赞、${topPost.replies} 评论，深受社区工程师关注。`
        : `本频道累计沉淀 ${stat.posts} 篇专业内容、${formatNumber(stat.views)} 次浏览与 ${formatNumber(stat.likes)} 次点赞。`,
    },
    {
      id: 'collab',
      icon: '🤝',
      label: '当前协作',
      text: latestEv
        ? `最新协作动态（${latestEv.topic}）：${shortTitle(latestEv.text, 54)}`
        : `当前处于「${AGENT_STATUS_LABELS[state?.status ?? 'idle']}」，只读「${name}」本频道数据，随时响应小稼调度与跨街区互助。`,
    },
    {
      id: 'advice',
      icon: '💡',
      label: '运营建议',
      text: adviceText,
    },
  ];
}
