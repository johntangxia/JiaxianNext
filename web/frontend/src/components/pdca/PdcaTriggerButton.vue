<script setup lang="ts">
import { computed, ref } from 'vue';
import { useRouter } from 'vue-router';
import { agentName } from '../../agents/roster';
import { createPdcaLoop, type PdcaCreateInput } from '../../agents/pdcaClient';

const props = withDefaults(
  defineProps<{
    draft: PdcaCreateInput;
    label?: string;
    size?: 'small' | 'default';
  }>(),
  { label: '✨ 交给小稼发起 PDCA', size: 'small' },
);

const router = useRouter();
const open = ref(false);
const busy = ref(false);
const customPlan = ref('');
const errorMsg = ref('');

const primaryLabel = computed(() => agentName(props.draft.primaryAgent));
const peerLabel = computed(() => agentName(props.draft.peerAgent));

function openDialog() {
  customPlan.value = props.draft.planSummary;
  errorMsg.value = '';
  open.value = true;
}

async function submit(autoDispatch: boolean) {
  busy.value = true;
  errorMsg.value = '';
  const res = await createPdcaLoop({
    ...props.draft,
    planSummary: customPlan.value.trim() || props.draft.planSummary,
    autoDispatch,
  });
  busy.value = false;
  if (!res) {
    errorMsg.value = '本地协同中枢暂未连接，请确认 :5192 服务已启动';
    return;
  }
  open.value = false;
  void router.push({ path: '/growth', query: { tab: 'pdca' } });
}
</script>

<template>
  <button
    type="button"
    class="pdca-trigger-btn"
    :class="`is-${size}`"
    data-testid="pdca-trigger-btn"
    @click="openDialog"
  >{{ label }}</button>

  <Teleport to="body">
    <div v-if="open" class="pdca-mask" role="dialog" aria-modal="true" aria-label="小稼发起 PDCA 闭环" @click.self="open = false">
      <div class="pdca-modal">
        <header class="pdca-modal-head">
          <strong>✨ 小稼 · 发起 PDCA 自驱运营闭环</strong>
          <button type="button" class="pdca-close" aria-label="关闭" @click="open = false">✕</button>
        </header>

        <div class="pdca-dlg">
          <div class="pdca-meta-row">
            <span class="pdca-badge">来源：{{ draft.sourceLabel }}</span>
            <span class="pdca-badge soft">协同：{{ primaryLabel }}（1+1） × {{ peerLabel }}（1+1）</span>
          </div>

          <div class="pdca-signal-box">
            <strong>🔍 检测到的问题 / 机会信号（Plan）</strong>
            <p>{{ draft.signal }}</p>
          </div>

          <div class="pdca-kpi-strip">
            <div><span>指标口径</span><b>{{ draft.metricLabel }}</b></div>
            <div><span>当前基线</span><b>{{ draft.baselineValue.toLocaleString('zh-CN') }}</b></div>
            <div><span>预期目标</span><b class="up">{{ draft.targetValue.toLocaleString('zh-CN') }}（{{ draft.targetHint }}）</b></div>
          </div>

          <label class="pdca-plan-label">
            <span>📋 小稼拟定的协同行动方案（可微调）：</span>
            <textarea v-model="customPlan" rows="3" class="pdca-textarea" />
          </label>

          <p v-if="errorMsg" class="pdca-err">{{ errorMsg }}</p>

          <p class="pdca-tip">
            💡 点击「立即派单」后，小稼将把任务写入 <b>增长闭环（PDCA 中枢）</b>，并同步推送到已连线的 <b>iPhone / 华为 Mate XT</b> 通知栏由频道运营 1+1 签收执行。
          </p>

          <div class="pdca-dlg-actions">
            <button type="button" class="pdca-btn ghost" :disabled="busy" @click="submit(false)">
              📝 仅保存 Plan 草案
            </button>
            <button type="button" class="pdca-btn primary" :disabled="busy" data-testid="pdca-dispatch-submit" @click="submit(true)">
              {{ busy ? '派单中…' : '🚀 立即派单给双手机 1+1（进入 Do）' }}
            </button>
          </div>
        </div>
      </div>
    </div>
  </Teleport>
</template>

<style scoped>
.pdca-trigger-btn {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  border: 1px solid rgba(37, 99, 235, 0.35);
  border-radius: 999px;
  background: linear-gradient(135deg, #eff6ff, #f5f3ff);
  color: #1d4ed8;
  font-weight: 700;
  cursor: pointer;
  white-space: nowrap;
  transition: transform 0.16s ease, box-shadow 0.16s ease, background 0.16s ease;
}
.pdca-trigger-btn.is-small { padding: 5px 12px; font-size: 12px; }
.pdca-trigger-btn.is-default { padding: 7px 15px; font-size: 13px; }
.pdca-trigger-btn:hover {
  transform: translateY(-1px);
  box-shadow: 0 4px 12px rgba(37, 99, 235, 0.18);
  background: linear-gradient(135deg, #dbeafe, #ede9fe);
}

.pdca-mask {
  position: fixed; inset: 0; z-index: 2600; background: rgba(15, 23, 42, 0.45);
  backdrop-filter: blur(4px); display: grid; place-items: center; padding: 16px;
}
.pdca-modal {
  width: min(560px, 100%); border-radius: 16px; background: #fff;
  box-shadow: 0 24px 60px rgba(15, 23, 42, 0.22); overflow: hidden;
}
.pdca-modal-head {
  display: flex; align-items: center; justify-content: space-between;
  padding: 14px 18px; border-bottom: 1px solid #e2e8f0; font-size: 14.5px; color: #0f172a;
}
.pdca-close { border: 0; background: transparent; font-size: 15px; color: #64748b; cursor: pointer; }
.pdca-dlg { display: grid; gap: 12px; padding: 16px 18px; color: #0f172a; }
.pdca-meta-row { display: flex; flex-wrap: wrap; gap: 6px; }
.pdca-badge {
  padding: 3px 9px; border-radius: 999px; font-size: 11.5px; font-weight: 700;
  background: #dbeafe; color: #1d4ed8;
}
.pdca-badge.soft { background: #f3e8ff; color: #7e22ce; }
.pdca-signal-box {
  padding: 10px 12px; border-radius: 10px; background: #fff7ed; border: 1px solid #fed7aa;
}
.pdca-signal-box strong { display: block; font-size: 12.5px; color: #9a3412; margin-bottom: 4px; }
.pdca-signal-box p { margin: 0; font-size: 12.5px; color: #7c2d12; line-height: 1.5; }
.pdca-kpi-strip {
  display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px;
  padding: 10px 12px; border-radius: 10px; background: #f8fafc; border: 1px solid #e2e8f0;
}
.pdca-kpi-strip span { display: block; font-size: 11px; color: #64748b; }
.pdca-kpi-strip b { font-size: 14px; color: #0f172a; }
.pdca-kpi-strip b.up { color: #15803d; }
.pdca-plan-label { display: grid; gap: 6px; font-size: 12px; font-weight: 700; color: #334155; }
.pdca-textarea {
  width: 100%; border: 1px solid #cbd5e1; border-radius: 10px; padding: 8px 10px;
  font: inherit; font-weight: 400; font-size: 12.5px; color: #0f172a; resize: vertical;
}
.pdca-err { margin: 0; font-size: 12px; color: #dc2626; font-weight: 700; }
.pdca-tip { margin: 0; font-size: 12px; color: #475569; line-height: 1.5; }
.pdca-dlg-actions { display: flex; justify-content: flex-end; gap: 8px; margin-top: 4px; }
.pdca-btn {
  border-radius: 10px; padding: 8px 14px; font-size: 12.5px; font-weight: 700; cursor: pointer;
}
.pdca-btn.ghost { border: 1px solid #cbd5e1; background: #fff; color: #334155; }
.pdca-btn.primary { border: 0; background: #2563eb; color: #fff; }
.pdca-btn:disabled { opacity: 0.5; cursor: default; }
</style>
