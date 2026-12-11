<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue';
import { useRouter } from 'vue-router';
import { CHANNEL_AGENTS } from '../agents/roster';
import { fetchDemoDirectoryApi, type DemoDirectoryItem, type AccountCounts } from '../agents/permissionClient';
import { useAgentPermissions } from '../agents/useAgentPermissions';

const router = useRouter();
const perms = useAgentPermissions();
const open = ref(false);
const loading = ref(false);
const roleFilter = ref<'all' | 'admin' | 'lead' | 'expert' | 'member'>('all');
const channelFilter = ref('all');
const keyword = ref('');
const page = ref(1);
const featured = ref<DemoDirectoryItem[]>([]);
const items = ref<DemoDirectoryItem[]>([]);
const total = ref(0);
const counts = ref<AccountCounts>({ all: 417, admin: 1, lead: 26, expert: 130, member: 260 });

const activeManifest = perms.manifest;

const tierShortBadge = computed(() => {
  const b = activeManifest.value.roleBucket;
  if (b === 'admin') return '总控 L0';
  if (b === 'lead') return '频道 L1';
  if (b === 'expert') return '专家 L2+';
  return '用户 L2';
});

const tierToneClass = computed(() => `tone-${activeManifest.value.roleBucket}`);

let searchTimer: number | null = null;

async function loadDirectory() {
  loading.value = true;
  try {
    const res = await fetchDemoDirectoryApi({
      role: roleFilter.value,
      channel: channelFilter.value,
      q: keyword.value,
      page: page.value,
      pageSize: 12,
    });
    if (res) {
      featured.value = res.featured;
      items.value = res.items;
      total.value = res.total;
      counts.value = res.counts;
    }
  } finally {
    loading.value = false;
  }
}

function togglePanel() {
  open.value = !open.value;
  if (open.value) {
    void loadDirectory();
  }
}

async function pickAccount(accountId: string) {
  const ok = await perms.switchAccount(accountId, router);
  if (ok) {
    open.value = false;
  }
}

function onRoleChange(next: 'all' | 'admin' | 'lead' | 'expert' | 'member') {
  roleFilter.value = next;
  page.value = 1;
  void loadDirectory();
}

watch([channelFilter], () => {
  page.value = 1;
  if (open.value) void loadDirectory();
});

watch(keyword, () => {
  if (!open.value) return;
  if (searchTimer) window.clearTimeout(searchTimer);
  searchTimer = window.setTimeout(() => {
    page.value = 1;
    void loadDirectory();
  }, 220);
});

function onKeydown(e: KeyboardEvent) {
  if (e.key === 'Escape' && open.value) open.value = false;
}

onMounted(() => {
  void perms.ensureSession();
  window.addEventListener('keydown', onKeydown);
});
onBeforeUnmount(() => {
  window.removeEventListener('keydown', onKeydown);
  if (searchTimer) window.clearTimeout(searchTimer);
});

const totalPages = computed(() => Math.max(1, Math.ceil(total.value / 12)));
</script>

<template>
  <div class="acc-switcher-wrap">
    <button
      type="button"
      class="acc-pill ios-pressable"
      :class="tierToneClass"
      data-testid="account-demo-switcher-btn"
      :title="`当前账号：${activeManifest.displayName}（${activeManifest.roleTierLabel}），点击切换体验 417 个默认社区账号权限`"
      @click="togglePanel"
    >
      <span class="acc-dot" />
      <span class="acc-name">{{ activeManifest.displayName }}</span>
      <span class="acc-badge">{{ tierShortBadge }}</span>
      <span class="acc-caret" aria-hidden="true">▾</span>
    </button>

    <Teleport to="body">
      <div v-if="open" class="acc-backdrop" @click.self="open = false">
        <section class="acc-modal" role="dialog" aria-label="切换账号与 Agent 权限视角" data-testid="account-demo-switcher-dialog">
          <header class="acc-modal-head">
            <div>
              <h3>切换账号与 Agent 权限视角</h3>
              <p>
                当前：<strong>{{ activeManifest.displayName }}</strong>（{{ activeManifest.roleTierLabel }} · {{ activeManifest.uiProfile.agentName }}）
                · 共 <strong>{{ counts.all }}</strong> 个社区账号
              </p>
            </div>
            <button type="button" class="acc-close" aria-label="关闭" @click="open = false">✕</button>
          </header>

          <div class="acc-section">
            <div class="acc-sec-title">精选代表账号（一键体验 4 类层级）</div>
            <div class="acc-featured-grid">
              <button
                v-for="item in featured"
                :key="item.accountId"
                type="button"
                class="acc-chip"
                :class="[`chip-${item.roleBucket}`, { active: item.accountId === activeManifest.accountId }]"
                :data-testid="`demo-switch-${item.accountId}`"
                @click="pickAccount(item.accountId)"
              >
                <span class="chip-top">
                  <strong>{{ item.displayName }}</strong>
                  <em class="chip-tier">{{ item.tierLabel }}</em>
                </span>
                <span class="chip-sub">{{ item.title }}</span>
              </button>
            </div>
          </div>

          <div class="acc-section acc-dir-sec">
            <div class="acc-dir-controls">
              <div class="acc-role-tabs">
                <button type="button" :class="{ active: roleFilter === 'all' }" @click="onRoleChange('all')">全部 {{ counts.all }}</button>
                <button type="button" :class="{ active: roleFilter === 'admin' }" @click="onRoleChange('admin')">管理员 {{ counts.admin }}</button>
                <button type="button" :class="{ active: roleFilter === 'lead' }" @click="onRoleChange('lead')">频道负责人 {{ counts.lead }}</button>
                <button type="button" :class="{ active: roleFilter === 'expert' }" @click="onRoleChange('expert')">认证专家 {{ counts.expert }}</button>
                <button type="button" :class="{ active: roleFilter === 'member' }" @click="onRoleChange('member')">普通用户 {{ counts.member }}</button>
              </div>
              <div class="acc-search-row">
                <input
                  v-model="keyword"
                  type="search"
                  class="acc-input"
                  placeholder="按姓名或账号 ID 搜索 417 人…"
                  data-testid="demo-switcher-search"
                />
                <select v-model="channelFilter" class="acc-select" aria-label="按 26 领域筛选">
                  <option value="all">全部 26 领域</option>
                  <option v-for="ch in CHANNEL_AGENTS" :key="ch.id" :value="ch.id">{{ ch.name }}</option>
                </select>
              </div>
            </div>

            <div v-if="loading" class="acc-empty">正在加载账号目录…</div>
            <div v-else-if="items.length === 0" class="acc-empty">未找到匹配账号</div>
            <div v-else class="acc-list">
              <button
                v-for="row in items"
                :key="row.accountId"
                type="button"
                class="acc-row"
                :class="{ active: row.accountId === activeManifest.accountId }"
                @click="pickAccount(row.accountId)"
              >
                <div class="row-main">
                  <strong>{{ row.displayName }}</strong>
                  <span class="row-id">{{ row.accountId }}</span>
                  <span class="row-title">{{ row.title }}</span>
                </div>
                <span class="row-badge" :class="`badge-${row.roleBucket}`">{{ row.tierLabel }}</span>
              </button>
            </div>

            <footer class="acc-pager">
              <span>第 {{ page }} / {{ totalPages }} 页（匹配 {{ total }} 人）</span>
              <div class="pager-btns">
                <button type="button" :disabled="page <= 1" @click="page--; loadDirectory()">上一页</button>
                <button type="button" :disabled="page >= totalPages" @click="page++; loadDirectory()">下一页</button>
              </div>
            </footer>
          </div>
        </section>
      </div>
    </Teleport>
  </div>
</template>

<style scoped>
.acc-switcher-wrap {
  display: inline-flex;
  align-items: center;
}
.acc-pill {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  height: 34px;
  padding: 0 11px;
  border-radius: 999px;
  border: 1px solid rgba(15, 23, 42, 0.12);
  background: rgba(255, 255, 255, 0.88);
  color: #0f172a;
  font-size: 12.5px;
  font-weight: 600;
  cursor: pointer;
  white-space: nowrap;
  transition: transform 0.15s ease, box-shadow 0.15s ease;
}
.acc-pill:hover {
  box-shadow: 0 4px 12px rgba(15, 23, 42, 0.08);
}
.acc-dot {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: #2563eb;
}
.tone-admin .acc-dot { background: #2563eb; }
.tone-lead .acc-dot { background: #7c3aed; }
.tone-expert .acc-dot { background: #0d9488; }
.tone-member .acc-dot { background: #64748b; }
.acc-badge {
  font-size: 11px;
  padding: 1px 6px;
  border-radius: 999px;
  background: rgba(37, 99, 235, 0.1);
  color: #1d4ed8;
}
.tone-lead .acc-badge { background: rgba(124, 58, 237, 0.12); color: #6d28d9; }
.tone-expert .acc-badge { background: rgba(13, 148, 136, 0.12); color: #0f766e; }
.tone-member .acc-badge { background: rgba(100, 116, 139, 0.12); color: #475569; }
.acc-caret { font-size: 10px; opacity: 0.65; }

.acc-backdrop {
  position: fixed;
  inset: 0;
  z-index: 2600;
  background: rgba(15, 23, 42, 0.36);
  backdrop-filter: blur(8px);
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 20px;
}
.acc-modal {
  width: min(760px, 95vw);
  max-height: 86vh;
  overflow: hidden;
  display: flex;
  flex-direction: column;
  border-radius: 24px;
  background: rgba(255, 255, 255, 0.96);
  border: 1px solid rgba(255, 255, 255, 0.8);
  box-shadow: 0 28px 60px rgba(15, 23, 42, 0.24);
  color: #0f172a;
}
.acc-modal-head {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  padding: 18px 22px 12px;
  border-bottom: 1px solid rgba(15, 23, 42, 0.08);
}
.acc-modal-head h3 { margin: 0; font-size: 16px; font-weight: 700; }
.acc-modal-head p { margin: 4px 0 0; font-size: 12.5px; color: #475569; }
.acc-close {
  border: 0;
  background: rgba(15, 23, 42, 0.06);
  width: 30px;
  height: 30px;
  border-radius: 50%;
  cursor: pointer;
  font-size: 14px;
}
.acc-section { padding: 14px 22px 6px; }
.acc-sec-title { font-size: 12px; font-weight: 600; color: #64748b; margin-bottom: 8px; }
.acc-featured-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 8px;
}
.acc-chip {
  text-align: left;
  padding: 9px 10px;
  border-radius: 14px;
  border: 1px solid rgba(15, 23, 42, 0.1);
  background: #f8fafc;
  cursor: pointer;
  display: flex;
  flex-direction: column;
  gap: 3px;
}
.acc-chip:hover { border-color: #2563eb; background: #eff6ff; }
.acc-chip.active { border-color: #2563eb; background: rgba(37, 99, 235, 0.1); box-shadow: 0 0 0 2px rgba(37, 99, 235, 0.16); }
.chip-top { display: flex; justify-content: space-between; align-items: center; gap: 4px; font-size: 12.5px; }
.chip-tier { font-style: normal; font-size: 10px; color: #475569; }
.chip-sub { font-size: 11px; color: #64748b; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }

.acc-dir-sec {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
  padding-bottom: 14px;
}
.acc-role-tabs { display: flex; flex-wrap: wrap; gap: 6px; margin-bottom: 8px; }
.acc-role-tabs button {
  border: 1px solid rgba(15, 23, 42, 0.1);
  background: #fff;
  padding: 4px 10px;
  border-radius: 999px;
  font-size: 12px;
  cursor: pointer;
}
.acc-role-tabs button.active { background: #0f172a; color: #fff; border-color: #0f172a; }
.acc-search-row { display: flex; gap: 8px; margin-bottom: 10px; }
.acc-input, .acc-select {
  height: 34px;
  border-radius: 10px;
  border: 1px solid rgba(15, 23, 42, 0.14);
  padding: 0 10px;
  font-size: 12.5px;
  background: #fff;
}
.acc-input { flex: 1; }
.acc-list {
  flex: 1;
  overflow-y: auto;
  display: flex;
  flex-direction: column;
  gap: 6px;
  max-height: 250px;
}
.acc-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 8px 12px;
  border-radius: 12px;
  border: 1px solid rgba(15, 23, 42, 0.08);
  background: #fff;
  cursor: pointer;
  text-align: left;
}
.acc-row:hover { border-color: #2563eb; background: #f8fbff; }
.acc-row.active { border-color: #2563eb; background: rgba(37, 99, 235, 0.08); }
.row-main { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; font-size: 13px; }
.row-id { font-family: ui-monospace, monospace; font-size: 11px; color: #64748b; }
.row-title { font-size: 12px; color: #475569; }
.row-badge { font-size: 11px; padding: 2px 8px; border-radius: 999px; font-weight: 600; white-space: nowrap; }
.badge-admin { background: rgba(37, 99, 235, 0.12); color: #1d4ed8; }
.badge-lead { background: rgba(124, 58, 237, 0.12); color: #6d28d9; }
.badge-expert { background: rgba(13, 148, 136, 0.12); color: #0f766e; }
.badge-member { background: rgba(100, 116, 139, 0.12); color: #475569; }
.acc-empty { padding: 24px; text-align: center; color: #64748b; font-size: 13px; }
.acc-pager {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-top: 10px;
  font-size: 12px;
  color: #64748b;
}
.pager-btns { display: flex; gap: 6px; }
.pager-btns button {
  padding: 4px 10px;
  border-radius: 8px;
  border: 1px solid rgba(15, 23, 42, 0.14);
  background: #fff;
  cursor: pointer;
}
.pager-btns button:disabled { opacity: 0.4; cursor: not-allowed; }
@media (max-width: 680px) {
  .acc-featured-grid { grid-template-columns: repeat(2, minmax(0, 1fr)); }
}
</style>
