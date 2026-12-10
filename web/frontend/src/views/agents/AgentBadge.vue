<script setup lang="ts">
import { computed, ref } from 'vue';
import { AGENT_ICONS, agentProfile, type AgentId } from '../../agents/roster';

const props = withDefaults(
  defineProps<{
    agentId: AgentId;
    size?: number;
    ring?: boolean;
    /** 地图上无背景框直出 3D 吉祥物；面板中可带柔和主题底盘 */
    frameless?: boolean;
  }>(),
  { size: 32, ring: false, frameless: true },
);

const failed = ref(false);
const profile = computed(() => agentProfile(props.agentId));
const mascotUrl = computed(() => (failed.value ? undefined : profile.value?.mascotUrl));
const path = computed(() => AGENT_ICONS[profile.value?.icon ?? 'hub']);
</script>

<template>
  <span
    class="agent-badge"
    :class="{ 'has-ring': ring, 'is-frameless': frameless && !!mascotUrl }"
    :style="{ width: `${size}px`, height: `${size}px`, '--badge-color': profile?.color ?? '#64748b' }"
    :title="profile?.mascotTitle ? `${profile.name} · ${profile.mascotTitle}` : profile?.name"
    role="img"
    :aria-label="`${profile?.name ?? agentId} 卡通形象`"
  >
    <img
      v-if="mascotUrl"
      :src="mascotUrl"
      :alt="`${profile?.name ?? agentId} 卡通形象`"
      class="agent-mascot-img"
      draggable="false"
      decoding="async"
      @error="failed = true"
    />
    <svg v-else viewBox="0 0 24 24" :width="size * 0.58" :height="size * 0.58" aria-hidden="true">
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
  overflow: visible;
}
.agent-badge.is-frameless {
  background: transparent;
  border: 0;
  box-shadow: none;
  border-radius: 0;
}
.agent-mascot-img {
  width: 100%;
  height: 100%;
  object-fit: contain;
  display: block;
  filter: drop-shadow(0 3px 5px rgba(15, 23, 42, 0.28));
  pointer-events: none;
}
.agent-badge.has-ring {
  border-radius: 999px;
  background: radial-gradient(circle at 50% 60%, color-mix(in srgb, var(--badge-color) 16%, #fff), #ffffff 80%);
  border: 2px solid color-mix(in srgb, var(--badge-color) 72%, #fff);
  box-shadow: 0 4px 12px color-mix(in srgb, var(--badge-color) 28%, transparent);
  padding: 2px;
}
</style>
