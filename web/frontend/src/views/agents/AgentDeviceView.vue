<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue';
import { useRoute } from 'vue-router';
import {
  CHANNEL_AGENTS,
  agentName,
  agentProfile,
  districtOf,
  type AgentId,
} from '../../agents/roster';
import {
  formatNumber,
  formatPct,
  loadSandboxDataset,
  shortTitle,
  type SandboxDataset,
} from '../../agents/sandboxData';
import {
  postDeviceAction,
  subscribeDeviceHub,
  type DeviceRole,
  type MultiDeviceRoomState,
} from '../../agents/multiDeviceClient';
import { SandboxVoiceEngine, voiceCastingOf } from '../../agents/voiceEngine';
import { ensureSession } from '../../agents/useAgentPermissions';
import AgentBadge from './AgentBadge.vue';

const route = useRoute();
const role = computed<'iphone' | 'android' | 'harmony'>(() => {
  const q = String(route.query.role || '').toLowerCase();
  if (q === 'android') return 'android';
  if (q === 'harmony') return 'harmony';
  return 'iphone';
});

const defaultAgent = computed<AgentId>(() => {
  const q = String(route.query.agent || '').trim();
  if (q && CHANNEL_AGENTS.some(a => a.id === q)) return q;
  if (role.value === 'harmony') return 'terminal';
  return role.value === 'iphone' ? 'semiconductor' : 'compute';
});

const dataset = ref<SandboxDataset | null>(null);
const room = ref<MultiDeviceRoomState | null>(null);
const connected = ref(false);
const busy = ref(false);
const voiceEnabled = ref(false);
const speaking = ref(false);
const subtitleText = ref('');
const subtitleVisible = ref(false);
const humanInput = ref('');

const voiceEngine = new SandboxVoiceEngine();
let unsub: (() => void) | null = null;
let subtitleTimer: ReturnType<typeof setTimeout> | null = null;
let lastMsgId = '';

const myAgentId = computed<AgentId>(() => room.value?.devices[role.value]?.agentId ?? defaultAgent.value);
const peerRole = computed<'iphone' | 'android'>(() => (role.value === 'iphone' ? 'android' : 'iphone'));
const peerAgentId = computed<AgentId>(() => room.value?.devices[peerRole.value]?.agentId ?? (peerRole.value === 'iphone' ? 'semiconductor' : 'compute'));
const profile = computed(() => agentProfile(myAgentId.value)!);
const district = computed(() => districtOf(myAgentId.value));
const myStat = computed(() => (dataset.value ? dataset.value.channels[myAgentId.value] : undefined));
const myTopPost = computed(() => myStat.value?.lateTopPosts[0] ?? myStat.value?.topPosts[0]);
const interiorBg = computed(() => `/agent-sandbox/interiors/${district.value?.id ?? 'ict'}.webp`);
const voiceLabel = computed(() => voiceCastingOf(myAgentId.value).label.split(' · ')[0]);

const deviceTitle = computed(() =>
  role.value === 'iphone'
    ? '🍎 iPhone 终端'
    : role.value === 'harmony'
      ? '🌸 HarmonyOS 终端'
      : '🤖 Android 终端',
);
const activeScenario = computed(() =>
  room.value?.scenarios?.find(s => s.id === room.value?.scenarioId) ?? room.value?.scenarios?.[0],
);
const partnerRoleLabel = computed(() => (room.value?.partnerRole === 'expert' ? '🎓 专家' : '👤 运营'));
const partnerName = computed(() => room.value?.devices[role.value]?.partnerName ?? `${profile.value.name}代表`);
const partnerMode = computed(() => room.value?.devices[role.value]?.partnerMode ?? 'human');
const myPrompt = computed(() => room.value?.prompts?.[role.value] ?? {
  title: '在岗值守中',
  body: `等待 Mac 总控（小稼）发起三端协同派单。当前只读「${profile.value.name}」本频道数据。`,
  copilotTip: '',
  buttons: [],
});

function showSubtitle(text: string, speakNow = true) {
  if (subtitleTimer) {
    clearTimeout(subtitleTimer);
    subtitleTimer = null;
  }
  subtitleText.value = text;
  subtitleVisible.value = true;
  speaking.value = true;

  const scheduleHide = (ms: number) => {
    subtitleTimer = setTimeout(() => {
      subtitleVisible.value = false;
      speaking.value = false;
      subtitleTimer = null;
    }, ms);
  };

  if (voiceEnabled.value && speakNow) {
    void voiceEngine.speak(myAgentId.value, text, {
      onEnd: () => scheduleHide(1200),
    });
  } else {
    scheduleHide(4200);
  }
}

function buildSelfCheckText(): string {
  const s = myStat.value;
  if (!s) return `「${profile.value.name}」自查完成：当前频道内容与互动正常，随时可配合跨频道协同。`;
  const trend = s.viewChangePct >= 0 ? `上升 ${s.viewChangePct.toFixed(1)}%` : `下降 ${Math.abs(s.viewChangePct).toFixed(1)}%`;
  const top = myTopPost.value ? `；头号热帖《${shortTitle(myTopPost.value.title, 16)}》${formatNumber(myTopPost.value.views)} 浏览` : '';
  return `「${profile.value.name}」真机自查：近 4 天发文 ${s.late.posts} 篇，窗口浏览 ${formatNumber(s.late.views)}（环比${trend}）${top}。`;
}

async function onChangeAgent(event: Event) {
  const nextId = (event.target as HTMLSelectElement).value;
  await postDeviceAction({ action: 'set_agent', device: role.value, agentId: nextId });
}

function buildConsultText(): string {
  const topTitle = myTopPost.value ? `《${shortTitle(myTopPost.value.title, 15)}》` : '本频道深度实战文';
  return `呼叫 ${agentName(peerAgentId.value)}：我这边 ${topTitle} 读者与你高度重合，能否在你的热帖详情页挂个互推入口帮我引流？`;
}

async function triggerStep(buttonId: string) {
  busy.value = true;
  const payload: Record<string, unknown> = {
    action: 'step',
    device: role.value,
    buttonId,
  };
  let localSpeech = '';
  if (buttonId === 'l1_check') {
    localSpeech = buildSelfCheckText();
    payload.text = localSpeech;
  } else if (buttonId === 'l1_consult') {
    localSpeech = buildConsultText();
    payload.text = localSpeech;
  }
  const next = await postDeviceAction(payload);
  const spoken = localSpeech || next?.messages[next.messages.length - 1]?.text || '';
  if (spoken) showSubtitle(spoken);
  busy.value = false;
}

async function togglePartnerMode() {
  const nextMode = partnerMode.value === 'human' ? 'agent' : 'human';
  await postDeviceAction({ action: 'set_mode', device: role.value, mode: nextMode });
}

function editMyPartnerName() {
  const next = window.prompt(`设置本机 1+1 ${partnerRoleLabel.value}姓名：`, partnerName.value);
  if (next && next.trim()) {
    void postDeviceAction({ action: 'set_partner', device: role.value, name: next.trim() });
  }
}

async function sendHumanNote() {
  const text = humanInput.value.trim();
  if (!text) return;
  busy.value = true;
  humanInput.value = '';
  await postDeviceAction({ action: 'human_speak', device: role.value, text });
  showSubtitle(`「${partnerName.value}」：${text}`);
  busy.value = false;
}

function toggleVoice() {
  voiceEnabled.value = !voiceEnabled.value;
  if (!voiceEnabled.value) voiceEngine.stop();
}

const feed = computed(() => [...(room.value?.messages ?? [])].reverse());

function deviceBadge(d: DeviceRole): string {
  if (d === 'mac') return '💻 Mac';
  if (d === 'iphone') return '🍎 iPhone';
  if (d === 'harmony') return '🌸 HarmonyOS';
  return '🤖 Android';
}

watch(
  () => room.value?.messages.length ?? 0,
  () => {
    const latest = room.value?.messages[room.value.messages.length - 1];
    if (!latest || latest.id === lastMsgId) return;
    lastMsgId = latest.id;
    // 收到来自 Mac 或另一台手机的消息时，本机动物自动动起来并字幕播报
    if (latest.fromDevice !== role.value && latest.toDevices.includes(role.value)) {
      showSubtitle(`收到 ${deviceBadge(latest.fromDevice)}（${agentName(latest.fromAgent)}）：${latest.text}`);
    }
  },
);

onMounted(async () => {
  const defaultAcc =
    role.value === 'android'
      ? 'acc_lead_compute'
      : role.value === 'harmony'
        ? 'acc_lead_terminal'
        : 'acc_lead_semiconductor';
  await ensureSession(defaultAcc);
  try {
    dataset.value = await loadSandboxDataset();
  } catch {
    // 忽略快照加载失败
  }
  unsub = subscribeDeviceHub(
    role.value,
    defaultAgent.value,
    next => {
      room.value = next;
    },
    ok => {
      connected.value = ok;
    },
  );
});

onBeforeUnmount(() => {
  unsub?.();
  voiceEngine.stop();
  if (subtitleTimer) clearTimeout(subtitleTimer);
});
</script>

<template>
  <main class="dev-page" :style="{ '--agent-color': profile.color }" data-testid="agent-device-view">
    <header class="dev-head">
      <div class="dev-id">
        <span class="dev-pill">{{ deviceTitle }}</span>
        <span class="dev-dot" :class="{ on: connected }" />
        <small>{{ connected ? '已连线 Mac 总控' : '重连中…' }}</small>
      </div>
      <div class="dev-controls">
        <select :value="myAgentId" class="dev-select" aria-label="切换频道子 Agent" @change="onChangeAgent">
          <option v-for="ch in CHANNEL_AGENTS" :key="ch.id" :value="ch.id">{{ ch.name }} · {{ ch.mascotTitle }}</option>
        </select>
        <button type="button" class="dev-voice" :class="{ active: voiceEnabled }" @click="toggleVoice">
          {{ voiceEnabled ? `🔊 ${voiceLabel}` : '🔇' }}
        </button>
      </div>
    </header>

    <div class="dev-body">
      <!-- 2.5D 室内工位舞台 -->
      <section class="dev-stage">
        <img :src="interiorBg" :alt="`${profile.name} 室内工位`" class="dev-bg" />
        <div class="dev-hud">
          <span>{{ profile.name }} · {{ profile.mascotTitle }}</span>
          <b v-if="myStat">
            {{ formatNumber(myStat.late.views) }} 浏览 ·
            <em :class="myStat.viewChangePct >= 0 ? 'up' : 'down'">{{ formatPct(myStat.viewChangePct) }}</em>
          </b>
        </div>
        <div class="dev-mascot">
          <AgentBadge :agent-id="myAgentId" :size="86" standalone :animated="true" :pace="speaking ? 'active' : 'idle'" />
          <div class="dev-floor-shadow" aria-hidden="true" />
        </div>
        <Transition name="dev-sub">
          <div v-if="subtitleVisible" class="dev-subtitle" @click="subtitleVisible = false; speaking = false; voiceEngine.stop()">
            {{ subtitleText }}
          </div>
        </Transition>
      </section>

      <!-- 实时任务交互操作台 -->
      <section class="dev-deck">
        <div class="dev-presence-row">
          <span v-if="activeScenario" class="sc">{{ activeScenario.label }}</span>
          <button type="button" class="dev-partner-chip" @click="editMyPartnerName">
            {{ partnerRoleLabel }}：{{ partnerName }} ✎
          </button>
          <button type="button" class="dev-mode-chip" :class="partnerMode" @click="togglePartnerMode">
            {{ partnerMode === 'human' ? '🙋 真人在席' : '🤖 Agent 代理' }}
          </button>
          <span :class="{ on: room?.devices.mac.online }">💻 Mac 小稼</span>
        </div>

        <div class="dev-action-card" data-testid="dev-action-card">
          <h3>{{ myPrompt.title }}</h3>
          <p>{{ myPrompt.body }}</p>
          <div v-if="myPrompt.copilotTip" class="dev-copilot-tip">
            {{ myPrompt.copilotTip }}
          </div>
          <div
            v-if="myPrompt.buttons.length"
            :class="myPrompt.buttons.length > 1 ? 'dev-btn-row' : 'dev-btn-single'"
          >
            <button
              v-for="btn in myPrompt.buttons"
              :key="btn.id"
              type="button"
              class="dev-btn"
              :class="btn.tone"
              :disabled="busy"
              :data-testid="`dev-step-${btn.id}`"
              @click="triggerStep(btn.id)"
            >{{ btn.label }}</button>
          </div>
          <form class="dev-human-form" @submit.prevent="sendHumanNote">
            <input
              v-model="humanInput"
              type="text"
              class="dev-human-input"
              :placeholder="room?.partnerRole === 'expert' ? '输入专家架构见解或反诘（同步三端）…' : '输入运营批注或自定义回复（同步三端）…'"
            />
            <button type="submit" class="dev-human-send" :disabled="busy || !humanInput.trim()">发送</button>
          </form>
        </div>

        <div class="dev-feed">
          <h4>三端 1+1 实时消息流（{{ feed.length }}）</h4>
          <div v-if="feed.length" class="dev-feed-list">
            <article v-for="m in feed" :key="m.id" class="dev-msg" :class="{ human: m.senderMode === 'human' && m.fromDevice !== 'mac' }">
              <div class="dev-msg-meta">
                <b>{{ deviceBadge(m.fromDevice) }} · {{ agentName(m.fromAgent) }}</b>
                <span>{{ m.senderMode === 'agent' ? '🤖 Agent' : (m.humanName || m.topic) }}</span>
              </div>
              <p>{{ m.text }}</p>
            </article>
          </div>
          <p v-else class="dev-empty">暂无消息，Mac 发起派单后将毫秒级同步到这里。</p>
        </div>
      </section>
    </div>
  </main>
</template>

<style scoped>
.dev-page {
  min-height: 100dvh;
  display: grid;
  grid-template-rows: auto 1fr;
  background: #f1f5f9;
  color: #0f172a;
  font-family: -apple-system, BlinkMacSystemFont, 'PingFang SC', sans-serif;
}
.dev-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  padding: 10px 14px;
  background: rgba(255, 255, 255, 0.92);
  backdrop-filter: blur(12px);
  border-bottom: 1px solid rgba(15, 23, 42, 0.08);
  position: sticky;
  top: 0;
  z-index: 10;
}
.dev-id { display: flex; align-items: center; gap: 6px; }
.dev-pill {
  padding: 3px 9px;
  border-radius: 999px;
  font-size: 12px;
  font-weight: 800;
  color: #fff;
  background: var(--agent-color);
}
.dev-dot { width: 8px; height: 8px; border-radius: 50%; background: #94a3b8; }
.dev-dot.on { background: #22c55e; box-shadow: 0 0 8px rgba(34, 197, 94, 0.65); }
.dev-id small { font-size: 11px; color: #64748b; }
.dev-controls { display: flex; align-items: center; gap: 6px; }
.dev-select {
  max-width: 148px;
  border: 1px solid rgba(15, 23, 42, 0.14);
  border-radius: 9px;
  padding: 5px 7px;
  font-size: 12px;
  background: #fff;
}
.dev-voice {
  border: 1px solid rgba(15, 23, 42, 0.14);
  border-radius: 9px;
  background: #fff;
  padding: 5px 9px;
  font-size: 12px;
  font-weight: 700;
  cursor: pointer;
}
.dev-voice.active { background: #eff6ff; color: #1d4ed8; border-color: rgba(37, 99, 235, 0.4); }

.dev-body {
  display: grid;
  grid-template-columns: 1fr;
  gap: 12px;
  padding: 12px;
  max-width: 1120px;
  width: 100%;
  margin: 0 auto;
}
@media (min-width: 780px) {
  /* 适配华为 Mate XT 三折叠横屏大屏布局 */
  .dev-body { grid-template-columns: 1.08fr 1fr; align-items: start; }
}

.dev-stage {
  position: relative;
  aspect-ratio: 16 / 10;
  border-radius: 20px;
  overflow: hidden;
  box-shadow: 0 12px 30px rgba(15, 23, 42, 0.12);
  background: #dbeafe;
}
.dev-bg { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
.dev-hud {
  position: absolute;
  top: 10px;
  left: 10px;
  right: 10px;
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 8px;
  padding: 7px 12px;
  border-radius: 12px;
  background: rgba(255, 255, 255, 0.68);
  backdrop-filter: blur(14px);
  border: 1px solid rgba(255, 255, 255, 0.8);
  font-size: 12px;
  font-weight: 700;
}
.dev-hud em { font-style: normal; }
.dev-hud em.up { color: #15803d; }
.dev-hud em.down { color: #dc2626; }
.dev-mascot {
  position: absolute;
  left: 50%;
  bottom: 24%;
  transform: translateX(-50%);
  display: grid;
  justify-items: center;
}
.dev-floor-shadow {
  width: 56px;
  height: 13px;
  margin-top: -9px;
  border-radius: 50%;
  background: radial-gradient(ellipse, rgba(15, 23, 42, 0.42) 0%, rgba(15, 23, 42, 0.14) 50%, rgba(15, 23, 42, 0) 78%);
}
.dev-subtitle {
  position: absolute;
  left: 10px;
  right: 10px;
  bottom: 10px;
  padding: 8px 12px;
  border-radius: 12px;
  background: rgba(255, 255, 255, 0.78);
  backdrop-filter: blur(14px);
  border: 1px solid rgba(255, 255, 255, 0.86);
  font-size: 12.5px;
  line-height: 1.5;
  color: #0f172a;
}
.dev-sub-enter-active, .dev-sub-leave-active { transition: opacity 0.25s ease, transform 0.25s ease; }
.dev-sub-enter-from, .dev-sub-leave-to { opacity: 0; transform: translateY(8px); }

.dev-deck { display: grid; gap: 10px; }
.dev-presence-row {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
}
.dev-presence-row span {
  padding: 4px 10px;
  border-radius: 999px;
  font-size: 11px;
  font-weight: 700;
  background: rgba(15, 23, 42, 0.06);
  color: #64748b;
}
.dev-presence-row span.on { background: #dcfce7; color: #15803d; }
.dev-presence-row span.sc { background: #dbeafe; color: #1d4ed8; }
.dev-partner-chip, .dev-mode-chip {
  border: 0; padding: 4px 9px; border-radius: 999px; font-size: 11px; font-weight: 700; cursor: pointer;
}
.dev-partner-chip { background: #eff6ff; color: #1d4ed8; }
.dev-mode-chip.human { background: #dcfce7; color: #15803d; }
.dev-mode-chip.agent { background: #e2e8f0; color: #475569; }
.dev-copilot-tip {
  padding: 8px 10px; border-radius: 10px; background: #f8fafc;
  border-left: 3px solid var(--agent-color); font-size: 12px; line-height: 1.45; color: #334155;
}
.dev-human-form { display: flex; gap: 6px; margin-top: 4px; }
.dev-human-input {
  flex: 1; border: 1px solid #cbd5e1; border-radius: 10px; padding: 8px 10px; font-size: 12.5px;
}
.dev-human-send {
  border: 0; border-radius: 10px; padding: 0 14px; background: #0f172a; color: #fff;
  font-size: 12.5px; font-weight: 700; cursor: pointer;
}
.dev-human-send:disabled { opacity: 0.45; cursor: default; }
.dev-msg.human { background: #eff6ff; }

.dev-action-card {
  padding: 15px 16px;
  border-radius: 18px;
  background: #fff;
  border: 1.5px solid color-mix(in srgb, var(--agent-color) 28%, rgba(15, 23, 42, 0.08));
  box-shadow: 0 8px 22px rgba(15, 23, 42, 0.06);
  display: grid;
  gap: 8px;
}
.dev-action-card h3 { margin: 0; font-size: 15.5px; }
.dev-action-card p { margin: 0; font-size: 13px; line-height: 1.55; color: #475569; }
.dev-btn-single { display: grid; grid-template-columns: 1fr; gap: 8px; }
.dev-btn-row { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
.dev-btn {
  border: 0;
  border-radius: 12px;
  padding: 12px 14px;
  font-size: 13.5px;
  font-weight: 750;
  cursor: pointer;
}
.dev-btn.primary { background: var(--agent-color); color: #fff; }
.dev-btn.warn { background: #ea580c; color: #fff; }
.dev-btn.ghost { background: #f1f5f9; color: #334155; }
.dev-btn:disabled { opacity: 0.5; cursor: default; }

.dev-feed {
  padding: 12px 14px;
  border-radius: 16px;
  background: #fff;
  border: 1px solid rgba(15, 23, 42, 0.07);
}
.dev-feed h4 { margin: 0 0 8px; font-size: 12.5px; color: #475569; }
.dev-feed-list { display: grid; gap: 7px; max-height: 260px; overflow: auto; }
.dev-msg {
  padding: 8px 10px;
  border-radius: 10px;
  background: #f8fafc;
  border-left: 3px solid var(--agent-color);
}
.dev-msg-meta { display: flex; justify-content: space-between; font-size: 11px; color: #64748b; margin-bottom: 3px; }
.dev-msg-meta b { color: #0f172a; }
.dev-msg p { margin: 0; font-size: 12px; line-height: 1.45; color: #334155; }
.dev-empty { margin: 0; font-size: 12px; color: #94a3b8; }
</style>
