import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import {
  buildDefaultAdminManifest,
  resetPermissionsForTest,
  setManifestForTest,
  useAgentPermissions,
} from './useAgentPermissions';
import { setStoredAuthToken, type PermissionManifest } from './permissionClient';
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

function makePersonalManifest(accountId: string, displayName: string): PermissionManifest {
  return {
    accountId,
    displayName,
    title: '社区成员',
    roleBucket: 'member',
    roleTierLabel: '普通用户 (L2)',
    contextId: `personal:${accountId}`,
    tier: 'L2_PERSONAL',
    manifestVersion: 2,
    memoryNamespace: `personal:${accountId}`,
    dataScope: {
      level: 'self',
      channelIds: [],
      canViewGlobalMetrics: false,
      canViewAuditLog: false,
    },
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

function makeChannelLeadManifest(accountId: string, displayName: string, channelId: string, channelName: string): PermissionManifest {
  return {
    accountId,
    displayName,
    title: `${channelName}频道负责人`,
    roleBucket: 'lead',
    roleTierLabel: '频道负责人 (L1)',
    contextId: `channel:${channelId}`,
    tier: 'L1_CHANNEL',
    manifestVersion: 2,
    memoryNamespace: `channel:${channelId}`,
    dataScope: {
      level: 'channel',
      channelIds: [channelId],
      canViewGlobalMetrics: false,
      canViewAuditLog: false,
    },
    capabilities: [
      'analytics.channel.read',
      'sandbox.view',
      'sandbox.demo_seat',
      'pdca.channel.execute',
      'seminar.invite_expert',
      'seminar.participate',
      'personal.assistant',
    ],
    actionPolicy: { 'pdca.channel.execute': 'L2_DRAFT' },
    uiProfile: {
      agentName: `${channelName} Agent`,
      roleTitle: `${channelName}频道负责人 1+1 搭档`,
      mascotType: 'channel',
      mascotId: channelId,
      allowSkinPicker: false,
      allowedTabs: ['feed', 'chat', 'pdca', 'skills', 'brain'],
      defaultQuickPrompts: [`播报${channelName}频道趋势`],
    },
  };
}

describe('Phase 2: Web 三层记忆隔离、公私视角与 API Key 个人隔离', () => {
  const originalWindow = (globalThis as { window?: unknown }).window;
  let localStorageMock: Storage;

  beforeEach(() => {
    localStorageMock = createMemoryStorage();
    const sessionStorageMock = createMemoryStorage();
    (globalThis as { window?: unknown }).window = {
      localStorage: localStorageMock,
      sessionStorage: sessionStorageMock,
    };
    setStoredAuthToken(null);
    resetPermissionsForTest();
    useXiaoJia().resetForTest();
  });

  afterEach(() => {
    setStoredAuthToken(null);
    resetPermissionsForTest();
    (globalThis as { window?: unknown }).window = originalWindow;
  });

  it('1. 同账号公私视角切换：memories / soul / avatarPresetId 严格分域零串台', () => {
    const xj = useXiaoJia();
    const perms = useAgentPermissions();

    // Admin in global:xiaojia
    expect(perms.memoryScopeBadge.value.tone).toBe('global');
    xj.addMemory('全站治理专属记忆_G1');
    xj.setAvatarPreset('panda');
    xj.updateSoul({ toneStyle: '总控严肃风格' });
    expect(xj.state.memories[0]).toBe('全站治理专属记忆_G1');

    // Switch same account to personal:acc_admin_01
    setManifestForTest(makePersonalManifest('acc_admin_01', '林致远'));
    expect(perms.memoryScopeBadge.value.tone).toBe('personal');
    expect(xj.state.memories).not.toContain('全站治理专属记忆_G1');
    expect(xj.state.avatarPresetId).toBe('corgi');

    xj.addMemory('林致远绝对私有笔记_P1');
    xj.setAvatarPreset('cat');
    expect(xj.state.memories[0]).toBe('林致远绝对私有笔记_P1');

    // Switch back to global:xiaojia -> global state intact, private memory never leaks
    setManifestForTest(buildDefaultAdminManifest());
    expect(xj.state.memories).toContain('全站治理专属记忆_G1');
    expect(xj.state.memories).not.toContain('林致远绝对私有笔记_P1');
    expect(xj.state.avatarPresetId).toBe('panda');
    expect(xj.state.soul.toneStyle).toBe('总控严肃风格');

    // Switch back to personal -> private state intact
    setManifestForTest(makePersonalManifest('acc_admin_01', '林致远'));
    expect(xj.state.memories).toContain('林致远绝对私有笔记_P1');
    expect(xj.state.avatarPresetId).toBe('cat');
  });

  it('2. 跨账号 API Key 严密隔离：账号 A 的秘钥仅存 personal.A.secrets.v2，账号 B 读到空串', () => {
    const xj = useXiaoJia();

    // Account A (semiconductor lead) configures DeepSeek API key
    setManifestForTest(makeChannelLeadManifest('acc_lead_semiconductor', '陈明轩', 'semiconductor', '半导体'));
    xj.configureLlm({ providerId: 'deepseek', model: 'deepseek-chat', apiKey: 'sk-secret-account-a-999' });
    expect(xj.apiKeyFor('deepseek')).toBe('sk-secret-account-a-999');
    expect(localStorageMock.getItem('jiaxian.personal.acc_lead_semiconductor.secrets.v2')).toContain('sk-secret-account-a-999');

    // Switch to Account B (successor) taking over same semiconductor channel -> MUST NOT see A's key
    setManifestForTest(makeChannelLeadManifest('acc_expert_semiconductor_01', '沈清和', 'semiconductor', '半导体'));
    expect(xj.apiKeyFor('deepseek')).toBe('');
    expect(xj.state.providerId).toBe('offline');

    // Switch back to Account A (even in personal mode) -> A still owns their personal API key!
    setManifestForTest(makePersonalManifest('acc_lead_semiconductor', '陈明轩'));
    expect(xj.apiKeyFor('deepseek')).toBe('sk-secret-account-a-999');
  });

  it('3. v1 → v2 一次性无损迁移：保留原 v1 键且无损迁入 acc_admin_01 域与个人秘钥域', () => {
    // Clear everything and seed legacy v1 payload
    localStorageMock.clear();
    localStorageMock.setItem(
      'jiaxian.xiaojia.web.v1',
      JSON.stringify({
        avatarPresetId: 'sprout',
        providerId: 'deepseek',
        selectedModel: 'deepseek-chat',
        apiKeys: { deepseek: 'sk-legacy-v1-key' },
        memories: ['老版本迁移过来的宝贵记忆'],
      }),
    );

    // Trigger reload for acc_admin_01 / global:xiaojia
    setManifestForTest(buildDefaultAdminManifest());
    const xj = useXiaoJia();

    expect(xj.state.avatarPresetId).toBe('sprout');
    expect(xj.state.memories).toContain('老版本迁移过来的宝贵记忆');
    expect(xj.apiKeyFor('deepseek')).toBe('sk-legacy-v1-key');
    expect(localStorageMock.getItem('jiaxian.xiaojia.v2_migrated')).toBe('1');
    // Original v1 key preserved for safe rollback
    expect(localStorageMock.getItem('jiaxian.xiaojia.web.v1')).not.toBeNull();
  });

  it('4. 切至个人视角后：allowSkinPicker 为 true 且全站运营预警零泄露', () => {
    const perms = useAgentPermissions();
    const xj = useXiaoJia();

    setManifestForTest(makePersonalManifest('acc_admin_01', '林致远'));
    expect(perms.manifest.value.uiProfile.allowSkinPicker).toBe(true);
    expect(perms.isPersonalContext.value).toBe(true);
    expect(perms.memoryScopeBadge.value.label).toContain('个人私有记忆');
    expect(xj.state.feed.some((f) => f.id === 'feed_ops_alert')).toBe(false);
    expect(xj.state.skills.some((s) => s.id === 'skill_ops')).toBe(false);
    expect(xj.state.snapshot.openAlerts.length).toBe(0);
  });
});
