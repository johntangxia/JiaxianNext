/**
 * 运营分析平台 × 多智能体 PDCA（Plan-Do-Check-Act）闭环客户端。
 * 与三端实时协同中枢（/device-hub）双向实时同步：
 * 运营看板发起 → 小稼派单至 iPhone & 华为 Mate XT 1+1 签收 → 自动推进 Check 指标复盘 → Act 沉淀 Playbook 或开启下一轮。
 */
import { CHANNEL_AGENTS, type AgentId } from './roster';
import { postDeviceAction, type MultiDeviceRoomState } from './multiDeviceClient';
import { getAuthHeaders } from './permissionClient';
import { onHubPermissionsVersion } from './useAgentPermissions';

export type PdcaStage = 'plan' | 'do' | 'check' | 'act' | 'closed';

export interface PdcaLoop {
  id: string;
  cycle: number;
  stage: PdcaStage;
  sourcePage: string;
  sourceLabel: string;
  title: string;
  signal: string;
  primaryAgent: AgentId;
  peerAgent: AgentId;
  planSummary: string;
  metricLabel: string;
  baselineValue: number;
  targetValue: number;
  targetHint: string;
  currentValue: number;
  checkMode: 'real' | 'simulated' | null;
  checkPassed: boolean | null;
  checkNote: string;
  actResult: string;
  playbookSaved: boolean;
  iphoneAcked: boolean;
  androidAcked: boolean;
  harmonyAcked?: boolean;
  createdAt: number;
  updatedAt: number;
}

export interface PdcaPlaybook {
  id: string;
  title: string;
  sourceLabel: string;
  agents: AgentId[];
  gain: string;
  summary: string;
  createdAt: number;
}

export interface PdcaCreateInput {
  sourcePage: string;
  sourceLabel: string;
  title: string;
  signal: string;
  primaryAgent: AgentId;
  peerAgent: AgentId;
  planSummary: string;
  metricLabel: string;
  baselineValue: number;
  targetValue: number;
  targetHint: string;
  autoDispatch?: boolean;
}

export type PatrolMode = '30m' | 'daily9' | '5m' | 'paused';

export interface PatrolConfig {
  mode: PatrolMode;
  lastRunAt: number | null;
  nextRunAt: number | null;
  runCount: number;
}

export interface PatrolSuggestion {
  id: string;
  dedupeKey: string;
  priority: 'P0' | 'P1' | 'P2';
  sourcePage: string;
  sourceLabel: string;
  title: string;
  signal: string;
  primaryAgent: AgentId;
  peerAgent: AgentId;
  planSummary: string;
  metricLabel: string;
  baselineValue: number;
  targetValue: number;
  targetHint: string;
  status: 'pending' | 'accepted' | 'dismissed';
  createdAt: number;
}

export interface PdcaRoomOverlay extends MultiDeviceRoomState {
  activePdcaId?: string | null;
  pdcaLoops?: PdcaLoop[];
  playbooks?: PdcaPlaybook[];
  patrolConfig?: PatrolConfig;
  patrolSuggestions?: PatrolSuggestion[];
}

export function resolveAgentIdByChannelName(channelName?: string | null, fallback: AgentId = 'semiconductor'): AgentId {
  const raw = (channelName ?? '').trim();
  if (!raw) return fallback;
  const exact = CHANNEL_AGENTS.find(a => a.name === raw || a.id === raw);
  if (exact) return exact.id;
  const partial = CHANNEL_AGENTS.find(a => raw.includes(a.name) || a.name.includes(raw));
  return partial ? partial.id : fallback;
}

export function pickPeerAgent(primary: AgentId): AgentId {
  if (primary === 'semiconductor') return 'compute';
  if (primary === 'compute') return 'trending';
  if (primary === 'optical') return 'compute';
  if (primary === 'automotive') return 'energy';
  if (primary === 'terminal') return 'wireless';
  return 'compute';
}

export async function fetchPdcaState(): Promise<PdcaRoomOverlay | null> {
  try {
    const res = await fetch('/device-hub/state', { headers: getAuthHeaders() });
    if (!res.ok) return null;
    const data = (await res.json()) as PdcaRoomOverlay;
    onHubPermissionsVersion(data.permissionsVersion);
    return data;
  } catch {
    return null;
  }
}

export async function createPdcaLoop(input: PdcaCreateInput): Promise<PdcaRoomOverlay | null> {
  return (await postDeviceAction({ action: 'pdca_create', ...input })) as PdcaRoomOverlay | null;
}

export async function dispatchPdcaLoop(loopId: string): Promise<PdcaRoomOverlay | null> {
  return (await postDeviceAction({ action: 'pdca_dispatch', loopId })) as PdcaRoomOverlay | null;
}

export async function checkPdcaLoop(
  loopId: string,
  opts: { mode: 'real' | 'simulated'; realValue?: number; pass?: boolean },
): Promise<PdcaRoomOverlay | null> {
  return (await postDeviceAction({ action: 'pdca_check', loopId, ...opts })) as PdcaRoomOverlay | null;
}

export async function actPdcaLoop(
  loopId: string,
  decision: 'playbook' | 'next_cycle',
): Promise<PdcaRoomOverlay | null> {
  return (await postDeviceAction({ action: 'pdca_act', loopId, decision })) as PdcaRoomOverlay | null;
}

export async function assistPdcaAck(): Promise<PdcaRoomOverlay | null> {
  return (await postDeviceAction({ action: 'assist' })) as PdcaRoomOverlay | null;
}

export async function runPatrolNow(): Promise<PdcaRoomOverlay | null> {
  return (await postDeviceAction({ action: 'patrol_run' })) as PdcaRoomOverlay | null;
}

export async function updatePatrolMode(mode: PatrolMode): Promise<PdcaRoomOverlay | null> {
  return (await postDeviceAction({ action: 'patrol_config', mode })) as PdcaRoomOverlay | null;
}

export async function acceptPatrolSuggestion(
  suggestionId: string,
  autoDispatch: boolean,
): Promise<PdcaRoomOverlay | null> {
  return (await postDeviceAction({ action: 'patrol_accept', suggestionId, autoDispatch })) as PdcaRoomOverlay | null;
}

export async function dismissPatrolSuggestion(suggestionId: string): Promise<PdcaRoomOverlay | null> {
  return (await postDeviceAction({ action: 'patrol_dismiss', suggestionId })) as PdcaRoomOverlay | null;
}
