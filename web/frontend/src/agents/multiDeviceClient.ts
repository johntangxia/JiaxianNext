/**
 * 三端真机实时协同客户端（Mac 总控 + iPhone 子 Agent + Android 子 Agent）。
 * 通过 Vite 代理 `/device-hub/*` 连接本地 SSE 中枢，支持断线自动重连与离线安全降级。
 */
import type { AgentId } from './roster';

export type DeviceRole = 'mac' | 'iphone' | 'android';

export type MultiDevicePhase = string;

export interface DevicePresence {
  online: boolean;
  agentId: AgentId;
  autoPilot: boolean;
}

export interface MultiDeviceButton {
  id: string;
  label: string;
  tone: 'primary' | 'warn' | 'ghost';
}

export interface MultiDevicePrompt {
  title: string;
  body: string;
  notify?: boolean;
  categoryId?: string;
  buttons: MultiDeviceButton[];
}

export interface MultiDeviceScenarioMeta {
  id: string;
  label: string;
  title: string;
  desc: string;
  iphoneAgent: AgentId;
  androidAgent: AgentId;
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
}

export interface MultiDeviceRoomState {
  seq: number;
  lanIp: string;
  scenarioId: string;
  scenarios: MultiDeviceScenarioMeta[];
  phase: MultiDevicePhase;
  iphoneChecked: boolean;
  androidChecked: boolean;
  androidChoice: string | null;
  decision: 'approved' | 'rejected' | null;
  iphoneAcked: boolean;
  androidAcked: boolean;
  devices: Record<DeviceRole, DevicePresence>;
  prompts: Record<DeviceRole, MultiDevicePrompt>;
  messages: MultiDeviceMessage[];
}

export async function postDeviceAction(payload: Record<string, unknown>): Promise<MultiDeviceRoomState | null> {
  try {
    const res = await fetch('/device-hub/action', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload),
    });
    if (!res.ok) return null;
    return (await res.json()) as MultiDeviceRoomState;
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
