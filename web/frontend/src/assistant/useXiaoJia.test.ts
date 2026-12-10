import { beforeEach, describe, expect, it, vi } from 'vitest';
import { useXiaoJia } from './useXiaoJia';
import { resolvePageContext } from './opsSkills';
import { mockDatasetFetch } from './opsSkills.fixture';

vi.mock('../api/community', () => ({
  communityChannels: vi.fn().mockResolvedValue([
    { key: 'recommended', id: 1, label: '推荐', type: 'COMPOSITE', sortOrder: 1 },
    { key: 'compute', id: 2, label: '计算', type: 'DOMAIN', sortOrder: 2 },
  ]),
  communityTrendingBoard: vi.fn().mockResolvedValue({ items: [] }),
  communityGet: vi.fn().mockResolvedValue({
    items: [
      { id: 101, title: '昇腾万卡训练通信拓扑实战', channelLabel: '计算', channelKey: 'compute', author: '陈志远', replies: 70 },
      { id: 102, title: '给一线工程师的 Agent 工作流设计清单', channelLabel: 'AI学习', channelKey: 'ai', author: '林书瑶', replies: 95 },
    ],
  }),
  communitySend: vi.fn().mockResolvedValue({ id: 'draft_1' }),
}));

vi.mock('../api/growth', () => ({
  fetchAlerts: vi.fn().mockResolvedValue({
    alerts: [{ id: 88, entityName: '无线频道', kind: '自主分发偏低', message: '自主分发率 56.0%', entityType: 'CHANNEL', entityId: 9 }],
  }),
  fetchDepartments: vi.fn().mockResolvedValue({
    departments: [{ dept: '无线产品线', current: { penetration: 0.56 } }],
  }),
  fetchTasks: vi.fn().mockResolvedValue({ total: 4, tasks: [] }),
  createTask: vi.fn().mockResolvedValue({ task: { id: 901 } }),
  updateAlertStatus: vi.fn().mockResolvedValue({ id: 88, status: 'ACKED' }),
}));

describe('useXiaoJia web assistant store', () => {
  beforeEach(() => {
    const xj = useXiaoJia();
    xj.resetForTest();
  });

  it('locks defaults: corgi avatar, peek enabled, offline engine + 4 LLM provider presets', () => {
    const xj = useXiaoJia();
    expect(xj.state.avatarPresetId).toBe('corgi');
    expect(xj.currentAvatar.value.name).toBe('柯基·小橘');
    expect(xj.currentAvatar.value.spriteBase).toBe('/xiaojia/sprites/corgi');
    expect(xj.state.petMode).toBe('roam');
    expect(xj.state.peekEnabled).toBe(true);
    expect(xj.state.providerId).toBe('offline');
    expect(xj.providerPresets.map((p) => p.id)).toEqual(['offline', 'deepseek', 'minimax', 'qwen', 'kimi']);
  });

  it('executes all 5 scenarios including Human-in-the-Loop draft & growth task approvals', async () => {
    const xj = useXiaoJia();
    const initialArtifacts = xj.state.artifacts.length;

    // Scenario 2: Comparison -> saves Artifact
    await xj.sendPrompt('把我收藏夹和社区里关于万卡训练与 Agent 工作流的核心帖子做个横向对比表');
    expect(xj.state.artifacts.length).toBe(initialArtifacts + 1);

    // Scenario 3: Notes -> Draft + Approval
    await xj.sendPrompt('帮我把这段零散笔记整理成一篇发到计算频道的专栏草稿：RoCE 4MB 切片优化');
    const draftApproval = xj.state.approvals.find((a) => a.type === 'saveDraft');
    expect(draftApproval).toBeTruthy();
    const draftRes = await xj.approveAction(draftApproval!.id);
    expect(draftRes).toContain('草稿箱');
    expect(draftApproval!.status).toBe('approved');

    // Scenario 4: Ops diagnosis -> 3 decisions + GrowthTask Approval
    await xj.sendPrompt('诊断当前运营大盘的核心异常频道，帮我起草增长任务');
    const taskApproval = xj.state.approvals.find((a) => a.type === 'createGrowthTask');
    expect(taskApproval).toBeTruthy();
    const taskRes = await xj.approveAction(taskApproval!.id);
    expect(taskRes).toContain('增长任务');
    expect(taskApproval!.status).toBe('approved');

    // Scenario 5: Avatar + DeepSeek API key + Memory
    xj.setAvatarPreset('panda');
    xj.configureLlm({ providerId: 'deepseek', model: 'deepseek-reasoner', apiKey: 'sk-demo-key' });
    xj.addMemory('每周五自动对比计算与无线频道');
    expect(xj.state.avatarPresetId).toBe('panda');
    expect(xj.state.providerId).toBe('deepseek');
    expect(xj.state.selectedModel).toBe('deepseek-reasoner');
    expect(xj.apiKeyFor('deepseek')).toBe('sk-demo-key');
    expect(xj.state.memories[0]).toBe('每周五自动对比计算与无线频道');
  });

  it('ops pages: page context, real-data channel diagnosis with sandbox link + growth task approval', async () => {
    vi.stubGlobal('fetch', mockDatasetFetch());
    const xj = useXiaoJia();
    expect(xj.isOpsPage.value).toBe(false);
    expect(xj.opsQuickPrompts.value).toEqual([]);

    xj.setPageContext(resolvePageContext({ path: '/channels', name: 'channels', meta: { title: '频道驾驶舱' } }));
    expect(xj.isOpsPage.value).toBe(true);
    expect(xj.opsQuickPrompts.value.map((p) => p.label)).toContain('诊断频道异常');

    await xj.sendPrompt('诊断频道异常');
    const reply = xj.state.messages[xj.state.messages.length - 1]!;
    expect(reply.content).toContain('「2012」');
    expect(reply.links).toEqual([{ label: '在沙盘中查看协同过程', to: '/agent-sandbox?scenario=s1' }]);
    const approval = xj.getApproval(reply.approvalId);
    expect(approval?.payload).toMatchObject({ entityType: 'CHANNEL', entityId: 122 });
    expect(await xj.approveAction(approval!.id)).toContain('增长任务');

    await xj.sendPrompt('解读当前看板');
    expect(xj.state.messages[xj.state.messages.length - 1]!.content).toContain('解读「频道驾驶舱」');

    // Community pages keep the original diagnosis scenario
    xj.setPageContext(resolvePageContext({ path: '/community', meta: { community: true } }));
    await xj.sendPrompt('诊断当前运营大盘的核心异常频道，帮我起草增长任务');
    const legacy = xj.state.messages[xj.state.messages.length - 1]!;
    expect(legacy.content).toContain('运营大盘异动诊断');
    expect(legacy.links).toBeUndefined();
    vi.unstubAllGlobals();
  });
});
