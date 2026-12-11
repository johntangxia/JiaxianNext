/**
 * 稼先社区统一 Agent 权限与身份上下文状态机（Phase 1 · 全端 Manifest 单一事实源）。
 * - Node/SSR Vitest 环境：不发起网络请求，使用确定性 L0_GLOBAL 测试态 Manifest（零破坏既有 54 套测试）。
 * - 浏览器运行时：自动签发/复用会话令牌，支持 SSE permissionsVersion 热更新；离线态仅允许只读降级，
 *   对 L3_CONFIRM / L4_FORBIDDEN 写操作严格 Fail-Closed 拒绝。
 */
import { computed, reactive } from 'vue';
import type { Router } from 'vue-router';
import {
  fetchMyPermissionsApi,
  getStoredAuthToken,
  setStoredAuthToken,
  switchDemoAccountApi,
  switchSessionContextApi,
  type AccountRecord,
  type AgentContextSummary,
  type AuthSessionBundle,
  type AutonomyLevel,
  type CapabilityId,
  type PermissionManifest,
} from './permissionClient';

const MANIFEST_CACHE_KEY = 'jiaxian.manifest.cache.v1';
const ACCOUNT_ID_CACHE_KEY = 'jiaxian.agent.account_id.v1';

export function buildDefaultAdminManifest(): PermissionManifest {
  return {
    accountId: 'acc_admin_01',
    displayName: '林致远',
    title: '社区总负责人 · 社区管理员',
    roleBucket: 'admin',
    roleTierLabel: '管理员 (L0)',
    contextId: 'global:xiaojia',
    tier: 'L0_GLOBAL',
    manifestVersion: 1,
    memoryNamespace: 'global',
    dataScope: {
      level: 'all',
      channelIds: ['*'],
      canViewGlobalMetrics: true,
      canViewAuditLog: true,
    },
    capabilities: [
      'admin.permissions.manage',
      'analytics.channel.read',
      'analytics.global.read',
      'pdca.channel.execute',
      'pdca.global.manage',
      'personal.assistant',
      'sandbox.demo_seat',
      'sandbox.dispatch',
      'sandbox.view',
      'seminar.invite_expert',
      'seminar.participate',
    ],
    actionPolicy: {
      'analytics.global.read': 'L1_AUTO',
      'analytics.channel.read': 'L1_AUTO',
      'sandbox.view': 'L1_AUTO',
      'sandbox.dispatch': 'L3_CONFIRM',
      'sandbox.demo_seat': 'L1_AUTO',
      'pdca.global.manage': 'L3_CONFIRM',
      'pdca.channel.execute': 'L2_DRAFT',
      'seminar.invite_expert': 'L2_DRAFT',
      'seminar.participate': 'L1_AUTO',
      'personal.assistant': 'L1_AUTO',
      'admin.permissions.manage': 'L4_FORBIDDEN',
    },
    uiProfile: {
      agentName: '小稼',
      roleTitle: '稼先社区总控智能体',
      mascotType: 'xiaojia',
      mascotId: 'corgi',
      allowSkinPicker: true,
      allowedTabs: ['feed', 'chat', 'pdca', 'skills', 'brain'],
      defaultQuickPrompts: [
        '全站今日运营大盘异动诊断',
        '触发 26 领域频道定时巡检并生成 PDCA 方案',
        '汇总跨领域 AI 战略研讨最新进展',
      ],
    },
  };
}

function loadCachedManifest(): PermissionManifest | null {
  if (typeof window === 'undefined') return null;
  try {
    const raw = window.localStorage.getItem(MANIFEST_CACHE_KEY);
    if (!raw) return null;
    const parsed = JSON.parse(raw) as PermissionManifest;
    if (parsed && typeof parsed.accountId === 'string' && Array.isArray(parsed.capabilities)) {
      return parsed;
    }
  } catch {
    // ignore corrupted cache
  }
  return null;
}

function saveCachedManifest(manifest: PermissionManifest): void {
  if (typeof window === 'undefined') return;
  try {
    window.localStorage.setItem(MANIFEST_CACHE_KEY, JSON.stringify(manifest));
    window.localStorage.setItem(ACCOUNT_ID_CACHE_KEY, manifest.accountId);
  } catch {
    // ignore storage quota errors
  }
}

function getLastAccountId(): string | null {
  if (typeof window === 'undefined') return null;
  try {
    return window.localStorage.getItem(ACCOUNT_ID_CACHE_KEY);
  } catch {
    return null;
  }
}

const isNodeEnv = typeof window === 'undefined';

interface PermissionState {
  ready: boolean;
  hubOnline: boolean;
  switching: boolean;
  permissionsVersion: number;
  account: AccountRecord | null;
  availableContexts: AgentContextSummary[];
  activeContextId: string;
  manifest: PermissionManifest;
  lastNotice: string | null;
}

const state = reactive<PermissionState>({
  ready: isNodeEnv,
  hubOnline: isNodeEnv,
  switching: false,
  permissionsVersion: 1,
  account: null,
  availableContexts: [],
  activeContextId: 'global:xiaojia',
  manifest: loadCachedManifest() ?? buildDefaultAdminManifest(),
  lastNotice: null,
});

let bootPromise: Promise<void> | null = null;
let refreshPromise: Promise<void> | null = null;
const changeListeners = new Set<(m: PermissionManifest) => void>();

function applyBundle(bundle: {
  account: AccountRecord;
  availableContexts: AgentContextSummary[];
  activeContextId: string;
  manifest: PermissionManifest;
  permissionsVersion: number;
}): void {
  state.account = bundle.account;
  state.availableContexts = bundle.availableContexts;
  state.activeContextId = bundle.activeContextId;
  state.manifest = bundle.manifest;
  state.permissionsVersion = bundle.permissionsVersion;
  state.hubOnline = true;
  state.ready = true;
  saveCachedManifest(bundle.manifest);
  for (const fn of changeListeners) {
    try {
      fn(bundle.manifest);
    } catch {
      // isolate listener errors
    }
  }
}

export function onManifestChange(listener: (m: PermissionManifest) => void): () => void {
  changeListeners.add(listener);
  return () => changeListeners.delete(listener);
}

/**
 * 换岗吊销优雅恢复（1-shot 非递归）：
 * 当服务端告知旧岗位上下文已吊销（contextRevoked === true）时，自动用旧令牌换发回落上下文（如 personal:<uid>）的新令牌。
 */
async function handleRevokedContextIfNeeded(bundle: AuthSessionBundle): Promise<void> {
  if (bundle.contextRevoked && bundle.activeContextId) {
    const res = await switchSessionContextApi(bundle.activeContextId);
    if (res.ok && res.data) {
      applyBundle(res.data);
      state.lastNotice = `原岗位角色已交接，已自动切换至「${res.data.manifest.uiProfile.agentName}」`;
      return;
    }
  }
  applyBundle(bundle);
}

export async function ensureSession(defaultAccountId = 'acc_admin_01'): Promise<void> {
  if (typeof window === 'undefined') {
    state.ready = true;
    return;
  }
  if (state.ready && state.hubOnline && getStoredAuthToken()) return;
  if (bootPromise) return bootPromise;

  bootPromise = (async () => {
    const existingTok = getStoredAuthToken();
    if (existingTok) {
      const { status, bundle } = await fetchMyPermissionsApi();
      if (bundle) {
        await handleRevokedContextIfNeeded(bundle);
        return;
      }
      if (status === 401) {
        setStoredAuthToken(null);
      } else if (status === 0) {
        // 断网离线降级：保留缓存 Manifest 只读展示，严守 Fail-Closed
        state.hubOnline = false;
        state.ready = true;
        return;
      }
    }

    const preferredId = getLastAccountId() || defaultAccountId;
    const switched =
      (await switchDemoAccountApi(preferredId)) ??
      (preferredId !== defaultAccountId ? await switchDemoAccountApi(defaultAccountId) : null);

    if (switched) {
      applyBundle(switched);
    } else {
      state.hubOnline = false;
      state.ready = true;
    }
  })().finally(() => {
    bootPromise = null;
  });

  return bootPromise;
}

export async function refreshMyPermissions(): Promise<boolean> {
  if (typeof window === 'undefined') return true;
  if (!getStoredAuthToken()) {
    await ensureSession();
    return state.hubOnline;
  }
  if (refreshPromise) {
    await refreshPromise;
    return state.hubOnline;
  }
  refreshPromise = (async () => {
    const { status, bundle } = await fetchMyPermissionsApi();
    if (bundle) {
      await handleRevokedContextIfNeeded(bundle);
    } else if (status === 401) {
      setStoredAuthToken(null);
      await ensureSession();
    } else if (status === 0) {
      state.hubOnline = false;
    }
  })().finally(() => {
    refreshPromise = null;
  });
  await refreshPromise;
  return state.hubOnline;
}

export function onHubPermissionsVersion(ver?: number): void {
  if (typeof window === 'undefined' || typeof ver !== 'number') return;
  if (ver > state.permissionsVersion) {
    void refreshMyPermissions();
  }
}

export function hasCapability(cap: CapabilityId): boolean {
  return state.manifest.capabilities.includes(cap);
}

/**
 * 写操作门禁（严格执行离线 Fail-Closed）：
 * 浏览器断网（!hubOnline）时，所有 L3_CONFIRM / L4_FORBIDDEN 写能力恒返回 false。
 */
export function canMutate(cap: CapabilityId): boolean {
  if (!hasCapability(cap)) return false;
  const level: AutonomyLevel = state.manifest.actionPolicy[cap] ?? 'L1_AUTO';
  if (!state.hubOnline && (level === 'L3_CONFIRM' || level === 'L4_FORBIDDEN')) {
    return false;
  }
  return true;
}

export function canAccessPath(path: string): boolean {
  // 社区前台与移动终端页始终可访问
  if (path === '/community' || path.startsWith('/community/') || path === '/agent-device') {
    return true;
  }
  if (path.startsWith('/admin/')) {
    return hasCapability('admin.permissions.manage');
  }
  if (path === '/agent-sandbox') {
    return hasCapability('sandbox.view');
  }
  if (path === '/channels' || path.startsWith('/channels/')) {
    return hasCapability('analytics.global.read') || hasCapability('analytics.channel.read');
  }
  // 其他全站运营分析路由需全站读权限
  return hasCapability('analytics.global.read');
}

export function defaultLandingPath(): string {
  if (hasCapability('analytics.global.read')) return '/management';
  if (hasCapability('sandbox.view') && hasCapability('analytics.channel.read')) return '/agent-sandbox';
  return '/community';
}

export async function switchAccount(accountId: string, router?: Router): Promise<boolean> {
  if (typeof window === 'undefined') return false;
  state.switching = true;
  try {
    const bundle = await switchDemoAccountApi(accountId);
    if (!bundle) {
      state.hubOnline = false;
      state.lastNotice = '策略中枢未连接，无法切换账号。';
      return false;
    }
    applyBundle(bundle);
    state.lastNotice = `已切换至「${bundle.manifest.displayName} · ${bundle.manifest.roleTierLabel}」`;
    if (router) {
      const curPath = router.currentRoute.value.path;
      if (!canAccessPath(curPath)) {
        await router.replace({ path: defaultLandingPath() });
      }
    }
    return true;
  } finally {
    state.switching = false;
  }
}

export async function switchContext(contextId: string, router?: Router): Promise<boolean> {
  if (typeof window === 'undefined') return false;
  if (!contextId || contextId === state.activeContextId) return true;
  state.switching = true;
  try {
    const res = await switchSessionContextApi(contextId);
    if (!res.ok || !res.data) {
      if (res.status === 0) state.hubOnline = false;
      state.lastNotice = res.status === 403 ? '无权切换至目标视角上下文。' : '切换公私视角失败，请检查策略中枢连接。';
      return false;
    }
    applyBundle(res.data);
    state.lastNotice = `已切换至「${res.data.manifest.uiProfile.agentName}」`;
    if (router) {
      const curPath = router.currentRoute.value.path;
      if (!canAccessPath(curPath)) {
        await router.replace({ path: defaultLandingPath() });
      }
    }
    return true;
  } finally {
    state.switching = false;
  }
}

/** 仅供 Vitest 单测注入指定角色 Manifest 与在线状态。 */
export function setManifestForTest(
  manifest: PermissionManifest,
  opts?: { hubOnline?: boolean; availableContexts?: AgentContextSummary[] },
): void {
  state.manifest = manifest;
  state.account = {
    accountId: manifest.accountId,
    displayName: manifest.displayName,
    title: manifest.title,
    roles: [],
    capabilityOverrides: { grant: [], revoke: [] },
    autonomyOverrides: {},
  };
  state.activeContextId = manifest.contextId;
  if (opts?.availableContexts) {
    state.availableContexts = opts.availableContexts;
  } else {
    const primaryCtx: AgentContextSummary = {
      contextId: manifest.contextId,
      tier: manifest.tier,
      label: manifest.uiProfile.agentName,
      channelId: manifest.tier === 'L1_CHANNEL' ? manifest.dataScope.channelIds[0] ?? null : null,
      memoryNamespace: manifest.memoryNamespace,
    };
    const contexts: AgentContextSummary[] = [primaryCtx];
    if (manifest.tier !== 'L2_PERSONAL') {
      contexts.push({
        contextId: `personal:${manifest.accountId}`,
        tier: 'L2_PERSONAL',
        label: `${manifest.displayName}的个人分身`,
        channelId: null,
        memoryNamespace: `personal:${manifest.accountId}`,
      });
    }
    state.availableContexts = contexts;
  }
  state.permissionsVersion = manifest.manifestVersion;
  state.ready = true;
  state.hubOnline = opts?.hubOnline ?? true;
  for (const fn of changeListeners) fn(manifest);
}

export function resetPermissionsForTest(): void {
  setManifestForTest(buildDefaultAdminManifest(), { hubOnline: true });
}

export function formatMemoryScopeBadge(manifest: PermissionManifest): {
  label: string;
  shortLabel: string;
  tone: 'global' | 'channel' | 'personal';
} {
  const ns = manifest.memoryNamespace || '';
  if (ns === 'global') {
    return { label: '🌐 全站组织记忆', shortLabel: '全站组织', tone: 'global' };
  }
  if (ns.startsWith('channel:')) {
    const chLabel = manifest.uiProfile.agentName.replace(/\s*Agent$/i, '') || ns.slice(8);
    return { label: `🏢 ${chLabel}频道组织资产`, shortLabel: `${chLabel}频道资产`, tone: 'channel' };
  }
  return { label: '🔒 个人私有记忆', shortLabel: '个人私有', tone: 'personal' };
}

export function useAgentPermissions() {
  return {
    state,
    manifest: computed(() => state.manifest),
    availableContexts: computed(() => state.availableContexts),
    activeContextId: computed(() => state.activeContextId),
    hasMultipleContexts: computed(() => state.availableContexts.length > 1),
    isPersonalContext: computed(() => state.manifest.tier === 'L2_PERSONAL'),
    memoryScopeBadge: computed(() => formatMemoryScopeBadge(state.manifest)),
    hubOnline: computed(() => state.hubOnline),
    ready: computed(() => state.ready),
    canViewGlobalOps: computed(() => hasCapability('analytics.global.read')),
    canViewChannelOps: computed(() => hasCapability('analytics.global.read') || hasCapability('analytics.channel.read')),
    canManagePermissions: computed(() => hasCapability('admin.permissions.manage')),
    canManagePdca: computed(() => hasCapability('pdca.global.manage')),
    canExecutePdca: computed(() => hasCapability('pdca.global.manage') || hasCapability('pdca.channel.execute')),
    canDispatchSandbox: computed(() => hasCapability('sandbox.dispatch')),
    canViewSandbox: computed(() => hasCapability('sandbox.view')),
    hasCapability,
    canMutate,
    canAccessPath,
    defaultLandingPath,
    ensureSession,
    refreshMyPermissions,
    switchAccount,
    switchContext,
    onHubPermissionsVersion,
    onManifestChange,
  };
}
