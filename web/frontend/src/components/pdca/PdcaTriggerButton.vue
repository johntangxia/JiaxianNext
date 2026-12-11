<script setup lang="ts">
/**
 * 极简上下文微入口：点击后不再弹独立冷弹窗、也不跳离当前分析页，
 * 而是直接唤起右下角「小稼抽屉」并呈上当前上下文的 PDCA 提案卡。
 */
import { usePdcaHub } from '../../agents/usePdcaHub';
import { useAgentPermissions } from '../../agents/useAgentPermissions';
import type { PdcaCreateInput } from '../../agents/pdcaClient';

const props = withDefaults(
  defineProps<{
    draft: PdcaCreateInput;
    label?: string;
    size?: 'small' | 'default';
  }>(),
  { label: '✨ 找小稼处理', size: 'small' },
);

const pdca = usePdcaHub();
const perms = useAgentPermissions();

function summonXiaoJia() {
  if (!perms.canManagePdca.value) return;
  pdca.openPdcaInXiaoJia('p', props.draft);
}
</script>

<template>
  <button
    v-if="perms.canManagePdca.value"
    type="button"
    class="pdca-trigger-btn"
    :class="`is-${size}`"
    data-testid="pdca-trigger-btn"
    @click="summonXiaoJia"
  >{{ label }}</button>
</template>

<style scoped>
.pdca-trigger-btn {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  border: 1px solid rgba(37, 99, 235, 0.32);
  border-radius: 999px;
  background: linear-gradient(135deg, #eff6ff, #f5f3ff);
  color: #1d4ed8;
  font-weight: 700;
  cursor: pointer;
  white-space: nowrap;
  transition: transform 0.16s ease, box-shadow 0.16s ease, background 0.16s ease;
}
.pdca-trigger-btn.is-small { padding: 4px 10px; font-size: 11.5px; }
.pdca-trigger-btn.is-default { padding: 6px 14px; font-size: 12.5px; }
.pdca-trigger-btn:hover {
  transform: translateY(-1px);
  box-shadow: 0 4px 12px rgba(37, 99, 235, 0.18);
  background: linear-gradient(135deg, #dbeafe, #ede9fe);
}
</style>
