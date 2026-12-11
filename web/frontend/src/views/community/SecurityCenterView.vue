<script setup lang="ts">
import { computed, onMounted, ref } from 'vue';
import { useAgentPermissions } from '../../agents/useAgentPermissions';
import { hitlStatusLabel, useSecurityCenter } from '../../agents/useSecurityCenter';

const perms = useAgentPermissions();
const sec = useSecurityCenter();

const selectedCategory = ref('all');

const categoryTabs = [
  { id: 'all', label: '全部轨迹' },
  { id: 'l4_blocked', label: 'L4 越权拦截' },
  { id: 'hitl_request', label: 'L3 审批入队' },
  { id: 'hitl_decision', label: '人工审批' },
  { id: 'gateway_exec', label: '核销执行' },
  { id: 'policy_change', label: '权限/策略变更' },
  { id: 'a2a_blocked', label: 'A2A 防火墙' },
];

const filteredAuditLogs = computed(() => {
  if (selectedCategory.value === 'all') return sec.auditLogs.value;
  return sec.auditLogs.value.filter((lg) => lg.category === selectedCategory.value);
});

const isOffline = computed(() => !perms.hubOnline.value);
const canWrite = computed(() => sec.canOperate.value && !sec.drillBusy.value);

onMounted(() => {
  void sec.loadOverview(false);
});

async function onToggleTwin() {
  if (!canWrite.value) return;
  await sec.toggleTwin();
}

async function onToggleBoundary(boundaryId: string, ev: Event) {
  const input = ev.target as HTMLInputElement;
  const targetChecked = input.checked;
  if (!canWrite.value || boundaryId === 'b3') {
    input.checked = boundaryId === 'b3' ? false : !targetChecked;
    return;
  }
  const ok = await sec.toggleBoundary(boundaryId, targetChecked);
  if (!ok) {
    const current = sec.boundaries.value.find((b) => b.id === boundaryId);
    input.checked = Boolean(current?.enabled);
  }
}

async function onDecide(id: string, decision: 'approved' | 'rejected') {
  if (!canWrite.value) return;
  await sec.decideApproval(id, decision);
}

function categoryBadge(cat: string): string {
  const map: Record<string, string> = {
    l4_blocked: 'L4 越权拦截',
    hitl_request: 'L3 审批入队',
    hitl_decision: '人工审批',
    gateway_exec: '核销执行',
    policy_change: '策略变更',
    a2a_blocked: 'A2A 防火墙',
    action_blocked: '动作越权',
  };
  return map[cat] || cat;
}

function resultBadge(res: string): string {
  const map: Record<string, string> = {
    allowed: '合规放行 ✓',
    approved: '已批准 ✓',
    consumed: '已核销 ✓',
    pending: '待确认',
    rejected: '已驳回',
    blocked: '已硬拦截 ✕',
  };
  return map[res] || res;
}
</script>

<template>
  <section class="hub-page" data-testid="f12-security-center">
    <header class="hub-hero">
      <div>
        <span class="hub-kicker">F12 · Phase 4 统一安全治理 · HITL L3 闸门 × L4 硬隔离</span>
        <h1>L5 专家数字分身 × 权限边界与真实安全审计中心</h1>
        <p>
          严格执行“检索零越权、L3 写操作强审批一次性核销、L4 绝密禁区 Agent 零突破、全链路实时可审计”红线。
        </p>
      </div>
      <div class="hero-actions">
        <button
          type="button"
          class="sec-switch"
          :class="{ active: sec.twinActive.value }"
          :disabled="!canWrite"
          data-testid="f12-twin-toggle"
          @click="onToggleTwin"
        >
          {{ sec.twinActive.value ? '● L5 数字分身：受控运行中' : '○ L5 数字分身：已暂停' }}
        </button>
        <button
          type="button"
          class="sec-refresh-btn"
          :disabled="sec.loading.value"
          @click="sec.loadOverview(true)"
        >
          {{ sec.loading.value ? '同步中…' : '↻ 刷新态势' }}
        </button>
      </div>
    </header>

    <div v-if="isOffline" class="sec-banner is-offline" data-testid="f12-offline-banner">
      ⚠️ 权限与审计中枢当前离线（Fail-Closed 只读保护态）：已禁用所有策略修改、审批决断与攻防演练写操作。
    </div>

    <div v-if="sec.error.value" class="sec-banner is-error" data-testid="f12-error-banner">
      {{ sec.error.value }}
    </div>
    <div v-else-if="sec.notice.value" class="sec-banner is-notice" data-testid="f12-notice-banner">
      {{ sec.notice.value }}
    </div>

    <!-- 实时安全态势指标条 + 零污染攻防自检工具栏 -->
    <div class="sec-kpi-bar">
      <div class="kpi-pill">
        <span>待人工确认 (L3)</span>
        <strong class="is-amber">{{ sec.summary.value.pendingApprovals }}</strong>
      </div>
      <div class="kpi-pill">
        <span>已核销执行</span>
        <strong class="is-teal">{{ sec.summary.value.consumedApprovals }}</strong>
      </div>
      <div class="kpi-pill">
        <span>L4 越权拦截</span>
        <strong class="is-red">{{ sec.summary.value.l4BlockedCount }}</strong>
      </div>
      <div class="kpi-pill">
        <span>A2A 防火墙拦截</span>
        <strong class="is-indigo">{{ sec.summary.value.a2aBlockedCount }}</strong>
      </div>
      <div class="kpi-pill">
        <span>审计日志总计</span>
        <strong>{{ sec.summary.value.totalAuditLogs }}</strong>
      </div>
      <div class="drill-bar">
        <button
          type="button"
          class="drill-btn is-l4"
          :disabled="!canWrite"
          data-testid="f12-sim-l4-btn"
          @click="sec.runL4DrillProbe()"
        >
          🛡 模拟 Agent L4 越权探针 (403)
        </button>
        <button
          type="button"
          class="drill-btn is-l3"
          :disabled="!canWrite"
          data-testid="f12-sim-l3-btn"
          @click="sec.runL3DrillProbe()"
        >
          ⚡ 模拟 Agent L3 PDCA 派单 (202)
        </button>
      </div>
    </div>

    <div class="sec-grid">
      <article class="sec-card">
        <h3>1. 分身授权边界与 L4 密级隔离白名单</h3>
        <div class="sec-list">
          <label
            v-for="b in sec.boundaries.value"
            :key="b.id"
            class="sec-row"
            :class="{ 'is-locked': b.locked }"
          >
            <div>
              <strong>{{ b.title }}</strong>
              <small>{{ b.desc }}</small>
            </div>
            <input
              type="checkbox"
              :checked="b.enabled"
              :disabled="b.locked || !canWrite"
              :data-testid="`f12-bound-${b.id}`"
              @change="onToggleBoundary(b.id, $event)"
            />
          </label>
        </div>
      </article>

      <article class="sec-card" data-testid="f12-approval-queue">
        <h3>2. 高风险写操作 · 跨端 L3 HITL 二次审批队列</h3>
        <div v-if="sec.approvals.value.length === 0" class="sec-empty">
          暂无跨端 HITL 待审批记录，可点击上方「⚡ 模拟 Agent L3 PDCA 派单」实时演练。
        </div>
        <div v-else class="sec-list">
          <div v-for="ap in sec.approvals.value" :key="ap.id" class="sec-apr-card" :class="`card-${ap.status}`">
            <div class="sec-apr-top">
              <span class="sec-scope">{{ ap.scope }}</span>
              <span class="sec-st" :class="`is-${ap.status}`">
                {{ hitlStatusLabel(ap.status) }}
              </span>
            </div>
            <strong>{{ ap.action }}</strong>
            <small class="sec-apr-meta">
              发起人：{{ ap.requesterName }}（{{ ap.requesterActorType === 'agent' ? 'Agent 代理令牌' : '人类直接' }}） · 动作：{{ ap.actionType }}
            </small>
            <small v-if="ap.payloadSummary" class="sec-apr-summary">{{ ap.payloadSummary }}</small>
            <div v-if="ap.status === 'pending'" class="sec-apr-btns">
              <button
                type="button"
                class="sec-ok-btn"
                :disabled="!canWrite"
                :data-testid="`f12-approve-${ap.id}`"
                @click="onDecide(ap.id, 'approved')"
              >
                ✓ 同意执行
              </button>
              <button
                type="button"
                class="sec-no-btn"
                :disabled="!canWrite"
                :data-testid="`f12-reject-${ap.id}`"
                @click="onDecide(ap.id, 'rejected')"
              >
                ✕ 驳回
              </button>
            </div>
            <div
              v-else-if="ap.status === 'approved' && sec.drillContextById.value[ap.id]"
              class="sec-apr-btns"
            >
              <button
                type="button"
                class="sec-replay-btn"
                :disabled="!canWrite"
                data-testid="f12-replay-l3-btn"
                @click="sec.replayApprovedL3Drill(ap.id)"
              >
                🔐 回放核销 (200) 并验证二次复用拦截 (409)
              </button>
            </div>
          </div>
        </div>
      </article>
    </div>

    <article class="sec-card" data-testid="f12-audit-log">
      <div class="audit-head">
        <h3>3. 全链路检索、权限变更与 HITL 双层审计轨迹（100% 服务端落盘可回溯）</h3>
        <div class="cat-pills">
          <button
            v-for="tab in categoryTabs"
            :key="tab.id"
            type="button"
            class="cat-pill"
            :class="{ active: selectedCategory === tab.id }"
            @click="selectedCategory = tab.id"
          >
            {{ tab.label }}
          </button>
        </div>
      </div>
      <div v-if="filteredAuditLogs.length === 0" class="sec-empty">
        当前筛选条件下暂无审计记录。
      </div>
      <div v-else class="audit-table">
        <div v-for="lg in filteredAuditLogs" :key="lg.id" class="audit-row" :class="`sev-${lg.severity}`">
          <span class="audit-time">{{ lg.time }}</span>
          <span class="audit-cat">{{ categoryBadge(lg.category) }}</span>
          <strong class="audit-actor">
            {{ lg.actorName }}
            <em class="actor-chip" :class="lg.actorType === 'agent' ? 'is-agent' : 'is-human'">
              {{ lg.actorType === 'agent' ? 'Agent' : 'Human' }}
            </em>
          </strong>
          <span class="audit-detail">{{ lg.detail || lg.action }}</span>
          <span class="audit-res" :class="`res-${lg.result}`">{{ resultBadge(lg.result) }}</span>
        </div>
      </div>
    </article>
  </section>
</template>

<style scoped>
.hub-page { display: grid; gap: 16px; }
.hub-hero {
  display: flex; justify-content: space-between; align-items: flex-start; gap: 14px; flex-wrap: wrap;
  padding: 20px 22px; border-radius: 22px;
  background: linear-gradient(145deg, rgba(255,255,255,0.94), rgba(235,246,255,0.9));
  border: 1px solid rgba(0, 122, 255, 0.22);
}
.hub-kicker {
  display: inline-block; font-size: 11.5px; font-weight: 700; color: #0051d5;
  background: rgba(0, 122, 255, 0.12); padding: 3px 10px; border-radius: 999px; margin-bottom: 6px;
}
.hub-hero h1 { margin: 0 0 6px; font-size: 21px; color: #0f172a; }
.hub-hero p { margin: 0; font-size: 13.5px; color: #475569; }
.hero-actions { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; }
.sec-switch {
  padding: 9px 16px; border-radius: 999px; border: 1px solid rgba(15,23,42,0.16);
  background: #fff; color: #475569; font-size: 12.5px; font-weight: 700; cursor: pointer;
}
.sec-switch.active { background: rgba(16,185,129,0.14); border-color: rgba(16,185,129,0.4); color: #047857; }
.sec-switch:disabled, .sec-refresh-btn:disabled, .drill-btn:disabled, .sec-ok-btn:disabled, .sec-no-btn:disabled {
  opacity: 0.55; cursor: not-allowed;
}
.sec-refresh-btn {
  padding: 8px 13px; border-radius: 999px; border: 1px solid rgba(15,23,42,0.14);
  background: #fff; color: #334155; font-size: 12px; font-weight: 600; cursor: pointer;
}
.sec-banner {
  padding: 10px 14px; border-radius: 13px; font-size: 12.8px; font-weight: 600;
}
.sec-banner.is-offline { background: rgba(245,158,11,0.14); color: #92400e; border: 1px solid rgba(245,158,11,0.35); }
.sec-banner.is-error { background: rgba(220,38,38,0.1); color: #b91c1c; border: 1px solid rgba(220,38,38,0.28); }
.sec-banner.is-notice { background: rgba(16,185,129,0.12); color: #065f46; border: 1px solid rgba(16,185,129,0.3); }

.sec-kpi-bar {
  display: flex; flex-wrap: wrap; gap: 10px; align-items: center; justify-content: space-between;
  padding: 12px 16px; border-radius: 18px; background: rgba(255,255,255,0.92);
  border: 1px solid rgba(15,23,42,0.08);
}
.kpi-pill { display: grid; gap: 2px; min-width: 90px; }
.kpi-pill span { font-size: 11px; color: #64748b; }
.kpi-pill strong { font-size: 18px; color: #0f172a; }
.kpi-pill strong.is-amber { color: #b45309; }
.kpi-pill strong.is-teal { color: #0f766e; }
.kpi-pill strong.is-red { color: #dc2626; }
.kpi-pill strong.is-indigo { color: #4338ca; }

.drill-bar { display: flex; gap: 8px; flex-wrap: wrap; }
.drill-btn {
  padding: 7px 13px; border-radius: 999px; border: none; font-size: 12px; font-weight: 700; cursor: pointer;
}
.drill-btn.is-l4 { background: rgba(220,38,38,0.12); color: #b91c1c; border: 1px solid rgba(220,38,38,0.3); }
.drill-btn.is-l3 { background: rgba(245,158,11,0.16); color: #92400e; border: 1px solid rgba(245,158,11,0.35); }

.sec-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(320px, 1fr)); gap: 14px; }
.sec-card {
  padding: 16px 18px; border-radius: 18px; background: rgba(255,255,255,0.93);
  border: 1px solid rgba(15,23,42,0.08);
}
.sec-card h3 { margin: 0 0 12px; font-size: 15px; color: #0f172a; }
.sec-list { display: grid; gap: 10px; }
.sec-empty { font-size: 12.5px; color: #64748b; padding: 12px; background: rgba(15,23,42,0.03); border-radius: 12px; }
.sec-row {
  display: flex; justify-content: space-between; align-items: center; gap: 12px;
  padding: 10px 12px; border-radius: 12px; background: rgba(15,23,42,0.035); cursor: pointer;
}
.sec-row.is-locked { background: rgba(220,38,38,0.05); border: 1px dashed rgba(220,38,38,0.28); cursor: not-allowed; }
.sec-row strong { display: block; font-size: 13px; color: #0f172a; }
.sec-row small { font-size: 11.5px; color: #64748b; }

.sec-apr-card {
  padding: 11px 13px; border-radius: 13px; border: 1px solid rgba(245,158,11,0.32);
  background: rgba(255,251,235,0.85); display: grid; gap: 6px;
}
.sec-apr-card.card-approved { border-color: rgba(16,185,129,0.35); background: rgba(236,253,245,0.75); }
.sec-apr-card.card-consumed { border-color: rgba(14,165,233,0.35); background: rgba(240,249,255,0.8); }
.sec-apr-card.card-rejected { border-color: rgba(220,38,38,0.28); background: rgba(254,242,242,0.72); }
.sec-apr-top { display: flex; justify-content: space-between; align-items: center; font-size: 11.5px; gap: 8px; }
.sec-scope { font-weight: 700; color: #b45309; }
.sec-st.is-pending { color: #b45309; font-weight: 700; }
.sec-st.is-approved { color: #059669; font-weight: 700; }
.sec-st.is-consumed { color: #0284c7; font-weight: 700; }
.sec-st.is-rejected { color: #dc2626; font-weight: 700; }
.sec-apr-card strong { font-size: 13px; color: #0f172a; }
.sec-apr-meta { font-size: 11.5px; color: #475569; }
.sec-apr-summary { font-size: 11.5px; color: #64748b; }
.sec-apr-btns { display: flex; gap: 8px; flex-wrap: wrap; margin-top: 2px; }
.sec-ok-btn {
  padding: 6px 13px; border-radius: 999px; border: none;
  background: linear-gradient(135deg, #007aff, #0051d5); color: #fff; font-size: 12px; font-weight: 700; cursor: pointer;
}
.sec-no-btn {
  padding: 6px 12px; border-radius: 999px; border: 1px solid rgba(220,38,38,0.3);
  background: #fff; color: #dc2626; font-size: 12px; font-weight: 700; cursor: pointer;
}
.sec-replay-btn {
  padding: 6px 13px; border-radius: 999px; border: 1px solid rgba(2,132,199,0.35);
  background: rgba(14,165,233,0.12); color: #0369a1; font-size: 12px; font-weight: 700; cursor: pointer;
}

.audit-head {
  display: flex; justify-content: space-between; align-items: center; gap: 10px; flex-wrap: wrap; margin-bottom: 12px;
}
.audit-head h3 { margin: 0; }
.cat-pills { display: flex; gap: 6px; flex-wrap: wrap; }
.cat-pill {
  padding: 4px 10px; border-radius: 999px; border: 1px solid rgba(15,23,42,0.12);
  background: #fff; color: #475569; font-size: 11.5px; font-weight: 600; cursor: pointer;
}
.cat-pill.active { background: #0f172a; color: #fff; border-color: #0f172a; }

.audit-table { display: grid; gap: 7px; }
.audit-row {
  display: grid; grid-template-columns: 70px 92px 150px 1fr 94px; gap: 10px; align-items: center;
  padding: 9px 11px; border-radius: 10px; background: rgba(15,23,42,0.035); font-size: 12px;
}
.audit-row.sev-critical { background: rgba(220,38,38,0.07); border-left: 3px solid #dc2626; }
.audit-row.sev-warning { background: rgba(245,158,11,0.07); border-left: 3px solid #d97706; }
.audit-time { color: #64748b; font-family: monospace; }
.audit-cat {
  font-size: 11px; font-weight: 700; color: #334155; background: rgba(15,23,42,0.06);
  padding: 2px 7px; border-radius: 999px; text-align: center;
}
.audit-actor { color: #0f172a; display: flex; align-items: center; gap: 5px; flex-wrap: wrap; }
.actor-chip {
  font-style: normal; font-size: 10px; padding: 1px 6px; border-radius: 999px; font-weight: 700;
}
.actor-chip.is-human { background: rgba(16,185,129,0.14); color: #047857; }
.actor-chip.is-agent { background: rgba(99,102,241,0.14); color: #4338ca; }
.audit-detail { color: #334155; }
.audit-res { text-align: right; font-weight: 700; color: #059669; }
.audit-res.res-blocked, .audit-res.res-rejected { color: #dc2626; }
.audit-res.res-pending { color: #b45309; }
.audit-res.res-consumed { color: #0284c7; }

@media (max-width: 760px) {
  .audit-row { grid-template-columns: 1fr; gap: 4px; }
  .audit-res { text-align: left; }
}
</style>
