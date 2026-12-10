<script setup lang="ts">
import { computed, ref } from 'vue';
import { AGENT_ICONS, agentProfile, type AgentId } from '../../agents/roster';

const props = withDefaults(
  defineProps<{
    agentId: AgentId;
    size?: number;
    ring?: boolean;
    /** 地图大头针模式：破框 3D 圆形棋子 + 底部小尖角 */
    pin?: boolean;
    /** 仅当角色参与当前演练且未暂停时播放专属 4 姿势动作精灵帧 */
    animated?: boolean;
    theme?: 'day' | 'dusk';
  }>(),
  { size: 32, ring: false, pin: false, animated: false, theme: 'day' },
);

const failed = ref(false);
const profile = computed(() => agentProfile(props.agentId));
const mascotUrl = computed(() => (failed.value ? undefined : profile.value?.mascotUrl));
const useSprite = computed(() => props.animated && !failed.value && !!profile.value?.spriteUrl);
const spriteDuration = computed(() => `${profile.value?.spriteDurationMs ?? 2100}ms`);
const path = computed(() => AGENT_ICONS[profile.value?.icon ?? 'hub']);
</script>

<template>
  <span
    class="agent-badge"
    :class="{
      'has-ring': ring && !pin,
      'is-pin': pin,
      'is-dusk': theme === 'dusk',
      'is-sprite': useSprite,
    }"
    :style="{
      width: `${size}px`,
      height: `${size}px`,
      '--badge-color': profile?.color ?? '#64748b',
      '--sprite-duration': spriteDuration,
    }"
    :title="profile?.mascotTitle ? `${profile.name} · ${profile.mascotTitle}` : profile?.name"
    role="img"
    :aria-label="`${profile?.name ?? agentId} 卡通形象`"
  >
    <span v-if="pin" class="pin-disc" aria-hidden="true" />
    <span v-if="pin" class="pin-tip" aria-hidden="true" />
    <span
      v-if="useSprite"
      class="agent-sprite-frame"
      :style="{ backgroundImage: `url(${profile?.spriteUrl})` }"
      aria-hidden="true"
    />
    <img
      v-else-if="mascotUrl"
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
  box-shadow: 0 2px 5px rgba(15, 23, 42, 0.14);
  border: 1.5px solid color-mix(in srgb, var(--badge-color) 55%, #ffffff);
  overflow: visible;
}

.agent-mascot-img,
.agent-sprite-frame {
  position: relative;
  z-index: 2;
  width: 100%;
  height: 100%;
  display: block;
  pointer-events: none;
}

.agent-mascot-img {
  object-fit: contain;
}

.agent-sprite-frame {
  background-repeat: no-repeat;
  background-size: 400% 100%;
  background-position: 0% 50%;
  animation: sprite-4pose var(--sprite-duration, 2100ms) steps(4, end) infinite;
}

@keyframes sprite-4pose {
  from { background-position: 0% 50%; }
  to { background-position: 133.3333% 50%; }
}

.agent-badge.has-ring {
  border-width: 2px;
  border-color: var(--badge-color);
  box-shadow: 0 4px 12px color-mix(in srgb, var(--badge-color) 28%, transparent);
  padding: 2px;
}

/* 精巧版破框 3D 圆形棋子 Pin */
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
  background: radial-gradient(circle at 38% 28%, #ffffff 48%, color-mix(in srgb, var(--badge-color) 16%, #ffffff) 100%);
  border: 2px solid var(--badge-color);
  box-shadow:
    0 0 0 1.5px rgba(255, 255, 255, 0.92),
    0 4px 10px rgba(15, 23, 42, 0.28);
}

.agent-badge.is-pin.is-dusk .pin-disc {
  background: radial-gradient(circle at 38% 28%, #f8fafc 35%, color-mix(in srgb, var(--badge-color) 24%, #e2e8f0) 100%);
  box-shadow:
    0 0 0 1.5px rgba(255, 255, 255, 0.85),
    0 0 10px color-mix(in srgb, var(--badge-color) 48%, transparent),
    0 4px 12px rgba(2, 6, 23, 0.6);
}

.pin-tip {
  position: absolute;
  left: 50%;
  bottom: -4px;
  z-index: 0;
  width: 8px;
  height: 8px;
  background: var(--badge-color);
  border-right: 1.5px solid rgba(255, 255, 255, 0.92);
  border-bottom: 1.5px solid rgba(255, 255, 255, 0.92);
  transform: translateX(-50%) rotate(45deg);
}

/* 破框探出 */
.agent-badge.is-pin .agent-mascot-img,
.agent-badge.is-pin .agent-sprite-frame {
  width: 122%;
  height: 122%;
  transform: translateY(-9%);
  filter: drop-shadow(0 2px 3px rgba(15, 23, 42, 0.24));
}

@media (prefers-reduced-motion: reduce) {
  .agent-sprite-frame { animation: none; }
}
</style>
