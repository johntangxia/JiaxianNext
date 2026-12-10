<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, reactive, ref, watch } from 'vue';
import {
  ALERT_CENTER,
  BUILDINGS,
  PLAZA,
  SMOOTH_TRAM_LOOP,
  STATIONS,
  TRAM_LOOP_LENGTH,
  VIP_ISLAND,
  WORLD,
  ZONES,
  angleAlong,
  approachPosition,
  buildTransitPlan,
  buildingOf,
  clamp,
  homePosition,
  plazaSlot,
  pointAlong,
  type Point,
  type TransitPlan,
} from '../../agents/campusLayout';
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
    theme?: 'day' | 'dusk';
    follow?: boolean;
    paused?: boolean;
    animate?: boolean;
  }>(),
  { theme: 'day', follow: false, paused: false, animate: true },
);

const emit = defineEmits<{
  (e: 'select', id: AgentId): void;
  (e: 'open-event', eventId: string): void;
}>();

const LINK_COLORS: Record<LinkStyle, string> = {
  dispatch: '#2563eb',
  consult: '#9333ea',
  handoff: '#ea580c',
  approval: '#d97706',
  report: '#16a34a',
};

const viewport = ref<HTMLDivElement>();
const tracesCanvas = ref<HTMLCanvasElement>();

const camera = reactive({ zoom: 1, cx: WORLD.width / 2, cy: WORLD.height / 2, manual: false });
const view = reactive({ width: 0, height: 0, fit: 1, scale: 1, x: 0, y: 0 });

interface Motion {
  target: Point;
  plan: TransitPlan | null;
  start: number;
  duration: number;
  pausedAt: number | null;
  mode: 'idle' | 'walk' | 'tram';
  angle: number;
}

const positions = reactive<Record<string, { x: number; y: number }>>(
  Object.fromEntries(ALL_AGENTS.map(agent => {
    const [x, y] = homePosition(agent.id);
    return [agent.id, { x, y }];
  })),
);
const movingMode = reactive<Record<string, 'idle' | 'walk' | 'tram'>>({});
const motions = new Map<string, Motion>();
const reducedMotion = typeof window !== 'undefined' && window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;

function locationPoint(id: AgentId, location: AgentLocation): Point {
  if (location.kind === 'plaza') return plazaSlot(location.index, location.count);
  if (location.kind === 'near') return approachPosition(location.target, location.index, location.count);
  return homePosition(id);
}

function startMotion(id: AgentId, target: Point, now: number, animate: boolean) {
  const current: Point = [positions[id]!.x, positions[id]!.y];
  const plan = buildTransitPlan(current, target);
  if (!animate || plan.totalLength < 10) {
    positions[id] = { x: target[0], y: target[1] };
    motions.set(id, { target, plan: null, start: now, duration: 0, pausedAt: null, mode: 'idle', angle: 0 });
    movingMode[id] = 'idle';
    return;
  }
  const duration = plan.usesTram
    ? clamp(plan.totalLength * 1.45, 1100, 2200)
    : clamp(plan.totalLength * 2.4, 520, 1400);
  motions.set(id, {
    target,
    plan,
    start: now,
    duration,
    pausedAt: props.paused ? now : null,
    mode: plan.segments[0]?.mode ?? 'walk',
    angle: 0,
  });
  movingMode[id] = plan.segments[0]?.mode ?? 'walk';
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
    if (!motion.plan || motion.pausedAt !== null) continue;
    const progress = (now - motion.start) / motion.duration;
    if (progress >= 1) {
      positions[id] = { x: motion.target[0], y: motion.target[1] };
      motion.plan = null;
      motion.mode = 'idle';
      movingMode[id] = 'idle';
      continue;
    }
    const eased = progress < 0.5 ? 2 * progress * progress : 1 - Math.pow(-2 * progress + 2, 2) / 2;
    let remaining = eased * motion.plan.totalLength;
    for (const seg of motion.plan.segments) {
      if (remaining <= seg.length || seg === motion.plan.segments[motion.plan.segments.length - 1]) {
        const [x, y] = pointAlong(seg.points, remaining);
        positions[id] = { x, y };
        motion.mode = seg.mode;
        motion.angle = angleAlong(seg.points, remaining);
        movingMode[id] = seg.mode;
        break;
      }
      remaining -= seg.length;
    }
  }
}

/* ---------------- 相机 ---------------- */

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
  camera.zoom = clamp(camera.zoom * 1.22 ** delta, 1, 3.8);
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
  centerOn([building.x + building.width / 2, building.y + building.height / 2], 1.85);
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
    ArrowLeft: () => panBy(50, 0),
    ArrowRight: () => panBy(-50, 0),
    ArrowUp: () => panBy(0, 50),
    ArrowDown: () => panBy(0, -50),
  };
  const action = actions[event.key];
  if (!action) return;
  event.preventDefault();
  action();
}

/* ---------------- 橙红色小火车 & 动态轨道绘制 ---------------- */

const beatEvents = computed<AgentEvent[]>(() => {
  const ids = new Set(props.snapshot.beatEventIds);
  return props.snapshot.timeline.filter(event => ids.has(event.id));
});

function anchorOf(id: string): Point {
  if (id === 'system') return ALERT_CENTER;
  if (id === 'human') return VIP_ISLAND;
  const pos = positions[id];
  return pos ? [pos.x, pos.y - 18] : [PLAZA.x, PLAZA.y];
}

function drawTramCoach(ctx: CanvasRenderingContext2D, x: number, y: number, angle: number, isDusk: boolean, highlight: boolean) {
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(angle);
  // 投影
  ctx.fillStyle = 'rgba(15, 23, 42, 0.36)';
  ctx.beginPath();
  ctx.roundRect(-24, -6, 48, 16, 5);
  ctx.fill();
  // 两节铰接橙红车身（还原练秋湖有轨电车）
  const cars = [-22, 2];
  for (const cx of cars) {
    ctx.fillStyle = highlight ? '#ff5722' : '#ea580c';
    ctx.strokeStyle = '#ffffff';
    ctx.lineWidth = 1.2;
    ctx.beginPath();
    ctx.roundRect(cx, -8, 21, 14, 3.5);
    ctx.fill();
    ctx.stroke();
    // 灰车顶
    ctx.fillStyle = '#cbd5e1';
    ctx.fillRect(cx + 2, -6.5, 17, 4.5);
    // 车窗（黄昏暖光）
    ctx.fillStyle = isDusk ? '#fde68a' : '#e0f2fe';
    ctx.fillRect(cx + 3, -1, 6, 4.5);
    ctx.fillRect(cx + 11.5, -1, 6, 4.5);
  }
  // 车头大灯
  if (isDusk || highlight) {
    ctx.fillStyle = 'rgba(254, 240, 138, 0.48)';
    ctx.beginPath();
    ctx.moveTo(23, -3);
    ctx.lineTo(44, -12);
    ctx.lineTo(44, 8);
    ctx.lineTo(23, 2);
    ctx.closePath();
    ctx.fill();
  }
  ctx.restore();
}

function drawTraces(now: number) {
  const canvas = tracesCanvas.value;
  const ctx = canvas?.getContext('2d');
  if (!canvas || !ctx) return;
  const ratio = canvas.width / WORLD.width;
  ctx.setTransform(ratio, 0, 0, ratio, 0, 0);
  ctx.clearRect(0, 0, WORLD.width, WORLD.height);

  const isDusk = props.theme === 'dusk';

  // 1. 练秋湖有轨电车环线高亮提示（有乘车时点亮橙红铁轨光带）
  let anyTramRider = false;
  for (const motion of motions.values()) {
    if (motion.plan?.usesTram) anyTramRider = true;
  }
  ctx.save();
  ctx.beginPath();
  SMOOTH_TRAM_LOOP.forEach(([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)));
  ctx.strokeStyle = anyTramRider ? 'rgba(234, 88, 12, 0.55)' : isDusk ? 'rgba(251, 146, 60, 0.25)' : 'rgba(234, 88, 12, 0.16)';
  ctx.lineWidth = anyTramRider ? 4.5 : 2.5;
  ctx.setLineDash([8, 6]);
  ctx.lineDashOffset = props.paused ? 0 : -(now / 36);
  ctx.stroke();
  ctx.restore();

  // 2. 常驻巡航橙红色小火车（顺时针环湖慢速行驶）
  if (!reducedMotion) {
    const cruiseDist = ((now * 0.048) % TRAM_LOOP_LENGTH);
    const [tx, ty] = pointAlong(SMOOTH_TRAM_LOOP, cruiseDist);
    const ta = angleAlong(SMOOTH_TRAM_LOOP, cruiseDist);
    drawTramCoach(ctx, tx, ty, ta, isDusk, false);
  }

  // 3. 参与者楼宇高亮脉冲光圈
  const engaged = Object.values(props.snapshot.agents).filter(state => state.engaged && state.id !== XIAOJIA_ID);
  for (const state of engaged) {
    const building = buildingOf(state.id);
    if (!building) continue;
    const color = agentProfile(state.id)?.color ?? '#2563eb';
    ctx.save();
    ctx.strokeStyle = color;
    ctx.globalAlpha = 0.65 + 0.28 * Math.sin(now / 380);
    ctx.lineWidth = 3;
    ctx.shadowColor = color;
    ctx.shadowBlur = 16;
    ctx.beginPath();
    ctx.roundRect(building.x - 4, building.y - 4, building.width + 8, building.height + 8, 12);
    ctx.stroke();
    ctx.restore();
  }

  // 4. 在途行程轨迹 + 专列小火车
  for (const [id, motion] of motions) {
    if (!motion.plan) continue;
    const color = agentProfile(id)?.color ?? '#ea580c';
    for (const seg of motion.plan.segments) {
      ctx.save();
      ctx.strokeStyle = seg.mode === 'tram' ? '#ea580c' : color;
      ctx.globalAlpha = seg.mode === 'tram' ? 0.85 : 0.72;
      ctx.lineWidth = seg.mode === 'tram' ? 4 : 2.5;
      ctx.setLineDash(seg.mode === 'tram' ? [10, 5] : [4, 5]);
      ctx.beginPath();
      seg.points.forEach(([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)));
      ctx.stroke();
      ctx.restore();
    }
    if (motion.mode === 'tram') {
      const pos = positions[id]!;
      drawTramCoach(ctx, pos.x, pos.y + 4, motion.angle, isDusk, true);
    }
  }

  // 5. 本拍消息连线
  const phase = props.paused ? 0 : now / 26;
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
      if (length < 16) continue;
      const bend = Math.min(82, length * 0.16);
      const cx = (from[0] + end[0]) / 2 - (dy / length) * bend;
      const cy = (from[1] + end[1]) / 2 + (dx / length) * bend;
      ctx.save();
      ctx.lineCap = 'round';
      ctx.strokeStyle = '#ffffff';
      ctx.globalAlpha = isDusk ? 0.22 : 0.55;
      ctx.lineWidth = event.to.length > 6 ? 3 : 5;
      ctx.beginPath();
      ctx.moveTo(from[0], from[1]);
      ctx.quadraticCurveTo(cx, cy, end[0], end[1]);
      ctx.stroke();

      ctx.strokeStyle = color;
      ctx.globalAlpha = 0.92;
      ctx.lineWidth = event.to.length > 6 ? 1.8 : 2.8;
      ctx.setLineDash(style === 'consult' ? [7, 7] : [9, 12]);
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
      ctx.lineTo(end[0] - 10 * Math.cos(angle - 0.4), end[1] - 10 * Math.sin(angle - 0.4));
      ctx.lineTo(end[0] - 10 * Math.cos(angle + 0.4), end[1] - 10 * Math.sin(angle + 0.4));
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
    centerOn([pos.x, pos.y], 1.65);
  }
  drawTraces(now);
}

watch(
  () => props.paused,
  paused => {
    const now = performance.now();
    for (const motion of motions.values()) {
      if (!motion.plan) continue;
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
  if (tracesCanvas.value) {
    tracesCanvas.value.width = WORLD.width * 1.5;
    tracesCanvas.value.height = WORLD.height * 1.5;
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
  '--label-size': `${Math.max(11, 13 / (view.scale || 1))}px`,
}));

const hasEngaged = computed(() => Object.values(props.snapshot.agents).some(state => state.engaged));

function displayStatus(id: AgentId): AgentStatus {
  const mode = movingMode[id];
  if (mode === 'walk' || mode === 'tram') return 'walking';
  return props.snapshot.agents[id]?.status ?? 'idle';
}

const actors = computed(() =>
  ALL_AGENTS.map(agent => {
    const state = props.snapshot.agents[agent.id];
    const mode = movingMode[agent.id] ?? 'idle';
    const status = displayStatus(agent.id);
    const engaged = agent.id === XIAOJIA_ID ? hasEngaged.value : Boolean(state?.engaged);
    return {
      id: agent.id,
      name: agent.name,
      color: agent.color,
      status,
      engaged,
      ridingTram: mode === 'tram',
      label: `${agent.name} · ${mode === 'tram' ? '乘小火车中' : AGENT_STATUS_LABELS[status]}`,
      dormant: hasEngaged.value && !engaged,
      away: mode !== 'idle' || state?.location.kind !== 'home',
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
      left: clamp(x, 175, WORLD.width - 175),
      top: Math.max(78, y - 34),
      color: event.from === 'system' ? '#dc2626' : event.from === 'human' ? '#d97706' : agentProfile(String(event.from))?.color ?? '#334155',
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
    :class="`is-${theme}`"
    tabindex="0"
    role="region"
    aria-label="华为练秋湖 2.5D 多智能体协同沙盘：方向键平移，加减键缩放，Home 回到全景；按住 Ctrl 或 ⌘ 滚动缩放"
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
      <img src="/agent-sandbox/maps/lianqiu_day.webp" alt="练秋湖白天 2.5D 底图" class="campus-bg" draggable="false" />
      <img
        src="/agent-sandbox/maps/lianqiu_dusk.webp"
        alt="练秋湖黄昏 2.5D 底图"
        class="campus-bg campus-bg-dusk"
        :class="{ active: theme === 'dusk' }"
        draggable="false"
      />
      <canvas ref="tracesCanvas" class="campus-layer" />

      <div class="campus-labels">
        <span
          v-for="zone in ZONES"
          :key="zone.id"
          class="zone-pill"
          :style="{ left: `${zone.x + 8}px`, top: `${zone.y - 4}px` }"
        >{{ zone.lianqiuZone }} · {{ zone.label }}</span>

        <span
          v-for="station in STATIONS"
          :key="station.id"
          class="station-dot"
          :style="{ left: `${station.point[0]}px`, top: `${station.point[1]}px` }"
          :title="station.label"
        />

        <span class="plaza-pill" :style="{ left: `${PLAZA.x}px`, top: `${PLAZA.y + 46}px` }">小稼中枢 · 蛋形穹顶</span>
        <span
          class="anchor-chip alert"
          :class="{ active: hasSystemEvent }"
          :style="{ left: `${ALERT_CENTER[0]}px`, top: `${ALERT_CENTER[1]}px` }"
        >B 区水镇 · 运营告警</span>
        <span
          class="anchor-chip human"
          :class="{ active: hasHumanEvent }"
          :style="{ left: `${VIP_ISLAND[0]}px`, top: `${VIP_ISLAND[1]}px` }"
        >VIP 岛 · 运营负责人（你）</span>
      </div>

      <button
        v-for="building in BUILDINGS"
        :key="building.id"
        type="button"
        class="campus-building"
        :class="{ 'is-dormant': hasEngaged && !snapshot.agents[building.id]?.engaged }"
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
        :class="{
          'is-xiaojia': actor.id === XIAOJIA_ID,
          'is-engaged': actor.engaged,
          'is-dormant': actor.dormant,
          'is-selected': selected === actor.id,
          'is-away': actor.away,
          'is-tram': actor.ridingTram,
          'is-paused': paused,
        }"
        :data-status="actor.status"
        :data-actor="actor.id"
        :style="{ left: `${actor.pos.x}px`, top: `${actor.pos.y}px`, '--actor-color': actor.color }"
        :aria-label="actor.label"
        :title="actor.label"
        :aria-pressed="selected === actor.id"
        @click="emit('select', actor.id)"
      >
        <span v-if="actor.engaged && actor.id !== XIAOJIA_ID" class="engaged-aura" aria-hidden="true" />
        <span v-if="actor.id === XIAOJIA_ID" class="xiaojia-pin">
          <XiaoJiaAvatar :size="62" :animated="actor.engaged && !paused" />
        </span>
        <AgentBadge v-else :agent-id="actor.id" :size="54" pin :theme="theme" />
        <span v-if="actor.id !== XIAOJIA_ID" class="actor-label">
          <template v-if="actor.ridingTram">🚃 </template>{{ actor.name }}
        </span>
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
  background: #c8def0;
  cursor: grab;
  touch-action: pan-y;
  user-select: none;
  outline: none;
  transition: background 0.6s ease;
}
.campus.is-dusk { background: #1e2942; }
.campus:focus-visible { box-shadow: inset 0 0 0 2px rgba(37, 99, 235, 0.55); }
.campus:active { cursor: grabbing; }
.campus-world {
  position: absolute;
  top: 0;
  left: 0;
  width: 1600px;
  height: 900px;
  transform-origin: top left;
}
.campus-bg {
  position: absolute;
  inset: 0;
  width: 1600px;
  height: 900px;
  object-fit: cover;
  pointer-events: none;
  display: block;
}
.campus-bg-dusk {
  opacity: 0;
  transition: opacity 0.65s ease;
}
.campus-bg-dusk.active { opacity: 1; }
.campus-layer {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  pointer-events: none;
}
.campus-labels { position: absolute; inset: 0; pointer-events: none; }
.zone-pill {
  position: absolute;
  padding: 2px 9px;
  border-radius: 999px;
  font-size: calc(var(--label-size) * 0.92);
  font-weight: 750;
  color: #1e293b;
  background: rgba(255, 255, 255, 0.86);
  border: 1px solid rgba(15, 23, 42, 0.14);
  box-shadow: 0 2px 6px rgba(15, 23, 42, 0.14);
  white-space: nowrap;
}
.campus.is-dusk .zone-pill {
  color: #f8fafc;
  background: rgba(15, 23, 42, 0.78);
  border-color: rgba(255, 255, 255, 0.22);
}
.station-dot {
  position: absolute;
  width: 10px;
  height: 10px;
  border-radius: 50%;
  background: #ea580c;
  border: 2px solid #fff;
  box-shadow: 0 0 0 2px rgba(234, 88, 12, 0.35);
  transform: translate(-50%, -50%);
}
.plaza-pill {
  position: absolute;
  transform: translateX(-50%);
  padding: 3px 10px;
  border-radius: 999px;
  font-size: calc(var(--label-size) * 0.96);
  font-weight: 800;
  color: #fff;
  background: linear-gradient(135deg, #f97316, #ea580c);
  box-shadow: 0 3px 10px rgba(234, 88, 12, 0.42);
  white-space: nowrap;
}
.anchor-chip {
  position: absolute;
  transform: translate(-50%, -50%);
  padding: 3px 10px;
  border-radius: 999px;
  font-size: calc(var(--label-size) * 0.94);
  font-weight: 750;
  white-space: nowrap;
  background: rgba(255, 255, 255, 0.92);
  border: 1.5px solid rgba(15, 23, 42, 0.16);
  color: #334155;
  box-shadow: 0 3px 10px rgba(15, 23, 42, 0.18);
  transition: transform 0.2s, box-shadow 0.2s;
}
.anchor-chip.alert.active {
  color: #fff;
  background: #dc2626;
  border-color: #fecaca;
  box-shadow: 0 0 0 6px rgba(220, 38, 38, 0.28);
}
.anchor-chip.human.active {
  color: #fff;
  background: #d97706;
  border-color: #fef08a;
  box-shadow: 0 0 0 6px rgba(217, 119, 6, 0.28);
}

.campus button { font: inherit; }
.campus-building {
  position: absolute;
  padding: 0;
  border: 0;
  background: transparent;
  cursor: pointer;
  border-radius: 10px;
  transition: opacity 0.35s ease;
}
.campus-building.is-dormant { opacity: 0.55; }
.campus-building:hover,
.campus-building[aria-pressed='true'] {
  opacity: 1;
  background: rgba(255, 255, 255, 0.16);
  box-shadow: 0 0 0 2.5px rgba(255, 255, 255, 0.85), 0 0 14px rgba(37, 99, 235, 0.45);
}
.building-sign {
  position: absolute;
  left: 50%;
  top: -10px;
  transform: translateX(-50%);
  padding: 1px 7px;
  border-radius: 6px;
  font-size: calc(var(--label-size) * 0.9);
  line-height: 1.35;
  font-weight: 750;
  color: #fff;
  background: var(--sign-color, #334155);
  border: 1px solid rgba(255, 255, 255, 0.78);
  box-shadow: 0 2px 6px rgba(15, 23, 42, 0.28);
  white-space: nowrap;
}

.campus-actor {
  position: absolute;
  z-index: 3;
  display: grid;
  justify-items: center;
  padding: 0;
  border: 0;
  background: transparent;
  cursor: pointer;
  transform: translate(-50%, -94%);
  transition: opacity 0.35s ease, transform 0.32s cubic-bezier(0.22, 1, 0.36, 1), filter 0.35s ease;
}

/* 方案 3（LOD）：未参与演练的频道棋子缩小淡出且保持完全静止 */
.campus-actor.is-dormant {
  opacity: 0.44;
  filter: saturate(0.45);
  transform: translate(-50%, -94%) scale(0.68);
  z-index: 2;
}
.campus-actor.is-dormant :deep(.agent-mascot-img) {
  animation: none !important;
}

/* 方案 3（LOD）：参与当前演练的频道棋子放大弹出并动起来 */
.campus-actor.is-engaged:not(.is-xiaojia) {
  z-index: 6;
  opacity: 1;
  transform: translate(-50%, -96%) scale(1.28);
}
.campus-actor.is-selected,
.campus-actor:hover {
  z-index: 9;
  opacity: 1;
  filter: none;
  transform: translate(-50%, -98%) scale(1.34);
}
.campus-actor.is-tram {
  z-index: 8;
  transform: translate(-50%, -118%) scale(1.22);
}
.campus-actor.is-xiaojia {
  z-index: 5;
  transform: translate(-50%, -88%);
}
.campus-actor.is-xiaojia.is-engaged {
  transform: translate(-50%, -92%) scale(1.12);
}

.xiaojia-pin {
  display: inline-grid;
  place-items: center;
  width: 68px;
  height: 68px;
  border-radius: 999px;
  background: radial-gradient(circle at 38% 30%, #fffaf2 45%, #ffedd5 100%);
  border: 3px solid #f97316;
  box-shadow:
    0 0 0 2.5px rgba(255, 255, 255, 0.94),
    0 8px 18px rgba(234, 88, 12, 0.42);
}

.engaged-aura {
  position: absolute;
  inset: -7px;
  border-radius: 999px;
  border: 2.5px solid var(--actor-color);
  opacity: 0.7;
  pointer-events: none;
  animation: aura-ring 1.6s ease-out infinite;
}
.campus-actor.is-paused .engaged-aura { animation: none; }

/* 仅参与演练的萌宠动起来；未参与的一律静止 */
.campus-actor.is-engaged:not(.is-paused) :deep(.agent-mascot-img) {
  animation: engaged-groove 1.45s ease-in-out infinite;
}
.campus-actor.is-engaged:not(.is-paused)[data-status='talking'] :deep(.agent-mascot-img) {
  animation: talk-bounce 0.85s ease-in-out infinite;
}
.campus-actor.is-engaged:not(.is-paused)[data-status='walking']:not(.is-tram) :deep(.agent-mascot-img) {
  animation: walk-waddle 0.36s ease-in-out infinite alternate;
}
.campus-actor.is-engaged:not(.is-paused).is-tram :deep(.agent-mascot-img) {
  animation: tram-sway 0.7s ease-in-out infinite alternate;
}

.actor-label {
  position: absolute;
  top: calc(100% + 5px);
  left: 50%;
  transform: translateX(-50%);
  visibility: hidden;
  padding: 1px 7px;
  border-radius: 6px;
  font-size: calc(var(--label-size) * 0.88);
  line-height: 1.35;
  font-weight: 750;
  color: #fff;
  background: color-mix(in srgb, var(--actor-color) 90%, #0f172a);
  border: 1.5px solid rgba(255, 255, 255, 0.82);
  box-shadow: 0 2px 6px rgba(15, 23, 42, 0.3);
  white-space: nowrap;
}
.campus-actor.is-away .actor-label,
.campus-actor.is-engaged .actor-label,
.campus-actor.is-selected .actor-label,
.campus-actor:hover .actor-label,
.campus-actor:focus-visible .actor-label { visibility: visible; }

@keyframes aura-ring {
  0% { transform: scale(0.95); opacity: 0.75; }
  100% { transform: scale(1.38); opacity: 0; }
}
@keyframes engaged-groove {
  0%, 100% { transform: translateY(-10%) rotate(0deg) scale(1); }
  25% { transform: translateY(-14%) rotate(-3.5deg) scale(1.03); }
  75% { transform: translateY(-14%) rotate(3.5deg) scale(1.03); }
}
@keyframes talk-bounce {
  0%, 100% { transform: translateY(-10%) scale(1); }
  50% { transform: translateY(-20%) scale(1.09); }
}
@keyframes walk-waddle {
  from { transform: translateY(-8%) rotate(-6deg); }
  to { transform: translateY(-16%) rotate(6deg); }
}
@keyframes tram-sway {
  from { transform: translateY(-10%) rotate(-3deg); }
  to { transform: translateY(-13%) rotate(3deg); }
}

.campus-bubble {
  position: absolute;
  z-index: 8;
  display: grid;
  gap: 3px;
  width: max-content;
  max-width: 310px;
  padding: 8px 11px 9px;
  border: 1.5px solid color-mix(in srgb, var(--bubble-color) 50%, #fff);
  border-left: 4px solid var(--bubble-color);
  border-radius: 12px;
  background: rgba(255, 255, 255, 0.96);
  box-shadow: 0 8px 24px rgba(15, 23, 42, 0.24);
  text-align: left;
  cursor: pointer;
  transform: translate(-50%, -100%);
}
.campus-bubble:hover { box-shadow: 0 10px 28px rgba(15, 23, 42, 0.34); }
.bubble-heading {
  font-size: calc(var(--label-size) * 0.95);
  font-weight: 800;
  color: var(--bubble-color);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}
.bubble-copy {
  display: -webkit-box;
  overflow: hidden;
  font-size: calc(var(--label-size) * 0.92);
  line-height: 1.45;
  color: #1e293b;
  -webkit-box-orient: vertical;
  -webkit-line-clamp: 3;
  line-clamp: 3;
}
@media (prefers-reduced-motion: reduce) {
  .campus-actor :deep(.agent-mascot-img) { animation: none !important; }
}
</style>
