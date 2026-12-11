/**
 * 稼先社区 Phase 3 分层 A2A 课题研讨闭环响应式 Store（L1 邀约 → L2+ 预研 → 人类确认回传 → L1 采纳）。
 *
 * 严格遵循：
 * - 单调 loadSeq + expectedScopeKey 防快速切号竞态串台；
 * - 切号/切上下文时同步清空旧列表；
 * - 网络请求严格门控在 `typeof window !== 'undefined' && Boolean(getStoredAuthToken()) && perms.hubOnline.value`；
 * - 仅在持有效 Token 时推进 lastA2AVersion，避免 /community 首次 SSE 早于 ensureSession 丢失初始邀请。
 */
import { computed, reactive } from 'vue';
import {
  adoptSeminarResponseApi,
  createSeminarInvitationApi,
  fetchChannelExpertsApi,
  fetchSeminarInvitationsApi,
  getStoredAuthToken,
  preResearchInvitationApi,
  submitSeminarResponseApi,
  type CertifiedExpertItem,
  type SeminarInvitation,
} from './permissionClient';
import { registerA2AVersionListener } from './multiDeviceClient';
import { onManifestChange, refreshMyPermissions, useAgentPermissions } from './useAgentPermissions';

interface SeminarA2AState {
  invitations: SeminarInvitation[];
  experts: CertifiedExpertItem[];
  a2aVersion: number;
  loading: boolean;
  busyId: string | null;
  lastError: string;
  lastNotice: string;
}

const state = reactive<SeminarA2AState>({
  invitations: [],
  experts: [],
  a2aVersion: 0,
  loading: false,
  busyId: null,
  lastError: '',
  lastNotice: '',
});

const perms = useAgentPermissions();
let loadSeq = 0;
let listenersBound = false;

function currentScopeKey(): string {
  const m = perms.manifest.value;
  return `${m.accountId}::${m.contextId}`;
}

function canCallHub(): boolean {
  return typeof window !== 'undefined' && Boolean(getStoredAuthToken()) && perms.hubOnline.value;
}

function clearScopedLists(): void {
  loadSeq += 1;
  state.invitations = [];
  state.experts = [];
  state.a2aVersion = 0;
  state.lastError = '';
  state.lastNotice = '';
}

export async function refreshSeminarInvitations(): Promise<void> {
  if (!canCallHub()) return;
  const seq = ++loadSeq;
  const expectedScope = currentScopeKey();
  state.loading = true;
  try {
    const res = await fetchSeminarInvitationsApi();
    if (seq !== loadSeq || currentScopeKey() !== expectedScope) return;
    if (res.ok && res.data) {
      state.invitations = res.data.invitations;
      state.a2aVersion = res.data.a2aVersion;
      state.lastError = '';
    } else if (res.status === 403) {
      void refreshMyPermissions();
    }
  } finally {
    if (seq === loadSeq) {
      state.loading = false;
    }
  }
}

export async function loadChannelExperts(channelId: string, q = ''): Promise<void> {
  if (!canCallHub()) return;
  if (!perms.hasCapability('seminar.invite_expert')) {
    state.experts = [];
    return;
  }
  const expectedScope = currentScopeKey();
  const res = await fetchChannelExpertsApi(channelId, q);
  if (currentScopeKey() !== expectedScope) return;
  if (res.ok && res.data) {
    state.experts = res.data.experts;
  }
}

export async function inviteExpertToSeminar(payload: {
  channelId: string;
  expertAccountId: string;
  topic: string;
  question?: string;
}): Promise<boolean> {
  state.lastError = '';
  state.lastNotice = '';
  if (!canCallHub()) {
    state.lastError = '策略中枢未连接，无法发起课题研讨邀请。';
    return false;
  }
  state.busyId = 'create';
  try {
    const res = await createSeminarInvitationApi(payload);
    if (!res.ok || !res.data?.invitation) {
      if (res.status === 429) {
        state.lastError = `请求过于频繁，请 ${res.data?.retryAfterSeconds ?? 5} 秒后再试。`;
      } else if (res.status === 403) {
        state.lastError = '权限不足或跨频道越权，仅本频道负责人/管理员人类会话可发起邀请。';
      } else {
        state.lastError = '发起课题研讨邀请失败，请检查输入参数。';
      }
      return false;
    }
    state.lastNotice = `已向认证专家「${res.data.invitation.expertName}」发出 1+1 预研邀请`;
    await refreshSeminarInvitations();
    return true;
  } finally {
    state.busyId = null;
  }
}

export async function runExpertPreResearch(invitationId: string): Promise<SeminarInvitation | null> {
  state.lastError = '';
  state.lastNotice = '';
  if (!canCallHub()) return null;
  state.busyId = invitationId;
  try {
    const res = await preResearchInvitationApi(invitationId);
    if (!res.ok || !res.data?.invitation) {
      if (res.data?.error === 'personal_context_required') {
        state.lastError = '当前为岗位视角，请先一键切换至「个人分身」再基于私有记忆预研。';
      } else {
        state.lastError = '个人分身预研失败，请确认邀请状态。';
      }
      return null;
    }
    state.lastNotice = `个人分身已基于 ${res.data.invitation.referencedMemoryCount} 条私有记忆生成预研草稿（仅你本人可见，确认前绝不外发）`;
    await refreshSeminarInvitations();
    return res.data.invitation;
  } finally {
    state.busyId = null;
  }
}

export async function submitExpertSeminarResponse(
  invitationId: string,
  finalText: string,
  saveToPersonalMemory = true,
): Promise<boolean> {
  state.lastError = '';
  state.lastNotice = '';
  if (!canCallHub()) return false;
  state.busyId = invitationId;
  try {
    const res = await submitSeminarResponseApi(invitationId, { finalText, saveToPersonalMemory });
    if (!res.ok || !res.data?.invitation) {
      state.lastError = res.status === 429 ? '提交频率超限，请稍后再试。' : '回传研讨室失败，请确认内容非空且使用人类会话。';
      return false;
    }
    state.lastNotice = `已由你本人确认并通过 L2→L1 合法通道回传至「${res.data.invitation.channelName}」研讨室！`;
    await refreshSeminarInvitations();
    return true;
  } finally {
    state.busyId = null;
  }
}

export async function adoptExpertSeminarResponse(invitationId: string): Promise<boolean> {
  state.lastError = '';
  state.lastNotice = '';
  if (!canCallHub()) return false;
  state.busyId = invitationId;
  try {
    const res = await adoptSeminarResponseApi(invitationId);
    if (!res.ok || !res.data?.invitation) {
      state.lastError =
        res.status === 409 ? '该专家观点已采纳或尚未回传，无需重复操作。' : '采纳失败，仅发起频道负责人或管理员人类会话可采纳。';
      return false;
    }
    state.lastNotice = `已采纳「${res.data.invitation.expertName}」的观点并沉淀至「${res.data.invitation.channelName}频道组织资产」记忆！`;
    await refreshSeminarInvitations();
    return true;
  } finally {
    state.busyId = null;
  }
}

function ensureListeners(): void {
  if (listenersBound) return;
  listenersBound = true;
  onManifestChange(() => {
    clearScopedLists();
    void refreshSeminarInvitations();
  });
  registerA2AVersionListener((ver) => {
    if (!canCallHub()) return;
    if (ver > state.a2aVersion) {
      void refreshSeminarInvitations();
    }
  });
}

export function resetSeminarA2AForTest(): void {
  clearScopedLists();
}

export function setSeminarInvitationsForTest(list: SeminarInvitation[]): void {
  state.invitations = [...list];
}

export function useSeminarA2A() {
  ensureListeners();
  const canInviteExpert = computed(() => perms.hasCapability('seminar.invite_expert'));
  const canParticipateSeminar = computed(() => perms.hasCapability('seminar.participate'));
  const showSeminarPanel = computed(() => canInviteExpert.value || canParticipateSeminar.value);
  const myPendingInvitations = computed(() =>
    state.invitations.filter(
      (i) =>
        i.expertAccountId === perms.manifest.value.accountId &&
        (i.status === 'invited' || i.status === 'draft_ready'),
    ),
  );
  const pendingInviteCount = computed(() => myPendingInvitations.value.length);
  const submittedOrAdopted = computed(() =>
    state.invitations.filter((i) => i.status === 'submitted' || i.status === 'adopted'),
  );

  return {
    state,
    canInviteExpert,
    canParticipateSeminar,
    showSeminarPanel,
    myPendingInvitations,
    pendingInviteCount,
    submittedOrAdopted,
    refreshSeminarInvitations,
    loadChannelExperts,
    inviteExpertToSeminar,
    runExpertPreResearch,
    submitExpertSeminarResponse,
    adoptExpertSeminarResponse,
    resetSeminarA2AForTest,
  };
}
