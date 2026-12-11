import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { createSSRApp } from 'vue';
import { renderToString } from 'vue/server-renderer';
import {
  buildDefaultAdminManifest,
  resetPermissionsForTest,
  setManifestForTest,
} from './useAgentPermissions';
import {
  getStoredAuthToken,
  issueAgentTokenApi,
  probeWithEphemeralTokenApi,
  setStoredAuthToken,
  type PermissionManifest,
  type SecurityOverviewResponse,
} from './permissionClient';
import {
  hitlStatusLabel,
  resetSecurityCenterForTest,
  useSecurityCenter,
} from './useSecurityCenter';
import { useXiaoJia } from '../assistant/useXiaoJia';
import SecurityCenterView from '../views/community/SecurityCenterView.vue';

function createMemoryStorage(): Storage {
  const map = new Map<string, string>();
  return {
    get length() {
      return map.size;
    },
    clear() {
      map.clear();
    },
    getItem(key: string) {
      return map.has(key) ? map.get(key)! : null;
    },
    key(index: number) {
      return Array.from(map.keys())[index] ?? null;
    },
    removeItem(key: string) {
      map.delete(key);
    },
    setItem(key: string, value: string) {
      map.set(key, String(value));
    },
  };
}

function makeNonAdminManifest(extraCaps: PermissionManifest['capabilities'] = []): PermissionManifest {
  return {
    accountId: 'acc_lead_compute',
    displayName: '周明远',
    title: '计算频道负责人',
    roleBucket: 'lead',
    tier: 'L1_CHANNEL',
    roleTierLabel: 'L1 · 频道负责人',
    manifestVersion: 1,
    memoryNamespace: 'channel:compute',
    contextId: 'ctx:channel:compute',
    capabilities: ['pdca.channel.execute', ...extraCaps],
    dataScope: {
      level: 'channel',
      channelIds: ['compute'],
      canViewGlobalMetrics: false,
      canViewAuditLog: false,
    },
    actionPolicy: {
      'pdca.channel.execute': 'L2_DRAFT',
      'pdca.global.manage': 'L3_CONFIRM',
    },
    uiProfile: {
      agentName: '计算 Agent',
      roleTitle: '计算频道负责人 1+1 搭档',
      mascotType: 'channel',
      mascotId: 'compute',
      allowSkinPicker: false,
      allowedTabs: ['feed', 'chat', 'pdca', 'skills', 'brain'],
      defaultQuickPrompts: ['本频道今日运营简报'],
    },
  };
}

const origWindow = globalThis.window;
const origLocalStorage = globalThis.localStorage;
const origSessionStorage = globalThis.sessionStorage;
const origFetch = globalThis.fetch;

describe('Phase 4: 安全审计中心、零污染演练探针与 Fail-Closed HITL 网关', () => {
  beforeEach(() => {
    const ls = createMemoryStorage();
    const ss = createMemoryStorage();
    Object.defineProperty(globalThis, 'localStorage', { value: ls, configurable: true });
    Object.defineProperty(globalThis, 'sessionStorage', { value: ss, configurable: true });
    Object.defineProperty(globalThis, 'window', {
      value: { localStorage: ls, sessionStorage: ss },
      configurable: true,
    });
    resetPermissionsForTest();
    resetSecurityCenterForTest();
    setStoredAuthToken('human-admin-token-001');
  });

  afterEach(() => {
    Object.defineProperty(globalThis, 'window', { value: origWindow, configurable: true });
    Object.defineProperty(globalThis, 'localStorage', { value: origLocalStorage, configurable: true });
    Object.defineProperty(globalThis, 'sessionStorage', { value: origSessionStorage, configurable: true });
    globalThis.fetch = origFetch;
    resetPermissionsForTest();
    resetSecurityCenterForTest();
  });

  it('issueAgentTokenApi 与 probeWithEphemeralTokenApi 绝不污染当前人类管理员 stored token', async () => {
    const capturedAuthHeaders: string[] = [];
    globalThis.fetch = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
      const url = String(input);
      const headers = (init?.headers ?? {}) as Record<string, string>;
      capturedAuthHeaders.push(`${url}|${headers.Authorization ?? ''}`);
      if (url.includes('/auth/agent-token')) {
        return new Response(JSON.stringify({ token: 'ephemeral-agent-tok-xyz', actorType: 'agent' }), {
          status: 200,
          headers: { 'Content-Type': 'application/json' },
        });
      }
      return new Response(JSON.stringify({ error: 'forbidden', reason: 'agent_forbidden_l4' }), {
        status: 403,
        headers: { 'Content-Type': 'application/json' },
      });
    }) as typeof fetch;

    const issued = await issueAgentTokenApi();
    expect(issued.ok).toBe(true);
    expect(issued.token).toBe('ephemeral-agent-tok-xyz');
    // 铁律：管理员人类令牌纹丝不动
    expect(getStoredAuthToken()).toBe('human-admin-token-001');

    const probe = await probeWithEphemeralTokenApi(
      '/device-hub/api/security/policy',
      'PUT',
      issued.token!,
      { twinActive: false },
    );
    expect(probe.status).toBe(403);
    expect(getStoredAuthToken()).toBe('human-admin-token-001');
    expect(capturedAuthHeaders[0]).toContain('Bearer human-admin-token-001');
    expect(capturedAuthHeaders[1]).toContain('Bearer ephemeral-agent-tok-xyz');
  });

  it('useSecurityCenter 仅在 canViewAuditLog 下加载、支持并发请求合并、切号同步清空防泄露', async () => {
    const sampleOverview: SecurityOverviewResponse = {
      securityVersion: 3,
      twinActive: true,
      boundaries: [
        { id: 'b1', title: 'L1-L2 自主区', desc: '公开语料检索', riskTier: 'L1_L2', enabled: true, locked: false },
        { id: 'b2', title: 'L3 确认区', desc: '高危写操作', riskTier: 'L3_CONFIRM', enabled: true, locked: false },
        { id: 'b3', title: 'L4 绝密区', desc: '硬锁定隔离', riskTier: 'L4_FORBIDDEN', enabled: false, locked: true },
      ],
      approvals: [
        {
          id: 'ap1',
          action: '向计算频道派发 PDCA 任务',
          scope: 'L3_CONFIRM · pdca.global.manage',
          capability: 'pdca.global.manage',
          actionType: 'pdca_create',
          requesterAccountId: 'acc_admin_01',
          requesterName: '林致远',
          requesterActorType: 'agent',
          payloadSummary: '目标 +15%',
          status: 'pending',
          createdAt: '2026-12-11T04:00:00Z',
          expiresAt: Date.now() / 1000 + 600,
        },
      ],
      auditLogs: [],
      summary: {
        pendingApprovals: 1,
        consumedApprovals: 0,
        l4BlockedCount: 2,
        a2aBlockedCount: 0,
        totalAuditLogs: 2,
      },
    };

    const fetchMock = vi.fn(async () => {
      await new Promise((r) => setTimeout(r, 15));
      return new Response(JSON.stringify(sampleOverview), {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      });
    });
    globalThis.fetch = fetchMock as typeof fetch;

    setManifestForTest(buildDefaultAdminManifest(), { hubOnline: true });
    const sec = useSecurityCenter();

    // 并发触发两次非强制加载，应合并为 1 次网络请求
    const [ok1, ok2] = await Promise.all([sec.loadOverview(false), sec.loadOverview(false)]);
    expect(ok1).toBe(true);
    expect(ok2).toBe(true);
    expect(fetchMock).toHaveBeenCalledTimes(1);
    expect(sec.approvals.value.length).toBe(1);

    // 切至非管理员：同步清空防泄露，且再次 loadOverview 不发请求
    setManifestForTest(makeNonAdminManifest(), { hubOnline: true });
    await Promise.resolve();
    const okNonAdmin = await sec.loadOverview(true);
    expect(okNonAdmin).toBe(false);
    expect(sec.approvals.value).toEqual([]);
    expect(fetchMock).toHaveBeenCalledTimes(1);
  });

  it('useXiaoJia.approveAction 在非 L0 或网关拒返时严格 Fail-Closed，绝不调用 :8081 写接口且不置 approved', async () => {
    const calledUrls: string[] = [];
    globalThis.fetch = vi.fn(async (input: RequestInfo | URL) => {
      const url = String(input);
      calledUrls.push(url);
      if (url.includes('/api/security/approvals') && !url.includes('/decide') && !url.includes('/consume')) {
        return new Response(
          JSON.stringify({
            approval: { id: 'hitl_wait_l0', status: 'pending' },
            securityVersion: 2,
          }),
          { status: 201, headers: { 'Content-Type': 'application/json' } },
        );
      }
      return new Response(JSON.stringify({ error: 'forbidden' }), { status: 403 });
    }) as typeof fetch;

    // 1) 非 L0 账号经 capabilityOverrides 获 pdca.global.manage 但无 canViewAuditLog -> 仅入队待 L0 审批，绝不调 /api/growth/tasks
    setManifestForTest(makeNonAdminManifest(['pdca.global.manage']), { hubOnline: true });
    const xj = useXiaoJia();
    const pendingId = 'apr_test_non_l0';
    xj.state.approvals.unshift({
      id: pendingId,
      type: 'createGrowthTask',
      title: '测试增长任务',
      targetSummary: '频道互推',
      payload: {
        title: '测试增长任务',
        alertId: null,
        entityType: 'CHANNEL',
        entityId: 1,
        metric: 'OWN_ENTRY_SHARE',
        targetValue: 0.6,
      },
      status: 'pending',
      createdAt: '12:00',
    });

    const msg = await xj.approveAction(pendingId);
    expect(msg).toContain('等待 L0 管理员二次确认');
    const req = xj.state.approvals.find((a) => a.id === pendingId)!;
    expect(req.status).toBe('pending');
    expect(calledUrls.some((u) => u.includes('/api/growth/tasks'))).toBe(false);

    // 2) L0 管理员但 Hub 网关返回 500 -> Fail-Closed 绝不调 :8081 且不置 approved
    calledUrls.length = 0;
    globalThis.fetch = vi.fn(async (input: RequestInfo | URL) => {
      calledUrls.push(String(input));
      return new Response(JSON.stringify({ error: 'gateway_down' }), { status: 500 });
    }) as typeof fetch;

    setManifestForTest(buildDefaultAdminManifest(), { hubOnline: true });
    const failId = 'apr_test_l0_fail';
    xj.state.approvals.unshift({
      id: failId,
      type: 'ackAlert',
      title: '确认高危告警',
      targetSummary: '预警 #42',
      payload: { alertId: 42 },
      status: 'pending',
      createdAt: '12:01',
    });
    const failMsg = await xj.approveAction(failId);
    expect(failMsg).toContain('Fail-Closed');
    const failReq = xj.state.approvals.find((a) => a.id === failId)!;
    expect(failReq.status).toBe('pending');
    expect(calledUrls.some((u) => u.includes('/api/growth/alerts'))).toBe(false);
  });

  it('SecurityCenterView 完整保留全部 f12-* testid、锁定 f12-bound-b3 且正确渲染 consumed 状态', async () => {
    setManifestForTest(buildDefaultAdminManifest(), { hubOnline: true });
    const sec = useSecurityCenter();
    sec.approvals.value = [
      {
        id: 'ap1',
        action: '待审批 PDCA 派单',
        scope: 'L3_CONFIRM · pdca.global.manage',
        capability: 'pdca.global.manage',
        actionType: 'pdca_create',
        requesterAccountId: 'acc_admin_01',
        requesterName: '林致远',
        requesterActorType: 'agent',
        payloadSummary: '无线频道',
        status: 'pending',
        createdAt: '2026-12-11T04:00:00Z',
        expiresAt: Date.now() / 1000 + 600,
      },
      {
        id: 'ap_done',
        action: '已一次性核销执行单',
        scope: 'L3_CONFIRM · sandbox.dispatch',
        capability: 'sandbox.dispatch',
        actionType: 'step:mac:start',
        requesterAccountId: 'acc_admin_01',
        requesterName: '林致远',
        requesterActorType: 'agent',
        payloadSummary: '核销完成',
        status: 'consumed',
        createdAt: '2026-12-11T04:01:00Z',
        expiresAt: Date.now() / 1000 + 600,
      },
    ];
    expect(hitlStatusLabel('consumed')).toBe('已核销执行 ✓');

    const html = await renderToString(createSSRApp(SecurityCenterView));
    expect(html).toContain('data-testid="f12-security-center"');
    expect(html).toContain('data-testid="f12-twin-toggle"');
    expect(html).toContain('data-testid="f12-bound-b1"');
    expect(html).toContain('data-testid="f12-bound-b2"');
    expect(html).toContain('data-testid="f12-bound-b3"');
    expect(html).toContain('data-testid="f12-approval-queue"');
    expect(html).toContain('data-testid="f12-approve-ap1"');
    expect(html).toContain('data-testid="f12-reject-ap1"');
    expect(html).toContain('data-testid="f12-audit-log"');
    expect(html).toContain('data-testid="f12-sim-l4-btn"');
    expect(html).toContain('data-testid="f12-sim-l3-btn"');
    // b3 必须带 disabled 属性
    expect(html).toMatch(/disabled[^>]*data-testid="f12-bound-b3"/);
    // consumed 状态严禁误渲染为「已驳回」
    expect(html).toContain('已核销执行 ✓');
    expect(html).not.toContain('已驳回');
  });
});
