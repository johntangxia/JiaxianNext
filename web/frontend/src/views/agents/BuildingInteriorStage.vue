<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue';
import { RouterLink } from 'vue-router';
import {
  ALL_AGENTS,
  CHANNEL_AGENTS,
  XIAOJIA_ID,
  agentName,
  agentProfile,
  agentsInDistrict,
  districtOf,
  type AgentId,
} from '../../agents/roster';
import {
  AGENT_STATUS_LABELS,
  EVENT_KIND_LABELS,
  type AgentEvent,
  type SandboxSnapshot,
} from '../../agents/protocol';
import { formatNumber, formatPct, postHref, shortTitle, type SandboxDataset } from '../../agents/sandboxData';
import AgentBadge from './AgentBadge.vue';
import XiaoJiaAvatar from '../../components/assistant/XiaoJiaAvatar.vue';

const props = defineProps<{
  agentId: AgentId;
  snapshot: SandboxSnapshot;
  dataset: SandboxDataset | null;
  theme: 'day' | 'dusk';
  paused: boolean;
}>();

const emit = defineEmits<{
  (e: 'close'): void;
  (e: 'switch', id: AgentId): void;
  (e: 'locate', id: AgentId): void;
  (e: 'open-event', eventId: string): void;
}>();

const profile = computed(() => agentProfile(props.agentId)!);
const state = computed(() => props.snapshot.agents[props.agentId]);
const isXiaoJia = computed(() => props.agentId === XIAOJIA_ID);
const district = computed(() => (isXiaoJia.value ? null : districtOf(props.agentId)));
const stat = computed(() => (props.dataset ? props.dataset.channels[props.agentId] : undefined));
const topPost = computed(() => stat.value?.lateTopPosts[0] ?? stat.value?.topPosts[0]);

const interiorBgUrl = computed(() => {
  if (isXiaoJia.value) return '/agent-sandbox/interiors/hub.webp';
  return `/agent-sandbox/interiors/${district.value?.id ?? 'ict'}.webp`;
});

const siblings = computed(() => {
  if (isXiaoJia.value) return ALL_AGENTS.map(a => a.id);
  const d = district.value;
  return d ? agentsInDistrict(d.id).map(a => a.id) : CHANNEL_AGENTS.map(a => a.id);
});

const siblingIndex = computed(() => siblings.value.indexOf(props.agentId));
const prevSibling = computed(() => {
  const list = siblings.value;
  if (list.length <= 1) return null;
  return list[(siblingIndex.value - 1 + list.length) % list.length]!;
});
const nextSibling = computed(() => {
  const list = siblings.value;
  if (list.length <= 1) return null;
  return list[(siblingIndex.value + 1) % list.length]!;
});

const isAway = computed(() => {
  const loc = state.value?.location;
  return Boolean(loc && loc.kind !== 'home' && !isXiaoJia.value);
});

const awayLabel = computed(() => {
  const loc = state.value?.location;
  if (!loc || loc.kind === 'home') return '';
  if (loc.kind === 'plaza') return '湖心蛋形穹顶';
  return `${agentName(loc.target)} 频道楼`;
});

const recentEvents = computed<AgentEvent[]>(() => {
  const ids = new Set(state.value?.memory ?? []);
  return props.snapshot.timeline.filter(e => ids.has(e.id)).slice(-3).reverse();
});

const liveReportText = ref('');
const liveCheckInActive = ref(false);
let checkInTimer: ReturnType<typeof setTimeout> | null = null;

function clearCheckIn() {
  if (checkInTimer) {
    clearTimeout(checkInTimer);
    checkInTimer = null;
  }
  liveCheckInActive.value = false;
  liveReportText.value = '';
}

watch(() => props.agentId, clearCheckIn);

function triggerLiveReport() {
  if (checkInTimer) clearTimeout(checkInTimer);
  liveCheckInActive.value = true;
  if (isXiaoJia.value) {
    const activeCount = Object.values(props.snapshot.agents).filter(a => a.engaged && a.id !== XIAOJIA_ID).length;
    const totalPv = props.dataset ? formatNumber(props.dataset.totals.pv) : '—';
    const totalUv = props.dataset ? formatNumber(props.dataset.totals.uv) : '—';
    liveReportText.value = `总控中枢实时汇报：全站累计 PV ${totalPv} / UV ${totalUv}，当前有 ${activeCount} 个频道子 Agent 正在协同，一切链路可审计、可追溯！`;
  } else if (stat.value) {
    const s = stat.value;
    const trend = s.viewChangePct >= 0 ? `上升 ${s.viewChangePct.toFixed(1)}%` : `下降 ${Math.abs(s.viewChangePct).toFixed(1)}%`;
    const postBit = topPost.value ? `；头号热帖《${shortTitle(topPost.value.title, 16)}》${formatNumber(topPost.value.views)} 浏览` : '';
    liveReportText.value = `「${profile.value.name}」现场自查：近 4 天发文 ${s.late.posts} 篇，窗口浏览 ${formatNumber(s.late.views)}（环比${trend}）${postBit}。`;
  } else if (props.agentId === 'ai-learning' && props.dataset) {
    liveReportText.value = `「AI学习」现场汇报：当前运营 ${props.dataset.aiLearning.topics} 大专题与 ${props.dataset.aiLearning.resources} 项实战学习资源，全天候服务新老工程师！`;
  } else if (props.dataset) {
    liveReportText.value = `「${profile.value.name}」现场汇报：正在实时联动全站 ${props.dataset.totals.realStories} 篇真实内容与 ${formatNumber(props.dataset.totals.likes)} 次互动，随时待命响应协同！`;
  } else {
    liveReportText.value = `「${profile.value.name}」在岗待命，本频道数据流一切正常！`;
  }
  checkInTimer = setTimeout(() => {
    liveCheckInActive.value = false;
  }, 4200);
}

const isPerforming = computed(() => {
  if (props.paused) return false;
  if (liveCheckInActive.value) return true;
  const st = state.value?.status;
  return st === 'working' || st === 'talking';
});

const speechBubbleText = computed(() => {
  if (liveReportText.value) return liveReportText.value;
  if (recentEvents.value[0]) return recentEvents.value[0].text;
  if (isXiaoJia.value) return '欢迎来到练秋湖蛋形穹顶总控大厅！我负责统筹全部 26 个频道子 Agent 的派单、仲裁与审批流转。';
  return state.value?.plan ? `当前状态：${state.value.plan}。点击下方「现场汇报」可让我立即播报本频道真实数据！` : '在岗值守中，实时监听本频道内容与流量动态。';
});

const communityHref = computed(() => {
  if (isXiaoJia.value || ['trending', 'videos', 'live'].includes(props.agentId)) return '/community';
  return `/community/channels/${props.agentId}`;
});

const engagedTotal = computed(
  () => Object.values(props.snapshot.agents).filter(a => a.engaged && a.id !== XIAOJIA_ID).length,
);

function actorLabel(id: string): string {
  if (id === 'human') return '运营负责人';
  if (id === 'system') return '运营告警';
  return agentName(id);
}

function onKeydown(event: KeyboardEvent) {
  if (event.key === 'Escape') emit('close');
}

onMounted(() => window.addEventListener('keydown', onKeydown));
onBeforeUnmount(() => {
  window.removeEventListener('keydown', onKeydown);
  if (checkInTimer) clearTimeout(checkInTimer);
});
</script>

<template>
  <section
    class="interior-stage"
    :class="`is-${theme}`"
    :style="{ '--agent-color': profile.color }"
    data-testid="building-interior-stage"
    role="dialog"
    :aria-label="`${profile.name} 频道楼内部视图`"
  >
    <!-- 顶部楼宇导航栏 -->
    <header class="int-head">
      <button type="button" class="int-back" data-testid="int-back-btn" @click="emit('close')">
        ← 返回练秋湖全景
      </button>
      <div class="int-title">
        <span class="int-zone-tag">{{ isXiaoJia ? '湖心蛋形穹顶 · 总控大厅' : `${district?.lianqiuZone ?? ''} · ${profile.name}楼` }}</span>
        <strong>{{ profile.name }}</strong>
        <small v-if="profile.mascotTitle">· {{ profile.mascotTitle }}</small>
        <span class="int-status-pill" :data-status="state?.status ?? 'idle'">
          {{ isAway ? '外出协作中' : AGENT_STATUS_LABELS[state?.status ?? 'idle'] }}
        </span>
      </div>
      <div class="int-nav">
        <button
          v-if="prevSibling"
          type="button"
          class="int-nav-btn"
          :title="`串门：${agentName(prevSibling)}`"
          @click="emit('switch', prevSibling)"
        >‹ {{ agentName(prevSibling) }}</button>
        <button
          v-if="nextSibling"
          type="button"
          class="int-nav-btn"
          :title="`串门：${agentName(nextSibling)}`"
          @click="emit('switch', nextSibling)"
        >{{ agentName(nextSibling) }} ›</button>
      </div>
    </header>

    <!-- 上半区：2.5D 等距室内工位舞台 -->
    <div class="int-scene">
      <img :src="interiorBgUrl" :alt="`${profile.name} 室内场景`" class="int-bg" draggable="false" />
      <div class="int-color-wash" aria-hidden="true" />

      <!-- 墙面悬浮全息数据屏 -->
      <div class="int-hud-wall">
        <div class="int-hud-title">
          <i class="int-hud-dot" />
          {{ isXiaoJia ? '练秋湖多智能体总控大屏' : `${profile.name} · 实时频道监控屏` }}
        </div>
        <div v-if="isXiaoJia && dataset" class="int-hud-kpis">
          <div><span>全站 PV</span><b>{{ formatNumber(dataset.totals.pv) }}</b></div>
          <div><span>在岗子 Agent</span><b>26</b></div>
          <div><span>当前协同</span><b>{{ engagedTotal }}</b></div>
        </div>
        <div v-else-if="stat" class="int-hud-kpis">
          <div><span>窗口浏览</span><b>{{ formatNumber(stat.late.views) }}</b></div>
          <div>
            <span>环比</span>
            <b :class="stat.viewChangePct >= 0 ? 'up' : 'down'">{{ formatPct(stat.viewChangePct) }}</b>
          </div>
          <div><span>近 4 天发文</span><b>{{ stat.late.posts }} 篇</b></div>
        </div>
        <div v-else-if="dataset" class="int-hud-kpis">
          <div><span>全站内容</span><b>{{ dataset.totals.realStories }} 篇</b></div>
          <div><span>全站互动</span><b>{{ formatNumber(dataset.totals.likes) }} 赞</b></div>
          <div><span>值守状态</span><b>实时在线</b></div>
        </div>
      </div>

      <!-- 中央工位主角展示 -->
      <div class="int-mascot-spot" :class="{ 'is-away': isAway, 'is-performing': isPerforming }">
        <div class="int-bubble" data-testid="int-speech-bubble">
          <span>{{ speechBubbleText }}</span>
        </div>

        <template v-if="isAway">
          <div class="int-away-sign">
            <span class="int-away-icon">🚃</span>
            <div>
              <strong>外出公干中</strong>
              <small>正在前往「{{ awayLabel }}」协作</small>
            </div>
            <button type="button" class="int-track-btn" @click="emit('locate', agentId)">追踪行程</button>
          </div>
          <div class="int-ghost-avatar">
            <AgentBadge :agent-id="agentId" :size="96" :theme="theme" :animated="false" />
          </div>
        </template>

        <template v-else>
          <div class="int-podium" :class="{ 'is-hub': isXiaoJia }">
            <span v-if="isXiaoJia" class="int-hub-ring" aria-hidden="true" />
            <XiaoJiaAvatar v-if="isXiaoJia" :size="112" :animated="isPerforming" />
            <AgentBadge v-else :agent-id="agentId" :size="114" :theme="theme" :animated="isPerforming" />
          </div>
          <div class="int-floor-shadow" aria-hidden="true" />
        </template>
      </div>
    </div>

    <!-- 下半区：Agent 实时大脑与频道实况工作台 -->
    <div class="int-workbench">
      <div class="int-grid">
        <article class="int-card">
          <h4>当前大脑状态</h4>
          <dl class="int-dl">
            <dt>职责</dt><dd>{{ profile.duty }}</dd>
            <dt>目标</dt><dd>{{ state?.goal ?? '守护本频道内容与流量健康' }}</dd>
            <dt>计划</dt><dd>{{ state?.plan ?? '实时监听数据流' }}</dd>
            <dt>权限</dt><dd>{{ isXiaoJia ? '全局调度 / 仲裁 / 审批路由' : `只读「${profile.name}」频道数据` }}</dd>
          </dl>
        </article>

        <article class="int-card">
          <h4>{{ isXiaoJia ? '全站真实快照' : '本频道真实快照' }}</h4>
          <template v-if="stat">
            <p class="int-stat-line">
              共 <b>{{ stat.posts }}</b> 篇 · 累计 <b>{{ formatNumber(stat.views) }}</b> 浏览 ·
              <b>{{ formatNumber(stat.likes) }}</b> 赞 · <b>{{ formatNumber(stat.replies) }}</b> 评
            </p>
            <RouterLink v-if="topPost" :to="postHref(topPost)" class="int-hot-post">
              <span>🔥 头号热帖</span>
              <strong>《{{ shortTitle(topPost.title, 26) }}》</strong>
              <small>{{ formatNumber(topPost.views) }} 浏览 · {{ topPost.likes }} 赞 ↗</small>
            </RouterLink>
          </template>
          <template v-else-if="dataset">
            <p class="int-stat-line">
              全站 PV <b>{{ formatNumber(dataset.totals.pv) }}</b> · UV <b>{{ formatNumber(dataset.totals.uv) }}</b> ·
              真实帖子 <b>{{ dataset.totals.realStories }}</b> 篇
            </p>
            <p class="int-stat-sub">数据口径：{{ dataset.source }}（{{ dataset.asOf }}）</p>
          </template>
        </article>

        <article class="int-card">
          <h4>最近通信轨迹</h4>
          <div v-if="recentEvents.length" class="int-events">
            <button
              v-for="ev in recentEvents"
              :key="ev.id"
              type="button"
              class="int-ev-item"
              @click="emit('open-event', ev.id)"
            >
              <b>{{ actorLabel(String(ev.from)) }} · {{ EVENT_KIND_LABELS[ev.kind] }}</b>
              <span>{{ ev.text }}</span>
            </button>
          </div>
          <p v-else class="int-empty">本场演练尚未涉及该楼通信，可点击下方「现场汇报」主动对话。</p>
        </article>
      </div>

      <footer class="int-actions">
        <button
          type="button"
          class="int-action-primary"
          data-testid="int-live-report-btn"
          @click="triggerLiveReport"
        >💬 让它现场汇报一次</button>
        <RouterLink :to="communityHref" class="int-action-link">
          🔗 进入「{{ isXiaoJia ? '稼先社区' : profile.name }}」频道 ↗
        </RouterLink>
        <button type="button" class="int-action-ghost" @click="emit('locate', agentId)">
          📍 回到园区定位它
        </button>
      </footer>
    </div>
  </section>
</template>

<style scoped>
.interior-stage {
  position: absolute;
  inset: 0;
  z-index: 20;
  display: grid;
  grid-template-rows: auto 1fr auto;
  background: #f8fafc;
  color: #0f172a;
  overflow: hidden;
  animation: int-enter 0.28s cubic-bezier(0.22, 1, 0.36, 1);
}
@keyframes int-enter {
  from { opacity: 0; transform: scale(0.95); }
  to { opacity: 1; transform: scale(1); }
}

.int-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
  padding: 9px 14px;
  background: rgba(255, 255, 255, 0.94);
  border-bottom: 1px solid rgba(15, 23, 42, 0.08);
  backdrop-filter: blur(8px);
}
.int-back {
  border: 1px solid rgba(15, 23, 42, 0.14);
  border-radius: 9px;
  background: #fff;
  color: #0f172a;
  padding: 5px 11px;
  font-size: 12px;
  font-weight: 700;
  cursor: pointer;
  white-space: nowrap;
}
.int-back:hover { background: #f1f5f9; }
.int-title {
  display: flex;
  align-items: center;
  gap: 7px;
  min-width: 0;
  flex-wrap: wrap;
}
.int-zone-tag {
  padding: 2px 8px;
  border-radius: 999px;
  font-size: 11px;
  font-weight: 700;
  color: var(--agent-color);
  background: color-mix(in srgb, var(--agent-color) 12%, #fff);
  border: 1px solid color-mix(in srgb, var(--agent-color) 28%, transparent);
}
.int-title strong { font-size: 14.5px; }
.int-title small { font-size: 12px; color: #64748b; }
.int-status-pill {
  padding: 2px 8px;
  border-radius: 999px;
  font-size: 11px;
  font-weight: 700;
  background: #e0f2fe;
  color: #0369a1;
}
.int-status-pill[data-status='working'],
.int-status-pill[data-status='talking'] { background: #dcfce7; color: #15803d; }
.int-status-pill[data-status='waiting'] { background: #fef3c7; color: #b45309; }
.int-nav { display: flex; gap: 6px; }
.int-nav-btn {
  border: 1px solid rgba(15, 23, 42, 0.12);
  border-radius: 8px;
  background: #fff;
  color: #334155;
  padding: 4px 9px;
  font-size: 11.5px;
  font-weight: 650;
  cursor: pointer;
  white-space: nowrap;
}
.int-nav-btn:hover { background: #f1f5f9; }

.int-scene {
  position: relative;
  min-height: 250px;
  overflow: hidden;
  background: #dbeafe;
}
.int-bg {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  object-fit: cover;
  object-position: center 55%;
  display: block;
}
.interior-stage.is-dusk .int-bg {
  filter: brightness(0.84) saturate(1.1);
}
.int-color-wash {
  position: absolute;
  inset: 0;
  background:
    radial-gradient(circle at 50% 62%, color-mix(in srgb, var(--agent-color) 16%, transparent) 0%, transparent 56%),
    linear-gradient(180deg, rgba(15, 23, 42, 0.12) 0%, rgba(15, 23, 42, 0.02) 45%, rgba(15, 23, 42, 0.28) 100%);
  pointer-events: none;
}

.int-hud-wall {
  position: absolute;
  top: 14px;
  right: 16px;
  z-index: 3;
  padding: 9px 13px;
  border-radius: 13px;
  background: rgba(15, 23, 42, 0.72);
  backdrop-filter: blur(8px);
  border: 1px solid color-mix(in srgb, var(--agent-color) 55%, rgba(255, 255, 255, 0.25));
  color: #f8fafc;
  box-shadow: 0 8px 24px rgba(15, 23, 42, 0.26);
}
.int-hud-title {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 11px;
  font-weight: 700;
  color: #cbd5e1;
  margin-bottom: 6px;
}
.int-hud-dot {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: #22c55e;
  box-shadow: 0 0 8px #22c55e;
}
.int-hud-kpis {
  display: flex;
  gap: 14px;
}
.int-hud-kpis span { display: block; font-size: 10px; color: #94a3b8; }
.int-hud-kpis b { font-size: 14px; font-weight: 800; color: #fff; }
.int-hud-kpis b.up { color: #4ade80; }
.int-hud-kpis b.down { color: #fb7185; }

.int-mascot-spot {
  position: absolute;
  left: 50%;
  bottom: 18px;
  z-index: 4;
  transform: translateX(-50%);
  display: grid;
  justify-items: center;
  gap: 6px;
  width: min(520px, 90%);
}
.int-bubble {
  max-width: 460px;
  padding: 8px 13px;
  border-radius: 14px;
  background: rgba(255, 255, 255, 0.94);
  backdrop-filter: blur(8px);
  border: 1.5px solid color-mix(in srgb, var(--agent-color) 42%, #fff);
  box-shadow: 0 8px 22px rgba(15, 23, 42, 0.2);
  font-size: 12px;
  line-height: 1.5;
  color: #1e293b;
  text-align: center;
}
.int-podium {
  position: relative;
  display: grid;
  place-items: center;
  padding: 6px;
}
.int-podium.is-hub {
  padding: 10px;
  border-radius: 999px;
  background: radial-gradient(circle, rgba(255, 247, 237, 0.92) 45%, rgba(254, 215, 170, 0.45) 100%);
  box-shadow: 0 0 28px rgba(249, 115, 22, 0.42);
}
.int-hub-ring {
  position: absolute;
  inset: -6px;
  border-radius: 999px;
  border: 2px dashed rgba(245, 158, 11, 0.88);
  animation: int-spin 18s linear infinite;
}
@keyframes int-spin {
  from { transform: rotate(0deg); }
  to { transform: rotate(360deg); }
}
.int-floor-shadow {
  width: 96px;
  height: 16px;
  margin-top: -12px;
  border-radius: 50%;
  background: radial-gradient(ellipse, rgba(15, 23, 42, 0.34) 0%, rgba(15, 23, 42, 0) 72%);
}
.int-away-sign {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 8px 13px;
  border-radius: 12px;
  background: rgba(255, 247, 237, 0.96);
  border: 1.5px solid #fb923c;
  box-shadow: 0 8px 20px rgba(234, 88, 12, 0.22);
}
.int-away-icon { font-size: 20px; }
.int-away-sign strong { display: block; font-size: 12.5px; color: #9a3412; }
.int-away-sign small { font-size: 11px; color: #c2410c; }
.int-track-btn {
  border: 0;
  border-radius: 8px;
  background: #ea580c;
  color: #fff;
  padding: 5px 10px;
  font-size: 11.5px;
  font-weight: 700;
  cursor: pointer;
}
.int-ghost-avatar { opacity: 0.32; filter: grayscale(0.5); }

.int-workbench {
  padding: 11px 14px 12px;
  background: rgba(255, 255, 255, 0.96);
  border-top: 1px solid rgba(15, 23, 42, 0.08);
  display: grid;
  gap: 10px;
}
.int-grid {
  display: grid;
  grid-template-columns: 1.15fr 1fr 1.05fr;
  gap: 10px;
}
.int-card {
  padding: 9px 11px;
  border-radius: 11px;
  background: #f8fafc;
  border: 1px solid rgba(15, 23, 42, 0.07);
  min-width: 0;
}
.int-card h4 {
  margin: 0 0 6px;
  font-size: 12px;
  font-weight: 750;
  color: #334155;
}
.int-dl {
  margin: 0;
  display: grid;
  grid-template-columns: 34px 1fr;
  gap: 3px 6px;
  font-size: 11.5px;
  line-height: 1.4;
}
.int-dl dt { color: #64748b; font-weight: 700; }
.int-dl dd { margin: 0; color: #1e293b; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.int-stat-line { margin: 0 0 6px; font-size: 11.5px; color: #334155; line-height: 1.5; }
.int-stat-sub { margin: 0; font-size: 11px; color: #64748b; }
.int-hot-post {
  display: grid;
  gap: 2px;
  padding: 6px 8px;
  border-radius: 8px;
  background: #fff;
  border: 1px solid rgba(15, 23, 42, 0.08);
  text-decoration: none;
  color: inherit;
}
.int-hot-post:hover { border-color: var(--agent-color); }
.int-hot-post span { font-size: 10.5px; font-weight: 700; color: #ea580c; }
.int-hot-post strong { font-size: 11.5px; color: #0f172a; }
.int-hot-post small { font-size: 10.5px; color: #2563eb; }

.int-events { display: grid; gap: 5px; }
.int-ev-item {
  display: grid;
  gap: 1px;
  width: 100%;
  text-align: left;
  padding: 5px 7px;
  border-radius: 7px;
  border: 1px solid rgba(15, 23, 42, 0.08);
  background: #fff;
  cursor: pointer;
  font: inherit;
}
.int-ev-item:hover { border-color: var(--agent-color); }
.int-ev-item b { font-size: 10.5px; color: var(--agent-color); }
.int-ev-item span {
  font-size: 11px;
  color: #334155;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.int-empty { margin: 0; font-size: 11.5px; color: #64748b; line-height: 1.5; }

.int-actions {
  display: flex;
  align-items: center;
  gap: 8px;
  flex-wrap: wrap;
}
.int-action-primary {
  border: 0;
  border-radius: 9px;
  background: var(--agent-color);
  color: #fff;
  padding: 6px 13px;
  font-size: 12px;
  font-weight: 700;
  cursor: pointer;
}
.int-action-primary:hover { filter: brightness(1.06); }
.int-action-link {
  display: inline-flex;
  align-items: center;
  padding: 6px 11px;
  border-radius: 9px;
  border: 1px solid rgba(15, 23, 42, 0.14);
  background: #fff;
  color: #0f172a;
  font-size: 12px;
  font-weight: 650;
  text-decoration: none;
}
.int-action-link:hover { background: #f1f5f9; }
.int-action-ghost {
  margin-left: auto;
  border: 1px solid rgba(15, 23, 42, 0.12);
  border-radius: 9px;
  background: transparent;
  color: #475569;
  padding: 6px 11px;
  font-size: 12px;
  font-weight: 650;
  cursor: pointer;
}
.int-action-ghost:hover { background: #f1f5f9; }

@media (max-width: 960px) {
  .int-grid { grid-template-columns: 1fr; }
}
</style>
