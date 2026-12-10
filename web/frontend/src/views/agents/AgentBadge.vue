<script setup lang="ts">
import { computed, ref } from 'vue';
import { AGENT_ICONS, agentProfile, type AgentId } from '../../agents/roster';

const props = withDefaults(
  defineProps<{
    agentId: AgentId;
    size?: number;
    ring?: boolean;
    /** 地图大头针模式：破框 3D 圆形棋子 + 底部尖角，彻底与复杂底图隔离 */
    pin?: boolean;
    theme?: 'day' | 'dusk';
  }>(),
  { size: 32, ring: false, pin: false, theme: 'day' },
);

const failed = ref(false);
const profile = computed(() => agentProfile(props.agentId));
const mascotUrl = computed(() => (failed.value ? undefined : profile.value?.mascotUrl));
const path = computed(() => AGENT_ICONS[profile.value?.icon ?? 'hub']);
</script>

<template>
  <span
    class="agent-badge"
    :class="{
      'has-ring': ring && !pin,
      'is-pin': pin,
      'is-dusk': theme === 'dusk',
    }"
    :style="{ width: `${size}px`, height: `${size}px`, '--badge-color': profile?.color ?? '#64748b' }"
    :title="profile?.mascotTitle ? `${profile.name} · ${profile.mascotTitle}` : profile?.name"
    role="img"
    :aria-label="`${profile?.name ?? agentId} 卡通形象`"
  >
    <span v-if="pin" class="pin-disc" aria-hidden="true" />
    <span v-if="pin" class="pin-tip" aria-hidden="true" />
    <img
      v-if="mascotUrl"
      :src="mascotUrl"
      :alt="`${profile?.name ?? agentId} 卡通形象`"
      class="agent-mascot-img"
      draggable="false"
      decoding="async"
      @error="failed = true"
    />
    <svg v-else viewBox="0 0 24 24" :width="size * 0.54" :height="size * 0.54" aria-hidden="true">
      <path :d="path" fill="none" stroke="#fff" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" />
    </svg>
  </span>
</template>

<style scoped>
.agent-badge {
  position: relative;
  display: inline-grid;
  place-items: center;
  flex-shrink: 0;
  border-radius: 999px;
  background: radial-gradient(circle at 35% 30%, #ffffff, color-mix(in srgb, var(--badge-color) 14%, #ffffff));
  box-shadow: 0 2px 6px rgba(15, 23, 42, 0.16);
  border: 1.5px solid color-mix(in srgb, var(--badge-color) 55%, #ffffff);
  overflow: visible;
}

.agent-mascot-img {
  position: relative;
  z-index: 2;
  width: 100%;
  height: 100%;
  object-fit: contain;
  display: block;
  pointer-events: none;
}

.agent-badge.has-ring {
  border-width: 2px;
  border-color: var(--badge-color);
  box-shadow: 0 4px 12px color-mix(in srgb, var(--badge-color) 28%, transparent);
  padding: 2px;
}

/* 方案 2：破框 3D 圆形棋子 Pin */
.agent-badge.is-pin {
  background: transparent;
  border: 0;
  box-shadow: none;
}

.pin-disc {
  position: absolute;
  inset: 0;
  z-index: 1;
  border-radius: 999px;
  background: radial-gradient(circle at 38% 28%, #ffffff 42%, color-mix(in srgb, var(--badge-color) 18%, #ffffff) 100%);
  border: 3px solid var(--badge-color);
  box-shadow:
    0 0 0 2px rgba(255, 255, 255, 0.94),
    0 6px 14px rgba(15, 23, 42, 0.36);
}

.agent-badge.is-pin.is-dusk .pin-disc {
  background: radial-gradient(circle at 38% 28%, #f8fafc 30%, color-mix(in srgb, var(--badge-color) 24%, #e2e8f0) 100%);
  box-shadow:
    0 0 0 2px rgba(255, 255, 255, 0.88),
    0 0 14px color-mix(in srgb, var(--badge-color) 55%, transparent),
    0 6px 16px rgba(2, 6, 23, 0.65);
}

.pin-tip {
  position: absolute;
  left: 50%;
  bottom: -6px;
  z-index: 0;
  width: 12px;
  height: 12px;
  background: var(--badge-color);
  border-right: 2px solid rgba(255, 255, 255, 0.92);
  border-bottom: 2px solid rgba(255, 255, 255, 0.92);
  transform: translateX(-50%) rotate(45deg);
  box-shadow: 2px 2px 6px rgba(15, 23, 42, 0.25);
}

/* 破框探出：萌宠适度放大并略微向上破出圆形边框 */
.agent-badge.is-pin .agent-mascot-img {
  width: 124%;
  height: 124%;
  transform: translateY(-10%);
  filter: drop-shadow(0 3px 4px rgba(15, 23, 42, 0.26));
}
</style>
