#!/usr/bin/env python3
"""
In-place update for the 800 baseline simulated employees & their PERSONAL accounts in OpenGauss:
- Exact 1/3 two-character names (~267) and 2/3 three-character names (~533)
- High-diversity modern Chinese names with very low character repetition
- Excludes clichéd repetitive characters (伟/芳/娜/敏/静/强/磊/艳/勇/军/娟/霞/刚/桂英)
- Preserves all 367 real experts, 293 real orgs, 660 real posts, and all foreign keys/metrics untouched
"""
import json
import subprocess
import tempfile
from collections import Counter
from pathlib import Path

SURNAMES = [
    "林", "陈", "许", "周", "沈", "陆", "苏", "顾", "叶", "程",
    "唐", "谢", "韩", "邓", "彭", "曾", "肖", "田", "董", "袁",
    "潘", "蒋", "蔡", "余", "杜", "魏", "吕", "丁", "任", "姚",
    "卢", "姜", "崔", "钟", "谭", "汪", "范", "金", "石", "廖",
    "贾", "夏", "韦", "付", "方", "白", "邹", "孟", "熊", "秦",
    "邱", "江", "尹", "薛", "闫", "段", "雷", "侯", "龙", "史",
    "陶", "黎", "贺", "毛", "郝", "龚", "邵", "万", "钱", "严",
    "覃", "武", "戴", "莫", "孔", "向", "汤", "温", "康", "易",
    "乔", "赖", "文", "施", "洪", "樊", "殷", "颜", "毕", "安",
    "柳", "齐", "倪", "庄", "聂", "章", "鲁", "岳", "辛", "柯",
    "季", "郁", "纪", "舒", "左", "涂", "霍", "柴", "裴", "童",
    "张", "王", "李", "刘", "杨", "黄", "赵", "吴", "徐", "孙",
]

# 150 distinct modern single-char given names (no 伟/芳/娜/敏/静/强/磊/艳/勇/军/娟/霞/刚)
SINGLE_GIVEN = list(dict.fromkeys([
    "哲", "衡", "朗", "琛", "宁", "远", "然", "航", "澈", "舟",
    "川", "岚", "汐", "禾", "言", "谦", "辞", "畅", "悦", "瑶",
    "琳", "萱", "桐", "泽", "霖", "睿", "骁", "峻", "晖", "曜",
    "昕", "昭", "璟", "珩", "瑜", "瑾", "澜", "澄", "洵", "洲",
    "杉", "柏", "森", "枫", "越", "驰", "屹", "峥", "嵘", "岳",
    "嵩", "峰", "恺", "恒", "惇", "恬", "恂", "忱", "恪", "斐",
    "彬", "彰", "彦", "修", "焕", "煜", "烨", "炫", "炯", "灿",
    "灼", "燃", "煦", "熹", "炜", "琰", "琪", "瑛", "瑞", "璇",
    "璐", "璞", "瓒", "皓", "皑", "皖", "盈", "盛", "盟", "瞻",
    "矩", "研", "砚", "硕", "磐", "祥", "祺", "祯", "禹", "秋",
    "程", "穆", "穗", "竹", "笙", "策", "简", "筠", "箫", "素",
    "舒", "良", "艺", "芃", "芊", "若", "茗", "荣", "萌", "菲",
    "菁", "蔚", "蓝", "蕴", "蕾", "观", "誉", "谨", "诺", "诚",
    "赫", "跃", "轩", "辉", "辰", "达", "迈", "迅", "迎", "迪",
    "逸", "道", "遥", "翎", "羽", "翊", "翔", "翰", "闻", "声",
    "书", "仪", "禾", "墨", "弦", "清", "沐", "知", "锦", "熙",
]))

# Distinct first & second chars for 3-character names (~105 x ~115 = 12,000+ combinations)
FIRST_CHAR = list(dict.fromkeys([
    "明", "思", "景", "清", "知", "致", "子", "书", "文", "博",
    "承", "怀", "星", "沐", "砚", "鸿", "嘉", "舒", "启", "浩",
    "宁", "语", "诗", "若", "雨", "志", "晓", "柏", "晨", "天",
    "铭", "安", "泽", "宇", "欣", "梓", "佳", "一", "俊", "云",
    "逸", "修", "彦", "朗", "熙", "瑞", "锦", "盛", "恒", "维",
    "正", "元", "仲", "季", "允", "亦", "可", "乐", "卓", "向",
    "和", "品", "哲", "善", "圣", "培", "境", "奕", "奇", "好",
    "妙", "姿", "婉", "婧", "婕", "嫣", "守", "宏", "定", "宜",
    "宣", "展", "崇", "峻", "川", "帆", "希", "广", "庆", "康",
    "建", "开", "弘", "引", "归", "彩", "彬", "律", "德", "念",
    "怀", "悠", "慕", "敬", "新", "旭", "时", "晋", "晓", "智",
]))

SECOND_CHAR = list(dict.fromkeys([
    "渊", "朗", "川", "衡", "远", "谦", "安", "仪", "言", "宁",
    "辰", "瑾", "宇", "泽", "辞", "轩", "木", "月", "白", "航",
    "桐", "涵", "琳", "豪", "晨", "彤", "然", "曦", "佑", "雅",
    "韵", "微", "溪", "禾", "扬", "岚", "澈", "舟", "汐", "瑶",
    "萱", "霖", "睿", "骁", "峻", "晖", "曜", "昕", "昭", "璟",
    "珩", "瑜", "澜", "澄", "洵", "洲", "杉", "枫", "越", "驰",
    "屹", "峥", "岳", "恺", "恒", "恬", "忱", "斐", "彰", "修",
    "焕", "煜", "烨", "煦", "熹", "琰", "琪", "瑛", "瑞", "璇",
    "璐", "皓", "盈", "盛", "砚", "硕", "磐", "祺", "祯", "禹",
    "程", "穆", "穗", "笙", "策", "简", "筠", "箫", "素", "舒",
    "茗", "荣", "菁", "蔚", "蓝", "蕴", "誉", "诺", "诚", "赫",
    "翎", "翊", "翰", "墨", "弦", "青", "松", "竹", "泉", "鸣",
]))

BANNED = set("伟芳娜敏静强磊艳勇军娟霞刚桂")


def gsql_query(sql: str) -> str:
    cmd = [
        "docker", "exec", "jiaxian-opengauss", "bash", "-c",
        f"LD_LIBRARY_PATH=/usr/local/opengauss/lib /usr/local/opengauss/bin/gsql -h 127.0.0.1 -U jiaxian_app -d postgres -W 'Jiaxian@2026' -t -A -c {json.dumps(sql)}",
    ]
    return subprocess.check_output(cmd, text=True).strip()


def gsql_exec_file(sql_path: Path) -> None:
    subprocess.check_call(["docker", "cp", str(sql_path), "jiaxian-opengauss:/tmp/diversify_names.sql"])
    cmd = [
        "docker", "exec", "jiaxian-opengauss", "bash", "-c",
        "LD_LIBRARY_PATH=/usr/local/opengauss/lib /usr/local/opengauss/bin/gsql -v ON_ERROR_STOP=1 -h 127.0.0.1 -U jiaxian_app -d postgres -W 'Jiaxian@2026' -f /tmp/diversify_names.sql",
    ]
    subprocess.check_call(cmd)


def main():
    # Load existing protected names (real experts + demo viewers)
    protected_rows = gsql_query(
        "SELECT name FROM employee WHERE simulation_batch_id IS DISTINCT FROM 'baseline-2026';"
    )
    used_names: set[str] = {line.strip() for line in protected_rows.splitlines() if line.strip()}

    baseline_rows = gsql_query(
        "SELECT id, dept FROM employee WHERE simulation_batch_id = 'baseline-2026' ORDER BY id;"
    )
    baseline_emps: list[tuple[int, str]] = []
    for line in baseline_rows.splitlines():
        if "|" in line:
            eid_s, dept = line.split("|", 1)
            baseline_emps.append((int(eid_s.strip()), dept.strip()))

    print(f"Found {len(baseline_emps)} baseline employees to diversify (preserving {len(used_names)} real/demo names)")

    two_char_count = 0
    three_char_count = 0
    given_char_freq: Counter[str] = Counter()
    emp_new_name: dict[int, tuple[str, str]] = {}

    c2_idx = 0
    c3_idx = 0
    for idx, (eid, dept) in enumerate(baseline_emps):
        want_two = (idx % 3 == 0)
        name = None
        for attempt in range(500):
            s = SURNAMES[(idx * 17 + attempt * 7 + 5) % len(SURNAMES)]
            if want_two:
                g = SINGLE_GIVEN[(c2_idx * 23 + attempt * 11 + 7) % len(SINGLE_GIVEN)]
                cand = s + g
            else:
                ch1 = FIRST_CHAR[(c3_idx * 37 + attempt * 13 + 13) % len(FIRST_CHAR)]
                ch2 = SECOND_CHAR[(c3_idx * 53 + attempt * 19 + 29) % len(SECOND_CHAR)]
                if ch1 == ch2:
                    continue
                cand = s + ch1 + ch2
            if cand in used_names or any(c in BANNED for c in cand[1:]):
                continue
            name = cand
            break
        assert name is not None, f"Failed to pick unique name for emp {eid}"
        used_names.add(name)
        emp_new_name[eid] = (name, dept)
        if len(name) == 2:
            two_char_count += 1
            c2_idx += 1
        else:
            three_char_count += 1
            c3_idx += 1
        for ch in name[1:]:
            given_char_freq[ch] += 1

    # Also find baseline PERSONAL accounts linked to these employees
    acc_rows = gsql_query(
        "SELECT a.id, am.employee_id FROM account a JOIN account_member am ON am.account_id = a.id WHERE a.simulation_batch_id = 'baseline-2026' AND a.type = 'PERSONAL' ORDER BY a.id;"
    )

    sql_lines = ["BEGIN;"]
    for eid, (name, _dept) in emp_new_name.items():
        safe = name.replace("'", "''")
        sql_lines.append(f"UPDATE employee SET name = '{safe}' WHERE id = {eid};")

    acc_updated = 0
    for line in acc_rows.splitlines():
        if "|" in line:
            aid_s, eid_s = line.split("|", 1)
            aid, eid = int(aid_s.strip()), int(eid_s.strip())
            if eid in emp_new_name:
                nm, dept = emp_new_name[eid]
                role = f"{dept or '研发'}工程师"
                full = f"{nm} · {role}".replace("'", "''")
                sql_lines.append(f"UPDATE account SET name = '{full}' WHERE id = {aid};")
                acc_updated += 1
    sql_lines.append("COMMIT;")

    with tempfile.NamedTemporaryFile("w", suffix=".sql", delete=False, encoding="utf-8") as f:
        f.write("\n".join(sql_lines))
        tmp_path = Path(f.name)

    try:
        gsql_exec_file(tmp_path)
    finally:
        tmp_path.unlink(missing_ok=True)

    top5 = given_char_freq.most_common(5)
    print(
        f"DIVERSIFY_OK: total={len(baseline_emps)}, "
        f"2-char={two_char_count} ({two_char_count*100/len(baseline_emps):.1f}%), "
        f"3-char={three_char_count} ({three_char_count*100/len(baseline_emps):.1f}%), "
        f"personal_accounts_updated={acc_updated}"
    )
    print(f"DISTINCT_GIVEN_CHARS={len(given_char_freq)}, TOP5_CHAR_FREQ={top5}")
    print("SAMPLE_15:", [emp_new_name[eid][0] for eid, _ in baseline_emps[:15]])


if __name__ == "__main__":
    main()
