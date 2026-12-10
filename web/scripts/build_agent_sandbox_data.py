#!/usr/bin/env python3
"""
Builds the offline dataset used by the multi-agent sandbox (/agent-sandbox).

Sources (all already exported from the unified OpenGauss stack):
  - mobile/apps/jiaxian/assets/community_data/<channel>.json  real likes / replies / views per post
  - mobile/apps/jiaxian/assets/community_data/ops_snapshot.json  KPI totals, visit-flow, KOL top 30
  - web/frontend/src/views/community/ai-learning/data/topics.json  AI 学习专题

Output:
  - web/frontend/public/agent-sandbox/channel-stats.json
"""
import json
from datetime import date, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MOBILE_DATA = ROOT / "mobile/apps/jiaxian/assets/community_data"
AI_TOPICS = ROOT / "web/frontend/src/views/community/ai-learning/data/topics.json"
OUT = ROOT / "web/frontend/public/agent-sandbox/channel-stats.json"

# Mobile asset key -> web channel key
KEY_MAP = {
    "devices": "terminal",
    "cloud-core": "core-net",
    "ai-research": "ai-rd",
    "smart-car": "automotive",
    "2012": "lab-2012",
}
LABELS = {
    "compute": "计算", "terminal": "终端", "wireless": "无线", "core-net": "云核", "storage": "存储",
    "semiconductor": "半导体", "datacom": "数通", "optical": "光", "cloud": "华为云", "adn": "ADN",
    "ai-rd": "AI研发", "automotive": "智能汽车", "energy": "能源", "service-software": "服务软件",
    "delivery": "交付服务", "strategy": "战略", "supply-chain": "供应链", "manufacturing": "制造",
    "ip": "知识产权", "quality": "质量", "lab-2012": "2012", "overseas": "海外研究所",
}


def day(value: str) -> date:
    return date.fromisoformat(value[:10])


def post_view(post: dict) -> dict:
    return {
        "id": post["id"],
        "title": post["title"],
        "author": post["author"],
        "type": post.get("type", "ARTICLE"),
        "views": int(post.get("views", 0)),
        "likes": int(post.get("likes", 0)),
        "replies": int(post.get("replies", 0)),
        "publishedAt": post["publishedAt"],
    }


def main() -> None:
    manifest = json.loads((MOBILE_DATA / "manifest.json").read_text("utf-8"))
    snapshot = json.loads((MOBILE_DATA / "ops_snapshot.json").read_text("utf-8"))

    channel_posts: dict[str, list[dict]] = {}
    for mobile_key in manifest["channels"]:
        key = KEY_MAP.get(mobile_key, mobile_key)
        channel_posts[key] = json.loads((MOBILE_DATA / f"{mobile_key}.json").read_text("utf-8"))

    all_days = sorted(day(p["publishedAt"]) for posts in channel_posts.values() for p in posts)
    first, last = all_days[0], all_days[-1]
    span = (last - first).days + 1
    half = span // 2
    # Two equal-length windows ending at the latest publish day: [early_start..early_end] vs [late_start..last]
    late_start = last - timedelta(days=half - 1)
    early_end = late_start - timedelta(days=1)
    early_start = early_end - timedelta(days=half - 1)
    late_days = [late_start + timedelta(days=i) for i in range(half)]

    kol_by_dept: dict[str, dict] = {}
    for kol in snapshot.get("kolTop", []):
        kol_by_dept.setdefault(kol["dept"], kol)

    channels = {}
    for key, posts in channel_posts.items():
        early = [p for p in posts if early_start <= day(p["publishedAt"]) <= early_end]
        late = [p for p in posts if day(p["publishedAt"]) >= late_start]
        views = lambda xs: sum(int(p.get("views", 0)) for p in xs)  # noqa: E731
        early_views, late_views = views(early), views(late)
        change = round((late_views - early_views) / early_views * 100, 1) if early_views else 0.0
        late_post_days = {day(p["publishedAt"]) for p in late}
        silent_days = sum(1 for d in late_days if d not in late_post_days)
        ranked = sorted(posts, key=lambda p: (-int(p.get("views", 0)), -int(p.get("likes", 0))))
        late_ranked = sorted(late, key=lambda p: (-int(p.get("views", 0)), -int(p.get("likes", 0))))
        latest = max(posts, key=lambda p: p["publishedAt"])
        kol = kol_by_dept.get(LABELS.get(key, ""))
        channels[key] = {
            "label": LABELS.get(key, key),
            "posts": len(posts),
            "views": views(posts),
            "likes": sum(int(p.get("likes", 0)) for p in posts),
            "replies": sum(int(p.get("replies", 0)) for p in posts),
            "early": {"posts": len(early), "views": early_views},
            "late": {"posts": len(late), "views": late_views},
            "viewChangePct": change,
            "lateSilentDays": silent_days,
            "topPosts": [post_view(p) for p in ranked[:3]],
            "lateTopPosts": [post_view(p) for p in late_ranked[:3]],
            "latest": post_view(latest),
            "kol": {"name": kol["name"], "points": kol["points"], "segment": kol["segment"]} if kol else None,
        }

    topics = json.loads(AI_TOPICS.read_text("utf-8"))
    ai_learning = {
        "topics": len(topics),
        "resources": len({rid for t in topics for rid in t.get("resourceIds", [])}),
        "topicLabels": [t["label"] for t in topics],
    }

    visits = snapshot["visitFlow"]["visits"]
    total_sessions = sum(v["count"] for v in visits)
    ended_early = sum(v["count"] for v in visits if v["path"][-1] == "end" and len(v["path"]) <= 3)

    data = {
        "asOf": last.isoformat(),
        "source": "OpenGauss 统一快照（帖子真实浏览/点赞/评论）",
        "metricNote": "窗口浏览量 = 窗口内发布帖子的累计浏览量（pv_log），两窗口等长",
        "window": {
            "early": [early_start.isoformat(), early_end.isoformat()],
            "late": [late_start.isoformat(), last.isoformat()],
        },
        "totals": snapshot["totals"],
        "visitFlow": {
            "sessions": total_sessions,
            "paths": len(visits),
            "quickExitSessions": ended_early,
        },
        "channels": channels,
        "aiLearning": ai_learning,
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(data, ensure_ascii=False, indent=1), "utf-8")
    print(f"wrote {OUT} · {len(channels)} channels · window {data['window']}")


if __name__ == "__main__":
    main()
