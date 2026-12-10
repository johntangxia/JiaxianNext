/**
 * 华为练秋湖 2.5D 园区沙盘布局、26 栋频道建筑坐标与橙红色环形小火车调度。
 * 坐标严格对齐 1600×900 的 lianqiu_day.webp / lianqiu_dusk.webp 底图。
 */
import { CHANNEL_AGENTS, DISTRICTS, XIAOJIA_ID, type AgentId, type DistrictId } from './roster';

export type Point = readonly [number, number];

export const WORLD = { width: 1600, height: 900 } as const;

/** 练秋湖畔蛋形穹顶（小稼中枢） */
export const PLAZA = { x: 610, y: 360, radius: 66 } as const;

/** B 区江南水镇（运营告警中心） */
export const ALERT_CENTER: Point = [1175, 795];

/** 湖中 VIP 岛（运营负责人审批席） */
export const VIP_ISLAND: Point = [1005, 540];

export interface StationLayout {
  id: string;
  label: string;
  point: Point;
  /** 在 TRAM_LOOP 上的顶点索引 */
  loopIndex: number;
}

/** 顺时针闭合的练秋湖草坪有轨电车环线（与底图轨道像素对齐） */
export const TRAM_LOOP: readonly Point[] = [
  [125, 488], // 0: 西弯道
  [148, 434], // 1
  [215, 392], // 2: G 区城市街区站
  [310, 340], // 3
  [432, 272], // 4: H 区中枢站（图上实绘车站）
  [540, 218], // 5
  [685, 168], // 6
  [845, 130], // 7
  [1048, 122], // 8: F 区广场小镇站
  [1148, 168], // 9
  [1218, 240], // 10: E 区森林小镇站
  [1342, 304], // 11
  [1448, 376], // 12
  [1482, 435], // 13: A 区山顶聚落站
  [1455, 485], // 14
  [1345, 545], // 15: C 区经典轴线站
  [1235, 610], // 16
  [1145, 665], // 17: B 区水镇站（图上实绘跨水高架站）
  [1025, 745], // 18
  [890, 814], // 19
  [705, 828], // 20: D 区大学院落站
  [525, 765], // 21
  [345, 650], // 22
  [192, 562], // 23
];

export const STATIONS: readonly StationLayout[] = [
  { id: 'station-g', label: 'G 区 · 城市街区站', point: TRAM_LOOP[2]!, loopIndex: 2 },
  { id: 'station-h', label: 'H 区 · 中枢站', point: TRAM_LOOP[4]!, loopIndex: 4 },
  { id: 'station-f', label: 'F 区 · 广场小镇站', point: TRAM_LOOP[8]!, loopIndex: 8 },
  { id: 'station-e', label: 'E 区 · 森林小镇站', point: TRAM_LOOP[10]!, loopIndex: 10 },
  { id: 'station-a', label: 'A 区 · 山顶聚落站', point: TRAM_LOOP[13]!, loopIndex: 13 },
  { id: 'station-c', label: 'C 区 · 经典轴线站', point: TRAM_LOOP[15]!, loopIndex: 15 },
  { id: 'station-b', label: 'B 区 · 水镇站', point: TRAM_LOOP[17]!, loopIndex: 17 },
  { id: 'station-d', label: 'D 区 · 大学院落站', point: TRAM_LOOP[20]!, loopIndex: 20 },
];

const stationById = new Map(STATIONS.map(s => [s.id, s]));

export interface ZoneLayout {
  id: DistrictId;
  label: string;
  lianqiuZone: string;
  tint: string;
  x: number;
  y: number;
  width: number;
  height: number;
  side: 'left' | 'right';
}

export const ZONES: readonly ZoneLayout[] = [
  { id: 'ict', label: 'ICT 基础设施', lianqiuZone: 'G 区城市街区', tint: '#e6f0ff', x: 46, y: 24, width: 560, height: 280, side: 'left' },
  { id: 'device-auto', label: '终端与汽车', lianqiuZone: 'F 区广场小镇', tint: '#e5f7f4', x: 985, y: 120, width: 360, height: 110, side: 'right' },
  { id: 'media', label: '内容传播中心', lianqiuZone: 'H 区演播广场', tint: '#ffeaf3', x: 608, y: 92, width: 310, height: 205, side: 'left' },
  { id: 'energy-mfg', label: '能源与制造', lianqiuZone: 'E 区森林小镇', tint: '#fff3e2', x: 1212, y: 74, width: 360, height: 320, side: 'right' },
  { id: 'research', label: '战略与研究', lianqiuZone: 'A 区山顶聚落', tint: '#fbeaf1', x: 1030, y: 344, width: 330, height: 245, side: 'right' },
  { id: 'service', label: '服务与交付', lianqiuZone: 'C 区城市经典轴线', tint: '#e9f6e6', x: 1320, y: 760, width: 205, height: 120, side: 'right' },
  { id: 'cloud-ai', label: '云与 AI', lianqiuZone: 'D 区城市大学院落', tint: '#efe9ff', x: 268, y: 586, width: 570, height: 230, side: 'left' },
];

export interface BuildingLayout {
  id: string;
  district: DistrictId;
  x: number;
  y: number;
  width: number;
  height: number;
  /** 频道吉祥物在岗站位 */
  home: Point;
  /** 最近的道路/门口点 */
  doorstep: Point;
  streetY: number;
}

const BUILDING_COORDS: Record<string, { x: number; y: number; w?: number; h?: number }> = {
  // G 区城市街区 · ICT 基础设施 (7)
  compute: { x: 82, y: 146, w: 96, h: 64 },
  storage: { x: 170, y: 72, w: 86, h: 58 },
  datacom: { x: 288, y: 56, w: 92, h: 58 },
  optical: { x: 495, y: 40, w: 108, h: 66 },
  wireless: { x: 172, y: 218, w: 96, h: 62 },
  'core-net': { x: 292, y: 130, w: 90, h: 58 },
  adn: { x: 410, y: 162, w: 98, h: 60 },
  // F 区广场小镇 · 终端与汽车 (3)
  terminal: { x: 916, y: 24, w: 100, h: 60 },
  automotive: { x: 1060, y: 36, w: 100, h: 58 },
  semiconductor: { x: 1170, y: 18, w: 92, h: 56 },
  // H 区演播广场 · 内容传播中心 (3)
  trending: { x: 816, y: 116, w: 102, h: 58 },
  videos: { x: 632, y: 156, w: 92, h: 66 },
  live: { x: 742, y: 230, w: 92, h: 62 },
  // E 区森林小镇 · 能源与制造 (4)
  energy: { x: 1222, y: 154, w: 88, h: 56 },
  manufacturing: { x: 1435, y: 74, w: 94, h: 60 },
  'supply-chain': { x: 1425, y: 245, w: 92, h: 58 },
  quality: { x: 1495, y: 315, w: 84, h: 56 },
  // A 区山顶聚落 · 战略与研究 (4)
  strategy: { x: 1118, y: 266, w: 92, h: 58 },
  ip: { x: 1222, y: 316, w: 88, h: 58 },
  'lab-2012': { x: 1296, y: 386, w: 84, h: 62 },
  overseas: { x: 1085, y: 408, w: 102, h: 62 },
  // C 区城市经典轴线 · 服务与交付 (2)
  'service-software': { x: 1472, y: 530, w: 96, h: 60 },
  delivery: { x: 1396, y: 650, w: 98, h: 60 },
  // D 区城市大学院落 · 云与 AI (3)
  cloud: { x: 525, y: 642, w: 112, h: 68 },
  'ai-rd': { x: 288, y: 632, w: 96, h: 68 },
  'ai-learning': { x: 710, y: 615, w: 94, h: 64 },
};

export const BUILDINGS: readonly BuildingLayout[] = CHANNEL_AGENTS.map(agent => {
  const c = BUILDING_COORDS[agent.id] ?? { x: 500, y: 500, w: 88, h: 58 };
  const width = c.w ?? 88;
  const height = c.h ?? 58;
  const cx = c.x + width / 2;
  const homeY = c.y + height + 6;
  return {
    id: agent.id,
    district: agent.district,
    x: c.x,
    y: c.y,
    width,
    height,
    home: [cx, homeY] as Point,
    doorstep: [cx, homeY + 8] as Point,
    streetY: homeY + 8,
  };
});

const buildingById = new Map(BUILDINGS.map(b => [b.id, b]));

export function buildingOf(id: string): BuildingLayout | undefined {
  return buildingById.get(id);
}

export function stationOfDistrict(district: DistrictId): StationLayout {
  const d = DISTRICTS.find(item => item.id === district);
  return stationById.get(d?.stationId ?? 'station-h') ?? STATIONS[1]!;
}

export function homePosition(id: AgentId): Point {
  if (id === XIAOJIA_ID) return [PLAZA.x, PLAZA.y + 12];
  const building = buildingById.get(id);
  return building ? building.home : [PLAZA.x, PLAZA.y];
}

/** 蛋形穹顶前（H 区湖畔草坪与轴线广场）汇报站位 */
export function plazaSlot(index: number, count: number): Point {
  const safeCount = Math.max(1, count);
  const spread = Math.min(Math.PI * 1.1, Math.PI * 0.35 + safeCount * 0.14);
  const startAngle = -Math.PI * 0.85 - (spread - Math.PI * 0.5) * 0.25;
  const angle = safeCount === 1 ? -Math.PI * 0.35 : startAngle + (index / (safeCount - 1)) * spread;
  const rx = safeCount > 6 ? 128 : 106;
  const ry = safeCount > 6 ? 72 : 60;
  return [
    clamp(PLAZA.x + Math.cos(angle) * rx, 80, WORLD.width - 80),
    clamp(PLAZA.y + Math.sin(angle) * ry, 70, WORLD.height - 70),
  ];
}

/** 走到目标 Agent 身边对话 */
export function approachPosition(target: AgentId, index: number, count: number): Point {
  if (target === XIAOJIA_ID) return plazaSlot(index, Math.max(count, 4));
  const [x, y] = homePosition(target);
  const angle = Math.PI * 0.18 + (index / Math.max(1, count)) * Math.PI * 0.7;
  return [
    clamp(x + Math.cos(angle) * 46, 56, WORLD.width - 56),
    clamp(y + Math.sin(angle) * 26, 56, WORLD.height - 46),
  ];
}

/* ---------------- 几何与小火车环线 ---------------- */

export function distance(a: Point, b: Point): number {
  return Math.hypot(a[0] - b[0], a[1] - b[1]);
}

export function clamp(value: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, value));
}

export function smooth(points: Point[], iterations = 2): Point[] {
  let current = points;
  for (let n = 0; n < iterations; n++) {
    if (current.length < 3) return current;
    const next: Point[] = [current[0]!];
    for (let i = 0; i < current.length - 1; i++) {
      const a = current[i]!;
      const b = current[i + 1]!;
      next.push([a[0] * 0.75 + b[0] * 0.25, a[1] * 0.75 + b[1] * 0.25]);
      next.push([a[0] * 0.25 + b[0] * 0.75, a[1] * 0.25 + b[1] * 0.75]);
    }
    next.push(current[current.length - 1]!);
    current = next;
  }
  return current;
}

export function routeLength(points: readonly Point[]): number {
  let total = 0;
  for (let i = 1; i < points.length; i++) total += distance(points[i - 1]!, points[i]!);
  return total;
}

export function pointAlong(points: readonly Point[], travelled: number): Point {
  let remaining = Math.max(0, travelled);
  for (let i = 1; i < points.length; i++) {
    const a = points[i - 1]!;
    const b = points[i]!;
    const length = distance(a, b);
    if (remaining <= length) {
      const t = length ? remaining / length : 1;
      return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t];
    }
    remaining -= length;
  }
  return points[points.length - 1]!;
}

export function angleAlong(points: readonly Point[], travelled: number): number {
  let remaining = Math.max(0, travelled);
  for (let i = 1; i < points.length; i++) {
    const a = points[i - 1]!;
    const b = points[i]!;
    const length = distance(a, b);
    if (remaining <= length || i === points.length - 1) {
      return Math.atan2(b[1] - a[1], b[0] - a[0]);
    }
    remaining -= length;
  }
  return 0;
}

/** 闭合平滑环线（供常驻橙红色小火车巡航渲染） */
export const SMOOTH_TRAM_LOOP: readonly Point[] = (() => {
  const closed: Point[] = [...TRAM_LOOP, TRAM_LOOP[0]!, TRAM_LOOP[1]!];
  const smoothed = smooth(closed, 2);
  // 去掉闭合首尾多余过渡点，形成无缝闭环
  return [...smoothed.slice(2, -2), smoothed[2]!];
})();

export const TRAM_LOOP_LENGTH = routeLength(SMOOTH_TRAM_LOOP);

/** 从 startStation 沿环线顺时针到 endStation 的轨道路径 */
export function tramArc(fromStation: StationLayout, toStation: StationLayout): Point[] {
  const n = TRAM_LOOP.length;
  const pts: Point[] = [];
  let idx = fromStation.loopIndex;
  pts.push(TRAM_LOOP[idx]!);
  for (let guard = 0; guard < n; guard++) {
    if (idx === toStation.loopIndex) break;
    idx = (idx + 1) % n;
    pts.push(TRAM_LOOP[idx]!);
  }
  return smooth(pts, 2);
}

export interface TransitSegment {
  mode: 'walk' | 'tram';
  points: Point[];
  length: number;
}

export interface TransitPlan {
  segments: TransitSegment[];
  totalLength: number;
  usesTram: boolean;
  fromStation?: StationLayout;
  toStation?: StationLayout;
}

function nearestStation(point: Point): StationLayout {
  let best = STATIONS[0]!;
  let bestDist = Infinity;
  for (const station of STATIONS) {
    const d = distance(point, station.point);
    if (d < bestDist) {
      bestDist = d;
      best = station;
    }
  }
  return best;
}

/**
 * 规划练秋湖多模态行程：
 * - 同街区近距离：直接沿小路步行；
 * - 跨街区 / 去中心广场汇报：步行到本站 → 乘橙红色环形小火车顺时针到目标站 → 步行到目的地。
 */
export function buildTransitPlan(from: Point, to: Point): TransitPlan {
  const direct = distance(from, to);
  const fromStation = nearestStation(from);
  const toStation = nearestStation(to);

  if (direct < 220 || fromStation.id === toStation.id) {
    const pts = smooth([from, [(from[0] + to[0]) / 2, (from[1] + to[1]) / 2], to], 1);
    const len = routeLength(pts);
    return {
      segments: [{ mode: 'walk', points: pts, length: len }],
      totalLength: len,
      usesTram: false,
    };
  }

  const walkToStation = [from, fromStation.point];
  const railPoints = tramArc(fromStation, toStation);
  const walkFromStation = [toStation.point, to];

  const rawSegments: TransitSegment[] = [
    { mode: 'walk', points: walkToStation, length: routeLength(walkToStation) },
    { mode: 'tram', points: railPoints, length: routeLength(railPoints) },
    { mode: 'walk', points: walkFromStation, length: routeLength(walkFromStation) },
  ];
  const segments = rawSegments.filter(s => s.length > 1);

  return {
    segments,
    totalLength: segments.reduce((sum, s) => sum + s.length, 0),
    usesTram: true,
    fromStation,
    toStation,
  };
}

/** 兼容旧调用的折线路由 */
export function buildRoute(from: Point, to: Point): Point[] {
  const plan = buildTransitPlan(from, to);
  const points: Point[] = [];
  for (const seg of plan.segments) {
    for (const p of seg.points) {
      if (!points.length || distance(points[points.length - 1]!, p) > 0.5) points.push(p);
    }
  }
  return points;
}

/** 验证 26 栋楼全部能到达蛋形穹顶中枢 */
export function everyBuildingReachesPlaza(): boolean {
  return CHANNEL_AGENTS.every(agent => {
    const b = buildingById.get(agent.id);
    if (!b) return false;
    const plan = buildTransitPlan(b.home, [PLAZA.x, PLAZA.y]);
    return plan.segments.length >= 1 && plan.totalLength > 0;
  });
}
