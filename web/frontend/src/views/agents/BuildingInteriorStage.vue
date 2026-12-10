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
import { buildBroadcastTopics, buildOpeningGreeting, type BroadcastTopic } from '../../agents/interiorBroadcasts';
import { SandboxVoiceEngine, voiceCastingOf } from '../../agents/voiceEngine';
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

const topics = computed<BroadcastTopic[]>(() =>
  buildBroadcastTopics(props.agentId, props.snapshot, props.dataset),
);

/* ---------------- 电影字幕流式播报 + 音画严格同步 + 多音色神经网络语音 ---------------- */

// 室内安全菱形地板区域内的自然走位（百分比坐标，让萌宠真正“活在房间里”）
const spotX = ref(50);
const spotY = ref(25);
const facingLeft = ref(false);
const isWalking = ref(false);
let strollTimer: ReturnType<typeof setInterval> | null = null;
let walkEndTimer: ReturnType<typeof setTimeout> | null = null;

function walkTo(nextX: number, nextY: number) {
  const clampedX = Math.max(30, Math.min(70, nextX));
  const clampedY = Math.max(18, Math.min(36, nextY));
  if (Math.abs(clampedX - spotX.value) > 1.2) {
    facingLeft.value = clampedX < spotX.value;
  }
  spotX.value = clampedX;
  spotY.value = clampedY;
  isWalking.value = true;
  if (walkEndTimer) clearTimeout(walkEndTimer);
  walkEndTimer = setTimeout(() => { isWalking.value = false; }, 1150);
}

function onFloorClick(event: MouseEvent) {
  const target = event.target as HTMLElement | null;
  if (target?.closest('button, a, .int-hud-wall, .int-topic-picker, .int-subtitle-bar')) return;
  const el = event.currentTarget as HTMLElement;
  const rect = el.getBoundingClientRect();
  if (!rect.width || !rect.height) return;
  const xPct = ((event.clientX - rect.left) / rect.width) * 100;
  const yPct = ((rect.bottom - event.clientY) / rect.height) * 100;
  walkTo(xPct, yPct);
}

const subtitleFullText = ref('');
const subtitleShownText = ref('');
const subtitleTopicLabel = ref('');
const subtitleVisible = ref(false);
const isSpeaking = ref(false);
const topicPickerOpen = ref(false);
const voiceEnabled = ref(false);

const voiceEngine = new SandboxVoiceEngine();
const currentVoiceLabel = computed(() => voiceCastingOf(props.agentId).label);

let typeTimer: ReturnType<typeof setInterval> | null = null;
let hideTimer: ReturnType<typeof setTimeout> | null = null;
let typingFinished = false;
let audioFinished = true;

const speechSupported = typeof window !== 'undefined' && ('Audio' in window || 'speechSynthesis' in window);

function tryScheduleAutoHide() {
  if (!typingFinished || !audioFinished) return;
  if (hideTimer) clearTimeout(hideTimer);
  const dwellMs = voiceEnabled.value ? 1200 : 2800;
  hideTimer = setTimeout(() => {
    subtitleVisible.value = false;
    isSpeaking.value = false;
    hideTimer = null;
  }, dwellMs);
}

function stopBroadcast(hide = true) {
  if (typeTimer) {
    clearInterval(typeTimer);
    typeTimer = null;
  }
  if (hideTimer) {
    clearTimeout(hideTimer);
    hideTimer = null;
  }
  voiceEngine.stop();
  typingFinished = true;
  audioFinished = true;
  isSpeaking.value = false;
  if (hide) subtitleVisible.value = false;
}

function startBroadcast(text: string, topicLabel = '') {
  stopBroadcast(false);
  topicPickerOpen.value = false;
  subtitleFullText.value = text;
  subtitleShownText.value = '';
  subtitleTopicLabel.value = topicLabel;
  subtitleVisible.value = true;
  isSpeaking.value = true;
  typingFinished = false;
  audioFinished = !voiceEnabled.value;

  if (voiceEnabled.value) {
    void voiceEngine.speak(props.agentId, text, {
      onEnd: () => {
        audioFinished = true;
        tryScheduleAutoHide();
      },
    });
  }

  const chars = Array.from(text);
  let cursor = 0;
  typeTimer = setInterval(() => {
    cursor += 1;
    subtitleShownText.value = chars.slice(0, cursor).join('');
    if (cursor >= chars.length) {
      if (typeTimer) {
        clearInterval(typeTimer);
        typeTimer = null;
      }
      typingFinished = true;
      tryScheduleAutoHide();
    }
  }, 34);
}

function playOpening() {
  const greeting = buildOpeningGreeting(props.agentId, props.snapshot, props.dataset);
  startBroadcast(greeting, '迎宾播报');
}

function selectTopic(topic: BroadcastTopic) {
  startBroadcast(topic.text, topic.label);
}

function toggleTopicPicker() {
  topicPickerOpen.value = !topicPickerOpen.value;
}

function toggleVoice() {
  voiceEnabled.value = !voiceEnabled.value;
  if (!voiceEnabled.value) {
    voiceEngine.stop();
    audioFinished = true;
    tryScheduleAutoHide();
  } else if (subtitleVisible.value && subtitleFullText.value) {
    if (hideTimer) {
      clearTimeout(hideTimer);
      hideTimer = null;
    }
    audioFinished = false;
    isSpeaking.value = true;
    void voiceEngine.speak(props.agentId, subtitleFullText.value, {
      onEnd: () => {
        audioFinished = true;
        tryScheduleAutoHide();
      },
    });
  }
}

function onMascotClick() {
  topicPickerOpen.value = !topicPickerOpen.value;
}

watch(
  () => props.agentId,
  () => {
    topicPickerOpen.value = false;
    playOpening();
  },
);

const isPerforming = computed(() => {
  if (props.paused) return false;
  if (isSpeaking.value) return true;
  const st = state.value?.status;
  return st === 'working' || st === 'talking';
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

onMounted(() => {
  window.addEventListener('keydown', onKeydown);
  playOpening();
  const STROLL_SPOTS: [number, number][] = [[44, 24], [56, 26], [50, 22], [46, 29], [54, 23]];
  let idx = 0;
  strollTimer = setInterval(() => {
    if (props.paused || isSpeaking.value || isAway.value) return;
    const [nx, ny] = STROLL_SPOTS[idx % STROLL_SPOTS.length]!;
    idx += 1;
    walkTo(nx, ny);
  }, 7600);
});
onBeforeUnmount(() => {
  window.removeEventListener('keydown', onKeydown);
  stopBroadcast(true);
  if (strollTimer) clearInterval(strollTimer);
  if (walkEndTimer) clearTimeout(walkEndTimer);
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
          v-if="speechSupported"
          type="button"
          class="int-voice-btn"
          :class="{ active: voiceEnabled }"
          data-testid="int-voice-toggle"
          :aria-pressed="voiceEnabled"
          :title="voiceEnabled ? `已开启神经网络语音（${currentVoiceLabel}），点击静音` : `默认静音，点击开启神经网络语音（${currentVoiceLabel}）`"
          @click="toggleVoice"
        >{{ voiceEnabled ? `🔊 ${currentVoiceLabel.split(' · ')[0]}` : '🔇 静音' }}</button>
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

    <!-- 主体区：宽屏「左 62% 完整 2.5D 舞台 + 右 38% 纵向详情栏」，窄屏自动上下堆叠 -->
    <div class="int-body">
      <!-- 2.5D 等距室内工位舞台（零裁切完整展示 + 氛围延展融合 + 点击地板走动） -->
      <div class="int-scene" @click="onFloorClick">
        <img :src="interiorBgUrl" alt="" aria-hidden="true" class="int-bg-ambient" draggable="false" />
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

      <!-- 中央工位主角（去框透明实景融入房间地板，常驻 4 姿势活态 + 播报高能律动 + 室内轻巡步） -->
      <div
        class="int-mascot-spot"
        :class="{ 'is-away': isAway, 'is-performing': isPerforming || isWalking, 'is-flipped': facingLeft }"
        :style="{ left: `${spotX}%`, bottom: `${spotY}%` }"
      >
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
            <AgentBadge :agent-id="agentId" :size="76" standalone :theme="theme" :animated="false" />
          </div>
        </template>

        <template v-else>
          <button
            type="button"
            class="int-podium"
            :class="{ 'is-hub': isXiaoJia }"
            data-testid="int-mascot-btn"
            :title="`点击 ${profile.name} 选择播报内容（点击地板空白处可让它走过去）`"
            @click="onMascotClick"
          >
            <span v-if="isPerforming" class="int-speak-ripple" aria-hidden="true" />
            <span v-if="isXiaoJia" class="int-hub-ring" aria-hidden="true" />
            <XiaoJiaAvatar
              v-if="isXiaoJia"
              :size="86"
              :animated="!paused"
              :action="isPerforming ? 'happy' : 'idle'"
              :flip-x="facingLeft"
              class="int-xj-grounded"
            />
            <AgentBadge
              v-else
              :agent-id="agentId"
              :size="82"
              standalone
              :theme="theme"
              :animated="!paused"
              :pace="isPerforming || isWalking ? 'active' : 'idle'"
            />
          </button>
          <div class="int-floor-shadow" :class="{ active: isPerforming || isWalking }" aria-hidden="true" />
        </template>
      </div>

      <!-- 左下角轻巧唤醒按钮（字幕隐藏时零遮挡保留交互入口） -->
      <button
        v-if="!topicPickerOpen"
        type="button"
        class="int-wake-pill"
        data-testid="int-topic-toggle"
        @click="toggleTopicPicker"
      >💬 选话题播报</button>

      <!-- 4 个与当前 Agent 强相关的点选播报主题条 -->
      <Transition name="int-fade">
        <div
          v-if="topicPickerOpen"
          class="int-topic-picker"
          data-testid="int-topic-picker"
          role="group"
          :aria-label="`选择 ${profile.name} 的播报主题`"
        >
          <span class="int-picker-hint">听「{{ profile.name }}」播报：</span>
          <button
            v-for="topic in topics"
            :key="topic.id"
            type="button"
            class="int-topic-chip"
            :data-testid="`int-topic-${topic.id}`"
            @click="selectTopic(topic)"
          >{{ topic.icon }} {{ topic.label }}</button>
          <button type="button" class="int-picker-close" aria-label="收起话题" @click="topicPickerOpen = false">✕</button>
        </div>
      </Transition>

      <!-- 底部电影级轻字幕条：打字机逐字播报，说完自动渐隐消失，绝不遮挡画面中央 -->
      <Transition name="int-sub">
        <div
          v-if="subtitleVisible"
          class="int-subtitle-bar"
          data-testid="int-subtitle-bar"
          role="status"
          aria-live="polite"
          title="点击可立即收起字幕"
          @click="stopBroadcast(true)"
        >
          <span class="int-sub-speaker">
            <i class="int-sub-dot" />
            {{ profile.name }}<template v-if="subtitleTopicLabel"> · {{ subtitleTopicLabel }}</template>
          </span>
          <span class="int-sub-text">{{ subtitleShownText }}</span>
        </div>
      </Transition>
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
          <p v-else class="int-empty">本场演练尚未涉及该楼通信，可点击动物或「选话题播报」听取实时数据。</p>
        </article>
      </div>

      <footer class="int-actions">
        <button
          type="button"
          class="int-action-primary"
          data-testid="int-live-report-btn"
          @click="toggleTopicPicker"
        >💬 选择话题播报</button>
        <RouterLink :to="communityHref" class="int-action-link">
          🔗 进入「{{ isXiaoJia ? '稼先社区' : profile.name }}」频道 ↗
        </RouterLink>
        <button type="button" class="int-action-ghost" @click="emit('locate', agentId)">
          📍 回到园区定位它
        </button>
      </footer>
    </div>
    </div>
  </section>
</template>

<style scoped>
.interior-stage {
  position: absolute;
  inset: 0;
  z-index: 20;
  display: grid;
  grid-template-rows: auto 1fr;
  background: #f8fafc;
  color: #0f172a;
  overflow: hidden;
  animation: int-enter 0.28s cubic-bezier(0.22, 1, 0.36, 1);
}
.int-body {
  display: grid;
  grid-template-columns: minmax(0, 1.65fr) minmax(300px, 1fr);
  min-height: 0;
  overflow: hidden;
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
.int-nav { display: flex; align-items: center; gap: 6px; }
.int-voice-btn {
  border: 1px solid rgba(15, 23, 42, 0.14);
  border-radius: 8px;
  background: #fff;
  color: #475569;
  padding: 4px 9px;
  font-size: 11.5px;
  font-weight: 650;
  cursor: pointer;
  white-space: nowrap;
}
.int-voice-btn.active {
  background: #eff6ff;
  color: #1d4ed8;
  border-color: rgba(37, 99, 235, 0.35);
}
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
  min-height: 0;
  overflow: hidden;
  background: #eef2f6;
}
.interior-stage.is-dusk .int-scene {
  background: #1e293b;
}
.int-bg-ambient {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  object-fit: cover;
  filter: blur(26px) saturate(1.15);
  transform: scale(1.12);
  opacity: 0.52;
  pointer-events: none;
}
.int-bg {
  position: absolute;
  inset: 0;
  z-index: 1;
  width: 100%;
  height: 100%;
  object-fit: contain;
  object-position: center center;
  display: block;
}
.interior-stage.is-dusk .int-bg {
  filter: brightness(0.86) saturate(1.08);
}
.int-color-wash {
  position: absolute;
  inset: 0;
  z-index: 2;
  background:
    radial-gradient(circle at 50% 60%, color-mix(in srgb, var(--agent-color) 10%, transparent) 0%, transparent 56%),
    linear-gradient(180deg, rgba(15, 23, 42, 0.06) 0%, rgba(15, 23, 42, 0) 52%, rgba(15, 23, 42, 0.16) 100%);
  pointer-events: none;
}

.int-hud-wall {
  position: absolute;
  top: 12px;
  right: 14px;
  z-index: 3;
  padding: 9px 14px;
  border-radius: 14px;
  background: linear-gradient(
    135deg,
    rgba(255, 255, 255, 0.66) 0%,
    color-mix(in srgb, var(--agent-color) 10%, rgba(255, 255, 255, 0.52)) 100%
  );
  backdrop-filter: blur(16px) saturate(1.45);
  border: 1px solid rgba(255, 255, 255, 0.78);
  color: #0f172a;
  box-shadow:
    inset 0 1px 0 rgba(255, 255, 255, 0.85),
    0 8px 24px rgba(15, 23, 42, 0.12);
}
.int-hud-title {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 11px;
  font-weight: 700;
  color: #475569;
  margin-bottom: 6px;
}
.int-hud-dot {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: #16a34a;
  box-shadow: 0 0 8px rgba(22, 163, 74, 0.65);
}
.int-hud-kpis { display: flex; gap: 14px; }
.int-hud-kpis span { display: block; font-size: 10px; color: #64748b; }
.int-hud-kpis b { font-size: 14px; font-weight: 800; color: #0f172a; }
.int-hud-kpis b.up { color: #15803d; }
.int-hud-kpis b.down { color: #dc2626; }

.interior-stage.is-dusk .int-hud-wall {
  background: linear-gradient(
    135deg,
    rgba(15, 23, 42, 0.52) 0%,
    color-mix(in srgb, var(--agent-color) 16%, rgba(15, 23, 42, 0.44)) 100%
  );
  border-color: rgba(255, 255, 255, 0.24);
  color: #f8fafc;
  box-shadow: 0 8px 24px rgba(2, 6, 23, 0.34);
}
.interior-stage.is-dusk .int-hud-title { color: #cbd5e1; }
.interior-stage.is-dusk .int-hud-kpis span { color: #94a3b8; }
.interior-stage.is-dusk .int-hud-kpis b { color: #fff; }
.interior-stage.is-dusk .int-hud-kpis b.up { color: #4ade80; }
.interior-stage.is-dusk .int-hud-kpis b.down { color: #fb7185; }

.int-mascot-spot {
  position: absolute;
  left: 50%;
  bottom: 25%;
  z-index: 4;
  transform: translateX(-50%);
  display: grid;
  justify-items: center;
  gap: 0;
  transition: left 1.15s cubic-bezier(0.32, 0.72, 0.24, 1), bottom 1.15s cubic-bezier(0.32, 0.72, 0.24, 1);
}
.int-mascot-spot.is-flipped :deep(.agent-badge.is-standalone) {
  transform: scaleX(-1);
}
.int-podium {
  position: relative;
  display: grid;
  place-items: center;
  padding: 0;
  border: 0;
  background: transparent;
  cursor: pointer;
  transition: transform 0.22s ease;
}
.int-podium:hover { transform: translateY(-3px) scale(1.04); }
.int-podium.is-hub {
  padding: 2px;
  background: transparent;
  box-shadow: none;
}
.int-xj-grounded {
  filter: drop-shadow(0 5px 8px rgba(15, 23, 42, 0.25));
}
.int-hub-ring {
  position: absolute;
  left: 50%;
  bottom: -4px;
  width: 78px;
  height: 22px;
  transform: translateX(-50%);
  border-radius: 50%;
  border: 1.8px dashed rgba(245, 158, 11, 0.78);
  background: radial-gradient(ellipse, rgba(251, 191, 36, 0.22) 0%, transparent 72%);
  pointer-events: none;
}
.int-speak-ripple {
  position: absolute;
  left: 50%;
  bottom: -4px;
  width: 68px;
  height: 20px;
  transform: translateX(-50%);
  border-radius: 50%;
  border: 1.5px solid color-mix(in srgb, var(--agent-color) 65%, transparent);
  animation: int-ripple 1.6s ease-out infinite;
  pointer-events: none;
}
@keyframes int-ripple {
  0% { transform: translateX(-50%) scale(0.85); opacity: 0.85; }
  100% { transform: translateX(-50%) scale(1.55); opacity: 0; }
}
.int-floor-shadow {
  width: 56px;
  height: 13px;
  margin-top: -9px;
  border-radius: 50%;
  background:
    radial-gradient(ellipse, rgba(15, 23, 42, 0.44) 0%, rgba(15, 23, 42, 0.16) 48%, rgba(15, 23, 42, 0) 76%);
  transition: transform 0.3s ease, opacity 0.3s ease;
}
.int-floor-shadow.active {
  transform: scale(0.92);
  opacity: 0.82;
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

/* 左下角液态玻璃唤醒胶囊：融入浅色室内背景，黄昏自适应暗透玻璃 */
.int-wake-pill {
  position: absolute;
  left: 14px;
  bottom: 12px;
  z-index: 6;
  border: 1px solid rgba(255, 255, 255, 0.78);
  border-radius: 999px;
  background: rgba(255, 255, 255, 0.62);
  backdrop-filter: blur(14px) saturate(1.4);
  color: #1e293b;
  padding: 5px 12px;
  font-size: 11.5px;
  font-weight: 700;
  cursor: pointer;
  box-shadow:
    inset 0 1px 0 rgba(255, 255, 255, 0.85),
    0 4px 14px rgba(15, 23, 42, 0.12);
}
.int-wake-pill:hover { background: rgba(255, 255, 255, 0.84); }
.interior-stage.is-dusk .int-wake-pill {
  background: rgba(15, 23, 42, 0.52);
  border-color: rgba(255, 255, 255, 0.24);
  color: #f8fafc;
}

/* 4 话题选择条：通透液态玻璃与室内自然融合，单行紧凑圆角 */
.int-topic-picker {
  position: absolute;
  left: 50%;
  bottom: 12px;
  z-index: 8;
  transform: translateX(-50%);
  display: flex;
  align-items: center;
  gap: 6px;
  flex-wrap: wrap;
  justify-content: center;
  max-width: calc(100% - 28px);
  padding: 6px 12px;
  border-radius: 16px;
  background: linear-gradient(
    135deg,
    rgba(255, 255, 255, 0.7) 0%,
    color-mix(in srgb, var(--agent-color) 10%, rgba(255, 255, 255, 0.58)) 100%
  );
  backdrop-filter: blur(18px) saturate(1.5);
  border: 1px solid rgba(255, 255, 255, 0.82);
  box-shadow:
    inset 0 1px 0 rgba(255, 255, 255, 0.9),
    0 10px 28px rgba(15, 23, 42, 0.14);
}
.int-picker-hint {
  font-size: 11px;
  font-weight: 750;
  color: #475569;
  padding-left: 2px;
  white-space: nowrap;
}
.int-topic-chip {
  border: 1px solid color-mix(in srgb, var(--agent-color) 24%, rgba(255, 255, 255, 0.72));
  border-radius: 999px;
  background: rgba(255, 255, 255, 0.66);
  color: #0f172a;
  padding: 4px 10px;
  font-size: 11.5px;
  font-weight: 650;
  cursor: pointer;
  white-space: nowrap;
  transition: background 0.18s ease, color 0.18s ease, transform 0.18s ease;
}
.int-topic-chip:hover {
  background: var(--agent-color);
  color: #fff;
  border-color: transparent;
  transform: translateY(-1px);
}
.int-picker-close {
  border: 0;
  background: transparent;
  color: #64748b;
  font-size: 12px;
  padding: 2px 6px;
  cursor: pointer;
}
.int-picker-close:hover { color: #0f172a; }

.interior-stage.is-dusk .int-topic-picker {
  background: rgba(15, 23, 42, 0.56);
  border-color: rgba(255, 255, 255, 0.22);
  box-shadow: 0 10px 28px rgba(2, 6, 23, 0.36);
}
.interior-stage.is-dusk .int-picker-hint { color: #cbd5e1; }
.interior-stage.is-dusk .int-topic-chip {
  background: rgba(255, 255, 255, 0.12);
  border-color: rgba(255, 255, 255, 0.22);
  color: #f8fafc;
}
.interior-stage.is-dusk .int-picker-close { color: #94a3b8; }
.interior-stage.is-dusk .int-picker-close:hover { color: #fff; }

/* 底部电影级轻字幕条：液态通透玻璃融入室内，说完自动渐隐 */
.int-subtitle-bar {
  position: absolute;
  left: 50%;
  bottom: 12px;
  z-index: 7;
  transform: translateX(-50%);
  display: inline-flex;
  align-items: baseline;
  gap: 8px;
  max-width: min(760px, calc(100% - 140px));
  padding: 7px 16px;
  border-radius: 14px;
  background: linear-gradient(
    135deg,
    rgba(255, 255, 255, 0.76) 0%,
    color-mix(in srgb, var(--agent-color) 8%, rgba(255, 255, 255, 0.66)) 100%
  );
  backdrop-filter: blur(16px) saturate(1.45);
  border: 1px solid rgba(255, 255, 255, 0.85);
  box-shadow:
    inset 0 1px 0 rgba(255, 255, 255, 0.92),
    0 8px 24px rgba(15, 23, 42, 0.14);
  color: #0f172a;
  font-size: 12.5px;
  line-height: 1.5;
  cursor: pointer;
}
.int-sub-speaker {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  font-weight: 800;
  color: var(--agent-color);
  white-space: nowrap;
  flex-shrink: 0;
}
.int-sub-dot {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: var(--agent-color);
  box-shadow: 0 0 8px var(--agent-color);
}
.int-sub-text {
  color: #1e293b;
  letter-spacing: 0.01em;
}
.interior-stage.is-dusk .int-subtitle-bar {
  background: rgba(15, 23, 42, 0.62);
  border-color: rgba(255, 255, 255, 0.22);
  color: #f8fafc;
}
.interior-stage.is-dusk .int-sub-speaker { color: #fde68a; }
.interior-stage.is-dusk .int-sub-text { color: #f8fafc; }

.int-sub-enter-active,
.int-sub-leave-active,
.int-fade-enter-active,
.int-fade-leave-active {
  transition: opacity 0.28s ease, transform 0.28s ease;
}
.int-sub-enter-from,
.int-sub-leave-to,
.int-fade-enter-from,
.int-fade-leave-to {
  opacity: 0;
  transform: translate(-50%, 8px);
}

.int-workbench {
  padding: 12px 14px;
  background: rgba(255, 255, 255, 0.96);
  border-left: 1px solid rgba(15, 23, 42, 0.08);
  display: grid;
  grid-template-rows: 1fr auto;
  gap: 10px;
  min-height: 0;
  overflow: hidden;
}
.int-grid {
  display: grid;
  grid-template-columns: 1fr;
  align-content: start;
  gap: 9px;
  overflow-y: auto;
  padding-right: 2px;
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
.int-dl dd { margin: 0; color: #1e293b; word-break: break-word; }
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
  .int-body {
    grid-template-columns: 1fr;
    grid-template-rows: auto 1fr;
    overflow-y: auto;
  }
  .int-scene {
    aspect-ratio: 16 / 9;
    min-height: 240px;
  }
  .int-workbench {
    border-left: 0;
    border-top: 1px solid rgba(15, 23, 42, 0.08);
    overflow: visible;
  }
  .int-grid {
    overflow: visible;
  }
  .int-subtitle-bar { max-width: calc(100% - 24px); }
}
</style>
