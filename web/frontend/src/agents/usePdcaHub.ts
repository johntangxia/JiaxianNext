/**
 * 全局共享的 PDCA 响应式状态中枢（连接小稼悬浮 IP、小稼抽屉与 /growth 全屏战果库）。
 * 让小稼 IP 的悬停 P/D/C/A 状态环、主动发现气泡、抽屉内全托管操作与记忆沉淀完全同频。
 */
import { computed, ref } from 'vue';
import { subscribeDeviceHub } from './multiDeviceClient';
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
  type PatrolConfig,
  type PatrolMode,
  type PatrolSuggestion,
  type PdcaCreateInput,
  type PdcaLoop,
  type PdcaPlaybook,
  type PdcaRoomOverlay,
} from './pdcaClient';
import { loadSandboxDataset } from './sandboxData';
import { useXiaoJia } from '../assistant/useXiaoJia';

export type PdcaFocusSection = 'all' | 'p' | 'd' | 'c' | 'a';

const room = ref<PdcaRoomOverlay | null>(null);
const connected = ref(false);
const pendingDraft = ref<PdcaCreateInput | null>(null);
const focusSection = ref<PdcaFocusSection>('all');
const lastToast = ref('');
let started = false;

function ensureStarted() {
  if (started || typeof window === 'undefined') return;
  started = true;
  void fetchPdcaState().then(res => {
    if (res) room.value = res;
  });
  subscribeDeviceHub(
    'mac',
    'xiaojia',
    next => {
      room.value = next as PdcaRoomOverlay;
    },
    ok => {
      connected.value = ok;
    },
  );
}

const loops = computed<PdcaLoop[]>(() => room.value?.pdcaLoops ?? []);
const playbooks = computed<PdcaPlaybook[]>(() => room.value?.playbooks ?? []);
const suggestions = computed<PatrolSuggestion[]>(() => room.value?.patrolSuggestions ?? []);
const patrolConfig = computed<PatrolConfig | undefined>(() => room.value?.patrolConfig);

const pCount = computed(() => suggestions.value.length + loops.value.filter(l => l.stage === 'plan').length);
const dCount = computed(() => loops.value.filter(l => l.stage === 'do').length);
const cCount = computed(() => loops.value.filter(l => l.stage === 'check' || l.stage === 'act').length);
const aCount = computed(() => playbooks.value.length);
const totalAttention = computed(() => suggestions.value.length + dCount.value + cCount.value);

export function usePdcaHub() {
  ensureStarted();
  const xj = useXiaoJia();

  function openPdcaInXiaoJia(section: PdcaFocusSection = 'all', draft?: PdcaCreateInput | null) {
    focusSection.value = section;
    if (draft !== undefined) pendingDraft.value = draft;
    xj.openWorkbench({ tab: 'pdca' });
  }

  function clearPendingDraft() {
    pendingDraft.value = null;
  }

  async function submitDraft(draft: PdcaCreateInput, autoDispatch: boolean) {
    const res = await createPdcaLoop({ ...draft, autoDispatch });
    if (res) {
      room.value = res;
      pendingDraft.value = null;
      focusSection.value = autoDispatch ? 'd' : 'p';
      lastToast.value = autoDispatch
        ? `已派单「${draft.title}」至双手机 1+1 执行！`
        : `已保存「${draft.title}」Plan 草案`;
    }
    return res;
  }

  async function dispatchLoop(loopId: string) {
    const res = await dispatchPdcaLoop(loopId);
    if (res) room.value = res;
    return res;
  }

  async function assistAck() {
    const res = await assistPdcaAck();
    if (res) room.value = res;
    return res;
  }

  async function checkReal(loop: PdcaLoop) {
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
    return res;
  }

  async function checkSimulated(loopId: string, pass: boolean) {
    const res = await checkPdcaLoop(loopId, { mode: 'simulated', pass });
    if (res) room.value = res;
    return res;
  }

  async function actLoop(loop: PdcaLoop, decision: 'playbook' | 'next_cycle') {
    const res = await actPdcaLoop(loop.id, decision);
    if (res) {
      room.value = res;
      if (decision === 'playbook') {
        // 自动写入小稼长期记忆，后续周报/晨报/问答可直接引用本次真实战果！
        const note = `PDCA 战果沉淀：《${loop.title}》（${loop.sourceLabel}）通过「${loop.planSummary}」，将${loop.metricLabel}从 ${loop.baselineValue} 提升至 ${loop.currentValue}，已固化为标准 Playbook。`;
        xj.addMemory(note);
        lastToast.value = '已沉淀为标准 Playbook，并自动写入小稼长期记忆！';
      } else {
        lastToast.value = `已开启第 ${loop.cycle + 1} 轮升级方案`;
      }
    }
    return res;
  }

  async function patrolNow() {
    const res = await runPatrolNow();
    if (res) room.value = res;
    return res;
  }

  async function setPatrolMode(mode: PatrolMode) {
    const res = await updatePatrolMode(mode);
    if (res) room.value = res;
    return res;
  }

  async function acceptSuggestion(suggestionId: string, autoDispatch: boolean) {
    const res = await acceptPatrolSuggestion(suggestionId, autoDispatch);
    if (res) room.value = res;
    return res;
  }

  async function dismissSuggestion(suggestionId: string) {
    const res = await dismissPatrolSuggestion(suggestionId);
    if (res) room.value = res;
    return res;
  }

  function suggestionForRoute(path: string): PatrolSuggestion | null {
    return suggestions.value.find(s => s.sourcePage === path) ?? null;
  }

  return {
    room,
    connected,
    loops,
    playbooks,
    suggestions,
    patrolConfig,
    pendingDraft,
    focusSection,
    lastToast,
    pCount,
    dCount,
    cCount,
    aCount,
    totalAttention,
    openPdcaInXiaoJia,
    clearPendingDraft,
    submitDraft,
    dispatchLoop,
    assistAck,
    checkReal,
    checkSimulated,
    actLoop,
    patrolNow,
    setPatrolMode,
    acceptSuggestion,
    dismissSuggestion,
    suggestionForRoute,
  };
}
