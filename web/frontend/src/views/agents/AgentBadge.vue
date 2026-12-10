<script setup lang="ts">
import { computed } from 'vue';
import { AGENT_ICONS, agentProfile, type AgentId } from '../../agents/roster';

const props = withDefaults(defineProps<{ agentId: AgentId; size?: number; ring?: boolean }>(), { size: 28, ring: false });

const profile = computed(() => agentProfile(props.agentId));
const path = computed(() => AGENT_ICONS[profile.value?.icon ?? 'hub']);
</script>

<template>
  <span
    class="agent-badge"
    :class="{ 'has-ring': ring }"
    :style="{ width: `${size}px`, height: `${size}px`, '--badge-color': profile?.color ?? '#64748b' }"
    :title="profile?.name"
    role="img"
    :aria-label="`${profile?.name ?? agentId} 徽章`"
  >
    <svg viewBox="0 0 24 24" :width="size * 0.58" :height="size * 0.58" aria-hidden="true">
      <path :d="path" fill="none" stroke="#fff" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" />
    </svg>
  </span>
</template>

<style scoped>
.agent-badge {
  display: inline-grid;
  place-items: center;
  flex-shrink: 0;
  border-radius: 999px;
  background: radial-gradient(circle at 32% 28%, color-mix(in srgb, var(--badge-color) 72%, #fff), var(--badge-color) 70%);
  box-shadow: 0 2px 6px color-mix(in srgb, var(--badge-color) 38%, transparent), inset 0 1px 0 rgba(255, 255, 255, 0.35);
  border: 1.5px solid #fff;
}
.agent-badge.has-ring {
  outline: 2px solid color-mix(in srgb, var(--badge-color) 55%, transparent);
  outline-offset: 2px;
}
</style>
