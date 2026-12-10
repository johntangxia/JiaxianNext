/**
 * 频道园区底图绘制（Canvas）。文字标签放在 DOM 层以保证缩放清晰。
 */
import { BUILDINGS, PLAZA, ROADS, WORLD, ZONES } from './campusLayout';
import { agentProfile } from './roster';

const TREE_SPOTS: ReadonlyArray<readonly [number, number, number]> = [
  [452, 40, 1], [476, 64, 0.8], [520, 44, 1.1], [548, 70, 0.9], [462, 112, 0.9], [536, 120, 1],
  [458, 184, 1.1], [544, 196, 0.8], [470, 236, 0.8], [528, 240, 0.9],
  [456, 420, 1], [544, 430, 0.9], [470, 470, 1.1], [530, 500, 0.8], [452, 560, 0.9], [548, 580, 1.1], [500, 606, 0.8],
  [60, 582, 0.9], [90, 596, 1.1], [360, 584, 1], [388, 600, 0.8], [330, 494, 0.9], [372, 510, 1],
  [612, 548, 1], [660, 586, 0.9], [740, 560, 1.1], [820, 590, 0.9], [900, 560, 1], [948, 590, 0.8],
  [600, 150, 0.8], [940, 150, 0.9], [946, 330, 0.9], [606, 336, 0.8],
  [370, 400, 0.9], [60, 404, 0.8], [400, 232, 0.8], [40, 232, 0.9],
];

function roundRect(ctx: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, r: number) {
  ctx.beginPath();
  ctx.moveTo(x + r, y);
  ctx.arcTo(x + w, y, x + w, y + h, r);
  ctx.arcTo(x + w, y + h, x, y + h, r);
  ctx.arcTo(x, y + h, x, y, r);
  ctx.arcTo(x, y, x + w, y, r);
  ctx.closePath();
}

function tree(ctx: CanvasRenderingContext2D, x: number, y: number, size: number) {
  ctx.save();
  ctx.translate(x, y);
  ctx.scale(size, size);
  ctx.fillStyle = 'rgba(15, 23, 42, 0.07)';
  ctx.beginPath();
  ctx.ellipse(1.5, 8, 9, 3, 0, 0, Math.PI * 2);
  ctx.fill();
  ctx.fillStyle = '#8a6f52';
  ctx.fillRect(-1.2, 2, 2.4, 6);
  const grad = ctx.createRadialGradient(-2, -4, 1, 0, 0, 10);
  grad.addColorStop(0, '#b7e3a8');
  grad.addColorStop(1, '#5fae6f');
  ctx.fillStyle = grad;
  ctx.beginPath();
  ctx.arc(0, -1, 8, 0, Math.PI * 2);
  ctx.fill();
  ctx.restore();
}

export function paintCampus(canvas: HTMLCanvasElement, pixelRatio: number): void {
  const ctx = canvas.getContext('2d');
  if (!ctx) return;
  canvas.width = WORLD.width * pixelRatio;
  canvas.height = WORLD.height * pixelRatio;
  ctx.setTransform(pixelRatio, 0, 0, pixelRatio, 0, 0);

  // 底色与点阵
  const bg = ctx.createLinearGradient(0, 0, 0, WORLD.height);
  bg.addColorStop(0, '#f6f9fd');
  bg.addColorStop(1, '#eef3f9');
  ctx.fillStyle = bg;
  ctx.fillRect(0, 0, WORLD.width, WORLD.height);
  ctx.fillStyle = 'rgba(15, 23, 42, 0.05)';
  for (let x = 10; x < WORLD.width; x += 20) {
    for (let y = 10; y < WORLD.height; y += 20) ctx.fillRect(x, y, 1, 1);
  }

  // 片区
  for (const zone of ZONES) {
    roundRect(ctx, zone.x, zone.y, zone.width, zone.height, 18);
    ctx.fillStyle = zone.tint;
    ctx.fill();
    ctx.strokeStyle = 'rgba(15, 23, 42, 0.07)';
    ctx.lineWidth = 1;
    ctx.stroke();
  }

  // 环形路 + 道路
  ctx.lineCap = 'round';
  ctx.lineJoin = 'round';
  ctx.strokeStyle = '#d9e2ee';
  ctx.lineWidth = 11;
  ctx.beginPath();
  ctx.arc(PLAZA.x, PLAZA.y, PLAZA.radius + 10, 0, Math.PI * 2);
  ctx.stroke();
  for (const road of ROADS) {
    if (road.kind === 'ring') continue;
    ctx.beginPath();
    ctx.moveTo(road.from[0], road.from[1]);
    ctx.lineTo(road.to[0], road.to[1]);
    ctx.stroke();
  }
  ctx.strokeStyle = 'rgba(255, 255, 255, 0.95)';
  ctx.lineWidth = 1.2;
  ctx.setLineDash([4, 5]);
  for (const road of ROADS) {
    if (road.kind === 'ring') continue;
    ctx.beginPath();
    ctx.moveTo(road.from[0], road.from[1]);
    ctx.lineTo(road.to[0], road.to[1]);
    ctx.stroke();
  }
  ctx.beginPath();
  ctx.arc(PLAZA.x, PLAZA.y, PLAZA.radius + 10, 0, Math.PI * 2);
  ctx.stroke();
  ctx.setLineDash([]);

  // 中心广场（小稼中枢）
  const plaza = ctx.createRadialGradient(PLAZA.x, PLAZA.y - 10, 6, PLAZA.x, PLAZA.y, PLAZA.radius);
  plaza.addColorStop(0, '#fff8ef');
  plaza.addColorStop(1, '#ffe2c4');
  ctx.fillStyle = plaza;
  ctx.beginPath();
  ctx.arc(PLAZA.x, PLAZA.y, PLAZA.radius, 0, Math.PI * 2);
  ctx.fill();
  ctx.strokeStyle = 'rgba(255, 122, 26, 0.45)';
  ctx.lineWidth = 1.5;
  ctx.stroke();
  ctx.strokeStyle = 'rgba(255, 122, 26, 0.25)';
  ctx.setLineDash([3, 4]);
  ctx.beginPath();
  ctx.arc(PLAZA.x, PLAZA.y, PLAZA.radius - 12, 0, Math.PI * 2);
  ctx.stroke();
  ctx.setLineDash([]);

  // 树
  for (const [x, y, size] of TREE_SPOTS) tree(ctx, x, y, size);

  // 频道楼
  for (const building of BUILDINGS) {
    const color = agentProfile(building.id)?.color ?? '#64748b';
    const { x, y, width: w, height: h } = building;
    ctx.save();
    ctx.shadowColor = 'rgba(15, 23, 42, 0.12)';
    ctx.shadowBlur = 8;
    ctx.shadowOffsetY = 3;
    roundRect(ctx, x, y, w, h, 9);
    ctx.fillStyle = '#ffffff';
    ctx.fill();
    ctx.restore();
    // 屋顶色带
    ctx.save();
    roundRect(ctx, x, y, w, h, 9);
    ctx.clip();
    ctx.fillStyle = color;
    ctx.fillRect(x, y, w, 13);
    ctx.globalAlpha = 0.12;
    ctx.fillRect(x, y + 13, w, h - 13);
    ctx.restore();
    // 窗户
    ctx.fillStyle = 'rgba(15, 23, 42, 0.10)';
    for (let col = 0; col < 4; col++) {
      for (let row = 0; row < 2; row++) {
        ctx.fillRect(x + 9 + col * 17, y + 19 + row * 10, 9, 5);
      }
    }
    // 门
    ctx.fillStyle = color;
    ctx.globalAlpha = 0.85;
    roundRect(ctx, x + w / 2 - 6, y + h - 13, 12, 13, 3);
    ctx.fill();
    ctx.globalAlpha = 1;
    roundRect(ctx, x, y, w, h, 9);
    ctx.strokeStyle = 'rgba(15, 23, 42, 0.10)';
    ctx.lineWidth = 1;
    ctx.stroke();
  }
}
