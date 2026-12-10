<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, reactive, ref, watch } from 'vue';
import {
  BUILDINGS,
  PLAZA,
  WORLD,
  ZONES,
  approachPosition,
  buildRoute,
  buildingOf,
  clamp,
  homePosition,
  plazaSlot,
  pointAlong,
  routeLength,
  type Point,
} from '../../agents/campusLayout';
import { paintCampus } from '../../agents/campusPainter';
import { ALL_AGENTS, XIAOJIA_ID, agentName, agentProfile, type AgentId } from '../../agents/roster';
import {
  AGENT_STATUS_LABELS,
  EVENT_KIND_LABELS,
  linkStyleOf,
  type AgentEvent,
  type AgentLocation,
  type AgentStatus,
  type LinkStyle,
  type SandboxSnapshot,
} from '../../agents/protocol';
import AgentBadge from './AgentBadge.vue';
import XiaoJiaAvatar from '../../components/assistant/XiaoJiaAvatar.vue';

const props = withDefaults(
  defineProps<{
    snapshot: SandboxSnapshot;
    selected: AgentId | null;
    follow?: boolean;
    paused?: boolean;
    animate?: boolean;
  }>(),
  { follow: false, paused: false, animate: true },
);

const emit = defineEmits<{
  (e: 'select', id: AgentId): void;
  (e: 'open-event', eventId: string): void;
}>();

/** 运营告警与运营负责人（人）在地图上的锚点 */
const ALERT_ANCHOR: Point = [500, 214];
const HUMAN_ANCHOR: Point = [500, 446];

const LINK_COLORS: Record<LinkStyle, string> = {
  dispatch: '#2563eb',
  consult: '#7c3aed',
  handoff: '#ea580c',
  approval: '#c08a00',
  report: '#16a34a',
};

const viewport = ref<HTMLDivElement>();
const groundCanvas = ref<HTMLCanvasElement>();
const tracesCanvas = ref<HTMLCanvasElement>();

const camera = reactive({ zoom: 1, cx: WORLD.width / 2, cy: WORLD.height / 2, manual: false });
const view = reactive({ width: 0, height: 0, fit: 1, scale: 1, x: 0, y: 0 });

interface Motion {
  target: Point;
  route: Point[] | null;
  length: number;
  start: number;
  duration: number;
  pausedAt: number | null;
}

const positions = reactive<Record<string, { x: number; y: number }>>(
  Object.fromEntries(ALL_AGENTS.map(agent => {
    const [x, y] = homePosition(agent.id);
    return [agent.id, { x, y }];
  })),
);
const moving = reactive<Record<string, boolean>>({});
const motions = new Map<string, Motion>();
const reducedMotion = typeof window !== 'undefined' && window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;

function locationPoint(id: AgentId, location: AgentLocation): Point {
  if (location.kind === 'plaza') return plazaSlot(location.index, location.count);
  if (location.kind === 'near') return approachPosition(location.target, location.index, location.count);
  return homePosition(id);
}

function startMotion(id: AgentId, target: Point, now: number, animate: boolean) {
  const current: Point = [positions[id]!.x, positions[id]!.y];
  const route = buildRoute(current, target);
  const length = routeLength(route);
  if (!animate || length < 6) {
    positions[id] = { x: target[0], y: target[1] };
    motions.set(id, { target, route: null, length: 0, start: now, duration: 0, pausedAt: null });
    moving[id] = false;
    return;
  }
  motions.set(id, {
    target,
    route,
    length,
    start: now,
    duration: clamp(length * 2.6, 520, 1700),
    pausedAt: props.paused ? now : null,
  });
  moving[id] = true;
}

function applySnapshot(snapshot: SandboxSnapshot, animate: boolean) {
  const now = performance.now();
  for (const agent of ALL_AGENTS) {
    const state = snapshot.agents[agent.id];
    if (!state) continue;
    const target = locationPoint(agent.id, state.location);
    const previous = motions.get(agent.id)?.target;
    if (!previous || Math.hypot(previous[0] - target[0], previous[1] - target[1]) > 0.5) {
      startMotion(agent.id, target, now, animate && !reducedMotion);
    }
  }
}

function advanceMotions(now: number) {
  for (const [id, motion] of motions) {
    if (!motion.route || motion.pausedAt !== null) continue;
    const progress = (now - motion.start) / motion.duration;
    if (progress >= 1) {
      positions[id] = { x: motion.target[0], y: motion.target[1] };
      motion.route = null;
      moving[id] = false;
      continue;
    }
    const eased = progress < 0.5 ? 2 * progress * progress : 1 - Math.pow(-2 * progress + 2, 2) / 2;
    const [x, y] = pointAlong(motion.route, eased * motion.length);
    positions[id] = { x, y };
  }
}

/* ---------------- 相机（移植自 HC applyCamera / zoomBy / panBy） ---------------- */

function applyCamera() {
  const scale = view.fit * camera.zoom;
  const offset = (size: number, worldSize: number, center: number) => {
    const full = worldSize * scale;
    return full <= size ? (size - full) / 2 : clamp(size / 2 - center * scale, size - full, 0);
  };
  view.scale = scale;
  view.x = offset(view.width, WORLD.width, camera.cx);
  view.y = offset(view.height, WORLD.height, camera.cy);
}

function updateViewport() {
  const el = viewport.value;
  if (!el) return;
  view.width = el.clientWidth;
  view.height = el.clientHeight;
  view.fit = Math.min(view.width / WORLD.width, view.height / WORLD.height) || 1;
  applyCamera();
}

function centerOn(point: Point, zoom: number) {
  camera.cx = point[0];
  camera.cy = point[1];
  camera.zoom = Math.max(camera.zoom, zoom);
  applyCamera();
}

function zoomBy(delta: number) {
  camera.cx = (view.width / 2 - view.x) / view.scale;
  camera.cy = (view.height / 2 - view.y) / view.scale;
  camera.zoom = clamp(camera.zoom * 1.22 ** delta, 1, 4);
  camera.manual = true;
  applyCamera();
}

function resetView() {
  camera.zoom = 1;
  camera.cx = WORLD.width / 2;
  camera.cy = WORLD.height / 2;
  camera.manual = false;
  applyCamera();
}

function panBy(dx: number, dy: number) {
  camera.cx = (view.width / 2 - view.x - dx) / view.scale;
  camera.cy = (view.height / 2 - view.y - dy) / view.scale;
  camera.manual = true;
  applyCamera();
}

function focusBuilding(id: string) {
  const building = buildingOf(id);
  if (!building) return;
  camera.manual = false;
  centerOn([building.x + building.width / 2, building.y + building.height / 2], 2);
  emit('select', id);
}

defineExpose({ zoomBy, resetView, focusBuilding });

let drag: { id: number; startX: number; startY: number; x: number; y: number; active: boolean } | null = null;
let blockClickUntil = 0;

function onPointerDown(event: PointerEvent) {
  if (!event.isPrimary || event.button !== 0) return;
  drag = { id: event.pointerId, startX: event.clientX, startY: event.clientY, x: event.clientX, y: event.clientY, active: false };
}
function onPointerMove(event: PointerEvent) {
  if (!drag || drag.id !== event.pointerId) return;
  if (!drag.active && Math.hypot(event.clientX - drag.startX, event.clientY - drag.startY) < 6) return;
  if (!drag.active) {
    drag.active = true;
    viewport.value?.setPointerCapture(event.pointerId);
  }
  panBy(event.clientX - drag.x, event.clientY - drag.y);
  drag.x = event.clientX;
  drag.y = event.clientY;
}
function endDrag(event: PointerEvent) {
  if (!drag || drag.id !== event.pointerId) return;
  if (drag.active) blockClickUntil = performance.now() + 80;
  drag = null;
}
function onClickCapture(event: MouseEvent) {
  if (event.detail && performance.now() < blockClickUntil) {
    event.preventDefault();
    event.stopPropagation();
  }
}
function onWheel(event: WheelEvent) {
  if (!event.ctrlKey && !event.metaKey) return;
  event.preventDefault();
  zoomBy(Math.sign(-event.deltaY) * 0.6);
}
function onKeydown(event: KeyboardEvent) {
  const actions: Record<string, () => void> = {
    '+': () => zoomBy(1),
    '=': () => zoomBy(1),
    '-': () => zoomBy(-1),
    Home: resetView,
    ArrowLeft: () => panBy(40, 0),
    ArrowRight: () => panBy(-40, 0),
    ArrowUp: () => panBy(0, 40),
    ArrowDown: () => panBy(0, -40),
  };
  const action = actions[event.key];
  if (!action) return;
  event.preventDefault();
  action();
}

/* ---------------- 连线与路线（traces 层） ---------------- */

const beatEvents = computed<AgentEvent[]>(() => {
  const ids = new Set(props.snapshot.beatEventIds);
  return props.snapshot.timeline.filter(event => ids.has(event.id));
});

function anchorOf(id: string): Point {
  if (id === 'system') return ALERT_ANCHOR;
  if (id === 'human') return HUMAN_ANCHOR;
  const pos = positions[id];
  return pos ? [pos.x, pos.y - 12] : [PLAZA.x, PLAZA.y];
}

function drawTraces(now: number) {
  const canvas = tracesCanvas.value;
  const ctx = canvas?.getContext('2d');
  if (!canvas || !ctx) return;
  const ratio = canvas.width / WORLD.width;
  ctx.setTransform(ratio, 0, 0, ratio, 0, 0);
  ctx.clearRect(0, 0, WORLD.width, WORLD.height);

  // 参与者楼宇高亮
  const engaged = Object.values(props.snapshot.agents).filter(state => state.engaged && state.id !== XIAOJIA_ID);
  for (const state of engaged) {
    const building = buildingOf(state.id);
    if (!building) continue;
    const color = agentProfile(state.id)?.color ?? '#2563eb';
    ctx.save();
    ctx.strokeStyle = color;
    ctx.globalAlpha = 0.55 + 0.25 * Math.sin(now / 420);
    ctx.lineWidth = 2.5;
    ctx.shadowColor = color;
    ctx.shadowBlur = 12;
    ctx.beginPath();
    ctx.roundRect(building.x - 3, building.y - 3, building.width + 6, building.height + 6, 11);
    ctx.stroke();
    ctx.restore();
  }

  // 行走路线（移植自 HC drawRoute）
  for (const [id, motion] of motions) {
    if (!motion.route) continue;
    ctx.save();
    ctx.strokeStyle = (agentProfile(id)?.color ?? '#64748b') + '99';
    ctx.lineWidth = 2;
    ctx.setLineDash([3, 4]);
    ctx.beginPath();
    motion.route.forEach(([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)));
    ctx.stroke();
    ctx.restore();
  }

  // 本拍消息连线
  const phase = props.paused ? 0 : now / 28;
  for (const event of beatEvents.value) {
    const style = linkStyleOf(event.kind);
    if (!style) continue;
    const color = LINK_COLORS[style];
    const from = anchorOf(String(event.from));
    for (const to of event.to) {
      const end = anchorOf(to);
      const dx = end[0] - from[0];
      const dy = end[1] - from[1];
      const length = Math.hypot(dx, dy);
      if (length < 14) continue;
      const bend = Math.min(60, length * 0.16);
      const cx = (from[0] + end[0]) / 2 - (dy / length) * bend;
      const cy = (from[1] + end[1]) / 2 + (dx / length) * bend;
      ctx.save();
      ctx.lineCap = 'round';
      ctx.strokeStyle = color;
      ctx.globalAlpha = 0.28;
      ctx.lineWidth = event.to.length > 6 ? 1.6 : 3;
      if (style === 'consult') ctx.setLineDash([6, 5]);
      ctx.beginPath();
      ctx.moveTo(from[0], from[1]);
      ctx.quadraticCurveTo(cx, cy, end[0], end[1]);
      ctx.stroke();
      ctx.globalAlpha = 0.9;
      ctx.lineWidth = event.to.length > 6 ? 1.4 : 2.2;
      ctx.setLineDash([7, 12]);
      ctx.lineDashOffset = -phase;
      ctx.beginPath();
      ctx.moveTo(from[0], from[1]);
      ctx.quadraticCurveTo(cx, cy, end[0], end[1]);
      ctx.stroke();
      // 箭头
      const angle = Math.atan2(end[1] - cy, end[0] - cx);
      ctx.setLineDash([]);
      ctx.fillStyle = color;
      ctx.beginPath();
      ctx.moveTo(end[0], end[1]);
      ctx.lineTo(end[0] - 8 * Math.cos(angle - 0.4), end[1] - 8 * Math.sin(angle - 0.4));
      ctx.lineTo(end[0] - 8 * Math.cos(angle + 0.4), end[1] - 8 * Math.sin(angle + 0.4));
      ctx.closePath();
      ctx.fill();
      ctx.restore();
    }
  }
}

/* ---------------- 帧循环 ---------------- */

let frame = 0;
function tick(now: number) {
  frame = window.requestAnimationFrame(tick);
  advanceMotions(now);
  if (props.follow && !camera.manual && props.selected && positions[props.selected]) {
    const pos = positions[props.selected]!;
    centerOn([pos.x, pos.y], 1.6);
  }
  drawTraces(now);
}

watch(
  () => props.paused,
  paused => {
    const now = performance.now();
    for (const motion of motions.values()) {
      if (!motion.route) continue;
      if (paused && motion.pausedAt === null) motion.pausedAt = now;
      else if (!paused && motion.pausedAt !== null) {
        motion.start += now - motion.pausedAt;
        motion.pausedAt = null;
      }
    }
  },
);

watch(
  () => props.snapshot,
  snapshot => applySnapshot(snapshot, props.animate),
);

watch(
  () => [props.follow, props.selected] as const,
  () => {
    if (props.follow) camera.manual = false;
  },
);

let resizeObserver: ResizeObserver | null = null;

onMounted(() => {
  if (groundCanvas.value) paintCampus(groundCanvas.value, 2.5);
  if (tracesCanvas.value) {
    tracesCanvas.value.width = WORLD.width * 2;
    tracesCanvas.value.height = WORLD.height * 2;
  }
  applySnapshot(props.snapshot, false);
  resizeObserver = new ResizeObserver(updateViewport);
  if (viewport.value) resizeObserver.observe(viewport.value);
  updateViewport();
  frame = window.requestAnimationFrame(tick);
});

onBeforeUnmount(() => {
  window.cancelAnimationFrame(frame);
  resizeObserver?.disconnect();
});

/* ---------------- 呈现 ---------------- */

const worldStyle = computed(() => ({
  transform: `translate(${view.x}px, ${view.y}px) scale(${view.scale})`,
  '--label-size': `${Math.max(8, 10.5 / (view.scale || 1))}px`,
}));

const hasEngaged = computed(() => Object.values(props.snapshot.agents).some(state => state.engaged));

function displayStatus(id: AgentId): AgentStatus {
  if (moving[id]) return 'walking';
  return props.snapshot.agents[id]?.status ?? 'idle';
}

const actors = computed(() =>
  ALL_AGENTS.map(agent => {
    const state = props.snapshot.agents[agent.id];
    const status = displayStatus(agent.id);
    return {
      id: agent.id,
      name: agent.name,
      color: agent.color,
      status,
      label: `${agent.name} · ${AGENT_STATUS_LABELS[status]}`,
      dim: hasEngaged.value && agent.id !== XIAOJIA_ID && !state?.engaged,
      away: status === 'walking' || state?.location.kind !== 'home',
      pos: positions[agent.id]!,
    };
  }),
);

function actorName(id: string): string {
  if (id === 'human') return '运营负责人';
  if (id === 'system') return '运营告警';
  return agentName(id);
}

const bubbles = computed(() => {
  const ids = new Set(props.snapshot.spotlightEventIds);
  const events = props.snapshot.timeline.filter(event => {
    if (!ids.has(event.id) && !(props.selected && event.from === props.selected && props.snapshot.beatEventIds.includes(event.id))) return false;
    return true;
  });
  return events.slice(-3).map(event => {
    const [x, y] = anchorOf(String(event.from));
    const recipients = event.to.length > 3 ? `${event.to.length} 个子 Agent` : event.to.map(actorName).join('、');
    return {
      id: event.id,
      heading: `${actorName(String(event.from))} → ${recipients || '记录'} · ${EVENT_KIND_LABELS[event.kind]}`,
      text: event.text,
      left: clamp(x, 116, WORLD.width - 116),
      top: Math.max(46, y - 22),
      color: event.from === 'system' ? '#dc2626' : event.from === 'human' ? '#c08a00' : agentProfile(String(event.from))?.color ?? '#334155',
    };
  });
});

const hasSystemEvent = computed(() => beatEvents.value.some(e => e.from === 'system' || e.to.includes('system')));
const hasHumanEvent = computed(() => beatEvents.value.some(e => e.from === 'human' || e.to.includes('human')) || !!props.snapshot.pending);
</script>

<template>
  <div
    ref="viewport"
    class="campus"
    tabindex="0"
    role="region"
    aria-label="稼先频道园区沙盘：方向键平移，加减键缩放，Home 回到全景；按住 Ctrl 或 ⌘ 滚动缩放"
    @pointerdown="onPointerDown"
    @pointermove="onPointerMove"
    @pointerup="endDrag"
    @pointercancel="endDrag"
    @lostpointercapture="endDrag"
    @click.capture="onClickCapture"
    @wheel="onWheel"
    @keydown="onKeydown"
  >
    <div class="campus-world" :style="worldStyle">
      <canvas ref="groundCanvas" class="campus-layer" />
      <canvas ref="tracesCanvas" class="campus-layer" />

      <div class="campus-labels">
        <span
          v-for="zone in ZONES"
          :key="zone.id"
          class="zone-label"
          :style="{ left: `${zone.x + 14}px`, top: `${zone.y + 9}px` }"
        >{{ zone.label }}</span>
        <span class="plaza-label" :style="{ left: `${PLAZA.x}px`, top: `${PLAZA.y + PLAZA.radius - 14}px` }">小稼中枢</span>
        <span
          class="anchor-chip alert"
          :class="{ active: hasSystemEvent }"
          :style="{ left: `${ALERT_ANCHOR[0]}px`, top: `${ALERT_ANCHOR[1]}px` }"
        >运营告警</span>
        <span
          class="anchor-chip human"
          :class="{ active: hasHumanEvent }"
          :style="{ left: `${HUMAN_ANCHOR[0]}px`, top: `${HUMAN_ANCHOR[1]}px` }"
        >运营负责人（你）</span>
      </div>

      <button
        v-for="building in BUILDINGS"
        :key="building.id"
        type="button"
        class="campus-building"
        :style="{ left: `${building.x}px`, top: `${building.y}px`, width: `${building.width}px`, height: `${building.height}px` }"
        :aria-label="`${agentName(building.id)} 频道楼`"
        :aria-pressed="selected === building.id"
        @click="focusBuilding(building.id)"
      >
        <span class="building-sign" :style="{ '--sign-color': agentProfile(building.id)?.color }">{{ agentName(building.id) }}</span>
      </button>

      <button
        v-for="actor in actors"
        :key="actor.id"
        type="button"
        class="campus-actor"
        :class="{ 'is-xiaojia': actor.id === XIAOJIA_ID, 'is-dim': actor.dim, 'is-selected': selected === actor.id, 'is-away': actor.away }"
        :data-status="actor.status"
        :data-actor="actor.id"
        :style="{ left: `${actor.pos.x}px`, top: `${actor.pos.y}px`, '--actor-color': actor.color }"
        :aria-label="actor.label"
        :title="actor.label"
        :aria-pressed="selected === actor.id"
        @click="emit('select', actor.id)"
      >
        <XiaoJiaAvatar v-if="actor.id === XIAOJIA_ID" :size="44" :animated="!paused" />
        <AgentBadge v-else :agent-id="actor.id" :size="24" />
        <span v-if="actor.id !== XIAOJIA_ID" class="actor-label">{{ actor.name }}</span>
      </button>

      <button
        v-for="bubble in bubbles"
        :key="bubble.id"
        type="button"
        class="campus-bubble"
        :style="{ left: `${bubble.left}px`, top: `${bubble.top}px`, '--bubble-color': bubble.color }"
        :aria-label="`${bubble.heading}：${bubble.text}`"
        @click="emit('open-event', bubble.id)"
      >
        <span class="bubble-heading">{{ bubble.heading }}</span>
        <span class="bubble-copy">{{ bubble.text }}</span>
      </button>
    </div>
  </div>
</template>

<style scoped>
.campus {
  position: relative;
  width: 100%;
  height: 100%;
  overflow: hidden;
  background: #eef3f9;
  cursor: grab;
  touch-action: pan-y;
  user-select: none;
  outline: none;
}
.campus:focus-visible { box-shadow: inset 0 0 0 2px rgba(37, 99, 235, 0.55); }
.campus:active { cursor: grabbing; }
.campus-world {
  position: absolute;
  top: 0;
  left: 0;
  width: 1000px;
  height: 640px;
  transform-origin: top left;
}
.campus-layer {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  pointer-events: none;
}
.campus-labels { position: absolute; inset: 0; pointer-events: none; }
.zone-label {
  position: absolute;
  font-size: var(--label-size);
  font-weight: 700;
  color: #475569;
  letter-spacing: 0.04em;
}
.plaza-label {
  position: absolute;
  transform: translateX(-50%);
  font-size: var(--label-size);
  font-weight: 700;
  color: #c2410c;
  white-space: nowrap;
}
.anchor-chip {
  position: absolute;
  transform: translate(-50%, -50%);
  padding: 2px 8px;
  border-radius: 999px;
  font-size: var(--label-size);
  font-weight: 650;
  white-space: nowrap;
  background: #fff;
  border: 1px solid rgba(15, 23, 42, 0.12);
  color: #64748b;
  opacity: 0.75;
  transition: opacity 0.2s, box-shadow 0.2s;
}
.anchor-chip.alert.active { color: #dc2626; border-color: rgba(220, 38, 38, 0.45); box-shadow: 0 0 0 4px rgba(220, 38, 38, 0.12); opacity: 1; }
.anchor-chip.human.active { color: #a16207; border-color: rgba(202, 138, 4, 0.5); box-shadow: 0 0 0 4px rgba(202, 138, 4, 0.14); opacity: 1; }

.campus button { font: inherit; }
.campus-building {
  position: absolute;
  padding: 0;
  border: 0;
  background: transparent;
  cursor: pointer;
  border-radius: 9px;
}
.campus-building:hover,
.campus-building[aria-pressed='true'] { box-shadow: 0 0 0 2px rgba(37, 99, 235, 0.35); }
.building-sign {
  position: absolute;
  left: 50%;
  top: 1px;
  transform: translateX(-50%);
  font-size: var(--label-size);
  line-height: 1.3;
  font-weight: 700;
  color: #fff;
  white-space: nowrap;
  text-shadow: 0 1px 1px rgba(0, 0, 0, 0.25);
}

.campus-actor {
  position: absolute;
  z-index: 2;
  display: grid;
  justify-items: center;
  padding: 0;
  border: 0;
  background: transparent;
  cursor: pointer;
  transform: translate(-50%, -100%);
  transition: opacity 0.3s;
}
.campus-actor.is-dim { opacity: 0.42; }
.campus-actor.is-selected { z-index: 4; }
.campus-actor.is-selected :deep(.agent-badge) { outline: 2px solid var(--actor-color); outline-offset: 2px; }
.campus-actor[data-status='talking'] :deep(.agent-badge) { animation: talk-pulse 1.1s ease-in-out infinite; }
.campus-actor[data-status='working'] :deep(.agent-badge) { box-shadow: 0 0 0 3px color-mix(in srgb, var(--actor-color) 25%, transparent); }
.campus-actor[data-status='walking'] :deep(.agent-badge) { animation: walk-bob 0.36s ease-in-out infinite alternate; }
.campus-actor.is-xiaojia { z-index: 3; transform: translate(-50%, -88%); }
.actor-label {
  position: absolute;
  top: 100%;
  left: 50%;
  transform: translateX(-50%);
  visibility: hidden;
  margin-top: 1px;
  padding: 0 4px;
  border-radius: 4px;
  font-size: calc(var(--label-size) * 0.86);
  line-height: 1.35;
  font-weight: 650;
  color: #fff;
  background: color-mix(in srgb, var(--actor-color) 88%, #0f172a);
  white-space: nowrap;
}
.campus-actor.is-away .actor-label,
.campus-actor.is-selected .actor-label,
.campus-actor:hover .actor-label,
.campus-actor:focus-visible .actor-label { visibility: visible; }
@keyframes talk-pulse {
  0%, 100% { box-shadow: 0 0 0 0 color-mix(in srgb, var(--actor-color) 45%, transparent); }
  50% { box-shadow: 0 0 0 6px color-mix(in srgb, var(--actor-color) 0%, transparent); }
}
@keyframes walk-bob { from { transform: translateY(0); } to { transform: translateY(-2px); } }

.campus-bubble {
  position: absolute;
  z-index: 5;
  display: grid;
  gap: 2px;
  width: max-content;
  max-width: 220px;
  padding: 6px 9px 7px;
  border: 1px solid color-mix(in srgb, var(--bubble-color) 45%, #fff);
  border-left: 3px solid var(--bubble-color);
  border-radius: 9px;
  background: rgba(255, 255, 255, 0.97);
  box-shadow: 0 6px 18px rgba(15, 23, 42, 0.14);
  text-align: left;
  cursor: pointer;
  transform: translate(-50%, -100%);
}
.campus-bubble:hover { box-shadow: 0 8px 24px rgba(15, 23, 42, 0.2); }
.bubble-heading {
  font-size: max(var(--label-size), 8px);
  font-weight: 750;
  color: var(--bubble-color);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}
.bubble-copy {
  display: -webkit-box;
  overflow: hidden;
  font-size: var(--label-size);
  line-height: 1.4;
  color: #334155;
  -webkit-box-orient: vertical;
  -webkit-line-clamp: 3;
  line-clamp: 3;
}
@media (prefers-reduced-motion: reduce) {
  .campus-actor :deep(.agent-badge) { animation: none !important; }
}
</style>
