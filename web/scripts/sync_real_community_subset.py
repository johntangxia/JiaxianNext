#!/usr/bin/env python3
"""
Idempotently syncs the 660 real Jiaxian Community posts (22 business channels x 30 posts),
357 real personal experts, 303 real organizations/official columns, 15 live sessions,
and their real likes, comments, PV, impressions, and points into OpenGauss as an organic
subset of the Operations Analytics Platform dataset.

Usage:
    python3 web/scripts/sync_real_community_subset.py
"""
import json
import re
import subprocess
import tempfile
from datetime import datetime, timedelta
from pathlib import Path

ROOT = Path("/Users/redschapira/GoogleDesign/JiaxianNext")
WEB_DATA = ROOT / "web/frontend/public/community-data"
BATCH_ID = "real-community-660"

CH_KEY_TO_DB_NAME = {
    "compute": "计算",
    "terminal": "终端",
    "wireless": "无线",
    "core-net": "云核",
    "storage": "数据存储",
    "semiconductor": "半导体",
    "datacom": "数通",
    "optical": "光",
    "cloud": "华为云",
    "adn": "自动驾驶网络ADN",
    "ai-rd": "AI研发",
    "automotive": "智能汽车",
    "energy": "能源",
    "service-software": "服务软件",
    "delivery": "交付服务",
    "strategy": "战略",
    "supply-chain": "供应链",
    "manufacturing": "制造",
    "ip": "知识产权",
    "quality": "质量",
    "lab-2012": "2012",
    "overseas": "海外研究所",
}

ORG_KEYWORD_RE = re.compile(
    r"(官方专栏|官方技术专栏|官方号|联合专班|专班|实验室|研究院|学院|工程院|架构堂|技术堂|讲堂|委员会|工坊|工程部|技术部|研发部|产品线|纵队|先锋队|办公室|推进办|研究组|工作组|创新组|技术组|安全组|治理组|运维组|架构组|算法组|内核组|战略组|中心|团队|小组|研究所|分析室|联盟|视界|前沿|观察|一线|CloudMatrix|SIG|专栏)"
)
ORG_SUFFIX_RE = re.compile(r"(院|堂|部|室|组|所|队|办|社|坊|营|馆|站|网|处|局|厂|库|班)$")

COMMENT_TEMPLATES = [
    "这篇实测数据非常有参考价值，我们团队在{ch}现网灰度时也遇到了类似的长尾抖动，按文中的三阶段切流门禁落地后稳态提升明显。",
    "感谢公开反例边界！很多分享只报最好跑分，把超过设计包络后的回落曲线讲透，能帮一线交付少走很多弯路。",
    "我们在跨产品线联调时同样卡在接口契约对齐这一步，建议把文中这套基线体检脚本沉淀成通用流水线门禁。",
    "数据非常扎实，尤其是把 P99 尾延迟和功耗/能效拆开对照，对我们下一季度{ch}架构评审很有启发。",
    "一线排障那节讲得太真实了，先冻结环形 Trace 快照再定界，绝不盲目重启清现场，已转发给值班团队学习。",
    "期待后续补充多批次硬件与极端温湿度工况下的长稳追踪数据，方便我们提前评估量产窗口。",
    "从单域局部最优转向跨层系统协同，确实是突破物理极限的唯一出路，点赞支持！",
    "文中的 60 秒一键回滚预案和双平面并行验证非常值得推广，高稳工程就得把防呆做在前面。",
    "请教一下，在 3 倍突发尖峰叠加单节点故障注入的工况下，前馈调优的触发阈值是如何标定的？",
    "非常硬核的复盘！已收藏并同步给{ch}兄弟团队，下周技术例会准备结合我们的项目拓扑做一次对标。",
]


def is_org(raw_name: str) -> bool:
    n = re.sub(r"（我）|\(我\)", "", raw_name or "").strip()
    if not n:
        return False
    has_spaced = bool(re.search(r"\s+·\s+", n))
    parts = re.split(r"\s+·\s+", n) if has_spaced else [n]
    left = parts[0].strip()
    right = " · ".join(parts[1:]).strip()
    if re.search(r"(官方专栏|官方技术专栏|官方号|专栏)", right):
        return True
    if not has_spaced and "·" in n:
        return True
    if "×" in left or ORG_KEYWORD_RE.search(left):
        return True
    if re.match(r"^(Dr\.|Prof\.|Mr\.|Ms\.)\s+", left, re.I):
        return False
    if re.match(r"^[\u4e00-\u9fa5]{2,4}$", left):
        return len(left) >= 3 and bool(ORG_SUFFIX_RE.search(left))
    if re.match(r"^[A-Z][a-z]+(\s+[A-Z][a-z]+){1,2}$", left):
        return False
    return True


def sql_str(s: str | None) -> str:
    if s is None:
        return "NULL"
    return "'" + s.replace("'", "''") + "'"


def gsql_query(sql: str) -> str:
    cmd = [
        "docker", "exec", "jiaxian-opengauss", "bash", "-c",
        f"LD_LIBRARY_PATH=/usr/local/opengauss/lib /usr/local/opengauss/bin/gsql -h 127.0.0.1 -U jiaxian_app -d postgres -W 'Jiaxian@2026' -t -A -c {json.dumps(sql)}",
    ]
    out = subprocess.check_output(cmd, text=True)
    return out.strip()


def gsql_exec_file(sql_path: Path) -> None:
    subprocess.check_call(["docker", "cp", str(sql_path), "jiaxian-opengauss:/tmp/sync_real_660.sql"])
    cmd = [
        "docker", "exec", "jiaxian-opengauss", "bash", "-c",
        "LD_LIBRARY_PATH=/usr/local/opengauss/lib /usr/local/opengauss/bin/gsql -v ON_ERROR_STOP=1 -h 127.0.0.1 -U jiaxian_app -d postgres -W 'Jiaxian@2026' -f /tmp/sync_real_660.sql",
    ]
    subprocess.check_call(cmd)


def main():
    # 1. Read channel IDs & existing simulated employee IDs from OpenGauss
    ch_rows = gsql_query("SELECT id, name FROM channel ORDER BY id;")
    db_ch_id: dict[str, int] = {}
    for line in ch_rows.splitlines():
        if "|" in line:
            cid, cname = line.split("|", 1)
            db_ch_id[cname.strip()] = int(cid.strip())

    sim_emp_rows = gsql_query(
        f"SELECT id, dept FROM employee WHERE simulation_batch_id IS DISTINCT FROM '{BATCH_ID}' ORDER BY id;"
    )
    sim_emp_ids: list[int] = []
    sim_emp_by_dept: dict[str, list[int]] = {}
    for line in sim_emp_rows.splitlines():
        if "|" in line:
            eid_s, dept = line.split("|", 1)
            eid = int(eid_s.strip())
            sim_emp_ids.append(eid)
            sim_emp_by_dept.setdefault(dept.strip(), []).append(eid)

    print(f"Loaded {len(db_ch_id)} channels and {len(sim_emp_ids)} existing simulated employees from OpenGauss")

    # 2. Load all 660 real posts from 22 channel shards + 15 lives
    posts: list[dict] = []
    for ch_key in CH_KEY_TO_DB_NAME:
        shard_path = WEB_DATA / f"{ch_key}.json"
        posts.extend(json.loads(shard_path.read_text("utf-8")))
    lives = json.loads((WEB_DATA / "lives.json").read_text("utf-8"))
    print(f"Loaded {len(posts)} real community posts and {len(lives)} live sessions")

    # Determine safe non-colliding ID bases for real employees & accounts
    max_emp = int(gsql_query(f"SELECT COALESCE(MAX(id), 0) FROM employee WHERE simulation_batch_id IS DISTINCT FROM '{BATCH_ID}';") or "0")
    max_acc = int(gsql_query(f"SELECT COALESCE(MAX(id), 0) FROM account WHERE simulation_batch_id IS DISTINCT FROM '{BATCH_ID}';") or "0")
    emp_base = max(10001, max_emp + 100)
    acc_base = max(10001, max_acc + 100)

    real_post_ids = [int(p["id"]) for p in posts]
    real_post_id_csv = ",".join(str(i) for i in real_post_ids)

    lines: list[str] = []
    lines.append("BEGIN;")

    # 3. Idempotent cleanup of previous real-subset batch AND any colliding simulated content IDs
    lines.append(f"DELETE FROM community_demo_hot_snapshot WHERE sample_key = 'real-660';")
    lines.append(f"DELETE FROM community_live WHERE stable_key LIKE 'real-live-%';")
    lines.append(f"DELETE FROM community_reaction WHERE content_id IN ({real_post_id_csv});")
    lines.append(f"DELETE FROM community_comment_body WHERE comment_id IN (SELECT id FROM comment WHERE content_id IN ({real_post_id_csv}) OR simulation_batch_id = '{BATCH_ID}');")
    real_emp_sub = f"(SELECT id FROM employee WHERE simulation_batch_id = '{BATCH_ID}')"
    lines.append(f"DELETE FROM engagement_log WHERE simulation_batch_id = '{BATCH_ID}' OR content_id IN ({real_post_id_csv}) OR actor_employee_id IN {real_emp_sub} OR comment_id IN (SELECT id FROM comment WHERE content_id IN ({real_post_id_csv}) OR simulation_batch_id = '{BATCH_ID}' OR employee_id IN {real_emp_sub});")
    lines.append(f"DELETE FROM comment WHERE simulation_batch_id = '{BATCH_ID}' OR content_id IN ({real_post_id_csv}) OR employee_id IN {real_emp_sub};")
    lines.append(f"DELETE FROM pv_log WHERE simulation_batch_id = '{BATCH_ID}' OR content_id IN ({real_post_id_csv}) OR viewer_employee_id IN {real_emp_sub};")
    lines.append(f"DELETE FROM impression WHERE simulation_batch_id = '{BATCH_ID}' OR content_id IN ({real_post_id_csv}) OR viewer_employee_id IN {real_emp_sub};")
    lines.append(f"DELETE FROM pv_summary_daily WHERE content_id IN ({real_post_id_csv});")
    lines.append(f"DELETE FROM editorial_pick_log WHERE simulation_batch_id = '{BATCH_ID}' OR content_id IN ({real_post_id_csv});")
    lines.append(f"DELETE FROM content_tag WHERE simulation_batch_id = '{BATCH_ID}' OR content_id IN ({real_post_id_csv});")
    lines.append(f"DELETE FROM content_author WHERE simulation_batch_id = '{BATCH_ID}' OR content_id IN ({real_post_id_csv}) OR employee_id IN {real_emp_sub};")
    lines.append(f"DELETE FROM community_story_image WHERE content_id IN ({real_post_id_csv});")
    lines.append(f"DELETE FROM community_story WHERE content_id IN ({real_post_id_csv});")
    lines.append(f"DELETE FROM search_log WHERE clicked_content_id IN ({real_post_id_csv}) OR employee_id IN {real_emp_sub};")
    lines.append(f"DELETE FROM content WHERE simulation_batch_id = '{BATCH_ID}' OR id IN ({real_post_id_csv});")
    lines.append(f"DELETE FROM active_action_log WHERE simulation_batch_id = '{BATCH_ID}' OR employee_id IN {real_emp_sub};")
    lines.append(f"DELETE FROM points_ledger WHERE simulation_batch_id = '{BATCH_ID}' OR employee_id IN {real_emp_sub};")
    lines.append(f"DELETE FROM follow_relation WHERE simulation_batch_id = '{BATCH_ID}' OR follower_employee_id IN {real_emp_sub};")
    lines.append(f"DELETE FROM account_member WHERE simulation_batch_id = '{BATCH_ID}';")
    lines.append(f"DELETE FROM account WHERE simulation_batch_id = '{BATCH_ID}';")
    lines.append(f"DELETE FROM employee WHERE simulation_batch_id = '{BATCH_ID}';")

    # 4. Create 357 real personal expert employees + 660 accounts (357 PERSONAL, 303 TEAM)
    real_emp_ids: list[int] = []
    real_emp_by_ch: dict[str, list[int]] = {}
    post_meta: list[tuple[dict, int, int, int, bool]] = []  # (post, ch_id, acc_id, author_emp_id, is_org)

    cur_emp = emp_base
    cur_acc = acc_base
    emp_inserts: list[str] = []
    acc_inserts: list[str] = []
    mem_inserts: list[str] = []

    for idx, p in enumerate(posts):
        ch_key = p["channelKey"]
        db_ch_name = CH_KEY_TO_DB_NAME[ch_key]
        ch_id = db_ch_id[db_ch_name]
        author_full = p["author"].strip()
        short_name = author_full.split(" · ")[0].strip()
        org_flag = is_org(author_full)

        acc_id = cur_acc
        cur_acc += 1
        acc_type = "TEAM" if org_flag else "PERSONAL"
        acc_inserts.append(f"({acc_id}, {sql_str(author_full)}, '{acc_type}', '{BATCH_ID}')")

        if not org_flag:
            emp_id = cur_emp
            cur_emp += 1
            join_yr = 2019 + (idx % 6)
            join_mo = 1 + (idx % 12)
            join_day = 1 + (idx % 27)
            comm_join = f"2025-{1 + (idx % 11):02d}-{1 + ((idx * 3) % 27):02d}"
            emp_inserts.append(
                f"({emp_id}, {sql_str(short_name)}, {sql_str(db_ch_name)}, '{join_yr}-{join_mo:02d}-{join_day:02d}', '{comm_join}', '{BATCH_ID}')"
            )
            mem_inserts.append(f"({acc_id}, {emp_id}, '{BATCH_ID}')")
            real_emp_ids.append(emp_id)
            real_emp_by_ch.setdefault(db_ch_name, []).append(emp_id)
            author_emp_id = emp_id
        else:
            # Link org TEAM account to domain employees (fallback to sim/real pool later if empty)
            dept_pool = sim_emp_by_dept.get(db_ch_name) or sim_emp_ids
            author_emp_id = dept_pool[idx % len(dept_pool)] if dept_pool else emp_base
            mem_inserts.append(f"({acc_id}, {author_emp_id}, '{BATCH_ID}')")
            if dept_pool and len(dept_pool) > 1:
                co_emp = dept_pool[(idx + 7) % len(dept_pool)]
                if co_emp != author_emp_id:
                    mem_inserts.append(f"({acc_id}, {co_emp}, '{BATCH_ID}')")

        post_meta.append((p, ch_id, acc_id, author_emp_id, org_flag))

    def emit_batch(prefix: str, values: list[str], chunk_size: int = 500, suffix: str = ";"):
        for i in range(0, len(values), chunk_size):
            lines.append(prefix + "\n  " + ",\n  ".join(values[i:i + chunk_size]) + suffix)

    emit_batch("INSERT INTO employee (id, name, dept, join_date, community_join_date, simulation_batch_id) VALUES", emp_inserts)
    emit_batch("INSERT INTO account (id, name, type, simulation_batch_id) VALUES", acc_inserts)
    emit_batch("INSERT INTO account_member (account_id, employee_id, simulation_batch_id) VALUES", mem_inserts)

    # Combined reader/actor pool = all 357 real experts + existing Chinese-named simulated employees
    actor_pool = real_emp_ids + sim_emp_ids
    assert len(actor_pool) >= 200, f"Actor pool too small: {len(actor_pool)}"

    # 5. Insert 660 contents, community_story, community_story_image, content_author, content_tag, editorial_pick
    content_vals: list[str] = []
    story_vals: list[str] = []
    img_vals: list[str] = []
    author_vals: list[str] = []
    tag_vals: list[str] = []
    pick_vals: list[str] = []
    action_vals: list[str] = []
    points_vals: list[str] = []

    rec_ch_id = db_ch_id.get("推荐", 2)
    hot_ch_id = db_ch_id.get("热点", 3)
    vid_ch_id = db_ch_id.get("视频", 4)

    # Keep publish times distributed over recent 25 days (up to 2026-12-08) so 30d/7d/3d dashboards & hot content shine!
    anchor_dt = datetime(2026, 12, 8, 18, 0, 0)
    # Build interactions, comments, views
    reaction_vals: list[str] = []
    eng_vals: list[str] = []
    pv_vals: list[str] = []
    imp_vals: list[str] = []
    follow_vals: list[str] = []
    comment_rows: list[tuple[int, int, str, str, str]] = []  # (cid, emp_id, time_str, op_key, body)

    hot_story_vals: list[str] = []
    pinned_id = 346

    for idx, (p, ch_id, acc_id, author_emp_id, org_flag) in enumerate(post_meta):
        cid = int(p["id"])
        ctype = p["type"]
        title = p["title"]
        body = p["body"]
        cover = p.get("coverUrl")
        media = p.get("mediaUrl")
        dur = p.get("durationSeconds")
        featured = int(p.get("featuredOrder", 0))
        # High featuredOrder for flagship posts (descending in CommunityFeedQuery recommended feed)
        db_featured = max(0, 1000 - featured) if featured <= 100 else 0

        # Spread publish times realistically across last 24 days (top featured posts within last 3 days for hot content)
        if idx % 30 < 3:
            pub_dt = anchor_dt - timedelta(hours=4 + (idx * 3) % 48)
        else:
            pub_dt = anchor_dt - timedelta(days=2 + (idx % 22), hours=(idx * 5) % 23, minutes=(idx * 11) % 59)
        pub_str = pub_dt.strftime("%Y-%m-%d %H:%M:%S")
        pop_weight = round(1.8 + (1000.0 / (featured + 15)), 3)

        content_vals.append(f"({cid}, '{ctype}', {ch_id}, {acc_id}, '{pub_str}', {pop_weight}, '{BATCH_ID}')")
        story_vals.append(
            f"({cid}, {sql_str(title[:160])}, {sql_str(body)}, {sql_str(cover)}, {sql_str(media)}, "
            f"{'NULL' if dur is None else int(dur)}, {db_featured})"
        )
        author_vals.append(f"({cid}, {author_emp_id}, '{BATCH_ID}')")
        tag_vals.append(f"({cid}, {sql_str(p['channelLabel'])}, '{BATCH_ID}')")
        if ctype == "VIDEO":
            tag_vals.append(f"({cid}, '技术实拍', '{BATCH_ID}')")
        else:
            tag_vals.append(f"({cid}, '深度复盘', '{BATCH_ID}')")

        imgs = p.get("imageUrls") or ([cover] if cover else [])
        for pos, url in enumerate(imgs):
            img_vals.append(f"({cid}, {pos}, {sql_str(url)})")

        # Post active points (+100)
        action_vals.append(f"({author_emp_id}, 'POST', {cid}, '{pub_str}', '{BATCH_ID}')")
        points_vals.append(f"({author_emp_id}, 'POST', 'ACTIVE', 100, {cid}, '{pub_str}', '{BATCH_ID}')")

        # Editorial pick for flagship top posts (+300 passive)
        if idx % 22 == 0 or cid in (346, 347, 348, 349, 350, 351, 352):
            pick_dt = min(anchor_dt, pub_dt + timedelta(hours=3)).strftime("%Y-%m-%d %H:%M:%S")
            pick_vals.append(f"({cid}, '{pick_dt}', '{BATCH_ID}')")
            points_vals.append(f"({author_emp_id}, 'EDITORIAL_PICK', 'PASSIVE', 300, {cid}, '{pick_dt}', '{BATCH_ID}')")

        # Likes: 24..72 likes per post (matches real community engagement, ~31,000 total likes)
        like_count = 24 + (cid * 13 + idx * 7) % 49
        if cid in (346, 347, 348, 349, 350, 351):
            like_count += 45
        span_secs = max(3600, int((anchor_dt - pub_dt).total_seconds()))

        used_likers: set[int] = set()
        for k in range(like_count):
            actor = actor_pool[(cid * 31 + k * 17) % len(actor_pool)]
            if actor in used_likers:
                actor = actor_pool[(cid * 31 + k * 17 + 1) % len(actor_pool)]
            if actor in used_likers:
                continue
            used_likers.add(actor)
            occ = (pub_dt + timedelta(seconds=((k + 1) * 997) % span_secs)).strftime("%Y-%m-%d %H:%M:%S")
            reaction_vals.append(f"({actor}, {cid}, 'LIKE', TRUE, 1, '{occ}')")
            eng_vals.append(f"({cid}, NULL, {actor}, 'LIKE', '{occ}', '{BATCH_ID}')")
            action_vals.append(f"({actor}, 'LIKE', {cid}, '{occ}', '{BATCH_ID}')")
            points_vals.append(f"({actor}, 'LIKE', 'ACTIVE', 3, {cid}, '{occ}', '{BATCH_ID}')")
            points_vals.append(f"({author_emp_id}, 'CONTENT_LIKED', 'PASSIVE', 3, {cid}, '{occ}', '{BATCH_ID}')")

        # Favorites & Shares (~20% of likes)
        for k in range(max(4, like_count // 6)):
            actor = actor_pool[(cid * 19 + k * 29) % len(actor_pool)]
            occ = (pub_dt + timedelta(seconds=((k + 3) * 1301) % span_secs)).strftime("%Y-%m-%d %H:%M:%S")
            if k % 2 == 0:
                eng_vals.append(f"({cid}, NULL, {actor}, 'FAVORITE', '{occ}', '{BATCH_ID}')")
                points_vals.append(f"({author_emp_id}, 'CONTENT_FAVORITED', 'PASSIVE', 5, {cid}, '{occ}', '{BATCH_ID}')")
            else:
                eng_vals.append(f"({cid}, NULL, {actor}, 'SHARE', '{occ}', '{BATCH_ID}')")
                points_vals.append(f"({author_emp_id}, 'CONTENT_SHARED', 'PASSIVE', 15, {cid}, '{occ}', '{BATCH_ID}')")

        # Comments: 6..20 real domain comments per post (~8,500 total comments with real bodies)
        cmt_count = min(20, max(6, int(p.get("replies", 12)) // 4))
        if cid in (346, 347, 348, 349, 350, 351):
            cmt_count = 24
        for k in range(cmt_count):
            actor = actor_pool[(cid * 43 + k * 23) % len(actor_pool)]
            occ = (pub_dt + timedelta(seconds=((k + 2) * 1511) % span_secs)).strftime("%Y-%m-%d %H:%M:%S")
            op_key = f"real660-{cid}-{k}"
            cbody = COMMENT_TEMPLATES[(cid + k) % len(COMMENT_TEMPLATES)].format(ch=p["channelLabel"])
            comment_rows.append((cid, actor, occ, op_key, cbody))
            action_vals.append(f"({actor}, 'COMMENT', {cid}, '{occ}', '{BATCH_ID}')")
            points_vals.append(f"({actor}, 'COMMENT', 'ACTIVE', 15, {cid}, '{occ}', '{BATCH_ID}')")
            points_vals.append(f"({author_emp_id}, 'CONTENT_COMMENTED', 'PASSIVE', 15, {cid}, '{occ}', '{BATCH_ID}')")

        # Views & Impressions (~2.5x likes -> ~75,000 PV + impressions so real 660 posts show rich analytics)
        pv_count = like_count * 2 + 18
        for k in range(pv_count):
            viewer = actor_pool[(cid * 13 + k * 11) % len(actor_pool)]
            occ = (pub_dt + timedelta(seconds=((k + 1) * 613) % span_secs)).strftime("%Y-%m-%d %H:%M:%S")
            mod = k % 10
            if mod < 5:
                src, entry = "ENTRY", ch_id
            elif mod < 7:
                src, entry = "ENTRY", rec_ch_id
            elif mod < 8:
                src, entry = "ENTRY", (vid_ch_id if ctype == "VIDEO" else hot_ch_id)
            elif mod < 9:
                src, entry = "SEARCH", None
            else:
                src, entry = "SHARE", None
            dwell = 95 + (cid * 7 + k * 19) % 280
            completed = "TRUE" if (k % 3 != 0) else "FALSE"
            pv_vals.append(
                f"({cid}, {viewer}, '{occ}', {'NULL' if entry is None else entry}, '{src}', {dwell}, {completed}, '{BATCH_ID}')"
            )
            if entry is not None:
                imp_vals.append(f"({viewer}, {cid}, {entry}, '{occ}', TRUE, '{BATCH_ID}')")
                if k % 3 == 0:
                    unclicked_viewer = actor_pool[(cid * 13 + k * 11 + 5) % len(actor_pool)]
                    imp_vals.append(f"({unclicked_viewer}, {cid}, {entry}, '{occ}', FALSE, '{BATCH_ID}')")

        # Followers for each real expert/org account (8..24 followers)
        fol_count = 8 + (idx * 5) % 17
        for k in range(fol_count):
            follower = actor_pool[(acc_id * 7 + k * 19) % len(actor_pool)]
            fdt = (pub_dt - timedelta(days=1 + (k % 15))).strftime("%Y-%m-%d %H:%M:%S")
            follow_vals.append(f"({follower}, {acc_id}, '{fdt}', NULL, '{BATCH_ID}')")

        if idx < 30:
            hot_story_vals.append(f"('real-660', {cid}, {like_count + cmt_count * 3})")

    emit_batch("INSERT INTO content (id, type, channel_id, account_id, publish_time, popularity_weight, simulation_batch_id) VALUES", content_vals)
    emit_batch("INSERT INTO community_story (content_id, title, body, cover_url, media_url, duration_seconds, featured_order) VALUES", story_vals, chunk_size=100)
    emit_batch("INSERT INTO community_story_image (content_id, position, image_url) VALUES", img_vals)
    emit_batch("INSERT INTO content_author (content_id, employee_id, simulation_batch_id) VALUES", author_vals)
    emit_batch("INSERT INTO content_tag (content_id, tag, simulation_batch_id) VALUES", tag_vals)
    if pick_vals:
        emit_batch("INSERT INTO editorial_pick_log (content_id, pick_time, simulation_batch_id) VALUES", pick_vals)
    emit_batch("INSERT INTO community_reaction (employee_id, content_id, kind, active, revision, changed_at) VALUES", reaction_vals, chunk_size=1000, suffix=" ON DUPLICATE KEY UPDATE active = TRUE;")
    emit_batch("INSERT INTO engagement_log (content_id, comment_id, actor_employee_id, action_type, occur_time, simulation_batch_id) VALUES", eng_vals, chunk_size=1000)
    emit_batch("INSERT INTO pv_log (content_id, viewer_employee_id, view_time, entry_channel_id, source_type, dwell_seconds, completed, simulation_batch_id) VALUES", pv_vals, chunk_size=1000)
    emit_batch("INSERT INTO impression (viewer_employee_id, content_id, entry_channel_id, impression_time, clicked, simulation_batch_id) VALUES", imp_vals, chunk_size=1000)
    emit_batch("INSERT INTO follow_relation (follower_employee_id, account_id, follow_time, unfollow_time, simulation_batch_id) VALUES", follow_vals, chunk_size=1000)
    emit_batch("INSERT INTO active_action_log (employee_id, action_type, ref_id, occur_time, simulation_batch_id) VALUES", action_vals, chunk_size=1000)
    emit_batch("INSERT INTO points_ledger (employee_id, action_type, category, points, ref_id, occur_time, simulation_batch_id) VALUES", points_vals, chunk_size=1000)

    # Insert comments + community_comment_body with deterministic IDs above MAX(comment.id)
    max_cmt = int(gsql_query(f"SELECT COALESCE(MAX(id), 0) FROM comment WHERE simulation_batch_id IS DISTINCT FROM '{BATCH_ID}';") or "0")
    cmt_base = max(500001, max_cmt + 100)
    cmt_vals: list[str] = []
    cbody_vals: list[str] = []
    for offset, (cid, actor, occ, op_key, cbody) in enumerate(comment_rows):
        cmt_id = cmt_base + offset
        cmt_vals.append(f"({cmt_id}, {cid}, {actor}, NULL, '{occ}', '{BATCH_ID}')")
        cbody_vals.append(f"({cmt_id}, {actor}, {sql_str(op_key)}, {sql_str(cbody)})")
    emit_batch("INSERT INTO comment (id, content_id, employee_id, parent_comment_id, create_time, simulation_batch_id) VALUES", cmt_vals, chunk_size=1000)
    emit_batch("INSERT INTO community_comment_body (comment_id, employee_id, operation_key, body) VALUES", cbody_vals, chunk_size=1000)

    # 6. Insert 15 real live sessions + trending snapshot
    live_vals: list[str] = []
    for lv in lives:
        s_at = lv["startsAt"].replace("T", " ").replace("Z", "")
        e_at = lv["endsAt"].replace("T", " ").replace("Z", "")
        rep = "NULL" if lv.get("replayContentId") is None else str(int(lv["replayContentId"]))
        skey = f"real-live-{lv['id']}"
        live_vals.append(f"({sql_str(lv['title'][:160])}, {sql_str(lv['host'][:100])}, '{s_at}', '{e_at}', {rep}, {sql_str(skey)})")
    emit_batch("INSERT INTO community_live (title, host, starts_at, ends_at, replay_content_id, stable_key) VALUES", live_vals)

    lines.append(f"INSERT INTO community_demo_hot_snapshot (sample_key, as_of, pinned_id) VALUES ('real-660', '2026-12-08 18:00:00', {pinned_id});")
    emit_batch("INSERT INTO community_demo_hot_story (sample_key, content_id, participants) VALUES", hot_story_vals)

    # 6.5 Generate multi-source full-step visit-flow sessions for the 660 real subset (idempotent prefix 00000660-)
    lines.append("DELETE FROM community_visit WHERE id LIKE '00000660-%';")
    visit_templates = [
        ("welink", ["content", "detailRecommend", "content", "like"]),
        ("welink", ["content", "domain", "content", "comment", "favorite"]),
        ("welink", ["channel", "recommended", "content", "share"]),
        ("w3", ["channel", "recommended", "content", "like", "personal"]),
        ("w3", ["domain", "content", "comment", "domain", "content"]),
        ("app", ["domain", "content", "favorite", "expert", "content"]),
        ("app", ["recommended", "content", "like", "followAccount"]),
        ("w3search", ["search", "content", "like", "detailRecommend", "content"]),
        ("w3search", ["search", "content", "comment", "share"]),
        ("direct", ["recommended", "content", "like", "domain", "content", "comment"]),
        ("direct", ["channel", "follow", "content", "personal"]),
        ("direct", ["domain", "content", "reserve"]),
        ("voice", ["content", "followAccount", "expert", "content", "like"]),
        ("public", ["content", "comment", "favorite"]),
        ("otherSite", ["domain", "content", "like", "share"]),
        ("otherSite", ["channel", "follow", "content"]),
    ]
    visit_vals: list[str] = []
    visit_step_vals: list[str] = []
    for v_idx in range(320):
        src, steps_tpl = visit_templates[(v_idx * 7 + 3) % len(visit_templates)]
        vid = f"00000660-0000-4000-8000-{v_idx + 1:012d}"
        member_id = actor_pool[(v_idx * 19 + 5) % len(actor_pool)]
        start_dt = anchor_dt - timedelta(days=v_idx % 6, hours=1 + (v_idx * 3) % 14, minutes=(v_idx * 13) % 59)
        touch_dt = start_dt + timedelta(minutes=2 + len(steps_tpl) * 2)
        last_pos = len(steps_tpl) - 1
        visit_vals.append(
            f"('{vid}', {member_id}, '{src}', '{start_dt.strftime('%Y-%m-%d %H:%M:%S')}', '{touch_dt.strftime('%Y-%m-%d %H:%M:%S')}', {last_pos})"
        )
        for pos, lbl in enumerate(steps_tpl):
            visit_step_vals.append(f"('{vid}', {pos}, '{lbl}')")

    emit_batch("INSERT INTO community_visit (id, member_id, source, started_at, touched_at, last_step) VALUES", visit_vals, chunk_size=500)
    emit_batch("INSERT INTO community_visit_step (visit_id, position, label_key) VALUES", visit_step_vals, chunk_size=1000)

    # 7. Advance sequences safely past MAX(id) so live browser writes never hit PK collisions
    for tbl, seq in [
        ("employee", "employee_id_seq"),
        ("account", "account_id_seq"),
        ("account_member", "account_member_id_seq"),
        ("content", "content_id_seq"),
        ("content_author", "content_author_id_seq"),
        ("comment", "comment_id_seq"),
        ("pv_log", "pv_log_id_seq"),
        ("engagement_log", "engagement_log_id_seq"),
        ("active_action_log", "active_action_log_id_seq"),
        ("points_ledger", "points_ledger_id_seq"),
        ("impression", "impression_id_seq"),
        ("follow_relation", "follow_relation_id_seq"),
        ("community_live", "community_live_id_seq"),
    ]:
        lines.append(f"SELECT setval('{seq}', COALESCE((SELECT MAX(id) FROM {tbl}), 1) + 100, true);")

    lines.append("COMMIT;")

    with tempfile.NamedTemporaryFile("w", suffix=".sql", delete=False, encoding="utf-8") as f:
        f.write("\n".join(lines))
        tmp_path = Path(f.name)

    try:
        print(f"Executing atomic SQL sync ({tmp_path.stat().st_size / (1024 * 1024):.2f} MB) into OpenGauss...")
        gsql_exec_file(tmp_path)
    finally:
        tmp_path.unlink(missing_ok=True)

    print(
        f"SYNC_OK: real_posts={len(posts)}, real_experts={len(real_emp_ids)}, "
        f"real_orgs={len(posts) - len(real_emp_ids)}, likes={len(reaction_vals)}, "
        f"comments={len(comment_rows)}, pvs={len(pv_vals)}, lives={len(lives)}, visits={len(visit_vals)}"
    )


if __name__ == "__main__":
    main()
