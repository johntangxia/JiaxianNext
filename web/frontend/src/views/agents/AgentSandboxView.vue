<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, shallowRef, watch } from 'vue';
import { useRoute, useRouter } from 'vue-router';
import { createTask } from '../../api/growth';
import { CHANNEL_AGENTS, GOVERNANCE_RULES, XIAOJIA_ID, agentName, agentProfile, districtOf, type AgentId } from '../../agents/roster';
import {
  AGENT_STATUS_LABELS,
  EVENT_KIND_LABELS,
  linkStyleOf,
  type AgentEvent,
  type SandboxSnapshot,
  type ScenarioId,
} from '../../agents/protocol';
import { advanceRun, canAdvance, currentSnapshot, decideRun, downstreamOf, startRun, type SandboxRun } from '../../agents/sandboxEngine';
import { SCENARIOS, SCENARIO_TABS, windowLabel } from '../../agents/scenarios';
import { formatNumber, formatPct, loadSandboxDataset, rankChannels, selectS1Cast, type SandboxDataset } from '../../agents/sandboxData';
import AgentBadge from './AgentBadge.vue';
import BuildingInteriorStage from './BuildingInteriorStage.vue';
import CampusMap from './CampusMap.vue';
import MultiDeviceModal from './MultiDeviceModal.vue';
import XiaoJiaAvatar from '../../components/assistant/XiaoJiaAvatar.vue';

const route = useRoute();
const router = useRouter();

function parseScenarioId(raw: unknown): ScenarioId {
  const s = String(raw ?? '');
  return s in SCENARIOS ? (s as ScenarioId) : 's4';
}

const data = shallowRef<SandboxDataset | null>(null);
const loadError = ref('');
const scenarioId = ref<ScenarioId>(parseScenarioId(route.query.scenario));
const scenario = computed(() => SCENARIOS[scenarioId.value]);

let run: SandboxRun | null = null;
const history = shallowRef<SandboxSnapshot[]>([]);
const replayIndex = ref<number | null>(null);
const playing = ref(false);
const busy = ref(false);
const speed = ref<'slow' | 'normal' | 'fast'>('normal');
const mapTheme = ref<'day' | 'dusk'>('day');
const spotlightOn = ref(true);
const selected = ref<AgentId | null>(XIAOJIA_ID);
const interiorAgentId = ref<AgentId | null>(null);
const multiDeviceOpen = ref(false);
let enterTimer: ReturnType<typeof setTimeout> | null = null;
const follow = ref(false);
const tab = ref<'scene' | 'agent' | 'evidence'>('scene');
const detailEventId = ref<string | null>(null);
const notice = ref('');
const userPaused = ref(false);
const mapRef = ref<InstanceType<typeof CampusMap> | null>(null);
const liveOverlay = ref<{ participants: AgentId[]; phase: string; partnerRole: 'ops' | 'expert' } | null>(null);
let timer: ReturnType<typeof setTimeout> | null = null;
let noticeTimer: ReturnType<typeof setTimeout> | null = null;

const snapshot = computed<SandboxSnapshot | null>(() => {
  const list = history.value;
  if (!list.length) return null;
  const base = replayIndex.value === null ? list[list.length - 1]! : list[replayIndex.value]!;
  if (!multiDeviceOpen.value || !liveOverlay.value || !liveOverlay.value.participants.length) {
    return base;
  }
  const activeSet = new Set<AgentId>([XIAOJIA_ID, ...liveOverlay.value.participants]);
  const converging = liveOverlay.value.phase !== 'idle' && liveOverlay.value.phase !== 'done';
  const nextAgents = { ...base.agents };
  const ordered = liveOverlay.value.participants;
  for (const [id, st] of Object.entries(base.agents)) {
    const engaged = activeSet.has(id);
    const idx = ordered.indexOf(id);
    nextAgents[id] = {
      ...st,
      engaged,
      status: engaged && converging ? 'talking' : 'idle',
      location: idx >= 0 && converging ? { kind: 'plaza', index: idx, count: ordered.length } : { kind: 'home' },
    };
  }
  return { ...base, agents: nextAgents };
});

const live = computed(() => replayIndex.value === null);

function showNotice(text: string) {
  notice.value = text;
  if (noticeTimer) clearTimeout(noticeTimer);
  noticeTimer = setTimeout(() => (notice.value = ''), 5200);
}

function syncHistory() {
  if (run) history.value = [...run.history];
}

function stop() {
  playing.value = false;
  if (timer) clearTimeout(timer);
  timer = null;
}

function newRun() {
  stop();
  if (!data.value) return;
  run = startRun(scenario.value, data.value);
  selected.value = XIAOJIA_ID;
  userPaused.value = false;
  replayIndex.value = null;
  detailEventId.value = null;
  syncHistory();
}

function intervalMs(): number {
  const base = scenarioId.value === 's1' ? 2600 : 1900;
  return speed.value === 'slow' ? base * 1.5 : speed.value === 'fast' ? base * 0.55 : base;
}

function step(): boolean {
  if (!run || busy.value) return false;
  const next = advanceRun(run);
  if (!next) return false;
  syncHistory();
  if (next.pending) showNotice('小稼提交了审批：请在「现场」页签批准或驳回。');
  return true;
}

function autoStep() {
  if (!playing.value || !run) return;
  const ok = step();
  const current = currentSnapshot(run);
  if (!ok || current.done || current.pending) {
    stop();
    return;
  }
  timer = setTimeout(autoStep, intervalMs());
}

function toggleAuto() {
  if (playing.value) {
    stop();
    userPaused.value = true;
    return;
  }
  if (!run || !canAdvance(run)) return;
  replayIndex.value = null;
  userPaused.value = false;
  playing.value = true;
  autoStep();
}

function stepOnce() {
  stop();
  userPaused.value = false;
  replayIndex.value = null;
  step();
}

async function decide(decision: 'approved' | 'rejected') {
  if (!run || busy.value) return;
  const pending = currentSnapshot(run).pending;
  if (!pending) return;
  busy.value = true;
  let resultNote = '本次不创建任务。';
  try {
    if (decision === 'approved') {
      const dueDate = new Date(Date.now() + 7 * 86400_000).toISOString().slice(0, 10);
      try {
        const created = await createTask({
          title: pending.payload.title,
          taskType: pending.payload.taskType,
          entityType: 'CHANNEL',
          entityId: pending.payload.entityId,
          entityName: pending.payload.entityName,
          metric: pending.payload.metric,
          targetValue: pending.payload.targetValue,
          dueDate,
          owner: '小稼',
          note: pending.payload.note,
        });
        resultNote = `增长任务 #${created.task.id} 已写入增长闭环。`;
      } catch {
        resultNote = '后端暂不可用，任务已在沙盘中记录，未写入增长闭环。';
      }
    }
    decideRun(run, { decision, resultNote });
    syncHistory();
    showNotice(decision === 'approved' ? `已批准：${resultNote}` : '已驳回，小稼会通知子 Agent 回岗。');
    if (canAdvance(run)) {
      userPaused.value = false;
      playing.value = true;
      timer = setTimeout(autoStep, intervalMs());
    }
  } finally {
    busy.value = false;
  }
}

function switchScenario(id: ScenarioId) {
  if (scenarioId.value === id && history.value.length) return;
  scenarioId.value = id;
  router.replace({ query: { ...route.query, scenario: id } });
  newRun();
}

function startReplay() {
  stop();
  replayIndex.value = 0;
}

function backToLive() {
  replayIndex.value = null;
}

function jumpToStage(stageId: string) {
  const index = history.value.map(s => s.stageId).lastIndexOf(stageId);
  if (index < 0) return;
  stop();
  replayIndex.value = index;
}

function exportRun() {
  if (!snapshot.value || !data.value) return;
  const payload = {
    kind: '稼先多智能体协同沙盘演练',
    scenario: { id: scenario.value.id, title: scenario.value.title },
    dataSource: { source: data.value.source, asOf: data.value.asOf, window: data.value.window, metricNote: data.value.metricNote },
    revisions: history.value.length,
    snapshot: snapshot.value,
  };
  const blob = new Blob([JSON.stringify(payload, null, 2)], { type: 'application/json' });
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = `稼先多智能体沙盘-${scenario.value.id.toUpperCase()}-${scenario.value.title}.json`;
  link.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

function selectAgent(id: AgentId) {
  selected.value = id;
  tab.value = 'agent';
}

function enterBuilding(id: AgentId) {
  selected.value = id;
  tab.value = 'agent';
  if (enterTimer) clearTimeout(enterTimer);
  mapRef.value?.focusAgent(id);
  // 镜头平滑推近 220ms 后无缝推门进入室内 2.5D 工位舞台
  enterTimer = setTimeout(() => {
    interiorAgentId.value = id;
    enterTimer = null;
  }, 220);
}

function closeInterior() {
  if (enterTimer) {
    clearTimeout(enterTimer);
    enterTimer = null;
  }
  interiorAgentId.value = null;
  mapRef.value?.resetView();
}

function switchInterior(id: AgentId) {
  selected.value = id;
  interiorAgentId.value = id;
}

function locateFromInterior(id: AgentId) {
  interiorAgentId.value = null;
  selected.value = id;
  follow.value = true;
  mapRef.value?.focusAgent(id);
}

function openEvent(id: string) {
  detailEventId.value = id;
}

watch(
  () => route.query.scenario,
  value => {
    const id = parseScenarioId(value);
    if (id !== scenarioId.value && data.value) {
      scenarioId.value = id;
      newRun();
    }
  },
);

onMounted(async () => {
  try {
    data.value = await loadSandboxDataset();
    newRun();
  } catch (error) {
    loadError.value = error instanceof Error ? error.message : '沙盘数据加载失败';
  }
});

onBeforeUnmount(() => {
  stop();
  if (noticeTimer) clearTimeout(noticeTimer);
  if (enterTimer) clearTimeout(enterTimer);
});

/* ---------------- 派生 ---------------- */

function actorName(id: string): string {
  if (id === 'human') return '运营负责人';
  if (id === 'system') return '运营告警';
  return agentName(id);
}

function recipientsLabel(event: AgentEvent): string {
  if (!event.to.length) return '记录';
  if (event.to.length > 4) return `${event.to.length} 个子 Agent`;
  return event.to.map(actorName).join('、');
}

/** 现场推进时走位动画；回放时直接定位；用户暂停自动演练时冻结在途动画 */
const mapAnimate = computed(() => live.value);

const stageItems = computed(() => {
  const s = snapshot.value;
  const stages = scenario.value.stages;
  const currentIndex = s ? stages.findIndex(stage => stage.id === s.stageId) : -1;
  const reached = new Set(history.value.map(item => item.stageId));
  return stages.map((stage, index) => ({
    ...stage,
    state: s?.done && index <= currentIndex ? 'done' : index < currentIndex ? 'done' : index === currentIndex ? 'active' : 'todo',
    reachable: reached.has(stage.id),
  }));
});

const feed = computed(() => [...(snapshot.value?.timeline ?? [])].reverse());

const metrics = computed(() => {
  const s = snapshot.value;
  const d = data.value;
  if (!s || !d) return [];
  const engagedCount = Object.values(s.agents).filter(a => a.engaged && a.id !== XIAOJIA_ID).length;
  const approvalText = s.pending ? '1' : s.decision === 'approved' ? '已批准' : s.decision === 'rejected' ? '已驳回' : '0';
  const approvalTone = s.pending ? 'warn' : '';

  if (scenarioId.value === 's1') {
    const { alert, riser } = selectS1Cast(d);
    return [
      { label: `告警 · ${alert.name}`, value: formatPct(d.channels[alert.id]!.viewChangePct), tone: 'down' },
      { label: `承接 · ${riser.name}`, value: formatPct(d.channels[riser.id]!.viewChangePct), tone: 'up' },
      { label: '参与子 Agent', value: `${engagedCount}`, tone: '' },
      { label: '待审批', value: approvalText, tone: approvalTone },
    ];
  }
  if (scenarioId.value === 's2') {
    return [
      { label: '源头 · 计算', value: formatPct(d.channels.compute?.viewChangePct ?? 0), tone: 'up' },
      { label: '全站真实内容', value: `${d.totals.realStories} 篇`, tone: '' },
      { label: '接力子 Agent', value: `${engagedCount}`, tone: '' },
      { label: '待审批', value: approvalText, tone: approvalTone },
    ];
  }
  if (scenarioId.value === 's3') {
    return [
      { label: '圆桌席位', value: `${engagedCount}/5`, tone: '' },
      { label: '智驾 · 窗口浏览', value: formatNumber(d.channels.automotive?.late.views ?? 0), tone: '' },
      { label: 'AI研发 · 浏览', value: formatNumber(d.channels['ai-rd']?.late.views ?? 0), tone: '' },
      { label: '待审批', value: approvalText, tone: approvalTone },
    ];
  }
  if (scenarioId.value === 's5') {
    return [
      { label: '举荐 · 交付服务', value: formatNumber(d.channels.delivery?.late.views ?? 0), tone: '' },
      { label: 'AI学习资源库', value: `${d.aiLearning.resources} 项`, tone: 'up' },
      { label: '护航子 Agent', value: `${engagedCount}`, tone: '' },
      { label: '待审批', value: approvalText, tone: approvalTone },
    ];
  }
  if (scenarioId.value === 's6') {
    return [
      { label: '护航 · 半导体', value: formatNumber(d.channels.semiconductor?.late.views ?? 0), tone: '' },
      { label: '风控状态', value: s.decision === 'approved' ? '安全放行' : s.pending ? '待拍板' : '熔断核查', tone: s.pending ? 'warn' : '' },
      { label: '联审子 Agent', value: `${engagedCount}`, tone: '' },
      { label: '待审批', value: approvalText, tone: approvalTone },
    ];
  }
  if (scenarioId.value === 's7') {
    return [
      { label: '全站累计 PV', value: formatNumber(d.totals.pv), tone: 'up' },
      { label: '全站累计 UV', value: formatNumber(d.totals.uv), tone: '' },
      { label: '复盘街区代表', value: `${engagedCount}/5`, tone: '' },
      { label: '待审批', value: approvalText, tone: approvalTone },
    ];
  }
  const reported = new Set(s.timeline.filter(e => e.kind === 'report').map(e => e.from)).size;
  const { rising, falling } = rankChannels(d);
  return [
    { label: '已汇报', value: `${reported}/${CHANNEL_AGENTS.length}`, tone: '' },
    { label: `上升最快 · ${agentName(rising[0]!)}`, value: formatPct(d.channels[rising[0]!]!.viewChangePct), tone: 'up' },
    { label: `下滑最多 · ${agentName(falling[0]!)}`, value: formatPct(d.channels[falling[0]!]!.viewChangePct), tone: 'down' },
    { label: '统计窗口', value: windowLabel(d.window.late), tone: '' },
  ];
});

const selectedState = computed(() => (selected.value && snapshot.value ? snapshot.value.agents[selected.value] : undefined));
const selectedProfile = computed(() => (selected.value ? agentProfile(selected.value) : undefined));
const selectedMemory = computed(() => {
  const s = snapshot.value;
  const state = selectedState.value;
  if (!s || !state) return [];
  const ids = new Set(state.memory);
  return s.timeline.filter(event => ids.has(event.id)).slice(-6).reverse();
});
const selectedStat = computed(() => (selected.value && data.value ? data.value.channels[selected.value] : undefined));

const evidenceList = computed(() => {
  const seen = new Set<string>();
  const list: { label: string; value: string; href?: string; note?: string; from: string }[] = [];
  for (const event of snapshot.value?.timeline ?? []) {
    for (const ref of event.evidence) {
      const key = `${ref.label}|${ref.value}`;
      if (seen.has(key)) continue;
      seen.add(key);
      list.push({ ...ref, from: actorName(String(event.from)) });
    }
  }
  return list;
});

const detailEvent = computed(() => snapshot.value?.timeline.find(event => event.id === detailEventId.value) ?? null);
const detailDownstream = computed(() =>
  detailEvent.value && snapshot.value ? downstreamOf(snapshot.value.timeline, detailEvent.value.id) : [],
);
const detailParents = computed(() => {
  const event = detailEvent.value;
  if (!event || !snapshot.value) return [];
  return snapshot.value.timeline.filter(item => event.parentEventIds.includes(item.id));
});
const detailSenderState = computed(() => {
  const event = detailEvent.value;
  if (!event || !snapshot.value) return undefined;
  return snapshot.value.agents[String(event.from)];
});
const detailOpen = computed({
  get: () => detailEvent.value !== null,
  set: value => {
    if (!value) detailEventId.value = null;
  },
});

const canStep = computed(() => history.value.length > 0 && live.value && !busy.value && !!snapshot.value && !snapshot.value.done && !snapshot.value.pending);
const showPending = computed(() => !!snapshot.value?.pending && live.value);
const isLink = (href?: string) => !!href && href.startsWith('/');

const LEGEND = [
  { style: 'dispatch', label: '派单 / 广播 / 下发', color: '#2563eb' },
  { style: 'consult', label: '子 Agent 互相咨询（虚线，抄送小稼）', color: '#9333ea' },
  { style: 'handoff', label: '跨街区乘红色环形小火车', color: '#dc2626' },
  { style: 'report', label: '汇报 / 回执', color: '#16a34a' },
  { style: 'approval', label: 'VIP 岛人工审批', color: '#d97706' },
] as const;

function kindTone(event: AgentEvent): string {
  return linkStyleOf(event.kind) ?? (event.kind === 'alert' ? 'alert' : 'note');
}
</script>

<template>
  <section class="sandbox-page" data-testid="agent-sandbox-view">
    <header class="sb-hero">
      <div class="sb-hero-copy">
        <span class="sb-kicker">{{ scenario.eyebrow }}</span>
        <h1>{{ scenario.title }}</h1>
        <p>{{ scenario.intro }}</p>
        <div class="sb-switch" role="tablist" aria-label="演示场景">
          <button
            v-for="item in SCENARIO_TABS"
            :key="item.id"
            type="button"
            role="tab"
            :aria-selected="scenarioId === item.id"
            :class="{ active: scenarioId === item.id }"
            :data-testid="`sb-scenario-${item.id}`"
            @click="switchScenario(item.id)"
          >{{ item.shortLabel }}</button>
        </div>
      </div>
      <div class="sb-metrics">
        <div v-for="metric in metrics" :key="metric.label" class="sb-metric" :class="metric.tone">
          <span>{{ metric.label }}</span>
          <strong>{{ metric.value }}</strong>
        </div>
      </div>
    </header>

    <div v-if="loadError" class="sb-error">{{ loadError }}</div>

    <div v-else class="sb-workspace">
      <section class="sb-world">
        <div class="sb-map-head">
          <div>
            <span class="sb-live-dot" :class="{ replay: !live }" />
            <b>{{ snapshot?.headline ?? '加载沙盘数据…' }}</b>
            <small>
              {{ live ? '现场' : '回放（只读）' }} · v{{ snapshot?.revision ?? 0 }} · 离线剧本 · 真实数据
              <template v-if="data">（{{ data.asOf }} OpenGauss 快照）</template>
            </small>
          </div>
          <div class="sb-map-tools">
            <button
              type="button"
              class="sb-theme-btn active"
              data-testid="sb-multi-device-btn"
              title="Mac 总控 + iPhone（半导体）+ Android（计算）三端真机实时协同"
              @click="multiDeviceOpen = true"
            >📱 三端联机</button>
            <button
              type="button"
              class="sb-theme-btn"
              :class="{ active: spotlightOn }"
              data-testid="sb-spotlight-toggle"
              :aria-pressed="spotlightOn"
              title="聚焦有效协作区域，柔化非活跃背景"
              @click="spotlightOn = !spotlightOn"
            >{{ spotlightOn ? '🔦 聚光灯' : '🗺️ 全景' }}</button>
            <button
              type="button"
              class="sb-theme-btn"
              data-testid="sb-theme-toggle"
              @click="mapTheme = mapTheme === 'day' ? 'dusk' : 'day'"
            >{{ mapTheme === 'day' ? '🌆 黄昏' : '☀️ 白天' }}</button>
            <button type="button" aria-label="缩小" @click="mapRef?.zoomBy(-1)">−</button>
            <button type="button" aria-label="放大" @click="mapRef?.zoomBy(1)">＋</button>
            <button type="button" @click="follow = false; selected = XIAOJIA_ID; mapRef?.resetView()">总览</button>
          </div>
        </div>
        <div class="sb-map">
          <CampusMap
            v-if="snapshot"
            ref="mapRef"
            :snapshot="snapshot"
            :selected="selected"
            :theme="mapTheme"
            :spotlight="spotlightOn"
            :follow="follow"
            :paused="userPaused"
            :animate="mapAnimate"
            @select="enterBuilding"
            @open-event="openEvent"
          />
          <BuildingInteriorStage
            v-if="snapshot && interiorAgentId"
            :agent-id="interiorAgentId"
            :snapshot="snapshot"
            :dataset="data"
            :theme="mapTheme"
            :paused="userPaused"
            @close="closeInterior"
            @switch="switchInterior"
            @locate="locateFromInterior"
            @open-event="openEvent"
          />
        </div>
        <div class="sb-transport">
          <button type="button" class="primary" :disabled="!canStep && !playing" data-testid="sb-auto" @click="toggleAuto">{{ playing ? '❚❚ 暂停' : '▶ 自动演练' }}</button>
          <button type="button" :disabled="!canStep || playing" data-testid="sb-step" @click="stepOnce">推进一步</button>
          <button type="button" :disabled="history.length < 2" @click="startReplay">回放</button>
          <button type="button" @click="newRun">重新演练</button>
          <button type="button" :disabled="!snapshot" @click="exportRun">导出演练</button>
          <label class="sb-speed">节奏
            <select v-model="speed">
              <option value="slow">慢</option>
              <option value="normal">标准</option>
              <option value="fast">快</option>
            </select>
          </label>
          <span class="sb-tick">演练拍 {{ snapshot?.tick ?? 0 }}</span>
        </div>
        <div v-if="!live" class="sb-replay">
          <label>回放位置
            <input v-model.number="replayIndex" type="range" min="0" :max="Math.max(0, history.length - 1)" />
          </label>
          <span>{{ (replayIndex ?? 0) + 1 }}/{{ history.length }}</span>
          <button type="button" @click="backToLive">返回现场</button>
        </div>
        <ol class="sb-flow">
          <li v-for="stage in stageItems" :key="stage.id" :class="stage.state">
            <button v-if="stage.reachable" type="button" @click="jumpToStage(stage.id)">{{ stage.label }}</button>
            <span v-else>{{ stage.label }}</span>
          </li>
        </ol>
        <p class="sb-caption">园区站位与走动是教学呈现；消息内容中的数字均来自真实快照。点击气泡、消息或 Agent 查看依据与因果链。</p>
      </section>

      <aside class="sb-aside">
        <nav class="sb-tabs">
          <button type="button" :aria-pressed="tab === 'scene'" @click="tab = 'scene'">现场</button>
          <button type="button" :aria-pressed="tab === 'agent'" @click="tab = 'agent'">Agent</button>
          <button type="button" :aria-pressed="tab === 'evidence'" @click="tab = 'evidence'">依据</button>
        </nav>

        <section v-if="tab === 'scene'" class="sb-panel">
          <div class="sb-decision">
            <span class="sb-status">{{ scenario.stages.find(s => s.id === snapshot?.stageId)?.label ?? '准备' }}</span>
            <h2>{{ snapshot?.headline }}</h2>
            <p>{{ snapshot?.note }}</p>
            <button v-if="snapshot?.done && scenarioId === 's4'" type="button" class="primary sb-continue" @click="switchScenario('s1')">继续：联合诊断 →</button>
          </div>

          <div v-if="showPending && snapshot?.pending" class="sb-approval" data-testid="sb-approval">
            <div class="sb-approval-head">
              <XiaoJiaAvatar :size="34" :animated="false" />
              <div>
                <strong>{{ snapshot.pending.title }}</strong>
                <small>小稼提交 · 写操作需运营负责人审批</small>
              </div>
            </div>
            <p>{{ snapshot.pending.summary }}</p>
            <dl>
              <dt>任务</dt><dd>{{ snapshot.pending.payload.title }}</dd>
              <dt>对象</dt><dd>{{ snapshot.pending.payload.entityName }} 频道（ID {{ snapshot.pending.payload.entityId }}）</dd>
              <dt>目标</dt><dd>窗口浏览恢复到 {{ formatNumber(snapshot.pending.payload.targetValue) }}</dd>
            </dl>
            <div class="sb-approval-actions">
              <button type="button" class="primary" :disabled="busy" data-testid="sb-approve" @click="decide('approved')">{{ busy ? '处理中…' : '批准并创建任务' }}</button>
              <button type="button" :disabled="busy" data-testid="sb-reject" @click="decide('rejected')">驳回</button>
            </div>
          </div>

          <h3>现场消息 <small>点击查看依据与因果链</small></h3>
          <div class="sb-feed">
            <button
              v-for="event in feed"
              :key="event.id"
              type="button"
              class="sb-message"
              :class="[kindTone(event), { fresh: snapshot?.beatEventIds.includes(event.id) }]"
              @click="openEvent(event.id)"
            >
              <span class="sb-message-head">
                <AgentBadge v-if="agentProfile(String(event.from)) && event.from !== XIAOJIA_ID" :agent-id="String(event.from)" :size="18" />
                <strong>{{ actorName(String(event.from)) }} → {{ recipientsLabel(event) }}</strong>
                <em>{{ EVENT_KIND_LABELS[event.kind] }}</em>
              </span>
              <span class="sb-message-text">{{ event.text }}</span>
              <small v-if="event.cc.length">抄送 {{ event.cc.map(actorName).join('、') }}</small>
            </button>
            <p v-if="!feed.length" class="sb-empty">点击「自动演练」或「推进一步」开始。</p>
          </div>
        </section>

        <section v-else-if="tab === 'agent'" class="sb-panel">
          <label class="sb-select">Agent
            <select v-model="selected">
              <option :value="XIAOJIA_ID">小稼（总 Agent）</option>
              <option v-for="agent in CHANNEL_AGENTS" :key="agent.id" :value="agent.id">{{ agent.name }}</option>
            </select>
          </label>
          <div v-if="selectedProfile && selectedState" class="sb-agent-card">
            <div class="sb-agent-id">
              <XiaoJiaAvatar v-if="selectedProfile.id === XIAOJIA_ID" :size="64" />
              <AgentBadge v-else :agent-id="selectedProfile.id" :size="68" ring :animated="selectedState.engaged || !!selectedProfile.spriteUrl" />
              <div>
                <h2>{{ selectedProfile.name }}</h2>
                <small>
                  <template v-if="selectedProfile.role === 'orchestrator'">总 Agent · 练秋湖蛋形穹顶</template>
                  <template v-else>{{ districtOf(selectedProfile.id)?.lianqiuZone }} · {{ selectedProfile.mascotTitle }}</template>
                </small>
                <span class="sb-agent-status" :data-status="selectedState.status">{{ AGENT_STATUS_LABELS[selectedState.status] }}</span>
              </div>
            </div>
            <dl>
              <dt>职责</dt><dd>{{ selectedProfile.duty }}</dd>
              <dt>目标</dt><dd>{{ selectedState.goal }}</dd>
              <dt>当前计划</dt><dd>{{ selectedState.plan }}</dd>
              <dt>为什么行动</dt><dd>{{ selectedState.why }}</dd>
              <dt>数据范围</dt>
              <dd>{{ selectedProfile.role === 'orchestrator' ? '全部频道、运营大盘与告警' : `只读「${selectedProfile.name}」频道数据` }}</dd>
              <template v-if="selectedStat">
                <dt>本频道快照</dt>
                <dd>{{ selectedStat.posts }} 篇 · {{ formatNumber(selectedStat.views) }} 浏览 · {{ formatNumber(selectedStat.likes) }} 赞 · {{ formatNumber(selectedStat.replies) }} 评；窗口浏览 {{ formatPct(selectedStat.viewChangePct) }}</dd>
              </template>
            </dl>
            <button type="button" class="sb-follow" @click="follow = !follow">{{ follow ? '停止跟随' : '在地图上跟随' }}</button>
            <h3>最近消息</h3>
            <button v-for="event in selectedMemory" :key="event.id" type="button" class="sb-message" :class="kindTone(event)" @click="openEvent(event.id)">
              <span class="sb-message-head">
                <strong>{{ actorName(String(event.from)) }} → {{ recipientsLabel(event) }}</strong>
                <em>{{ EVENT_KIND_LABELS[event.kind] }}</em>
              </span>
              <span class="sb-message-text">{{ event.text }}</span>
            </button>
            <p v-if="!selectedMemory.length" class="sb-empty">本场景中还没有与它相关的消息。</p>
          </div>
        </section>

        <section v-else class="sb-panel">
          <div v-if="data" class="sb-source">
            <strong>数据口径</strong>
            <p>{{ data.source }}。{{ data.metricNote }}。</p>
            <p>前窗口 {{ windowLabel(data.window.early) }}，后窗口 {{ windowLabel(data.window.late) }}；快照日期 {{ data.asOf }}。</p>
          </div>
          <h3>本场景引用的证据</h3>
          <article v-for="item in evidenceList" :key="item.label + item.value" class="sb-evidence">
            <span>{{ item.label }} <small>· {{ item.from }}</small></span>
            <RouterLink v-if="isLink(item.href)" :to="item.href!">{{ item.value }} ↗</RouterLink>
            <strong v-else>{{ item.value }}</strong>
            <small v-if="item.note">{{ item.note }}</small>
          </article>
          <p v-if="!evidenceList.length" class="sb-empty">演练开始后，子 Agent 引用的帖子与指标会出现在这里。</p>
        </section>
      </aside>
    </div>

    <section v-if="!loadError" class="sb-bottom">
      <article>
        <div class="sb-section-head"><h2>协同产出</h2><span>{{ snapshot?.outputs.length ? '已生成' : '等待生成' }}</span></div>
        <div v-for="output in snapshot?.outputs ?? []" :key="output.title" class="sb-output">
          <strong>{{ output.title }}</strong>
          <ul>
            <li v-for="(item, index) in output.items" :key="index">
              <AgentBadge v-if="item.owner && item.owner !== XIAOJIA_ID" :agent-id="item.owner" :size="18" />
              <b>{{ item.label }}</b>
              <span>{{ item.detail }}</span>
            </li>
          </ul>
        </div>
        <p v-if="!snapshot?.outputs.length" class="sb-empty">{{ scenarioId === 's1' ? '小稼仲裁后会在这里生成联合行动方案。' : '小稼汇总后会在这里生成 3 分钟晨报。' }}</p>
      </article>
      <article>
        <div class="sb-section-head"><h2>治理规则与图例</h2></div>
        <ul class="sb-rules">
          <li v-for="rule in GOVERNANCE_RULES" :key="rule">{{ rule }}</li>
        </ul>
        <div class="sb-legend">
          <span v-for="item in LEGEND" :key="item.style" :class="item.style"><i :style="{ background: item.color }" />{{ item.label }}</span>
        </div>
      </article>
    </section>

    <el-dialog v-model="detailOpen" width="640px" :title="detailEvent ? `${EVENT_KIND_LABELS[detailEvent.kind]} · ${detailEvent.topic}` : ''" append-to-body>
      <template v-if="detailEvent">
        <p class="sb-detail-route">
          {{ actorName(String(detailEvent.from)) }} → {{ detailEvent.to.map(actorName).join('、') || '记录' }}
          <template v-if="detailEvent.cc.length"> · 抄送 {{ detailEvent.cc.map(actorName).join('、') }}</template>
          · 事件 {{ detailEvent.id }} · 第 {{ detailEvent.tick }} 拍
        </p>
        <blockquote class="sb-detail-text">{{ detailEvent.text }}</blockquote>
        <h4>为什么这样行动</h4>
        <p>{{ detailEvent.why ?? detailSenderState?.why ?? '按剧本推进。' }}</p>
        <p v-if="detailSenderState"><small>发送方目标：{{ detailSenderState.goal }}</small></p>
        <template v-if="detailEvent.evidence.length">
          <h4>引用的证据</h4>
          <ul class="sb-detail-list">
            <li v-for="ref in detailEvent.evidence" :key="ref.label + ref.value">
              {{ ref.label }}：
              <RouterLink v-if="isLink(ref.href)" :to="ref.href!" @click="detailEventId = null">{{ ref.value }} ↗</RouterLink>
              <strong v-else>{{ ref.value }}</strong>
              <small v-if="ref.note">（{{ ref.note }}）</small>
            </li>
          </ul>
        </template>
        <template v-if="detailParents.length">
          <h4>由哪些消息触发</h4>
          <ul class="sb-detail-list">
            <li v-for="item in detailParents" :key="item.id"><button type="button" class="sb-link" @click="openEvent(item.id)">{{ actorName(String(item.from)) }} → {{ recipientsLabel(item) }} · {{ item.topic }}</button></li>
          </ul>
        </template>
        <h4>后续关联消息</h4>
        <ol v-if="detailDownstream.length" class="sb-detail-list">
          <li v-for="item in detailDownstream" :key="item.id"><button type="button" class="sb-link" @click="openEvent(item.id)">{{ actorName(String(item.from)) }} → {{ recipientsLabel(item) }} · {{ item.topic }}</button></li>
        </ol>
        <p v-else>当前没有已记录的后续消息。</p>
      </template>
    </el-dialog>

    <MultiDeviceModal
      v-model="multiDeviceOpen"
      :dataset="data"
      @highlight-agent="id => { selected = id; }"
      @sync-participants="p => { liveOverlay = p; }"
    />

    <div v-if="notice" class="sb-notice" role="status" aria-live="polite">{{ notice }}</div>
  </section>
</template>

<style scoped>
.sandbox-page { display: grid; gap: 16px; color: #1e293b; }
.sb-hero {
  display: flex; justify-content: space-between; align-items: center; gap: 18px; flex-wrap: wrap;
  padding: 18px 22px; border-radius: 22px;
  background: linear-gradient(145deg, rgba(255, 255, 255, 0.94), rgba(235, 246, 255, 0.9));
  border: 1px solid rgba(0, 122, 255, 0.18);
}
.sb-hero-copy { max-width: 640px; }
.sb-kicker { display: inline-block; font-size: 11.5px; font-weight: 700; color: #0051d5; background: rgba(0, 122, 255, 0.1); padding: 3px 10px; border-radius: 999px; }
.sb-hero h1 { margin: 8px 0 6px; font-size: 22px; color: #0f172a; }
.sb-hero p { margin: 0; font-size: 13.5px; line-height: 1.7; color: #475569; }
.sb-switch { display: inline-flex; gap: 4px; margin-top: 12px; padding: 4px; border-radius: 999px; background: rgba(15, 23, 42, 0.06); }
.sb-switch button { border: 0; background: transparent; padding: 7px 14px; border-radius: 999px; font-size: 12.5px; font-weight: 650; color: #475569; cursor: pointer; }
.sb-switch button.active { background: #fff; color: #0051d5; box-shadow: 0 2px 8px rgba(15, 23, 42, 0.1); }
.sb-metrics { display: flex; gap: 8px; flex-wrap: wrap; }
.sb-metric { min-width: 110px; padding: 10px 14px; border-radius: 14px; background: #fff; border: 1px solid rgba(15, 23, 42, 0.08); }
.sb-metric span { display: block; font-size: 11.5px; color: #64748b; }
.sb-metric strong { display: block; margin-top: 3px; font-size: 20px; color: #0f172a; font-variant-numeric: tabular-nums; }
.sb-metric.down strong { color: #dc2626; }
.sb-metric.up strong { color: #16a34a; }
.sb-metric.warn strong { color: #c08a00; }
.sb-error { padding: 16px; border-radius: 14px; background: #fef2f2; color: #b91c1c; }

.sb-workspace { display: grid; grid-template-columns: minmax(0, 1fr) 360px; gap: 16px; align-items: start; }
.sb-world, .sb-aside, .sb-bottom article {
  background: rgba(255, 255, 255, 0.96); border: 1px solid rgba(15, 23, 42, 0.08); border-radius: 18px;
  box-shadow: 0 8px 24px rgba(15, 23, 42, 0.05); overflow: hidden;
}
.sb-map-head { display: flex; align-items: center; justify-content: space-between; gap: 10px; padding: 12px 16px; }
.sb-map-head b { font-size: 14.5px; }
.sb-map-head small { display: block; margin: 3px 0 0 16px; font-size: 11.5px; color: #64748b; }
.sb-live-dot { display: inline-block; width: 8px; height: 8px; margin-right: 8px; border-radius: 50%; background: #22c55e; box-shadow: 0 0 0 3px rgba(34, 197, 94, 0.2); }
.sb-live-dot.replay { background: #f59e0b; box-shadow: 0 0 0 3px rgba(245, 158, 11, 0.2); }
.sb-map-tools { display: flex; gap: 6px; }
.sb-map { position: relative; width: 100%; aspect-ratio: 16 / 9; max-height: 620px; border-top: 1px solid rgba(15, 23, 42, 0.06); border-bottom: 1px solid rgba(15, 23, 42, 0.06); overflow: hidden; }
.sb-transport { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; padding: 12px 14px; }
.sandbox-page button:not(.sb-message):not(.sb-link):not([role='tab']) {
  border: 1px solid rgba(15, 23, 42, 0.12); border-radius: 10px; background: #fff; color: #1e293b;
  padding: 7px 12px; font-size: 12.5px; font-weight: 650; cursor: pointer;
}
.sandbox-page button.primary { background: #0a6cff; color: #fff; border-color: #0a6cff; }
.sandbox-page button.sb-theme-btn.active { background: #fff7ed; color: #c2410c; border-color: rgba(234, 88, 12, 0.42); }
.sandbox-page button:disabled { opacity: 0.45; cursor: default; }
.sb-speed { display: inline-flex; align-items: center; gap: 6px; font-size: 12px; color: #475569; }
.sb-speed select { border: 1px solid rgba(15, 23, 42, 0.12); border-radius: 8px; padding: 4px 6px; font-size: 12px; }
.sb-tick { margin-left: auto; font-size: 11.5px; color: #64748b; }
.sb-replay { display: flex; align-items: center; gap: 12px; padding: 8px 16px; background: #fff7e6; font-size: 12px; }
.sb-replay label { display: flex; align-items: center; gap: 8px; flex: 1; }
.sb-replay input { flex: 1; }
.sb-flow { display: flex; gap: 6px; list-style: none; padding: 4px 16px 10px; margin: 0; overflow-x: auto; font-size: 12px; }
.sb-flow li { white-space: nowrap; padding: 6px 11px; border-radius: 9px; background: #f1f5f9; color: #94a3b8; }
.sb-flow li.done { background: #e8f5ee; color: #15803d; }
.sb-flow li.active { background: #dbeafe; color: #1d4ed8; font-weight: 700; }
.sb-flow li button { border: 0 !important; background: transparent !important; padding: 0 !important; color: inherit !important; font: inherit; cursor: pointer; }
.sb-caption { margin: 0; padding: 0 16px 12px; font-size: 11.5px; color: #94a3b8; }

.sb-tabs { display: flex; gap: 6px; padding: 10px; border-bottom: 1px solid rgba(15, 23, 42, 0.06); }
.sb-tabs button { flex: 1; border: 0 !important; background: transparent !important; }
.sb-tabs button[aria-pressed='true'] { background: #e8f0ff !important; color: #0051d5 !important; }
.sb-panel { padding: 14px; max-height: 760px; overflow: auto; }
.sb-panel h3 { margin: 16px 0 8px; font-size: 13.5px; }
.sb-panel h3 small { font-weight: 400; color: #94a3b8; font-size: 11px; }
.sb-decision { padding: 13px 14px; border-radius: 14px; background: #f1f6ff; }
.sb-decision h2 { margin: 6px 0; font-size: 15px; }
.sb-decision p { margin: 0; font-size: 12.5px; line-height: 1.7; color: #475569; }
.sb-status { display: inline-block; padding: 2px 8px; border-radius: 6px; background: #dbeafe; color: #1d4ed8; font-size: 11px; font-weight: 700; }
.sb-continue { margin-top: 10px; }
.sb-approval { margin-top: 12px; padding: 13px 14px; border-radius: 14px; background: #fffaeb; border: 1px solid rgba(202, 138, 4, 0.35); }
.sb-approval-head { display: flex; align-items: center; gap: 10px; }
.sb-approval-head strong { display: block; font-size: 14px; }
.sb-approval-head small { font-size: 11.5px; color: #a16207; }
.sb-approval p { font-size: 12.5px; line-height: 1.7; color: #475569; margin: 8px 0; }
.sb-approval dl { display: grid; grid-template-columns: 44px 1fr; gap: 4px 8px; margin: 0 0 10px; font-size: 12px; }
.sb-approval dt { color: #a16207; font-weight: 700; }
.sb-approval dd { margin: 0; color: #334155; }
.sb-approval-actions { display: flex; gap: 8px; }
.sb-feed { display: grid; gap: 7px; }
.sb-message {
  display: grid; gap: 4px; width: 100%; text-align: left; padding: 9px 11px; border-radius: 11px;
  border: 1px solid rgba(15, 23, 42, 0.08); border-left: 3px solid #cbd5e1; background: #fff; cursor: pointer; font: inherit;
}
.sb-message:hover { background: #f8fafc; }
.sb-message.fresh { box-shadow: 0 0 0 2px rgba(10, 108, 255, 0.14); }
.sb-message.dispatch { border-left-color: #2563eb; }
.sb-message.consult { border-left-color: #7c3aed; }
.sb-message.report { border-left-color: #16a34a; }
.sb-message.approval { border-left-color: #c08a00; }
.sb-message.alert { border-left-color: #dc2626; }
.sb-message-head { display: flex; align-items: center; gap: 6px; font-size: 11.5px; }
.sb-message-head strong { color: #1e293b; }
.sb-message-head em { margin-left: auto; font-style: normal; color: #64748b; font-size: 11px; }
.sb-message-text { font-size: 12.5px; line-height: 1.65; color: #334155; }
.sb-message small { font-size: 10.5px; color: #7c3aed; }
.sb-empty { font-size: 12px; color: #94a3b8; }
.sb-select { display: grid; gap: 6px; font-size: 12px; color: #475569; }
.sb-select select { padding: 7px 9px; border: 1px solid rgba(15, 23, 42, 0.12); border-radius: 9px; font-size: 13px; }
.sb-agent-card { margin-top: 12px; }
.sb-agent-id { display: flex; align-items: center; gap: 12px; }
.sb-agent-id h2 { margin: 0; font-size: 17px; }
.sb-agent-id small { display: block; color: #64748b; font-size: 11.5px; margin-top: 2px; }
.sb-agent-status { display: inline-block; margin-top: 6px; padding: 2px 8px; border-radius: 999px; background: #f1f5f9; font-size: 11px; font-weight: 700; color: #475569; }
.sb-agent-status[data-status='talking'], .sb-agent-status[data-status='working'] { background: #dbeafe; color: #1d4ed8; }
.sb-agent-status[data-status='waiting'] { background: #fef3c7; color: #a16207; }
.sb-agent-status[data-status='done'] { background: #dcfce7; color: #15803d; }
.sb-agent-card dl { margin: 12px 0; }
.sb-agent-card dt { margin-top: 10px; font-size: 11px; font-weight: 700; color: #0051d5; }
.sb-agent-card dd { margin: 3px 0 0; font-size: 12.5px; line-height: 1.7; color: #334155; }
.sb-follow { width: 100%; }
.sb-source { padding: 12px; border-radius: 12px; background: #f8fafc; font-size: 12px; }
.sb-source p { margin: 6px 0 0; line-height: 1.7; color: #475569; }
.sb-evidence { display: grid; gap: 3px; padding: 10px 0; border-bottom: 1px solid rgba(15, 23, 42, 0.06); font-size: 12.5px; }
.sb-evidence span { color: #475569; font-size: 11.5px; }
.sb-evidence a { color: #0a6cff; text-decoration: none; font-weight: 650; }
.sb-evidence small { color: #94a3b8; font-size: 11px; }

.sb-bottom { display: grid; grid-template-columns: 1.2fr 1fr; gap: 16px; }
.sb-bottom article { padding: 16px 20px; }
.sb-section-head { display: flex; align-items: center; gap: 10px; }
.sb-section-head h2 { margin: 0; flex: 1; font-size: 15px; }
.sb-section-head span { font-size: 12px; color: #64748b; }
.sb-output { margin-top: 12px; }
.sb-output strong { font-size: 13.5px; }
.sb-output ul { list-style: none; padding: 0; margin: 8px 0 0; display: grid; gap: 7px; }
.sb-output li { display: flex; align-items: center; gap: 8px; font-size: 12.5px; padding: 8px 10px; border-radius: 10px; background: #f8fafc; }
.sb-output li b { color: #0051d5; white-space: nowrap; }
.sb-rules { margin: 10px 0; padding-left: 18px; font-size: 12.5px; line-height: 1.9; color: #334155; }
.sb-legend { display: flex; flex-wrap: wrap; gap: 8px 14px; font-size: 12px; color: #475569; }
.sb-legend i { display: inline-block; width: 18px; height: 3px; margin-right: 6px; vertical-align: middle; border-radius: 2px; }
.sb-legend .consult i { background: repeating-linear-gradient(90deg, #7c3aed 0 5px, transparent 5px 8px) !important; }

.sb-detail-route { margin: 0; font-size: 12.5px; color: #64748b; }
.sb-detail-text { margin: 10px 0; padding: 10px 12px; border-left: 3px solid #0a6cff; background: #f8fafc; font-size: 13.5px; line-height: 1.8; color: #0f172a; }
.sb-detail-list { padding-left: 18px; font-size: 12.5px; line-height: 1.9; }
.sb-link { border: 0; background: transparent; color: #0a6cff; cursor: pointer; padding: 0; font: inherit; text-align: left; }
.sb-notice {
  position: fixed; left: 50%; bottom: 24px; z-index: 50; transform: translateX(-50%);
  padding: 11px 18px; border-radius: 12px; background: #0f172a; color: #fff; font-size: 13px; box-shadow: 0 10px 30px rgba(15, 23, 42, 0.3);
}

@media (max-width: 1180px) {
  .sb-workspace { grid-template-columns: minmax(0, 1fr) 300px; }
  .sb-map { height: clamp(380px, calc(100vh - 360px), 500px); }
}
@media (max-width: 860px) {
  .sb-workspace, .sb-bottom { grid-template-columns: 1fr; }
  .sb-map { height: 420px; }
}
</style>
