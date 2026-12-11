import { describe, expect, it } from 'vitest';
import {
  OPS_QUICK_PROMPTS,
  SANDBOX_S1,
  SANDBOX_S4,
  buildCrossChannelReply,
  buildDiagnoseReply,
  buildExplainBoardReply,
  buildMorningBriefReply,
  buildOpsReply,
  buildWeeklyReportReply,
  describePageContext,
  detectOpsIntent,
  resolvePageContext,
} from './opsSkills';
import { sandboxFixture } from './opsSkills.fixture';

const snapshot = { departmentsSummary: '共监测 3 个部门', openAlertCount: 2, taskCount: 4, syncedAt: '10:00' };

describe('resolvePageContext', () => {
  it('maps ops routes to title + dashboard group', () => {
    const ctx = resolvePageContext({ path: '/channels', fullPath: '/channels?days=7', name: 'channels', meta: { title: '频道驾驶舱' } });
    expect(ctx).toEqual({
      path: '/channels',
      fullPath: '/channels?days=7',
      routeName: 'channels',
      title: '频道驾驶舱',
      groupId: 'traffic',
      groupLabel: '流量分析',
      isOps: true,
    });
    expect(resolvePageContext({ path: '/contents/9', meta: { title: '内容详情' } }).groupId).toBe('traffic');
  });

  it('marks community routes as non-ops and falls back for the sandbox', () => {
    expect(resolvePageContext({ path: '/community', meta: { community: true, title: '社区' } }).isOps).toBe(false);
    const sandbox = resolvePageContext({ path: '/agent-sandbox', fullPath: '/agent-sandbox?scenario=s1' });
    expect(sandbox.title).toBe('多智能体协同沙盘');
    expect(sandbox.isOps).toBe(true);
  });
});

describe('detectOpsIntent', () => {
  const ops = resolvePageContext({ path: '/', name: 'overview', meta: { title: '总览看板' } });
  const community = resolvePageContext({ path: '/community', meta: { community: true } });

  it('routes every quick chip to its own intent', () => {
    expect(OPS_QUICK_PROMPTS.map((p) => detectOpsIntent(p.prompt, ops))).toEqual([
      'explainBoard',
      'diagnoseChannels',
      'morningBrief',
      'weeklyReport',
      'crossChannel',
    ]);
  });

  it('keeps community scenarios on the original rule engine', () => {
    const generic = '诊断当前运营大盘的核心异常频道，给出 3 个一键处置方案并起草增长任务';
    expect(detectOpsIntent(generic, community)).toBeNull();
    expect(detectOpsIntent(generic, null)).toBeNull();
    expect(detectOpsIntent(generic, ops)).toBe('diagnoseChannels');
    expect(detectOpsIntent('生成今日稼先社区 3 分钟早间简报', ops)).toBeNull();
    expect(detectOpsIntent('帮我把晨报整理成一篇专栏草稿', ops)).toBeNull();
  });
});

describe('ops replies', () => {
  const data = sandboxFixture();

  it('diagnoses the real alert channel, peer and riser with a growth-task approval + sandbox link', () => {
    const reply = buildDiagnoseReply(data);
    expect(reply.content).toContain('「2012」');
    expect(reply.content).toContain('1,792 → 1,154（-35.6%）');
    expect(reply.content).toContain('「知识产权」');
    expect(reply.content).toContain('「计算」');
    expect(reply.links).toEqual([{ label: '在沙盘中查看协同过程', to: SANDBOX_S1 }]);
    expect(reply.approval?.type).toBe('createGrowthTask');
    expect(reply.approval?.payload).toMatchObject({ entityType: 'CHANNEL', entityId: 122 });
    expect(reply.artifact?.kind).toBe('diagnosis');
  });

  it('builds the morning brief from rankChannels', () => {
    const reply = buildMorningBriefReply(data);
    expect(reply.content).toMatch(/上升最快\n1\. \*\*计算\*\* — 浏览量 1,502 → 2,028（\+35\.0%）/);
    expect(reply.content).toContain('**2012**');
    expect(reply.links?.[0]?.to).toBe(SANDBOX_S4);
  });

  it('explains route-specific boards and falls back to meta.title', () => {
    const channels = buildExplainBoardReply(resolvePageContext({ path: '/channels', name: 'channels', meta: { title: '频道驾驶舱' } }), data);
    expect(channels.content).toContain('解读「频道驾驶舱」');
    expect(channels.content).toContain('自主入口与综合入口');
    expect(channels.content).toContain('跌幅最大：「2012」');

    const sandbox = buildExplainBoardReply(resolvePageContext({ path: '/agent-sandbox' }), null);
    expect(sandbox.links?.map((l) => l.to)).toEqual([SANDBOX_S1, SANDBOX_S4]);

    const generic = buildExplainBoardReply(resolvePageContext({ path: '/admin/foo', meta: { title: '神秘看板' } }), null);
    expect(generic.content).toContain('解读「神秘看板」');
    expect(generic.content).toContain('三步读懂');
  });

  it('covers weekly report, governance and missing-data fallback', () => {
    expect(buildWeeklyReportReply(data, snapshot).content).toContain('浏览 115,147');
    expect(buildWeeklyReportReply(null, snapshot).content).toContain('开放预警 2 条');
    const cross = buildCrossChannelReply();
    expect(cross.content).toContain('跨频道动作必须经小稼批准');
    expect(cross.links?.map((l) => l.to)).toEqual([SANDBOX_S1, SANDBOX_S4]);
    expect(buildOpsReply('diagnoseChannels', null, null, snapshot)).toBeNull();
    expect(buildOpsReply('morningBrief', null, null, snapshot)).toBeNull();
  });

  it('describes page context for the LLM system prompt', () => {
    const text = describePageContext(resolvePageContext({ path: '/growth', name: 'growth', meta: { title: '增长闭环' } }));
    expect(text).toContain('「增长闭环」');
    expect(text).toContain('运营工具');
    expect(text).toContain('/agent-sandbox');
  });
});
