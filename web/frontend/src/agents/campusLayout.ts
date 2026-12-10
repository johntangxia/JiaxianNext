/**
 * 稼先频道园区：沙盘地图布局与寻路（移植自 HC 研发小镇 garden.js 的路网 / 最短路 / 走位机制，
 * 布局改为「中心广场（小稼中枢）+ 6 个片区 + 23 栋频道楼」）。纯函数，便于单测。
 */
import { CHANNEL_AGENTS, DISTRICTS, XIAOJIA_ID, type AgentId, type DistrictId } from './roster';

export type Point = readonly [number, number];

export const WORLD = { width: 1000, height: 640 } as const;
export const PLAZA = { x: 500, y: 318, radius: 54 } as const;

const BUILDING_W = 78;
const BUILDING_H = 54;
const LEFT_GATE_X = 416;
const RIGHT_GATE_X = 584;
const LEFT_AVENUE_X = 432;
const RIGHT_AVENUE_X = 568;

export interface ZoneLayout {
  id: DistrictId;
  label: string;
  tint: string;
  x: number;
  y: number;
  width: number;
  height: number;
  side: 'left' | 'right';
}

export interface BuildingLayout {
  id: string;
  district: DistrictId;
  x: number;
  y: number;
  width: number;
  height: number;
  /** 楼前站位（Agent 的家） */
  home: Point;
  /** 街道上的门口节点 */
  doorstep: Point;
  streetY: number;
}

interface RowSpec {
  y: number;
  ids: string[];
  /** 行首楼的 x */
  startX: number;
}

interface ZoneSpec {
  id: DistrictId;
  side: 'left' | 'right';
  y: number;
  height: number;
  rows: RowSpec[];
}

const LEFT_X = 24;
const RIGHT_X = 584;
const ZONE_W = 392;

const ZONE_SPECS: ZoneSpec[] = [
  { id: 'ict', side: 'left', y: 20, height: 236, rows: [
    { y: 58, startX: 42, ids: ['compute', 'storage', 'datacom', 'optical'] },
    { y: 158, startX: 89, ids: ['wireless', 'core-net', 'adn'] },
  ] },
  { id: 'research', side: 'left', y: 276, height: 150, rows: [
    { y: 306, startX: 42, ids: ['strategy', 'ip', 'lab-2012', 'overseas'] },
  ] },
  { id: 'service', side: 'left', y: 446, height: 170, rows: [
    { y: 482, startX: 136, ids: ['service-software', 'delivery'] },
  ] },
  { id: 'cloud-ai', side: 'right', y: 20, height: 150, rows: [
    { y: 50, startX: 631, ids: ['cloud', 'ai-rd', 'ai-learning'] },
  ] },
  { id: 'device-auto', side: 'right', y: 190, height: 170, rows: [
    { y: 222, startX: 631, ids: ['terminal', 'automotive', 'semiconductor'] },
  ] },
  { id: 'energy-mfg', side: 'right', y: 380, height: 236, rows: [
    { y: 420, startX: 602, ids: ['energy', 'manufacturing', 'supply-chain', 'quality'] },
  ] },
];

export const ZONES: ZoneLayout[] = ZONE_SPECS.map(spec => {
  const district = DISTRICTS.find(d => d.id === spec.id)!;
  return {
    id: spec.id,
    label: district.label,
    tint: district.tint,
    x: spec.side === 'left' ? LEFT_X : RIGHT_X,
    y: spec.y,
    width: ZONE_W,
    height: spec.height,
    side: spec.side,
  };
});

export const BUILDINGS: BuildingLayout[] = ZONE_SPECS.flatMap(spec =>
  spec.rows.flatMap(row =>
    row.ids.map((id, index) => {
      const x = row.startX + index * 94;
      const streetY = row.y + BUILDING_H + 14;
      const doorX = x + BUILDING_W / 2;
      return {
        id,
        district: spec.id,
        x,
        y: row.y,
        width: BUILDING_W,
        height: BUILDING_H,
        home: [doorX, row.y + BUILDING_H + 30] as Point,
        doorstep: [doorX, streetY] as Point,
        streetY,
      };
    }),
  ),
);

/* ---------------- 路网 ---------------- */

export interface RoadSegment {
  from: Point;
  to: Point;
  kind: 'street' | 'avenue' | 'ring' | 'link';
}

const nodes: Point[] = [];
const adjacency = new Map<number, Set<number>>();
export const ROADS: RoadSegment[] = [];

function nodeIndex(point: Point): number {
  const found = nodes.findIndex(p => Math.abs(p[0] - point[0]) < 0.5 && Math.abs(p[1] - point[1]) < 0.5);
  if (found >= 0) return found;
  nodes.push(point);
  adjacency.set(nodes.length - 1, new Set());
  return nodes.length - 1;
}

function connect(a: Point, b: Point, kind: RoadSegment['kind']): void {
  const ia = nodeIndex(a);
  const ib = nodeIndex(b);
  if (ia === ib) return;
  adjacency.get(ia)!.add(ib);
  adjacency.get(ib)!.add(ia);
  ROADS.push({ from: a, to: b, kind });
}

const RING_RADIUS = PLAZA.radius + 10;
const ringNodes: Point[] = Array.from({ length: 8 }, (_, i) => {
  const angle = (i / 8) * Math.PI * 2;
  return [Math.round(PLAZA.x + Math.cos(angle) * RING_RADIUS), Math.round(PLAZA.y + Math.sin(angle) * RING_RADIUS)] as Point;
});
ringNodes.forEach((point, i) => connect(point, ringNodes[(i + 1) % ringNodes.length]!, 'ring'));

const ringWest = ringNodes[4]!;
const ringEast = ringNodes[0]!;

function buildSide(side: 'left' | 'right'): void {
  const gateX = side === 'left' ? LEFT_GATE_X : RIGHT_GATE_X;
  const avenueX = side === 'left' ? LEFT_AVENUE_X : RIGHT_AVENUE_X;
  const streets = new Map<number, BuildingLayout[]>();
  for (const building of BUILDINGS) {
    const zone = ZONES.find(z => z.id === building.district)!;
    if (zone.side !== side) continue;
    streets.set(building.streetY, [...(streets.get(building.streetY) ?? []), building]);
  }
  const avenueYs = new Set<number>([PLAZA.y]);
  for (const [streetY, row] of streets) {
    const sorted = [...row].sort((a, b) => (side === 'left' ? a.x - b.x : b.x - a.x));
    const points: Point[] = [...sorted.map(b => b.doorstep), [gateX, streetY]];
    for (let i = 1; i < points.length; i++) connect(points[i - 1]!, points[i]!, 'street');
    connect([gateX, streetY], [avenueX, streetY], 'street');
    avenueYs.add(streetY);
  }
  const ys = [...avenueYs].sort((a, b) => a - b);
  for (let i = 1; i < ys.length; i++) connect([avenueX, ys[i - 1]!], [avenueX, ys[i]!], 'avenue');
  connect([avenueX, PLAZA.y], side === 'left' ? ringWest : ringEast, 'link');
}

buildSide('left');
buildSide('right');

/* ---------------- 站位 ---------------- */

const buildingById = new Map(BUILDINGS.map(b => [b.id, b]));

export function buildingOf(id: string): BuildingLayout | undefined {
  return buildingById.get(id);
}

export function homePosition(id: AgentId): Point {
  if (id === XIAOJIA_ID) return [PLAZA.x, PLAZA.y + 4];
  const building = buildingById.get(id);
  return building ? building.home : [PLAZA.x, PLAZA.y];
}

/** 广场四周的汇报站位 */
export function plazaSlot(index: number, count: number): Point {
  const radius = count > 12 ? 104 : 92;
  const angle = -Math.PI / 2 + (index / Math.max(1, count)) * Math.PI * 2;
  return [PLAZA.x + Math.cos(angle) * radius, PLAZA.y + Math.sin(angle) * radius * 0.82];
}

/** 走到目标 Agent 身边（多人环形站位，移植自 HC approach） */
export function approachPosition(target: AgentId, index: number, count: number): Point {
  const [x, y] = homePosition(target);
  if (target === XIAOJIA_ID) return plazaSlot(index, Math.max(count, 6));
  const angle = Math.PI * 0.75 + (index / Math.max(1, count)) * Math.PI * 1.5;
  const radius = 30;
  return [
    clamp(x + Math.cos(angle) * radius, 16, WORLD.width - 16),
    clamp(y + 18 + Math.sin(angle) * radius * 0.6, 16, WORLD.height - 12),
  ];
}

/* ---------------- 寻路 ---------------- */

export function distance(a: Point, b: Point): number {
  return Math.hypot(a[0] - b[0], a[1] - b[1]);
}

function nearestNode(point: Point): number {
  let best = 0;
  let bestGap = Infinity;
  nodes.forEach((node, index) => {
    const gap = distance(node, point);
    if (gap < bestGap) {
      bestGap = gap;
      best = index;
    }
  });
  return best;
}

function shortestNodePath(start: number, end: number): number[] | null {
  const lengths = new Map<number, number>([[start, 0]]);
  const previous = new Map<number, number>();
  const open = new Set<number>([start]);
  while (open.size) {
    let current = -1;
    for (const candidate of open) {
      if (current < 0 || (lengths.get(candidate) ?? Infinity) < (lengths.get(current) ?? Infinity)) current = candidate;
    }
    if (current === end) {
      const path = [current];
      while (previous.has(path[0]!)) path.unshift(previous.get(path[0]!)!);
      return path;
    }
    open.delete(current);
    for (const next of adjacency.get(current) ?? []) {
      const length = (lengths.get(current) ?? Infinity) + distance(nodes[current]!, nodes[next]!);
      if (length < (lengths.get(next) ?? Infinity)) {
        lengths.set(next, length);
        previous.set(next, current);
        open.add(next);
      }
    }
  }
  return null;
}

/** 沿路网的路线：起点 → 最近路口 → 最短路 → 终点，再做圆角平滑 */
export function buildRoute(from: Point, to: Point): Point[] {
  if (distance(from, to) < 40) return [from, to];
  const start = nearestNode(from);
  const end = nearestNode(to);
  const path = shortestNodePath(start, end) ?? [start, end];
  const raw: Point[] = [from, ...path.map(i => nodes[i]!), to];
  const deduped = raw.filter((p, i) => i === 0 || distance(p, raw[i - 1]!) > 0.5);
  return smooth(deduped);
}

/** Chaikin 圆角：保留端点 */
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

export function routeLength(points: Point[]): number {
  let total = 0;
  for (let i = 1; i < points.length; i++) total += distance(points[i - 1]!, points[i]!);
  return total;
}

export function pointAlong(points: Point[], travelled: number): Point {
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

export function clamp(value: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, value));
}

export function graphStats(): { nodes: number; edges: number } {
  let edges = 0;
  for (const set of adjacency.values()) edges += set.size;
  return { nodes: nodes.length, edges: edges / 2 };
}

/** 是否所有楼都能沿路网到达广场 */
export function everyBuildingReachesPlaza(): boolean {
  const plazaNode = nearestNode([PLAZA.x, PLAZA.y]);
  return CHANNEL_AGENTS.every(agent => {
    const building = buildingById.get(agent.id);
    if (!building) return false;
    const path = shortestNodePath(nearestNode(building.doorstep), plazaNode);
    return !!path && path[path.length - 1] === plazaNode;
  });
}
