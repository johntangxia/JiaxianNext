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
    spotlight?: boolean;
    follow?: boolean;
    paused?: boolean;
    animate?: boolean;
  }>(),
  { theme: 'day', spotlight: true, follow: false, paused: false, animate: true },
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
const ambientCanvas = ref<HTMLCanvasElement>();
const spotlightCanvas = ref<HTMLCanvasElement>();
const tracesCanvas = ref<HTMLCanvasElement>();
const hoveredId = ref<AgentId | null>(null);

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

function focusAgent(id: AgentId) {
  const pos = positions[id] ?? { x: PLAZA.x, y: PLAZA.y };
  camera.manual = true;
  centerOn([pos.x, pos.y], Math.max(camera.zoom, 1.7));
}

defineExpose({ zoomBy, resetView, focusBuilding, focusAgent });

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

/** 绘制单节练秋湖 2.5D 写实鲜红有轨电车（4 节编组，大幅减少黑色，鲜红车体占绝对视觉主导） */
function drawTramCar(
  ctx: CanvasRenderingContext2D,
  x: number,
  y: number,
  angle: number,
  isDusk: boolean,
  highlight: boolean,
  role: 'head' | 'mid1' | 'mid2' | 'tail',
) {
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(angle);

  const w = 23.5;
  const h = 11.4;
  const hw = w / 2;
  const hh = h / 2;

  // 1. 轻盈贴轨接地柔影（极淡阴影，完全不发黑）
  ctx.save();
  ctx.fillStyle = isDusk ? 'rgba(15, 23, 42, 0.32)' : 'rgba(15, 23, 42, 0.16)';
  ctx.shadowColor = 'rgba(15, 23, 42, 0.14)';
  ctx.shadowBlur = 3;
  ctx.beginPath();
  ctx.roundRect(-hw + 0.8, -hh + 2.4, w, h, 3.5);
  ctx.fill();
  ctx.restore();

  // 2. 车厢间鲜红/银白细窄铰接件（零黑色）
  if (role !== 'tail') {
    ctx.fillStyle = '#dc2626';
    ctx.fillRect(-hw - 3.0, -hh + 2.2, 3.6, h - 4.4);
    ctx.fillStyle = '#f8fafc';
    ctx.fillRect(-hw - 1.8, -hh + 2.6, 1.0, h - 5.2);
  }

  // 3. 高饱和明艳华为鲜红车身（全红主色调，顶部明红高光 + 底部正红收边）
  const bodyGrad = ctx.createLinearGradient(0, -hh, 0, hh);
  bodyGrad.addColorStop(0, highlight ? '#ff4752' : '#ff333e');
  bodyGrad.addColorStop(0.38, '#f50014');
  bodyGrad.addColorStop(0.84, '#e00012');
  bodyGrad.addColorStop(1, '#c20010');
  ctx.fillStyle = bodyGrad;
  const radii: [number, number, number, number] =
    role === 'head' ? [2, 6.2, 6.2, 2] : role === 'tail' ? [6.2, 2, 2, 6.2] : [1.8, 1.8, 1.8, 1.8];
  ctx.beginPath();
  ctx.roundRect(-hw, -hh, w, h, radii);
  ctx.fill();

  // 极细正红轮廓压边
  ctx.strokeStyle = 'rgba(185, 28, 28, 0.45)';
  ctx.lineWidth = 0.6;
  ctx.stroke();

  // 4. 通透银白全景玻璃窗带（彻底告别黑色，白天银白清亮、黄昏暖黄灯光）
  const winX = role === 'tail' ? -hw + 3.4 : -hw + 1.4;
  const winW = role === 'head' || role === 'tail' ? w - 4.8 : w - 2.8;
  ctx.fillStyle = isDusk ? 'rgba(254, 240, 138, 0.92)' : 'rgba(240, 249, 255, 0.92)';
  ctx.beginPath();
  ctx.roundRect(winX, -hh + 4.8, winW, 3.0, 1.1);
  ctx.fill();

  // 车窗细窗柱分隔（淡红细分隔，保留现代有轨电车窗格感）
  ctx.fillStyle = 'rgba(220, 38, 38, 0.68)';
  for (let sx = winX + 4.8; sx < winX + winW - 2.2; sx += 5.2) {
    ctx.fillRect(sx, -hh + 4.8, 0.9, 3.0);
  }

  // 5. 鲜红车顶高光脊 + 极细珍珠银饰条（保持整车通透鲜红）
  ctx.fillStyle = 'rgba(255, 214, 216, 0.68)';
  ctx.fillRect(-hw + 2.4, -hh + 1.2, w - 4.8, 1.2);
  if (role === 'mid1' || role === 'mid2') {
    ctx.fillStyle = 'rgba(248, 250, 252, 0.86)';
    ctx.beginPath();
    ctx.roundRect(-4.8, -hh + 1.6, 9.6, 1.7, 0.85);
    ctx.fill();
  }

  // 6. 车头清亮银白前挡风玻璃 + 双 LED 车灯；车尾亮红尾灯
  if (role === 'head') {
    ctx.fillStyle = isDusk ? 'rgba(254, 249, 195, 0.88)' : 'rgba(224, 242, 254, 0.92)';
    ctx.beginPath();
    ctx.roundRect(hw - 3.8, -hh + 2.0, 2.5, h - 4.2, [1, 3, 3, 1]);
    ctx.fill();
    // 车头双白 LED 灯珠
    ctx.fillStyle = '#ffffff';
    ctx.fillRect(hw - 1.2, -hh + 2.2, 1.2, 1.7);
    ctx.fillRect(hw - 1.2, hh - 4.0, 1.2, 1.7);
    if (isDusk || highlight) {
      const beam = ctx.createLinearGradient(hw, 0, hw + 28, 0);
      beam.addColorStop(0, 'rgba(254, 249, 195, 0.62)');
      beam.addColorStop(1, 'rgba(254, 249, 195, 0)');
      ctx.fillStyle = beam;
      ctx.beginPath();
      ctx.moveTo(hw, -3.2);
      ctx.lineTo(hw + 28, -11);
      ctx.lineTo(hw + 28, 11);
      ctx.lineTo(hw, 3.2);
      ctx.closePath();
      ctx.fill();
    }
  } else if (role === 'tail') {
    ctx.fillStyle = 'rgba(224, 242, 254, 0.82)';
    ctx.beginPath();
    ctx.roundRect(-hw + 1.2, -hh + 2.2, 2.0, h - 4.4, [2.6, 1, 1, 2.6]);
    ctx.fill();
    ctx.fillStyle = '#ff8080';
    ctx.fillRect(-hw + 0.1, -hh + 2.4, 1.1, 1.6);
    ctx.fillRect(-hw + 0.1, hh - 4.2, 1.1, 1.6);
  }

  ctx.restore();
}

/** 绘制 4 节编组鲜红写实长小火车（直线专列模式，总长约 98px） */
function drawTramCoach(ctx: CanvasRenderingContext2D, x: number, y: number, angle: number, isDusk: boolean, highlight: boolean) {
  const spacing = 25;
  const cos = Math.cos(angle);
  const sin = Math.sin(angle);
  const offsets: Array<{ mul: number; role: 'tail' | 'mid2' | 'mid1' | 'head' }> = [
    { mul: -1.5, role: 'tail' },
    { mul: -0.5, role: 'mid2' },
    { mul: 0.5, role: 'mid1' },
    { mul: 1.5, role: 'head' },
  ];
  for (const item of offsets) {
    drawTramCar(ctx, x + cos * spacing * item.mul, y + sin * spacing * item.mul, angle, isDusk, highlight, item.role);
  }
}

/** 沿练秋湖环线轨道绘制 4 节自然过弯的鲜红写实巡航电车 */
function drawLoopTram(ctx: CanvasRenderingContext2D, headDist: number, isDusk: boolean, highlight: boolean) {
  const spacing = 25;
  const roles: Array<{ offset: number; role: 'tail' | 'mid2' | 'mid1' | 'head' }> = [
    { offset: spacing * 3, role: 'tail' },
    { offset: spacing * 2, role: 'mid2' },
    { offset: spacing, role: 'mid1' },
    { offset: 0, role: 'head' },
  ];
  for (const car of roles) {
    const d = ((headDist - car.offset) % TRAM_LOOP_LENGTH + TRAM_LOOP_LENGTH) % TRAM_LOOP_LENGTH;
    const [cx, cy] = pointAlong(SMOOTH_TRAM_LOOP, d);
    const ca = angleAlong(SMOOTH_TRAM_LOOP, d);
    drawTramCar(ctx, cx, cy, ca, isDusk, highlight, car.role);
  }
}

/** 湖面波光坐标池（主湖、北湖、VIP 岛水道、B 区水镇运河） */
const WATER_GLINTS: ReadonlyArray<{ x: number; y: number; len: number; phase: number; speed: number }> = [
  // 中央练秋湖
  { x: 430, y: 475, len: 22, phase: 0.2, speed: 0.9 },
  { x: 495, y: 525, len: 26, phase: 1.4, speed: 1.1 },
  { x: 560, y: 465, len: 24, phase: 2.3, speed: 0.85 },
  { x: 615, y: 540, len: 28, phase: 0.8, speed: 1.0 },
  { x: 690, y: 495, len: 24, phase: 3.1, speed: 0.95 },
  { x: 750, y: 440, len: 26, phase: 4.0, speed: 1.05 },
  { x: 810, y: 515, len: 22, phase: 1.9, speed: 0.88 },
  { x: 855, y: 420, len: 24, phase: 5.1, speed: 1.12 },
  { x: 720, y: 565, len: 20, phase: 2.7, speed: 0.92 },
  // 拱桥北湖
  { x: 935, y: 235, len: 20, phase: 0.5, speed: 0.9 },
  { x: 1005, y: 268, len: 24, phase: 2.1, speed: 1.05 },
  { x: 1055, y: 215, len: 18, phase: 3.8, speed: 0.95 },
  { x: 960, y: 295, len: 20, phase: 4.6, speed: 0.86 },
  // VIP 岛南侧水道
  { x: 945, y: 635, len: 18, phase: 1.2, speed: 1.0 },
  { x: 1020, y: 668, len: 20, phase: 3.4, speed: 0.92 },
  // B 区水镇运河
  { x: 1255, y: 740, len: 20, phase: 0.9, speed: 1.1 },
  { x: 1345, y: 785, len: 22, phase: 2.6, speed: 0.95 },
  { x: 1430, y: 825, len: 20, phase: 4.3, speed: 1.02 },
  { x: 1505, y: 858, len: 18, phase: 5.4, speed: 0.88 },
];

/** 绘制 2.5D 湖面波光、轻舟帆船与 E 区森林瀑布流动水雾 */
function drawAmbientWater(now: number) {
  const canvas = ambientCanvas.value;
  const ctx = canvas?.getContext('2d');
  if (!canvas || !ctx) return;
  const ratio = canvas.width / WORLD.width;
  ctx.setTransform(ratio, 0, 0, ratio, 0, 0);
  ctx.clearRect(0, 0, WORLD.width, WORLD.height);

  const isDusk = props.theme === 'dusk';
  const t = reducedMotion ? 0 : now * 0.001;

  // 1. 湖水微澜与日光/晚霞波光粼粼
  ctx.save();
  ctx.lineCap = 'round';
  for (const g of WATER_GLINTS) {
    const wave = Math.sin(t * g.speed + g.phase);
    const alpha = isDusk ? 0.28 + 0.42 * (0.5 + 0.5 * wave) : 0.14 + 0.22 * (0.5 + 0.5 * wave);
    const dx = Math.cos(t * 0.45 + g.phase) * 7;
    const dy = Math.sin(t * 0.35 + g.phase) * 1.6;
    ctx.strokeStyle = isDusk
      ? `rgba(254, 243, 199, ${alpha.toFixed(3)})`
      : `rgba(255, 255, 255, ${alpha.toFixed(3)})`;
    ctx.lineWidth = isDusk ? 2.1 : 1.6;
    ctx.beginPath();
    ctx.moveTo(g.x + dx - g.len / 2, g.y + dy);
    ctx.quadraticCurveTo(g.x + dx, g.y + dy - 1.6, g.x + dx + g.len / 2, g.y + dy);
    ctx.stroke();

    // 黄昏/夜景模式：叠加细碎暖金与星光水花闪烁，营造「波光粼粼」效果
    if (isDusk) {
      const sparkle = Math.pow(0.5 + 0.5 * Math.sin(t * (2.2 + g.speed) + g.phase * 2.3), 3);
      if (sparkle > 0.22) {
        const sx = g.x + dx * 0.6 + Math.sin(g.phase * 5) * 16;
        const sy = g.y + dy + Math.cos(g.phase * 4) * 10;
        const r = 1.4 + sparkle * 2.4;
        ctx.fillStyle = `rgba(255, 251, 235, ${(sparkle * 0.92).toFixed(3)})`;
        ctx.beginPath();
        ctx.ellipse(sx, sy, r * 2.2, r * 0.65, 0, 0, Math.PI * 2);
        ctx.fill();
      }
    }
  }
  // 夜景湖面柔和晚霞/月色水光漫反射（提亮湖面，确保晚上绝不发暗）
  if (isDusk) {
    const lakeSheen = ctx.createRadialGradient(670, 485, 30, 670, 485, 290);
    lakeSheen.addColorStop(0, 'rgba(253, 224, 71, 0.16)');
    lakeSheen.addColorStop(0.55, 'rgba(125, 211, 252, 0.12)');
    lakeSheen.addColorStop(1, 'rgba(56, 189, 248, 0)');
    ctx.fillStyle = lakeSheen;
    ctx.beginPath();
    ctx.ellipse(670, 485, 295, 130, -0.06, 0, Math.PI * 2);
    ctx.fill();
  }
  ctx.restore();

  // 2. 湖中轻舟帆船（3 艘湖面帆船 + 1 艘 B 区水镇乌篷游船）
  const drawSailboat = (cx: number, cy: number, rx: number, ry: number, omega: number, phase: number, scale: number) => {
    const theta = t * omega + phase;
    const x = cx + Math.cos(theta) * rx;
    const y = cy + Math.sin(theta) * ry;
    const vx = -Math.sin(theta) * rx * omega;
    const vy = Math.cos(theta) * ry * omega;
    const heading = Math.atan2(vy, vx);
    const dir = vx >= 0 ? 1 : -1;
    const bob = Math.sin(t * 2.4 + phase) * 1.1;

    ctx.save();
    // 尾迹 V 形水波
    ctx.save();
    ctx.translate(x, y + 3 * scale);
    ctx.rotate(heading);
    for (let i = 1; i <= 3; i++) {
      const dist = i * 8.5 * scale;
      const spread = (3.5 + i * 3.2) * scale;
      ctx.strokeStyle = isDusk
        ? `rgba(254, 240, 138, ${(0.28 - i * 0.07).toFixed(3)})`
        : `rgba(255, 255, 255, ${(0.42 - i * 0.1).toFixed(3)})`;
      ctx.lineWidth = 1.15;
      ctx.beginPath();
      ctx.moveTo(-dist, -spread);
      ctx.quadraticCurveTo(-dist + 3, 0, -dist, spread);
      ctx.stroke();
    }
    ctx.restore();

    // 船体与水中倒影
    ctx.translate(x, y + bob);
    ctx.scale(dir * scale, scale);

    // 水面倒影
    ctx.fillStyle = isDusk ? 'rgba(15, 23, 42, 0.28)' : 'rgba(14, 116, 144, 0.22)';
    ctx.beginPath();
    ctx.ellipse(0, 4.5, 11, 2.8, 0, 0, Math.PI * 2);
    ctx.fill();

    // 木质流线船身
    ctx.fillStyle = '#92400e';
    ctx.beginPath();
    ctx.moveTo(-10, 1);
    ctx.quadraticCurveTo(0, 5.5, 11, 0.5);
    ctx.lineTo(8, -1.5);
    ctx.lineTo(-8, -1.5);
    ctx.closePath();
    ctx.fill();
    ctx.fillStyle = '#fef3c7';
    ctx.fillRect(-7.5, -1.2, 15, 1.2);

    // 桅杆与双白帆
    ctx.strokeStyle = '#78350f';
    ctx.lineWidth = 1.2;
    ctx.beginPath();
    ctx.moveTo(0, -1.5);
    ctx.lineTo(0, -17);
    ctx.stroke();

    // 主帆
    ctx.fillStyle = isDusk ? '#fef3c7' : '#ffffff';
    ctx.beginPath();
    ctx.moveTo(0.8, -16);
    ctx.quadraticCurveTo(9, -9, 8.5, -2.5);
    ctx.lineTo(0.8, -2.5);
    ctx.closePath();
    ctx.fill();
    // 副帆
    ctx.fillStyle = isDusk ? '#fed7aa' : '#e0f2fe';
    ctx.beginPath();
    ctx.moveTo(-0.8, -13.5);
    ctx.quadraticCurveTo(-6.5, -8, -6.2, -2.5);
    ctx.lineTo(-0.8, -2.5);
    ctx.closePath();
    ctx.fill();
    ctx.restore();
  };

  // 主湖双帆船 + 北湖帆船
  drawSailboat(675, 488, 128, 44, 0.11, 0.3, 1.0);
  drawSailboat(488, 502, 68, 28, -0.09, 2.2, 0.85);
  drawSailboat(1002, 248, 52, 22, 0.13, 4.1, 0.78);

  // B 区水镇河道乌篷游船（往返悠游）
  {
    const u = 0.5 + 0.5 * Math.sin(t * 0.14 + 0.6);
    const bx = 1265 + u * 235;
    const by = 735 + u * 118;
    const dir = Math.cos(t * 0.14 + 0.6) >= 0 ? 1 : -1;
    ctx.save();
    ctx.translate(bx, by + Math.sin(t * 2.2) * 0.8);
    ctx.rotate(Math.atan2(118, 235));
    // 水波涟漪
    ctx.strokeStyle = isDusk ? 'rgba(254, 240, 138, 0.34)' : 'rgba(255, 255, 255, 0.45)';
    ctx.lineWidth = 1.1;
    ctx.beginPath();
    ctx.ellipse(-dir * 8, 2, 10, 3.2, 0, 0, Math.PI * 2);
    ctx.stroke();
    // 船身与乌篷顶
    ctx.fillStyle = '#78350f';
    ctx.beginPath();
    ctx.roundRect(-11, -3, 22, 6, 3);
    ctx.fill();
    ctx.fillStyle = isDusk ? '#fbbf24' : '#334155';
    ctx.beginPath();
    ctx.roundRect(-5, -4, 10, 5.5, 2.5);
    ctx.fill();
    ctx.restore();
  }

  // 3. E 区森林小镇瀑布流动水帘与潭底水雾涟漪（位置 x: 1356..1404, y: 166..228）
  ctx.save();
  const streams = [
    { x: 1363, w: 3.2, speed: 44, phase: 0.0 },
    { x: 1370, w: 4.0, speed: 52, phase: 0.35 },
    { x: 1378, w: 4.4, speed: 48, phase: 0.7 },
    { x: 1386, w: 3.8, speed: 56, phase: 0.18 },
    { x: 1394, w: 3.0, speed: 46, phase: 0.52 },
  ];
  // 瀑布竖向流动白练
  for (const s of streams) {
    const topY = 166;
    const botY = 224;
    const span = botY - topY;
    for (let k = 0; k < 3; k++) {
      const p = ((t * (s.speed / span) + s.phase + k / 3) % 1);
      const y1 = topY + p * span;
      const segLen = 14 + p * 8;
      const y2 = Math.min(botY, y1 + segLen);
      const alpha = (1 - Math.abs(p - 0.5) * 1.4) * (isDusk ? 0.58 : 0.78);
      ctx.strokeStyle = isDusk
        ? `rgba(224, 242, 254, ${Math.max(0.15, alpha).toFixed(3)})`
        : `rgba(255, 255, 255, ${Math.max(0.2, alpha).toFixed(3)})`;
      ctx.lineWidth = s.w;
      ctx.lineCap = 'round';
      ctx.beginPath();
      ctx.moveTo(s.x, y1);
      ctx.lineTo(s.x - 1.5 * p, y2);
      ctx.stroke();
    }
  }
  // 潭底飞溅水雾（呼吸膨胀的白色泡沫云）
  for (let m = 0; m < 4; m++) {
    const mp = (t * 0.85 + m * 0.25) % 1;
    const mx = 1366 + m * 10 + Math.sin(t * 2 + m) * 2.5;
    const my = 224 - mp * 7;
    const mr = 5 + mp * 11;
    const ma = (1 - mp) * (isDusk ? 0.34 : 0.52);
    const grad = ctx.createRadialGradient(mx, my, 1, mx, my, mr);
    grad.addColorStop(0, `rgba(255, 255, 255, ${ma.toFixed(3)})`);
    grad.addColorStop(1, 'rgba(255, 255, 255, 0)');
    ctx.fillStyle = grad;
    ctx.beginPath();
    ctx.arc(mx, my, mr, 0, Math.PI * 2);
    ctx.fill();
  }
  // 潭面扩散涟漪圈
  for (let r = 0; r < 2; r++) {
    const rp = (t * 0.55 + r * 0.5) % 1;
    ctx.strokeStyle = `rgba(255, 255, 255, ${((1 - rp) * 0.45).toFixed(3)})`;
    ctx.lineWidth = 1.2;
    ctx.beginPath();
    ctx.ellipse(1376, 228, 12 + rp * 26, 4 + rp * 8, 0, 0, Math.PI * 2);
    ctx.stroke();
  }
  // 北侧广场圆形喷泉微光水花（cx: 1078, cy: 124）
  const fp = (t * 1.4) % 1;
  ctx.strokeStyle = `rgba(255, 255, 255, ${((1 - fp) * 0.65).toFixed(3)})`;
  ctx.lineWidth = 1.2;
  ctx.beginPath();
  ctx.arc(1078, 124, 3 + fp * 9, 0, Math.PI * 2);
  ctx.stroke();
  ctx.restore();
}

function drawSpotlight(now: number) {
  const canvas = spotlightCanvas.value;
  const ctx = canvas?.getContext('2d');
  if (!canvas || !ctx) return;
  const ratio = canvas.width / WORLD.width;
  ctx.setTransform(ratio, 0, 0, ratio, 0, 0);
  ctx.clearRect(0, 0, WORLD.width, WORLD.height);

  if (!spotlightVisible.value) return;

  const isDusk = props.theme === 'dusk';
  // 1. 全图柔雾蒙层：压暗并柔化非活跃建筑，保留练秋湖整体轮廓感
  ctx.save();
  ctx.fillStyle = isDusk ? 'rgba(8, 13, 28, 0.58)' : 'rgba(15, 23, 42, 0.44)';
  ctx.fillRect(0, 0, WORLD.width, WORLD.height);

  // 2. 径向柔边聚光灯挖空（destination-out）：无硬框，边缘自然羽化过渡
  ctx.globalCompositeOperation = 'destination-out';
  const punchLight = (cx: number, cy: number, innerR: number, outerR: number, strength = 1) => {
    const grad = ctx.createRadialGradient(cx, cy, innerR, cx, cy, outerR);
    grad.addColorStop(0, `rgba(0, 0, 0, ${strength})`);
    grad.addColorStop(0.58, `rgba(0, 0, 0, ${(strength * 0.82).toFixed(3)})`);
    grad.addColorStop(1, 'rgba(0, 0, 0, 0)');
    ctx.fillStyle = grad;
    ctx.beginPath();
    ctx.arc(cx, cy, outerR, 0, Math.PI * 2);
    ctx.fill();
  };

  // 小稼蛋形穹顶中枢：常驻清晰聚光灯
  const domePulse = props.paused ? 0 : Math.sin(now / 700) * 6;
  punchLight(PLAZA.x, PLAZA.y - 6, 48, 152 + domePulse, 1);

  // 所有已参与或被选中的频道楼宇 + 当前移动位置
  for (const actor of actors.value) {
    if (actor.id === XIAOJIA_ID) continue;
    const isFocused = actor.engaged || actor.acting || props.selected === actor.id;
    if (!isFocused) continue;
    const b = buildingOf(actor.id);
    if (b) {
      const bx = b.x + b.width / 2;
      const by = b.y + b.height / 2;
      const baseR = Math.max(b.width, b.height) * 0.72;
      punchLight(bx, by, baseR * 0.45, baseR + (actor.acting ? 68 : 48), actor.acting ? 1 : 0.92);
    }
    // 跟随动物当前位置打一束移动追光（乘小火车或走动时保持高亮清晰）
    punchLight(actor.pos.x, actor.pos.y - 18, 28, actor.acting ? 102 : 76, actor.acting ? 1 : 0.9);
  }

  // 业务地标按需照亮：告警水镇 / VIP 审批岛
  if (hasSystemEvent.value) {
    punchLight(ALERT_CENTER[0], ALERT_CENTER[1], 36, 118, 0.96);
  }
  if (hasHumanEvent.value) {
    punchLight(VIP_ISLAND[0], VIP_ISLAND[1], 42, 128, 0.98);
  }

  // 黄昏/夜间模式：湖面不压暗，保持通透与波光粼粼的视觉呼吸感
  if (isDusk) {
    const punchLake = (cx: number, cy: number, rx: number, ry: number, strength = 0.88) => {
      ctx.save();
      ctx.translate(cx, cy);
      ctx.scale(1, ry / rx);
      const grad = ctx.createRadialGradient(0, 0, rx * 0.28, 0, 0, rx);
      grad.addColorStop(0, `rgba(0, 0, 0, ${strength})`);
      grad.addColorStop(0.7, `rgba(0, 0, 0, ${(strength * 0.65).toFixed(3)})`);
      grad.addColorStop(1, 'rgba(0, 0, 0, 0)');
      ctx.fillStyle = grad;
      ctx.beginPath();
      ctx.arc(0, 0, rx, 0, Math.PI * 2);
      ctx.fill();
      ctx.restore();
    };
    punchLake(655, 488, 285, 135, 0.9);
    punchLake(995, 248, 125, 78, 0.84);
    punchLake(1380, 795, 185, 88, 0.8);
  }

  // 3. 在小稼穹顶外缘叠一层极柔和的暖金环境晕光，强化总控中枢视觉重心
  ctx.globalCompositeOperation = 'source-over';
  const warmHalo = ctx.createRadialGradient(PLAZA.x, PLAZA.y - 4, 24, PLAZA.x, PLAZA.y - 4, 132);
  warmHalo.addColorStop(0, isDusk ? 'rgba(251, 146, 60, 0.22)' : 'rgba(251, 146, 60, 0.14)');
  warmHalo.addColorStop(0.6, 'rgba(251, 146, 60, 0.04)');
  warmHalo.addColorStop(1, 'rgba(251, 146, 60, 0)');
  ctx.fillStyle = warmHalo;
  ctx.beginPath();
  ctx.arc(PLAZA.x, PLAZA.y - 4, 132, 0, Math.PI * 2);
  ctx.fill();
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

  // 1. 练秋湖有轨电车环线高亮提示（有乘车时点亮红色铁轨光带）
  let anyTramRider = false;
  for (const motion of motions.values()) {
    if (motion.plan?.usesTram) anyTramRider = true;
  }
  ctx.save();
  ctx.beginPath();
  SMOOTH_TRAM_LOOP.forEach(([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)));
  ctx.strokeStyle = anyTramRider ? 'rgba(220, 38, 38, 0.62)' : isDusk ? 'rgba(248, 113, 113, 0.28)' : 'rgba(220, 38, 38, 0.20)';
  ctx.lineWidth = anyTramRider ? 4.5 : 2.5;
  ctx.setLineDash([8, 6]);
  ctx.lineDashOffset = props.paused ? 0 : -(now / 36);
  ctx.stroke();
  ctx.restore();

  // 2. 常驻巡航红色三节编组长小火车（顺时针环湖弯曲过弯行驶）
  if (!reducedMotion) {
    const cruiseDist = ((now * 0.048) % TRAM_LOOP_LENGTH);
    drawLoopTram(ctx, cruiseDist, isDusk, false);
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
      ctx.strokeStyle = seg.mode === 'tram' ? '#dc2626' : color;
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
  drawAmbientWater(now);
  drawSpotlight(now);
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
  (snapshot, previous) => {
    const sameScenario = !previous || snapshot.scenarioId === previous.scenarioId;
    applySnapshot(snapshot, props.animate && sameScenario);
  },
);

watch(
  () => [props.follow, props.selected] as const,
  () => {
    if (props.follow) camera.manual = false;
  },
);

let resizeObserver: ResizeObserver | null = null;

onMounted(() => {
  if (ambientCanvas.value) {
    ambientCanvas.value.width = WORLD.width;
    ambientCanvas.value.height = WORLD.height;
  }
  if (spotlightCanvas.value) {
    spotlightCanvas.value.width = WORLD.width;
    spotlightCanvas.value.height = WORLD.height;
  }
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
  '--label-size': `${clamp(11.5 / (view.scale || 1), 10, 14)}px`,
}));

const isZoomedIn = computed(() => camera.zoom >= 1.45);

const hasEngaged = computed(() =>
  Object.values(props.snapshot.agents).some(state => state.engaged && state.id !== XIAOJIA_ID),
);

const hasSelectedChannel = computed(() => Boolean(props.selected && props.selected !== XIAOJIA_ID));

const hasSystemEvent = computed(() => beatEvents.value.some(e => e.from === 'system' || e.to.includes('system')));
const hasHumanEvent = computed(() => beatEvents.value.some(e => e.from === 'human' || e.to.includes('human')) || !!props.snapshot.pending);

/** 第 0 拍无参与者且未选中频道时全景 100% 清晰；演练启动或选中某频道后平滑拉起聚光灯蒙层 */
const hasActiveFocus = computed(() => hasEngaged.value || hasSelectedChannel.value || hasSystemEvent.value || hasHumanEvent.value);
const spotlightVisible = computed(() => props.spotlight && hasActiveFocus.value);

/** 本拍正在发消息或收消息的 Agent ID 集合（严格控制仅在交互瞬间播放 4 姿势动作） */
const beatParticipantIds = computed(() => {
  const ids = new Set<string>();
  for (const event of beatEvents.value) {
    ids.add(String(event.from));
    for (const to of event.to) ids.add(String(to));
  }
  return ids;
});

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
    const engaged = agent.id === XIAOJIA_ID ? hasActiveFocus.value : Boolean(state?.engaged);
    const isSelected = props.selected === agent.id;
    const isHovered = hoveredId.value === agent.id;
    const isMoving = mode !== 'idle';
    const inBeat = beatParticipantIds.value.has(agent.id);
    // 严格交互动作纪律：仅当本拍发/收消息、在途移动、被悬停或被选中时才播放动作姿势
    const acting = inBeat || isMoving || isHovered || (isSelected && agent.id !== XIAOJIA_ID);
    return {
      id: agent.id,
      name: agent.name,
      color: agent.color,
      status,
      engaged,
      acting,
      ridingTram: mode === 'tram',
      label: `${agent.name} · ${mode === 'tram' ? '乘小火车中' : AGENT_STATUS_LABELS[status]}`,
      dormant: hasActiveFocus.value && !engaged && !isSelected && agent.id !== XIAOJIA_ID,
      away: isMoving || state?.location.kind !== 'home',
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

const SHORT_ZONE_LABELS: Record<string, string> = {
  ict: 'G区 · ICT',
  'device-auto': 'F区 · 终端汽车',
  media: 'H区 · 演播广场',
  'energy-mfg': 'E区 · 能源制造',
  research: 'A区 · 战略研究',
  service: 'C区 · 服务交付',
  'cloud-ai': 'D区 · 云与AI',
};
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
    <div class="campus-world" :class="{ 'is-zoomed': isZoomedIn }" :style="worldStyle">
      <img src="/agent-sandbox/maps/lianqiu_day.webp" alt="练秋湖白天 2.5D 底图" class="campus-bg" draggable="false" />
      <img
        src="/agent-sandbox/maps/lianqiu_dusk.webp"
        alt="练秋湖黄昏 2.5D 底图"
        class="campus-bg campus-bg-dusk"
        :class="{ active: theme === 'dusk' }"
        draggable="false"
      />
      <canvas ref="ambientCanvas" class="campus-ambient" data-testid="campus-ambient" />
      <canvas
        ref="spotlightCanvas"
        class="campus-spotlight"
        :class="{ active: spotlightVisible }"
        data-testid="campus-spotlight"
      />
      <canvas ref="tracesCanvas" class="campus-layer" />

      <div class="campus-labels" :class="{ 'is-dimmed': spotlightVisible }">
        <span
          v-for="zone in ZONES"
          :key="zone.id"
          class="zone-pill"
          :style="{ left: `${zone.x + 8}px`, top: `${zone.y - 4}px` }"
        >{{ SHORT_ZONE_LABELS[zone.id] ?? zone.lianqiuZone }}</span>

        <span
          v-for="station in STATIONS"
          :key="station.id"
          class="station-dot"
          :style="{ left: `${station.point[0]}px`, top: `${station.point[1]}px` }"
          :title="station.label"
        />

        <span
          class="anchor-chip alert"
          :class="{ active: hasSystemEvent }"
          :style="{ left: `${ALERT_CENTER[0]}px`, top: `${ALERT_CENTER[1]}px` }"
        >B区水镇 · 告警</span>
        <span
          class="anchor-chip human"
          :class="{ active: hasHumanEvent }"
          :style="{ left: `${VIP_ISLAND[0]}px`, top: `${VIP_ISLAND[1]}px` }"
        >VIP岛 · 审批席</span>
      </div>

      <button
        v-for="building in BUILDINGS"
        :key="building.id"
        type="button"
        class="campus-building"
        :class="{ 'is-dormant': hasActiveFocus && !snapshot.agents[building.id]?.engaged && selected !== building.id }"
        :style="{ left: `${building.x}px`, top: `${building.y}px`, width: `${building.width}px`, height: `${building.height}px` }"
        :aria-label="`${agentName(building.id)} 频道楼`"
        :title="`${agentName(building.id)} 频道楼`"
        :aria-pressed="selected === building.id"
        @click="focusBuilding(building.id)"
      />

      <button
        v-for="actor in actors"
        :key="actor.id"
        type="button"
        class="campus-actor"
        :class="{
          'is-xiaojia': actor.id === XIAOJIA_ID,
          'is-engaged': actor.engaged,
          'is-acting': actor.acting,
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
        @mouseenter="hoveredId = actor.id"
        @mouseleave="hoveredId = hoveredId === actor.id ? null : hoveredId"
        @click="emit('select', actor.id)"
      >
        <span v-if="actor.acting && actor.id !== XIAOJIA_ID" class="engaged-aura" aria-hidden="true" />
        <template v-if="actor.id === XIAOJIA_ID">
          <span v-if="actor.acting" class="xiaojia-sonar" aria-hidden="true" />
          <span class="xiaojia-command-ring" aria-hidden="true" />
          <span class="xiaojia-pin">
            <XiaoJiaAvatar :size="62" :animated="actor.acting && !paused" />
          </span>
          <span class="xiaojia-hub-badge">★ 小稼 · 总控中枢</span>
        </template>
        <AgentBadge
          v-else
          :agent-id="actor.id"
          :size="36"
          pin
          :theme="theme"
          :animated="actor.acting && !paused"
        />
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
.campus-ambient {
  position: absolute;
  inset: 0;
  z-index: 1;
  width: 100%;
  height: 100%;
  pointer-events: none;
}
.campus-spotlight {
  position: absolute;
  inset: 0;
  z-index: 3;
  width: 100%;
  height: 100%;
  pointer-events: none;
  opacity: 0;
  transition: opacity 0.42s ease;
}
.campus-spotlight.active {
  opacity: 1;
}
.campus-layer {
  position: absolute;
  inset: 0;
  z-index: 4;
  width: 100%;
  height: 100%;
  pointer-events: none;
}
.campus-labels { position: absolute; inset: 0; z-index: 5; pointer-events: none; }
.campus-labels.is-dimmed .zone-pill,
.campus-labels.is-dimmed .station-dot {
  opacity: 0.46;
  transition: opacity 0.4s ease;
}
.campus-labels.is-dimmed .anchor-chip:not(.active) {
  opacity: 0.42;
}
.zone-pill {
  position: absolute;
  padding: 2px 7px;
  border-radius: 6px;
  font-size: 12px;
  font-weight: 700;
  letter-spacing: 0.02em;
  color: rgba(15, 23, 42, 0.78);
  background: rgba(255, 255, 255, 0.72);
  backdrop-filter: blur(4px);
  border: 1px solid rgba(15, 23, 42, 0.08);
  white-space: nowrap;
}
.campus.is-dusk .zone-pill {
  color: rgba(248, 250, 252, 0.88);
  background: rgba(15, 23, 42, 0.62);
  border-color: rgba(255, 255, 255, 0.16);
}
.station-dot {
  position: absolute;
  width: 8px;
  height: 8px;
  border-radius: 50%;
  background: #ea580c;
  border: 1.5px solid #fff;
  box-shadow: 0 0 0 2px rgba(234, 88, 12, 0.3);
  transform: translate(-50%, -50%);
}
.plaza-pill {
  position: absolute;
  transform: translateX(-50%);
  padding: 2px 8px;
  border-radius: 999px;
  font-size: 12px;
  font-weight: 750;
  color: #fff;
  background: linear-gradient(135deg, #f97316, #ea580c);
  box-shadow: 0 2px 8px rgba(234, 88, 12, 0.36);
  white-space: nowrap;
}
.anchor-chip {
  position: absolute;
  transform: translate(-50%, -50%);
  padding: 2px 8px;
  border-radius: 999px;
  font-size: 12px;
  font-weight: 700;
  white-space: nowrap;
  background: rgba(255, 255, 255, 0.84);
  backdrop-filter: blur(4px);
  border: 1px solid rgba(15, 23, 42, 0.14);
  color: #334155;
  box-shadow: 0 2px 8px rgba(15, 23, 42, 0.14);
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
  z-index: 2;
  padding: 0;
  border: 0;
  background: transparent;
  cursor: pointer;
  border-radius: 10px;
  transition: opacity 0.35s ease;
}
.campus-building.is-dormant { opacity: 0.45; }
.campus-building:hover,
.campus-building[aria-pressed='true'] {
  z-index: 5;
  opacity: 1;
  background: rgba(255, 255, 255, 0.14);
  box-shadow: 0 0 0 2px rgba(255, 255, 255, 0.85), 0 0 14px rgba(37, 99, 235, 0.45);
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
  transform: translate(-50%, -94%);
  transition: opacity 0.35s ease, transform 0.32s cubic-bezier(0.22, 1, 0.36, 1), filter 0.35s ease;
}

/* 三态纪律 · 态 3（休眠）：沉于聚光灯蒙层之下，半透明微缩且完全静止 */
.campus-actor.is-dormant {
  z-index: 2;
  opacity: 0.44;
  filter: saturate(0.35);
  transform: translate(-50%, -94%) scale(0.84);
}

/* 三态纪律 · 态 2（已入场静候）：浮于蒙层之上、清晰放大，但本拍不发言时定格静止 */
.campus-actor.is-engaged:not(.is-xiaojia) {
  z-index: 6;
  opacity: 1;
  filter: none;
  transform: translate(-50%, -96%) scale(1.42);
}

/* 三态纪律 · 态 1（正在交互）：放大弹出至约 57px（严格低于小稼 74px），播放专属 4 姿势动画 */
.campus-actor.is-acting:not(.is-xiaojia) {
  z-index: 7;
  opacity: 1;
  filter: none;
  transform: translate(-50%, -98%) scale(1.58);
}

.campus-actor.is-selected:not(.is-xiaojia),
.campus-actor:hover:not(.is-xiaojia) {
  z-index: 9;
  opacity: 1;
  filter: none;
  transform: translate(-50%, -98%) scale(1.62);
}
.campus-actor.is-tram {
  z-index: 8;
  transform: translate(-50%, -120%) scale(1.52);
}

/* 小稼总控中枢：全图最大体量（74px+）、双环鎏金指挥底座、常驻视觉第一锚点 */
.campus-actor.is-xiaojia {
  z-index: 8;
  opacity: 1;
  filter: none;
  transform: translate(-50%, -86%);
}
.campus-actor.is-xiaojia.is-acting {
  transform: translate(-50%, -90%) scale(1.06);
}
.campus-actor.is-xiaojia:hover,
.campus-actor.is-xiaojia.is-selected {
  z-index: 9;
  transform: translate(-50%, -90%) scale(1.08);
}

.xiaojia-pin {
  position: relative;
  z-index: 2;
  display: inline-grid;
  place-items: center;
  width: 74px;
  height: 74px;
  border-radius: 999px;
  background: radial-gradient(circle at 38% 28%, #fffdf8 42%, #ffedd5 82%, #fed7aa 100%);
  border: 3px solid #f59e0b;
  box-shadow:
    0 0 0 3px rgba(255, 255, 255, 0.96),
    0 0 0 6px rgba(249, 115, 22, 0.34),
    0 12px 26px rgba(234, 88, 12, 0.42);
}

.xiaojia-command-ring {
  position: absolute;
  z-index: 1;
  top: 50%;
  left: 50%;
  width: 96px;
  height: 96px;
  border-radius: 999px;
  border: 2px dashed rgba(251, 191, 36, 0.9);
  box-shadow: 0 0 18px rgba(249, 115, 22, 0.35);
  pointer-events: none;
  transform: translate(-50%, -50%);
  animation: hub-spin 18s linear infinite;
}
.campus-actor.is-paused .xiaojia-command-ring {
  animation-play-state: paused;
}

.xiaojia-sonar {
  position: absolute;
  z-index: 0;
  top: 50%;
  left: 50%;
  width: 82px;
  height: 82px;
  border-radius: 999px;
  border: 2.5px solid rgba(251, 146, 60, 0.92);
  background: radial-gradient(circle, rgba(251, 146, 60, 0.24) 0%, rgba(251, 146, 60, 0) 70%);
  pointer-events: none;
  transform: translate(-50%, -50%);
  animation: hub-sonar 1.85s ease-out infinite;
}
.campus-actor.is-paused .xiaojia-sonar {
  animation: none;
}

.xiaojia-hub-badge {
  position: absolute;
  top: calc(100% + 10px);
  left: 50%;
  z-index: 3;
  transform: translateX(-50%);
  padding: 2.5px 10px;
  border-radius: 999px;
  font-size: 11px;
  line-height: 1.35;
  font-weight: 800;
  letter-spacing: 0.03em;
  color: #fef3c7;
  background: linear-gradient(135deg, #1e293b 0%, #0f172a 100%);
  border: 1.5px solid #f59e0b;
  box-shadow:
    0 0 0 1.5px rgba(255, 255, 255, 0.78),
    0 4px 12px rgba(15, 23, 42, 0.42);
  white-space: nowrap;
}

@keyframes hub-spin {
  from { transform: translate(-50%, -50%) rotate(0deg); }
  to { transform: translate(-50%, -50%) rotate(360deg); }
}

@keyframes hub-sonar {
  0% { transform: translate(-50%, -50%) scale(0.95); opacity: 0.92; }
  100% { transform: translate(-50%, -50%) scale(1.95); opacity: 0; }
}

.engaged-aura {
  position: absolute;
  inset: -6px;
  border-radius: 999px;
  border: 2px solid var(--actor-color);
  opacity: 0.65;
  pointer-events: none;
  animation: aura-ring 1.7s ease-out infinite;
}
.campus-actor.is-paused .engaged-aura { animation: none; }

.actor-label {
  position: absolute;
  top: calc(100% + 4px);
  left: 50%;
  transform: translateX(-50%);
  visibility: hidden;
  padding: 1px 6px;
  border-radius: 5px;
  font-size: 9.5px;
  line-height: 1.3;
  font-weight: 700;
  color: #fff;
  background: color-mix(in srgb, var(--actor-color) 90%, #0f172a);
  border: 1px solid rgba(255, 255, 255, 0.85);
  box-shadow: 0 2px 5px rgba(15, 23, 42, 0.28);
  white-space: nowrap;
}
.campus-world.is-zoomed .actor-label,
.campus-actor.is-away .actor-label,
.campus-actor.is-engaged .actor-label,
.campus-actor.is-selected .actor-label,
.campus-actor:hover .actor-label,
.campus-actor:focus-visible .actor-label { visibility: visible; }

@keyframes aura-ring {
  0% { transform: scale(0.95); opacity: 0.7; }
  100% { transform: scale(1.36); opacity: 0; }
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
