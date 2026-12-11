<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref } from 'vue';
import { useRouter } from 'vue-router';
import { ElMessage } from 'element-plus';
import { agentName } from '../../agents/roster';
import { loadSandboxDataset } from '../../agents/sandboxData';
import { subscribeDeviceHub } from '../../agents/multiDeviceClient';
import { useXiaoJia } from '../../assistant/useXiaoJia';
import { useAgentPermissions } from '../../agents/useAgentPermissions';
import {
  acceptPatrolSuggestion,
  actPdcaLoop,
  assistPdcaAck,
  checkPdcaLoop,
  createPdcaLoop,
  dismissPatrolSuggestion,
  dispatchPdcaLoop,
  fetchPdcaState,
  runPatrolNow,
  updatePatrolMode,
  type PatrolMode,
  type PatrolSuggestion,
  type PdcaLoop,
  type PdcaPlaybook,
  type PdcaRoomOverlay,
} from '../../agents/pdcaClient';

const router = useRouter();
const perms = useAgentPermissions();
const room = ref<PdcaRoomOverlay | null>(null);
const connected = ref(false);
const busyId = ref('');
let unsub: (() => void) | null = null;

const loops = computed<PdcaLoop[]>(() => room.value?.pdcaLoops ?? []);
const playbooks = computed<PdcaPlaybook[]>(() => room.value?.playbooks ?? []);
const suggestions = computed<PatrolSuggestion[]>(() => room.value?.patrolSuggestions ?? []);
const patrolConfig = computed(() => room.value?.patrolConfig);
const activeCount = computed(() => loops.value.filter(l => l.stage !== 'closed').length);

function formatClock(ts: number | null | undefined): string {
  if (!ts) return '待首次巡检';
  return new Date(ts).toLocaleTimeString('zh-CN', { hour: '2-digit', minute: '2-digit', second: '2-digit' });
}

async function onPatrolNow() {
  if (!perms.canMutate('pdca.global.manage')) {
    ElMessage.warning('当前账号无全站 PDCA 巡检权限或策略中枢离线（Fail-Closed）');
    return;
  }
  busyId.value = 'patrol';
  const res = await runPatrolNow();
  busyId.value = '';
  if (!res) {
    ElMessage.warning('巡检未执行：权限不足或协同中枢未连接');
    return;
  }
  room.value = res;
  ElMessage.success('小稼已完成全站指标巡检，已刷新今日待启动建议清单！');
}

async function onChangePatrolMode(mode: PatrolMode) {
  if (!perms.canMutate('pdca.global.manage')) {
    ElMessage.warning('当前账号无修改巡检频率权限');
    return;
  }
  const res = await updatePatrolMode(mode);
  if (!res) {
    ElMessage.warning('更新失败：权限不足或协同中枢未连接');
    return;
  }
  room.value = res;
  ElMessage.success('已更新小稼定时巡检频率');
}

async function onAcceptSuggestion(sug: PatrolSuggestion, autoDispatch: boolean) {
  if (!perms.canMutate('pdca.global.manage')) {
    ElMessage.warning('当前账号无启动全站 PDCA 权限');
    return;
  }
  busyId.value = sug.id;
  const res = await acceptPatrolSuggestion(sug.id, autoDispatch);
  busyId.value = '';
  if (!res) {
    ElMessage.warning('操作被拒绝：权限不足或协同中枢未连接');
    return;
  }
  room.value = res;
  ElMessage.success(
    autoDispatch ? `已批准「${sug.title}」并实时派单至双手机 1+1！` : `已将「${sug.title}」收入 Plan 草案`,
  );
}

async function onDismissSuggestion(sug: PatrolSuggestion) {
  if (!perms.canMutate('pdca.global.manage')) return;
  busyId.value = sug.id;
  const res = await dismissPatrolSuggestion(sug.id);
  if (res) room.value = res;
  busyId.value = '';
}

const STAGES = [
  { id: 'plan', label: 'P · 规划' },
  { id: 'do', label: 'D · 执行' },
  { id: 'check', label: 'C · 复盘' },
  { id: 'act', label: 'A · 沉淀' },
] as const;

function stageRank(stage: PdcaLoop['stage']): number {
  if (stage === 'plan') return 0;
  if (stage === 'do') return 1;
  if (stage === 'check') return 2;
  if (stage === 'act') return 3;
  return 4;
}

async function onQuickDemoLoop() {
  busyId.value = 'new';
  const res = await createPdcaLoop({
    sourcePage: '/management',
    sourceLabel: '管理者看板',
    title: '半导体流量异常联合保卫战',
    signal: '半导体近 4 天窗口浏览环比偏低，需联动计算频道做详情页互推拉升',
    primaryAgent: 'semiconductor',
    peerAgent: 'compute',
    planSummary: '小稼协调半导体（1+1）与计算（1+1）执行「热帖详情页互推 + 本周补更」联合方案',
    metricLabel: '半导体窗口 PV',
    baselineValue: 1670,
    targetValue: 1920,
    targetHint: '+15.0%',
    autoDispatch: true,
  });
  busyId.value = '';
  if (res) {
    room.value = res;
    ElMessage.success('已发起 PDCA 闭环并实时推送到双端手机！');
  }
}

async function onDispatch(loop: PdcaLoop) {
  busyId.value = loop.id;
  const res = await dispatchPdcaLoop(loop.id);
  if (res) room.value = res;
  busyId.value = '';
  ElMessage.success(`已派单给 ${agentName(loop.primaryAgent)} & ${agentName(loop.peerAgent)} 双端手机 1+1！`);
}

async function onAssistAck(loop: PdcaLoop) {
  busyId.value = loop.id;
  const res = await assistPdcaAck();
  if (res) room.value = res;
  busyId.value = '';
}

async function onCheckReal(loop: PdcaLoop) {
  busyId.value = loop.id;
  let realValue: number | undefined;
  try {
    const ds = await loadSandboxDataset();
    const stat = ds.channels[loop.primaryAgent];
    if (stat?.late.views) realValue = stat.late.views;
  } catch {
    // 离线降级由中枢计算
  }
  const res = await checkPdcaLoop(loop.id, { mode: 'real', realValue });
  if (res) room.value = res;
  busyId.value = '';
}

async function onCheckSim(loop: PdcaLoop, pass: boolean) {
  busyId.value = loop.id;
  const res = await checkPdcaLoop(loop.id, { mode: 'simulated', pass });
  if (res) room.value = res;
  busyId.value = '';
}

async function onAct(loop: PdcaLoop, decision: 'playbook' | 'next_cycle') {
  busyId.value = loop.id;
  const res = await actPdcaLoop(loop.id, decision);
  if (res) {
    room.value = res;
    if (decision === 'playbook') {
      useXiaoJia().addMemory(
        `PDCA 战果沉淀：《${loop.title}》（${loop.sourceLabel}）通过「${loop.planSummary}」，将${loop.metricLabel}从 ${loop.baselineValue} 提升至 ${loop.currentValue}，已固化为标准 Playbook。`,
      );
    }
  }
  busyId.value = '';
  ElMessage.success(
    decision === 'playbook' ? '已沉淀为标准 Playbook，并同步写入小稼长期记忆！' : `已开启第 ${loop.cycle + 1} 轮升级方案！`,
  );
}

onMounted(async () => {
  const initial = await fetchPdcaState();
  if (initial) room.value = initial;
  unsub = subscribeDeviceHub(
    'mac',
    'xiaojia',
    next => {
      room.value = next as PdcaRoomOverlay;
    },
    ok => {
      connected.value = ok;
    },
  );
});

onBeforeUnmount(() => {
  unsub?.();
  unsub = null;
});
</script>

<template>
  <div class="pdca-center" data-testid="pdca-center">
    <div class="pdca-top-bar">
      <div class="pdca-stats">
        <span class="pdca-dot" :class="{ on: connected }" />
        <b>PDCA 自驱运营闭环中枢</b>
        <span class="pdca-pill">进行中 {{ activeCount }}</span>
        <span class="pdca-pill ok">Playbook {{ playbooks.length }}</span>
        <span class="pdca-pill" :class="{ ok: room?.devices.iphone.online }">
          🍎 iPhone {{ room?.devices.iphone.online ? '在线' : '待连线' }}
        </span>
        <span class="pdca-pill" :class="{ ok: room?.devices.android.online }">
          🤖 Android {{ room?.devices.android.online ? '在线' : '待连线' }}
        </span>
      </div>
      <div class="pdca-top-actions">
        <el-button size="small" @click="router.push('/agent-sandbox')">🏝️ 打开多智能体沙盘</el-button>
        <el-button size="small" type="primary" :loading="busyId === 'new'" @click="onQuickDemoLoop">
          ✨ 发起演示 PDCA 闭环
        </el-button>
      </div>
    </div>

    <!-- 小稼定时自动巡检：每日「待启动 PDCA 建议清单」 -->
    <section class="pdca-patrol" data-testid="pdca-patrol-section">
      <div class="pdca-patrol-head">
        <div class="pdca-patrol-title">
          <strong>🌅 小稼定时自动巡检 · 今日待启动 PDCA 建议清单（{{ suggestions.length }}）</strong>
          <small>
            上次巡检：{{ formatClock(patrolConfig?.lastRunAt) }}
            <template v-if="patrolConfig?.nextRunAt"> ｜ 下次：{{ formatClock(patrolConfig.nextRunAt) }}</template>
          </small>
        </div>
        <div class="pdca-patrol-ctrl">
          <el-select
            :model-value="patrolConfig?.mode ?? '30m'"
            size="small"
            style="width: 152px"
            @update:model-value="onChangePatrolMode"
          >
            <el-option label="⏱️ 每 30 分钟巡检" value="30m" />
            <el-option label="🌅 每天 09:00 巡检" value="daily9" />
            <el-option label="⚡ 每 5 分钟演示档" value="5m" />
            <el-option label="⏸️ 暂停自动巡检" value="paused" />
          </el-select>
          <el-button size="small" type="primary" plain :loading="busyId === 'patrol'" @click="onPatrolNow">
            🔍 立即全站巡检
          </el-button>
        </div>
      </div>

      <div v-if="suggestions.length" class="pdca-sug-grid">
        <article v-for="s in suggestions" :key="s.id" class="pdca-sug-card" :class="`prio-${s.priority.toLowerCase()}`">
          <div class="pdca-sug-top">
            <span class="pdca-prio" :class="s.priority.toLowerCase()">
              {{ s.priority === 'P0' ? '🔴 P0 紧急' : s.priority === 'P1' ? '🟠 P1 重要' : '🔵 P2 机会' }}
            </span>
            <strong>{{ s.title }}</strong>
            <router-link :to="s.sourcePage" class="pdca-src-link">{{ s.sourceLabel }} ↗</router-link>
          </div>
          <p class="pdca-sug-signal">{{ s.signal }}</p>
          <p class="pdca-sug-plan">
            <b>建议协同：</b>{{ agentName(s.primaryAgent) }}（1+1） × {{ agentName(s.peerAgent) }}（1+1） ｜
            基线 <b>{{ s.baselineValue.toLocaleString('zh-CN') }}</b> → 目标 <b class="up">{{ s.targetValue.toLocaleString('zh-CN') }}（{{ s.targetHint }}）</b>
          </p>
          <div class="pdca-sug-actions">
            <el-button size="small" type="primary" :loading="busyId === s.id" @click="onAcceptSuggestion(s, true)">
              🚀 一键启动并派单双手机
            </el-button>
            <el-button size="small" :loading="busyId === s.id" @click="onAcceptSuggestion(s, false)">
              📝 收入 Plan 草案
            </el-button>
            <el-button size="small" text :loading="busyId === s.id" @click="onDismissSuggestion(s)">
              ✕ 今日忽略
            </el-button>
          </div>
        </article>
      </div>
      <p v-else class="pdca-sug-empty">今日全站巡检建议已全部处理完毕，可点击「🔍 立即全站巡检」重新扫描最新数据。</p>
    </section>

    <div v-if="!loops.length" class="pdca-empty">
      <h3>暂无运行中的 PDCA 闭环单</h3>
      <p>
        你可以在 <b>管理者看板</b>、<b>频道驾驶舱</b> 或 <b>访问流向</b> 点击「✨ 交给小稼发起 PDCA」，
        也可以点击右上角「发起演示 PDCA 闭环」立即体验：<b>Plan（指标诊断）→ Do（双手机 1+1 签收）→ Check（真实刷新 / T+3 推演复盘）→ Act（沉淀 Playbook / 开启第 2 轮）</b>。
      </p>
    </div>

    <div v-else class="pdca-list">
      <article v-for="loop in loops" :key="loop.id" class="pdca-card" :data-testid="`pdca-card-${loop.id}`">
        <header class="pdca-card-head">
          <div class="pdca-card-title">
            <span class="pdca-cycle">第 {{ loop.cycle }} 轮</span>
            <strong>{{ loop.title }}</strong>
            <router-link :to="loop.sourcePage" class="pdca-src-link">来源：{{ loop.sourceLabel }} ↗</router-link>
          </div>
          <span class="pdca-agents">
            小稼调度：{{ agentName(loop.primaryAgent) }}（1+1） × {{ agentName(loop.peerAgent) }}（1+1）
          </span>
        </header>

        <!-- P -> D -> C -> A 四阶段进度条 -->
        <div class="pdca-stepper">
          <div
            v-for="(s, idx) in STAGES"
            :key="s.id"
            class="pdca-step"
            :class="{ done: stageRank(loop.stage) > idx, active: stageRank(loop.stage) === idx }"
          >
            <i>{{ stageRank(loop.stage) > idx ? '✓' : idx + 1 }}</i>
            <span>{{ s.label }}</span>
          </div>
        </div>

        <div class="pdca-body-grid">
          <div class="pdca-info">
            <p><b>触发信号：</b>{{ loop.signal }}</p>
            <p><b>行动方案：</b>{{ loop.planSummary }}</p>
            <p v-if="loop.checkNote" class="pdca-check-note" :class="loop.checkPassed ? 'pass' : 'fail'">
              <b>复盘归因：</b>{{ loop.checkNote }}
            </p>
            <p v-if="loop.actResult" class="pdca-act-note"><b>闭环结论：</b>{{ loop.actResult }}</p>
          </div>
          <div class="pdca-metrics">
            <div><span>{{ loop.metricLabel }} · 基线</span><b>{{ loop.baselineValue.toLocaleString('zh-CN') }}</b></div>
            <div><span>当前 / 复盘值</span><b :class="loop.currentValue >= loop.targetValue ? 'up' : ''">{{ loop.currentValue.toLocaleString('zh-CN') }}</b></div>
            <div><span>目标值（{{ loop.targetHint }}）</span><b class="up">{{ loop.targetValue.toLocaleString('zh-CN') }}</b></div>
          </div>
        </div>

        <!-- 阶段动态操作区 -->
        <footer class="pdca-actions">
          <template v-if="loop.stage === 'plan'">
            <el-button type="primary" size="small" :loading="busyId === loop.id" @click="onDispatch(loop)">
              🚀 派单给双手机 1+1 执行（进入 Do）
            </el-button>
          </template>

          <template v-else-if="loop.stage === 'do'">
            <span class="pdca-ack-tag" :class="{ ok: loop.iphoneAcked }">
              🍎 iPhone（{{ agentName(loop.primaryAgent) }}）：{{ loop.iphoneAcked ? '已签收' : '待手机通知栏签收' }}
            </span>
            <span class="pdca-ack-tag" :class="{ ok: loop.androidAcked }">
              🤖 Android（{{ agentName(loop.peerAgent) }}）：{{ loop.androidAcked ? '已签收' : '待手机通知栏签收' }}
            </span>
            <el-button size="small" type="warning" plain :loading="busyId === loop.id" @click="onAssistAck(loop)">
              🤖 代签下一步（单人演示兜底）
            </el-button>
          </template>

          <template v-else-if="loop.stage === 'check'">
            <el-button size="small" :loading="busyId === loop.id" @click="onCheckReal(loop)">
              📡 真实数据刷新核验
            </el-button>
            <el-button size="small" type="success" :loading="busyId === loop.id" @click="onCheckSim(loop, true)">
              ⏩ 一键推演 T+3 达标复盘（🟢）
            </el-button>
            <el-button size="small" type="warning" plain :loading="busyId === loop.id" @click="onCheckSim(loop, false)">
              🧪 推演 T+3 未达标（🔴 触发第 {{ loop.cycle + 1 }} 轮）
            </el-button>
          </template>

          <template v-else-if="loop.stage === 'act'">
            <el-button size="small" type="success" :loading="busyId === loop.id" @click="onAct(loop, 'playbook')">
              📚 沉淀为标准运营 Playbook（完成闭环）
            </el-button>
            <el-button size="small" type="primary" plain :loading="busyId === loop.id" @click="onAct(loop, 'next_cycle')">
              🔄 纠偏升级 · 开启第 {{ loop.cycle + 1 }} 轮 PDCA
            </el-button>
          </template>

          <template v-else>
            <span class="pdca-closed-tag">✅ 已完成闭环并沉淀至下方 Playbook 库</span>
          </template>
        </footer>
      </article>
    </div>

    <!-- 已沉淀的标准运营 Playbook 库 -->
    <section v-if="playbooks.length" class="pdca-playbooks">
      <h4>📚 已沉淀的标准运营 Playbook 库（{{ playbooks.length }}）</h4>
      <div class="pdca-pb-grid">
        <article v-for="pb in playbooks" :key="pb.id" class="pdca-pb-card">
          <div class="pdca-pb-head">
            <strong>{{ pb.title }}</strong>
            <span class="pdca-pb-gain">{{ pb.gain }}</span>
          </div>
          <p>{{ pb.summary }}</p>
          <small>来源：{{ pb.sourceLabel }} ｜ 协同：{{ pb.agents.map(a => agentName(a)).join(' × ') }}</small>
        </article>
      </div>
    </section>
  </div>
</template>

<style scoped>
.pdca-center { display: grid; gap: 14px; color: #0f172a; }
.pdca-top-bar {
  display: flex; align-items: center; justify-content: space-between; flex-wrap: wrap; gap: 10px;
  padding: 12px 16px; border-radius: 14px; background: #fff; border: 1px solid #e2e8f0;
}
.pdca-stats { display: flex; align-items: center; flex-wrap: wrap; gap: 8px; font-size: 13.5px; }
.pdca-dot { width: 8px; height: 8px; border-radius: 50%; background: #94a3b8; }
.pdca-dot.on { background: #22c55e; box-shadow: 0 0 8px rgba(34, 197, 94, 0.7); }
.pdca-pill {
  padding: 2px 9px; border-radius: 999px; font-size: 11.5px; font-weight: 700;
  background: #f1f5f9; color: #475569;
}
.pdca-pill.ok { background: #dcfce7; color: #15803d; }
.pdca-top-actions { display: flex; gap: 8px; }

.pdca-empty {
  padding: 28px 20px; border-radius: 14px; background: #fff; border: 1px dashed #cbd5e1;
  text-align: center; color: #475569;
}
.pdca-empty h3 { margin: 0 0 8px; color: #0f172a; font-size: 15px; }
.pdca-empty p { margin: 0 auto; max-width: 660px; font-size: 13px; line-height: 1.65; }

.pdca-list { display: grid; gap: 12px; }
.pdca-card {
  padding: 15px 18px; border-radius: 16px; background: #fff;
  border: 1px solid #e2e8f0; box-shadow: 0 4px 14px rgba(15, 23, 42, 0.04);
  display: grid; gap: 12px;
}
.pdca-card-head { display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 8px; }
.pdca-card-title { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; font-size: 14.5px; }
.pdca-cycle {
  padding: 2px 8px; border-radius: 999px; background: #2563eb; color: #fff;
  font-size: 11px; font-weight: 800;
}
.pdca-src-link { font-size: 12px; color: #2563eb; text-decoration: none; font-weight: 600; }
.pdca-src-link:hover { text-decoration: underline; }
.pdca-agents { font-size: 12px; color: #64748b; font-weight: 600; }

.pdca-stepper { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; }
.pdca-step {
  display: flex; align-items: center; gap: 7px; padding: 7px 10px; border-radius: 10px;
  background: #f8fafc; border: 1px solid #e2e8f0; font-size: 12px; font-weight: 700; color: #64748b;
}
.pdca-step i {
  width: 20px; height: 20px; border-radius: 50%; display: grid; place-items: center;
  font-style: normal; font-size: 11px; background: #e2e8f0; color: #475569;
}
.pdca-step.active { background: #eff6ff; border-color: #3b82f6; color: #1d4ed8; }
.pdca-step.active i { background: #2563eb; color: #fff; }
.pdca-step.done { background: #f0fdf4; border-color: #86efac; color: #15803d; }
.pdca-step.done i { background: #16a34a; color: #fff; }

.pdca-body-grid { display: grid; grid-template-columns: 1.5fr 1fr; gap: 12px; align-items: start; }
@media (max-width: 820px) { .pdca-body-grid { grid-template-columns: 1fr; } }
.pdca-info { display: grid; gap: 5px; font-size: 12.5px; color: #334155; line-height: 1.5; }
.pdca-info p { margin: 0; }
.pdca-check-note { padding: 6px 10px; border-radius: 8px; }
.pdca-check-note.pass { background: #f0fdf4; color: #166534; }
.pdca-check-note.fail { background: #fff7ed; color: #9a3412; }
.pdca-act-note { color: #1d4ed8; font-weight: 600; }

.pdca-metrics {
  display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px;
  padding: 10px 12px; border-radius: 12px; background: #f8fafc; border: 1px solid #e2e8f0;
}
.pdca-metrics span { display: block; font-size: 11px; color: #64748b; }
.pdca-metrics b { font-size: 15px; color: #0f172a; }
.pdca-metrics b.up { color: #15803d; }

.pdca-actions { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; padding-top: 4px; border-top: 1px solid #f1f5f9; }
.pdca-ack-tag {
  padding: 4px 10px; border-radius: 999px; font-size: 11.5px; font-weight: 700;
  background: #fff7ed; color: #c2410c;
}
.pdca-ack-tag.ok { background: #dcfce7; color: #15803d; }
.pdca-closed-tag { font-size: 12.5px; font-weight: 700; color: #15803d; }

.pdca-playbooks { padding: 14px 16px; border-radius: 14px; background: #fff; border: 1px solid #e2e8f0; }
.pdca-playbooks h4 { margin: 0 0 10px; font-size: 13.5px; color: #0f172a; }
.pdca-pb-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(280px, 1fr)); gap: 10px; }
.pdca-pb-card { padding: 11px 13px; border-radius: 12px; background: #f8fafc; border: 1px solid #e2e8f0; display: grid; gap: 5px; }
.pdca-pb-head { display: flex; justify-content: space-between; align-items: center; gap: 6px; font-size: 13px; }
.pdca-pb-gain { padding: 2px 7px; border-radius: 999px; background: #dcfce7; color: #15803d; font-size: 11px; font-weight: 800; }
.pdca-pb-card p { margin: 0; font-size: 12px; color: #334155; line-height: 1.45; }
.pdca-pb-card small { font-size: 11px; color: #64748b; }

.pdca-patrol {
  padding: 14px 16px; border-radius: 16px;
  background: linear-gradient(135deg, #f8fafc, #eff6ff 55%, #f5f3ff);
  border: 1.5px solid #bfdbfe; display: grid; gap: 11px;
}
.pdca-patrol-head { display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 10px; }
.pdca-patrol-title { display: grid; gap: 2px; font-size: 13.5px; color: #0f172a; }
.pdca-patrol-title small { font-size: 11.5px; color: #64748b; }
.pdca-patrol-ctrl { display: flex; align-items: center; gap: 8px; }
.pdca-sug-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(340px, 1fr)); gap: 10px; }
.pdca-sug-card {
  padding: 12px 14px; border-radius: 13px; background: #fff;
  border: 1px solid #e2e8f0; border-left: 4px solid #3b82f6; display: grid; gap: 6px;
}
.pdca-sug-card.prio-p0 { border-left-color: #dc2626; }
.pdca-sug-card.prio-p1 { border-left-color: #ea580c; }
.pdca-sug-top { display: flex; align-items: center; gap: 7px; flex-wrap: wrap; font-size: 13px; }
.pdca-prio { padding: 2px 7px; border-radius: 999px; font-size: 10.5px; font-weight: 800; }
.pdca-prio.p0 { background: #fee2e2; color: #b91c1c; }
.pdca-prio.p1 { background: #ffedd5; color: #c2410c; }
.pdca-prio.p2 { background: #dbeafe; color: #1d4ed8; }
.pdca-sug-signal { margin: 0; font-size: 12px; color: #334155; line-height: 1.48; }
.pdca-sug-plan { margin: 0; font-size: 11.5px; color: #475569; line-height: 1.45; }
.pdca-sug-plan b.up { color: #15803d; }
.pdca-sug-actions { display: flex; flex-wrap: wrap; gap: 6px; margin-top: 2px; }
.pdca-sug-empty { margin: 0; font-size: 12.5px; color: #64748b; }
</style>
