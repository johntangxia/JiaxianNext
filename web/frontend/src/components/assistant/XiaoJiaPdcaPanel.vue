<script setup lang="ts">
import { computed, ref, watch } from 'vue';
import { useRouter } from 'vue-router';
import { agentName } from '../../agents/roster';
import { usePdcaHub, type PdcaFocusSection } from '../../agents/usePdcaHub';
import { useXiaoJia } from '../../assistant/useXiaoJia';
import type { PatrolMode, PatrolSuggestion, PdcaLoop } from '../../agents/pdcaClient';

const router = useRouter();
const xj = useXiaoJia();
const pdca = usePdcaHub();

const busyId = ref('');
const editablePlan = ref('');

watch(
  () => pdca.pendingDraft.value,
  draft => {
    editablePlan.value = draft?.planSummary ?? '';
  },
  { immediate: true },
);

const filteredLoops = computed(() => {
  const sec = pdca.focusSection.value;
  if (sec === 'p') return pdca.loops.value.filter(l => l.stage === 'plan');
  if (sec === 'd') return pdca.loops.value.filter(l => l.stage === 'do');
  if (sec === 'c') return pdca.loops.value.filter(l => l.stage === 'check' || l.stage === 'act');
  if (sec === 'a') return pdca.loops.value.filter(l => l.stage === 'closed');
  return pdca.loops.value;
});

const showSuggestions = computed(
  () => pdca.focusSection.value === 'all' || pdca.focusSection.value === 'p',
);
const showPlaybooks = computed(
  () => pdca.focusSection.value === 'all' || pdca.focusSection.value === 'a',
);

const FILTERS: Array<{ id: PdcaFocusSection; label: string }> = [
  { id: 'all', label: '全部' },
  { id: 'p', label: 'P 巡检' },
  { id: 'd', label: 'D 执行' },
  { id: 'c', label: 'C 复盘' },
  { id: 'a', label: 'A 沉淀' },
];

function badgeFor(id: PdcaFocusSection): number {
  if (id === 'p') return pdca.pCount.value;
  if (id === 'd') return pdca.dCount.value;
  if (id === 'c') return pdca.cCount.value;
  if (id === 'a') return pdca.aCount.value;
  return pdca.totalAttention.value;
}

function openFullScreen() {
  xj.closeWorkbench();
  void router.push({ path: '/growth', query: { tab: 'pdca' } });
}

function openSandbox() {
  xj.closeWorkbench();
  void router.push('/agent-sandbox');
}

async function onSubmitPending(autoDispatch: boolean) {
  const draft = pdca.pendingDraft.value;
  if (!draft) return;
  busyId.value = 'draft';
  await pdca.submitDraft({ ...draft, planSummary: editablePlan.value.trim() || draft.planSummary }, autoDispatch);
  busyId.value = '';
}

async function onPatrol() {
  busyId.value = 'patrol';
  await pdca.patrolNow();
  busyId.value = '';
}

async function onModeChange(e: Event) {
  const mode = (e.target as HTMLSelectElement).value as PatrolMode;
  await pdca.setPatrolMode(mode);
}

async function onAcceptSug(s: PatrolSuggestion, autoDispatch: boolean) {
  busyId.value = s.id;
  await pdca.acceptSuggestion(s.id, autoDispatch);
  busyId.value = '';
}

async function onDismissSug(s: PatrolSuggestion) {
  busyId.value = s.id;
  await pdca.dismissSuggestion(s.id);
  busyId.value = '';
}

async function onDispatch(l: PdcaLoop) {
  busyId.value = l.id;
  await pdca.dispatchLoop(l.id);
  busyId.value = '';
}

async function onAssist(l: PdcaLoop) {
  busyId.value = l.id;
  await pdca.assistAck();
  busyId.value = '';
}

async function onCheckReal(l: PdcaLoop) {
  busyId.value = l.id;
  await pdca.checkReal(l);
  busyId.value = '';
}

async function onCheckSim(l: PdcaLoop, pass: boolean) {
  busyId.value = l.id;
  await pdca.checkSimulated(l.id, pass);
  busyId.value = '';
}

async function onAct(l: PdcaLoop, decision: 'playbook' | 'next_cycle') {
  busyId.value = l.id;
  await pdca.actLoop(l, decision);
  busyId.value = '';
}
</script>

<template>
  <div class="xj-pdca-wrap" data-testid="xiaojia-pdca-panel">
    <!-- 顶部状态与全屏入口 -->
    <div class="xp-head">
      <div class="xp-live">
        <i class="xp-dot" :class="{ on: pdca.connected.value }" />
        <span>🍎 {{ pdca.room.value?.devices.iphone.online ? '在线' : '待连' }}</span>
        <span>🤖 {{ pdca.room.value?.devices.android.online ? '在线' : '待连' }}</span>
      </div>
      <div class="xp-head-links">
        <button type="button" class="xp-link" @click="openSandbox">🏝️ 沙盘</button>
        <button type="button" class="xp-link" @click="openFullScreen">📊 全屏档案 ↗</button>
      </div>
    </div>

    <!-- P/D/C/A 分段筛选胶囊（与小稼悬停环严格同步） -->
    <div class="xp-filters">
      <button
        v-for="f in FILTERS"
        :key="f.id"
        type="button"
        class="xp-filter-pill"
        :class="{ active: pdca.focusSection.value === f.id }"
        @click="pdca.focusSection.value = f.id"
      >
        {{ f.label }}
        <em v-if="badgeFor(f.id)">{{ badgeFor(f.id) }}</em>
      </button>
    </div>

    <p v-if="pdca.lastToast.value" class="xp-toast">{{ pdca.lastToast.value }}</p>

    <!-- 上下文唤起的 PDCA 提案卡（来自 /kol 单行或 /visit-flow 路径，零弹窗不打断） -->
    <section v-if="pdca.pendingDraft.value" class="xp-proposal" data-testid="xiaojia-pdca-proposal">
      <div class="xp-prop-head">
        <strong>✨ 小稼 PDCA 提案 · {{ pdca.pendingDraft.value.sourceLabel }}</strong>
        <button type="button" class="xp-x" @click="pdca.clearPendingDraft()">✕</button>
      </div>
      <p class="xp-prop-sig">{{ pdca.pendingDraft.value.signal }}</p>
      <div class="xp-prop-kpi">
        <span>{{ pdca.pendingDraft.value.metricLabel }}</span>
        <b>{{ pdca.pendingDraft.value.baselineValue }} → {{ pdca.pendingDraft.value.targetValue }}（{{ pdca.pendingDraft.value.targetHint }}）</b>
      </div>
      <textarea v-model="editablePlan" rows="2" class="xp-textarea" />
      <div class="xp-btn-row">
        <button type="button" class="xp-btn primary" :disabled="busyId === 'draft'" @click="onSubmitPending(true)">
          🚀 派单双手机 1+1
        </button>
        <button type="button" class="xp-btn ghost" :disabled="busyId === 'draft'" @click="onSubmitPending(false)">
          📝 存为草案
        </button>
      </div>
    </section>

    <!-- P：定时巡检控制条 + 今日待启动建议 -->
    <section v-if="showSuggestions" class="xp-sec">
      <div class="xp-sec-head">
        <b>🌅 定时巡检建议（{{ pdca.suggestions.value.length }}）</b>
        <div class="xp-patrol-bar">
          <select :value="pdca.patrolConfig.value?.mode ?? '30m'" class="xp-select" @change="onModeChange">
            <option value="30m">每 30 分钟</option>
            <option value="daily9">每天 09:00</option>
            <option value="5m">每 5 分钟</option>
            <option value="paused">暂停</option>
          </select>
          <button type="button" class="xp-btn mini" :disabled="busyId === 'patrol'" @click="onPatrol">
            {{ busyId === 'patrol' ? '巡检中…' : '🔍 立即巡检' }}
          </button>
        </div>
      </div>

      <div v-if="pdca.suggestions.value.length" class="xp-cards">
        <article v-for="s in pdca.suggestions.value" :key="s.id" class="xp-card" :class="`prio-${s.priority.toLowerCase()}`">
          <div class="xp-card-top">
            <span class="xp-prio" :class="s.priority.toLowerCase()">{{ s.priority }}</span>
            <strong>{{ s.title }}</strong>
          </div>
          <p>{{ s.signal }}</p>
          <small>{{ agentName(s.primaryAgent) }} × {{ agentName(s.peerAgent) }} ｜ {{ s.baselineValue }} → {{ s.targetValue }}（{{ s.targetHint }}）</small>
          <div class="xp-btn-row">
            <button type="button" class="xp-btn primary" :disabled="busyId === s.id" @click="onAcceptSug(s, true)">
              🚀 启动并派单双手机
            </button>
            <button type="button" class="xp-btn ghost" :disabled="busyId === s.id" @click="onDismissSug(s)">
              ✕ 忽略
            </button>
          </div>
        </article>
      </div>
      <p v-else class="xp-empty">暂无待启动巡检建议，可点「🔍 立即巡检」扫描最新指标。</p>
    </section>

    <!-- D / C：进行中 PDCA 闭环单 -->
    <section v-if="filteredLoops.length" class="xp-sec">
      <div class="xp-sec-head">
        <b>🔄 PDCA 闭环进度（{{ filteredLoops.length }}）</b>
      </div>
      <div class="xp-cards">
        <article v-for="l in filteredLoops" :key="l.id" class="xp-card">
          <div class="xp-card-top">
            <span class="xp-stage" :class="l.stage">第{{ l.cycle }}轮 · {{ l.stage.toUpperCase() }}</span>
            <strong>{{ l.title }}</strong>
          </div>
          <p>{{ l.planSummary }}</p>
          <small>
            {{ l.metricLabel }}：{{ l.baselineValue }} → <b>{{ l.currentValue }}</b>（目标 {{ l.targetValue }}）
          </small>
          <p v-if="l.checkNote" class="xp-note" :class="l.checkPassed ? 'pass' : 'fail'">{{ l.checkNote }}</p>

          <div class="xp-btn-row">
            <template v-if="l.stage === 'plan'">
              <button type="button" class="xp-btn primary" :disabled="busyId === l.id" @click="onDispatch(l)">
                🚀 派单双手机 1+1
              </button>
            </template>
            <template v-else-if="l.stage === 'do'">
              <span class="xp-ack" :class="{ ok: l.iphoneAcked }">🍎 {{ l.iphoneAcked ? '已签' : '待签' }}</span>
              <span class="xp-ack" :class="{ ok: l.androidAcked }">🤖 {{ l.androidAcked ? '已签' : '待签' }}</span>
              <button type="button" class="xp-btn warn" :disabled="busyId === l.id" @click="onAssist(l)">
                🤖 代签
              </button>
            </template>
            <template v-else-if="l.stage === 'check'">
              <button type="button" class="xp-btn ghost" :disabled="busyId === l.id" @click="onCheckReal(l)">
                📡 真实刷新
              </button>
              <button type="button" class="xp-btn ok" :disabled="busyId === l.id" @click="onCheckSim(l, true)">
                ⏩ T+3 达标
              </button>
              <button type="button" class="xp-btn warn" :disabled="busyId === l.id" @click="onCheckSim(l, false)">
                🧪 未达标
              </button>
            </template>
            <template v-else-if="l.stage === 'act'">
              <button type="button" class="xp-btn ok" :disabled="busyId === l.id" @click="onAct(l, 'playbook')">
                📚 沉淀 Playbook（入记忆）
              </button>
              <button type="button" class="xp-btn ghost" :disabled="busyId === l.id" @click="onAct(l, 'next_cycle')">
                🔄 第 {{ l.cycle + 1 }} 轮
              </button>
            </template>
            <span v-else class="xp-done">✅ 已沉淀 Playbook 并写入小稼记忆</span>
          </div>
        </article>
      </div>
    </section>

    <!-- A：已沉淀 Playbook（同步小稼记忆） -->
    <section v-if="showPlaybooks && pdca.playbooks.value.length" class="xp-sec">
      <div class="xp-sec-head">
        <b>📚 已沉淀 Playbook（{{ pdca.playbooks.value.length }} · 已同步小稼记忆）</b>
      </div>
      <div class="xp-cards">
        <article v-for="pb in pdca.playbooks.value" :key="pb.id" class="xp-card pb">
          <div class="xp-card-top">
            <strong>{{ pb.title }}</strong>
            <span class="xp-gain">{{ pb.gain }}</span>
          </div>
          <p>{{ pb.summary }}</p>
        </article>
      </div>
    </section>
  </div>
</template>

<style scoped>
.xj-pdca-wrap { display: grid; gap: 11px; padding: 2px 0 14px; color: #0f172a; }
.xp-head {
  display: flex; justify-content: space-between; align-items: center; gap: 8px; flex-wrap: wrap;
  padding: 7px 10px; border-radius: 11px; background: rgba(15, 23, 42, 0.04); font-size: 11.5px;
}
.xp-live { display: flex; align-items: center; gap: 7px; font-weight: 700; color: #334155; }
.xp-dot { width: 7px; height: 7px; border-radius: 50%; background: #94a3b8; }
.xp-dot.on { background: #22c55e; box-shadow: 0 0 6px rgba(34, 197, 94, 0.7); }
.xp-head-links { display: flex; gap: 6px; }
.xp-link {
  border: 0; background: #fff; color: #2563eb; border-radius: 8px; padding: 3px 8px;
  font-size: 11px; font-weight: 700; cursor: pointer;
}

.xp-filters { display: flex; flex-wrap: wrap; gap: 5px; }
.xp-filter-pill {
  border: 1px solid rgba(15, 23, 42, 0.1); background: #fff; color: #475569;
  border-radius: 999px; padding: 4px 9px; font-size: 11px; font-weight: 700; cursor: pointer;
  display: inline-flex; align-items: center; gap: 4px;
}
.xp-filter-pill.active { background: #0f172a; color: #fff; border-color: #0f172a; }
.xp-filter-pill em {
  font-style: normal; padding: 0 5px; border-radius: 999px;
  background: rgba(37, 99, 235, 0.14); color: #1d4ed8; font-size: 10px;
}
.xp-filter-pill.active em { background: rgba(255, 255, 255, 0.22); color: #fff; }
.xp-toast {
  margin: 0; padding: 6px 10px; border-radius: 9px; background: #f0fdf4;
  border: 1px solid #86efac; color: #166534; font-size: 11.5px; font-weight: 700;
}

.xp-proposal {
  padding: 10px 12px; border-radius: 13px;
  background: linear-gradient(135deg, #eff6ff, #f5f3ff); border: 1.5px solid #93c5fd;
  display: grid; gap: 7px;
}
.xp-prop-head { display: flex; justify-content: space-between; align-items: center; font-size: 12.5px; }
.xp-x { border: 0; background: transparent; color: #64748b; cursor: pointer; }
.xp-prop-sig { margin: 0; font-size: 11.5px; color: #334155; line-height: 1.45; }
.xp-prop-kpi { display: flex; justify-content: space-between; font-size: 11.5px; color: #1d4ed8; }
.xp-textarea {
  width: 100%; border: 1px solid #cbd5e1; border-radius: 8px; padding: 6px 8px;
  font: inherit; font-size: 11.5px; background: #fff;
}

.xp-sec { display: grid; gap: 7px; }
.xp-sec-head { display: flex; justify-content: space-between; align-items: center; gap: 6px; font-size: 12px; color: #334155; }
.xp-patrol-bar { display: flex; align-items: center; gap: 5px; }
.xp-select { border: 1px solid #cbd5e1; border-radius: 7px; padding: 2px 6px; font-size: 11px; background: #fff; }
.xp-cards { display: grid; gap: 8px; }
.xp-card {
  padding: 10px 11px; border-radius: 12px; background: #fff;
  border: 1px solid rgba(15, 23, 42, 0.08); display: grid; gap: 5px;
}
.xp-card.prio-p0 { border-left: 3px solid #dc2626; }
.xp-card.prio-p1 { border-left: 3px solid #ea580c; }
.xp-card.prio-p2 { border-left: 3px solid #2563eb; }
.xp-card.pb { background: #f8fafc; }
.xp-card-top { display: flex; align-items: center; gap: 6px; flex-wrap: wrap; font-size: 12.5px; }
.xp-card p { margin: 0; font-size: 11.5px; color: #334155; line-height: 1.45; }
.xp-card small { font-size: 11px; color: #64748b; }
.xp-prio { padding: 1px 6px; border-radius: 999px; font-size: 10px; font-weight: 800; }
.xp-prio.p0 { background: #fee2e2; color: #b91c1c; }
.xp-prio.p1 { background: #ffedd5; color: #c2410c; }
.xp-prio.p2 { background: #dbeafe; color: #1d4ed8; }
.xp-stage { padding: 1px 7px; border-radius: 999px; font-size: 10px; font-weight: 800; background: #eff6ff; color: #1d4ed8; }
.xp-stage.do { background: #fff7ed; color: #c2410c; }
.xp-stage.check, .xp-stage.act { background: #f0fdf4; color: #15803d; }
.xp-note { padding: 5px 8px; border-radius: 7px; font-size: 11px; }
.xp-note.pass { background: #f0fdf4; color: #166534; }
.xp-note.fail { background: #fff7ed; color: #9a3412; }
.xp-btn-row { display: flex; flex-wrap: wrap; align-items: center; gap: 5px; margin-top: 2px; }
.xp-btn {
  border: 0; border-radius: 8px; padding: 5px 9px; font-size: 11px; font-weight: 700; cursor: pointer;
}
.xp-btn.primary { background: #2563eb; color: #fff; }
.xp-btn.ok { background: #16a34a; color: #fff; }
.xp-btn.warn { background: #fff7ed; color: #c2410c; border: 1px solid #fdba74; }
.xp-btn.ghost { background: #f1f5f9; color: #334155; }
.xp-btn.mini { background: #eff6ff; color: #1d4ed8; padding: 3px 7px; }
.xp-btn:disabled { opacity: 0.5; cursor: default; }
.xp-ack { padding: 3px 7px; border-radius: 999px; font-size: 10.5px; font-weight: 700; background: #fff7ed; color: #c2410c; }
.xp-ack.ok { background: #dcfce7; color: #15803d; }
.xp-done { font-size: 11px; font-weight: 700; color: #15803d; }
.xp-gain { margin-left: auto; padding: 1px 6px; border-radius: 999px; background: #dcfce7; color: #15803d; font-size: 10.5px; font-weight: 800; }
.xp-empty { margin: 0; font-size: 11.5px; color: #64748b; }
</style>
