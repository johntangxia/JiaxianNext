import type { ChannelStat, SandboxDataset } from '../agents/sandboxData';

function stat(label: string, earlyViews: number, lateViews: number, earlyPosts = 16, latePosts = 12): ChannelStat {
  const post = { id: 1, title: `${label}高热实战帖：万卡集群通信拓扑复盘`, author: '陈志远', type: 'ARTICLE', views: 300, likes: 20, replies: 8, publishedAt: '2026-12-05' };
  return {
    label,
    posts: earlyPosts + latePosts,
    views: earlyViews + lateViews,
    likes: 100,
    replies: 40,
    early: { posts: earlyPosts, views: earlyViews },
    late: { posts: latePosts, views: lateViews },
    viewChangePct: ((lateViews - earlyViews) / earlyViews) * 100,
    lateSilentDays: lateViews < earlyViews ? 1 : 0,
    topPosts: [post],
    lateTopPosts: [post],
    latest: post,
    kol: null,
  };
}

/** 测试用沙盘数据：2012 跌幅最大、知识产权同片区、计算涨幅最大。 */
export function sandboxFixture(): SandboxDataset {
  return {
    asOf: '2026-12-07',
    source: 'OpenGauss',
    metricNote: '窗口浏览量 = 窗口内发布帖子的累计浏览量（pv_log），两窗口等长',
    window: { early: ['2026-11-30', '2026-12-03'], late: ['2026-12-04', '2026-12-07'] },
    totals: { pv: 115147, uv: 1178, contents: 1616, realStories: 660, likes: 32866, comments: 10822, employees: 1181 },
    visitFlow: { sessions: 100, paths: 10, quickExitSessions: 5 },
    channels: {
      'lab-2012': stat('2012', 1792, 1154, 16, 10),
      ip: stat('知识产权', 1834, 1236, 16, 11),
      delivery: stat('交付服务', 1914, 1296),
      wireless: stat('无线', 1526, 1818, 14, 16),
      compute: stat('计算', 1502, 2028, 13, 17),
    },
    aiLearning: { topics: 3, resources: 10, topicLabels: ['大模型'] },
  };
}

export function mockDatasetFetch(): typeof fetch {
  return (async () => ({ ok: true, status: 200, json: async () => sandboxFixture() })) as unknown as typeof fetch;
}
