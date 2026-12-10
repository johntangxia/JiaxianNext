import { CHANNEL_AGENTS, type ChannelAgent } from './roster';

export interface PostStat {
  id: number;
  title: string;
  author: string;
  type: string;
  views: number;
  likes: number;
  replies: number;
  publishedAt: string;
}

export interface ChannelStat {
  label: string;
  posts: number;
  views: number;
  likes: number;
  replies: number;
  early: { posts: number; views: number };
  late: { posts: number; views: number };
  viewChangePct: number;
  lateSilentDays: number;
  topPosts: PostStat[];
  lateTopPosts: PostStat[];
  latest: PostStat;
  kol: { name: string; points: number; segment: string } | null;
}

export interface SandboxDataset {
  asOf: string;
  source: string;
  metricNote: string;
  window: { early: [string, string]; late: [string, string] };
  totals: { pv: number; uv: number; contents: number; realStories: number; likes: number; comments: number; employees: number };
  visitFlow: { sessions: number; paths: number; quickExitSessions: number };
  channels: Record<string, ChannelStat>;
  aiLearning: { topics: number; resources: number; topicLabels: string[] };
}

export const DATASET_URL = '/agent-sandbox/channel-stats.json';

let cached: Promise<SandboxDataset> | null = null;

export function loadSandboxDataset(fetcher: typeof fetch = fetch): Promise<SandboxDataset> {
  if (!cached) {
    cached = fetcher(DATASET_URL)
      .then(response => {
        if (!response.ok) throw new Error(`沙盘数据加载失败（${response.status}）`);
        return response.json() as Promise<SandboxDataset>;
      })
      .catch(error => {
        cached = null;
        throw error;
      });
  }
  return cached;
}

export interface S1Cast {
  /** 告警频道：窗口浏览量降幅最大 */
  alert: ChannelAgent;
  /** 同片区同样下滑的频道（由告警频道主动咨询，不在小稼初始派单内） */
  peer: ChannelAgent;
  /** 浏览量增幅最大的频道（疑似承接读者） */
  riser: ChannelAgent;
}

function agentById(id: string): ChannelAgent {
  const agent = CHANNEL_AGENTS.find(item => item.id === id);
  if (!agent) throw new Error(`未知频道 Agent：${id}`);
  return agent;
}

/** 按真实数据挑选 S1 联合诊断的参与者。 */
export function selectS1Cast(data: SandboxDataset): S1Cast {
  const ranked = Object.entries(data.channels)
    .filter(([id]) => CHANNEL_AGENTS.some(agent => agent.id === id))
    .sort((a, b) => a[1].viewChangePct - b[1].viewChangePct);
  if (ranked.length < 3) throw new Error('沙盘数据不足 3 个频道');
  const alert = agentById(ranked[0]![0]);
  const peerEntry = ranked.slice(1).find(([id]) => agentById(id).district === alert.district) ?? ranked[1]!;
  const peer = agentById(peerEntry[0]);
  const riserEntry = [...ranked].reverse().find(([id]) => agentById(id).district !== alert.district && id !== peer.id)!;
  const riser = agentById(riserEntry[0]);
  return { alert, peer, riser };
}

export function formatNumber(value: number): string {
  return value.toLocaleString('zh-CN');
}

export function formatPct(value: number): string {
  const sign = value > 0 ? '+' : '';
  return `${sign}${value.toFixed(1)}%`;
}

export function shortTitle(title: string, max = 22): string {
  return title.length > max ? `${title.slice(0, max)}…` : title;
}

export function postHref(post: PostStat): string {
  return `/community/contents/${post.id}`;
}

/** 晨报用：上升 / 下降最多的频道 */
export function rankChannels(data: SandboxDataset): { rising: string[]; falling: string[] } {
  const ranked = Object.entries(data.channels).sort((a, b) => b[1].viewChangePct - a[1].viewChangePct);
  return {
    rising: ranked.slice(0, 3).map(([id]) => id),
    falling: ranked.slice(-3).reverse().map(([id]) => id),
  };
}
