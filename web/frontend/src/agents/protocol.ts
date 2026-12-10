import type { AgentId } from './roster';

/** 事件类型：沿用 HC 研发小镇的事件结构，按稼先多智能体协同改造。 */
export type AgentEventKind =
  | 'alert'
  | 'dispatch'
  | 'broadcast'
  | 'self-check'
  | 'report'
  | 'consult'
  | 'reply'
  | 'handoff'
  | 'arbitrate'
  | 'summary'
  | 'approval-request'
  | 'approved'
  | 'rejected'
  | 'execute'
  | 'ack';

export const EVENT_KIND_LABELS: Record<AgentEventKind, string> = {
  alert: '告警',
  dispatch: '派单',
  broadcast: '广播',
  'self-check': '自查',
  report: '汇报',
  consult: '咨询',
  reply: '回复',
  handoff: '交接',
  arbitrate: '仲裁',
  summary: '汇总',
  'approval-request': '提交审批',
  approved: '已批准',
  rejected: '已驳回',
  execute: '下发执行',
  ack: '确认',
};

/** 地图连线样式：派单蓝实线、咨询虚线、交接橙线、审批金线、汇报绿线。 */
export type LinkStyle = 'dispatch' | 'consult' | 'handoff' | 'approval' | 'report';

export function linkStyleOf(kind: AgentEventKind): LinkStyle | null {
  switch (kind) {
    case 'dispatch':
    case 'broadcast':
    case 'execute':
      return 'dispatch';
    case 'consult':
    case 'reply':
      return 'consult';
    case 'handoff':
      return 'handoff';
    case 'approval-request':
    case 'approved':
    case 'rejected':
      return 'approval';
    case 'report':
    case 'summary':
    case 'ack':
      return 'report';
    default:
      return null;
  }
}

export interface EvidenceRef {
  label: string;
  value: string;
  /** 站内跳转（社区帖子或运营看板） */
  href?: string;
  note?: string;
}

export interface PendingAction {
  id: string;
  type: 'createGrowthTask';
  title: string;
  summary: string;
  payload: {
    title: string;
    entityId: number;
    entityName: string;
    metric: 'PV';
    targetValue: number;
    taskType: 'PUSH_HOT_CONTENT';
    note: string;
  };
}

export interface AgentEvent {
  id: string;
  tick: number;
  from: AgentId | 'system' | 'human';
  to: AgentId[];
  /** 子 Agent 互发消息时自动抄送小稼 */
  cc: AgentId[];
  kind: AgentEventKind;
  topic: string;
  text: string;
  evidence: EvidenceRef[];
  /** 因果链：由哪些事件触发 */
  parentEventIds: string[];
  /** 为什么这样行动（事件详情展示） */
  why?: string;
  action?: PendingAction;
}

export type AgentStatus = 'idle' | 'working' | 'walking' | 'talking' | 'waiting' | 'done';

export const AGENT_STATUS_LABELS: Record<AgentStatus, string> = {
  idle: '在岗',
  working: '自查中',
  walking: '前往协作',
  talking: '沟通中',
  waiting: '等待',
  done: '已完成',
};

/** 地图站位：在家 / 走到某 Agent 身边 / 到中心广场 */
export type AgentLocation =
  | { kind: 'home' }
  | { kind: 'near'; target: AgentId; index: number; count: number }
  | { kind: 'plaza'; index: number; count: number };

export interface AgentState {
  id: AgentId;
  status: AgentStatus;
  goal: string;
  plan: string;
  why: string;
  location: AgentLocation;
  /** 本场景中是否被调度（参与） */
  engaged: boolean;
  memory: string[];
}

export interface SandboxOutput {
  title: string;
  items: { label: string; detail: string; owner?: AgentId }[];
}

export interface SandboxSnapshot {
  scenarioId: ScenarioId;
  revision: number;
  tick: number;
  stageId: string;
  headline: string;
  note: string;
  agents: Record<AgentId, AgentState>;
  timeline: AgentEvent[];
  /** 本拍的事件（用于连线与气泡） */
  beatEventIds: string[];
  /** 本拍需要显示气泡的事件 */
  spotlightEventIds: string[];
  pending: PendingAction | null;
  decision: 'approved' | 'rejected' | null;
  outputs: SandboxOutput[];
  done: boolean;
}

export type ScenarioId = 's4' | 's1' | 's2' | 's3' | 's5' | 's6' | 's7';

export interface ScenarioStage {
  id: string;
  label: string;
}
