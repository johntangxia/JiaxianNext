import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import {
  buildDefaultAdminManifest,
  resetPermissionsForTest,
  setManifestForTest,
  useAgentPermissions,
} from './useAgentPermissions';
import { setStoredAuthToken, type PermissionManifest } from './permissionClient';
import {
  resetSeminarA2AForTest,
  setSeminarInvitationsForTest,
  useSeminarA2A,
} from './useSeminarA2A';
import { useXiaoJia } from '../assistant/useXiaoJia';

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

function makeMemberManifest(accountId = 'acc_member_ai-rd_01', displayName = '苏晴'): PermissionManifest {
  return {
    accountId,
    displayName,
    title: 'AI研发社区全栈开发者',
    roleBucket: 'member',
    roleTierLabel: '普通用户 (L2)',
    contextId: `personal:${accountId}`,
    tier: 'L2_PERSONAL',
    manifestVersion: 3,
    memoryNamespace: `personal:${accountId}`,
    dataScope: { level: 'self', channelIds: [], canViewGlobalMetrics: false, canViewAuditLog: false },
    capabilities: ['personal.assistant'],
    actionPolicy: { 'personal.assistant': 'L1_AUTO' },
    uiProfile: {
      agentName: `${displayName}的个人分身`,
      roleTitle: '稼先社区个人助手',
      mascotType: 'personal',
      mascotId: 'corgi',
      allowSkinPicker: true,
      allowedTabs: ['feed', 'chat', 'skills', 'brain'],
      defaultQuickPrompts: ['生成今日 3 分钟早报'],
    },
  };
}

function makeExpertManifest(
  accountId = 'acc_expert_semiconductor_01',
  displayName = '沈清和',
  channelId = 'semiconductor',
): PermissionManifest {
  return {
    accountId,
    displayName,
    title: '半导体钻石认证专家',
    roleBucket: 'expert',
    roleTierLabel: '认证专家 (L2+)',
    contextId: `personal:${accountId}`,
    tier: 'L2_PERSONAL',
    manifestVersion: 3,
    memoryNamespace: `personal:${accountId}`,
    dataScope: { level: 'self', channelIds: [channelId], canViewGlobalMetrics: false, canViewAuditLog: false },
    capabilities: ['sandbox.view', 'seminar.participate', 'personal.assistant'],
    actionPolicy: { 'seminar.participate': 'L1_AUTO', 'personal.assistant': 'L1_AUTO' },
    uiProfile: {
      agentName: `${displayName}的个人分身`,
      roleTitle: '认证专家个人分身',
      mascotType: 'personal',
      mascotId: 'corgi',
      allowSkinPicker: true,
      allowedTabs: ['feed', 'chat', 'skills', 'brain'],
      defaultQuickPrompts: ['生成今日 3 分钟早报'],
    },
  };
}

describe('Phase 3: 普通用户极简个人 Agent 与 L1↔L2 课题研讨闭环隔离', () => {
  const originalWindow = (globalThis as { window?: unknown }).window;

  beforeEach(() => {
    (globalThis as { window?: unknown }).window = {
      localStorage: createMemoryStorage(),
      sessionStorage: createMemoryStorage(),
    };
    setStoredAuthToken(null);
    resetPermissionsForTest();
    resetSeminarA2AForTest();
    useXiaoJia().resetForTest();
  });

  afterEach(() => {
    setStoredAuthToken(null);
    resetPermissionsForTest();
    resetSeminarA2AForTest();
    (globalThis as { window?: unknown }).window = originalWindow;
  });

  it('1. 普通用户 (L2)：无研讨/运营权限，零后台噪音，支持读帖沉淀至 personal:<uid>', () => {
    const perms = useAgentPermissions();
    const sem = useSeminarA2A();
    const xj = useXiaoJia();

    setManifestForTest(makeMemberManifest());
    expect(perms.isPersonalContext.value).toBe(true);
    expect(perms.canViewChannelOps.value).toBe(false);
    expect(sem.canInviteExpert.value).toBe(false);
    expect(sem.canParticipateSeminar.value).toBe(false);
    expect(sem.showSeminarPanel.value).toBe(false);
    expect(xj.connectors.value.length).toBe(2);
    expect(xj.state.feed.some((f) => f.id === 'feed_ops_alert')).toBe(false);

    // Save reading note into personal isolated memory
    xj.addMemory('【读帖笔记 · 计算】《昇腾万卡训练通信拓扑实战》');
    expect(xj.state.memories[0]).toContain('读帖笔记');
    expect(xj.state.memoryItems[0]?.namespace).toBe('personal:acc_member_ai-rd_01');
  });

  it('2. 认证专家 (L2+)：具备 seminar.participate，但无 seminar.invite_expert 与全站运营权限', () => {
    const perms = useAgentPermissions();
    const sem = useSeminarA2A();

    setManifestForTest(makeExpertManifest());
    expect(perms.isPersonalContext.value).toBe(true);
    expect(perms.canViewGlobalOps.value).toBe(false);
    expect(sem.canInviteExpert.value).toBe(false);
    expect(sem.canParticipateSeminar.value).toBe(true);
    expect(sem.showSeminarPanel.value).toBe(true);
  });

  it('3. useSeminarA2A 切换账号时同步清空旧列表，严防跨账号邀请串台', () => {
    const sem = useSeminarA2A();
    setManifestForTest(makeExpertManifest());
    setSeminarInvitationsForTest([
      {
        id: 'sem_mock_1',
        channelId: 'semiconductor',
        channelName: '半导体',
        topic: '2.5D 先进封装热阻边界',
        question: '请给建议',
        inviterAccountId: 'acc_lead_semiconductor',
        inviterName: '陈明轩',
        expertAccountId: 'acc_expert_semiconductor_01',
        expertName: '沈清和',
        status: 'invited',
        draftText: '',
        referencedMemoryCount: 0,
        finalText: '',
        createdAt: '2026-12-11T03:00:00Z',
        updatedAt: '2026-12-11T03:00:00Z',
        submittedAt: null,
        adoptedAt: null,
      },
    ]);
    expect(sem.pendingInviteCount.value).toBe(1);

    // Switch to another account -> invitations MUST be cleared synchronously
    setManifestForTest(buildDefaultAdminManifest());
    expect(sem.state.invitations.length).toBe(0);
    expect(sem.pendingInviteCount.value).toBe(0);
  });
});
