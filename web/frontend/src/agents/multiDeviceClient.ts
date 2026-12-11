/**
 * 三端真机实时协同客户端（Mac 总控 + iPhone 子 Agent + Android 子 Agent）。
 * 通过 Vite 代理 `/device-hub/*` 连接本地 SSE 中枢，支持断线自动重连与离线安全降级。
 */
import type { AgentId } from './roster';
import { getAuthHeaders, getStoredAuthToken } from './permissionClient';
import { ensureSession, onHubPermissionsVersion } from './useAgentPermissions';

export type DeviceRole = 'mac' | 'iphone' | 'android' | 'harmony';
export type ScenarioGroup = 'ops' | 'strategy' | 'research';
export type PartnerRoleType = 'ops' | 'expert';
export type PartnerMode = 'human' | 'agent';

export type MultiDevicePhase = string;

export interface DevicePresence {
  online: boolean;
  agentId: AgentId;
  autoPilot: boolean;
  partnerName?: string;
  partnerMode?: PartnerMode;
}

export interface MultiDeviceButton {
  id: string;
  label: string;
  tone: 'primary' | 'warn' | 'ghost';
}

export interface MultiDevicePrompt {
  title: string;
  body: string;
  copilotTip?: string;
  notify?: boolean;
  categoryId?: string;
  buttons: MultiDeviceButton[];
}

export interface MultiDeviceScenarioMeta {
  id: string;
  group: ScenarioGroup;
  partnerRole: PartnerRoleType;
  label: string;
  title: string;
  desc: string;
  iphoneAgent: AgentId;
  androidAgent: AgentId;
  harmonyAgent?: AgentId;
  participants: AgentId[];
}

export interface MultiDeviceSummaryPartner {
  agentId: AgentId;
  agentName: string;
  humanName: string;
  mode: PartnerMode;
  seat: string;
}

export interface MultiDeviceSummaryCard {
  kind: 'ops-order' | 'research-minutes';
  title: string;
  scenarioLabel: string;
  decision: string;
  partners: MultiDeviceSummaryPartner[];
  consensus: string;
  actions: string[];
}

export interface MultiDeviceMessage {
  id: string;
  ts: number;
  fromDevice: DeviceRole;
  fromAgent: AgentId;
  toDevices: DeviceRole[];
  toAgents: AgentId[];
  cc: AgentId[];
  kind: string;
  topic: string;
  text: string;
  senderMode?: PartnerMode;
  humanName?: string;
  partnerRole?: PartnerRoleType;
}

export interface MultiDeviceRoomState {
  seq: number;
  permissionsVersion?: number;
  a2aVersion?: number;
  securityVersion?: number;
  lanIp: string;
  scenarioId: string;
  scenarioGroup: ScenarioGroup;
  partnerRole: PartnerRoleType;
  participants: AgentId[];
  scenarios: MultiDeviceScenarioMeta[];
  phase: MultiDevicePhase;
  iphoneChecked: boolean;
  androidChecked: boolean;
  harmonyChecked?: boolean;
  androidChoice: string | null;
  decision: 'approved' | 'rejected' | null;
  iphoneAcked: boolean;
  androidAcked: boolean;
  harmonyAcked?: boolean;
  harmonyJoined?: boolean;
  devices: {
    mac: DevicePresence;
    iphone: DevicePresence;
    android: DevicePresence;
    harmony?: DevicePresence;
  };
  prompts: {
    mac: MultiDevicePrompt;
    iphone: MultiDevicePrompt;
    android: MultiDevicePrompt;
    harmony?: MultiDevicePrompt;
  };
  summaryCard?: MultiDeviceSummaryCard | null;
  messages: MultiDeviceMessage[];
}

const a2aVersionListeners = new Set<(ver: number) => void>();
const securityVersionListeners = new Set<(ver: number) => void>();

export function registerA2AVersionListener(cb: (ver: number) => void): () => void {
  a2aVersionListeners.add(cb);
  return () => a2aVersionListeners.delete(cb);
}

export function registerSecurityVersionListener(cb: (ver: number) => void): () => void {
  securityVersionListeners.add(cb);
  return () => securityVersionListeners.delete(cb);
}

function notifyA2AVersion(ver?: number): void {
  if (typeof ver !== 'number') return;
  for (const fn of a2aVersionListeners) {
    try {
      fn(ver);
    } catch {
      // isolate listener errors
    }
  }
}

function notifySecurityVersion(ver?: number): void {
  if (typeof ver !== 'number') return;
  for (const fn of securityVersionListeners) {
    try {
      fn(ver);
    } catch {
      // isolate listener errors
    }
  }
}

export async function postDeviceAction(payload: Record<string, unknown>): Promise<MultiDeviceRoomState | null> {
  try {
    if (!getStoredAuthToken()) {
      await ensureSession();
    }
    const res = await fetch('/device-hub/action', {
      method: 'POST',
      headers: getAuthHeaders({ 'Content-Type': 'application/json' }),
      body: JSON.stringify(payload),
    });
    if (!res.ok) return null;
    const next = (await res.json()) as MultiDeviceRoomState;
    onHubPermissionsVersion(next.permissionsVersion);
    notifyA2AVersion(next.a2aVersion);
    notifySecurityVersion(next.securityVersion);
    return next;
  } catch {
    return null;
  }
}

export function subscribeDeviceHub(
  device: DeviceRole,
  agentId: string | undefined,
  onState: (state: MultiDeviceRoomState) => void,
  onConnection?: (connected: boolean) => void,
): () => void {
  const qs = new URLSearchParams({ device });
  if (agentId) qs.set('agent', agentId);
  const es = new EventSource(`/device-hub/events?${qs.toString()}`);

  es.onopen = () => onConnection?.(true);
  es.onmessage = event => {
    try {
      const parsed = JSON.parse(event.data) as MultiDeviceRoomState;
      onConnection?.(true);
      onHubPermissionsVersion(parsed.permissionsVersion);
      notifyA2AVersion(parsed.a2aVersion);
      notifySecurityVersion(parsed.securityVersion);
      onState(parsed);
    } catch {
      // 忽略心跳或格式异常
    }
  };
  es.onerror = () => onConnection?.(false);

  return () => {
    es.close();
    onConnection?.(false);
  };
}
