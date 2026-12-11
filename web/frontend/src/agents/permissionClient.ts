/**
 * 稼先社区统一多智能体权限与会话客户端（Phase 1 · 纯 TS，零 Element Plus 依赖，兼容 Node Vitest）。
 * 通过 Vite `/device-hub/*` 代理直连策略中枢（:5192）。
 */

export type AutonomyLevel = 'L1_AUTO' | 'L2_DRAFT' | 'L3_CONFIRM' | 'L4_FORBIDDEN';

export type CapabilityId =
  | 'analytics.global.read'
  | 'analytics.channel.read'
  | 'sandbox.view'
  | 'sandbox.dispatch'
  | 'sandbox.demo_seat'
  | 'pdca.global.manage'
  | 'pdca.channel.execute'
  | 'seminar.invite_expert'
  | 'seminar.participate'
  | 'personal.assistant'
  | 'admin.permissions.manage';

export type AgentTier = 'L0_GLOBAL' | 'L1_CHANNEL' | 'L2_PERSONAL';
export type RoleBucket = 'admin' | 'lead' | 'expert' | 'member';

export interface AccountRecord {
  accountId: string;
  displayName: string;
  title: string;
  primaryChannel?: string;
  roles: string[];
  capabilityOverrides: {
    grant: CapabilityId[];
    revoke: CapabilityId[];
  };
  autonomyOverrides: Partial<Record<CapabilityId, AutonomyLevel>>;
  updatedAt?: string;
  updatedBy?: string;
}

export interface AgentContextSummary {
  contextId: string;
  tier: AgentTier;
  label: string;
  channelId: string | null;
  memoryNamespace: string;
}

export interface PermissionManifest {
  accountId: string;
  displayName: string;
  title: string;
  roleBucket: RoleBucket;
  roleTierLabel: string;
  contextId: string;
  tier: AgentTier;
  manifestVersion: number;
  memoryNamespace: string;
  dataScope: {
    level: 'all' | 'channel' | 'self';
    channelIds: string[];
    canViewGlobalMetrics: boolean;
    canViewAuditLog: boolean;
  };
  capabilities: CapabilityId[];
  actionPolicy: Partial<Record<CapabilityId, AutonomyLevel>>;
  uiProfile: {
    agentName: string;
    roleTitle: string;
    mascotType: 'xiaojia' | 'channel' | 'personal';
    mascotId: string;
    allowSkinPicker: boolean;
    allowedTabs: string[];
    defaultQuickPrompts: string[];
  };
}

export interface AuthSessionBundle {
  token?: string;
  actorType?: 'human' | 'agent';
  contextRevoked?: boolean;
  account: AccountRecord;
  availableContexts: AgentContextSummary[];
  activeContextId: string;
  manifest: PermissionManifest;
  permissionsVersion: number;
}

export interface ScopedMemoryEntry {
  id: string;
  namespace: string;
  text: string;
  source: 'manual' | 'pdca_playbook' | 'handover' | 'seed' | string;
  createdBy: string;
  createdByName: string;
  createdAt: string;
}

export interface ScopedMemoryResponse {
  namespace: string;
  scopeLabel: string;
  items: ScopedMemoryEntry[];
  entry?: ScopedMemoryEntry;
  deletedId?: string;
}

export interface HandoverResponse {
  channelId: string;
  channelName: string;
  fromAccount: AccountRecord;
  toAccount: AccountRecord;
  fromManifest: PermissionManifest;
  toManifest: PermissionManifest;
  permissionsVersion: number;
  channelMemoryCount?: number;
}

export interface CertifiedExpertItem {
  accountId: string;
  displayName: string;
  title: string;
  channelId: string;
  channelName: string;
}

export interface SeminarInvitation {
  id: string;
  channelId: string;
  channelName: string;
  topic: string;
  question: string;
  inviterAccountId: string;
  inviterName: string;
  expertAccountId: string;
  expertName: string;
  status: 'invited' | 'draft_ready' | 'submitted' | 'adopted';
  draftText: string;
  referencedMemoryCount: number;
  finalText: string;
  createdAt: string;
  updatedAt: string;
  submittedAt: string | null;
  adoptedAt: string | null;
}

export interface A2ARouteResult {
  allowed?: boolean;
  routeId?: string;
  tierPath?: string;
  targetId?: string;
  channelId?: string;
  error?: string;
  reason?: string;
  retryAfterSeconds?: number;
}

export interface A2AStats {
  a2aVersion: number;
  tier: AgentTier;
  invitationsCount: number;
  allowedRoutes: number;
  blockedRoutes: number;
  rateLimits: Record<string, number>;
  routeLog: Array<Record<string, unknown>>;
}

export interface CapabilityMeta {
  id: CapabilityId;
  label: string;
  group: string;
  defaultAutonomy: AutonomyLevel;
  desc: string;
}

export interface ChannelMeta {
  id: string;
  name: string;
  mascotTitle: string;
  district: string;
}

export interface PermissionsCatalog {
  capabilities: CapabilityMeta[];
  autonomyLevels: AutonomyLevel[];
  roleTemplates: Record<string, CapabilityId[]>;
  channels: ChannelMeta[];
}

export interface AccountCounts {
  all: number;
  admin: number;
  lead: number;
  expert: number;
  member: number;
}

export interface AccountsListResponse {
  accounts: AccountRecord[];
  manifestsByAccount: Record<string, PermissionManifest>;
  total: number;
  page: number;
  pageSize: number;
  counts: AccountCounts;
  permissionsVersion: number;
}

export interface DemoDirectoryItem {
  accountId: string;
  displayName: string;
  title: string;
  roleBucket: RoleBucket;
  tierLabel: string;
  primaryChannel: string;
  primaryChannelName: string;
}

export interface DemoDirectoryResponse {
  featured: DemoDirectoryItem[];
  items: DemoDirectoryItem[];
  total: number;
  page: number;
  pageSize: number;
  counts: AccountCounts;
}

const TOKEN_STORAGE_KEY = 'jiaxian.agent.auth_token.v1';

let memoryToken: string | null = null;

export function getStoredAuthToken(): string | null {
  if (memoryToken) return memoryToken;
  if (typeof window === 'undefined') return null;
  try {
    const raw = window.sessionStorage.getItem(TOKEN_STORAGE_KEY);
    if (raw) {
      memoryToken = raw;
      return raw;
    }
  } catch {
    // ignore storage errors
  }
  return null;
}

export function setStoredAuthToken(token: string | null): void {
  memoryToken = token;
  if (typeof window === 'undefined') return;
  try {
    if (token) window.sessionStorage.setItem(TOKEN_STORAGE_KEY, token);
    else window.sessionStorage.removeItem(TOKEN_STORAGE_KEY);
  } catch {
    // ignore storage errors
  }
}

export function getAuthHeaders(extra?: Record<string, string>): Record<string, string> {
  const headers: Record<string, string> = { ...(extra ?? {}) };
  const tok = getStoredAuthToken();
  if (tok) headers.Authorization = `Bearer ${tok}`;
  return headers;
}

async function fetchJsonWithTimeout<T>(url: string, init: RequestInit, timeoutMs = 2500): Promise<{ ok: boolean; status: number; data: T | null }> {
  const ctrl = typeof AbortController !== 'undefined' ? new AbortController() : null;
  const timer = ctrl ? setTimeout(() => ctrl.abort(), timeoutMs) : null;
  try {
    const res = await fetch(url, { ...init, signal: ctrl?.signal });
    const text = await res.text();
    const data = text ? (JSON.parse(text) as T) : null;
    return { ok: res.ok, status: res.status, data };
  } catch {
    return { ok: false, status: 0, data: null };
  } finally {
    if (timer) clearTimeout(timer);
  }
}

export async function switchDemoAccountApi(accountId: string, contextId?: string): Promise<AuthSessionBundle | null> {
  const res = await fetchJsonWithTimeout<AuthSessionBundle>(
    '/device-hub/auth/switch-demo',
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(contextId ? { accountId, contextId } : { accountId }),
    },
    3000,
  );
  if (!res.ok || !res.data) return null;
  if (res.data.token) setStoredAuthToken(res.data.token);
  return res.data;
}

export async function fetchMyPermissionsApi(): Promise<{ status: number; bundle: AuthSessionBundle | null }> {
  const res = await fetchJsonWithTimeout<AuthSessionBundle>(
    '/device-hub/api/permissions/me',
    { method: 'GET', headers: getAuthHeaders() },
    2500,
  );
  return { status: res.status, bundle: res.ok ? res.data : null };
}

export async function fetchPermissionCatalogApi(): Promise<PermissionsCatalog | null> {
  const res = await fetchJsonWithTimeout<PermissionsCatalog>(
    '/device-hub/api/permissions/catalog',
    { method: 'GET', headers: getAuthHeaders() },
    3500,
  );
  return res.ok ? res.data : null;
}

export async function fetchAllAccountsApi(params: {
  role?: string;
  channel?: string;
  q?: string;
  page?: number;
  pageSize?: number;
} = {}): Promise<{ ok: boolean; status: number; data: AccountsListResponse | null }> {
  const qs = new URLSearchParams();
  if (params.role && params.role !== 'all') qs.set('role', params.role);
  if (params.channel && params.channel !== 'all') qs.set('channel', params.channel);
  if (params.q?.trim()) qs.set('q', params.q.trim());
  qs.set('page', String(params.page ?? 1));
  qs.set('pageSize', String(params.pageSize ?? 25));
  return fetchJsonWithTimeout<AccountsListResponse>(
    `/device-hub/api/permissions/accounts?${qs.toString()}`,
    { method: 'GET', headers: getAuthHeaders() },
    4000,
  );
}

export async function updateAccountPermissionsApi(
  accountId: string,
  payload: {
    roles?: string[];
    capabilityOverrides?: { grant: CapabilityId[]; revoke: CapabilityId[] };
    autonomyOverrides?: Partial<Record<CapabilityId, AutonomyLevel>>;
  },
): Promise<{ ok: boolean; status: number; data: { account: AccountRecord; manifest: PermissionManifest; permissionsVersion: number } | null }> {
  return fetchJsonWithTimeout(
    `/device-hub/api/permissions/accounts/${encodeURIComponent(accountId)}`,
    {
      method: 'PUT',
      headers: getAuthHeaders({ 'Content-Type': 'application/json' }),
      body: JSON.stringify(payload),
    },
    4000,
  );
}

export async function fetchDemoDirectoryApi(params: {
  role?: string;
  channel?: string;
  q?: string;
  page?: number;
  pageSize?: number;
} = {}): Promise<DemoDirectoryResponse | null> {
  const qs = new URLSearchParams();
  if (params.role && params.role !== 'all') qs.set('role', params.role);
  if (params.channel && params.channel !== 'all') qs.set('channel', params.channel);
  if (params.q?.trim()) qs.set('q', params.q.trim());
  qs.set('page', String(params.page ?? 1));
  qs.set('pageSize', String(params.pageSize ?? 20));
  const res = await fetchJsonWithTimeout<DemoDirectoryResponse>(
    `/device-hub/auth/demo-directory?${qs.toString()}`,
    { method: 'GET' },
    3000,
  );
  return res.ok ? res.data : null;
}

export async function switchSessionContextApi(
  contextId: string,
): Promise<{ ok: boolean; status: number; data: AuthSessionBundle | null }> {
  const res = await fetchJsonWithTimeout<AuthSessionBundle>(
    '/device-hub/auth/session',
    {
      method: 'POST',
      headers: getAuthHeaders({ 'Content-Type': 'application/json' }),
      body: JSON.stringify({ contextId }),
    },
    3000,
  );
  if (res.ok && res.data?.token) {
    setStoredAuthToken(res.data.token);
  }
  return res;
}

export async function fetchScopedMemoriesApi(
  namespace?: string,
): Promise<{ ok: boolean; status: number; data: ScopedMemoryResponse | null }> {
  const qs = namespace ? `?namespace=${encodeURIComponent(namespace)}` : '';
  return fetchJsonWithTimeout<ScopedMemoryResponse>(
    `/device-hub/api/memories${qs}`,
    { method: 'GET', headers: getAuthHeaders() },
    3000,
  );
}

export async function addScopedMemoryApi(
  text: string,
  namespace?: string,
): Promise<{ ok: boolean; status: number; data: ScopedMemoryResponse | null }> {
  return fetchJsonWithTimeout<ScopedMemoryResponse>(
    '/device-hub/api/memories',
    {
      method: 'POST',
      headers: getAuthHeaders({ 'Content-Type': 'application/json' }),
      body: JSON.stringify(namespace ? { text, namespace } : { text }),
    },
    3000,
  );
}

export async function deleteScopedMemoryApi(
  memoryId: string,
  namespace?: string,
): Promise<{ ok: boolean; status: number; data: ScopedMemoryResponse | null }> {
  const qs = namespace ? `?namespace=${encodeURIComponent(namespace)}` : '';
  return fetchJsonWithTimeout<ScopedMemoryResponse>(
    `/device-hub/api/memories/${encodeURIComponent(memoryId)}${qs}`,
    { method: 'DELETE', headers: getAuthHeaders() },
    3000,
  );
}

export async function handoverChannelLeadApi(payload: {
  channelId: string;
  fromAccountId: string;
  toAccountId: string;
  note?: string;
}): Promise<{ ok: boolean; status: number; data: HandoverResponse | null }> {
  return fetchJsonWithTimeout<HandoverResponse>(
    '/device-hub/api/permissions/handover',
    {
      method: 'POST',
      headers: getAuthHeaders({ 'Content-Type': 'application/json' }),
      body: JSON.stringify(payload),
    },
    4000,
  );
}

export async function fetchChannelExpertsApi(
  channelId: string,
  q = '',
): Promise<{ ok: boolean; status: number; data: { channelId: string; channelName: string; experts: CertifiedExpertItem[]; total: number } | null }> {
  const qs = new URLSearchParams();
  if (channelId) qs.set('channel', channelId);
  if (q.trim()) qs.set('q', q.trim());
  return fetchJsonWithTimeout(
    `/device-hub/api/a2a/experts?${qs.toString()}`,
    { method: 'GET', headers: getAuthHeaders() },
    3500,
  );
}

export async function fetchSeminarInvitationsApi(): Promise<{
  ok: boolean;
  status: number;
  data: { a2aVersion: number; tier: AgentTier; invitations: SeminarInvitation[]; pendingCount: number } | null;
}> {
  return fetchJsonWithTimeout(
    '/device-hub/api/a2a/invitations',
    { method: 'GET', headers: getAuthHeaders() },
    3500,
  );
}

export async function createSeminarInvitationApi(payload: {
  channelId: string;
  expertAccountId: string;
  topic: string;
  question?: string;
}): Promise<{
  ok: boolean;
  status: number;
  data: { invitation?: SeminarInvitation; a2aVersion?: number; error?: string; reason?: string; retryAfterSeconds?: number } | null;
}> {
  return fetchJsonWithTimeout(
    '/device-hub/api/a2a/invitations',
    {
      method: 'POST',
      headers: getAuthHeaders({ 'Content-Type': 'application/json' }),
      body: JSON.stringify(payload),
    },
    4000,
  );
}

export async function preResearchInvitationApi(
  invitationId: string,
): Promise<{
  ok: boolean;
  status: number;
  data: { invitation?: SeminarInvitation; a2aVersion?: number; error?: string; reason?: string } | null;
}> {
  return fetchJsonWithTimeout(
    `/device-hub/api/a2a/invitations/${encodeURIComponent(invitationId)}/pre-research`,
    {
      method: 'POST',
      headers: getAuthHeaders({ 'Content-Type': 'application/json' }),
      body: '{}',
    },
    4000,
  );
}

export async function submitSeminarResponseApi(
  invitationId: string,
  payload: { finalText: string; saveToPersonalMemory?: boolean },
): Promise<{
  ok: boolean;
  status: number;
  data: { invitation?: SeminarInvitation; a2aVersion?: number; error?: string; reason?: string } | null;
}> {
  return fetchJsonWithTimeout(
    `/device-hub/api/a2a/invitations/${encodeURIComponent(invitationId)}/submit`,
    {
      method: 'POST',
      headers: getAuthHeaders({ 'Content-Type': 'application/json' }),
      body: JSON.stringify(payload),
    },
    4000,
  );
}

export async function adoptSeminarResponseApi(
  invitationId: string,
): Promise<{
  ok: boolean;
  status: number;
  data: { invitation?: SeminarInvitation; a2aVersion?: number; error?: string; reason?: string } | null;
}> {
  return fetchJsonWithTimeout(
    `/device-hub/api/a2a/invitations/${encodeURIComponent(invitationId)}/adopt`,
    {
      method: 'POST',
      headers: getAuthHeaders({ 'Content-Type': 'application/json' }),
      body: '{}',
    },
    4000,
  );
}

export async function sendA2ARouteApi(payload: {
  targetTier: string;
  targetId: string;
  channelId?: string;
  invitationId?: string;
}): Promise<{ ok: boolean; status: number; data: A2ARouteResult | null }> {
  return fetchJsonWithTimeout<A2ARouteResult>(
    '/device-hub/api/a2a/route',
    {
      method: 'POST',
      headers: getAuthHeaders({ 'Content-Type': 'application/json' }),
      body: JSON.stringify(payload),
    },
    3500,
  );
}

// ---------------------------------------------------------------------------
// Phase 4: 安全审计中心、跨端 L3_CONFIRM HITL 队列与零污染演练探针
// ---------------------------------------------------------------------------

export interface SecurityBoundary {
  id: 'b1' | 'b2' | 'b3' | string;
  title: string;
  desc: string;
  riskTier: string;
  enabled: boolean;
  locked: boolean;
}

export type HitlApprovalStatus = 'pending' | 'approved' | 'consumed' | 'rejected';

export interface HitlApprovalRecord {
  id: string;
  action: string;
  scope: string;
  capability: string;
  actionType: string;
  payloadHash?: string;
  requesterAccountId: string;
  requesterName: string;
  requesterActorType: 'human' | 'agent';
  payloadSummary: string;
  status: HitlApprovalStatus;
  createdAt: string;
  expiresAt: number;
  decidedBy?: string | null;
  decidedByName?: string | null;
  decidedAt?: string | null;
  consumedAt?: string | null;
  seed?: boolean;
}

export interface SecurityAuditEntry {
  id: string;
  time: string;
  createdAt: string;
  category: string;
  severity: 'info' | 'warning' | 'critical' | string;
  actorAccountId: string;
  actorName: string;
  actorType: 'human' | 'agent';
  action: string;
  target: string;
  result: string;
  reason: string;
  detail: string;
}

export interface SecurityOverviewResponse {
  securityVersion: number;
  twinActive: boolean;
  boundaries: SecurityBoundary[];
  approvals: HitlApprovalRecord[];
  auditLogs: SecurityAuditEntry[];
  summary: {
    pendingApprovals: number;
    consumedApprovals: number;
    l4BlockedCount: number;
    a2aBlockedCount: number;
    totalAuditLogs: number;
  };
}

export async function fetchSecurityOverviewApi(): Promise<{
  ok: boolean;
  status: number;
  data: SecurityOverviewResponse | null;
}> {
  return fetchJsonWithTimeout<SecurityOverviewResponse>(
    '/device-hub/api/security/overview',
    { method: 'GET', headers: getAuthHeaders() },
    3500,
  );
}

export async function fetchSecurityAuditLogsApi(params: {
  category?: string;
  severity?: string;
  limit?: number;
} = {}): Promise<{
  ok: boolean;
  status: number;
  data: { securityVersion: number; total: number; items: SecurityAuditEntry[] } | null;
}> {
  const qs = new URLSearchParams();
  if (params.category && params.category !== 'all') qs.set('category', params.category);
  if (params.severity && params.severity !== 'all') qs.set('severity', params.severity);
  if (params.limit) qs.set('limit', String(params.limit));
  const suffix = qs.toString() ? `?${qs.toString()}` : '';
  return fetchJsonWithTimeout(
    `/device-hub/api/security/audit-logs${suffix}`,
    { method: 'GET', headers: getAuthHeaders() },
    3500,
  );
}

export async function createHitlApprovalApi(payload: {
  capability: CapabilityId;
  actionType: string;
  action: string;
  payloadSummary?: string;
  rawPayload?: Record<string, unknown>;
}): Promise<{
  ok: boolean;
  status: number;
  data: { approval?: HitlApprovalRecord; securityVersion?: number; error?: string; reason?: string } | null;
}> {
  return fetchJsonWithTimeout(
    '/device-hub/api/security/approvals',
    {
      method: 'POST',
      headers: getAuthHeaders({ 'Content-Type': 'application/json' }),
      body: JSON.stringify(payload),
    },
    3500,
  );
}

export async function decideHitlApprovalApi(
  approvalId: string,
  decision: 'approved' | 'rejected',
): Promise<{
  ok: boolean;
  status: number;
  data: { approval?: HitlApprovalRecord; securityVersion?: number; error?: string; reason?: string } | null;
}> {
  return fetchJsonWithTimeout(
    `/device-hub/api/security/approvals/${encodeURIComponent(approvalId)}/decide`,
    {
      method: 'POST',
      headers: getAuthHeaders({ 'Content-Type': 'application/json' }),
      body: JSON.stringify({ decision }),
    },
    3500,
  );
}

export async function consumeHitlApprovalApi(
  approvalId: string,
  payload: {
    capability: CapabilityId;
    actionType: string;
    action?: string;
    payloadSummary?: string;
    rawPayload?: Record<string, unknown>;
  },
): Promise<{
  ok: boolean;
  status: number;
  data: { approval?: HitlApprovalRecord; securityVersion?: number; error?: string; reason?: string } | null;
}> {
  return fetchJsonWithTimeout(
    `/device-hub/api/security/approvals/${encodeURIComponent(approvalId)}/consume`,
    {
      method: 'POST',
      headers: getAuthHeaders({ 'Content-Type': 'application/json' }),
      body: JSON.stringify(payload),
    },
    3500,
  );
}

export async function updateSecurityPolicyApi(payload: {
  twinActive?: boolean;
  boundaryId?: string;
  enabled?: boolean;
}): Promise<{
  ok: boolean;
  status: number;
  data: { securityVersion?: number; twinActive?: boolean; boundaries?: SecurityBoundary[]; error?: string; reason?: string } | null;
}> {
  return fetchJsonWithTimeout(
    '/device-hub/api/security/policy',
    {
      method: 'PUT',
      headers: getAuthHeaders({ 'Content-Type': 'application/json' }),
      body: JSON.stringify(payload),
    },
    3500,
  );
}

/**
 * 只降不升签发临时 Agent 令牌（仅用于安全中心攻防自检探针）。
 * 严禁调用 setStoredAuthToken，彻底避免污染当前人类管理员的 sessionStorage 令牌。
 */
export async function issueAgentTokenApi(contextId?: string): Promise<{
  ok: boolean;
  status: number;
  token: string | null;
  actorType?: string;
}> {
  const res = await fetchJsonWithTimeout<{ token?: string; actorType?: string }>(
    '/device-hub/auth/agent-token',
    {
      method: 'POST',
      headers: getAuthHeaders({ 'Content-Type': 'application/json' }),
      body: JSON.stringify(contextId ? { contextId } : {}),
    },
    3000,
  );
  return {
    ok: res.ok && Boolean(res.data?.token),
    status: res.status,
    token: res.ok && res.data?.token ? res.data.token : null,
    actorType: res.data?.actorType,
  };
}

/**
 * 使用指定临时内存令牌发送探针请求，绝不读写 memoryToken / sessionStorage / getAuthHeaders。
 */
export async function probeWithEphemeralTokenApi<T = Record<string, unknown>>(
  path: string,
  method: 'GET' | 'POST' | 'PUT',
  ephemeralToken: string,
  body?: Record<string, unknown>,
): Promise<{ ok: boolean; status: number; data: T | null }> {
  const headers: Record<string, string> = {
    Authorization: `Bearer ${ephemeralToken}`,
  };
  if (body !== undefined) {
    headers['Content-Type'] = 'application/json';
  }
  return fetchJsonWithTimeout<T>(
    path,
    {
      method,
      headers,
      body: body !== undefined ? JSON.stringify(body) : undefined,
    },
    3500,
  );
}
