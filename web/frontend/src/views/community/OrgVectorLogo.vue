<script setup lang="ts">
import { computed } from 'vue';
import { resolveOrgLogoSpec } from '../../community/orgLogo';

const props = defineProps<{
  name: string;
  size: number;
}>();

const spec = computed(() => resolveOrgLogoSpec(props.name));
const gradId = computed(() => `org-g-${spec.value.uid}`);
const softId = computed(() => `org-s-${spec.value.uid}`);
</script>

<template>
  <svg
    class="org-vector-logo"
    :width="size"
    :height="size"
    viewBox="0 0 40 40"
    fill="none"
    aria-hidden="true"
  >
    <defs>
      <linearGradient :id="gradId" x1="3" y1="3" x2="37" y2="37" gradientUnits="userSpaceOnUse">
        <stop offset="0%" :stop-color="spec.c1" />
        <stop offset="100%" :stop-color="spec.c2" />
      </linearGradient>
      <linearGradient :id="softId" x1="20" y1="2" x2="20" y2="38" gradientUnits="userSpaceOnUse">
        <stop offset="0%" stop-color="#ffffff" stop-opacity="0.34" />
        <stop offset="100%" stop-color="#ffffff" stop-opacity="0.02" />
      </linearGradient>
    </defs>

    <!-- Full-bleed frameless organic/geometric emblem base (no outer box) -->
    <g :transform="`rotate(${spec.rotation} 20 20)`">
      <!-- 0: Faceted Hexagon -->
      <path
        v-if="spec.silhouette === 0"
        d="M20 1.5L35.8 10.7V29.3L20 38.5L4.2 29.3V10.7L20 1.5Z"
        :fill="`url(#${gradId})`"
      />
      <!-- 1: Smooth Squircle-Star / Tri-Lobe -->
      <path
        v-else-if="spec.silhouette === 1"
        d="M20 1.5C27.5 1.5 31 5 35 11.5C39 18 39 22 35 28.5C31 35 27.5 38.5 20 38.5C12.5 38.5 9 35 5 28.5C1 22 1 18 5 11.5C9 5 12.5 1.5 20 1.5Z"
        :fill="`url(#${gradId})`"
      />
      <!-- 2: Rotated Diamond Prism -->
      <path
        v-else-if="spec.silhouette === 2"
        d="M20 1.2L38.8 20L20 38.8L1.2 20L20 1.2Z"
        :fill="`url(#${gradId})`"
      />
      <!-- 3: Octagon Crest -->
      <path
        v-else-if="spec.silhouette === 3"
        d="M12.5 2H27.5L38 12.5V27.5L27.5 38H12.5L2 27.5V12.5L12.5 2Z"
        :fill="`url(#${gradId})`"
      />
      <!-- 4: Heraldic Shield -->
      <path
        v-else-if="spec.silhouette === 4"
        d="M20 1.5L36 7.2V19.5C36 29.2 28.8 35.8 20 38.6C11.2 35.8 4 29.2 4 19.5V7.2L20 1.5Z"
        :fill="`url(#${gradId})`"
      />
      <!-- 5: Interlocking Orbital Rings -->
      <g v-else-if="spec.silhouette === 5">
        <circle cx="20" cy="20" r="17.5" :fill="`url(#${gradId})`" />
        <ellipse
          cx="20" cy="20" rx="18.5" ry="9"
          transform="rotate(-32 20 20)"
          :stroke="spec.c3" stroke-width="2.2" stroke-opacity="0.85"
        />
      </g>
      <!-- 6: 4-Point Rounded Star -->
      <path
        v-else-if="spec.silhouette === 6"
        d="M20 1C23.5 11 29 16.5 39 20C29 23.5 23.5 29 20 39C16.5 29 11 23.5 1 20C11 16.5 16.5 11 20 1Z"
        :fill="`url(#${gradId})`"
      />
      <!-- 7: Twin Overlapping Discs / Infinity Badge -->
      <g v-else-if="spec.silhouette === 7">
        <circle cx="14.5" cy="20" r="13" :fill="spec.c1" />
        <circle cx="25.5" cy="20" r="13" :fill="spec.c2" fill-opacity="0.88" />
      </g>
      <!-- 8: Rounded Hexagon Badge -->
      <path
        v-else-if="spec.silhouette === 8"
        d="M17.2 2.4C18.9 1.4 21.1 1.4 22.8 2.4L34.4 9.1C36.1 10.1 37.2 11.9 37.2 13.9V26.1C37.2 28.1 36.1 29.9 34.4 30.9L22.8 37.6C21.1 38.6 18.9 38.6 17.2 37.6L5.6 30.9C3.9 29.9 2.8 28.1 2.8 26.1V13.9C2.8 11.9 3.9 10.1 5.6 9.1L17.2 2.4Z"
        :fill="`url(#${gradId})`"
      />
      <!-- 9: Asymmetric Droplet / Blade -->
      <path
        v-else
        d="M20 1.5C30.2 1.5 38.5 9.8 38.5 20V32.5C38.5 35.8 35.8 38.5 32.5 38.5H20C9.8 38.5 1.5 30.2 1.5 20C1.5 9.8 9.8 1.5 20 1.5Z"
        :fill="`url(#${gradId})`"
      />

      <!-- Subtle top-light sheen -->
      <circle cx="15" cy="13" r="12" :fill="`url(#${softId})`" />
    </g>

    <!-- Domain-specific crisp white tech symbol -->
    <g stroke="#ffffff" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round">
      <!-- 0: Neural constellation -->
      <g v-if="spec.symbol === 0">
        <path d="M13 15L20 11L27 15M13 15L20 28L27 15M13 15L27 15" stroke-opacity="0.8" />
        <circle cx="20" cy="11" r="2.2" fill="#ffffff" stroke="none" />
        <circle cx="13" cy="15" r="2.2" fill="#ffffff" stroke="none" />
        <circle cx="27" cy="15" r="2.2" fill="#ffffff" stroke="none" />
        <circle cx="20" cy="28" r="2.6" fill="#ffffff" stroke="none" />
      </g>
      <!-- 1: Wafer / chip -->
      <g v-else-if="spec.symbol === 1">
        <rect x="13.5" y="13.5" width="13" height="13" rx="2.5" fill="#ffffff" fill-opacity="0.22" />
        <rect x="17" y="17" width="6" height="6" rx="1" fill="#ffffff" stroke="none" />
        <path d="M16.5 10V13.5M23.5 10V13.5M16.5 26.5V30M23.5 26.5V30M10 16.5H13.5M10 23.5H13.5M26.5 16.5H30M26.5 23.5H30" />
      </g>
      <!-- 2: Data / Cloud layers -->
      <g v-else-if="spec.symbol === 2">
        <path d="M11.5 16L20 11.5L28.5 16L20 20.5L11.5 16Z" fill="#ffffff" fill-opacity="0.3" />
        <path d="M11.5 21L20 25.5L28.5 21" />
        <path d="M11.5 26L20 30.5L28.5 26" />
      </g>
      <!-- 3: Prism / Optical aperture -->
      <g v-else-if="spec.symbol === 3">
        <circle cx="20" cy="20" r="8.5" />
        <path d="M20 11.5L24 19.5M27.5 16L20 20M25 26.5L17.5 22M12.5 24L20 20" />
        <circle cx="20" cy="20" r="2.5" fill="#ffffff" stroke="none" />
      </g>
      <!-- 4: Signal / 5G waves -->
      <g v-else-if="spec.symbol === 4">
        <circle cx="20" cy="26" r="2.3" fill="#ffffff" stroke="none" />
        <path d="M14.5 21.5C16 19.8 17.9 19 20 19C22.1 19 24 19.8 25.5 21.5" />
        <path d="M10.5 17.5C13.1 14.8 16.4 13.5 20 13.5C23.6 13.5 26.9 14.8 29.5 17.5" />
      </g>
      <!-- 5: Harmony / Dual-device interlocking frames -->
      <g v-else-if="spec.symbol === 5">
        <rect x="11" y="11" width="11.5" height="11.5" rx="3" fill="#ffffff" fill-opacity="0.22" />
        <rect x="17.5" y="17.5" width="11.5" height="11.5" rx="3" fill="#ffffff" fill-opacity="0.28" />
      </g>
      <!-- 6: Energy bolt -->
      <path
        v-else-if="spec.symbol === 6"
        d="M21.8 10.5L13 21.5H20L18.2 29.5L27 18.5H20L21.8 10.5Z"
        fill="#ffffff"
        fill-opacity="0.92"
      />
      <!-- 7: Autonomous / Trajectory -->
      <g v-else-if="spec.symbol === 7">
        <path d="M11 26C14 17 20 14 29 14" />
        <path d="M24 10.5L29 14L24.5 18" />
        <circle cx="12" cy="26" r="2.5" fill="#ffffff" stroke="none" />
      </g>
      <!-- 8: Security core / Keylock -->
      <g v-else-if="spec.symbol === 8">
        <rect x="13" y="18" width="14" height="10.5" rx="2.5" fill="#ffffff" fill-opacity="0.22" />
        <path d="M16 18V15C16 12.8 17.8 11 20 11C22.2 11 24 12.8 24 15V18" />
        <circle cx="20" cy="23.2" r="1.6" fill="#ffffff" stroke="none" />
      </g>
      <!-- 9: Precision crosshair / Quality -->
      <g v-else-if="spec.symbol === 9">
        <circle cx="20" cy="20" r="7" />
        <path d="M20 9.5V14M20 26V30.5M9.5 20H14M26 20H30.5" />
        <circle cx="20" cy="20" r="2" fill="#ffffff" stroke="none" />
      </g>
      <!-- 10: Atom orbit / Basic science -->
      <g v-else-if="spec.symbol === 10">
        <ellipse cx="20" cy="20" rx="10" ry="4.2" transform="rotate(35 20 20)" />
        <ellipse cx="20" cy="20" rx="10" ry="4.2" transform="rotate(-35 20 20)" />
        <circle cx="20" cy="20" r="2.2" fill="#ffffff" stroke="none" />
      </g>
      <!-- 11: Pulse wave / SRE -->
      <path
        v-else-if="spec.symbol === 11"
        d="M9.5 20.5H14.5L17.5 13L22 27L25 20.5H30.5"
      />
      <!-- 12: Open arch / Academy -->
      <g v-else-if="spec.symbol === 12">
        <path d="M11 26V15C11 13 13 12 16 13L20 14.5L24 13C27 12 29 13 29 15V26" />
        <path d="M20 14.5V27" />
      </g>
      <!-- 13: Isometric spark cube -->
      <g v-else>
        <path d="M20 11L28 15.5V24.5L20 29L12 24.5V15.5L20 11Z" fill="#ffffff" fill-opacity="0.2" />
        <path d="M12 15.5L20 20L28 15.5M20 20V29" />
      </g>
    </g>

    <!-- Micro accent variations for 313+ visual uniqueness -->
    <circle v-if="spec.accent === 1" cx="31.5" cy="9" r="2.3" :fill="spec.c3" />
    <circle v-else-if="spec.accent === 2" cx="8.5" cy="31" r="2.1" :fill="spec.c3" />
    <path
      v-else-if="spec.accent === 3"
      d="M7 9L11 7M29 33L33 31"
      :stroke="spec.c3"
      stroke-width="1.8"
      stroke-linecap="round"
    />
    <circle
      v-else-if="spec.accent === 4"
      cx="20"
      cy="20"
      r="16.5"
      stroke="#ffffff"
      stroke-opacity="0.24"
      stroke-width="1"
      stroke-dasharray="3 4"
    />
  </svg>
</template>

<style scoped>
.org-vector-logo {
  display: block;
  width: 100%;
  height: 100%;
  filter: drop-shadow(0 2px 5px rgba(15, 23, 42, 0.16));
}
</style>
