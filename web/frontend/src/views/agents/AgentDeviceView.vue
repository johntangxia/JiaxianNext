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
import AgentBadge from './AgentBadge.vue';

const route = useRoute();
const role = computed<'iphone' | 'android'>(() =>
  String(route.query.role || '').toLowerCase() === 'android' ? 'android' : 'iphone',
);

const defaultAgent = computed<AgentId>(() => {
  const q = String(route.query.agent || '').trim();
  if (q && CHANNEL_AGENTS.some(a => a.id === q)) return q;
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

const deviceTitle = computed(() => (role.value === 'iphone' ? '🍎 iPhone 终端' : '🤖 Android 终端'));
const phase = computed(() => room.value?.phase ?? 'idle');

const myChecked = computed(() => (role.value === 'iphone' ? Boolean(room.value?.iphoneChecked) : Boolean(room.value?.androidChecked)));
const myAcked = computed(() => (role.value === 'iphone' ? Boolean(room.value?.iphoneAcked) : Boolean(room.value?.androidAcked)));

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

async function sendSelfCheck() {
  busy.value = true;
  const text = buildSelfCheckText();
  await postDeviceAction({ action: 'device_self_check', device: role.value, text });
  showSubtitle(text);
  busy.value = false;
}

async function sendConsult() {
  busy.value = true;
  const topTitle = myTopPost.value ? `《${shortTitle(myTopPost.value.title, 15)}》` : '本频道深度实战文';
  const text = `呼叫 ${agentName(peerAgentId.value)}：我这边 ${topTitle} 读者与你高度重合，能否在你的热帖详情页挂个互推入口帮我引流？`;
  await postDeviceAction({ action: 'iphone_consult', text });
  showSubtitle(text);
  busy.value = false;
}

async function sendAndroidReply(choice: 'mutual' | 'move') {
  busy.value = true;
  const peerName = agentName(peerAgentId.value);
  const text =
    choice === 'move'
      ? `「${profile.value.name}」回复 ${peerName}：我可以帮你导流，但建议把你的硬核文章直接搬运发到「${profile.value.name}」频道，曝光会更大！`
      : `「${profile.value.name}」回复 ${peerName}：完全支持！我今天就在头号热帖详情页挂上「${peerName}」推荐链接，助你读者回流！`;
  await postDeviceAction({ action: 'android_reply', choice, text });
  showSubtitle(text);
  busy.value = false;
}

async function sendAck() {
  busy.value = true;
  const text =
    role.value === 'iphone'
      ? `「${profile.value.name}」（iPhone）已收到小稼审批指令，本周补更与互推文案立即启动！`
      : `「${profile.value.name}」（Android）已收到小稼审批指令，详情页推荐位今天即刻上线！`;
  await postDeviceAction({ action: 'device_ack', device: role.value, text });
  showSubtitle(text);
  busy.value = false;
}

function toggleVoice() {
  voiceEnabled.value = !voiceEnabled.value;
  if (!voiceEnabled.value) voiceEngine.stop();
}

const feed = computed(() => [...(room.value?.messages ?? [])].reverse());

function deviceBadge(d: DeviceRole): string {
  return d === 'mac' ? '💻 Mac' : d === 'iphone' ? '🍎 iPhone' : '🤖 Android';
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
          <AgentBadge :agent-id="myAgentId" :size="126" :animated="speaking" />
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
          <span :class="{ on: room?.devices.mac.online }">💻 Mac 小稼 {{ room?.devices.mac.online ? '在线' : '离线' }}</span>
          <span :class="{ on: room?.devices.iphone.online }">🍎 iPhone {{ agentName(room?.devices.iphone.agentId ?? 'semiconductor') }}</span>
          <span :class="{ on: room?.devices.android.online }">🤖 Android {{ agentName(room?.devices.android.agentId ?? 'compute') }}</span>
        </div>

        <div class="dev-action-card" data-testid="dev-action-card">
          <template v-if="phase === 'idle'">
            <h3>在岗值守中</h3>
            <p>等待 Mac 总控（小稼）发起三端协同派单。当前只读「{{ profile.name }}」本频道数据。</p>
          </template>

          <template v-else-if="phase === 'dispatched'">
            <h3>📡 收到 Mac 小稼派单！</h3>
            <p v-if="!myChecked">请立即基于 OpenGauss 真实快照完成「{{ profile.name }}」自查并上报小稼。</p>
            <p v-else>✅ 你已上报自查结果，正在等待另一台手机（{{ agentName(peerAgentId) }}）完成自查…</p>
            <button
              v-if="!myChecked"
              type="button"
              class="dev-btn primary"
              :disabled="busy"
              data-testid="dev-self-check-btn"
              @click="sendSelfCheck"
            >📊 上报「{{ profile.name }}」真实自查</button>
          </template>

          <template v-else-if="phase === 'self-checked'">
            <template v-if="role === 'iphone'">
              <h3>💬 跨端协同：咨询 Android</h3>
              <p>双机自查已完成！现在直接向 Android（{{ agentName(peerAgentId) }}）发起跨频道互推咨询（自动抄送 Mac 小稼）。</p>
              <button
                type="button"
                class="dev-btn primary"
                :disabled="busy"
                data-testid="dev-consult-btn"
                @click="sendConsult"
              >💬 向 Android（{{ agentName(peerAgentId) }}）发起互推咨询</button>
            </template>
            <template v-else>
              <h3>⏳ 等待 iPhone 发起咨询</h3>
              <p>双机自查已完成，等待 iPhone（{{ agentName(peerAgentId) }}）向你发起跨频道协商…</p>
            </template>
          </template>

          <template v-else-if="phase === 'consulted'">
            <template v-if="role === 'android'">
              <h3>🤝 收到 iPhone（{{ agentName(peerAgentId) }}）跨端咨询</h3>
              <p>你可以现场二选一回复——选「提议搬运」将触发 Mac 总控小稼介入仲裁！</p>
              <div class="dev-btn-row">
                <button
                  type="button"
                  class="dev-btn primary"
                  :disabled="busy"
                  data-testid="dev-reply-mutual-btn"
                  @click="sendAndroidReply('mutual')"
                >🤝 同意详情页互推</button>
                <button
                  type="button"
                  class="dev-btn warn"
                  :disabled="busy"
                  data-testid="dev-reply-move-btn"
                  @click="sendAndroidReply('move')"
                >📦 提议搬运（触发仲裁）</button>
              </div>
            </template>
            <template v-else>
              <h3>⏳ 等待 Android 回复</h3>
              <p>咨询已发出并抄送 Mac 小稼，等待 Android（{{ agentName(peerAgentId) }}）回应…</p>
            </template>
          </template>

          <template v-else-if="phase === 'replied'">
            <h3>⚖️ 等待 Mac 总控小稼仲裁</h3>
            <p>两台手机已完成协商，Mac 上的总 Agent 小稼正在汇总双方意见并准备仲裁。</p>
          </template>

          <template v-else-if="phase === 'pending-approval'">
            <h3>🏛️ 等待 Mac VIP 岛人工审批</h3>
            <p>小稼已形成最终联合方案并提交 VIP 岛，等待运营负责人在 Mac 上拍板。</p>
          </template>

          <template v-else-if="phase === 'approved'">
            <h3>🚀 方案已批准，下发执行！</h3>
            <p v-if="!myAcked">VIP 岛已批准联合方案，请确认接收并发送执行回执给 Mac 小稼。</p>
            <p v-else>✅ 你已发送执行回执，等待另一台手机确认…</p>
            <button
              v-if="!myAcked"
              type="button"
              class="dev-btn primary"
              :disabled="busy"
              data-testid="dev-ack-btn"
              @click="sendAck"
            >🫡 发送执行回执</button>
          </template>

          <template v-else>
            <h3>✅ 本次三端协同已闭环</h3>
            <p>{{ room?.decision === 'rejected' ? '方案已暂缓，已安全回岗值守。' : '三端协同任务已全部生效执行，等待 Mac 发起下一轮演练。' }}</p>
          </template>
        </div>

        <div class="dev-feed">
          <h4>三端实时消息流（{{ feed.length }}）</h4>
          <div v-if="feed.length" class="dev-feed-list">
            <article v-for="m in feed" :key="m.id" class="dev-msg">
              <div class="dev-msg-meta">
                <b>{{ deviceBadge(m.fromDevice) }} · {{ agentName(m.fromAgent) }}</b>
                <span>{{ m.topic }}</span>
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
  bottom: 44px;
  transform: translateX(-50%);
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
