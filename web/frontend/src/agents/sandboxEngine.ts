/**
 * 多智能体沙盘引擎：确定性剧本 + 真实数据（一期）。
 * 沿用 HC「引擎落状态、可回放」的思路：每推进一拍生成一个新快照，历史快照用于回放。
 */
import { ALL_AGENTS, CHANNEL_AGENTS, XIAOJIA_ID, type AgentId } from './roster';
import type {
  AgentEvent,
  AgentEventKind,
  AgentLocation,
  AgentState,
  EvidenceRef,
  PendingAction,
  SandboxOutput,
  SandboxSnapshot,
  ScenarioId,
  ScenarioStage,
} from './protocol';
import type { SandboxDataset } from './sandboxData';

export interface EmitInput {
  from: AgentEvent['from'];
  to: AgentId[];
  kind: AgentEventKind;
  topic: string;
  text: string;
  evidence?: EvidenceRef[];
  /** 引用之前事件的 ref 键 */
  parents?: string[];
  why?: string;
  action?: PendingAction;
  spotlight?: boolean;
  /** 给本事件起一个 ref 键，供后续事件引用为因果父事件 */
  ref?: string;
}

export interface Draft {
  readonly snapshot: SandboxSnapshot;
  readonly data: SandboxDataset;
  stage(id: string, headline: string, note: string): void;
  emit(input: EmitInput): AgentEvent;
  agent(id: AgentId, patch: Partial<Omit<AgentState, 'id'>>): void;
  locate(id: AgentId, location: AgentLocation): void;
  homeAll(except?: AgentId[]): void;
  pend(action: PendingAction): void;
  output(output: SandboxOutput): void;
  finish(): void;
}

export type ScriptBeat = (draft: Draft) => void;

export type DecisionOutcome = { decision: 'approved' | 'rejected'; resultNote: string };

export interface ScenarioDefinition {
  id: ScenarioId;
  title: string;
  eyebrow: string;
  intro: string;
  stages: ScenarioStage[];
  initialHeadline: string;
  initialNote: string;
  script(data: SandboxDataset): ScriptBeat[];
  /** 人工审批后的剧本分支 */
  afterDecision?(data: SandboxDataset, outcome: DecisionOutcome): ScriptBeat[];
}

export interface SandboxRun {
  scenario: ScenarioDefinition;
  data: SandboxDataset;
  beats: ScriptBeat[];
  beatIndex: number;
  history: SandboxSnapshot[];
  refs: Record<string, string>;
}

function initialAgents(): Record<AgentId, AgentState> {
  return Object.fromEntries(
    ALL_AGENTS.map(profile => [
      profile.id,
      {
        id: profile.id,
        status: 'idle',
        goal: profile.id === XIAOJIA_ID ? '调度频道子 Agent，仲裁分歧，写操作提交人工审批' : `守好「${profile.name}」频道的内容与流量`,
        plan: '待命',
        why: '尚未收到任务',
        location: { kind: 'home' },
        engaged: false,
        memory: [],
      } satisfies AgentState,
    ]),
  );
}

function clone<T>(value: T): T {
  return JSON.parse(JSON.stringify(value)) as T;
}

export function startRun(scenario: ScenarioDefinition, data: SandboxDataset): SandboxRun {
  const initial: SandboxSnapshot = {
    scenarioId: scenario.id,
    revision: 0,
    tick: 0,
    stageId: 'ready',
    headline: scenario.initialHeadline,
    note: scenario.initialNote,
    agents: initialAgents(),
    timeline: [],
    beatEventIds: [],
    spotlightEventIds: [],
    pending: null,
    decision: null,
    outputs: [],
    done: false,
  };
  return { scenario, data, beats: scenario.script(data), beatIndex: 0, history: [initial], refs: {} };
}

export function currentSnapshot(run: SandboxRun): SandboxSnapshot {
  return run.history[run.history.length - 1]!;
}

export function canAdvance(run: SandboxRun): boolean {
  const snapshot = currentSnapshot(run);
  return !snapshot.done && !snapshot.pending && run.beatIndex < run.beats.length;
}

function applyBeat(run: SandboxRun, beat: ScriptBeat): SandboxSnapshot {
  const previous = currentSnapshot(run);
  const snapshot = clone(previous);
  snapshot.revision += 1;
  snapshot.tick += 1;
  snapshot.beatEventIds = [];
  snapshot.spotlightEventIds = [];
  let counter = 0;

  const draft: Draft = {
    snapshot,
    data: run.data,
    stage(id, headline, note) {
      snapshot.stageId = id;
      snapshot.headline = headline;
      snapshot.note = note;
    },
    emit(input) {
      counter += 1;
      const isChannel = (id: string) => CHANNEL_AGENTS.some(agent => agent.id === id);
      const peerToPeer = isChannel(String(input.from)) && input.to.some(isChannel);
      const event: AgentEvent = {
        id: `${run.scenario.id}-r${snapshot.revision}-e${counter}`,
        tick: snapshot.tick,
        from: input.from,
        to: input.to,
        cc: peerToPeer ? [XIAOJIA_ID] : [],
        kind: input.kind,
        topic: input.topic,
        text: input.text,
        evidence: input.evidence ?? [],
        parentEventIds: (input.parents ?? []).map(key => run.refs[key]).filter((id): id is string => Boolean(id)),
        why: input.why,
        action: input.action,
      };
      snapshot.timeline.push(event);
      snapshot.beatEventIds.push(event.id);
      if (input.spotlight) snapshot.spotlightEventIds.push(event.id);
      if (input.ref) run.refs[input.ref] = event.id;
      for (const id of new Set([String(event.from), ...event.to, ...event.cc])) {
        snapshot.agents[id]?.memory.push(event.id);
      }
      return event;
    },
    agent(id, patch) {
      const state = snapshot.agents[id];
      if (state) Object.assign(state, patch);
    },
    locate(id, location) {
      const state = snapshot.agents[id];
      if (state) state.location = location;
    },
    homeAll(except = []) {
      for (const state of Object.values(snapshot.agents)) {
        if (!except.includes(state.id)) state.location = { kind: 'home' };
      }
    },
    pend(action) {
      snapshot.pending = action;
    },
    output(output) {
      const index = snapshot.outputs.findIndex(item => item.title === output.title);
      if (index >= 0) snapshot.outputs[index] = output;
      else snapshot.outputs.push(output);
    },
    finish() {
      snapshot.done = true;
    },
  };

  beat(draft);
  run.history.push(snapshot);
  return snapshot;
}

/** 推进一拍；遇到待审批或剧本结束时返回 null */
export function advanceRun(run: SandboxRun): SandboxSnapshot | null {
  if (!canAdvance(run)) return null;
  return stepBeat(run);
}

function stepBeat(run: SandboxRun): SandboxSnapshot {
  const beat = run.beats[run.beatIndex]!;
  run.beatIndex += 1;
  const snapshot = applyBeat(run, beat);
  if (run.beatIndex >= run.beats.length && !snapshot.pending) {
    snapshot.done = true;
  }
  return snapshot;
}

/** 人工审批：清除待审批，追加剧本分支并推进第一拍 */
export function decideRun(run: SandboxRun, outcome: DecisionOutcome): SandboxSnapshot | null {
  const snapshot = currentSnapshot(run);
  if (!snapshot.pending || snapshot.done) return null;
  const branch = run.scenario.afterDecision?.(run.data, outcome) ?? [];
  run.beats = [...run.beats.slice(0, run.beatIndex), ...branch];
  const decided: ScriptBeat = draft => {
    draft.snapshot.pending = null;
    draft.snapshot.decision = outcome.decision;
    branch[0]?.(draft);
  };
  if (branch.length) run.beats[run.beatIndex] = decided;
  else run.beats.splice(run.beatIndex, 0, decided);
  return stepBeat(run);
}

export function runIsFinished(run: SandboxRun): boolean {
  return currentSnapshot(run).done;
}

/** 某事件的下游因果链（移植自 HC inspectEvent） */
export function downstreamOf(timeline: AgentEvent[], eventId: string): AgentEvent[] {
  const reachable = new Set([eventId]);
  const result: AgentEvent[] = [];
  for (const candidate of timeline) {
    if (candidate.id === eventId) continue;
    if (candidate.parentEventIds.some(id => reachable.has(id))) {
      reachable.add(candidate.id);
      result.push(candidate);
    }
  }
  return result;
}
