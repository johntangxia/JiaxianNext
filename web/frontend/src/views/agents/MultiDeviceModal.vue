<script setup lang="ts">
import { computed, onBeforeUnmount, ref, watch } from 'vue';
import QRCode from 'qrcode';
import { agentName, type AgentId } from '../../agents/roster';
import { formatNumber, formatPct, type SandboxDataset } from '../../agents/sandboxData';
import {
  postDeviceAction,
  subscribeDeviceHub,
  type DeviceRole,
  type MultiDeviceRoomState,
} from '../../agents/multiDeviceClient';
import { useAgentPermissions } from '../../agents/useAgentPermissions';
import { useSeminarA2A } from '../../agents/useSeminarA2A';

const props = defineProps<{
  modelValue: boolean;
  dataset: SandboxDataset | null;
}>();

const emit = defineEmits<{
  (e: 'update:modelValue', value: boolean): void;
  (e: 'highlight-agent', id: AgentId): void;
  (e: 'sync-participants', payload: { participants: AgentId[]; phase: string; partnerRole: 'ops' | 'expert' }): void;
}>();

const open = computed({
  get: () => props.modelValue,
  set: v => emit('update:modelValue', v),
});
const perms = useAgentPermissions();
const sem = useSeminarA2A();

const room = ref<MultiDeviceRoomState | null>(null);
const connected = ref(false);
const busy = ref(false);
const copiedSummary = ref(false);
const activeGroup = ref<'ops' | 'strategy' | 'research'>('ops');
const iphoneQr = ref('');
const androidQr = ref('');
const harmonyQr = ref('');
let unsub: (() => void) | null = null;
let lastMsgId = '';

const iphoneAgent = computed(() => room.value?.devices.iphone.agentId ?? 'semiconductor');
const androidAgent = computed(() => room.value?.devices.android.agentId ?? 'compute');
const harmonyAgent = computed(() => room.value?.devices.harmony?.agentId ?? 'terminal');
const phase = computed(() => room.value?.phase ?? 'idle');
const scenarioId = computed(() => room.value?.scenarioId ?? 'l1');
const scenarios = computed(() => room.value?.scenarios ?? []);
const groupedScenarios = computed(() => scenarios.value.filter(s => s.group === activeGroup.value));
const activeScenario = computed(() => scenarios.value.find(s => s.id === scenarioId.value) ?? scenarios.value[0]);
const partnerRoleLabel = computed(() => (room.value?.partnerRole === 'expert' ? '🎓 邀约专家' : '👤 领域运营'));
const macPrompt = computed(() => room.value?.prompts?.mac ?? null);
const summaryCard = computed(() => room.value?.summaryCard ?? null);
const hasPendingPhoneAction = computed(() => {
  const p = room.value?.prompts;
  if (!p) return false;
  return (
    (p.iphone?.buttons?.length ?? 0) > 0 ||
    (p.android?.buttons?.length ?? 0) > 0 ||
    (p.harmony?.buttons?.length ?? 0) > 0
  );
});

const baseOrigin = computed(() => {
  const ip = room.value?.lanIp || window.location.hostname || '127.0.0.1';
  const port = window.location.port ? `:${window.location.port}` : '';
  return `${window.location.protocol}//${ip}${port}`;
});

const iphoneUrl = computed(() => `${baseOrigin.value}/agent-device?role=iphone&agent=${iphoneAgent.value}`);
const androidUrl = computed(() => `${baseOrigin.value}/agent-device?role=android&agent=${androidAgent.value}`);
const harmonyUrl = computed(() => `${baseOrigin.value}/agent-device?role=harmony&agent=${harmonyAgent.value}`);

async function refreshQrs() {
  try {
    iphoneQr.value = await QRCode.toDataURL(iphoneUrl.value, { width: 176, margin: 1, color: { dark: '#0f172a', light: '#ffffff' } });
    androidQr.value = await QRCode.toDataURL(androidUrl.value, { width: 176, margin: 1, color: { dark: '#0f172a', light: '#ffffff' } });
    harmonyQr.value = await QRCode.toDataURL(harmonyUrl.value, { width: 176, margin: 1, color: { dark: '#0f172a', light: '#ffffff' } });
  } catch {
    // 忽略二维码生成异常
  }
}

watch([iphoneUrl, androidUrl, harmonyUrl], () => void refreshQrs(), { immediate: true });

watch(
  () => props.modelValue,
  visible => {
    if (visible && !unsub) {
      unsub = subscribeDeviceHub(
        'mac',
        'xiaojia',
        next => {
          room.value = next;
          if (next.scenarioGroup) activeGroup.value = next.scenarioGroup;
          emit('sync-participants', {
            participants: next.participants ?? [],
            phase: next.phase,
            partnerRole: next.partnerRole ?? 'ops',
          });
          const latest = next.messages[next.messages.length - 1];
          if (latest && latest.id !== lastMsgId) {
            lastMsgId = latest.id;
            emit('highlight-agent', latest.fromAgent);
          }
        },
        ok => {
          connected.value = ok;
        },
      );
      void refreshQrs();
    } else if (!visible && unsub) {
      unsub();
      unsub = null;
    }
  },
  { immediate: true },
);

onBeforeUnmount(() => {
  unsub?.();
  unsub = null;
});

async function runAction(payload: Record<string, unknown>) {
  busy.value = true;
  await postDeviceAction(payload);
  busy.value = false;
}

function runMacStep(buttonId: string) {
  if (scenarioId.value === 'l1' && buttonId === 'start') {
    const ipName = agentName(iphoneAgent.value);
    const anName = agentName(androidAgent.value);
    const ipStat = props.dataset?.channels[iphoneAgent.value];
    const anStat = props.dataset?.channels[androidAgent.value];
    const ipHint = ipStat ? `（窗口浏览 ${formatNumber(ipStat.late.views)}，${formatPct(ipStat.viewChangePct)}）` : '';
    const anHint = anStat ? `（窗口浏览 ${formatNumber(anStat.late.views)}，${formatPct(anStat.viewChangePct)}）` : '';
    void runAction({
      action: 'step',
      device: 'mac',
      buttonId,
      text: `Mac 总控小稼派单：请 iPhone（${ipName}${ipHint}）与 Android（${anName}${anHint}）立即各自开展本频道真实数据自查并汇报！`,
    });
    return;
  }
  void runAction({ action: 'step', device: 'mac', buttonId });
}

function switchScenario(nextId: string) {
  if (nextId === scenarioId.value) return;
  void runAction({ action: 'switch_scenario', scenarioId: nextId });
}

function assistPhoneStep() {
  void runAction({ action: 'assist' });
}

function editPartnerName(device: 'iphone' | 'android' | 'harmony') {
  const cur = room.value?.devices[device]?.partnerName ?? '';
  const devLabel = device === 'iphone' ? 'iPhone' : device === 'harmony' ? 'HarmonyOS' : 'Android';
  const next = window.prompt(`修改 ${devLabel} 的 1+1 真人搭档姓名：`, cur);
  if (next && next.trim()) {
    void runAction({ action: 'set_partner', device, name: next.trim() });
  }
}

async function copySummaryCard() {
  const card = summaryCard.value;
  if (!card) return;
  const lines = [
    card.title,
    `场景：${card.scenarioLabel}`,
    `1+1 参会名单：${card.partners.map(p => `${p.agentName}（${p.humanName}·${p.mode === 'human' ? '真人在席' : 'Agent代理'}）`).join('、')}`,
    `核心共识：${card.consensus}`,
    '行动与分工：',
    ...card.actions.map((a, i) => `${i + 1}. ${a}`),
  ];
  try {
    await navigator.clipboard.writeText(lines.join('\n'));
    copiedSummary.value = true;
    setTimeout(() => { copiedSummary.value = false; }, 2200);
  } catch {
    // 忽略剪贴板权限异常
  }
}

function selectGroup(group: 'ops' | 'strategy' | 'research') {
  activeGroup.value = group;
  const first = scenarios.value.find(s => s.group === group);
  if (first && first.id !== scenarioId.value) {
    switchScenario(first.id);
  }
}

function deviceBadge(d: DeviceRole): string {
  if (d === 'mac') return '💻 Mac';
  if (d === 'iphone') return '🍎 iPhone';
  if (d === 'harmony') return '🌸 HarmonyOS';
  return '🤖 Android';
}

const feed = computed(() => [...(room.value?.messages ?? [])].reverse());
</script>

<template>
  <el-dialog
    v-model="open"
    width="960px"
    style="max-width: 96vw"
    title="📱 四端真机多 Agent 协同联机（Mac 总控 × iPhone × Android × HarmonyOS）"
    append-to-body
  >
    <div class="md-wrap" data-testid="multi-device-modal">
      <div class="md-banner">
        <span class="md-dot" :class="{ on: connected }" />
        <b>{{ connected ? '局域网实时协同中枢已就绪' : '正在连接本地协同中枢…' }}</b>
        <small>同一 Wi-Fi 下，用 iPhone、华为 Mate XT（Android）与 Mate 90 Pro Max（HarmonyOS）扫码或直连即可四端同屏协同</small>
      </div>

      <!-- 三大业务板块 × 13 套 1+1 场景一键切换（需 sandbox.dispatch 权限） -->
      <div v-if="scenarios.length && perms.canDispatchSandbox.value" class="md-scenarios" data-testid="md-scenario-switcher">
        <div class="md-group-tabs">
          <button type="button" class="md-group-tab" :class="{ active: activeGroup === 'ops' }" @click="selectGroup('ops')">📡 运营协同（L1–L5 · Agent+运营）</button>
          <button type="button" class="md-group-tab" :class="{ active: activeGroup === 'strategy' }" @click="selectGroup('strategy')">🚀 AI 战略方案（A1–A4 · 4–7域专家）</button>
          <button type="button" class="md-group-tab" :class="{ active: activeGroup === 'research' }" @click="selectGroup('research')">🔬 专项课题（R1/R3/R4/R5 · 专家）</button>
        </div>
        <div class="md-scenario-pills">
          <button
            v-for="s in groupedScenarios"
            :key="s.id"
            type="button"
            class="md-sc-pill"
            :class="{ active: s.id === scenarioId }"
            :disabled="busy"
            :data-testid="`md-sc-${s.id}`"
            @click="switchScenario(s.id)"
          >{{ s.label }}</button>
        </div>
        <p v-if="activeScenario" class="md-sc-desc">
          <b>{{ activeScenario.title }}</b>：{{ activeScenario.desc }}
          <span v-if="activeScenario.participants.length > 2" class="md-council-tag">
            参研 {{ activeScenario.participants.length }} 域：{{ activeScenario.participants.map(id => agentName(id)).join(' · ') }}
          </span>
        </p>
      </div>

      <!-- 双二维码认领区 -->
      <div class="md-qr-grid">
        <article class="md-card">
          <div class="md-card-head">
            <strong>🍎 iPhone · 1+1 主席 1</strong>
            <span class="md-status" :class="{ on: room?.devices.iphone.online }">
              {{ room?.devices.iphone.online ? '● 已联机' : '○ 待扫码' }}
            </span>
          </div>
          <p class="md-role">
            <b>{{ agentName(iphoneAgent) }} Agent</b> ×
            <button type="button" class="md-partner-edit" @click="editPartnerName('iphone')">
              {{ partnerRoleLabel }}：{{ room?.devices.iphone.partnerName || '未命名' }} ✎
            </button>
            <span class="md-mode-tag" :class="room?.devices.iphone.partnerMode ?? 'human'">
              {{ room?.devices.iphone.partnerMode === 'agent' ? '🤖 Agent 代理' : '🙋 真人在席' }}
            </span>
          </p>
          <div class="md-qr-box">
            <img v-if="iphoneQr" :src="iphoneQr" alt="iPhone 扫码认领二维码" />
          </div>
          <a :href="iphoneUrl" target="_blank" rel="noopener" class="md-url">{{ iphoneUrl }} ↗</a>
        </article>

        <article class="md-card">
          <div class="md-card-head">
            <strong>🤖 Android · 1+1 主席 2</strong>
            <span class="md-status" :class="{ on: room?.devices.android.online }">
              {{ room?.devices.android.online ? '● 已联机' : '○ 待扫码' }}
            </span>
          </div>
          <p class="md-role">
            <b>{{ agentName(androidAgent) }} Agent</b> ×
            <button type="button" class="md-partner-edit" @click="editPartnerName('android')">
              {{ partnerRoleLabel }}：{{ room?.devices.android.partnerName || '未命名' }} ✎
            </button>
            <span class="md-mode-tag" :class="room?.devices.android.partnerMode ?? 'human'">
              {{ room?.devices.android.partnerMode === 'agent' ? '🤖 Agent 代理' : '🙋 真人在席' }}
            </span>
          </p>
          <div class="md-qr-box">
            <img v-if="androidQr" :src="androidQr" alt="Android 扫码认领二维码" />
          </div>
          <a :href="androidUrl" target="_blank" rel="noopener" class="md-url">{{ androidUrl }} ↗</a>
        </article>

        <article class="md-card" data-testid="md-card-harmony">
          <div class="md-card-head">
            <strong>🌸 HarmonyOS · 1+1 主席 3</strong>
            <span class="md-status" :class="{ on: room?.devices.harmony?.online }">
              {{ room?.devices.harmony?.online ? '● 已联机' : '○ 待联机' }}
            </span>
          </div>
          <p class="md-role">
            <b>{{ agentName(harmonyAgent) }} Agent</b> ×
            <button type="button" class="md-partner-edit" @click="editPartnerName('harmony')">
              {{ partnerRoleLabel }}：{{ room?.devices.harmony?.partnerName || '叶明瑶' }} ✎
            </button>
            <span class="md-mode-tag" :class="room?.devices.harmony?.partnerMode ?? 'human'">
              {{ room?.devices.harmony?.partnerMode === 'agent' ? '🤖 Agent 代理' : '🙋 真人在席' }}
            </span>
          </p>
          <div class="md-qr-box">
            <img v-if="harmonyQr" :src="harmonyQr" alt="HarmonyOS 扫码认领二维码" />
          </div>
          <a :href="harmonyUrl" target="_blank" rel="noopener" class="md-url">{{ harmonyUrl }} ↗</a>
        </article>
      </div>

      <!-- Mac 总控操作台 -->
      <div class="md-console">
        <div class="md-console-head">
          <strong>💻 Mac 总控（小稼）指挥台</strong>
          <span class="md-phase">{{ activeScenario?.label ?? 'L1' }} · {{ phase }}</span>
        </div>

        <div v-if="macPrompt" class="md-prompt-box">
          <b>{{ macPrompt.title }}</b>
          <p>{{ macPrompt.body }}</p>
        </div>

        <div v-if="perms.canDispatchSandbox.value" class="md-actions">
          <button
            v-for="btn in macPrompt?.buttons ?? []"
            :key="btn.id"
            type="button"
            class="md-btn"
            :class="btn.tone"
            :disabled="busy"
            :data-testid="`md-step-${btn.id}`"
            @click="runMacStep(btn.id)"
          >{{ btn.label }}</button>

          <button
            v-if="hasPendingPhoneAction"
            type="button"
            class="md-btn warn"
            :disabled="busy"
            data-testid="md-assist-btn"
            @click="assistPhoneStep"
          >🤖 代答下一步（单人演示兜底）</button>

          <button
            v-if="phase !== 'idle'"
            type="button"
            class="md-btn ghost"
            :disabled="busy"
            @click="runAction({ action: 'reset' })"
          >🔄 重置当前场景</button>
        </div>
        <p v-else class="md-sc-desc">当前账号为「{{ perms.manifest.value.roleTierLabel }}」，仅开放查看与本频道 1+1 响应，总控派单由社区管理员（小稼）执行。</p>

        <!-- 闭环结构化产物：《联合运营执行单》 / 《跨领域课题研讨纪要卡》 -->
        <div v-if="summaryCard" class="md-summary-card" data-testid="md-summary-card">
          <div class="md-summary-head">
            <strong>{{ summaryCard.title }}</strong>
            <button type="button" class="md-copy-btn" @click="copySummaryCard">
              {{ copiedSummary ? '✅ 已复制纪要' : '📋 一键复制纪要' }}
            </button>
          </div>
          <p class="md-summary-consensus">{{ summaryCard.consensus }}</p>
          <div class="md-summary-partners">
            <span v-for="p in summaryCard.partners" :key="p.agentId" class="md-sp-chip">
              {{ p.agentName }} × {{ p.humanName }}（{{ p.mode === 'human' ? '真人在席' : 'Agent代理' }}）
            </span>
          </div>
          <ul class="md-summary-actions">
            <li v-for="(act, idx) in summaryCard.actions" :key="idx">{{ act }}</li>
          </ul>
        </div>

        <!-- L2+ 受邀专家 1+1 预研确认观点（来自 A2A 分层研讨闭环） -->
        <div v-if="sem.submittedOrAdopted.value.length" class="md-summary-card" data-testid="md-seminar-insights">
          <div class="md-summary-head">
            <strong>🎓 特邀专家 1+1 确认观点（{{ sem.submittedOrAdopted.value.length }}）</strong>
          </div>
          <ul class="md-summary-actions">
            <li v-for="inv in sem.submittedOrAdopted.value.slice(0, 3)" :key="inv.id">
              <strong>[{{ inv.channelName }} · {{ inv.expertName }}]</strong> 《{{ inv.topic }}》：{{ inv.finalText }}
            </li>
          </ul>
        </div>

        <!-- 三端实时消息流 -->
        <div class="md-feed">
          <div v-if="feed.length" class="md-feed-list">
            <div v-for="m in feed" :key="m.id" class="md-msg" :class="{ human: (m.senderMode === 'human' && m.fromDevice !== 'mac') || m.kind === 'seminar-expert' }">
              <b>{{ m.kind === 'seminar-expert' ? '🎓 L2+ 专家回传' : deviceBadge(m.fromDevice) }} · {{ agentName(m.fromAgent) }}</b>
              <span v-if="m.kind === 'seminar-expert'" class="md-sender-pill human">
                🎓 专家本人确认 · {{ m.humanName || '' }}
              </span>
              <span v-else-if="m.fromDevice !== 'mac'" class="md-sender-pill" :class="m.senderMode ?? 'human'">
                {{ m.senderMode === 'agent' ? '🤖 Agent 代理' : (m.partnerRole === 'expert' ? `🎓 专家亲发 · ${m.humanName || ''}` : `👤 运营亲发 · ${m.humanName || ''}`) }}
              </span>
              <em>{{ m.topic }}</em>
              <p>{{ m.text }}</p>
            </div>
          </div>
          <p v-else class="md-empty">点击上方主按钮启动 1+1 三端实时协同！</p>
        </div>
      </div>
    </div>
  </el-dialog>
</template>

<style scoped>
.md-wrap { display: grid; gap: 14px; color: #0f172a; }
.md-banner {
  display: flex; align-items: center; gap: 8px; flex-wrap: wrap;
  padding: 9px 12px; border-radius: 12px; background: #f1f5f9; font-size: 12.5px;
}
.md-banner small { color: #64748b; }
.md-dot { width: 8px; height: 8px; border-radius: 50%; background: #94a3b8; }
.md-dot.on { background: #22c55e; box-shadow: 0 0 8px rgba(34, 197, 94, 0.7); }

.md-scenarios {
  padding: 10px 12px; border-radius: 14px; background: #f8fafc;
  border: 1px solid rgba(15, 23, 42, 0.08); display: grid; gap: 8px;
}
.md-group-tabs { display: flex; flex-wrap: wrap; gap: 6px; border-bottom: 1px solid rgba(15, 23, 42, 0.08); padding-bottom: 8px; }
.md-group-tab {
  border: 0; border-radius: 9px; padding: 6px 11px; font-size: 12px; font-weight: 800;
  cursor: pointer; background: #e2e8f0; color: #334155;
}
.md-group-tab.active { background: #0f172a; color: #fff; }
.md-council-tag {
  display: inline-block; margin-left: 6px; padding: 1px 7px; border-radius: 6px;
  background: #ede9fe; color: #6d28d9; font-weight: 700; font-size: 11px;
}
.md-partner-edit {
  border: 0; background: #eff6ff; color: #1d4ed8; border-radius: 6px; padding: 2px 6px;
  font-size: 11.5px; font-weight: 700; cursor: pointer;
}
.md-mode-tag {
  margin-left: 5px; font-size: 10.5px; font-weight: 800; padding: 2px 6px; border-radius: 999px;
}
.md-mode-tag.human { background: #dcfce7; color: #15803d; }
.md-mode-tag.agent { background: #f1f5f9; color: #475569; }
.md-summary-card {
  padding: 11px 13px; border-radius: 12px; background: linear-gradient(135deg, #f0f9ff, #f8fafc);
  border: 1.5px solid #93c5fd; display: grid; gap: 7px;
}
.md-summary-head { display: flex; justify-content: space-between; align-items: center; gap: 8px; font-size: 13px; color: #0f172a; }
.md-copy-btn {
  border: 1px solid #2563eb; background: #2563eb; color: #fff; border-radius: 8px;
  padding: 4px 10px; font-size: 11.5px; font-weight: 700; cursor: pointer;
}
.md-summary-consensus { margin: 0; font-size: 12px; color: #1e293b; font-weight: 600; }
.md-summary-partners { display: flex; flex-wrap: wrap; gap: 5px; }
.md-sp-chip { padding: 2px 7px; border-radius: 999px; background: #fff; border: 1px solid #cbd5e1; font-size: 11px; color: #334155; }
.md-summary-actions { margin: 0; padding-left: 18px; font-size: 11.5px; color: #334155; line-height: 1.55; }
.md-msg.human { border-left: 3px solid #2563eb; background: #eff6ff; }
.md-sender-pill {
  display: inline-block; margin-right: 6px; padding: 1px 6px; border-radius: 999px;
  font-size: 10.5px; font-weight: 700;
}
.md-sender-pill.human { background: #2563eb; color: #fff; }
.md-sender-pill.agent { background: #e2e8f0; color: #475569; }
.md-scenario-pills { display: flex; flex-wrap: wrap; gap: 6px; }
.md-sc-pill {
  border: 1px solid rgba(15, 23, 42, 0.14); border-radius: 999px; padding: 6px 12px;
  font-size: 12px; font-weight: 700; cursor: pointer; background: #fff; color: #334155;
  transition: all 0.16s ease;
}
.md-sc-pill:hover { border-color: #0a6cff; color: #0a6cff; }
.md-sc-pill.active { background: #0a6cff; color: #fff; border-color: #0a6cff; box-shadow: 0 4px 12px rgba(10, 108, 255, 0.24); }
.md-sc-desc { margin: 0; font-size: 12px; color: #475569; line-height: 1.45; }
.md-sc-desc b { color: #0f172a; }
.md-prompt-box { padding: 8px 10px; border-radius: 10px; background: #f8fafc; border-left: 3px solid #0a6cff; }
.md-prompt-box b { display: block; font-size: 12.5px; color: #0f172a; }
.md-prompt-box p { margin: 3px 0 0; font-size: 12px; color: #475569; line-height: 1.45; }

.md-qr-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(250px, 1fr)); gap: 12px; }
.md-card {
  padding: 12px 14px; border-radius: 14px; background: #f8fafc;
  border: 1px solid rgba(15, 23, 42, 0.08); display: grid; gap: 6px; justify-items: center;
}
.md-card-head { width: 100%; display: flex; justify-content: space-between; align-items: center; font-size: 13.5px; }
.md-status { font-size: 11.5px; font-weight: 700; color: #64748b; }
.md-status.on { color: #16a34a; }
.md-role { margin: 0; font-size: 12px; color: #475569; }
.md-qr-box {
  padding: 8px; border-radius: 12px; background: #fff;
  border: 1px solid rgba(15, 23, 42, 0.08);
}
.md-qr-box img { display: block; width: 152px; height: 152px; }
.md-url { font-size: 11px; color: #2563eb; word-break: break-all; text-align: center; text-decoration: none; }
.md-url:hover { text-decoration: underline; }

.md-console {
  padding: 12px 14px; border-radius: 14px; background: #fff;
  border: 1px solid rgba(15, 23, 42, 0.1); display: grid; gap: 10px;
}
.md-console-head { display: flex; justify-content: space-between; align-items: center; font-size: 13px; }
.md-phase { font-size: 11.5px; padding: 2px 8px; border-radius: 999px; background: #eff6ff; color: #1d4ed8; font-weight: 700; }
.md-actions { display: flex; flex-wrap: wrap; gap: 8px; }
.md-btn {
  border: 1px solid rgba(15, 23, 42, 0.14); border-radius: 10px; padding: 8px 13px;
  font-size: 12.5px; font-weight: 700; cursor: pointer; background: #fff; color: #0f172a;
}
.md-btn.primary { background: #0a6cff; color: #fff; border-color: #0a6cff; }
.md-btn.warn { background: #fff7ed; color: #c2410c; border-color: rgba(234, 88, 12, 0.4); }
.md-btn:disabled { opacity: 0.5; cursor: default; }

.md-feed-list { display: grid; gap: 6px; max-height: 190px; overflow: auto; }
.md-msg { padding: 7px 10px; border-radius: 9px; background: #f8fafc; font-size: 12px; }
.md-msg b { color: #0f172a; margin-right: 8px; }
.md-msg em { font-style: normal; font-size: 11px; color: #2563eb; }
.md-msg p { margin: 3px 0 0; color: #334155; line-height: 1.45; }
.md-empty { margin: 0; font-size: 12px; color: #94a3b8; }
</style>
