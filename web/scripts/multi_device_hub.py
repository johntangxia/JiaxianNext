#!/usr/bin/env python3
"""
稼先多智能体沙盘 · 三端真机 1+1 人机结对实时协同中枢（13 剧本数据驱动引擎）：
  - 📡 运营协同（L1–L5，领域 Agent + 本领域运营人员 1+1）
  - 🚀 AI 战略方案（A1–A4，领域 Agent + 邀约技术专家 1+1，4–7 领域大兵团会师）
  - 🔬 专项课题研讨（R1/R3/R4/R5，领域 Agent + 邀约技术专家 1+1）

纯 Python 标准库实现（零依赖），通过 HTTP POST + SSE 毫秒级同步 Mac / iPhone / Android。
支持：1+1 搭档改名、真人在席/Agent 托管代理切换、副驾驶锦囊、真人自由发言、智囊团补位、闭环执行单/研讨纪要卡。
"""
import http.server
import json
import os
import queue
import socket
import socketserver
import subprocess
import sys
import threading
import time
import urllib.parse
import urllib.request
from datetime import datetime, timedelta
from pathlib import Path

_THIS_DIR = str(Path(__file__).resolve().parent)
if _THIS_DIR not in sys.path:
    sys.path.insert(0, _THIS_DIR)

from hub_policy import (  # noqa: E402
    CHANNEL_BY_ID,
    PolicyStore,
    atomic_write_json,
    authorize_action,
    authorize_admin_human,
    compute_contexts,
    compute_manifest,
    is_context_valid_for_account,
    resolve_action_capability,
)
from hub_memory import (  # noqa: E402
    MemoryStore,
    authorize_memory_namespace,
    scope_label_for_namespace,
)
from hub_a2a import A2ARouterStore  # noqa: E402
from hub_security import SecurityAuditStore, compute_payload_hash  # noqa: E402

HOST = os.environ.get("HUB_HOST", "0.0.0.0")
PORT = int(os.environ.get("HUB_PORT", "5192"))
BACKEND_BASE = os.environ.get("JIAXIAN_BACKEND_BASE", "http://127.0.0.1:8081")
SNAPSHOT_PATH = Path(__file__).resolve().parent.parent / "frontend" / "public" / "agent-sandbox" / "channel-stats.json"


def demo_mode_enabled() -> bool:
    return os.environ.get("HUB_DEMO_MODE", "1").strip() not in ("0", "false", "False", "no")

AGENT_NAMES = {
    "xiaojia": "小稼",
    "compute": "计算",
    "storage": "存储",
    "datacom": "数通",
    "optical": "光",
    "wireless": "无线",
    "core-net": "云核",
    "adn": "ADN",
    "cloud": "华为云",
    "ai-rd": "AI研发",
    "ai-learning": "AI学习",
    "terminal": "终端",
    "automotive": "智能汽车",
    "semiconductor": "半导体",
    "trending": "热点",
    "videos": "视频",
    "live": "直播",
    "energy": "能源",
    "manufacturing": "制造",
    "supply-chain": "供应链",
    "quality": "质量",
    "service-software": "服务软件",
    "delivery": "交付服务",
    "strategy": "战略",
    "ip": "知识产权",
    "lab-2012": "2012",
    "overseas": "海外研究所",
}

# 各领域兜底 1+1 真人搭档（实例启动后优先从 hub_policy 417 账号目录实时解析负责人/专家，彻底杜绝重名与脱节）
DEFAULT_OPS_PARTNERS = {
    "xiaojia": "总控运营负责人",
    "compute": "周毅",
    "storage": "吴泊宁",
    "datacom": "宋砚清",
    "optical": "徐明辰",
    "wireless": "吕明晴",
    "core-net": "徐怀瑾",
    "adn": "梁知微",
    "cloud": "顾星河",
    "ai-rd": "陆知行",
    "ai-learning": "叶听澜",
    "terminal": "叶明瑶",
    "automotive": "顾承安",
    "semiconductor": "陈明轩",
    "trending": "苏映雪",
    "videos": "方景明",
    "live": "魏晴川",
    "energy": "方明凡",
    "manufacturing": "韩敬尧",
    "supply-chain": "邓思齐",
    "quality": "谢舒朗",
    "service-software": "董维扬",
    "delivery": "程远山",
    "strategy": "高闻达",
    "ip": "严正卿",
    "lab-2012": "陆承安",
    "overseas": "姜予安",
}

DEFAULT_EXPERT_PARTNERS = {
    "xiaojia": "课题总召集人",
    "compute": "周毅（超节点首席工程师）",
    "storage": "吴泊宁（AI数据湖首席架构师）",
    "datacom": "宋砚清（智算无损网络专家）",
    "optical": "徐明辰（全光互联首席架构师）",
    "wireless": "吕明晴（5G-A通感一体专家）",
    "core-net": "徐怀瑾（智能体核心网架构师）",
    "adn": "梁知微（自智网络算法专家）",
    "cloud": "顾星河（云原生算存架构师）",
    "ai-rd": "何叙白（大模型推理工程专家）",
    "ai-learning": "叶听澜（AI工程化布道师）",
    "terminal": "叶明瑶（端侧AI系统架构师）",
    "automotive": "顾承安（高阶智驾首席科学家）",
    "semiconductor": "沈清和（NPU芯片架构专家）",
    "trending": "苏映雪（技术传播策划）",
    "videos": "方景明（硬核技术制片）",
    "live": "魏晴川（技术沙龙主持）",
    "energy": "方明凡（高密液冷首席专家）",
    "manufacturing": "韩敬尧（智能制造工艺专家）",
    "supply-chain": "邓思齐（全球供应链策略专家）",
    "quality": "谢舒朗（可靠性工程首席）",
    "service-software": "董维扬（软件架构专家）",
    "delivery": "程远山（一线交付首席专家）",
    "strategy": "高闻达（产业战略研究员）",
    "ip": "严正卿（核心专利审查专家）",
    "lab-2012": "陆承安（2012前沿首席研究员）",
    "overseas": "姜予安（海外研究所科学家）",
}

SCENARIO_META = [
    # ── 📡 运营协同（L1–L5：领域 Agent + 运营人员 1+1）──
    {
        "id": "l1",
        "group": "ops",
        "partnerRole": "ops",
        "label": "L1 · 异常诊断",
        "title": "跨频道流量异常联合诊断",
        "desc": "领域 Agent 巡检递锦囊 → 双频道运营人员 1+1 协商互推/搬运 → 小稼仲裁 → VIP 岛审批",
        "iphoneAgent": "semiconductor",
        "androidAgent": "compute",
        "harmonyAgent": "terminal",
        "participants": ["semiconductor", "compute"],
    },
    {
        "id": "l2",
        "group": "ops",
        "partnerRole": "ops",
        "label": "L2 · 全媒接力",
        "title": "全媒爆款接力赛",
        "desc": "热点运营+Agent 先手报苗头 → 计算运营+Agent 二选一供稿 → 接力回热点打包上线",
        "iphoneAgent": "compute",
        "androidAgent": "trending",
        "harmonyAgent": "terminal",
        "participants": ["compute", "trending"],
    },
    {
        "id": "l3",
        "group": "ops",
        "partnerRole": "ops",
        "label": "L3 · 合规熔断",
        "title": "知识产权与合规红蓝熔断",
        "desc": "Mac 拉响安全熔断 → 知识产权运营+Agent 二选一脱敏/拦截 → 半导体运营修订放行",
        "iphoneAgent": "semiconductor",
        "androidAgent": "ip",
        "harmonyAgent": "terminal",
        "participants": ["semiconductor", "ip"],
    },
    {
        "id": "l4",
        "group": "ops",
        "partnerRole": "ops",
        "label": "L4 · 双端辩论",
        "title": "跨界运营选题圆桌辩论",
        "desc": "Mac 抛车端大模型专题 → 智驾与能源运营+Agent 隔空辩论 → 小稼收敛联合专题",
        "iphoneAgent": "automotive",
        "androidAgent": "energy",
        "harmonyAgent": "terminal",
        "participants": ["automotive", "energy"],
    },
    {
        "id": "l5",
        "group": "ops",
        "partnerRole": "ops",
        "label": "L5 · 伯乐护航",
        "title": "潜力专家伯乐发掘与授勋",
        "desc": "交付运营+Agent 先手举荐一线好文 → 质量运营+Agent 核验 → VIP 岛授勋加权",
        "iphoneAgent": "delivery",
        "androidAgent": "quality",
        "harmonyAgent": "terminal",
        "participants": ["delivery", "quality"],
    },
    # ── 🚀 AI 战略方案（A1–A4：领域 Agent + 邀约技术专家 1+1，4–7 域大兵团会师）──
    {
        "id": "a1",
        "group": "strategy",
        "partnerRole": "expert",
        "label": "A1 · AI DC",
        "title": "AI DC 智算中心 7 领域联合攻关",
        "desc": "计算/存储/数通/光/半导体/能源/2012 七域会师：光×能源专家 1+1 真机主辩，其余五域智囊补位",
        "iphoneAgent": "optical",
        "androidAgent": "energy",
        "harmonyAgent": "compute",
        "participants": ["compute", "storage", "datacom", "optical", "semiconductor", "energy", "lab-2012"],
    },
    {
        "id": "a2",
        "group": "strategy",
        "partnerRole": "expert",
        "label": "A2 · AI Phone",
        "title": "AI Phone 端侧智能 4 领域突破",
        "desc": "终端/半导体/2012/计算四域协同：终端×半导体专家 1+1 攻克 5W 功耗与端侧多模态瓶颈",
        "iphoneAgent": "terminal",
        "androidAgent": "semiconductor",
        "harmonyAgent": "lab-2012",
        "participants": ["terminal", "semiconductor", "lab-2012", "compute"],
    },
    {
        "id": "a3",
        "group": "strategy",
        "partnerRole": "expert",
        "label": "A3 · AI 智能体网络",
        "title": "AI 智能体网络 7 领域架构研讨",
        "desc": "无线/云核/半导体/终端/智能汽车/计算/2012 七域协同：终端×无线专家 1+1 定义 Agent-to-Agent 网络",
        "iphoneAgent": "terminal",
        "androidAgent": "wireless",
        "harmonyAgent": "semiconductor",
        "participants": ["wireless", "core-net", "semiconductor", "terminal", "automotive", "compute", "lab-2012"],
    },
    {
        "id": "a4",
        "group": "strategy",
        "partnerRole": "expert",
        "label": "A4 · AI 智能驾驶",
        "title": "AI 智能驾驶 6 领域车网云协同",
        "desc": "智能汽车/无线/云核/计算/半导体/2012 六域协同：智驾×云核专家 1+1 攻克 L3/L4 极端长尾接管",
        "iphoneAgent": "automotive",
        "androidAgent": "core-net",
        "harmonyAgent": "compute",
        "participants": ["automotive", "wireless", "core-net", "compute", "semiconductor", "lab-2012"],
    },
    # ── 🔬 专项课题研讨（R1/R3/R4/R5：领域 Agent + 邀约技术专家 1+1）──
    {
        "id": "r1",
        "group": "research",
        "partnerRole": "expert",
        "label": "R1 · 算-光破局",
        "title": "超节点算-光互联极限破局",
        "desc": "光×计算专家 1+1 针对十万卡铜缆功耗墙展开 CPO vs OCS 路线深辩",
        "iphoneAgent": "optical",
        "androidAgent": "compute",
        "harmonyAgent": "terminal",
        "participants": ["optical", "compute"],
    },
    {
        "id": "r3",
        "group": "research",
        "partnerRole": "expert",
        "label": "R3 · 全球 48h 转化",
        "title": "全球时区学术突破 48h 工程化",
        "desc": "海外研究所科学家先手发布顶会推理压缩架构 → AI研发专家 1+1 拍板 48h 工程落地形态",
        "iphoneAgent": "overseas",
        "androidAgent": "ai-rd",
        "harmonyAgent": "terminal",
        "participants": ["overseas", "ai-rd"],
    },
    {
        "id": "r4",
        "group": "research",
        "partnerRole": "expert",
        "label": "R4 · 存算听证会",
        "title": "EB 级 AI 数据湖存算路线听证",
        "desc": "存储×华为云专家 1+1 就「全闪极速底座 vs 云原生近存协同」展开质询听证",
        "iphoneAgent": "storage",
        "androidAgent": "cloud",
        "harmonyAgent": "terminal",
        "participants": ["storage", "cloud"],
    },
    {
        "id": "r5",
        "group": "research",
        "partnerRole": "expert",
        "label": "R5 · 通感×端侧",
        "title": "5G-A 通感一体与端侧智能预研",
        "desc": "终端×无线专家 1+1 面向未来 3 年共创低空网联与无感漫游首期 Demo",
        "iphoneAgent": "terminal",
        "androidAgent": "wireless",
        "harmonyAgent": "semiconductor",
        "participants": ["terminal", "wireless"],
    },
]

SCENARIO_BY_ID = {s["id"]: s for s in SCENARIO_META}


def detect_lan_ip() -> str:
    for iface in ("en0", "en1", "en2"):
        try:
            out = subprocess.check_output(["ipconfig", "getifaddr", iface], text=True, stderr=subprocess.DEVNULL).strip()
            if out and not out.startswith("127.") and not out.startswith("198.18."):
                return out
        except Exception:
            pass
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        ip = s.getsockname()[0]
        s.close()
        return ip
    except Exception:
        return "127.0.0.1"


def aname(aid: str) -> str:
    return AGENT_NAMES.get(aid, aid)


def default_partner(aid: str, role_type: str) -> str:
    table = DEFAULT_EXPERT_PARTNERS if role_type == "expert" else DEFAULT_OPS_PARTNERS
    return table.get(aid, f"{aname(aid)}代表")


class MultiDeviceHub:
    def __init__(
        self,
        data_dir: str | None = None,
        start_patrol: bool = True,
        a2a_rate_limits: dict[str, int] | None = None,
        a2a_window_seconds: float = 60.0,
        security_approval_ttl: float = 600.0,
    ) -> None:
        self.lock = threading.Lock()
        self.policy = PolicyStore(data_dir=data_dir)
        self.memory = MemoryStore(data_dir=self.policy.data_dir)
        self.a2a = A2ARouterStore(
            data_dir=self.policy.data_dir,
            policy=self.policy,
            memory=self.memory,
            rate_limits=a2a_rate_limits,
            window_seconds=a2a_window_seconds,
        )
        self.security = SecurityAuditStore(
            data_dir=self.policy.data_dir,
            approval_ttl_seconds=security_approval_ttl,
        )
        self.pdca_path = os.path.join(self.policy.data_dir, "pdca_state.json")
        self.lan_ip = detect_lan_ip() if start_patrol else "127.0.0.1"
        self.clients: list[tuple[str, queue.Queue]] = []
        self.seq = 0
        self.scenario_id = "l1"
        self.phase = "idle"
        self.flags: dict[str, object] = {}
        self.devices: dict[str, dict] = {
            "mac": {"online": False, "agentId": "xiaojia", "autoPilot": False, "partnerName": "总控运营负责人", "partnerMode": "human"},
            "iphone": {"online": False, "agentId": "semiconductor", "autoPilot": False, "partnerName": self._resolve_partner_name("semiconductor", "ops"), "partnerMode": "human"},
            "android": {"online": False, "agentId": "compute", "autoPilot": False, "partnerName": self._resolve_partner_name("compute", "ops"), "partnerMode": "human"},
            "harmony": {"online": False, "agentId": "terminal", "autoPilot": False, "partnerName": self._resolve_partner_name("terminal", "ops"), "partnerMode": "human"},
        }
        self.messages: list[dict] = []
        self.pdca_loops: list[dict] = []
        self.playbooks: list[dict] = []
        self.active_pdca_id: str | None = None
        self.patrol_config: dict = {
            "mode": "30m",
            "lastRunAt": None,
            "nextRunAt": self._compute_next_run("30m"),
            "runCount": 0,
        }
        self.patrol_suggestions: list[dict] = []
        self._dismissed_keys: set[str] = set()
        self._load_pdca_state()
        self._patrol_thread: threading.Thread | None = None
        if start_patrol:
            self._patrol_thread = threading.Thread(target=self._patrol_worker, daemon=True)
            self._patrol_thread.start()

    def _load_pdca_state(self) -> None:
        if not os.path.exists(self.pdca_path):
            return
        try:
            with open(self.pdca_path, "r", encoding="utf-8") as f:
                saved = json.load(f)
            if isinstance(saved, dict):
                self.pdca_loops = list(saved.get("pdcaLoops") or [])
                self.playbooks = list(saved.get("playbooks") or [])
                self.active_pdca_id = saved.get("activePdcaId")
                if isinstance(saved.get("patrolConfig"), dict):
                    self.patrol_config.update(saved["patrolConfig"])
                self.patrol_suggestions = list(saved.get("patrolSuggestions") or [])
                self._dismissed_keys = set(saved.get("dismissedKeys") or [])
        except Exception:
            pass

    def _save_pdca_state_locked(self) -> None:
        try:
            atomic_write_json(
                self.pdca_path,
                {
                    "activePdcaId": self.active_pdca_id,
                    "pdcaLoops": self.pdca_loops,
                    "playbooks": self.playbooks,
                    "patrolConfig": self.patrol_config,
                    "patrolSuggestions": self.patrol_suggestions,
                    "dismissedKeys": sorted(self._dismissed_keys),
                },
            )
        except Exception:
            pass

    def broadcast_permissions_update(self) -> None:
        with self.lock:
            self._broadcast_locked()

    def broadcast_a2a_update(self) -> None:
        with self.lock:
            self._broadcast_locked()

    def broadcast_security_update(self) -> None:
        with self.lock:
            self._broadcast_locked()

    def append_seminar_message(
        self,
        *,
        channel_id: str,
        expert_name: str,
        topic: str,
        text: str,
    ) -> None:
        """将受邀专家本人确认后的 L2→L1 研讨发言写入研讨室消息流（不触发无关演练真机语音打断）。"""
        with self.lock:
            self._append_msg(
                "mac",
                ["mac"],
                "seminar-expert",
                f"1+1 特邀专家回传 · {aname(channel_id)}",
                f"【{aname(channel_id)} 1+1 特邀专家 · {expert_name}】《{topic}》：{text}",
                override_agent=channel_id,
                sender_mode="human",
                human_name=expert_name,
            )
            self._broadcast_locked()

    def _meta(self) -> dict:
        return SCENARIO_BY_ID.get(self.scenario_id, SCENARIO_META[0])

    def _role_label(self) -> str:
        return "专家" if self._meta()["partnerRole"] == "expert" else "运营"

    def _resolve_partner_name(self, aid: str, role_type: str) -> str:
        """优先从 417 账号目录实时解析本频道负责人 / 首位认证专家姓名，保证与权限系统 100% 同步。"""
        if aid == "xiaojia":
            return default_partner(aid, role_type)
        want_role = f"certified_expert:{aid}" if role_type == "expert" else f"channel_lead:{aid}"
        try:
            for acc in self.policy.accounts.values():
                if want_role in (acc.get("roles") or []):
                    name = str(acc.get("displayName") or "").strip()
                    if name:
                        return name
        except Exception:
            pass
        return default_partner(aid, role_type)

    def _partner_prefix(self, dev: str) -> tuple[str, str]:
        d = self.devices[dev]
        pname = d.get("partnerName") or self._resolve_partner_name(d["agentId"], self._meta()["partnerRole"])
        mode = d.get("partnerMode", "human")
        return pname, mode

    def _phone_targets(self) -> list[str]:
        return ["iphone", "android", "harmony"] if self.devices["harmony"]["online"] else ["iphone", "android"]

    def _all_targets(self) -> list[str]:
        return ["mac"] + self._phone_targets()

    def _sync_default_partners(self) -> None:
        role_type = self._meta()["partnerRole"]
        self.devices["mac"]["partnerName"] = self._resolve_partner_name("xiaojia", role_type)
        self.devices["iphone"]["partnerName"] = self._resolve_partner_name(self.devices["iphone"]["agentId"], role_type)
        self.devices["android"]["partnerName"] = self._resolve_partner_name(self.devices["android"]["agentId"], role_type)
        self.devices["harmony"]["partnerName"] = self._resolve_partner_name(self.devices["harmony"]["agentId"], role_type)

    def _build_summary_card(self) -> dict | None:
        if self.phase != "done":
            return None
        meta = self._meta()
        is_expert = meta["partnerRole"] == "expert"
        ip_ag, an_ag = self.devices["iphone"]["agentId"], self.devices["android"]["agentId"]
        hm_ag = self.devices["harmony"]["agentId"]
        hm_online = bool(self.devices["harmony"]["online"])
        ip_p, ip_m = self._partner_prefix("iphone")
        an_p, an_m = self._partner_prefix("android")
        hm_p, hm_m = self._partner_prefix("harmony")
        partners = [
            {"agentId": ip_ag, "agentName": aname(ip_ag), "humanName": ip_p, "mode": ip_m, "seat": "iPhone 主席"},
            {"agentId": an_ag, "agentName": aname(an_ag), "humanName": an_p, "mode": an_m, "seat": "Android 主席"},
        ]
        seated_ids = {ip_ag, an_ag}
        if hm_online and hm_ag not in seated_ids:
            partners.append(
                {"agentId": hm_ag, "agentName": aname(hm_ag), "humanName": hm_p, "mode": hm_m, "seat": "HarmonyOS 主席"}
            )
            seated_ids.add(hm_ag)
        seat_count = len(partners)
        for aid in meta["participants"]:
            if aid not in seated_ids:
                partners.append({
                    "agentId": aid,
                    "agentName": aname(aid),
                    "humanName": self._resolve_partner_name(aid, meta["partnerRole"]),
                    "mode": "agent",
                    "seat": "智囊团协研",
                })
        choice = str(self.flags.get("choice") or "标准共识路线")
        decision = self.flags.get("decision") or "approved"
        human_notes = [m["text"] for m in self.messages if m.get("kind") == "human-note"]
        consensus = (
            "方案已暂缓驳回，各方保留研讨意见并回岗值守。"
            if decision == "rejected"
            else f"经「{meta['title']}」1+1 跨领域协同达成共识（关键路线：{choice}），已获 VIP 岛批准立项执行。"
        )
        actions = [
            f"{aname(ip_ag)}（{ip_p} + {aname(ip_ag)} Agent）：落实主责方案输出与社区专题回流",
            f"{aname(an_ag)}（{an_p} + {aname(an_ag)} Agent）：完成跨领域协同接口与联动上线",
        ]
        if hm_online and seat_count > 2:
            actions.append(f"{aname(hm_ag)}（{hm_p} + {aname(hm_ag)} Agent）：同步鸿蒙全场景端侧联动与社区专题承接")
        if len(partners) > seat_count:
            advisors = "、".join(p["agentName"] for p in partners[seat_count:])
            actions.append(f"协研智囊团（{advisors}）：同步评审边界条件并归档跨领域参考架构")
        for note in human_notes[-2:]:
            actions.append(f"真人现场批注采纳：{note}")
        return {
            "kind": "research-minutes" if is_expert else "ops-order",
            "title": f"📑 《{meta['title']}》跨领域研讨纪要卡" if is_expert else f"📋 《{meta['title']}》联合运营执行单",
            "scenarioLabel": meta["label"],
            "decision": decision,
            "partners": partners,
            "consensus": consensus,
            "actions": actions,
        }

    def _build_prompts(self) -> dict:
        sc = self.scenario_id
        p = self.phase
        f = self.flags
        meta = self._meta()
        ip_ag = self.devices["iphone"]["agentId"]
        an_ag = self.devices["android"]["agentId"]
        hm_ag = self.devices["harmony"]["agentId"]
        hm_online = bool(self.devices["harmony"]["online"])
        ip_n, an_n, hm_n = aname(ip_ag), aname(an_ag), aname(hm_ag)
        ip_p, _ = self._partner_prefix("iphone")
        an_p, _ = self._partner_prefix("android")
        hm_p, _ = self._partner_prefix("harmony")
        rlabel = self._role_label()

        mac = {"title": "💻 Mac 总控待命", "body": "等待手机端 1+1 搭档操作…", "buttons": []}
        ip = {
            "title": "在岗值守中",
            "body": f"{ip_n} Agent 正陪伴 {rlabel}「{ip_p}」值守，等待协同信号。",
            "copilotTip": f"🤖 {ip_n} Agent 已就绪：随时可为您提供本频道实时数据简报与话术草稿。",
            "notify": False,
            "categoryId": "",
            "buttons": [],
        }
        an = {
            "title": "在岗值守中",
            "body": f"{an_n} Agent 正陪伴 {rlabel}「{an_p}」值守，等待协同信号。",
            "copilotTip": f"🤖 {an_n} Agent 已就绪：随时可为您提供本频道实时数据简报与话术草稿。",
            "notify": False,
            "categoryId": "",
            "buttons": [],
        }
        hm = {
            "title": "在岗值守中",
            "body": f"{hm_n} Agent 正陪伴 {rlabel}「{hm_p}」在鸿蒙端值守，等待协同信号。",
            "copilotTip": f"🤖 {hm_n} Agent（HarmonyOS 席）已就绪：随时可为您提供本频道实时数据简报与跨端协同支持。",
            "notify": False,
            "categoryId": "",
            "buttons": [],
        }

        # ── 若当前存在活跃 PDCA 真机派单，优先向手机端推送 PDCA 签收通知（无需重装 App）──
        active_loop = self._find_pdca(self.active_pdca_id) if self.active_pdca_id else None
        if active_loop and active_loop["stage"] == "do":
            wait_str = (
                f"iPhone（{ip_n}）、Android（{an_n}）与 HarmonyOS（{hm_n}）"
                if hm_online
                else f"iPhone（{ip_n}）与 Android（{an_n}）"
            )
            mac = {
                "title": f"🔄 PDCA 第 {active_loop['cycle']} 轮执行中 · {active_loop['title']}",
                "body": f"来源：{active_loop['sourceLabel']} ｜ 等待 {wait_str} 1+1 签收执行。",
                "buttons": [],
            }
            if not active_loop["iphoneAcked"]:
                ip = {
                    "title": f"🔄 PDCA 行动派单 · {active_loop['title']}",
                    "body": f"{active_loop['planSummary']}（目标：{active_loop['targetHint']}）",
                    "copilotTip": f"🤖 {ip_n} Agent 锦囊：来源「{active_loop['sourceLabel']}」检测到「{active_loop['signal']}」，请运营 1+1 确认签收上线。",
                    "notify": True,
                    "categoryId": "jiaxian_ack",
                    "buttons": [{"id": "ack", "label": "🫡 确认签收执行", "tone": "primary"}],
                }
            else:
                ip["title"], ip["body"] = "✅ 本端已签收 PDCA 执行", "等待其余真机席位签收后自动进入 Check 复盘…"
            if not active_loop["androidAcked"]:
                an = {
                    "title": f"🔄 PDCA 协同派单 · {active_loop['title']}",
                    "body": f"{active_loop['planSummary']}（目标：{active_loop['targetHint']}）",
                    "copilotTip": f"🤖 {an_n} Agent 锦囊：小稼已同步本次跨频道指标基线与推荐位模板，签收后立即上线。",
                    "notify": True,
                    "categoryId": "jiaxian_ack",
                    "buttons": [{"id": "ack", "label": "🫡 确认签收执行", "tone": "primary"}],
                }
            else:
                an["title"], an["body"] = "✅ 本端已签收 PDCA 执行", "等待其余真机席位签收后自动进入 Check 复盘…"
            if hm_online:
                if not active_loop.get("harmonyAcked", False):
                    hm = {
                        "title": f"🔄 PDCA 鸿蒙协同派单 · {active_loop['title']}",
                        "body": f"{active_loop['planSummary']}（目标：{active_loop['targetHint']}）",
                        "copilotTip": f"🤖 {hm_n} Agent 锦囊：已同步鸿蒙端侧联动与社区专题模板，确认签收后即刻生效。",
                        "notify": True,
                        "categoryId": "jiaxian_ack",
                        "buttons": [{"id": "ack", "label": "🫡 确认签收执行", "tone": "primary"}],
                    }
                else:
                    hm["title"], hm["body"] = "✅ 本端已签收 PDCA 执行", "等待其余真机席位签收后自动进入 Check 复盘…"
            return {"mac": mac, "iphone": ip, "android": an, "harmony": hm}

        # ── 通用收尾态：approved / done ──
        if p == "approved":
            wait_str = (
                f"iPhone（{ip_n}·{ip_p}）、Android（{an_n}·{an_p}）与 HarmonyOS（{hm_n}·{hm_p}）"
                if hm_online
                else f"iPhone（{ip_n}·{ip_p}）与 Android（{an_n}·{an_p}）"
            )
            mac = {
                "title": "🚀 VIP 岛已拍板，等待真机 1+1 签收",
                "body": f"指令已推送至 {wait_str}，等待各方签收执行。",
                "buttons": [],
            }
            if not f.get("ip_acked"):
                ip = {
                    "title": f"🚀 VIP 岛已批准 · 请 {rlabel} 签收（{ip_n}）",
                    "body": "联合方案已拍板生效，请确认接收并发送 1+1 执行回执。",
                    "copilotTip": f"🤖 {ip_n} Agent：已为您准备好执行清单，点击签收后我将自动跟踪上线状态。",
                    "notify": True,
                    "categoryId": "jiaxian_ack",
                    "buttons": [{"id": "ack", "label": "🫡 确认签收执行", "tone": "primary"}],
                }
            else:
                ip["title"] = "✅ 本端已签收执行"
                ip["body"] = "等待其余真机席位完成签收…"
            if not f.get("an_acked"):
                an = {
                    "title": f"🚀 VIP 岛已批准 · 请 {rlabel} 签收（{an_n}）",
                    "body": "联合方案已拍板生效，请确认接收并发送 1+1 执行回执。",
                    "copilotTip": f"🤖 {an_n} Agent：协同任务已排入日程，确认后立即向小稼回传回执。",
                    "notify": True,
                    "categoryId": "jiaxian_ack",
                    "buttons": [{"id": "ack", "label": "🫡 确认签收执行", "tone": "primary"}],
                }
            else:
                an["title"] = "✅ 本端已签收执行"
                an["body"] = "等待其余真机席位完成签收…"
            if hm_online:
                if not f.get("hm_acked"):
                    hm = {
                        "title": f"🚀 VIP 岛已批准 · 请 {rlabel} 签收（{hm_n}）",
                        "body": "联合方案已拍板生效，请确认接收并发送鸿蒙端 1+1 执行回执。",
                        "copilotTip": f"🤖 {hm_n} Agent：鸿蒙端侧联动任务已就绪，点击签收后同步回传总控。",
                        "notify": True,
                        "categoryId": "jiaxian_ack",
                        "buttons": [{"id": "ack", "label": "🫡 确认签收执行", "tone": "primary"}],
                    }
                else:
                    hm["title"] = "✅ 本端已签收执行"
                    hm["body"] = "等待其余真机席位完成签收…"
            return {"mac": mac, "iphone": ip, "android": an, "harmony": hm}

        if p == "done":
            rejected = f.get("decision") == "rejected"
            end_title = "⏸️ 方案已暂缓驳回" if rejected else f"✅ {meta['label']} 1+1 协同已闭环！"
            end_body = "已安全退回岗值守，可重新发起或切换其他场景。" if rejected else "Mac 总控台已生成结构化执行单/研讨纪要卡，支持一键复制。"
            mac = {
                "title": end_title,
                "body": end_body,
                "buttons": [{"id": "restart", "label": "🔄 再演练一次", "tone": "primary"}],
            }
            ip["title"], ip["body"] = end_title, end_body
            an["title"], an["body"] = end_title, end_body
            hm["title"], hm["body"] = end_title, end_body
            return {"mac": mac, "iphone": ip, "android": an, "harmony": hm}

        # ══════════════════════════════════════════════════
        # 📡 运营协同（L1–L5：领域 Agent + 运营人员 1+1）
        # ══════════════════════════════════════════════════
        if sc == "l1":
            if p == "idle":
                mac = {
                    "title": "📡 L1 · 跨频道异常联合诊断（运营 1+1）",
                    "body": f"Mac 小稼将向 iPhone（{ip_n}运营·{ip_p}）与 Android（{an_n}运营·{an_p}）同步派发自查单。",
                    "buttons": [{"id": "start", "label": "📡 一键派单给双端运营", "tone": "primary"}],
                }
            elif p == "dispatched":
                mac = {"title": "⏳ 等待双端运营 + Agent 上报自查", "body": f"iPhone：{'已上报' if f.get('ip_checked') else '待上报'} ｜ Android：{'已上报' if f.get('an_checked') else '待上报'}", "buttons": []}
                if not f.get("ip_checked"):
                    ip = {
                        "title": f"📡 收到小稼派单 · {ip_n}自查",
                        "body": f"请运营「{ip_p}」审核 {ip_n} Agent 抓取的近 4 天真实快照并一键上报。",
                        "copilotTip": f"🤖 {ip_n} Agent 锦囊：已自动拉取 OpenGauss 真实浏览与热帖数据，确认无误可直接上报，或补充运营批注。",
                        "notify": True,
                        "categoryId": "jiaxian_l1_check",
                        "buttons": [{"id": "l1_check", "label": f"📊 上报「{ip_n}」真实自查", "tone": "primary"}],
                    }
                else:
                    ip["title"], ip["body"] = "✅ 已上报自查", f"等待 Android（{an_n}运营·{an_p}）完成自查…"
                if not f.get("an_checked"):
                    an = {
                        "title": f"📡 收到小稼派单 · {an_n}自查",
                        "body": f"请运营「{an_p}」审核 {an_n} Agent 抓取的近 4 天真实快照并一键上报。",
                        "copilotTip": f"🤖 {an_n} Agent 锦囊：近 4 天本频道热帖曝光充足，可随时为兄弟频道提供详情页互推位。",
                        "notify": True,
                        "categoryId": "jiaxian_l1_check",
                        "buttons": [{"id": "l1_check", "label": f"📊 上报「{an_n}」真实自查", "tone": "primary"}],
                    }
                else:
                    an["title"], an["body"] = "✅ 已上报自查", f"等待 iPhone（{ip_n}运营·{ip_p}）完成自查…"
                if hm_online:
                    if not f.get("hm_checked"):
                        hm = {
                            "title": f"📡 收到小稼派单 · {hm_n}自查（HarmonyOS）",
                            "body": f"请运营「{hm_p}」审核 {hm_n} Agent 抓取的近 4 天真实快照并一键上报。",
                            "copilotTip": f"🤖 {hm_n} Agent 锦囊：鸿蒙全场景流量数据已对齐，确认无误可直接向小稼上报自查。",
                            "notify": True,
                            "categoryId": "jiaxian_l1_check",
                            "buttons": [{"id": "l1_check", "label": f"📊 上报「{hm_n}」真实自查", "tone": "primary"}],
                        }
                    else:
                        hm["title"], hm["body"] = "✅ 已上报自查", "鸿蒙席自查回执已同步至 Mac 小稼…"
            elif p == "self-checked":
                mac = {"title": "💬 等待 iPhone 运营发起跨频道咨询", "body": f"双机自查完成，等待 iPhone（{ip_n}·{ip_p}）向 Android 发起互推咨询。", "buttons": []}
                ip = {
                    "title": f"💬 发起跨频道互推咨询 → {an_n}",
                    "body": f"向 Android（{an_n}运营·{an_p}）申请热帖详情页互推入口（自动抄送小稼）。",
                    "copilotTip": f"🤖 {ip_n} Agent 锦囊：读完 {an_n} 热帖的用户与我们重合度高达 68%，建议直接申请详情页底部互推卡。",
                    "notify": True,
                    "categoryId": "jiaxian_l1_consult",
                    "buttons": [{"id": "l1_consult", "label": f"💬 向 {an_n} 发起互推咨询", "tone": "primary"}],
                }
                an["title"], an["body"] = "⏳ 等待 iPhone 发起咨询", f"等待 iPhone（{ip_n}·{ip_p}）发来互推请求…"
            elif p == "consulted":
                mac = {"title": "🤝 等待 Android 运营二选一回复", "body": f"iPhone 已咨询 {an_n}，等待 Android 运营「{an_p}」拍板回复。", "buttons": []}
                ip["title"], ip["body"] = "⏳ 等待 Android 回复", f"咨询已抄送小稼，等待 {an_n} 运营「{an_p}」回应…"
                an = {
                    "title": f"🤝 收到 {ip_n} 跨端互推咨询",
                    "body": "请运营拍板二选一（选「提议搬运」将触发小稼仲裁原则）：",
                    "copilotTip": f"🤖 {an_n} Agent 锦囊：社区治理原则要求「原频道首发不跨区搬运」，推荐选「同意互推」；若想演示仲裁机制可选「提议搬运」。",
                    "notify": True,
                    "categoryId": "jiaxian_l1_reply",
                    "buttons": [
                        {"id": "l1_mutual", "label": "🤝 同意详情页互推", "tone": "primary"},
                        {"id": "l1_move", "label": "📦 提议搬运（触发仲裁）", "tone": "warn"},
                    ],
                }
            elif p == "replied":
                mac = {
                    "title": "⚖️ 运营协商完毕，请小稼仲裁并报审",
                    "body": "双方运营已亮明方案，点击生成最终联合运营方案并提交 VIP 岛审批。",
                    "buttons": [{"id": "arbitrate", "label": "⚖️ 小稼仲裁并提交 VIP 岛审批", "tone": "primary"}],
                }
                ip["title"], ip["body"] = "⚖️ 等待 Mac 小稼仲裁", "小稼正在汇总双方运营意见…"
                an["title"], an["body"] = "⚖️ 等待 Mac 小稼仲裁", "小稼正在汇总双方运营意见…"
            elif p == "pending-approval":
                mac = {
                    "title": "🏛️ 等待 VIP 岛人工拍板",
                    "body": "联合方案已上墙 VIP 岛，批准后将实时推送至双端运营手机。",
                    "buttons": [
                        {"id": "approve", "label": "✅ VIP 岛批准执行", "tone": "primary"},
                        {"id": "reject", "label": "✕ 暂缓驳回", "tone": "ghost"},
                    ],
                }
                ip["title"], ip["body"] = "🏛️ 等待 VIP 岛审批", "等待总控运营负责人在 Mac 上拍板…"
                an["title"], an["body"] = "🏛️ 等待 VIP 岛审批", "等待总控运营负责人在 Mac 上拍板…"

        elif sc == "l2":
            if p == "idle":
                mac = {
                    "title": "🔥 L2 · 全媒爆款接力（Android 热点运营先手！）",
                    "body": f"请由 Android（{an_n}运营·{an_p}）率先上报爆款苗头，也可由 Mac 代为启动。",
                    "buttons": [{"id": "start", "label": "🔥 Mac 模拟热点触发（兜底）", "tone": "ghost"}],
                }
                an = {
                    "title": f"🔥 热点 1+1 先手：发现爆款苗头！",
                    "body": f"监测到「超节点推理提速」讨论激增，请运营「{an_p}」一键上报 Mac 小稼！",
                    "copilotTip": f"🤖 {an_n} Agent 锦囊：近 2 小时相关搜索量 +240%，建议立刻联动 {ip_n} 频道借势放大。",
                    "notify": True,
                    "categoryId": "jiaxian_l2_spot",
                    "buttons": [{"id": "l2_spot", "label": "🔥 上报爆款苗头给小稼", "tone": "primary"}],
                }
                ip["title"], ip["body"] = "在岗值守中", f"等待 Android（{an_n}·{an_p}）率先捕获全站爆款信号…"
            elif p == "spotted":
                mac = {
                    "title": f"📡 收到热点运营「{an_p}」爆款上报！",
                    "body": f"立即派单给 iPhone（{ip_n}运营·{ip_p}），请对方调配硬核视频或专家直播。",
                    "buttons": [{"id": "l2_dispatch", "label": f"📡 派单 iPhone（{ip_n}）供稿", "tone": "primary"}],
                }
                an["title"], an["body"] = "✅ 爆款已上报", "等待 Mac 小稼协调计算频道供稿…"
                ip["title"], ip["body"] = "⏳ 热点信号已触达 Mac", "即将收到小稼派单，请准备调配素材…"
            elif p == "dispatched":
                mac = {"title": f"⏳ 等待 iPhone（{ip_n}·{ip_p}）二选一供稿", "body": "已派单给计算运营，等待对方选择供稿形态。", "buttons": []}
                ip = {
                    "title": f"🎬 收到小稼派单 · 请 {ip_n} 运营供稿",
                    "body": "请选择本次全媒爆款接力的主力资源形态：",
                    "copilotTip": f"🤖 {ip_n} Agent 锦囊：本频道刚上线 1 条 3 分钟超节点实测短视频（完播率 82%），也可约周五首席直播。",
                    "notify": True,
                    "categoryId": "jiaxian_l2_supply",
                    "buttons": [
                        {"id": "l2_video", "label": "🎬 授权实测短视频", "tone": "primary"},
                        {"id": "l2_live", "label": "🎙️ 预约专家直播", "tone": "warn"},
                    ],
                }
                an["title"], an["body"] = "⏳ 等待计算运营供稿", f"等待 iPhone（{ip_n}·{ip_p}）回传爆款素材…"
            elif p == "supplied":
                mac = {"title": "🚀 素材已接力回热点，等待打包", "body": f"等待 Android（{an_n}·{an_p}）打包全媒专题并提交 VIP 岛。", "buttons": []}
                ip["title"], ip["body"] = "✅ 供稿已发出", f"等待 Android（{an_n}·{an_p}）打包上线…"
                an = {
                    "title": f"🚀 收到 {ip_n} 硬核供稿！立即打包",
                    "body": f"计算运营已提供「{f.get('choice', '硬核素材')}」，请一键打包全媒专题提交审批。",
                    "copilotTip": f"🤖 {an_n} Agent 锦囊：已自动生成「热榜置顶 + 视频卡 + 社区快讯」三端联动专题模板。",
                    "notify": True,
                    "categoryId": "jiaxian_l2_pack",
                    "buttons": [{"id": "l2_pack", "label": "🚀 打包专题提交审批", "tone": "primary"}],
                }
            elif p == "pending-approval":
                mac = {
                    "title": "🏛️ 全媒爆款专题已打包，请 VIP 岛拍板",
                    "body": f"专题由 {an_n}（{an_p}）× {ip_n}（{ip_p}）联合制作，批准后双机上线。",
                    "buttons": [
                        {"id": "approve", "label": "✅ 批准全媒专题上线", "tone": "primary"},
                        {"id": "reject", "label": "✕ 暂缓发布", "tone": "ghost"},
                    ],
                }
                ip["title"], ip["body"] = "🏛️ 等待 VIP 岛审批", "全媒专题已提交，等待 Mac 拍板…"
                an["title"], an["body"] = "🏛️ 等待 VIP 岛审批", "全媒专题已提交，等待 Mac 拍板…"

        elif sc == "l3":
            if p == "idle":
                mac = {
                    "title": "🛡️ L3 · 知识产权与合规红蓝熔断（运营 1+1）",
                    "body": f"检测到半导体待发技术长文疑似含未公开参数，小稼将立即通知 {an_n} 与 {ip_n} 运营。",
                    "buttons": [{"id": "start", "label": "🚨 拉响合规红蓝熔断预警", "tone": "warn"}],
                }
            elif p == "alerted":
                mac = {"title": f"⏳ 等待 Android（{an_n}·{an_p}）核查定性", "body": "已推送风险段落给知识产权运营，等待二选一处置意见。", "buttons": []}
                ip["title"], ip["body"] = "🚨 本频道稿件触发合规预警", f"等待 Android（{an_n}·{an_p}）出具审核意见…"
                an = {
                    "title": "🚨 紧急熔断：请核查半导体疑似敏感段落",
                    "body": "请知识产权运营拍板合规处置建议：",
                    "copilotTip": f"🤖 {an_n} Agent 锦囊：仅第 3 节 2 处具体工艺参数涉密，核心架构思路合规，建议精准脱敏改写以保住好文。",
                    "notify": True,
                    "categoryId": "jiaxian_l3_guard",
                    "buttons": [
                        {"id": "l3_rewrite", "label": "🛡️ 精准脱敏改写（推荐）", "tone": "primary"},
                        {"id": "l3_block", "label": "⛔ 建议拦截下架", "tone": "warn"},
                    ],
                }
            elif p == "guarded":
                mac = {"title": f"⏳ 等待 iPhone（{ip_n}·{ip_p}）确认修订", "body": f"知识产权运营已给出「{f.get('choice')}」，等待半导体运营响应。", "buttons": []}
                ip = {
                    "title": f"✍️ 收到 {an_n} 合规处置意见",
                    "body": f"对方建议「{f.get('choice')}」，请确认脱敏修订并提交复审。",
                    "copilotTip": f"🤖 {ip_n} Agent 锦囊：已自动把 2 处参数替换为行业通用区间表述，可读性无损。",
                    "notify": True,
                    "categoryId": "jiaxian_l3_apply",
                    "buttons": [{"id": "l3_apply", "label": "✍️ 确认脱敏并报审", "tone": "primary"}],
                }
                an["title"], an["body"] = "✅ 审核意见已发出", f"等待 iPhone（{ip_n}·{ip_p}）完成修订…"
            elif p == "pending-approval":
                mac = {
                    "title": "🏛️ 合规修订完成，请 VIP 岛最终放行",
                    "body": "双方运营已达成合规闭环，请决定放行或暂缓。",
                    "buttons": [
                        {"id": "approve", "label": "✅ 放行发布（安全闭环）", "tone": "primary"},
                        {"id": "reject", "label": "⛔ 驳回退修", "tone": "ghost"},
                    ],
                }
                ip["title"], ip["body"] = "🏛️ 等待 VIP 岛放行", "脱敏稿件已提交复审…"
                an["title"], an["body"] = "🏛️ 等待 VIP 岛放行", "等待总控运营最终裁定…"

        elif sc == "l4":
            if p == "idle":
                mac = {
                    "title": "⚔️ L4 · 跨界前沿运营圆桌辩论（运营 1+1）",
                    "body": f"抛出「车端大模型上车，算力与能耗如何取舍？」给 {ip_n}（{ip_p}）与 {an_n}（{an_p}）辩论。",
                    "buttons": [{"id": "start", "label": "🎙️ 抛出辩题开启圆桌", "tone": "primary"}],
                }
            elif p == "opened":
                mac = {"title": f"⏳ 等待 iPhone（{ip_n}·{ip_p}）率先立论", "body": "辩题已发，等待智能汽车运营亮出观点。", "buttons": []}
                ip = {
                    "title": f"⚡ 圆桌辩论 · 请 {ip_n} 运营率先立论",
                    "body": "抛出车端端到端大模型对高算力实时推理的核心诉求！",
                    "copilotTip": f"🤖 {ip_n} Agent 锦囊：本频道近期最热话题正是「端到端智驾时延」，亮出 30ms 响应红线最能引爆讨论。",
                    "notify": True,
                    "categoryId": "jiaxian_l4_pitch",
                    "buttons": [{"id": "l4_pitch", "label": "⚡ 亮出车端算力诉求", "tone": "primary"}],
                }
                an["title"], an["body"] = "⏳ 等待智驾运营立论", f"等待 iPhone（{ip_n}·{ip_p}）先手发言…"
            elif p == "pitched":
                mac = {"title": f"⏳ 等待 Android（{an_n}·{an_p}）反驳回应", "body": "智驾已立论，等待能源运营二选一破局。", "buttons": []}
                ip["title"], ip["body"] = "✅ 观点已亮明", f"等待 Android（{an_n}·{an_p}）回应…"
                an = {
                    "title": f"🔥 接招！{ip_n} 运营向你发起辩论",
                    "body": "面对车端算力能耗暴涨，请能源运营二选一反击：",
                    "copilotTip": f"🤖 {an_n} Agent 锦囊：可结合我们频道的「液冷超充 + 绿色智算中心」热帖，给出更有说服力的能耗解法。",
                    "notify": True,
                    "categoryId": "jiaxian_l4_debate",
                    "buttons": [
                        {"id": "l4_cloud", "label": "❄️ 液冷云端蒸馏优先", "tone": "primary"},
                        {"id": "l4_edge", "label": "⚡ 轻量化端侧优先", "tone": "warn"},
                    ],
                }
            elif p == "debated":
                mac = {
                    "title": "⚖️ 辩论精彩！请小稼收敛共识专题",
                    "body": f"双方已围绕「{f.get('choice')}」完成交锋，点击收敛为联合专题方案。",
                    "buttons": [{"id": "l4_converge", "label": "⚖️ 小稼收敛共识并报审", "tone": "primary"}],
                }
                ip["title"], ip["body"] = "⚖️ 等待小稼收敛共识", "辩论结束，等待 Mac 小稼总结…"
                an["title"], an["body"] = "⚖️ 等待小稼收敛共识", "辩论结束，等待 Mac 小稼总结…"
            elif p == "pending-approval":
                mac = {
                    "title": "🏛️ 联合专题已成稿，请 VIP 岛拍板",
                    "body": "《端云分级智驾 × 液冷协同专题》准备就绪，批准后双频道同步上线。",
                    "buttons": [
                        {"id": "approve", "label": "✅ 批准发布联合专题", "tone": "primary"},
                        {"id": "reject", "label": "✕ 暂缓上线", "tone": "ghost"},
                    ],
                }
                ip["title"], ip["body"] = "🏛️ 等待 VIP 岛审批", "联合专题待拍板…"
                an["title"], an["body"] = "🏛️ 等待 VIP 岛审批", "联合专题待拍板…"

        elif sc == "l5":
            if p == "idle":
                mac = {
                    "title": "🌟 L5 · 潜力专家伯乐护航（iPhone 交付运营先手！）",
                    "body": f"请由 iPhone（{ip_n}运营·{ip_p}）率先举荐一线高赞潜力作者，也可由 Mac 兜底启动。",
                    "buttons": [{"id": "start", "label": "🌟 Mac 模拟交付举荐（兜底）", "tone": "ghost"}],
                }
                ip = {
                    "title": f"🌟 伯乐先手 · 举荐一线潜力作者",
                    "body": f"发现交付一线高赞排障长文，请运营「{ip_p}」一键举荐给 Mac 小稼！",
                    "copilotTip": f"🤖 {ip_n} Agent 锦囊：该作者近 3 篇实战帖收藏率超 18%，具备新锐专家潜质，强烈建议举荐。",
                    "notify": True,
                    "categoryId": "jiaxian_l5_nom",
                    "buttons": [{"id": "l5_nominate", "label": "🌟 举荐一线潜力作者", "tone": "primary"}],
                }
                an["title"], an["body"] = "在岗值守中", f"等待 iPhone（{ip_n}·{ip_p}）发起伯乐举荐…"
            elif p == "nominated":
                mac = {
                    "title": f"🌟 收到交付运营「{ip_p}」伯乐举荐！",
                    "body": f"立即派单 Android（{an_n}运营·{an_p}）对候选作者的技术准确度与脱敏合规做复核。",
                    "buttons": [{"id": "l5_assign", "label": f"🔍 派单 {an_n} 运营复核", "tone": "primary"}],
                }
                ip["title"], ip["body"] = "✅ 举荐已上报", f"等待 Mac 派单 {an_n} 复核…"
                an["title"], an["body"] = "⏳ 即将收到复核派单", "准备承接伯乐候选作者核验…"
            elif p == "auditing":
                mac = {"title": f"⏳ 等待 Android（{an_n}·{an_p}）复核定论", "body": "已派单质量运营核验，等待二选一结论。", "buttons": []}
                ip["title"], ip["body"] = "⏳ 等待质量运营核验", f"等待 Android（{an_n}·{an_p}）回传结果…"
                an = {
                    "title": f"🔍 收到伯乐核验派单（来自 {ip_n}）",
                    "body": "请质量运营复核后二选一：",
                    "copilotTip": f"🤖 {an_n} Agent 锦囊：技术链路严谨、无客户敏感局点信息，符合「新锐专家授勋」标准。",
                    "notify": True,
                    "categoryId": "jiaxian_l5_audit",
                    "buttons": [
                        {"id": "l5_pass", "label": "✅ 核验通过 · 建议授勋", "tone": "primary"},
                        {"id": "l5_revise", "label": "📝 退回补充脱敏", "tone": "warn"},
                    ],
                }
            elif p == "pending-approval":
                mac = {
                    "title": "🏛️ 复核结论已回传，请 VIP 岛授勋拍板",
                    "body": f"质量运营结论：「{f.get('choice')}」，请决定是否授勋与首页加权。",
                    "buttons": [
                        {"id": "approve", "label": "🏅 批准授勋并首页加权", "tone": "primary"},
                        {"id": "reject", "label": "✕ 暂缓授勋", "tone": "ghost"},
                    ],
                }
                ip["title"], ip["body"] = "🏛️ 等待 VIP 岛审批", "等待总控运营拍板授勋…"
                an["title"], an["body"] = "🏛️ 等待 VIP 岛审批", "等待总控运营拍板授勋…"

        # ══════════════════════════════════════════════════
        # 🚀 AI 战略方案（A1–A4）& 🔬 专项课题（R1/R3/R4/R5）
        #    统一 1+1 专家研讨状态机（邀约入场 → 路线博弈 → 智囊补位 → 纪要立项）
        # ══════════════════════════════════════════════════
        elif sc in ("a1", "a2", "a3", "a4", "r1", "r3", "r4", "r5"):
            cfg = RESEARCH_SCRIPTS[sc]
            is_reverse_ip = sc in ("a2", "r3")  # iPhone 专家率先发起课题
            if p == "idle":
                if is_reverse_ip:
                    mac = {
                        "title": f"🎓 {meta['label']} · {meta['title']}（专家 1+1）",
                        "body": f"由 iPhone（{ip_n}专家·{ip_p}）率先发起课题提案，也可由 Mac 召集启动。",
                        "buttons": [{"id": "start", "label": "📣 Mac 召集课题研讨（兜底）", "tone": "ghost"}],
                    }
                    ip = {
                        "title": cfg["ip_init_title"],
                        "body": cfg["ip_init_body"].format(ip_p=ip_p, an_n=an_n),
                        "copilotTip": cfg["ip_init_tip"],
                        "notify": True,
                        "categoryId": "jiaxian_invite",
                        "buttons": [{"id": "rs_pitch", "label": cfg["ip_init_btn"], "tone": "primary"}],
                    }
                    an["title"], an["body"] = "⏳ 课题预热中", f"等待 {ip_n} 专家「{ip_p}」发起课题提案…"
                else:
                    mac = {
                        "title": f"🎓 {meta['label']} · {meta['title']}（{len(meta['participants'])} 域 1+1）",
                        "body": f"小稼将通知各领域 Agent 定向邀约专家入场（主辩：iPhone {ip_n}·{ip_p} × Android {an_n}·{an_p}）。",
                        "buttons": [{"id": "start", "label": f"📣 定向邀约 {len(meta['participants'])} 域专家入场", "tone": "primary"}],
                    }
            elif p == "invited":
                mac = {
                    "title": "📨 领域 Agent 已发出专家邀约",
                    "body": f"iPhone（{ip_p}）：{'已入场' if f.get('ip_joined') else '待应邀'} ｜ Android（{an_p}）：{'已入场' if f.get('an_joined') else '待应邀'}",
                    "buttons": [],
                }
                if not f.get("ip_joined"):
                    ip = {
                        "title": f"📨 {ip_n} Agent 邀请您参加【{meta['label']}】",
                        "body": f"已为专家「{ip_p}」备好本领域预研简报，请选择入场方式：",
                        "copilotTip": cfg["ip_invite_tip"],
                        "notify": True,
                        "categoryId": "jiaxian_invite",
                        "buttons": [
                            {"id": "rs_join_human", "label": "🙋 专家亲临 · 1+1 入场", "tone": "primary"},
                            {"id": "rs_join_agent", "label": "🤖 忙碌 · Agent 先代参", "tone": "ghost"},
                        ],
                    }
                else:
                    ip["title"], ip["body"] = "✅ 本席已入场", f"等待 Android（{an_n}专家·{an_p}）应邀入场…"
                if not f.get("an_joined"):
                    an = {
                        "title": f"📨 {an_n} Agent 邀请您参加【{meta['label']}】",
                        "body": f"已为专家「{an_p}」备好本领域预研简报，请选择入场方式：",
                        "copilotTip": cfg["an_invite_tip"],
                        "notify": True,
                        "categoryId": "jiaxian_invite",
                        "buttons": [
                            {"id": "rs_join_human", "label": "🙋 专家亲临 · 1+1 入场", "tone": "primary"},
                            {"id": "rs_join_agent", "label": "🤖 忙碌 · Agent 先代参", "tone": "ghost"},
                        ],
                    }
                else:
                    an["title"], an["body"] = "✅ 本席已入场", f"等待 iPhone（{ip_n}专家·{ip_p}）应邀入场…"
                if hm_online:
                    if not f.get("hm_joined"):
                        hm = {
                            "title": f"📨 {hm_n} Agent 邀请您参加【{meta['label']}】",
                            "body": f"已为专家「{hm_p}」备好鸿蒙席位预研简报，请选择入场方式：",
                            "copilotTip": f"🤖 {hm_n} Agent 锦囊：已汇总本领域核心约束指标，支持 1+1 亲临或 Agent 代参。",
                            "notify": True,
                            "categoryId": "jiaxian_invite",
                            "buttons": [
                                {"id": "rs_join_human", "label": "🙋 专家亲临 · 1+1 入场", "tone": "primary"},
                                {"id": "rs_join_agent", "label": "🤖 忙碌 · Agent 先代参", "tone": "ghost"},
                            ],
                        }
                    else:
                        hm["title"], hm["body"] = "✅ 鸿蒙席已入场", "已接入研讨室同步协研…"
            elif p == "round1":
                mac = {"title": f"🎯 第一轮：等待 iPhone（{ip_n}·{ip_p}）亮明路线", "body": "双方 1+1 专家已就座，等待 iPhone 主辩率先选定技术路线（也可下方自由发言）。", "buttons": []}
                ip = {
                    "title": cfg["r1_title"],
                    "body": cfg["r1_body"],
                    "copilotTip": cfg["r1_tip"],
                    "notify": True,
                    "categoryId": cfg["r1_cat"],
                    "buttons": [
                        {"id": "rs_opt_a", "label": cfg["r1_a"], "tone": "primary"},
                        {"id": "rs_opt_b", "label": cfg["r1_b"], "tone": "warn"},
                    ],
                }
                an["title"], an["body"] = f"⏳ 聆听 {ip_n} 专家立论", f"等待 iPhone（{ip_n}·{ip_p}）提出首轮技术路线…"
            elif p == "round2":
                mac = {"title": f"⚔️ 第二轮：等待 Android（{an_n}·{an_p}）交锋回应", "body": f"iPhone 已提出「{f.get('r1_label')}」，等待 Android 专家给出跨领域约束与路线取舍。", "buttons": []}
                ip["title"], ip["body"] = "✅ 首轮路线已亮明", f"等待 Android（{an_n}·{an_p}）跨界反诘与回应…"
                an = {
                    "title": cfg["r2_title"],
                    "body": cfg["r2_body"].format(r1_label=f.get("r1_label", "方案")),
                    "copilotTip": cfg["r2_tip"],
                    "notify": True,
                    "categoryId": cfg["r2_cat"],
                    "buttons": [
                        {"id": "rs_resp_a", "label": cfg["r2_a"], "tone": "primary"},
                        {"id": "rs_resp_b", "label": cfg["r2_b"], "tone": "warn"},
                    ],
                }
            elif p == "converging":
                advisors = [aname(a) for a in meta["participants"] if a not in (ip_ag, an_ag)]
                adv_hint = f"（已汇集 {'、'.join(advisors)} 智囊团约束）" if advisors else ""
                mac = {
                    "title": f"⚖️ 研讨收敛 · 生成《{meta['label']} 研讨纪要》",
                    "body": f"双端专家已完成路线交锋{adv_hint}，点击由小稼收敛共识并提交 VIP 岛立项。",
                    "buttons": [{"id": "rs_converge", "label": "📑 生成研讨纪要并报 VIP 岛立项", "tone": "primary"}],
                }
                ip["title"], ip["body"] = "📑 等待小稼收敛研讨纪要", "多域专家观点已汇总，小稼正在起草共识纪要…"
                an["title"], an["body"] = "📑 等待小稼收敛研讨纪要", "多域专家观点已汇总，小稼正在起草共识纪要…"
            elif p == "pending-approval":
                mac = {
                    "title": f"🏛️ 《{meta['title']}》纪要已成稿，请 VIP 岛拍板",
                    "body": f"最终路线：{f.get('choice')}。批准后将推送双方 1+1 专家签收并生成可复制纪要卡。",
                    "buttons": [
                        {"id": "approve", "label": "✅ VIP 岛批准立项", "tone": "primary"},
                        {"id": "reject", "label": "✕ 退回继续研讨", "tone": "ghost"},
                    ],
                }
                ip["title"], ip["body"] = "🏛️ 等待 VIP 岛立项审批", "研讨纪要已提交，等待 Mac 总控拍板…"
                an["title"], an["body"] = "🏛️ 等待 VIP 岛立项审批", "研讨纪要已提交，等待 Mac 总控拍板…"

        return {"mac": mac, "iphone": ip, "android": an, "harmony": hm}

    def snapshot(self) -> dict:
        meta = self._meta()
        return {
            "seq": self.seq,
            "permissionsVersion": self.policy.permissions_version,
            "a2aVersion": self.a2a.version,
            "securityVersion": self.security.version,
            "lanIp": self.lan_ip,
            "scenarioId": self.scenario_id,
            "scenarioGroup": meta["group"],
            "partnerRole": meta["partnerRole"],
            "participants": meta["participants"],
            "scenarios": SCENARIO_META,
            "phase": self.phase,
            "iphoneChecked": bool(self.flags.get("ip_checked")),
            "androidChecked": bool(self.flags.get("an_checked")),
            "harmonyChecked": bool(self.flags.get("hm_checked")),
            "androidChoice": self.flags.get("choice"),
            "decision": self.flags.get("decision"),
            "iphoneAcked": bool(self.flags.get("ip_acked")),
            "androidAcked": bool(self.flags.get("an_acked")),
            "harmonyAcked": bool(self.flags.get("hm_acked")),
            "harmonyJoined": bool(self.flags.get("hm_joined")),
            "devices": {k: dict(v) for k, v in self.devices.items()},
            "prompts": self._build_prompts(),
            "summaryCard": self._build_summary_card(),
            "activePdcaId": self.active_pdca_id,
            "pdcaLoops": list(self.pdca_loops),
            "playbooks": list(self.playbooks),
            "patrolConfig": dict(self.patrol_config),
            "patrolSuggestions": [s for s in self.patrol_suggestions if s.get("status") == "pending"],
            "messages": list(self.messages[-40:]),
        }

    def _compute_next_run(self, mode: str) -> int | None:
        now = datetime.now()
        if mode == "paused":
            return None
        if mode == "5m":
            return int((now + timedelta(minutes=5)).timestamp() * 1000)
        if mode == "daily9":
            nxt = now.replace(hour=9, minute=0, second=0, microsecond=0)
            if nxt <= now:
                nxt = nxt + timedelta(days=1)
            return int(nxt.timestamp() * 1000)
        return int((now + timedelta(minutes=30)).timestamp() * 1000)

    def _patrol_worker(self) -> None:
        time.sleep(1.5)
        try:
            self.run_patrol_scan(force=True)
        except Exception:
            pass
        while True:
            time.sleep(20)
            try:
                with self.lock:
                    mode = self.patrol_config.get("mode", "30m")
                    nxt = self.patrol_config.get("nextRunAt")
                if mode != "paused" and nxt and int(time.time() * 1000) >= int(nxt):
                    self.run_patrol_scan(force=False)
            except Exception:
                pass

    def _fetch_json(self, url: str) -> dict | None:
        try:
            with urllib.request.urlopen(url, timeout=2.2) as resp:
                if resp.status == 200:
                    return json.loads(resp.read().decode("utf-8"))
        except Exception:
            return None
        return None

    def _resolve_agent_by_name(self, name: str, fallback: str = "semiconductor") -> str:
        raw = (name or "").strip()
        for aid, label in AGENT_NAMES.items():
            if aid != "xiaojia" and (raw == label or raw == aid or label in raw or raw in label):
                return aid
        return fallback

    def run_patrol_scan(self, force: bool = False) -> dict:
        now_ms = int(time.time() * 1000)
        candidates: list[dict] = []

        # 规则 1：管理者看板经营诊断（真实后端 API）
        mgmt = self._fetch_json(f"{BACKEND_BASE}/api/management/report?period=MONTH")
        if mgmt and isinstance(mgmt.get("channelRows"), list):
            for row in mgmt["channelRows"]:
                ch = row.get("channel") or {}
                diags = ch.get("diagnoses") or []
                if diags:
                    cname = str(ch.get("name") or "半导体")
                    primary = self._resolve_agent_by_name(cname, "semiconductor")
                    peer = "compute" if primary != "compute" else "trending"
                    cur_pv = float(((ch.get("current") or {}).get("content") or {}).get("pv") or ((ch.get("current") or {}).get("distribution") or {}).get("clicks") or 120)
                    candidates.append({
                        "dedupeKey": f"mgmt-{cname}",
                        "priority": "P0",
                        "sourcePage": "/management",
                        "sourceLabel": "管理者看板",
                        "title": f"{cname}经营诊断紧急修复",
                        "signal": f"「{cname}」触发经营诊断：{diags[0].get('message', '关键指标低于中位数')}（当前浏览 {cur_pv:g}）",
                        "primaryAgent": primary,
                        "peerAgent": peer,
                        "planSummary": f"小稼协调 {aname(primary)}（1+1）与 {aname(peer)}（1+1）开展详情页互推与重点帖补更，3 天内修复指标缺口",
                        "metricLabel": f"{cname} 周期浏览",
                        "baselineValue": round(cur_pv),
                        "targetValue": round(max(cur_pv * 1.15, cur_pv + 10)),
                        "targetHint": "+15.0%",
                    })
                    break

        # 规则 2：KOL 流失预警（真实后端 /api/bloggers/top1000?alert=true API + management expertSummary 兜底）
        kol = self._fetch_json(f"{BACKEND_BASE}/api/bloggers/top1000?alert=true&limit=5")
        if kol and isinstance(kol.get("items"), list) and kol["items"]:
            top_kol = kol["items"][0]
            kname = str(top_kol.get("name") or "核心专家")
            recency = top_kol.get("recencyDays")
            pts = float(top_kol.get("rollingPoints12m") or 120)
            candidates.append({
                "dedupeKey": f"kol-{top_kol.get('employeeId', kname)}",
                "priority": "P0",
                "sourcePage": "/kol",
                "sourceLabel": "KOL 管理",
                "title": f"挽留预警 KOL「{kname}」专项行动",
                "signal": f"核心博主「{kname}」触发流失预警（距上次活跃 {recency if recency is not None else '较久'} 天，近12月积分 {pts:g}），建议定向邀约回归",
                "primaryAgent": "delivery",
                "peerAgent": "trending",
                "planSummary": f"小稼协调领域运营（1+1）与热点频道向「{kname}」发出 1+1 专家课题邀约与定向约稿加权",
                "metricLabel": "预警 KOL 近12月积分",
                "baselineValue": round(pts),
                "targetValue": round(max(pts * 1.2, pts + 30)),
                "targetHint": "+20.0%",
            })
        elif mgmt and isinstance(mgmt.get("expertSummary"), dict) and int(mgmt["expertSummary"].get("alerts") or 0) > 0:
            alert_cnt = int(mgmt["expertSummary"]["alerts"])
            candidates.append({
                "dedupeKey": "kol-alerts-summary",
                "priority": "P0",
                "sourcePage": "/kol",
                "sourceLabel": "KOL 管理",
                "title": f"挽留 {alert_cnt} 名流失预警 KOL 专项行动",
                "signal": f"全站 KOL 监控检测到 {alert_cnt} 名核心博主存在流失预警，建议立即定向约稿或邀约跨领域课题研讨",
                "primaryAgent": "delivery",
                "peerAgent": "trending",
                "planSummary": "小稼协调各领域运营（1+1）向流失预警 KOL 发送 1+1 课题研讨邀请函与首页流量加权",
                "metricLabel": "回归活跃 KOL 数",
                "baselineValue": alert_cnt,
                "targetValue": max(alert_cnt + 2, round(alert_cnt * 1.3)),
                "targetHint": "+30.0%",
            })

        # 规则 3：频道快照环比跌幅扫描（真实本地快照兜底）
        try:
            if SNAPSHOT_PATH.exists():
                snap = json.loads(SNAPSHOT_PATH.read_text(encoding="utf-8"))
                chs = snap.get("channels") or {}
                worst_id, worst_pct, worst_views = None, 999.0, 0
                for cid, st in chs.items():
                    pct = float(st.get("viewChangePct") or 0)
                    if pct < worst_pct and cid in AGENT_NAMES:
                        worst_id, worst_pct, worst_views = cid, pct, int((st.get("late") or {}).get("views") or 800)
                if worst_id and worst_pct < 0:
                    peer = "compute" if worst_id != "compute" else "trending"
                    candidates.append({
                        "dedupeKey": f"ch-drop-{worst_id}",
                        "priority": "P1",
                        "sourcePage": "/channels",
                        "sourceLabel": "频道驾驶舱",
                        "title": f"{aname(worst_id)}频道流量复苏计划",
                        "signal": f"全站巡检发现「{aname(worst_id)}」近 4 天窗口浏览 {worst_views}，环比 {worst_pct:.1f}%，跌幅居全站前列",
                        "primaryAgent": worst_id,
                        "peerAgent": peer,
                        "planSummary": f"小稼协调 {aname(worst_id)}（1+1）自查并在 {aname(peer)} 热帖详情页挂互推入口，目标拉升 +18%",
                        "metricLabel": f"{aname(worst_id)} 窗口 PV",
                        "baselineValue": worst_views,
                        "targetValue": round(worst_views * 1.18),
                        "targetHint": "+18.0%",
                    })
        except Exception:
            pass

        # 规则 4：读者互动漏斗与创作者梯队激活（机会项 P2）
        candidates.append({
            "dedupeKey": "readers-activate-daily",
            "priority": "P2",
            "sourcePage": "/readers",
            "sourceLabel": "读者分析",
            "title": "沉默读者与高潜创作者双轮激活",
            "signal": "部分技术人群呈现「高浏览低评论」特征，适合通过跨领域圆桌辩论 + 48h 实战 Demo 激发互动与二次留存",
            "primaryAgent": "ai-rd",
            "peerAgent": "live",
            "planSummary": "小稼协调 AI研发（1+1）与直播频道策划一场「48h 实战 Demo 拆解连麦」，带动沉默读者评论转发",
            "metricLabel": "互动转化人次",
            "baselineValue": 320,
            "targetValue": 400,
            "targetHint": "+25.0%",
        })

        with self.lock:
            if force:
                self._dismissed_keys.clear()
            active_keys = {f"{l['sourcePage']}-{l['primaryAgent']}" for l in self.pdca_loops if l["stage"] != "closed"}
            existing_keys = {s["dedupeKey"] for s in self.patrol_suggestions if s.get("status") == "pending"}
            for idx, item in enumerate(candidates):
                dk = item["dedupeKey"]
                if dk in self._dismissed_keys or dk in existing_keys:
                    continue
                if f"{item['sourcePage']}-{item['primaryAgent']}" in active_keys:
                    continue
                self.patrol_suggestions.append({
                    **item,
                    "id": f"sug-{now_ms % 100000}-{idx}",
                    "status": "pending",
                    "createdAt": now_ms,
                })
            # 按 P0 -> P1 -> P2 排序
            order = {"P0": 0, "P1": 1, "P2": 2}
            self.patrol_suggestions.sort(key=lambda s: (order.get(s.get("priority", "P2"), 9), -s.get("createdAt", 0)))
            self.patrol_config["lastRunAt"] = now_ms
            self.patrol_config["runCount"] = int(self.patrol_config.get("runCount", 0)) + 1
            self.patrol_config["nextRunAt"] = self._compute_next_run(self.patrol_config.get("mode", "30m"))
            self._save_pdca_state_locked()
            self._broadcast_locked()
            return self.snapshot()

    def _find_pdca(self, loop_id: str | None) -> dict | None:
        if not loop_id:
            return None
        for item in self.pdca_loops:
            if item["id"] == loop_id:
                return item
        return None

    def _broadcast_locked(self) -> None:
        self.seq += 1
        data = json.dumps(self.snapshot(), ensure_ascii=False)
        dead = []
        for idx, (_, q) in enumerate(self.clients):
            try:
                q.put_nowait(data)
            except Exception:
                dead.append(idx)
        for idx in reversed(dead):
            self.clients.pop(idx)

    def _append_msg(
        self,
        from_dev: str,
        to_devs: list[str],
        kind: str,
        topic: str,
        text: str,
        *,
        override_agent: str | None = None,
        sender_mode: str | None = None,
        human_name: str | None = None,
    ) -> None:
        from_agent = override_agent or self.devices[from_dev]["agentId"]
        to_agents = [self.devices[d]["agentId"] for d in to_devs if d in self.devices]
        cc = ["xiaojia"] if "mac" not in to_devs and from_dev != "mac" else []
        if sender_mode is None:
            sender_mode = "agent" if from_dev == "mac" else self.devices[from_dev].get("partnerMode", "human")
        if human_name is None:
            human_name = (
                default_partner(from_agent, self._meta()["partnerRole"])
                if override_agent
                else self.devices[from_dev].get("partnerName", "")
            )
        self.messages.append({
            "id": f"m-{int(time.time() * 1000)}-{len(self.messages)}",
            "ts": int(time.time() * 1000),
            "fromDevice": from_dev,
            "fromAgent": from_agent,
            "toDevices": to_devs,
            "toAgents": to_agents,
            "cc": cc,
            "kind": kind,
            "topic": topic,
            "text": text,
            "senderMode": sender_mode,
            "humanName": human_name,
            "partnerRole": self._meta()["partnerRole"],
        })

    def _emit_council_voices(self, stage: str) -> None:
        """四大 AI 战略方案中，由 Mac 智囊团自动补位其余 2–5 个参研领域的 1+1 专业意见。"""
        cfg = RESEARCH_SCRIPTS.get(self.scenario_id)
        if not cfg:
            return
        voices = cfg.get("council", {}).get(stage, [])
        for aid, text in voices:
            exp = default_partner(aid, "expert")
            self._append_msg(
                "mac",
                self._phone_targets(),
                "council",
                f"智囊补位 · {aname(aid)}",
                f"【{aname(aid)} 1+1 · {exp}】{text}",
                override_agent=aid,
                sender_mode="agent",
                human_name=exp,
            )

    def register(self, device: str, agent_id: str | None) -> queue.Queue:
        q: queue.Queue = queue.Queue()
        with self.lock:
            if device in self.devices:
                self.devices[device]["online"] = True
                if agent_id and agent_id in AGENT_NAMES and self.phase == "idle" and device != "mac":
                    # 仅当用户手动指定且处于初始态时保留，否则跟随当前场景
                    pass
            self.clients.append((device, q))
            self._broadcast_locked()
        return q

    def unregister(self, device: str, q: queue.Queue) -> None:
        with self.lock:
            self.clients = [(d, item) for (d, item) in self.clients if item is not q]
            still_online = any(d == device for (d, _) in self.clients)
            was_online = bool(self.devices.get(device, {}).get("online")) if device in self.devices else False
            if device in self.devices:
                self.devices[device]["online"] = still_online
            # 鸿蒙席位离线时自动重评等待签收状态，防止四端联合签收死锁，且仅广播一次
            if device == "harmony" and was_online and not still_online:
                meta = self._meta()
                if self.phase == "approved" and self.flags.get("ip_acked") and self.flags.get("an_acked"):
                    self.phase = "done"
                    self._append_msg(
                        "mac",
                        self._phone_targets(),
                        "done",
                        "1+1 闭环达成",
                        f"《{meta['title']}》HarmonyOS 席位离线，已按双端签收自动闭环并生成纪要/执行单！",
                    )
                active_loop = self._find_pdca(self.active_pdca_id) if self.active_pdca_id else None
                if active_loop and active_loop["stage"] == "do" and active_loop.get("iphoneAcked") and active_loop.get("androidAcked"):
                    active_loop["stage"] = "check"
                    active_loop["updatedAt"] = int(time.time() * 1000)
                    self.active_pdca_id = None
                    self._append_msg(
                        "mac",
                        self._phone_targets(),
                        "pdca-check-ready",
                        "PDCA 进入 Check",
                        f"《{active_loop['title']}》HarmonyOS 席位离线，已按双端签收自动流转至「Check 指标复盘」阶段。",
                    )
                    self._save_pdca_state_locked()
            self._broadcast_locked()

    def handle_action(self, payload: dict) -> dict:
        action = payload.get("action", "")
        if action == "patrol_run":
            return self.run_patrol_scan(force=True)
        with self.lock:
            if action == "switch_scenario":
                sid = str(payload.get("scenarioId", "l1")).lower()
                if sid in SCENARIO_BY_ID:
                    meta = SCENARIO_BY_ID[sid]
                    self.scenario_id = sid
                    self.phase = "idle"
                    self.flags = {}
                    self.messages = []
                    self.devices["iphone"]["agentId"] = meta["iphoneAgent"]
                    self.devices["android"]["agentId"] = meta["androidAgent"]
                    self.devices["harmony"]["agentId"] = meta.get("harmonyAgent", "terminal")
                    self.devices["iphone"]["partnerMode"] = "human"
                    self.devices["android"]["partnerMode"] = "human"
                    self.devices["harmony"]["partnerMode"] = "human"
                    self._sync_default_partners()

            elif action == "reset":
                self.phase = "idle"
                self.flags = {}
                self.messages = []

            elif action == "set_agent":
                dev = payload.get("device")
                aid = payload.get("agentId")
                if dev in ("iphone", "android", "harmony") and aid in AGENT_NAMES:
                    self.devices[dev]["agentId"] = aid
                    self.devices[dev]["partnerName"] = self._resolve_partner_name(aid, self._meta()["partnerRole"])

            elif action == "set_partner":
                dev = payload.get("device")
                name = str(payload.get("name", "")).strip()
                if dev in self.devices and name:
                    self.devices[dev]["partnerName"] = name[:28]

            elif action == "set_mode":
                dev = payload.get("device")
                mode = str(payload.get("mode", "human"))
                if dev in ("iphone", "android", "harmony") and mode in ("human", "agent"):
                    self.devices[dev]["partnerMode"] = mode
                    pname = self.devices[dev]["partnerName"]
                    rlabel = self._role_label()
                    mode_txt = f"{rlabel}「{pname}」已切换为亲自在席（1+1 模式）" if mode == "human" else f"{rlabel}「{pname}」已授权 {aname(self.devices[dev]['agentId'])} Agent 先行代理"
                    self._append_msg(dev, self._all_targets(), "mode", "1+1 状态切换", mode_txt, sender_mode=mode)

            elif action == "human_speak":
                dev = payload.get("device", "iphone")
                text = str(payload.get("text", "")).strip()
                if dev in self.devices and text:
                    pname = self.devices[dev]["partnerName"]
                    rlabel = self._role_label()
                    targets = [d for d in self._all_targets() if d != dev]
                    self._append_msg(
                        dev,
                        targets,
                        "human-note",
                        f"{rlabel}现场发言",
                        f"「{pname}」：{text}",
                        sender_mode="human",
                        human_name=pname,
                    )

            elif action == "step":
                self._apply_step(
                    str(payload.get("device", "mac")),
                    str(payload.get("buttonId", "")),
                    payload.get("text"),
                )

            elif action == "assist":
                self._apply_assist()

            elif action == "pdca_create":
                now_ms = int(time.time() * 1000)
                lid = f"pdca-{len(self.pdca_loops) + 1}-{now_ms % 10000}"
                p_ag = str(payload.get("primaryAgent") or "semiconductor")
                peer_ag = str(payload.get("peerAgent") or ("compute" if p_ag != "compute" else "trending"))
                if p_ag not in AGENT_NAMES:
                    p_ag = "semiconductor"
                if peer_ag not in AGENT_NAMES:
                    peer_ag = "compute"
                base_val = float(payload.get("baselineValue") or 1670)
                target_val = float(payload.get("targetValue") or round(base_val * 1.15))
                loop = {
                    "id": lid,
                    "cycle": 1,
                    "stage": "plan",
                    "sourcePage": str(payload.get("sourcePage") or "/management"),
                    "sourceLabel": str(payload.get("sourceLabel") or "管理者看板"),
                    "title": str(payload.get("title") or f"{aname(p_ag)}指标异动 PDCA 联合行动"),
                    "signal": str(payload.get("signal") or f"{aname(p_ag)}核心指标偏离基线，需跨频道协同拉升"),
                    "primaryAgent": p_ag,
                    "peerAgent": peer_ag,
                    "planSummary": str(
                        payload.get("planSummary")
                        or f"小稼协调 {aname(p_ag)}（1+1）与 {aname(peer_ag)}（1+1）开展「热帖详情页互推 + 本周补更」联合拉升"
                    ),
                    "metricLabel": str(payload.get("metricLabel") or "窗口浏览 PV"),
                    "baselineValue": base_val,
                    "targetValue": target_val,
                    "targetHint": str(payload.get("targetHint") or "+15.0%"),
                    "currentValue": base_val,
                    "checkMode": None,
                    "checkPassed": None,
                    "checkNote": "",
                    "actResult": "",
                    "playbookSaved": False,
                    "iphoneAcked": False,
                    "androidAcked": False,
                    "harmonyAcked": False,
                    "createdAt": now_ms,
                    "updatedAt": now_ms,
                }
                self.pdca_loops.insert(0, loop)
                if payload.get("autoDispatch"):
                    self._dispatch_pdca_locked(loop)

            elif action == "pdca_dispatch":
                loop = self._find_pdca(str(payload.get("loopId") or ""))
                if loop:
                    self._dispatch_pdca_locked(loop)

            elif action == "pdca_check":
                loop = self._find_pdca(str(payload.get("loopId") or ""))
                if loop:
                    mode = str(payload.get("mode") or "simulated")
                    base_val = float(loop["baselineValue"] or 1)
                    target_val = float(loop["targetValue"] or base_val * 1.15)
                    if mode == "real":
                        cur = float(payload.get("realValue") if payload.get("realValue") is not None else round(base_val * 1.12, 1))
                        passed = cur >= target_val
                        delta_pct = ((cur - base_val) / max(base_val, 1.0)) * 100.0
                        loop["checkNote"] = (
                            f"已刷新真实看板指标：当前 {cur:g}（较基线 {delta_pct:+.1f}%），"
                            + ("达到预期目标！" if passed else "暂未完全达标，可进入 Act 阶段发起第 2 轮升级。")
                        )
                    else:
                        want_pass = payload.get("pass", True) is not False
                        if want_pass:
                            cur = round(max(target_val * 1.04, base_val * 1.18), 1)
                            passed = True
                            delta_pct = ((cur - base_val) / max(base_val, 1.0)) * 100.0
                            loop["checkNote"] = f"T+3 推演复盘：指标升至 {cur:g}（较基线 {delta_pct:+.1f}%），超额完成目标 {target_val:g}！"
                        else:
                            cur = round(base_val * 1.04, 1)
                            passed = False
                            delta_pct = ((cur - base_val) / max(base_val, 1.0)) * 100.0
                            loop["checkNote"] = f"T+3 推演复盘：指标仅微涨至 {cur:g}（{delta_pct:+.1f}%），未达目标 {target_val:g}，建议升级行动方案进入第 {loop['cycle'] + 1} 轮！"
                    loop["currentValue"] = cur
                    loop["checkMode"] = mode
                    loop["checkPassed"] = passed
                    loop["stage"] = "act"
                    loop["updatedAt"] = int(time.time() * 1000)

            elif action == "pdca_act":
                loop = self._find_pdca(str(payload.get("loopId") or ""))
                if loop:
                    decision = str(payload.get("decision") or "playbook")
                    now_ms = int(time.time() * 1000)
                    if decision == "playbook":
                        loop["playbookSaved"] = True
                        loop["stage"] = "closed"
                        loop["actResult"] = f"已沉淀为标准运营 Playbook《{loop['title']} SOP》，可一键复用到其他频道！"
                        self.playbooks.insert(0, {
                            "id": f"pb-{len(self.playbooks) + 1}",
                            "title": f"{loop['title']} · 标准 SOP",
                            "sourceLabel": loop["sourceLabel"],
                            "agents": [loop["primaryAgent"], loop["peerAgent"]],
                            "gain": f"{loop['baselineValue']:g} → {loop['currentValue']:g}",
                            "summary": loop["planSummary"],
                            "createdAt": now_ms,
                        })
                        # Phase 2: 沉淀战果至组织隔离记忆（严守 hub.lock -> memory._lock 锁顺序）
                        self.memory.record_pdca_playbook(
                            primary_agent=str(loop["primaryAgent"]),
                            title=str(loop["title"]),
                            gain=f"{loop['baselineValue']:g} → {loop['currentValue']:g}",
                            plan_summary=str(loop["planSummary"]),
                        )
                    else:
                        loop["cycle"] += 1
                        loop["stage"] = "plan"
                        loop["iphoneAcked"] = False
                        loop["androidAcked"] = False
                        loop["harmonyAcked"] = False
                        loop["checkMode"] = None
                        loop["checkPassed"] = None
                        loop["checkNote"] = ""
                        loop["planSummary"] = f"【第 {loop['cycle']} 轮升级】由详情页互推升级为「{aname(loop['primaryAgent'])}×{aname(loop['peerAgent'])}联合专题 + 专家直播导流」"
                        loop["actResult"] = f"已自动纠偏并开启第 {loop['cycle']} 轮 PDCA 升级方案。"
                    loop["updatedAt"] = now_ms

            elif action == "patrol_config":
                mode = str(payload.get("mode") or "30m")
                if mode in ("30m", "daily9", "5m", "paused"):
                    self.patrol_config["mode"] = mode
                    self.patrol_config["nextRunAt"] = self._compute_next_run(mode)

            elif action == "patrol_dismiss":
                sid = str(payload.get("suggestionId") or "")
                for s in self.patrol_suggestions:
                    if s["id"] == sid:
                        s["status"] = "dismissed"
                        self._dismissed_keys.add(s["dedupeKey"])

            elif action == "patrol_accept":
                sid = str(payload.get("suggestionId") or "")
                target_sug = next((s for s in self.patrol_suggestions if s["id"] == sid and s.get("status") == "pending"), None)
                if target_sug:
                    target_sug["status"] = "accepted"
                    now_ms = int(time.time() * 1000)
                    lid = f"pdca-{len(self.pdca_loops) + 1}-{now_ms % 10000}"
                    loop = {
                        "id": lid,
                        "cycle": 1,
                        "stage": "plan",
                        "sourcePage": target_sug["sourcePage"],
                        "sourceLabel": target_sug["sourceLabel"],
                        "title": target_sug["title"],
                        "signal": target_sug["signal"],
                        "primaryAgent": target_sug["primaryAgent"],
                        "peerAgent": target_sug["peerAgent"],
                        "planSummary": target_sug["planSummary"],
                        "metricLabel": target_sug["metricLabel"],
                        "baselineValue": float(target_sug["baselineValue"]),
                        "targetValue": float(target_sug["targetValue"]),
                        "targetHint": target_sug["targetHint"],
                        "currentValue": float(target_sug["baselineValue"]),
                        "checkMode": None,
                        "checkPassed": None,
                        "checkNote": "",
                        "actResult": "",
                        "playbookSaved": False,
                        "iphoneAcked": False,
                        "androidAcked": False,
                        "harmonyAcked": False,
                        "createdAt": now_ms,
                        "updatedAt": now_ms,
                    }
                    self.pdca_loops.insert(0, loop)
                    if payload.get("autoDispatch"):
                        self._dispatch_pdca_locked(loop)

            # 向后兼容旧 L1 动作名
            elif action == "mac_dispatch":
                self._apply_step("mac", "start", payload.get("text"))
            elif action == "device_self_check":
                self._apply_step(str(payload.get("device", "iphone")), "l1_check", payload.get("text"))
            elif action == "iphone_consult":
                self._apply_step("iphone", "l1_consult", payload.get("text"))
            elif action == "android_reply":
                bid = "l1_move" if payload.get("choice") == "move" else "l1_mutual"
                self._apply_step("android", bid, payload.get("text"))
            elif action == "mac_arbitrate":
                self._apply_step("mac", "arbitrate", payload.get("text"))
            elif action == "mac_decide":
                bid = "reject" if payload.get("decision") == "rejected" else "approve"
                self._apply_step("mac", bid, payload.get("text"))
            elif action == "device_ack":
                self._apply_step(str(payload.get("device", "iphone")), "ack", payload.get("text"))

            self._save_pdca_state_locked()
            self._broadcast_locked()
            return self.snapshot()

    def _apply_assist(self) -> None:
        prompts = self._build_prompts()
        for dev in ("iphone", "android", "harmony"):
            btns = prompts[dev]["buttons"]
            if btns:
                # 若存在多分支，优先选更有戏剧冲突或主推的选项
                pick = btns[-1]["id"] if self.scenario_id == "l1" and len(btns) > 1 else btns[0]["id"]
                self._apply_step(dev, pick, None)
                return

    def _dispatch_pdca_locked(self, loop: dict) -> None:
        loop["stage"] = "do"
        loop["iphoneAcked"] = False
        loop["androidAcked"] = False
        loop["harmonyAcked"] = False
        loop["updatedAt"] = int(time.time() * 1000)
        self.active_pdca_id = loop["id"]
        self.devices["iphone"]["agentId"] = loop["primaryAgent"]
        self.devices["android"]["agentId"] = loop["peerAgent"]
        self.devices["iphone"]["partnerName"] = self._resolve_partner_name(loop["primaryAgent"], "ops")
        self.devices["android"]["partnerName"] = self._resolve_partner_name(loop["peerAgent"], "ops")
        self.devices["harmony"]["partnerName"] = self._resolve_partner_name(self.devices["harmony"]["agentId"], "ops")
        self._append_msg(
            "mac",
            self._phone_targets(),
            "pdca-dispatch",
            f"PDCA 第 {loop['cycle']} 轮派单",
            f"小稼发起【{loop['title']}】（来自{loop['sourceLabel']}）：{loop['planSummary']}，请各真机席位 1+1 签收执行！",
        )

    def _apply_step(self, dev: str, bid: str, custom_text: str | None) -> None:
        sc = self.scenario_id
        meta = self._meta()
        ip_n = aname(self.devices["iphone"]["agentId"])
        an_n = aname(self.devices["android"]["agentId"])
        hm_n = aname(self.devices["harmony"]["agentId"])
        hm_online = bool(self.devices["harmony"]["online"])
        ip_p, _ = self._partner_prefix("iphone")
        an_p, _ = self._partner_prefix("android")
        hm_p, _ = self._partner_prefix("harmony")
        rlabel = self._role_label()

        # 优先处理活跃 PDCA 真机签收
        active_loop = self._find_pdca(self.active_pdca_id) if self.active_pdca_id else None
        if bid == "ack" and active_loop and active_loop["stage"] == "do":
            if dev == "iphone":
                active_loop["iphoneAcked"] = True
                self._append_msg("iphone", ["mac"], "ack", "PDCA 1+1 签收", custom_text or f"「{ip_n}·{ip_p}」已签收 PDCA 行动《{active_loop['title']}》，立即上线执行！")
            elif dev == "android":
                active_loop["androidAcked"] = True
                self._append_msg("android", ["mac"], "ack", "PDCA 1+1 签收", custom_text or f"「{an_n}·{an_p}」已签收 PDCA 协同《{active_loop['title']}》，推荐位即刻生效！")
            elif dev == "harmony":
                active_loop["harmonyAcked"] = True
                self._append_msg("harmony", ["mac"], "ack", "PDCA 1+1 签收", custom_text or f"「{hm_n}·{hm_p}」已在鸿蒙端签收 PDCA 协同《{active_loop['title']}》，全场景联动即刻生效！")
            active_loop["updatedAt"] = int(time.time() * 1000)
            if active_loop["iphoneAcked"] and active_loop["androidAcked"] and (not hm_online or active_loop.get("harmonyAcked", False)):
                active_loop["stage"] = "check"
                self.active_pdca_id = None
                self._append_msg("mac", self._phone_targets(), "pdca-check-ready", "PDCA 进入 Check", f"《{active_loop['title']}》全部在线席位 1+1 均已签收执行！已自动流转至「Check 指标复盘」阶段。")
            return

        if bid == "restart":
            self.phase = "idle"
            self.flags = {}
            self.messages = []
            return

        if bid in ("approve", "reject") and self.phase == "pending-approval":
            if bid == "approve":
                self.flags["decision"] = "approved"
                self.phase = "approved"
                self._append_msg("mac", self._phone_targets(), "decision", "VIP 岛批准", custom_text or f"VIP 岛已批准《{meta['title']}》方案，立即推送各真机席位 1+1 签收执行！")
            else:
                self.flags["decision"] = "rejected"
                self.phase = "done"
                self._append_msg("mac", self._phone_targets(), "decision", "VIP 岛暂缓", custom_text or "VIP 岛决定暂缓当前方案，各方保持观察与迭代。")
            return

        if bid == "ack" and self.phase == "approved":
            if dev == "iphone":
                self.flags["ip_acked"] = True
                self._append_msg("iphone", ["mac"], "ack", "1+1 签收执行", custom_text or f"「{ip_n}·{ip_p}」已签收指令，与 {ip_n} Agent 同步启动执行！")
            elif dev == "android":
                self.flags["an_acked"] = True
                self._append_msg("android", ["mac"], "ack", "1+1 签收执行", custom_text or f"「{an_n}·{an_p}」已签收指令，与 {an_n} Agent 同步上线落实！")
            elif dev == "harmony":
                self.flags["hm_acked"] = True
                self._append_msg("harmony", ["mac"], "ack", "1+1 签收执行", custom_text or f"「{hm_n}·{hm_p}」已在鸿蒙端签收指令，与 {hm_n} Agent 同步上线落实！")
            if self.flags.get("ip_acked") and self.flags.get("an_acked") and (not hm_online or self.flags.get("hm_acked")):
                self.phase = "done"
                self._append_msg("mac", self._phone_targets(), "done", "1+1 闭环达成", f"《{meta['title']}》各在线席位均已签收，结构化纪要/执行单已生成！")
            return

        # ── L1 ──
        if sc == "l1":
            if bid == "start":
                self.phase = "dispatched"
                self.flags = {}
                self.messages = []
                self._append_msg("mac", self._phone_targets(), "dispatch", "小稼派单", custom_text or f"Mac 总控小稼派单：请 {ip_n}（运营·{ip_p}）与 {an_n}（运营·{an_p}）在各自领域 Agent 辅助下完成真实数据自查！")
            elif bid == "l1_check" and self.phase == "dispatched":
                if dev == "iphone":
                    self.flags["ip_checked"] = True
                    self._append_msg("iphone", ["mac"], "report", "自查上报", custom_text or f"「{ip_n}·{ip_p}」经 {ip_n} Agent 巡检核对，已完成本频道真实数据自查并上报。")
                elif dev == "android":
                    self.flags["an_checked"] = True
                    self._append_msg("android", ["mac"], "report", "自查上报", custom_text or f"「{an_n}·{an_p}」经 {an_n} Agent 巡检核对，已完成本频道真实数据自查并上报。")
                elif dev == "harmony":
                    self.flags["hm_checked"] = True
                    self._append_msg("harmony", ["mac"], "report", "自查上报", custom_text or f"「{hm_n}·{hm_p}」经 {hm_n} Agent 鸿蒙端巡检核对，已完成本频道真实数据自查并上报。")
                if self.flags.get("ip_checked") and self.flags.get("an_checked"):
                    self.phase = "self-checked"
            elif bid == "l1_consult" and self.phase == "self-checked":
                self.phase = "consulted"
                self._append_msg("iphone", ["android"], "consult", "跨端咨询", custom_text or f"「{ip_n}·{ip_p}」呼叫 {an_n}（{an_p}）：我们两频道读者高度重合，能否在热帖详情页挂个互推入口？")
            elif bid in ("l1_mutual", "l1_move") and self.phase == "consulted":
                self.phase = "replied"
                self.flags["choice"] = "提议搬运（触发仲裁）" if bid == "l1_move" else "同意详情页互推"
                txt = (
                    f"「{an_n}·{an_p}」回复：建议把文章直接搬运发到「{an_n}」频道，曝光会更大！"
                    if bid == "l1_move"
                    else f"「{an_n}·{an_p}」回复：完全同意！我今天就在头号热帖详情页挂上「{ip_n}」互推入口！"
                )
                self._append_msg("android", ["iphone"], "reply", "跨端回复", custom_text or txt)
            elif bid == "arbitrate" and self.phase == "replied":
                self.phase = "pending-approval"
                is_move = "搬运" in str(self.flags.get("choice", ""))
                txt = (
                    f"小稼仲裁：驳回跨频道搬运提议！坚持原频道首发，采用「{an_n}详情页互推 + {ip_n}本周补更」联合方案，已提交 VIP 岛审批。"
                    if is_move
                    else f"小稼汇总：双端运营已就「详情页互推 + 本周补更」达成一致，联合方案已提交 VIP 岛审批。"
                )
                self._append_msg("mac", self._phone_targets(), "arbitrate", "小稼仲裁", custom_text or txt)

        # ── L2 ──
        elif sc == "l2":
            if bid in ("l2_spot", "start") and self.phase == "idle":
                self.phase = "spotted"
                self.messages = []
                self._append_msg("android", ["mac"], "spot", "热点先手上报", custom_text or f"「{an_n}·{an_p}」抢先上报：监测到「超节点推理提速」热度飙升 +240%，请小稼协调 {ip_n} 运营火速供稿！")
            elif bid == "l2_dispatch" and self.phase == "spotted":
                self.phase = "dispatched"
                self._append_msg("mac", ["iphone"], "dispatch", "热点接力派单", f"小稼接力派单：请 iPhone（{ip_n}·{ip_p}）立即提供实测短视频或预约专家直播！")
            elif bid in ("l2_video", "l2_live") and self.phase == "dispatched":
                self.phase = "supplied"
                self.flags["choice"] = "授权实测短视频" if bid == "l2_video" else "预约周五专家直播"
                self._append_msg("iphone", ["android", "mac"], "supply", "供稿接力", f"「{ip_n}·{ip_p}」响应接力：已「{self.flags['choice']}」，素材链接已同步至 {an_n}！")
            elif bid == "l2_pack" and self.phase == "supplied":
                self.phase = "pending-approval"
                self._append_msg("android", ["mac", "iphone"], "pack", "专题打包报审", f"「{an_n}·{an_p}」已将「{self.flags.get('choice')}」打包为全媒热榜专题，提交 VIP 岛审批！")

        # ── L3 ──
        elif sc == "l3":
            if bid == "start" and self.phase == "idle":
                self.phase = "alerted"
                self.messages = []
                self._append_msg("mac", ["iphone", "android"], "alert", "合规熔断预警", f"小稼熔断预警：{ip_n} 待发技术长文检出疑似未公开工艺参数，请 {an_n}（{an_p}）1+1 立即核查！")
            elif bid in ("l3_rewrite", "l3_block") and self.phase == "alerted":
                self.phase = "guarded"
                self.flags["choice"] = "精准脱敏改写" if bid == "l3_rewrite" else "拦截下架重审"
                self._append_msg("android", ["iphone", "mac"], "guard", "合规定性", f"「{an_n}·{an_p}」核查完毕：建议采用「{self.flags['choice']}」，已标注涉密段落！")
            elif bid == "l3_apply" and self.phase == "guarded":
                self.phase = "pending-approval"
                self._append_msg("iphone", ["mac", "android"], "apply", "脱敏修订报审", f"「{ip_n}·{ip_p}」已完成脱敏改写并二次自检通过，提交 VIP 岛最终放行！")

        # ── L4 ──
        elif sc == "l4":
            if bid == "start" and self.phase == "idle":
                self.phase = "opened"
                self.messages = []
                self._append_msg("mac", ["iphone", "android"], "debate-open", "圆桌开题", f"小稼抛出运营辩题：《车端大模型上车，算力与能耗如何破局？》请 {ip_n}（{ip_p}）率先立论！")
            elif bid == "l4_pitch" and self.phase == "opened":
                self.phase = "pitched"
                self._append_msg("iphone", ["android", "mac"], "pitch", "智驾运营立论", f"「{ip_n}·{ip_p}」立论：端到端智驾必须确保 30ms 内实时响应，不能因怕耗电牺牲车端算力！")
            elif bid in ("l4_cloud", "l4_edge") and self.phase == "pitched":
                self.phase = "debated"
                self.flags["choice"] = "液冷云端蒸馏优先" if bid == "l4_cloud" else "轻量化端侧优先"
                self._append_msg("android", ["iphone", "mac"], "rebut", "能源运营破局", f"「{an_n}·{an_p}」破局回应：主张「{self.flags['choice']}」，把整车能效比和续航同步拉满！")
            elif bid == "l4_converge" and self.phase == "debated":
                self.phase = "pending-approval"
                self._append_msg("mac", ["iphone", "android"], "converge", "收敛共识专题", f"小稼收敛共识：以「{self.flags.get('choice')} + 端云分级调度」推出双频道联合专题，提交 VIP 岛拍板！")

        # ── L5 ──
        elif sc == "l5":
            if bid in ("l5_nominate", "start") and self.phase == "idle":
                self.phase = "nominated"
                self.messages = []
                self._append_msg("iphone", ["mac"], "nominate", "伯乐先手举荐", f"「{ip_n}·{ip_p}」举荐一线潜力作者：其最新实战排障长文收藏率 18.6%，建议进入伯乐池！")
            elif bid == "l5_assign" and self.phase == "nominated":
                self.phase = "auditing"
                self._append_msg("mac", ["android"], "assign", "派单质量复核", f"小稼派单：请 Android（{an_n}·{an_p}）复核该潜力作者的技术严谨度与脱敏合规性！")
            elif bid in ("l5_pass", "l5_revise") and self.phase == "auditing":
                self.phase = "pending-approval"
                self.flags["choice"] = "核验通过 · 建议授勋" if bid == "l5_pass" else "退回补充脱敏"
                self._append_msg("android", ["mac", "iphone"], "audit", "复核结论", f"「{an_n}·{an_p}」核验完毕：结论为「{self.flags['choice']}」，提交 VIP 岛最终拍板！")

        # ── A1–A4 & R1/R3/R4/R5：统一 1+1 跨领域专家研讨引擎 ──
        elif sc in RESEARCH_SCRIPTS:
            cfg = RESEARCH_SCRIPTS[sc]
            if bid == "start" and self.phase == "idle":
                self.phase = "invited"
                self.flags = {}
                self.messages = []
                self._append_msg("mac", self._phone_targets(), "invite", "定向邀约专家", cfg["mac_open"].format(ip_n=ip_n, ip_p=ip_p, an_n=an_n, an_p=an_p, cnt=len(meta["participants"])))
                self._emit_council_voices("open")
            elif bid == "rs_pitch" and self.phase == "idle":
                self.phase = "invited"
                self.flags = {"ip_joined": True}
                self.messages = []
                self._append_msg("iphone", ["mac", "android"], "pitch", "专家先手发题", cfg["ip_init_msg"].format(ip_p=ip_p, an_n=an_n))
                self._emit_council_voices("open")
            elif bid in ("rs_join_human", "rs_join_agent") and self.phase == "invited":
                mode = "human" if bid == "rs_join_human" else "agent"
                self.devices[dev]["partnerMode"] = mode
                pname = self.devices[dev]["partnerName"]
                ag_n = aname(self.devices[dev]["agentId"])
                if dev == "iphone":
                    self.flags["ip_joined"] = True
                elif dev == "android":
                    self.flags["an_joined"] = True
                elif dev == "harmony":
                    self.flags["hm_joined"] = True
                join_txt = (
                    f"「{ag_n}专家·{pname}」接受 {ag_n} Agent 邀约，已 1+1 亲临研讨室！"
                    if mode == "human"
                    else f"「{ag_n}专家·{pname}」当前在忙，已授权 {ag_n} Agent 携带本领域数据先行代参！"
                )
                self._append_msg(dev, self._all_targets(), "join", "专家入场", join_txt, sender_mode=mode)
                if self.flags.get("ip_joined") and self.flags.get("an_joined"):
                    self.phase = "round1"
            elif bid in ("rs_opt_a", "rs_opt_b") and self.phase == "round1":
                self.phase = "round2"
                label = cfg["r1_a"] if bid == "rs_opt_a" else cfg["r1_b"]
                self.flags["r1_label"] = label
                msg = cfg["r1_a_msg"] if bid == "rs_opt_a" else cfg["r1_b_msg"]
                self._append_msg("iphone", ["android", "mac"], "thesis", "主辩路线立论", f"「{ip_n}·{ip_p}」{msg}")
                self._emit_council_voices("mid")
            elif bid in ("rs_resp_a", "rs_resp_b") and self.phase == "round2":
                self.phase = "converging"
                label = cfg["r2_a"] if bid == "rs_resp_a" else cfg["r2_b"]
                self.flags["choice"] = f"{self.flags.get('r1_label', '')} × {label}"
                msg = cfg["r2_a_msg"] if bid == "rs_resp_a" else cfg["r2_b_msg"]
                self._append_msg("android", ["iphone", "mac"], "antithesis", "跨界交锋回应", f"「{an_n}·{an_p}」{msg}")
                self._emit_council_voices("close")
            elif bid == "rs_converge" and self.phase == "converging":
                self.phase = "pending-approval"
                self._append_msg(
                    "mac",
                    self._phone_targets(),
                    "converge",
                    "收敛研讨纪要",
                    f"小稼已收敛 {len(meta['participants'])} 域 1+1 共识——最终推荐路线：「{self.flags.get('choice')}」，已提交 VIP 岛立项审批！",
                )


# ── 8 套 1+1 专家跨领域研讨剧本配置（A1–A4 + R1/R3/R4/R5）──
RESEARCH_SCRIPTS: dict[str, dict] = {
    "a1": {
        "mac_open": "小稼召集【AI DC 7 领域联合攻关】：已通知计算/存储/数通/光/半导体/能源/2012 七域 Agent 邀约专家，请主辩 iPhone（{ip_n}·{ip_p}）与 Android（{an_n}·{an_p}）率先入场！",
        "ip_invite_tip": "🤖 光 Agent 预研简报：十万卡铜缆功耗已逼近 30W/通道，建议重点权衡 CPO 与 OCS 两条光互联路线。",
        "an_invite_tip": "🤖 能源 Agent 预研简报：单机柜功率正向 120kW 演进，风冷已达物理极限，建议亮明液冷 PUE 约束。",
        "r1_title": "🔦 第一轮 · 光专家提出超节点光互联路线",
        "r1_body": "面对十万卡铜缆功耗墙，请选择主推的光互联演进路线（也可下方自由输入架构意见）：",
        "r1_tip": "🤖 光 Agent 锦囊：CPO 时延最低但封装良率挑战大；OCS 解耦调度灵活但需与数通/计算联合编排。",
        "r1_cat": "jiaxian_a1_r1",
        "r1_a": "🔦 CPO 光电共封装",
        "r1_b": "🌊 OCS 全光交换",
        "r1_a_msg": "主张采用 CPO 光电共封装：把光引擎紧贴算力芯片，单比特互联功耗直降 50%！",
        "r1_b_msg": "主张采用 OCS 全光交换：架构解耦、运维可热插拔，支撑十万卡动态拓扑无损切换！",
        "r2_title": "❄️ 第二轮 · 能源专家给出供电与液冷约束",
        "r2_body": "光专家已提出「{r1_label}」，请从整机柜散热与 PUE 角度二选一协同方案：",
        "r2_tip": "🤖 能源 Agent 锦囊：全液冷可支撑 120kW+ 极密机柜（PUE<1.12），风液混合则更利于存量机房快速改造。",
        "r2_cat": "jiaxian_a1_r2",
        "r2_a": "❄️ 120kW+ 全液冷机柜",
        "r2_b": "⚡ 风液混合平滑改造",
        "r2_a_msg": "协同建议上 120kW+ 全液冷极密机柜，配合光互联直接把整站 PUE 压到 1.12 以下！",
        "r2_b_msg": "建议首期采用风液混合平滑改造，兼顾存量 DC 机房供电承重，分两阶段切向全液冷！",
        "council": {
            "open": [
                ("compute", "超节点单集群算力密度年增 3 倍，互联带宽与供电已成首要瓶颈。"),
                ("lab-2012", "2012 前沿团队已完成新型硅光波导样片仿真，可支持光-算联合验证。"),
            ],
            "mid": [
                ("semiconductor", "芯片封装热流密度已达 150W/cm²，若上 CPO 必须同步解决近芯片冷板散热。"),
                ("datacom", "数通无损以太网可与光层协同，端到端尾时延可压缩 28%。"),
            ],
            "close": [
                ("storage", "AI 数据湖全闪底座已就绪，配合新互联架构可把 GPU/NPU 有效算力利用率推升至 92%！"),
            ],
        },
    },
    "a2": {
        "mac_open": "小稼召集【AI Phone 4 领域突破】：终端/半导体/2012/计算四域 1+1 会师！",
        "ip_init_title": "📱 终端专家先手 · 抛出 AI Phone 5W 功耗红线",
        "ip_init_body": "请终端专家「{ip_p}」向半导体、2012 与计算发起 4 领域端侧智能攻坚提案：",
        "ip_init_tip": "🤖 终端 Agent 锦囊：三折叠多任务并发跑多模态 Agent 时，机身温度与 4GB 内存上限是最大痛点。",
        "ip_init_btn": "📱 发起 AI Phone 端侧攻坚",
        "ip_init_msg": "「终端·{ip_p}」发题：三折叠旗舰跑多模态 Agent 面临 5W 持续功耗与内存墙，请半导体/2012/计算联手破局！",
        "ip_invite_tip": "🤖 终端 Agent 锦囊：已同步最新整机温控曲线，等待与芯片侧对焦。",
        "an_invite_tip": "🤖 半导体 Agent 锦囊：端侧 NPU 能效比与片上 SRAM 面积是本次博弈核心，已备好 Die Size 测算。",
        "r1_title": "📱 第一轮 · 终端专家拍板端云任务分工",
        "r1_body": "面对多模态 Agent 算力需求，请终端专家二选一体验策略：",
        "r1_tip": "🤖 终端 Agent 锦囊：全端侧隐私极佳但内存吃紧；端云协同可在 5W 红线内兼顾复杂长推理。",
        "r1_cat": "jiaxian_a2_r1",
        "r1_a": "📱 极致隐私全端侧",
        "r1_b": "☁️ 轻量端侧+无缝端云",
        "r1_a_msg": "优先保障极致隐私与离线可用，核心意图理解与记忆检索必须 100% 跑在端侧！",
        "r1_b_msg": "主张轻量多模态常驻端侧、超长推理无感卸载云端，把机身温度稳控在 39℃ 以内！",
        "r2_title": "🧠 第二轮 · 半导体专家拍板 NPU 芯片架构",
        "r2_body": "终端已定调「{r1_label}」，请半导体专家二选一端侧芯片方案：",
        "r2_tip": "🤖 半导体 Agent 锦囊：增大 SRAM 可降 35% DDR 访存功耗；异构调度则能把芯片面积增量控制在 5% 内。",
        "r2_cat": "jiaxian_a2_r2",
        "r2_a": "🧠 增大 NPU 片上 SRAM",
        "r2_b": "🔥 NPU+GPU 动态异构",
        "r2_a_msg": "建议下一代 SoC 增大 NPU 片上 SRAM，直接消除大模型访存瓶颈，首字时延压进 180ms！",
        "r2_b_msg": "建议采用 NPU+GPU 动态异构联合推理，严控芯片面积与 BOM 成本，年内即可量产落地！",
        "council": {
            "open": [("lab-2012", "2012 稀疏化与 1.5bit 量化算法可将 7B 模型内存压至 1.8GB，精度损失 <0.4%。")],
            "mid": [("compute", "云端昇腾推理集群已备好端云协同投机解码接口，端侧草稿+云端校验提速 2.4 倍。")],
            "close": [],
        },
    },
    "a3": {
        "mac_open": "小稼召集【AI 智能体网络 7 领域研讨】：无线/云核/半导体/终端/智能汽车/计算/2012 七域会师，请终端（{ip_p}）与无线（{an_p}）专家主辩入场！",
        "ip_invite_tip": "🤖 终端 Agent 锦囊：未来每人都有多个并发 Agent，人-车-家跨端无缝接力是最大体验刚需。",
        "an_invite_tip": "🤖 无线 Agent 锦囊：Agent 间高频上行多模态交互将重塑 5G-A 空口调度，语义通信与切片是关键抓手。",
        "r1_title": "🌐 第一轮 · 终端专家定义 Agent 网络首期入口",
        "r1_body": "面向海量 Agent-to-Agent 实时协同，请终端专家二选一首期突破口：",
        "r1_tip": "🤖 终端 Agent 锦囊：手机-座舱接力最易感知；统一 Agent 身份与安全认证则是生态底座。",
        "r1_cat": "jiaxian_a3_r1",
        "r1_a": "🚗 手机-座舱 Agent 接力",
        "r1_b": "🔐 全网 Agent 身份认证",
        "r1_a_msg": "主张首期打通「手机-车机-穿戴」个人 Agent 跨网无感接力，让用户立刻感知智能体网络价值！",
        "r1_b_msg": "主张先建全网 Agent 统一数字身份与可信安全路由，防止海量自主 Agent 引发信令风暴！",
        "r2_title": "📡 第二轮 · 无线专家给出 5G-A 空口演进方案",
        "r2_body": "终端已明确「{r1_label}」，请无线专家二选一网络侧演进路线：",
        "r2_tip": "🤖 无线 Agent 锦囊：语义通信可省 60% 上行空口资源；确定性低时延切片可立刻在现网商用部署。",
        "r2_cat": "jiaxian_a3_r2",
        "r2_a": "📡 上行大带宽+语义通信",
        "r2_b": "🎯 确定性低时延切片",
        "r2_a_msg": "建议在 5G-A 上引入意图感知与语义压缩传输，专为多模态 Agent 上行交互省出 60% 空口容量！",
        "r2_b_msg": "建议优先商用 Agent 专属确定性低时延切片，按任务优先级动态保底 10ms 级端到端时延！",
        "council": {
            "open": [
                ("core-net", "云核心网正重构面向量子级并发的 Agent 会话管理面，支持亿级 Agent 状态驻留。"),
                ("lab-2012", "2012 已提出轻量化 A2A 语义协议栈原型，信令开销比传统 HTTP/3 降低 72%。"),
            ],
            "mid": [
                ("automotive", "智能汽车端每天产生数千次车云 Agent 交互，强烈需要高速移动下的零中断切换。"),
            ],
            "close": [
                ("semiconductor", "下一代 5G-A 基带芯片可硬加速语义编解码，端侧新增功耗 <80mW。"),
                ("compute", "网侧边缘算力节点将与云核协同，就近承接 Agent 意图路由与工具调度！"),
            ],
        },
    },
    "a4": {
        "mac_open": "小稼召集【AI 智能驾驶 6 领域车网云协同】：智能汽车/无线/云核/计算/半导体/2012 六域会师，请智驾（{ip_p}）与云核（{an_p}）专家主辩入场！",
        "ip_invite_tip": "🤖 智能汽车 Agent 锦囊：极端暴雨、鬼探头等 0.1% 长尾 Corner Case 是 L3/L4 商用落地的最后一道关。",
        "an_invite_tip": "🤖 云核 Agent 锦囊：边云协同实时注入 vs 影子模式异步蒸馏，直接决定车联网时延 SLA 与带宽成本。",
        "r1_title": "🚗 第一轮 · 智驾专家拍板极端长尾安全策略",
        "r1_body": "面对 L3/L4 极端长尾场景，请智能汽车专家二选一安全冗余路线：",
        "r1_tip": "🤖 智能汽车 Agent 锦囊：双冗余保守接管更易过法规认证；拟人博弈则能显著提升复杂路口通行率。",
        "r1_cat": "jiaxian_a4_r1",
        "r1_a": "🛡️ 双冗余安全优先接管",
        "r1_b": "⚡ 端到端拟人博弈通行",
        "r1_a_msg": "坚持双冗余安全优先架构：端到端大模型 + 规则安全护栏并行，极端盲区优先触发网云协同减速！",
        "r1_b_msg": "主张全端到端拟人博弈策略，结合云端世界模型高频迭代，彻底解决复杂环岛“死等”顽疾！",
        "r2_title": "🛰️ 第二轮 · 云核专家拍板车-网-云协同模式",
        "r2_body": "智驾已确定「{r1_label}」，请云核专家二选一车网云协同架构：",
        "r2_tip": "🤖 云核 Agent 锦囊：边云实时预警需 <20ms 确定性低时延；异步影子模式则对现网覆盖要求更友好。",
        "r2_cat": "jiaxian_a4_r2",
        "r2_a": "🛰️ <20ms 边云实时预警",
        "r2_b": "🔄 车端闭环+云端日更蒸馏",
        "r2_a_msg": "联合无线打造 <20ms 边云协同实时感知注入，把路口超视距“鬼探头”提前 3 秒推送到车端！",
        "r2_b_msg": "建议车端坚持自主安全闭环，云核聚焦海量影子模式数据高速回传与世界模型日级蒸馏更新！",
        "council": {
            "open": [
                ("wireless", "5G-A 车联专网在重点示范区已实现 99.99% 可靠性与 15ms 空口时延。"),
                ("lab-2012", "2012 世界模型仿真引擎每天可生成 100 万公里极端恶劣天气合成测试场景。"),
            ],
            "mid": [
                ("semiconductor", "车规级高算力芯片已满足 ASIL-D 功能安全，可支撑双冗余并行推理。"),
            ],
            "close": [
                ("compute", "万卡智驾训练集群已打通影子数据自动化标注流水线，模型迭代周期缩短至 48 小时！"),
            ],
        },
    },
    "r1": {
        "mac_open": "小稼召集【R1 · 超节点算-光破局】专项研讨：请光专家（{ip_p}）与计算专家（{an_p}）1+1 入场！",
        "ip_invite_tip": "🤖 光 Agent 简报：十万卡互联铜缆损耗见顶，建议重点剖析 CPO 与 OCS 的工程权衡。",
        "an_invite_tip": "🤖 计算 Agent 简报：超节点集体通信 AllReduce 占比已超 35%，光互联时延与可靠性是核心痛点。",
        "r1_title": "🔦 第一轮 · 光专家提出光电协同方案",
        "r1_body": "请光专家二选一破局路线：",
        "r1_tip": "🤖 光 Agent 锦囊：CPO 极致低功耗，OCS 运维解耦更易规模部署。",
        "r1_cat": "jiaxian_a1_r1",
        "r1_a": "🔦 CPO 光电共封装",
        "r1_b": "🌊 OCS 全光交换",
        "r1_a_msg": "建议攻关 CPO 光电共封装，直接消除高速 SerDes 损耗，把互联能效拉升一倍！",
        "r1_b_msg": "建议率先规模化部署 OCS 全光交换，实现算力池与光拓扑的弹性动态重构！",
        "r2_title": "🖥️ 第二轮 · 计算专家发起工程约束反诘",
        "r2_body": "光专家已提出「{r1_label}」，请计算专家从集群运维角度二选一回应：",
        "r2_tip": "🤖 计算 Agent 锦囊：万卡集群每天都有光模块抖动，故障隔离与软件调度开销必须提前兜底。",
        "r2_cat": "jiaxian_r1_r2",
        "r2_a": "🛠️ 要求补齐热备冗余",
        "r2_b": "📐 要求控制调度开销<2%",
        "r2_a_msg": "同意方向，但必须补齐单通道光路失效的毫秒级热备冗余，确保万卡训练不中断！",
        "r2_b_msg": "同意方向，前提是把光交换拓扑重配的软件调度开销严控在 2% 以内！",
    },
    "r3": {
        "mac_open": "小稼召集【R3 · 全球学术 48h 工程化】跨时区研讨！",
        "ip_init_title": "🌍 海外科学家先手 · 推送顶会推理压缩突破",
        "ip_init_body": "请海外研究所专家「{ip_p}」向国内 {an_n} 团队发布最新顶会成果：",
        "ip_init_tip": "🤖 海外研究所 Agent 锦囊：已自动整理好论文核心公式、开源基线对比与 2.8 倍推理加速数据。",
        "ip_init_btn": "🌍 推送顶会前沿突破",
        "ip_init_msg": "「海外研究所·{ip_p}」发布顶会突破：新型 KV-Cache 动态稀疏压缩架构，长上下文推理提速 2.8 倍！",
        "ip_invite_tip": "🤖 海外研究所 Agent 锦囊：已同步英文原稿与关键消融实验数据。",
        "an_invite_tip": "🤖 AI研发 Agent 锦囊：国内团队可在 48h 内完成复现，需拍板先出社区 Demo 还是直接合入主干。",
        "r1_title": "🌍 第一轮 · 海外专家明确复现边界",
        "r1_body": "请选择本次跨时区技术交接的优先重点：",
        "r1_tip": "🤖 海外研究所 Agent 锦囊：优先对齐 128K 长文本精度无损边界，可大幅减少国内团队踩坑。",
        "r1_cat": "jiaxian_r3_r1",
        "r1_a": "📏 优先锁死精度无损基线",
        "r1_b": "⚡ 优先对齐极致吞吐算子",
        "r1_a_msg": "建议国内首期先锁死 128K 长文本精度无损基线，我们同步开放全部评测脚本！",
        "r1_b_msg": "建议优先对齐底层融合算子实现，先把端到端首字时延压到极限！",
        "r2_title": "⚙️ 第二轮 · AI研发专家拍板 48h 落地形态",
        "r2_body": "海外已对齐「{r1_label}」，请 AI研发专家二选一工程化路径：",
        "r2_tip": "🤖 AI研发 Agent 锦囊：封装社区 Demo 传播最快；直接合入内部推理框架则业务收益最直接。",
        "r2_cat": "jiaxian_r3_r2",
        "r2_a": "🧰 48h 出社区 Demo+直播",
        "r2_b": "⚙️ 合入推理框架+压测报告",
        "r2_a_msg": "拍板 48 小时内封装出社区可运行 Demo 并办一场双语技术拆解直播，全员共享红利！",
        "r2_b_msg": "拍板直接合入内部主力推理框架并输出真实业务压测报告，下周上线降本！",
    },
    "r4": {
        "mac_open": "小稼召集【R4 · EB 级 AI 数据湖存算听证会】：请存储专家（{ip_p}）与华为云专家（{an_p}）1+1 入席！",
        "ip_invite_tip": "🤖 存储 Agent 简报：百亿小文件随机读拖慢训练吞吐，全闪底座+多级缓存是核心方案。",
        "an_invite_tip": "🤖 华为云 Agent 简报：云原生弹性扩缩容与跨区容灾 TCO 是本次听证质询重点。",
        "r1_title": "💾 第一轮 · 存储专家提交全闪底座立论",
        "r1_body": "针对 EB 级训练语料 IO 瓶颈，请存储专家二选一主推架构：",
        "r1_tip": "🤖 存储 Agent 锦囊：分布式全闪极限吞吐最高；近存预处理则能大幅减少无效数据搬运。",
        "r1_cat": "jiaxian_r4_r1",
        "r1_a": "⚡ 极速分布式全闪底座",
        "r1_b": "🧠 近存计算+智能预清洗",
        "r1_a_msg": "立论：建设极速分布式全闪 AI 数据湖底座，把单集群聚合带宽推向 TB/s 级，彻底喂饱算力卡！",
        "r1_b_msg": "立论：在存储侧引入近存计算，就地完成多模态样本解码与去重，减少 60% 网络搬运！",
        "r2_title": "☁️ 第二轮 · 华为云专家发起听证质询",
        "r2_body": "存储已提出「{r1_label}」，请华为云专家二选一核心质询方向：",
        "r2_tip": "🤖 华为云 Agent 锦囊：单集群冷热分层 TCO 与多云弹性挂载是客户最关心的落地指标。",
        "r2_cat": "jiaxian_r4_r2",
        "r2_a": "💰 质询冷热分层 TCO",
        "r2_b": "🌐 质询跨区弹性容灾",
        "r2_a_msg": "质询：建议结合云原生冷热自动分层，确保 EB 级总体拥有成本（TCO）下降 35% 以上！",
        "r2_b_msg": "质询：需补齐跨可用区元数据一致性与弹性按需扩容方案，避免单集群算存失衡！",
    },
    "r5": {
        "mac_open": "小稼召集【R5 · 5G-A × 终端通感预研】：请终端专家（{ip_p}）与无线专家（{an_p}）1+1 共创未来 3 年 Killer 场景！",
        "ip_invite_tip": "🤖 终端 Agent 简报：三折叠大屏与轻量化穿戴设备急需杀手级端网融合体验。",
        "an_invite_tip": "🤖 无线 Agent 简报：5G-A 通感一体已具备亚米级感知能力，正在寻找首期标杆联合 Demo。",
        "r1_title": "📱 第一轮 · 终端专家亮明端侧交互诉求",
        "r1_body": "面向未来 3 年全场景终端，请终端专家二选一体验重心：",
        "r1_tip": "🤖 终端 Agent 锦囊：空间三维交互适合三折叠大屏；超低功耗无感常连适合穿戴设备。",
        "r1_cat": "jiaxian_r5_r1",
        "r1_a": "🗺️ 三折叠空间三维态势",
        "r1_b": "🕶️ 穿戴超低功耗无感常连",
        "r1_a_msg": "诉求：发挥三折叠大屏优势，打造实时空间三维态势感知与沉浸式交互体验！",
        "r1_b_msg": "诉求：面向 AI 眼镜/穿戴设备，要求网络侧协助卸荷，实现全天候超低功耗无感常连！",
        "r2_title": "📡 第二轮 · 无线专家押注首期联合 Demo",
        "r2_body": "终端已明确「{r1_label}」，请无线专家二选一首期标杆 Demo 方向：",
        "r2_tip": "🤖 无线 Agent 锦囊：低空无人机网联示范效应极强；端云多模态实时导航则覆盖海量个人用户。",
        "r2_cat": "jiaxian_r5_r2",
        "r2_a": "🛸 低空无人机通感网联",
        "r2_b": "🧭 端云多模态实时导航",
        "r2_a_msg": "押注「低空无人机 5G-A 通感一体 + 三折叠实时三维指挥屏」作为首期重磅联合 Demo！",
        "r2_b_msg": "押注「5G-A 无感漫游 + 端云多模态实时翻译与 AR 导航」作为首期亿级用户标杆场景！",
    },
}


_HUB: MultiDeviceHub | None = None
_HUB_LOCK = threading.Lock()


def get_hub() -> MultiDeviceHub:
    global _HUB
    if _HUB is None:
        with _HUB_LOCK:
            if _HUB is None:
                _HUB = MultiDeviceHub()
    return _HUB


class HubHandler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    hub_instance: MultiDeviceHub | None = None

    def _hub(self) -> MultiDeviceHub:
        return self.hub_instance if self.hub_instance is not None else get_hub()

    def log_message(self, fmt: str, *args) -> None:
        return

    def _cors_headers(self) -> None:
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, Authorization, X-Context-Id, X-Actor-Type")

    def _send_json(self, status: int, data: dict) -> None:
        body = json.dumps(data, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self._cors_headers()
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _read_json_body(self) -> dict:
        length = int(self.headers.get("Content-Length", "0"))
        raw = self.rfile.read(length) if length > 0 else b"{}"
        try:
            parsed = json.loads(raw.decode("utf-8"))
            return parsed if isinstance(parsed, dict) else {}
        except Exception:
            return {}

    def _extract_token(self, parsed: urllib.parse.ParseResult | None = None) -> str | None:
        auth = self.headers.get("Authorization") or ""
        if auth.lower().startswith("bearer "):
            return auth[7:].strip()
        if parsed is not None:
            qs = urllib.parse.parse_qs(parsed.query)
            tok = (qs.get("token") or [None])[0]
            if tok:
                return tok.strip()
        return None

    def _authenticate(self, parsed: urllib.parse.ParseResult | None = None) -> tuple[dict | None, dict | None, bool]:
        hub = self._hub()
        token = self._extract_token(parsed)
        claims = hub.policy.verify_token(token)
        if not claims:
            return None, None, False
        bundle = hub.policy.get_session_bundle(claims["accountId"], claims.get("activeContextId"))
        if not bundle:
            return None, None, False
        context_revoked = not is_context_valid_for_account(bundle["account"], claims.get("activeContextId"))
        return claims, bundle["manifest"], context_revoked

    def _audit(
        self,
        hub: MultiDeviceHub,
        claims: dict | None,
        manifest: dict | None,
        *,
        category: str,
        severity: str,
        action: str,
        target: str,
        result: str,
        reason: str,
        detail: str,
        broadcast: bool = False,
        bump_version: bool = False,
    ) -> None:
        """Handler 层统一审计记录（须在释放 hub.lock/a2a._lock/policy._lock 后调用；只读 GET 403 严禁 broadcast）。"""
        acc_id = str((claims or {}).get("accountId") or "anonymous")
        acc_name = str((manifest or {}).get("displayName") or acc_id)
        actor_type = str((claims or {}).get("actorType") or "human")
        hub.security.record_audit(
            category=category,
            severity=severity,
            actor_account_id=acc_id,
            actor_name=acc_name,
            actor_type=actor_type,
            action=action,
            target=target,
            result=result,
            reason=reason,
            detail=detail,
            bump_version=bump_version or broadcast,
        )
        if broadcast:
            hub.broadcast_security_update()

    def _reject_if_revoked(self, manifest: dict | None, context_revoked: bool) -> bool:
        if not context_revoked:
            return False
        fallback_ctx = manifest.get("contextId") if isinstance(manifest, dict) else ""
        self._send_json(
            403,
            {
                "error": "context_revoked",
                "reason": "active_context_revoked",
                "fallbackContextId": fallback_ctx,
            },
        )
        return True

    def do_OPTIONS(self) -> None:
        self.send_response(204)
        self._cors_headers()
        self.send_header("Content-Length", "0")
        self.end_headers()

    def do_GET(self) -> None:
        hub = self._hub()
        parsed = urllib.parse.urlparse(self.path)
        qs = urllib.parse.parse_qs(parsed.query)

        if parsed.path == "/health":
            self._send_json(
                200,
                {
                    "ok": True,
                    "lanIp": hub.lan_ip,
                    "scenarios": len(SCENARIO_META),
                    "permissionsVersion": hub.policy.permissions_version,
                    "securityVersion": hub.security.version,
                    "accountCount": len(hub.policy.accounts),
                },
            )
            return

        if parsed.path == "/state":
            with hub.lock:
                snap = hub.snapshot()
            self._send_json(200, snap)
            return

        if parsed.path == "/auth/demo-directory":
            if not demo_mode_enabled():
                self._send_json(403, {"error": "demo_mode_disabled"})
                return
            role = (qs.get("role") or ["all"])[0]
            channel = (qs.get("channel") or [""])[0]
            q_str = (qs.get("q") or [""])[0]
            try:
                page = int((qs.get("page") or ["1"])[0])
                page_size = int((qs.get("pageSize") or ["20"])[0])
            except ValueError:
                page, page_size = 1, 20
            self._send_json(
                200,
                hub.policy.demo_directory(role=role, channel=channel, q=q_str, page=page, page_size=page_size),
            )
            return

        if parsed.path == "/api/permissions/me":
            claims, _, context_revoked = self._authenticate(parsed)
            if not claims:
                self._send_json(401, {"error": "unauthorized"})
                return
            bundle = hub.policy.get_session_bundle(claims["accountId"], claims.get("activeContextId"))
            if not bundle:
                self._send_json(401, {"error": "account_not_found"})
                return
            bundle["actorType"] = claims.get("actorType", "human")
            bundle["contextRevoked"] = context_revoked
            self._send_json(200, bundle)
            return

        if parsed.path == "/api/permissions/catalog":
            claims, _, _ = self._authenticate(parsed)
            if not claims:
                self._send_json(401, {"error": "unauthorized"})
                return
            self._send_json(200, hub.policy.get_catalog())
            return

        if parsed.path == "/api/permissions/accounts":
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            ok, status, reason = authorize_admin_human(claims, manifest)
            if not ok:
                # 只读 GET 403 严禁 broadcast，防 SSE 放大死循环
                self._audit(
                    hub,
                    claims,
                    manifest,
                    category="l4_blocked",
                    severity="critical" if claims.get("actorType") == "agent" else "warning",
                    action="越权访问全站账号权限目录",
                    target="GET /api/permissions/accounts",
                    result="blocked",
                    reason=reason,
                    detail=f"拒绝访问全站账号目录：{reason}",
                    broadcast=False,
                    bump_version=False,
                )
                self._send_json(status, {"error": "forbidden" if status == 403 else "unauthorized", "reason": reason})
                return
            role = (qs.get("role") or ["all"])[0]
            channel = (qs.get("channel") or [""])[0]
            q_str = (qs.get("q") or [""])[0]
            try:
                page = int((qs.get("page") or ["1"])[0])
                page_size = int((qs.get("pageSize") or ["25"])[0])
            except ValueError:
                page, page_size = 1, 25
            self._send_json(
                200,
                hub.policy.list_accounts(role=role, channel=channel, q=q_str, page=page, page_size=page_size),
            )
            return

        if parsed.path == "/api/memories":
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            req_ns = (qs.get("namespace") or [""])[0]
            ok, status, reason, resolved_ns = authorize_memory_namespace(claims, manifest, req_ns)
            if not ok:
                self._send_json(status, {"error": "forbidden" if status == 403 else "unauthorized", "reason": reason})
                return
            self._send_json(
                200,
                {
                    "namespace": resolved_ns,
                    "scopeLabel": scope_label_for_namespace(resolved_ns),
                    "items": hub.memory.list_memories(resolved_ns),
                },
            )
            return

        if parsed.path == "/api/a2a/experts":
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims or not manifest:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            ch = (qs.get("channel") or [""])[0]
            q_str = (qs.get("q") or [""])[0]
            code, res = hub.a2a.list_channel_experts(claims, manifest, ch, q_str)
            self._send_json(code, res)
            return

        if parsed.path == "/api/a2a/invitations":
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims or not manifest:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            self._send_json(200, hub.a2a.list_invitations_for(claims, manifest))
            return

        if parsed.path == "/api/a2a/stats":
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims or not manifest:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            self._send_json(200, hub.a2a.get_stats_for(claims, manifest))
            return

        if parsed.path in ("/api/security/overview", "/api/security/audit-logs"):
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims or not manifest:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            can_audit = bool((manifest.get("dataScope") or {}).get("canViewAuditLog"))
            if claims.get("actorType") != "human" or not can_audit:
                reason = "agent_forbidden_l4" if claims.get("actorType") != "human" else "missing_audit_log_scope"
                # 只读 GET 403 仅落盘不广播，杜绝 GET 403 -> SSE -> GET 403 死循环
                self._audit(
                    hub,
                    claims,
                    manifest,
                    category="l4_blocked",
                    severity="critical" if claims.get("actorType") != "human" else "warning",
                    action=f"越权读取安全中心接口 {parsed.path}",
                    target=parsed.path,
                    result="blocked",
                    reason=reason,
                    detail=f"拒绝非管理员或 Agent 令牌读取安全审计数据：{reason}",
                    broadcast=False,
                    bump_version=False,
                )
                self._send_json(403, {"error": "forbidden", "reason": reason})
                return
            if parsed.path == "/api/security/overview":
                self._send_json(200, hub.security.get_overview())
                return
            cat = (qs.get("category") or [""])[0]
            sev = (qs.get("severity") or [""])[0]
            try:
                lim = int((qs.get("limit") or ["100"])[0])
            except ValueError:
                lim = 100
            self._send_json(200, hub.security.list_audit_logs(category=cat, severity=sev, limit=lim))
            return

        if parsed.path == "/events":
            device = (qs.get("device") or ["mac"])[0]
            agent_id = (qs.get("agent") or [None])[0]
            self.send_response(200)
            self._cors_headers()
            self.send_header("Content-Type", "text/event-stream; charset=utf-8")
            self.send_header("Cache-Control", "no-cache")
            self.send_header("Connection", "close")
            self.end_headers()

            q = hub.register(device, agent_id)
            try:
                while True:
                    try:
                        data = q.get(timeout=15)
                        self.wfile.write(f"data: {data}\n\n".encode("utf-8"))
                        self.wfile.flush()
                    except queue.Empty:
                        self.wfile.write(b": ping\n\n")
                        self.wfile.flush()
            except (BrokenPipeError, ConnectionResetError, OSError):
                pass
            finally:
                hub.unregister(device, q)
            return

        self._send_json(404, {"error": "not_found"})

    def do_POST(self) -> None:
        hub = self._hub()
        parsed = urllib.parse.urlparse(self.path)
        payload = self._read_json_body()

        if parsed.path == "/auth/switch-demo":
            if not demo_mode_enabled():
                self._send_json(403, {"error": "demo_mode_disabled"})
                return
            # 强制拒绝客户端传入的 actorType（防 Agent 自签人类管理员令牌）
            if "actorType" in payload and payload.get("actorType") not in (None, ""):
                self._send_json(403, {"error": "actor_type_not_allowed"})
                return
            acc_id = str(payload.get("accountId") or "").strip()
            ctx_id = payload.get("contextId")
            bundle = hub.policy.get_session_bundle(acc_id, ctx_id)
            if not bundle:
                self._send_json(404, {"error": "account_not_found"})
                return
            token, _ = hub.policy.issue_token(acc_id, bundle["activeContextId"], actor_type="human")
            bundle["token"] = token
            bundle["actorType"] = "human"
            self._send_json(200, bundle)
            return

        if parsed.path == "/auth/agent-token":
            # 只降不升（Downgrade-Only）：仅接受有效 human 令牌，仅签发 agent 令牌
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            if claims.get("actorType") != "human":
                self._send_json(403, {"error": "already_agent_cannot_reissue"})
                return
            req_ctx = payload.get("contextId") or claims.get("activeContextId")
            bundle = hub.policy.get_session_bundle(claims["accountId"], req_ctx)
            if not bundle:
                self._send_json(404, {"error": "account_not_found"})
                return
            valid_ctx_ids = {c["contextId"] for c in bundle["availableContexts"]}
            if req_ctx and req_ctx not in valid_ctx_ids:
                self._send_json(403, {"error": "context_not_allowed"})
                return
            token, _ = hub.policy.issue_token(claims["accountId"], bundle["activeContextId"], actor_type="agent")
            self._send_json(
                200,
                {
                    "token": token,
                    "actorType": "agent",
                    "accountId": claims["accountId"],
                    "activeContextId": bundle["activeContextId"],
                },
            )
            return

        if parsed.path == "/auth/session":
            claims, _, _ = self._authenticate(parsed)
            if not claims:
                self._send_json(401, {"error": "unauthorized"})
                return
            req_ctx = payload.get("contextId")
            bundle = hub.policy.get_session_bundle(claims["accountId"], claims.get("activeContextId"))
            if not bundle:
                self._send_json(401, {"error": "account_not_found"})
                return
            if req_ctx:
                valid_ctx_ids = {c["contextId"] for c in bundle["availableContexts"]}
                if req_ctx not in valid_ctx_ids:
                    self._send_json(403, {"error": "context_not_allowed"})
                    return
                bundle = hub.policy.get_session_bundle(claims["accountId"], req_ctx)
            token, _ = hub.policy.issue_token(
                claims["accountId"],
                bundle["activeContextId"],
                actor_type=claims.get("actorType", "human"),
            )
            bundle["token"] = token
            bundle["actorType"] = claims.get("actorType", "human")
            bundle["contextRevoked"] = False
            self._send_json(200, bundle)
            return

        if parsed.path == "/api/memories":
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            req_ns = payload.get("namespace")
            ok, status, reason, resolved_ns = authorize_memory_namespace(
                claims,
                manifest,
                req_ns if isinstance(req_ns, str) else None,
            )
            if not ok:
                self._send_json(status, {"error": "forbidden" if status == 403 else "unauthorized", "reason": reason})
                return
            text = str(payload.get("text") or "").strip()
            if not text:
                self._send_json(400, {"error": "empty_memory_text"})
                return
            entry, items = hub.memory.add_memory(
                resolved_ns,
                text,
                created_by=claims["accountId"],
                created_by_name=str(manifest.get("displayName") or claims["accountId"]),
                source="manual",
            )
            self._send_json(
                201,
                {
                    "namespace": resolved_ns,
                    "scopeLabel": scope_label_for_namespace(resolved_ns),
                    "entry": entry,
                    "items": items,
                },
            )
            return

        if parsed.path == "/api/permissions/handover":
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            ok, status, reason = authorize_admin_human(claims, manifest)
            if not ok:
                self._audit(
                    hub,
                    claims,
                    manifest,
                    category="l4_blocked",
                    severity="critical" if claims.get("actorType") == "agent" else "warning",
                    action="越权发起频道负责人换岗交接",
                    target=str(payload.get("channelId") or "handover"),
                    result="blocked",
                    reason=reason,
                    detail=f"拒绝非人类管理员发起换岗交接：{reason}",
                    broadcast=True,
                )
                self._send_json(status, {"error": "forbidden" if status == 403 else "unauthorized", "reason": reason})
                return
            channel_id = str(payload.get("channelId") or "").strip()
            from_id = str(payload.get("fromAccountId") or "").strip()
            to_id = str(payload.get("toAccountId") or "").strip()
            note = str(payload.get("note") or "").strip()
            code, res = hub.policy.handover_channel_lead(
                channel_id=channel_id,
                from_account_id=from_id,
                to_account_id=to_id,
                updated_by=claims["accountId"],
            )
            if code != 200:
                self._send_json(code, res)
                return
            mem_count = hub.memory.record_handover(
                channel_id=channel_id,
                from_name=str(res["fromAccount"].get("displayName") or from_id),
                to_name=str(res["toAccount"].get("displayName") or to_id),
                operator_name=str(manifest.get("displayName") or claims["accountId"]),
                note=note,
            )
            res["channelMemoryCount"] = mem_count
            self._audit(
                hub,
                claims,
                manifest,
                category="policy_change",
                severity="info",
                action=f"完成频道「{channel_id}」负责人换岗交接",
                target=f"{from_id}->{to_id}",
                result="allowed",
                reason="handover_completed",
                detail=f"旧负责人 {res['fromAccount'].get('displayName')} 已交接至 {res['toAccount'].get('displayName')}（传承记忆 {mem_count} 条）。",
                broadcast=False,
                bump_version=True,
            )
            hub.broadcast_permissions_update()
            self._send_json(200, res)
            return

        if parsed.path == "/api/a2a/route":
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims or not manifest:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            code, res = hub.a2a.evaluate_route(
                claims,
                manifest,
                target_tier=str(payload.get("targetTier") or ""),
                target_id=str(payload.get("targetId") or ""),
                channel_id=str(payload.get("channelId") or "") or None,
                invitation_id=str(payload.get("invitationId") or "") or None,
                check_limit=True,
            )
            if code in (403, 429):
                self._audit(
                    hub,
                    claims,
                    manifest,
                    category="a2a_blocked",
                    severity="warning" if code == 429 else "critical",
                    action=f"A2A 路由防火墙拦截（目标 {payload.get('targetTier')}）",
                    target=str(payload.get("targetId") or payload.get("channelId") or "a2a"),
                    result="blocked",
                    reason=str(res.get("reason") or res.get("error") or f"http_{code}"),
                    detail=f"A2A 跨层路由被拒绝（HTTP {code}）：{res.get('reason') or res.get('error')}",
                    broadcast=True,
                )
            self._send_json(code, res)
            return

        if parsed.path == "/api/a2a/invitations":
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims or not manifest:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            code, res = hub.a2a.create_invitation(
                claims,
                manifest,
                channel_id=str(payload.get("channelId") or ""),
                expert_account_id=str(payload.get("expertAccountId") or ""),
                topic=str(payload.get("topic") or ""),
                question=str(payload.get("question") or ""),
            )
            if code == 201:
                hub.broadcast_a2a_update()
            elif code in (403, 429):
                self._audit(
                    hub,
                    claims,
                    manifest,
                    category="a2a_blocked",
                    severity="warning",
                    action="拦截非法 A2A 研讨邀约创建",
                    target=str(payload.get("channelId") or "invitation"),
                    result="blocked",
                    reason=str(res.get("reason") or res.get("error") or f"http_{code}"),
                    detail=f"A2A 邀约创建被拦截（HTTP {code}）：{res.get('reason') or res.get('error')}",
                    broadcast=True,
                )
            self._send_json(code, res)
            return

        # 精确分段匹配 /api/a2a/invitations/<id>/(pre-research|submit|adopt)，先分段再 unquote 杜绝 %2F 误路由
        raw_segs = parsed.path.strip("/").split("/")
        if len(raw_segs) == 5 and raw_segs[:3] == ["api", "a2a", "invitations"]:
            inv_id = urllib.parse.unquote(raw_segs[3]).strip()
            sub_action = urllib.parse.unquote(raw_segs[4]).strip()
            if sub_action in ("pre-research", "submit", "adopt"):
                claims, manifest, context_revoked = self._authenticate(parsed)
                if not claims or not manifest:
                    self._send_json(401, {"error": "unauthorized"})
                    return
                if self._reject_if_revoked(manifest, context_revoked):
                    return
                if not inv_id:
                    self._send_json(400, {"error": "missing_invitation_id"})
                    return
                if sub_action == "pre-research":
                    code, res = hub.a2a.generate_pre_research(claims, manifest, inv_id)
                    if code == 200:
                        hub.broadcast_a2a_update()
                    elif code in (403, 429):
                        self._audit(
                            hub,
                            claims,
                            manifest,
                            category="a2a_blocked",
                            severity="warning",
                            action="拦截 A2A 预研草稿生成",
                            target=inv_id,
                            result="blocked",
                            reason=str(res.get("reason") or res.get("error") or f"http_{code}"),
                            detail=f"拒绝 pre-research（HTTP {code}）：{res.get('reason') or res.get('error')}",
                            broadcast=True,
                        )
                    self._send_json(code, res)
                    return
                if sub_action == "submit":
                    raw_final = payload.get("finalText")
                    code, res = hub.a2a.submit_expert_response(
                        claims,
                        manifest,
                        inv_id,
                        final_text=str(raw_final) if raw_final is not None else None,
                        save_to_personal_memory=bool(payload.get("saveToPersonalMemory")),
                    )
                    if code == 200 and isinstance(res.get("invitation"), dict):
                        inv = res["invitation"]
                        hub.append_seminar_message(
                            channel_id=str(inv.get("channelId") or ""),
                            expert_name=str(inv.get("expertName") or ""),
                            topic=str(inv.get("topic") or ""),
                            text=str(inv.get("finalText") or ""),
                        )
                    elif code in (403, 429):
                        self._audit(
                            hub,
                            claims,
                            manifest,
                            category="l4_blocked" if claims.get("actorType") == "agent" else "a2a_blocked",
                            severity="critical" if claims.get("actorType") == "agent" else "warning",
                            action="拦截 A2A 专家结论提交",
                            target=inv_id,
                            result="blocked",
                            reason=str(res.get("reason") or res.get("error") or f"http_{code}"),
                            detail=f"拒绝专家提交（HTTP {code}）：{res.get('reason') or res.get('error')}",
                            broadcast=True,
                        )
                    self._send_json(code, res)
                    return
                if sub_action == "adopt":
                    code, res = hub.a2a.adopt_response(claims, manifest, inv_id)
                    if code == 200:
                        hub.broadcast_a2a_update()
                    elif code in (403, 429):
                        self._audit(
                            hub,
                            claims,
                            manifest,
                            category="l4_blocked" if claims.get("actorType") == "agent" else "a2a_blocked",
                            severity="critical" if claims.get("actorType") == "agent" else "warning",
                            action="拦截 A2A 专家结论采纳",
                            target=inv_id,
                            result="blocked",
                            reason=str(res.get("reason") or res.get("error") or f"http_{code}"),
                            detail=f"拒绝采纳（HTTP {code}）：{res.get('reason') or res.get('error')}",
                            broadcast=True,
                        )
                    self._send_json(code, res)
                    return

        if parsed.path == "/api/security/approvals":
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims or not manifest:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            raw_p = payload.get("rawPayload")
            if not isinstance(raw_p, dict):
                raw_p = {
                    "actionType": str(payload.get("actionType") or ""),
                    "capability": str(payload.get("capability") or ""),
                    "action": str(payload.get("action") or ""),
                    "payloadSummary": str(payload.get("payloadSummary") or ""),
                }
            code, res = hub.security.create_approval(
                claims=claims,
                manifest=manifest,
                capability=str(payload.get("capability") or ""),
                action_type=str(payload.get("actionType") or ""),
                action_label=str(payload.get("action") or ""),
                payload_summary=str(payload.get("payloadSummary") or ""),
                raw_payload=raw_p,
            )
            if code == 201:
                hub.broadcast_security_update()
            self._send_json(code, res)
            return

        if len(raw_segs) == 5 and raw_segs[:3] == ["api", "security", "approvals"]:
            approval_id = urllib.parse.unquote(raw_segs[3]).strip()
            sub_action = urllib.parse.unquote(raw_segs[4]).strip()
            if sub_action in ("decide", "consume"):
                claims, manifest, context_revoked = self._authenticate(parsed)
                if not claims or not manifest:
                    self._send_json(401, {"error": "unauthorized"})
                    return
                if self._reject_if_revoked(manifest, context_revoked):
                    return
                if not approval_id:
                    self._send_json(400, {"error": "missing_approval_id"})
                    return
                if sub_action == "decide":
                    ok, status, reason = authorize_admin_human(claims, manifest)
                    if not ok:
                        self._audit(
                            hub,
                            claims,
                            manifest,
                            category="l4_blocked",
                            severity="critical",
                            action=f"拦截越权审批 L3 单据 {approval_id}",
                            target=approval_id,
                            result="blocked",
                            reason=reason,
                            detail=f"拒绝非人类 L0 管理员审批单据 {approval_id}：{reason}",
                            broadcast=True,
                        )
                        self._send_json(status, {"error": "forbidden" if status == 403 else "unauthorized", "reason": reason})
                        return
                    code, res = hub.security.decide_approval(
                        approval_id=approval_id,
                        decision=str(payload.get("decision") or ""),
                        decider_account_id=claims["accountId"],
                        decider_name=str(manifest.get("displayName") or claims["accountId"]),
                        decider_actor_type="human",
                    )
                    if code == 200:
                        hub.broadcast_security_update()
                    self._send_json(code, res)
                    return

                if sub_action == "consume":
                    cap = str(payload.get("capability") or "").strip()
                    atype = str(payload.get("actionType") or "").strip()
                    if not cap or cap not in set(manifest.get("capabilities") or []):
                        self._audit(
                            hub,
                            claims,
                            manifest,
                            category="l4_blocked",
                            severity="warning",
                            action=f"拦截无权限核销审批单 {approval_id}",
                            target=f"{approval_id}:{cap}",
                            result="blocked",
                            reason=f"missing_capability:{cap}",
                            detail=f"账号 {claims['accountId']} 缺少能力 {cap}，拒绝核销 {approval_id}",
                            broadcast=True,
                        )
                        self._send_json(403, {"error": "forbidden", "reason": f"missing_capability:{cap}"})
                        return
                    raw_p = payload.get("rawPayload")
                    if not isinstance(raw_p, dict):
                        raw_p = {
                            "actionType": atype,
                            "capability": cap,
                            "action": str(payload.get("action") or ""),
                            "payloadSummary": str(payload.get("payloadSummary") or ""),
                        }
                    p_hash = compute_payload_hash(atype, raw_p)
                    code, res = hub.security.consume_approval(
                        approval_id=approval_id,
                        requester_account_id=claims["accountId"],
                        requester_name=str(manifest.get("displayName") or claims["accountId"]),
                        requester_actor_type=str(claims.get("actorType") or "human"),
                        expected_capability=cap,
                        expected_action_type=atype,
                        expected_payload_hash=p_hash,
                    )
                    if code in (200, 403, 409):
                        hub.broadcast_security_update()
                    self._send_json(code, res)
                    return

        if parsed.path == "/action":
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims or not manifest:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            with hub.lock:
                room_snap = hub.snapshot()
            ok, status, reason = authorize_action(claims, manifest, payload, room_snap)
            if not ok:
                self._audit(
                    hub,
                    claims,
                    manifest,
                    category="l4_blocked" if claims.get("actorType") == "agent" else "action_blocked",
                    severity="warning",
                    action=f"拦截越权动作 {payload.get('action')}",
                    target=str(payload.get("action") or "action"),
                    result="blocked",
                    reason=reason,
                    detail=f"账号 {claims['accountId']}({claims.get('actorType')}) 发起动作被拒：{reason}",
                    broadcast=True,
                )
                self._send_json(status, {"error": "forbidden" if status == 403 else "unauthorized", "reason": reason})
                return

            resolved_cap, canonical_action_key = resolve_action_capability(payload)
            action_policy = manifest.get("actionPolicy") or {}
            risk_tier = str(action_policy.get(resolved_cap) or "L1_AUTO") if resolved_cap else "L1_AUTO"

            # Phase 4 Agent 代理令牌风险分层闸门（L4_FORBIDDEN 硬拒绝 / L3_CONFIRM 强制 HITL 确认与单锁一次性核销）
            if claims.get("actorType") == "agent" and resolved_cap:
                if risk_tier == "L4_FORBIDDEN":
                    self._audit(
                        hub,
                        claims,
                        manifest,
                        category="l4_blocked",
                        severity="critical",
                        action=f"拦截 Agent L4 禁区动作：{canonical_action_key}",
                        target=f"{resolved_cap}:{canonical_action_key}",
                        result="blocked",
                        reason="agent_forbidden_l4",
                        detail=f"能力 {resolved_cap} 已被策略设为 L4_FORBIDDEN，硬拒绝 Agent 令牌执行 {canonical_action_key}。",
                        broadcast=True,
                    )
                    self._send_json(
                        403,
                        {
                            "error": "forbidden",
                            "reason": "agent_forbidden_l4",
                            "capability": resolved_cap,
                            "actionType": canonical_action_key,
                        },
                    )
                    return

                if risk_tier == "L3_CONFIRM":
                    approval_id = str(payload.get("approvalId") or "").strip()
                    p_hash = compute_payload_hash(canonical_action_key, payload)
                    if not approval_id:
                        title_hint = str(payload.get("title") or payload.get("buttonId") or payload.get("scenarioId") or canonical_action_key)
                        code, res = hub.security.create_approval(
                            claims=claims,
                            manifest=manifest,
                            capability=resolved_cap,
                            action_type=canonical_action_key,
                            action_label=f"Agent 请求执行高危动作：{title_hint}",
                            payload_summary=f"动作 {canonical_action_key}（能力 {resolved_cap}）触发 L3_CONFIRM 闸门，等待 L0 人类管理员确认。",
                            raw_payload=payload,
                        )
                        if code == 201:
                            hub.broadcast_security_update()
                            self._send_json(
                                202,
                                {
                                    "status": "pending_approval",
                                    "error": "l3_confirm_required",
                                    "reason": "l3_confirm_required",
                                    "approval": res["approval"],
                                    "securityVersion": res["securityVersion"],
                                },
                            )
                            return
                        self._send_json(code, res)
                        return

                    # 携带 approvalId：先单锁原子核销，释放锁后再执行 hub.handle_action
                    code, res = hub.security.consume_approval(
                        approval_id=approval_id,
                        requester_account_id=claims["accountId"],
                        requester_name=str(manifest.get("displayName") or claims["accountId"]),
                        requester_actor_type="agent",
                        expected_capability=resolved_cap,
                        expected_action_type=canonical_action_key,
                        expected_payload_hash=p_hash,
                    )
                    if code != 200:
                        if code in (403, 409):
                            hub.broadcast_security_update()
                        self._send_json(code, res)
                        return

            state = hub.handle_action(payload)
            if str(payload.get("action") or "").startswith(("pdca_", "patrol_")):
                with hub.lock:
                    hub._save_pdca_state_locked()
            if claims.get("actorType") == "human" and resolved_cap in ("sandbox.dispatch", "pdca.global.manage"):
                self._audit(
                    hub,
                    claims,
                    manifest,
                    category="gateway_exec",
                    severity="info",
                    action=f"人类直接执行高危动作：{canonical_action_key}",
                    target=f"{resolved_cap}:{canonical_action_key}",
                    result="allowed",
                    reason="human_direct_exec",
                    detail=f"人类账号 {manifest.get('displayName') or claims['accountId']} 直接执行 {canonical_action_key}。",
                    broadcast=False,
                    bump_version=True,
                )
            self._send_json(200, state)
            return

        self._send_json(404, {"error": "not_found"})

    def do_PUT(self) -> None:
        hub = self._hub()
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path == "/api/security/policy":
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims or not manifest:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            ok, status, reason = authorize_admin_human(claims, manifest)
            if not ok:
                self._audit(
                    hub,
                    claims,
                    manifest,
                    category="l4_blocked",
                    severity="critical",
                    action="拦截越权修改安全边界策略",
                    target="PUT /api/security/policy",
                    result="blocked",
                    reason=reason,
                    detail=f"拒绝非人类管理员修改安全边界策略：{reason}",
                    broadcast=True,
                )
                self._send_json(status, {"error": "forbidden" if status == 403 else "unauthorized", "reason": reason})
                return
            payload = self._read_json_body()
            code, res = hub.security.update_policy(
                actor_account_id=claims["accountId"],
                actor_name=str(manifest.get("displayName") or claims["accountId"]),
                actor_type="human",
                twin_active=payload.get("twinActive") if "twinActive" in payload else None,
                boundary_id=payload.get("boundaryId") if "boundaryId" in payload else None,
                enabled=payload.get("enabled") if "enabled" in payload else None,
            )
            if code in (200, 403):
                hub.broadcast_security_update()
            self._send_json(code, res)
            return

        prefix = "/api/permissions/accounts/"
        if parsed.path.startswith(prefix):
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            ok, status, reason = authorize_admin_human(claims, manifest)
            if not ok:
                self._audit(
                    hub,
                    claims,
                    manifest,
                    category="l4_blocked",
                    severity="critical",
                    action="拦截越权修改账号权限配置",
                    target=parsed.path,
                    result="blocked",
                    reason=reason,
                    detail=f"拒绝非人类管理员修改账号权限：{reason}",
                    broadcast=True,
                )
                self._send_json(status, {"error": "forbidden" if status == 403 else "unauthorized", "reason": reason})
                return
            target_id = urllib.parse.unquote(parsed.path[len(prefix):]).strip("/")
            if not target_id:
                self._send_json(400, {"error": "missing_account_id"})
                return
            payload = self._read_json_body()
            updated = hub.policy.update_account(
                target_id,
                roles=payload.get("roles"),
                capability_overrides=payload.get("capabilityOverrides"),
                autonomy_overrides=payload.get("autonomyOverrides"),
                updated_by=claims["accountId"],
            )
            if not updated:
                self._send_json(404, {"error": "account_not_found"})
                return
            self._audit(
                hub,
                claims,
                manifest,
                category="policy_change",
                severity="info",
                action=f"修改账号权限配置：{updated.get('displayName') or target_id}",
                target=target_id,
                result="allowed",
                reason="account_permissions_updated",
                detail=f"L0 人类管理员 {manifest.get('displayName') or claims['accountId']} 更新了 {target_id} 的角色/能力/自主等级覆盖。",
                broadcast=False,
                bump_version=True,
            )
            hub.broadcast_permissions_update()
            self._send_json(200, updated)
            return

        self._send_json(404, {"error": "not_found"})

    def do_DELETE(self) -> None:
        hub = self._hub()
        parsed = urllib.parse.urlparse(self.path)
        qs = urllib.parse.parse_qs(parsed.query)
        prefix = "/api/memories/"
        if parsed.path.startswith(prefix):
            claims, manifest, context_revoked = self._authenticate(parsed)
            if not claims:
                self._send_json(401, {"error": "unauthorized"})
                return
            if self._reject_if_revoked(manifest, context_revoked):
                return
            req_ns = (qs.get("namespace") or [""])[0]
            ok, status, reason, resolved_ns = authorize_memory_namespace(claims, manifest, req_ns)
            if not ok:
                self._send_json(status, {"error": "forbidden" if status == 403 else "unauthorized", "reason": reason})
                return
            mem_id = urllib.parse.unquote(parsed.path[len(prefix):]).strip("/")
            if not mem_id:
                self._send_json(400, {"error": "missing_memory_id"})
                return
            del_status, items = hub.memory.delete_memory(resolved_ns, mem_id)
            if del_status == "cross_namespace":
                self._send_json(403, {"error": "forbidden", "reason": "memory_belongs_to_other_namespace"})
                return
            if del_status == "not_found":
                self._send_json(404, {"error": "memory_not_found"})
                return
            self._send_json(
                200,
                {
                    "namespace": resolved_ns,
                    "scopeLabel": scope_label_for_namespace(resolved_ns),
                    "deletedId": mem_id,
                    "items": items,
                },
            )
            return

        self._send_json(404, {"error": "not_found"})


class ThreadingHTTPServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True
    allow_reuse_address = True


if __name__ == "__main__":
    hub = get_hub()
    srv = ThreadingHTTPServer((HOST, PORT), HubHandler)
    print(
        f"Jiaxian Multi-Device Hub (13 Scenarios · 1+1 · {len(hub.policy.accounts)} Accounts) listening on http://{HOST}:{PORT} (LAN IP: {hub.lan_ip})",
        flush=True,
    )
    srv.serve_forever()
