<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue';
import {
  fetchAllAccountsApi,
  fetchPermissionCatalogApi,
  updateAccountPermissionsApi,
  type AccountCounts,
  type AccountRecord,
  type AutonomyLevel,
  type CapabilityId,
  type PermissionManifest,
  type PermissionsCatalog,
} from '../../agents/permissionClient';
import { useAgentPermissions } from '../../agents/useAgentPermissions';

const perms = useAgentPermissions();
const catalog = ref<PermissionsCatalog | null>(null);
const accounts = ref<AccountRecord[]>([]);
const manifests = ref<Record<string, PermissionManifest>>({});
const counts = ref<AccountCounts>({ all: 0, admin: 0, lead: 0, expert: 0, member: 0 });
const total = ref(0);
const page = ref(1);
const pageSize = 25;

const roleFilter = ref<'all' | 'admin' | 'lead' | 'expert' | 'member'>('all');
const channelFilter = ref('all');
const keyword = ref('');
const loadingList = ref(false);
const saving = ref(false);
const statusMsg = ref('');
const errorMsg = ref('');
const showJson = ref(false);

const selectedId = ref<string>('');
const draftRoles = ref<string[]>([]);
const draftGrant = ref<CapabilityId[]>([]);
const draftRevoke = ref<CapabilityId[]>([]);
const draftAutonomy = ref<Partial<Record<CapabilityId, AutonomyLevel>>>({});
const newLeadChannel = ref('semiconductor');
const newExpertChannel = ref('ai-rd');

const selectedAccount = computed(() => accounts.value.find(a => a.accountId === selectedId.value) ?? null);
const selectedManifest = computed(() => (selectedId.value ? manifests.value[selectedId.value] ?? null : null));
const totalPages = computed(() => Math.max(1, Math.ceil(total.value / pageSize)));

function selectAccount(acc: AccountRecord) {
  selectedId.value = acc.accountId;
  draftRoles.value = [...acc.roles];
  draftGrant.value = [...(acc.capabilityOverrides?.grant ?? [])];
  draftRevoke.value = [...(acc.capabilityOverrides?.revoke ?? [])];
  draftAutonomy.value = { ...(acc.autonomyOverrides ?? {}) };
  statusMsg.value = '';
  errorMsg.value = '';
}

async function loadList(keepSelection = true) {
  loadingList.value = true;
  errorMsg.value = '';
  try {
    await perms.ensureSession();
    const res = await fetchAllAccountsApi({
      role: roleFilter.value,
      channel: channelFilter.value,
      q: keyword.value,
      page: page.value,
      pageSize,
    });
    if (!res.ok || !res.data) {
      errorMsg.value = res.status === 403 ? '当前账号无权查看权限管理台（需要人类管理员权限）。' : '无法连接策略中枢（:5192）。';
      return;
    }
    accounts.value = res.data.accounts;
    manifests.value = res.data.manifestsByAccount;
    counts.value = res.data.counts;
    total.value = res.data.total;
    if (keepSelection && selectedId.value) {
      const still = accounts.value.find(a => a.accountId === selectedId.value);
      if (still) {
        selectAccount(still);
        return;
      }
    }
    if (accounts.value.length > 0) {
      selectAccount(accounts.value[0]);
    } else {
      selectedId.value = '';
    }
  } finally {
    loadingList.value = false;
  }
}

let searchTimer: number | null = null;
watch(keyword, () => {
  if (searchTimer) window.clearTimeout(searchTimer);
  searchTimer = window.setTimeout(() => {
    page.value = 1;
    void loadList(false);
  }, 240);
});
watch([roleFilter, channelFilter], () => {
  page.value = 1;
  void loadList(false);
});

function hasRole(r: string) {
  return draftRoles.value.includes(r);
}
function toggleAdminRole() {
  if (hasRole('community_admin')) {
    draftRoles.value = draftRoles.value.filter(r => r !== 'community_admin');
  } else {
    draftRoles.value = ['community_admin', ...draftRoles.value];
  }
}
function addChannelRole(prefix: 'channel_lead' | 'expert', cid: string) {
  const role = `${prefix}:${cid}`;
  if (!draftRoles.value.includes(role)) {
    draftRoles.value = [...draftRoles.value, role];
  }
}
function removeRole(r: string) {
  if (r === 'member') return;
  draftRoles.value = draftRoles.value.filter(x => x !== r);
}

function isEffectiveCapability(capId: CapabilityId): boolean {
  if (draftRevoke.value.includes(capId)) return false;
  if (draftGrant.value.includes(capId)) return true;
  return selectedManifest.value?.capabilities.includes(capId) ?? false;
}

function toggleCapability(capId: CapabilityId) {
  const currentlyOn = isEffectiveCapability(capId);
  if (currentlyOn) {
    draftGrant.value = draftGrant.value.filter(c => c !== capId);
    if (!draftRevoke.value.includes(capId)) draftRevoke.value = [...draftRevoke.value, capId];
  } else {
    draftRevoke.value = draftRevoke.value.filter(c => c !== capId);
    if (!draftGrant.value.includes(capId)) draftGrant.value = [...draftGrant.value, capId];
  }
}

function currentAutonomy(capId: CapabilityId, fallback: AutonomyLevel): AutonomyLevel {
  if (capId === 'admin.permissions.manage') return 'L4_FORBIDDEN';
  return draftAutonomy.value[capId] ?? selectedManifest.value?.actionPolicy[capId] ?? fallback;
}

function setAutonomy(capId: CapabilityId, val: string) {
  if (capId === 'admin.permissions.manage') return;
  draftAutonomy.value = { ...draftAutonomy.value, [capId]: val as AutonomyLevel };
}

async function saveChanges() {
  if (!selectedAccount.value) return;
  saving.value = true;
  statusMsg.value = '';
  errorMsg.value = '';
  try {
    const res = await updateAccountPermissionsApi(selectedAccount.value.accountId, {
      roles: draftRoles.value,
      capabilityOverrides: { grant: draftGrant.value, revoke: draftRevoke.value },
      autonomyOverrides: draftAutonomy.value,
    });
    if (!res.ok || !res.data) {
      errorMsg.value = res.status === 403 ? '权限不足或当前为 Agent 代理令牌（L4 禁止代操）。' : '保存失败，请检查策略中枢连接。';
      return;
    }
    manifests.value = { ...manifests.value, [res.data.account.accountId]: res.data.manifest };
    const idx = accounts.value.findIndex(a => a.accountId === res.data!.account.accountId);
    if (idx >= 0) accounts.value[idx] = res.data.account;
    selectAccount(res.data.account);
    statusMsg.value = `已原子落盘（v${res.data.permissionsVersion}）并热推送至在线 Web 与双真机。`;
    await perms.refreshMyPermissions();
  } finally {
    saving.value = false;
  }
}

onMounted(async () => {
  await perms.ensureSession();
  catalog.value = await fetchPermissionCatalogApi();
  await loadList(false);
});
</script>

<template>
  <section class="perm-page" data-testid="agent-permissions-page">
    <header class="perm-hero panel">
      <div>
        <span class="eyebrow">UNIFIED MULTI-AGENT GOVERNANCE · OBO L1–L4</span>
        <h1>账号与 Agent 权限管理台</h1>
        <p class="muted">
          社区管理员配置账号角色、能力覆写与 L1–L4 风险闸门；保存后通过策略中枢（:5192）毫秒级热推送至 Web 端及 iPhone / 华为真机。
        </p>
      </div>
      <div class="stat-pills" data-testid="perm-counts">
        <div class="stat-pill"><span>全部账号</span><strong>{{ counts.all }}</strong></div>
        <div class="stat-pill tone-admin"><span>管理员 L0</span><strong>{{ counts.admin }}</strong></div>
        <div class="stat-pill tone-lead"><span>频道负责人 L1</span><strong>{{ counts.lead }}</strong></div>
        <div class="stat-pill tone-expert"><span>认证专家 L2+</span><strong>{{ counts.expert }}</strong></div>
        <div class="stat-pill tone-member"><span>普通用户 L2</span><strong>{{ counts.member }}</strong></div>
      </div>
    </header>

    <div v-if="errorMsg" class="perm-banner err">{{ errorMsg }}</div>
    <div v-if="statusMsg" class="perm-banner ok" data-testid="perm-save-status">{{ statusMsg }}</div>

    <div class="perm-grid">
      <!-- Left: Filterable 417-account list -->
      <aside class="panel perm-list-card">
        <div class="filter-bar">
          <div class="role-tabs">
            <button type="button" :class="{ active: roleFilter === 'all' }" @click="roleFilter = 'all'">全部 ({{ counts.all }})</button>
            <button type="button" :class="{ active: roleFilter === 'admin' }" @click="roleFilter = 'admin'">管理员 ({{ counts.admin }})</button>
            <button type="button" :class="{ active: roleFilter === 'lead' }" @click="roleFilter = 'lead'">负责人 ({{ counts.lead }})</button>
            <button type="button" :class="{ active: roleFilter === 'expert' }" @click="roleFilter = 'expert'">专家 ({{ counts.expert }})</button>
            <button type="button" :class="{ active: roleFilter === 'member' }" @click="roleFilter = 'member'">普通 ({{ counts.member }})</button>
          </div>
          <div class="search-controls">
            <input v-model="keyword" type="search" class="ctrl-input" placeholder="搜索姓名 / 账号 ID…" data-testid="perm-search-input" />
            <select v-model="channelFilter" class="ctrl-select" aria-label="按领域筛选">
              <option value="all">全部 26 领域</option>
              <option v-for="ch in catalog?.channels ?? []" :key="ch.id" :value="ch.id">{{ ch.name }}</option>
            </select>
          </div>
        </div>

        <div v-if="loadingList" class="empty-tip">正在加载账号列表…</div>
        <div v-else-if="accounts.length === 0" class="empty-tip">无匹配账号</div>
        <ul v-else class="acc-ul">
          <li v-for="acc in accounts" :key="acc.accountId">
            <button
              type="button"
              class="acc-item"
              :class="{ selected: acc.accountId === selectedId }"
              :data-testid="`perm-acc-${acc.accountId}`"
              @click="selectAccount(acc)"
            >
              <div class="acc-item-top">
                <strong>{{ acc.displayName }}</strong>
                <span class="tier-tag" :class="`t-${manifests[acc.accountId]?.roleBucket ?? 'member'}`">
                  {{ manifests[acc.accountId]?.roleTierLabel ?? '普通用户' }}
                </span>
              </div>
              <div class="acc-item-meta">
                <span>{{ acc.title }}</span>
                <span>{{ manifests[acc.accountId]?.capabilities.length ?? 0 }} 项能力</span>
              </div>
            </button>
          </li>
        </ul>

        <footer class="list-pager">
          <span>第 {{ page }} / {{ totalPages }} 页 · 共 {{ total }} 人</span>
          <div class="pager-actions">
            <button type="button" :disabled="page <= 1" @click="page--; loadList(false)">上一页</button>
            <button type="button" :disabled="page >= totalPages" @click="page++; loadList(false)">下一页</button>
          </div>
        </footer>
      </aside>

      <!-- Right: Role & Capability Matrix Editor -->
      <section v-if="selectedAccount && selectedManifest" class="panel perm-editor-card">
        <div class="editor-head">
          <div>
            <h2>
              {{ selectedAccount.displayName }}
              <span class="acc-code">{{ selectedAccount.accountId }}</span>
            </h2>
            <p class="muted">
              {{ selectedAccount.title }} · 当前激活 Agent：<strong>{{ selectedManifest.uiProfile.agentName }}</strong>
              （<code>{{ selectedManifest.contextId }}</code> · 记忆空间 <code>{{ selectedManifest.memoryNamespace }}</code>）
            </p>
          </div>
          <div class="editor-actions">
            <button type="button" class="btn-ghost" @click="showJson = !showJson">
              {{ showJson ? '隐藏 Manifest JSON' : '预览 Manifest JSON' }}
            </button>
            <button type="button" class="btn-primary" :disabled="saving" data-testid="perm-save-btn" @click="saveChanges">
              {{ saving ? '保存中…' : '保存并热推送' }}
            </button>
          </div>
        </div>

        <pre v-if="showJson" class="manifest-json" data-testid="perm-manifest-json">{{ JSON.stringify(selectedManifest, null, 2) }}</pre>

        <div class="editor-block">
          <h3>1. 账号角色授予（支持一人多岗）</h3>
          <div class="role-pills">
            <span v-for="r in draftRoles" :key="r" class="role-pill">
              {{ r }}
              <button v-if="r !== 'member'" type="button" aria-label="移除角色" @click="removeRole(r)">×</button>
            </span>
          </div>
          <div class="role-adders">
            <label class="admin-check">
              <input type="checkbox" :checked="hasRole('community_admin')" @change="toggleAdminRole" />
              <span>授予社区管理员（L0 总控小稼）</span>
            </label>
            <div class="adder-group">
              <select v-model="newLeadChannel" class="ctrl-select">
                <option v-for="ch in catalog?.channels ?? []" :key="ch.id" :value="ch.id">{{ ch.name }} ({{ ch.mascotTitle }})</option>
              </select>
              <button type="button" class="btn-ghost" @click="addChannelRole('channel_lead', newLeadChannel)">+ 频道负责人</button>
            </div>
            <div class="adder-group">
              <select v-model="newExpertChannel" class="ctrl-select">
                <option v-for="ch in catalog?.channels ?? []" :key="ch.id" :value="ch.id">{{ ch.name }}</option>
              </select>
              <button type="button" class="btn-ghost" @click="addChannelRole('expert', newExpertChannel)">+ 认证专家</button>
            </div>
          </div>
        </div>

        <div class="editor-block">
          <h3>2. 11 项能力位与 L1–L4 风险闸门</h3>
          <table class="cap-table">
            <thead>
              <tr>
                <th>启用</th>
                <th>能力位</th>
                <th>职责说明</th>
                <th>风险闸门（OBO）</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="cap in catalog?.capabilities ?? []" :key="cap.id">
                <td>
                  <input
                    type="checkbox"
                    :checked="isEffectiveCapability(cap.id)"
                    :data-testid="`cap-toggle-${cap.id}`"
                    @change="toggleCapability(cap.id)"
                  />
                </td>
                <td>
                  <strong>{{ cap.label }}</strong>
                  <div class="cap-id">{{ cap.id }}</div>
                </td>
                <td class="cap-desc">{{ cap.desc }}</td>
                <td>
                  <select
                    class="ctrl-select risk-select"
                    :disabled="cap.id === 'admin.permissions.manage'"
                    :value="currentAutonomy(cap.id, cap.defaultAutonomy)"
                    @change="setAutonomy(cap.id, ($event.target as HTMLSelectElement).value)"
                  >
                    <option value="L1_AUTO">L1 自动只读</option>
                    <option value="L2_DRAFT">L2 生成草稿</option>
                    <option value="L3_CONFIRM">L3 需人确认</option>
                    <option value="L4_FORBIDDEN">L4 禁止 Agent 代操</option>
                  </select>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>
    </div>
  </section>
</template>

<style scoped>
.perm-page { display: flex; flex-direction: column; gap: 16px; }
.perm-hero { display: flex; justify-content: space-between; align-items: center; gap: 16px; flex-wrap: wrap; padding: 20px 24px; }
.eyebrow { font-size: 11px; font-weight: 700; letter-spacing: 0.08em; color: #2563eb; }
.perm-hero h1 { margin: 4px 0 6px; font-size: 22px; }
.stat-pills { display: flex; gap: 10px; flex-wrap: wrap; }
.stat-pill {
  padding: 10px 14px;
  border-radius: 14px;
  background: rgba(15, 23, 42, 0.04);
  display: flex;
  flex-direction: column;
  min-width: 92px;
}
.stat-pill span { font-size: 11px; color: #64748b; }
.stat-pill strong { font-size: 20px; color: #0f172a; }
.stat-pill.tone-admin strong { color: #2563eb; }
.stat-pill.tone-lead strong { color: #7c3aed; }
.stat-pill.tone-expert strong { color: #0d9488; }

.perm-banner { padding: 10px 16px; border-radius: 12px; font-size: 13px; font-weight: 500; }
.perm-banner.ok { background: rgba(22, 163, 74, 0.12); color: #15803d; }
.perm-banner.err { background: rgba(220, 38, 38, 0.12); color: #b91c1c; }

.perm-grid { display: grid; grid-template-columns: 360px minmax(0, 1fr); gap: 16px; align-items: start; }
.perm-list-card { padding: 14px; display: flex; flex-direction: column; gap: 10px; }
.role-tabs { display: flex; flex-wrap: wrap; gap: 5px; margin-bottom: 8px; }
.role-tabs button {
  padding: 4px 9px;
  border-radius: 999px;
  border: 1px solid rgba(15, 23, 42, 0.12);
  background: #fff;
  font-size: 11.5px;
  cursor: pointer;
}
.role-tabs button.active { background: #0f172a; color: #fff; border-color: #0f172a; }
.search-controls { display: flex; gap: 6px; }
.ctrl-input, .ctrl-select {
  height: 34px;
  border-radius: 10px;
  border: 1px solid rgba(15, 23, 42, 0.14);
  padding: 0 10px;
  font-size: 12.5px;
  background: #fff;
}
.ctrl-input { flex: 1; min-width: 0; }
.acc-ul { list-style: none; margin: 0; padding: 0; display: flex; flex-direction: column; gap: 6px; max-height: 540px; overflow-y: auto; }
.acc-item {
  width: 100%;
  text-align: left;
  padding: 10px 12px;
  border-radius: 12px;
  border: 1px solid rgba(15, 23, 42, 0.08);
  background: #fff;
  cursor: pointer;
}
.acc-item:hover { border-color: #2563eb; }
.acc-item.selected { border-color: #2563eb; background: rgba(37, 99, 235, 0.07); }
.acc-item-top { display: flex; justify-content: space-between; align-items: center; font-size: 13.5px; }
.acc-item-meta { display: flex; justify-content: space-between; font-size: 11.5px; color: #64748b; margin-top: 4px; }
.tier-tag { font-size: 10.5px; padding: 2px 7px; border-radius: 999px; font-weight: 600; }
.t-admin { background: rgba(37, 99, 235, 0.12); color: #1d4ed8; }
.t-lead { background: rgba(124, 58, 237, 0.12); color: #6d28d9; }
.t-expert { background: rgba(13, 148, 136, 0.12); color: #0f766e; }
.t-member { background: rgba(100, 116, 139, 0.12); color: #475569; }
.list-pager { display: flex; justify-content: space-between; align-items: center; font-size: 12px; color: #64748b; padding-top: 6px; border-top: 1px solid rgba(15, 23, 42, 0.08); }
.pager-actions { display: flex; gap: 6px; }
.pager-actions button { padding: 4px 10px; border-radius: 8px; border: 1px solid rgba(15, 23, 42, 0.14); background: #fff; cursor: pointer; }
.pager-actions button:disabled { opacity: 0.4; cursor: not-allowed; }
.empty-tip { padding: 28px 0; text-align: center; color: #64748b; font-size: 13px; }

.perm-editor-card { padding: 20px 22px; display: flex; flex-direction: column; gap: 18px; }
.editor-head { display: flex; justify-content: space-between; align-items: flex-start; gap: 12px; flex-wrap: wrap; }
.editor-head h2 { margin: 0; font-size: 18px; display: flex; align-items: center; gap: 8px; }
.acc-code { font-family: ui-monospace, monospace; font-size: 12px; padding: 2px 8px; border-radius: 8px; background: rgba(15, 23, 42, 0.06); color: #475569; font-weight: 500; }
.editor-actions { display: flex; gap: 8px; }
.btn-primary, .btn-ghost {
  height: 36px;
  padding: 0 14px;
  border-radius: 10px;
  font-size: 13px;
  font-weight: 600;
  cursor: pointer;
}
.btn-primary { border: 0; background: #2563eb; color: #fff; }
.btn-primary:disabled { opacity: 0.6; }
.btn-ghost { border: 1px solid rgba(15, 23, 42, 0.14); background: #fff; color: #0f172a; }
.manifest-json {
  margin: 0;
  padding: 12px;
  border-radius: 12px;
  background: #0f172a;
  color: #e2e8f0;
  font-size: 11.5px;
  max-height: 260px;
  overflow: auto;
}
.editor-block h3 { margin: 0 0 10px; font-size: 14px; }
.role-pills { display: flex; flex-wrap: wrap; gap: 6px; margin-bottom: 10px; }
.role-pill {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  padding: 4px 10px;
  border-radius: 999px;
  background: rgba(37, 99, 235, 0.1);
  color: #1d4ed8;
  font-size: 12px;
  font-weight: 600;
}
.role-pill button { border: 0; background: transparent; cursor: pointer; font-weight: 700; color: inherit; }
.role-adders { display: flex; flex-wrap: wrap; gap: 12px; align-items: center; }
.admin-check { display: inline-flex; align-items: center; gap: 6px; font-size: 12.5px; font-weight: 600; }
.adder-group { display: inline-flex; gap: 6px; align-items: center; }

.cap-table { width: 100%; border-collapse: collapse; font-size: 12.5px; }
.cap-table th, .cap-table td { padding: 10px 8px; border-bottom: 1px solid rgba(15, 23, 42, 0.08); text-align: left; }
.cap-table th { font-size: 11.5px; color: #64748b; }
.cap-id { font-family: ui-monospace, monospace; font-size: 11px; color: #64748b; }
.cap-desc { color: #475569; }
.risk-select { height: 30px; font-size: 12px; }
@media (max-width: 1024px) {
  .perm-grid { grid-template-columns: 1fr; }
}
</style>
