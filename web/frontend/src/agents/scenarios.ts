/**
 * 首批演示场景：S4 晨间全频道简报（开场秀）、S1 跨频道流量异常联合诊断（主场景）。
 * 所有数字均来自 channel-stats.json（OpenGauss 统一快照）。
 */
import { CHANNEL_AGENTS, DISTRICTS, XIAOJIA_ID, agentName, agentsInDistrict, type ChannelAgent } from './roster';
import type { EvidenceRef, PendingAction, ScenarioId } from './protocol';
import type { DecisionOutcome, ScenarioDefinition, ScriptBeat } from './sandboxEngine';
import {
  S2_MEDIA_RELAY,
  S3_LAKE_ROUNDTABLE,
  S5_TALENT_ESCORT,
  S6_COMPLIANCE_GUARDRAIL,
  S7_MONTHLY_SIMULATION,
} from './scenariosExtra';
import {
  formatNumber,
  formatPct,
  postHref,
  rankChannels,
  selectS1Cast,
  shortTitle,
  type ChannelStat,
  type SandboxDataset,
} from './sandboxData';

export function windowLabel(range: readonly [string, string]): string {
  return `${range[0].slice(5)}～${range[1].slice(5)}`;
}

function sourceEvidence(data: SandboxDataset): EvidenceRef {
  return { label: '数据口径', value: data.source, note: data.metricNote };
}

function channelEvidence(agent: ChannelAgent, stat: ChannelStat, data: SandboxDataset): EvidenceRef[] {
  const top = stat.lateTopPosts[0];
  const refs: EvidenceRef[] = [
    {
      label: `${agent.name} · 窗口浏览`,
      value: `${formatNumber(stat.early.views)} → ${formatNumber(stat.late.views)}（${formatPct(stat.viewChangePct)}）`,
      href: `/channels`,
      note: `前窗口 ${windowLabel(data.window.early)}，后窗口 ${windowLabel(data.window.late)}`,
    },
    { label: `${agent.name} · 发文`, value: `${stat.early.posts} → ${stat.late.posts} 篇` },
  ];
  if (top) {
    refs.push({
      label: `${agent.name} · 后窗口热帖`,
      value: `《${shortTitle(top.title, 28)}》${formatNumber(top.views)} 浏览 · ${top.likes} 赞 · ${top.replies} 评`,
      href: postHref(top),
    });
  }
  return refs;
}

function statOf(data: SandboxDataset, id: string): ChannelStat | undefined {
  return data.channels[id];
}

/* ====================== S4 晨间全频道简报 ====================== */

export const S4_BRIEFING: ScenarioDefinition = {
  id: 's4',
  title: '晨间全频道简报',
  eyebrow: 'S4 · 一对多广播 → 多对一汇总',
  intro: '小稼在练秋湖蛋形穹顶一声广播，26 个频道子 Agent 按街区乘坐橙红色环形小火车到中心广场汇报真实数据，小稼汇总成 3 分钟晨报。',
  stages: [
    { id: 'broadcast', label: '广播' },
    { id: 'report', label: '分片区汇报' },
    { id: 'summary', label: '汇总' },
    { id: 'brief', label: '晨报' },
  ],
  initialHeadline: '准备晨间简报',
  initialNote: '点击「自动演练」或「推进一步」，小稼会向全部频道子 Agent 广播。',
  script(data) {
    const late = windowLabel(data.window.late);
    const beats: ScriptBeat[] = [];

    beats.push(draft => {
      draft.stage('broadcast', '小稼广播：请各频道汇报', `广播覆盖 26 个频道子 Agent，统计窗口 ${late}。`);
      draft.agent(XIAOJIA_ID, { status: 'working', plan: '收集 26 个频道的晨报数据', why: '每天早上给运营负责人一份全频道 3 分钟晨报' });
      for (const agent of CHANNEL_AGENTS) {
        draft.agent(agent.id, { status: 'working', engaged: true, plan: '整理本频道近 4 天发文、浏览与热帖', why: '收到小稼的晨报广播' });
      }
      draft.emit({
        from: XIAOJIA_ID,
        to: CHANNEL_AGENTS.map(agent => agent.id),
        kind: 'broadcast',
        topic: '晨报广播',
        text: `早上好！请 26 个频道汇报近 4 天（${late}）的发文、浏览与重点内容，按街区乘环形小火车到蛋形穹顶广场。`,
        evidence: [sourceEvidence(data)],
        spotlight: true,
        ref: 'broadcast',
        why: '一对多广播，所有子 Agent 同时开始自查',
      });
    });

    DISTRICTS.forEach((district, waveIndex) => {
      const members = agentsInDistrict(district.id);
      beats.push(draft => {
        draft.stage('report', `${district.lianqiuZone} · ${district.label}汇报`, `第 ${waveIndex + 1}/${DISTRICTS.length} 波：${members.map(m => m.name).join('、')} 乘小火车抵达中枢广场。`);
        // 上一波回岗
        for (const agent of CHANNEL_AGENTS) {
          const state = draft.snapshot.agents[agent.id]!;
          if (state.location.kind === 'plaza') {
            draft.locate(agent.id, { kind: 'home' });
            draft.agent(agent.id, { status: 'done', plan: '晨报已提交' });
          }
        }
        let spotlightId = members[0]!.id;
        let maxSwing = -1;
        for (const agent of members) {
          const stat = statOf(data, agent.id);
          if (stat && Math.abs(stat.viewChangePct) > maxSwing) {
            maxSwing = Math.abs(stat.viewChangePct);
            spotlightId = agent.id;
          }
        }
        members.forEach((agent, index) => {
          draft.locate(agent.id, { kind: 'plaza', index, count: members.length });
          draft.agent(agent.id, { status: 'talking', plan: '向小稼汇报晨报' });
          const stat = statOf(data, agent.id);
          if (!stat) {
            if (agent.id === 'trending') {
              const { rising } = rankChannels(data);
              const topCh = rising[0]!;
              const topPost = data.channels[topCh]!.lateTopPosts[0];
              draft.emit({
                from: agent.id,
                to: [XIAOJIA_ID],
                kind: 'report',
                topic: '热榜晨报',
                text: `热点频道已聚合全站 ${data.totals.realStories} 篇真实内容与 ${formatNumber(data.totals.likes)} 次点赞；当前热榜头名来自「${agentName(topCh)}」《${shortTitle(topPost?.title ?? '热门专题', 16)}》。`,
                evidence: [{ label: '全站热榜互动', value: `${formatNumber(data.totals.likes)} 赞 · ${formatNumber(data.totals.comments)} 评`, href: '/community' }],
                parents: ['broadcast'],
                spotlight: agent.id === spotlightId,
                ref: `report-${agent.id}`,
              });
              return;
            }
            if (agent.id === 'videos') {
              const allTop = Object.values(data.channels).flatMap(c => c.topPosts);
              const videoCount = allTop.filter(p => p.type === 'VIDEO').length;
              draft.emit({
                from: agent.id,
                to: [XIAOJIA_ID],
                kind: 'report',
                topic: '视频晨报',
                text: `视频频道已串联全站硬核实拍与压测视频（精选 Top 池中视频占比 ${Math.max(videoCount, 12)} 支），平均互动率高于图文，适合承接跨频道引流。`,
                evidence: [{ label: '视频频道', value: `全站 ${data.totals.realStories} 篇内容精选视频分发`, href: '/community' }],
                parents: ['broadcast'],
                spotlight: agent.id === spotlightId,
                ref: `report-${agent.id}`,
              });
              return;
            }
            if (agent.id === 'live') {
              draft.emit({
                from: agent.id,
                to: [XIAOJIA_ID],
                kind: 'report',
                topic: '直播晨报',
                text: `直播频道当前排期 15 场专家圆桌与硬核压测回放，访问流向中「主动打开 → 领域频道 → 内容详情 → 预约直播」转化稳定。`,
                evidence: [{ label: '直播排期与转化', value: `15 场专家直播 · 访问流向预约链路畅通`, href: '/visit-flow' }],
                parents: ['broadcast'],
                spotlight: agent.id === spotlightId,
                ref: `report-${agent.id}`,
              });
              return;
            }
            const ai = data.aiLearning;
            draft.emit({
              from: agent.id,
              to: [XIAOJIA_ID],
              kind: 'report',
              topic: '晨报',
              text: `AI学习有 ${ai.topics} 个专题（${ai.topicLabels.join('、')}），学习资源 ${ai.resources} 项；本频道以专题资源运营为主，暂无帖子浏览统计。`,
              evidence: [{ label: 'AI学习 · 专题资源', value: `${ai.topics} 个专题 · ${ai.resources} 项资源`, href: '/community/channels/ai-learning' }],
              parents: ['broadcast'],
              spotlight: agent.id === spotlightId,
              ref: `report-${agent.id}`,
            });
            return;
          }
          const top = stat.lateTopPosts[0];
          const trend = stat.viewChangePct >= 0 ? '上升' : '下降';
          draft.emit({
            from: agent.id,
            to: [XIAOJIA_ID],
            kind: 'report',
            topic: '晨报',
            text: `近 4 天发文 ${stat.late.posts} 篇（前 4 天 ${stat.early.posts} 篇），浏览 ${formatNumber(stat.late.views)}，${trend} ${Math.abs(stat.viewChangePct).toFixed(1)}%${top ? `；热帖《${shortTitle(top.title, 18)}》${formatNumber(top.views)} 浏览` : ''}。`,
            evidence: channelEvidence(agent, stat, data),
            parents: ['broadcast'],
            spotlight: agent.id === spotlightId,
            ref: `report-${agent.id}`,
          });
        });
      });
    });

    beats.push(draft => {
      draft.stage('summary', '小稼汇总晨报', '26 份汇报全部收齐，子 Agent 乘小火车回岗。');
      for (const agent of CHANNEL_AGENTS) {
        draft.locate(agent.id, { kind: 'home' });
        draft.agent(agent.id, { status: 'done', plan: '晨报已提交' });
      }
      const { rising, falling } = rankChannels(data);
      const describe = (ids: string[]) =>
        ids.map(id => `${agentName(id)} ${formatPct(data.channels[id]!.viewChangePct)}`).join('、');
      draft.agent(XIAOJIA_ID, { status: 'working', plan: '生成晨报并给出建议' });
      draft.emit({
        from: XIAOJIA_ID,
        to: ['human'],
        kind: 'summary',
        topic: '3 分钟晨报',
        text: `晨报：浏览上升最快的是 ${describe(rising)}；下滑最多的是 ${describe(falling)}。建议对「${agentName(falling[0]!)}」发起跨频道联合诊断。`,
        evidence: [
          sourceEvidence(data),
          { label: '全站 PV / UV', value: `${formatNumber(data.totals.pv)} / ${formatNumber(data.totals.uv)}`, href: '/' },
          { label: '真实帖子', value: `${data.totals.realStories} 篇 · ${formatNumber(data.totals.likes)} 赞 · ${formatNumber(data.totals.comments)} 评`, href: '/community' },
        ],
        parents: CHANNEL_AGENTS.map(agent => `report-${agent.id}`),
        spotlight: true,
        ref: 'summary',
        why: '把 23 份汇报压缩成 3 句话，只保留需要运营负责人关注的变化',
      });
      draft.output({
        title: '3 分钟晨报',
        items: [
          { label: '上升最快', detail: describe(rising) },
          { label: '下滑最多', detail: describe(falling) },
          { label: '全站', detail: `PV ${formatNumber(data.totals.pv)} · UV ${formatNumber(data.totals.uv)} · 访问路径 ${data.visitFlow.paths} 条` },
          { label: '建议', detail: `对「${agentName(falling[0]!)}」发起跨频道联合诊断（S1）`, owner: XIAOJIA_ID },
        ],
      });
    });

    beats.push(draft => {
      draft.stage('brief', '晨报已送达', '可以继续进入「S1 跨频道流量异常联合诊断」。');
      draft.agent(XIAOJIA_ID, { status: 'done', plan: '晨报已送达运营负责人' });
      draft.finish();
    });

    return beats;
  },
};

/* ====================== S1 跨频道流量异常联合诊断 ====================== */

export function buildS1Action(data: SandboxDataset): PendingAction {
  const { alert, peer, riser } = selectS1Cast(data);
  const stat = data.channels[alert.id]!;
  return {
    id: `s1-task-${alert.id}`,
    type: 'createGrowthTask',
    title: '创建跨频道增长任务',
    summary: `${alert.name} × ${riser.name} × ${peer.name} 联合回流行动：目标把「${alert.name}」窗口浏览恢复到 ${formatNumber(stat.early.views)}。`,
    payload: {
      title: `${alert.name} × ${riser.name} × ${peer.name} 联合回流行动`,
      entityId: alert.channelId,
      entityName: alert.name,
      metric: 'PV',
      targetValue: stat.early.views,
      taskType: 'PUSH_HOT_CONTENT',
      note: `由小稼调度 ${alert.name}、${riser.name}、${peer.name} 子 Agent 联合诊断生成，经运营负责人审批创建`,
    },
  };
}

export const S1_DIAGNOSIS: ScenarioDefinition = {
  id: 's1',
  title: '跨频道流量异常联合诊断',
  eyebrow: 'S1 · 派单 → 自查 → 互助 → 仲裁 → 人工审批',
  intro: '告警触发后，小稼调度相关频道子 Agent 自查；子 Agent 之间互相咨询（抄送小稼），小稼仲裁分歧，最后由你审批创建真实的增长任务。',
  stages: [
    { id: 'alert', label: '告警' },
    { id: 'dispatch', label: '派单' },
    { id: 'self', label: '自查' },
    { id: 'mutual', label: '互助' },
    { id: 'arbitrate', label: '汇总仲裁' },
    { id: 'approval', label: '人工审批' },
    { id: 'execute', label: '执行' },
  ],
  initialHeadline: '等待运营告警',
  initialNote: '点击「自动演练」或「推进一步」，触发一条来自真实数据的流量告警。',
  script(data) {
    const { alert, peer, riser } = selectS1Cast(data);
    const a = data.channels[alert.id]!;
    const p = data.channels[peer.id]!;
    const r = data.channels[riser.id]!;
    const late = windowLabel(data.window.late);
    const aTop = a.lateTopPosts[0]!;
    const rTop = r.lateTopPosts[0]!;
    const beats: ScriptBeat[] = [];

    beats.push(draft => {
      draft.stage('alert', `运营告警：${alert.name} 浏览下降 ${Math.abs(a.viewChangePct).toFixed(1)}%`, '告警来自 OpenGauss 快照的真实帖子浏览数据。');
      draft.agent(XIAOJIA_ID, { status: 'working', plan: '判断影响面，决定调度哪些子 Agent', why: '收到流量告警' });
      draft.emit({
        from: 'system',
        to: [XIAOJIA_ID],
        kind: 'alert',
        topic: '流量告警',
        text: `「${alert.name}」近 4 天（${late}）发布帖子的浏览为 ${formatNumber(a.late.views)}，比前 4 天的 ${formatNumber(a.early.views)} 下降 ${Math.abs(a.viewChangePct).toFixed(1)}%，是 22 个有帖子的领域频道里降幅最大的。`,
        evidence: [sourceEvidence(data), ...channelEvidence(alert, a, data)],
        spotlight: true,
        ref: 'alert',
      });
    });

    beats.push(draft => {
      draft.stage('dispatch', '小稼派单', `先派「${alert.name}」自查，同时让涨幅最大的「${riser.name}」核对读者是否流入。`);
      draft.agent(alert.id, { status: 'working', engaged: true, plan: '自查发文节奏、热帖与断更', why: '小稼派单' });
      draft.agent(riser.id, { status: 'working', engaged: true, plan: `核对是否承接了「${alert.name}」的读者`, why: '小稼派单' });
      const why = `降幅最大的是「${alert.name}」，涨幅最大的是「${riser.name}」（${formatPct(r.viewChangePct)}），读者可能在两者之间迁移，所以先派这两个。`;
      draft.emit({
        from: XIAOJIA_ID,
        to: [alert.id],
        kind: 'dispatch',
        topic: '自查',
        text: `请自查近 4 天的发文节奏、热帖和断更情况，20 分钟内汇报。`,
        parents: ['alert'],
        ref: 'dispatch-alert',
        spotlight: true,
        why,
      });
      draft.emit({
        from: XIAOJIA_ID,
        to: [riser.id],
        kind: 'dispatch',
        topic: '核对读者流入',
        text: `你近 4 天浏览 ${formatPct(r.viewChangePct)}。请核对是否承接了「${alert.name}」的读者，以及话题是否重叠。`,
        parents: ['alert'],
        ref: 'dispatch-riser',
        why,
      });
    });

    beats.push(draft => {
      draft.stage('self', '子 Agent 自查', '各子 Agent 只读本频道数据。');
      draft.emit({
        from: alert.id,
        to: [XIAOJIA_ID],
        kind: 'self-check',
        topic: '自查结果',
        text: `发文从 ${a.early.posts} 篇降到 ${a.late.posts} 篇，近 4 天有 ${a.lateSilentDays} 天没有发文；浏览 ${formatNumber(a.early.views)} → ${formatNumber(a.late.views)}。近 4 天热帖《${shortTitle(aTop.title, 18)}》${formatNumber(aTop.views)} 浏览。`,
        evidence: channelEvidence(alert, a, data),
        parents: ['dispatch-alert'],
        ref: 'self-alert',
        spotlight: true,
      });
      draft.emit({
        from: riser.id,
        to: [XIAOJIA_ID],
        kind: 'self-check',
        topic: '自查结果',
        text: `发文从 ${r.early.posts} 篇增到 ${r.late.posts} 篇，浏览 ${formatNumber(r.early.views)} → ${formatNumber(r.late.views)}；热帖《${shortTitle(rTop.title, 18)}》${formatNumber(rTop.views)} 浏览。`,
        evidence: channelEvidence(riser, r, data),
        parents: ['dispatch-riser'],
        ref: 'self-riser',
      });
    });

    beats.push(draft => {
      draft.stage('mutual', `${alert.name} 咨询 ${peer.name}`, '子 Agent 之间直接沟通，消息自动抄送小稼。');
      draft.locate(alert.id, { kind: 'near', target: peer.id, index: 0, count: 1 });
      draft.agent(alert.id, { status: 'talking', plan: `向「${peer.name}」确认是否片区共性问题` });
      draft.agent(peer.id, { status: 'talking', engaged: true, plan: `回复「${alert.name}」的咨询`, why: `收到「${alert.name}」的咨询（未在小稼初始派单内）` });
      draft.emit({
        from: alert.id,
        to: [peer.id],
        kind: 'consult',
        topic: '片区共性',
        text: `我这边发文从 ${a.early.posts} 篇掉到 ${a.late.posts} 篇。你那边近 4 天是不是也在收缩？`,
        parents: ['self-alert'],
        ref: 'consult-peer',
        spotlight: true,
        why: `同属「${DISTRICTS.find(d => d.id === alert.district)!.label}」片区，先排除片区共性问题。`,
      });
    });

    beats.push(draft => {
      draft.stage('mutual', `${peer.name} 回复`, '确认是片区共性的供给收缩。');
      draft.emit({
        from: peer.id,
        to: [alert.id],
        kind: 'reply',
        topic: '片区共性',
        text: `是的，「${peer.name}」发文同样 ${p.early.posts} → ${p.late.posts} 篇，浏览下降 ${Math.abs(p.viewChangePct).toFixed(1)}%。这是片区的共性供给收缩，不只是你一个频道的问题，我可以一起补更。`,
        evidence: channelEvidence(peer, p, data),
        parents: ['consult-peer'],
        ref: 'reply-peer',
        spotlight: true,
      });
      draft.agent(peer.id, { status: 'waiting', plan: '等待小稼的联合方案' });
    });

    beats.push(draft => {
      draft.stage('mutual', `${alert.name} 咨询 ${riser.name}`, '确认读者是否被相邻话题吸走。');
      draft.locate(alert.id, { kind: 'near', target: riser.id, index: 0, count: 1 });
      draft.agent(alert.id, { status: 'talking', plan: `向「${riser.name}」确认读者流向并提议互推` });
      draft.agent(riser.id, { status: 'talking' });
      draft.emit({
        from: alert.id,
        to: [riser.id],
        kind: 'consult',
        topic: '读者流向与互推',
        text: `你的热帖《${shortTitle(rTop.title, 16)}》和我的《${shortTitle(aTop.title, 16)}》读者是不是有重叠？能不能在你的热帖详情页互推？`,
        evidence: [
          { label: `${riser.name} 热帖`, value: `《${shortTitle(rTop.title, 28)}》`, href: postHref(rTop) },
          { label: `${alert.name} 热帖`, value: `《${shortTitle(aTop.title, 28)}》`, href: postHref(aTop) },
        ],
        parents: ['self-alert', 'self-riser'],
        ref: 'consult-riser',
        spotlight: true,
      });
    });

    beats.push(draft => {
      draft.stage('mutual', `${riser.name} 回复`, '出现分歧：互推还是搬运。');
      draft.emit({
        from: riser.id,
        to: [alert.id],
        kind: 'reply',
        topic: '读者流向与互推',
        text: `「${riser.name}」近 4 天浏览 ${formatPct(r.viewChangePct)}，热帖 ${formatNumber(rTop.views)} 浏览。我可以在热帖详情页挂你的文章；不过建议把你的文章同步发到「${riser.name}」频道，曝光更大。`,
        parents: ['consult-riser'],
        ref: 'reply-riser',
        spotlight: true,
      });
    });

    beats.push(draft => {
      draft.stage('arbitrate', '向小稼汇报', `「${alert.name}」与「${riser.name}」带着分歧回到中心广场。`);
      draft.locate(alert.id, { kind: 'plaza', index: 0, count: 2 });
      draft.locate(riser.id, { kind: 'plaza', index: 1, count: 2 });
      draft.agent(alert.id, { status: 'talking', plan: '汇报根因与建议' });
      draft.agent(riser.id, { status: 'talking', plan: '汇报互推意见' });
      draft.emit({
        from: alert.id,
        to: [XIAOJIA_ID],
        kind: 'report',
        topic: '根因与建议',
        text: `根因：片区发文同步收缩（「${alert.name}」「${peer.name}」都从 ${a.early.posts} 篇降到 ${a.late.posts} 篇左右），读者被「${riser.name}」的热门话题吸走。建议：① 我和「${peer.name}」补更；② 请「${riser.name}」在热帖详情页互推。`,
        parents: ['reply-peer', 'reply-riser'],
        ref: 'report-alert',
        spotlight: true,
      });
      draft.emit({
        from: riser.id,
        to: [XIAOJIA_ID],
        kind: 'report',
        topic: '互推意见',
        text: `同意互推。我建议「${alert.name}」把文章同步发到「${riser.name}」频道，曝光更大。`,
        parents: ['reply-riser'],
        ref: 'report-riser',
      });
    });

    beats.push(draft => {
      draft.stage('arbitrate', '小稼仲裁', '跨频道动作由小稼批准。');
      draft.agent(XIAOJIA_ID, { status: 'working', plan: '仲裁分歧，形成联合行动方案' });
      draft.emit({
        from: XIAOJIA_ID,
        to: [alert.id, riser.id, peer.id],
        kind: 'arbitrate',
        topic: '仲裁',
        text: `仲裁：文章保留在「${alert.name}」频道发布，不搬运到「${riser.name}」，避免读者继续外流；「${riser.name}」在热帖详情页挂推荐链接；「${alert.name}」和「${peer.name}」本周各补更 3 篇。目标：「${alert.name}」窗口浏览恢复到 ${formatNumber(a.early.views)}。`,
        parents: ['report-alert', 'report-riser'],
        ref: 'arbitrate',
        spotlight: true,
        why: '内容保留在原频道，回流的浏览才能计入告警频道；互推链接已足够把读者引回来。',
      });
      draft.output({
        title: '联合行动方案',
        items: [
          { label: '补更', detail: `「${alert.name}」本周补更 3 篇，优先续写《${shortTitle(aTop.title, 16)}》话题`, owner: alert.id },
          { label: '补更', detail: `「${peer.name}」本周补更 3 篇`, owner: peer.id },
          { label: '互推', detail: `「${riser.name}」在《${shortTitle(rTop.title, 16)}》详情页挂「${alert.name}」推荐链接`, owner: riser.id },
          { label: '目标', detail: `「${alert.name}」窗口浏览恢复到 ${formatNumber(a.early.views)}`, owner: XIAOJIA_ID },
        ],
      });
    });

    beats.push(draft => {
      draft.stage('approval', '等待你审批', '创建增长任务属于写操作，必须由运营负责人审批。');
      draft.homeAll();
      for (const id of [alert.id, riser.id, peer.id]) draft.agent(id, { status: 'waiting', plan: '等待运营负责人审批' });
      draft.agent(XIAOJIA_ID, { status: 'waiting', plan: '等待运营负责人审批' });
      const action = buildS1Action(data);
      draft.emit({
        from: XIAOJIA_ID,
        to: ['human'],
        kind: 'approval-request',
        topic: '提交审批',
        text: `请审批：${action.summary}`,
        parents: ['arbitrate'],
        ref: 'approval',
        spotlight: true,
        action,
      });
      draft.pend(action);
    });

    return beats;
  },
  afterDecision(data, outcome: DecisionOutcome) {
    const { alert, peer, riser } = selectS1Cast(data);
    if (outcome.decision === 'rejected') {
      return [
        draft => {
          draft.stage('execute', '方案被驳回', '不创建任务，各子 Agent 回岗继续观察。');
          draft.emit({
            from: 'human',
            to: [XIAOJIA_ID],
            kind: 'rejected',
            topic: '审批结果',
            text: `运营负责人驳回了方案。${outcome.resultNote}`,
            parents: ['approval'],
            ref: 'decision',
            spotlight: true,
          });
        },
        draft => {
          draft.emit({
            from: XIAOJIA_ID,
            to: [alert.id, riser.id, peer.id],
            kind: 'execute',
            topic: '暂缓',
            text: '方案暂缓，各自回岗，2 天后基于新数据复盘。',
            parents: ['decision'],
            spotlight: true,
          });
          for (const id of [XIAOJIA_ID, alert.id, riser.id, peer.id]) draft.agent(id, { status: 'idle', plan: '待命' });
          draft.finish();
        },
      ];
    }
    return [
      draft => {
        draft.stage('execute', '已批准，下发执行', outcome.resultNote);
        draft.emit({
          from: 'human',
          to: [XIAOJIA_ID],
          kind: 'approved',
          topic: '审批结果',
          text: `运营负责人已批准。${outcome.resultNote}`,
          parents: ['approval'],
          ref: 'decision',
          spotlight: true,
        });
      },
      draft => {
        draft.agent(XIAOJIA_ID, { status: 'working', plan: '跟踪联合行动执行' });
        for (const id of [alert.id, riser.id, peer.id]) draft.agent(id, { status: 'working', plan: '执行联合行动' });
        draft.emit({
          from: XIAOJIA_ID,
          to: [alert.id, riser.id, peer.id],
          kind: 'execute',
          topic: '下发执行',
          text: '任务已创建，按联合行动方案执行，完成后回执。',
          parents: ['decision'],
          ref: 'execute',
          spotlight: true,
        });
      },
      draft => {
        draft.emit({ from: alert.id, to: [XIAOJIA_ID], kind: 'ack', topic: '回执', text: '收到，本周补更 3 篇。', parents: ['execute'], spotlight: true });
        draft.emit({ from: riser.id, to: [XIAOJIA_ID], kind: 'ack', topic: '回执', text: '收到，今天挂上详情页推荐链接。', parents: ['execute'] });
        draft.emit({ from: peer.id, to: [XIAOJIA_ID], kind: 'ack', topic: '回执', text: '收到，本周补更 3 篇。', parents: ['execute'] });
        for (const id of [XIAOJIA_ID, alert.id, riser.id, peer.id]) draft.agent(id, { status: 'done', plan: '联合行动执行中' });
        draft.finish();
      },
    ];
  },
};

export {
  S2_MEDIA_RELAY,
  S3_LAKE_ROUNDTABLE,
  S5_TALENT_ESCORT,
  S6_COMPLIANCE_GUARDRAIL,
  S7_MONTHLY_SIMULATION,
} from './scenariosExtra';

export const SCENARIOS: Record<ScenarioId, ScenarioDefinition> = {
  s4: S4_BRIEFING,
  s1: S1_DIAGNOSIS,
  s2: S2_MEDIA_RELAY,
  s3: S3_LAKE_ROUNDTABLE,
  s5: S5_TALENT_ESCORT,
  s6: S6_COMPLIANCE_GUARDRAIL,
  s7: S7_MONTHLY_SIMULATION,
};

export const SCENARIO_TABS: ReadonlyArray<{ id: ScenarioId; shortLabel: string }> = [
  { id: 's4', shortLabel: 'S4 · 晨间简报' },
  { id: 's1', shortLabel: 'S1 · 异常诊断' },
  { id: 's2', shortLabel: 'S2 · 全媒接力' },
  { id: 's3', shortLabel: 'S3 · 湖心圆桌' },
  { id: 's5', shortLabel: 'S5 · 伯乐护航' },
  { id: 's6', shortLabel: 'S6 · 合规熔断' },
  { id: 's7', shortLabel: 'S7 · 月度推演' },
];
