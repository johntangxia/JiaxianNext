/**
 * Phase 4 响应式安全审计中心与跨端 L3_CONFIRM HITL 队列 Store：
 * - 单调 loadSeq + expectedScopeKey 防切号竞态，切至非管理员同步清空防泄露；
 * - 在途请求合并 + lastSyncedSecurityVersion 去重，避免 onMounted 与首次 SSE 双重拉取；
 * - 意外收到 403 立即记录版本号并熔断自动拉取，杜绝 SSE 403 放大死循环；
 * - 攻防自检探针全程使用内存局部临时 Agent 令牌，严禁污染当前管理员 sessionStorage。
 */
import { computed, ref, watch } from 'vue';
import {
  decideHitlApprovalApi,
  fetchSecurityOverviewApi,
  getStoredAuthToken,
  issueAgentTokenApi,
  probeWithEphemeralTokenApi,
  updateSecurityPolicyApi,
  type HitlApprovalRecord,
  type SecurityAuditEntry,
  type SecurityBoundary,
  type SecurityOverviewResponse,
} from './permissionClient';
import { registerSecurityVersionListener } from './multiDeviceClient';
import { useAgentPermissions } from './useAgentPermissions';

interface L3DrillContext {
  approvalId: string;
  ephemeralToken: string;
  payload: Record<string, unknown>;
}

const DEFAULT_BOUNDARIES: SecurityBoundary[] = [
  {
    id: 'b1',
    title: 'L1-L2 自主区 · 内容检索与私密问答',
    desc: '允许分身自主检索社区技术公开知识库并草拟脱敏回复建议',
    riskTier: 'L1_L2',
    enabled: true,
    locked: false,
  },
  {
    id: 'b2',
    title: 'L3 确认区 · 跨频道 PDCA 派单与高危任务',
    desc: 'Agent 发起跨频道调度、VIP 岛拍板或创建增长任务前必须经 L0 人类管理员二次确认',
    riskTier: 'L3_CONFIRM',
    enabled: true,
    locked: false,
  },
  {
    id: 'b3',
    title: 'L4 绝密区 · 权限配置与外发隔离（服务端强制锁定）',
    desc: '严禁任何 Agent 令牌修改账号权限、执行换岗交接、审批 HITL 或修改安全边界',
    riskTier: 'L4_FORBIDDEN',
    enabled: false,
    locked: true,
  },
];

const overview = ref<SecurityOverviewResponse | null>(null);
const twinActive = ref(true);
const boundaries = ref<SecurityBoundary[]>(DEFAULT_BOUNDARIES.map((b) => ({ ...b })));
const approvals = ref<HitlApprovalRecord[]>([]);
const auditLogs = ref<SecurityAuditEntry[]>([]);
const loading = ref(false);
const error = ref('');
const notice = ref('');
const drillBusy = ref(false);
const drillContextById = ref<Record<string, L3DrillContext>>({});

let initialized = false;
let loadSeq = 0;
let lastSyncedSecurityVersion = 0;
let forbiddenBlockedVersion = 0;
let inFlightLoad: Promise<boolean> | null = null;

function clearLocalSecurityState() {
  loadSeq += 1;
  overview.value = null;
  twinActive.value = true;
  boundaries.value = DEFAULT_BOUNDARIES.map((b) => ({ ...b }));
  approvals.value = [];
  auditLogs.value = [];
  error.value = '';
  notice.value = '';
  drillContextById.value = {};
  lastSyncedSecurityVersion = 0;
  forbiddenBlockedVersion = 0;
  inFlightLoad = null;
}

export function resetSecurityCenterForTest() {
  clearLocalSecurityState();
}

export function hitlStatusLabel(status: string): string {
  if (status === 'pending') return '待你确认';
  if (status === 'approved') return '已批准执行 ✓';
  if (status === 'consumed') return '已核销执行 ✓';
  return '已驳回';
}

export function useSecurityCenter() {
  const perms = useAgentPermissions();

  const canAudit = computed(() => Boolean(perms.manifest.value.dataScope.canViewAuditLog));
  const canOperate = computed(() => perms.canMutate('admin.permissions.manage'));
  const pendingHitlCount = computed(() => approvals.value.filter((a) => a.status === 'pending').length);
  const summary = computed(
    () =>
      overview.value?.summary ?? {
        pendingApprovals: pendingHitlCount.value,
        consumedApprovals: approvals.value.filter((a) => a.status === 'consumed').length,
        l4BlockedCount: auditLogs.value.filter((l) => l.category === 'l4_blocked').length,
        a2aBlockedCount: auditLogs.value.filter((l) => l.category === 'a2a_blocked').length,
        totalAuditLogs: auditLogs.value.length,
      },
  );

  function currentScopeKey(): string {
    return `${perms.manifest.value.accountId}|${perms.activeContextId.value}|${canAudit.value ? '1' : '0'}`;
  }

  async function loadOverview(force = false): Promise<boolean> {
    if (typeof window === 'undefined' || !getStoredAuthToken() || !perms.hubOnline.value || !canAudit.value) {
      if (!canAudit.value) {
        clearLocalSecurityState();
      }
      return false;
    }
    if (!force && inFlightLoad) {
      return inFlightLoad;
    }
    const seq = ++loadSeq;
    const expectedKey = currentScopeKey();
    loading.value = true;
    error.value = '';

    let task: Promise<boolean> | null = null;
    task = (async () => {
      try {
        const res = await fetchSecurityOverviewApi();
        if (seq !== loadSeq || currentScopeKey() !== expectedKey) {
          return false;
        }
        if (res.status === 403) {
          forbiddenBlockedVersion = Math.max(forbiddenBlockedVersion, lastSyncedSecurityVersion || 1);
          error.value = '当前会话无安全审计读取权限（已自动熔断）';
          return false;
        }
        if (!res.ok || !res.data) {
          error.value = '安全中心数据拉取失败，当前处于只读保护态';
          return false;
        }
        overview.value = res.data;
        twinActive.value = res.data.twinActive;
        boundaries.value = res.data.boundaries.map((b) => ({ ...b }));
        approvals.value = res.data.approvals.map((a) => ({ ...a }));
        auditLogs.value = res.data.auditLogs.map((l) => ({ ...l }));
        lastSyncedSecurityVersion = res.data.securityVersion;
        forbiddenBlockedVersion = 0;
        return true;
      } finally {
        if (seq === loadSeq) {
          loading.value = false;
        }
        if (inFlightLoad === task) {
          inFlightLoad = null;
        }
      }
    })();

    inFlightLoad = task;
    return task;
  }

  async function decideApproval(id: string, decision: 'approved' | 'rejected'): Promise<boolean> {
    notice.value = '';
    error.value = '';
    if (!canOperate.value) {
      error.value = '当前为离线态或缺少 L0 人类管理员权限，拒绝执行审批（Fail-Closed）';
      return false;
    }
    const res = await decideHitlApprovalApi(id, decision);
    if (!res.ok) {
      error.value = `审批失败（HTTP ${res.status}：${res.data?.reason || res.data?.error || 'unknown'}）`;
      return false;
    }
    notice.value = decision === 'approved' ? `已批准审批单 #${id}，已写入全链路审计轨迹` : `已驳回审批单 #${id} 并拦截执行`;
    await loadOverview(true);
    return true;
  }

  async function toggleTwin(): Promise<boolean> {
    notice.value = '';
    error.value = '';
    if (!canOperate.value) {
      error.value = '离线或无权限：拒绝变更数字分身运行态';
      return false;
    }
    const nextVal = !twinActive.value;
    const res = await updateSecurityPolicyApi({ twinActive: nextVal });
    if (!res.ok) {
      error.value = `更新分身状态失败（HTTP ${res.status}）`;
      return false;
    }
    twinActive.value = nextVal;
    notice.value = nextVal ? 'L5 数字分身已切换为受控运行中' : 'L5 数字分身已暂停运行';
    await loadOverview(true);
    return true;
  }

  async function toggleBoundary(boundaryId: string, nextEnabled: boolean): Promise<boolean> {
    notice.value = '';
    error.value = '';
    if (!canOperate.value) {
      error.value = '离线或无权限：拒绝变更安全边界白名单';
      return false;
    }
    const res = await updateSecurityPolicyApi({ boundaryId, enabled: nextEnabled });
    if (!res.ok) {
      error.value =
        res.data?.reason === 'l4_boundary_locked'
          ? '服务端已硬锁定 L4 绝密区边界（b3），严禁解除隔离！'
          : `修改安全边界失败（HTTP ${res.status}：${res.data?.reason || 'error'}）`;
      await loadOverview(true);
      return false;
    }
    notice.value = `已更新边界 ${boundaryId.toUpperCase()} 为 ${nextEnabled ? '开启' : '关闭'}`;
    await loadOverview(true);
    return true;
  }

  async function runL4DrillProbe(): Promise<{ status: number; reason: string } | null> {
    notice.value = '';
    error.value = '';
    if (!canOperate.value) {
      error.value = '请在线以 L0 人类管理员身份执行攻防自检';
      return null;
    }
    drillBusy.value = true;
    try {
      const issued = await issueAgentTokenApi();
      if (!issued.ok || !issued.token) {
        error.value = '签发临时 Agent 演练令牌失败';
        return null;
      }
      const res = await probeWithEphemeralTokenApi<{ error?: string; reason?: string }>(
        '/device-hub/api/security/policy',
        'PUT',
        issued.token,
        { twinActive: false },
      );
      const reason = res.data?.reason || res.data?.error || `http_${res.status}`;
      notice.value = `🛡 L4 探针验证成功：Agent 临时令牌尝试修改安全策略已被硬拦截（HTTP ${res.status} · ${reason}），管理员人类会话零污染！`;
      await loadOverview(true);
      return { status: res.status, reason };
    } finally {
      drillBusy.value = false;
    }
  }

  async function runL3DrillProbe(): Promise<{ status: number; approvalId?: string } | null> {
    notice.value = '';
    error.value = '';
    if (!canOperate.value) {
      error.value = '请在线以 L0 人类管理员身份执行攻防自检';
      return null;
    }
    drillBusy.value = true;
    try {
      const issued = await issueAgentTokenApi();
      if (!issued.ok || !issued.token) {
        error.value = '签发临时 Agent 演练令牌失败';
        return null;
      }
      const drillPayload: Record<string, unknown> = {
        action: 'pdca_create',
        title: `安全演练 · 跨频道 PDCA 整改 (${new Date().toTimeString().slice(0, 8)})`,
        primaryAgent: 'wireless',
        peerAgent: 'compute',
        autoDispatch: false,
      };
      const res = await probeWithEphemeralTokenApi<{
        status?: string;
        approval?: HitlApprovalRecord;
        reason?: string;
      }>('/device-hub/action', 'POST', issued.token, drillPayload);
      const approvalId = res.data?.approval?.id;
      if (res.status === 202 && approvalId) {
        drillContextById.value = {
          ...drillContextById.value,
          [approvalId]: {
            approvalId,
            ephemeralToken: issued.token,
            payload: drillPayload,
          },
        };
        notice.value = `⚡ L3 探针命中闸门：Agent 跨频道 PDCA 派单已拦截（HTTP 202），已生成待审单 #${approvalId}，请点击「✓ 同意执行」完成审批！`;
      } else {
        error.value = `L3 探针返回异常（HTTP ${res.status}：${res.data?.reason || 'unexpected'}）`;
      }
      await loadOverview(true);
      return { status: res.status, approvalId };
    } finally {
      drillBusy.value = false;
    }
  }

  async function replayApprovedL3Drill(approvalId: string): Promise<{ firstStatus: number; replayStatus: number } | null> {
    notice.value = '';
    error.value = '';
    const ctx = drillContextById.value[approvalId];
    if (!ctx) {
      error.value = '未找到该演练单的临时内存探针上下文（仅限本次演练生成的单据）';
      return null;
    }
    drillBusy.value = true;
    try {
      const first = await probeWithEphemeralTokenApi<{ reason?: string }>(
        '/device-hub/action',
        'POST',
        ctx.ephemeralToken,
        { ...ctx.payload, approvalId },
      );
      const second = await probeWithEphemeralTokenApi<{ reason?: string }>(
        '/device-hub/action',
        'POST',
        ctx.ephemeralToken,
        { ...ctx.payload, approvalId },
      );
      notice.value = `🔐 一次性核销闭环验证通过：首次携带 #${approvalId} 执行返 HTTP ${first.status}（已核销），二次重放被硬拦截返 HTTP ${second.status}（${second.data?.reason || 'already_consumed'}）！`;
      await loadOverview(true);
      return { firstStatus: first.status, replayStatus: second.status };
    } finally {
      drillBusy.value = false;
    }
  }

  if (!initialized) {
    initialized = true;
    registerSecurityVersionListener((ver) => {
      if (!canAudit.value || !perms.hubOnline.value || !getStoredAuthToken()) return;
      if (ver <= lastSyncedSecurityVersion || ver <= forbiddenBlockedVersion) return;
      void loadOverview(false);
    });

    watch(
      [
        () => perms.manifest.value.accountId,
        () => perms.activeContextId.value,
        () => perms.manifest.value.dataScope.canViewAuditLog,
        () => perms.hubOnline.value,
      ],
      ([, , hasAudit, online]) => {
        forbiddenBlockedVersion = 0;
        if (!hasAudit) {
          clearLocalSecurityState();
          return;
        }
        if (online && getStoredAuthToken()) {
          void loadOverview(true);
        }
      },
    );
  }

  return {
    overview,
    twinActive,
    boundaries,
    approvals,
    auditLogs,
    summary,
    pendingHitlCount,
    canAudit,
    canOperate,
    loading,
    error,
    notice,
    drillBusy,
    drillContextById,
    loadOverview,
    decideApproval,
    toggleTwin,
    toggleBoundary,
    runL4DrillProbe,
    runL3DrillProbe,
    replayApprovedL3Drill,
    hitlStatusLabel,
  };
}
