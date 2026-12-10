import { describe, expect, it } from 'vitest';
import rawDataset from '../../public/agent-sandbox/channel-stats.json';
import { BUILDINGS, ZONES, buildRoute, everyBuildingReachesPlaza, homePosition, plazaSlot, routeLength, WORLD } from './campusLayout';
import { CHANNEL_AGENTS, DISTRICTS, XIAOJIA_ID, agentName } from './roster';
import { advanceRun, canAdvance, currentSnapshot, decideRun, downstreamOf, startRun } from './sandboxEngine';
import { selectS1Cast, type SandboxDataset } from './sandboxData';
import { S1_DIAGNOSIS, S4_BRIEFING, buildS1Action } from './scenarios';

const data = rawDataset as unknown as SandboxDataset;

function runToEnd(run: ReturnType<typeof startRun>) {
  let guard = 0;
  while (canAdvance(run) && guard++ < 100) advanceRun(run);
}

describe('多智能体名册', () => {
  it('小稼 + 23 个领域频道子 Agent，名称即频道名，分属 6 个片区', () => {
    expect(CHANNEL_AGENTS).toHaveLength(23);
    expect(new Set(CHANNEL_AGENTS.map(agent => agent.id)).size).toBe(23);
    expect(agentName(XIAOJIA_ID)).toBe('小稼');
    expect(agentName('wireless')).toBe('无线');
    expect(new Set(CHANNEL_AGENTS.map(agent => agent.district))).toEqual(new Set(DISTRICTS.map(d => d.id)));
    expect(CHANNEL_AGENTS.some(agent => ['following', 'recommended', 'trending', 'live', 'videos'].includes(agent.id))).toBe(false);
  });
});

describe('频道园区地图', () => {
  it('每个子 Agent 都有一栋楼，楼都在片区与世界范围内', () => {
    expect(BUILDINGS.map(b => b.id).sort()).toEqual(CHANNEL_AGENTS.map(a => a.id).sort());
    for (const building of BUILDINGS) {
      const zone = ZONES.find(z => z.id === building.district)!;
      expect(building.x).toBeGreaterThanOrEqual(zone.x);
      expect(building.x + building.width).toBeLessThanOrEqual(zone.x + zone.width);
      expect(building.streetY).toBeLessThanOrEqual(zone.y + zone.height);
      expect(building.y + building.height).toBeLessThan(WORLD.height);
    }
  });

  it('所有楼都能沿路网到达中心广场，路线长度合理', () => {
    expect(everyBuildingReachesPlaza()).toBe(true);
    const route = buildRoute(homePosition('lab-2012'), homePosition('compute'));
    expect(route.length).toBeGreaterThan(3);
    expect(routeLength(route)).toBeGreaterThan(200);
    const [x, y] = plazaSlot(0, 6);
    expect(x).toBeGreaterThan(0);
    expect(y).toBeGreaterThan(0);
  });
});

describe('S1 跨频道流量异常联合诊断', () => {
  it('按真实数据挑选告警频道、同片区频道与增幅最大频道', () => {
    const { alert, peer, riser } = selectS1Cast(data);
    const changes = Object.values(data.channels).map(c => c.viewChangePct);
    expect(data.channels[alert.id]!.viewChangePct).toBe(Math.min(...changes));
    expect(peer.district).toBe(alert.district);
    expect(riser.district).not.toBe(alert.district);
    expect(data.channels[riser.id]!.viewChangePct).toBeGreaterThan(0);
  });

  it('剧本推进到人工审批前停住，子 Agent 互发消息抄送小稼', () => {
    const run = startRun(S1_DIAGNOSIS, data);
    runToEnd(run);
    const snapshot = currentSnapshot(run);
    expect(snapshot.pending?.type).toBe('createGrowthTask');
    expect(snapshot.done).toBe(false);
    expect(canAdvance(run)).toBe(false);
    const consults = snapshot.timeline.filter(e => e.kind === 'consult');
    expect(consults.length).toBe(2);
    for (const event of consults) expect(event.cc).toEqual([XIAOJIA_ID]);
    expect(snapshot.timeline.some(e => e.kind === 'arbitrate')).toBe(true);
    const alertEvent = snapshot.timeline[0]!;
    expect(downstreamOf(snapshot.timeline, alertEvent.id).length).toBeGreaterThan(5);
    expect(buildS1Action(data).payload.targetValue).toBe(data.channels[selectS1Cast(data).alert.id]!.early.views);
  });

  it('批准后下发执行并收到回执，驳回后回岗', () => {
    const approved = startRun(S1_DIAGNOSIS, data);
    runToEnd(approved);
    decideRun(approved, { decision: 'approved', resultNote: '增长任务已创建。' });
    runToEnd(approved);
    const done = currentSnapshot(approved);
    expect(done.done).toBe(true);
    expect(done.decision).toBe('approved');
    expect(done.pending).toBeNull();
    expect(done.timeline.filter(e => e.kind === 'ack')).toHaveLength(3);

    const rejected = startRun(S1_DIAGNOSIS, data);
    runToEnd(rejected);
    decideRun(rejected, { decision: 'rejected', resultNote: '' });
    runToEnd(rejected);
    expect(currentSnapshot(rejected).decision).toBe('rejected');
    expect(currentSnapshot(rejected).done).toBe(true);
  });
});

describe('S4 晨间全频道简报', () => {
  it('一次广播 23 个子 Agent，23 份汇报，小稼汇总', () => {
    const run = startRun(S4_BRIEFING, data);
    runToEnd(run);
    const snapshot = currentSnapshot(run);
    expect(snapshot.done).toBe(true);
    const broadcast = snapshot.timeline.find(e => e.kind === 'broadcast')!;
    expect(broadcast.to).toHaveLength(23);
    const reports = snapshot.timeline.filter(e => e.kind === 'report');
    expect(new Set(reports.map(e => e.from)).size).toBe(23);
    const summary = snapshot.timeline.find(e => e.kind === 'summary')!;
    expect(summary.parentEventIds.length).toBeGreaterThanOrEqual(22);
    expect(snapshot.outputs[0]?.title).toBe('3 分钟晨报');
    // 回放：每一拍都有快照
    expect(run.history.length).toBe(run.beats.length + 1);
  });
});
