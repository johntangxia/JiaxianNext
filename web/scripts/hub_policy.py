#!/usr/bin/env python3
"""
稼先社区统一多智能体权限与策略引擎（Phase 1 · 纯 Python 无副作用模块）。

- 100% 脱离线程/端口/子进程副作用，支持毫秒级 unittest 重复执行。
- 唯一事实源（Single Source of Truth）：
  1) 11 项标准 CapabilityId 与 L1–L4 风险闸门
  2) 417 个确定性零重名默认账号（1 管理员 + 26 频道负责人 + 130 认证专家 + 260 普通用户）
  3) HMAC-SHA256 Bearer 会话令牌签发与验签
  4) 23 个 Hub /action 的前置鉴权矩阵（含 step 的 Mac vs 手机防提权拆分）
  5) L4_FORBIDDEN 服务端硬隔离（强制 actorType == "human"）
  6) 线程锁 + tempfile + os.replace 原子落盘持久化
"""
from __future__ import annotations

import base64
import copy
import hashlib
import hmac
import json
import os
import secrets
import tempfile
import threading
import time
from datetime import datetime, timezone
from typing import Any

# ---------------------------------------------------------------------------
# 1. 26 个领域频道权威元数据（与 agent_catalog.dart / roster.ts / multi_device_hub.py 严格一致）
# ---------------------------------------------------------------------------
CHANNELS: list[dict[str, str]] = [
    {"id": "semiconductor", "name": "半导体", "mascotTitle": "晶圆小白熊", "district": "device-auto"},
    {"id": "compute", "name": "计算", "mascotTitle": "昇腾小机器人", "district": "ict"},
    {"id": "lab-2012", "name": "2012", "mascotTitle": "科学家小兔", "district": "research"},
    {"id": "terminal", "name": "终端", "mascotTitle": "三折叠小熊猫", "district": "device-auto"},
    {"id": "trending", "name": "热点", "mascotTitle": "火焰小凤凰", "district": "media"},
    {"id": "videos", "name": "视频", "mascotTitle": "导演小羊驼", "district": "media"},
    {"id": "live", "name": "直播", "mascotTitle": "主播小海豹", "district": "media"},
    {"id": "cloud", "name": "华为云", "mascotTitle": "宇航小考拉", "district": "cloud-ai"},
    {"id": "ai-rd", "name": "AI研发", "mascotTitle": "神经网络小狐狸", "district": "cloud-ai"},
    {"id": "ai-learning", "name": "AI学习", "mascotTitle": "学士小企鹅", "district": "cloud-ai"},
    {"id": "wireless", "name": "无线", "mascotTitle": "5G-A 小长颈鹿", "district": "ict"},
    {"id": "storage", "name": "存储", "mascotTitle": "硬盘小仓鼠", "district": "ict"},
    {"id": "datacom", "name": "数通", "mascotTitle": "光纤小章鱼", "district": "ict"},
    {"id": "optical", "name": "光", "mascotTitle": "水晶小水母", "district": "ict"},
    {"id": "core-net", "name": "云核", "mascotTitle": "调度云朵精灵", "district": "ict"},
    {"id": "adn", "name": "ADN", "mascotTitle": "雷达小猫头鹰", "district": "ict"},
    {"id": "automotive", "name": "智能汽车", "mascotTitle": "智驾 Q 版小车", "district": "device-auto"},
    {"id": "energy", "name": "能源", "mascotTitle": "光伏闪电小狮", "district": "energy-mfg"},
    {"id": "manufacturing", "name": "制造", "mascotTitle": "机械臂小河狸", "district": "energy-mfg"},
    {"id": "supply-chain", "name": "供应链", "mascotTitle": "物流小袋鼠", "district": "energy-mfg"},
    {"id": "quality", "name": "质量", "mascotTitle": "侦探三花猫", "district": "energy-mfg"},
    {"id": "service-software", "name": "服务软件", "mascotTitle": "极客小浣熊", "district": "service"},
    {"id": "delivery", "name": "交付服务", "mascotTitle": "一线小象", "district": "service"},
    {"id": "strategy", "name": "战略", "mascotTitle": "船长小海豚", "district": "research"},
    {"id": "ip", "name": "知识产权", "mascotTitle": "专利盾小龙", "district": "research"},
    {"id": "overseas", "name": "海外研究所", "mascotTitle": "环球小松鼠", "district": "research"},
]
CHANNEL_BY_ID: dict[str, dict[str, str]] = {c["id"]: c for c in CHANNELS}

# ---------------------------------------------------------------------------
# 2. 11 项标准能力位与 L1–L4 风险枚举
# ---------------------------------------------------------------------------
AUTONOMY_LEVELS = ("L1_AUTO", "L2_DRAFT", "L3_CONFIRM", "L4_FORBIDDEN")

CAPABILITY_CATALOG: list[dict[str, str]] = [
    {
        "id": "analytics.global.read",
        "label": "全站运营大盘查看",
        "group": "运营分析",
        "defaultAutonomy": "L1_AUTO",
        "desc": "查看全站运营分析看板、全站告警、部门渗透率与红黑榜",
    },
    {
        "id": "analytics.channel.read",
        "label": "本频道指标查看",
        "group": "运营分析",
        "defaultAutonomy": "L1_AUTO",
        "desc": "查看归属频道指标、频道详情与本频道热帖",
    },
    {
        "id": "sandbox.view",
        "label": "练秋湖沙盘查看",
        "group": "多智能体协同",
        "defaultAutonomy": "L1_AUTO",
        "desc": "访问练秋湖多智能体协同沙盘与查看受邀协同消息",
    },
    {
        "id": "sandbox.dispatch",
        "label": "跨频道总控派单与拍板",
        "group": "多智能体协同",
        "defaultAutonomy": "L3_CONFIRM",
        "desc": "发起跨频道/跨领域场景切换、派单、Mac 端控制动作、仲裁、拍板与重置",
    },
    {
        "id": "sandbox.demo_seat",
        "label": "三机演练席位跟随",
        "group": "多智能体协同",
        "defaultAutonomy": "L1_AUTO",
        "desc": "允许真机在显式开启「演练席位跟随」时随 13 场景映射演示席位",
    },
    {
        "id": "pdca.global.manage",
        "label": "全站 PDCA 闭环与定时巡检",
        "group": "PDCA 闭环",
        "defaultAutonomy": "L3_CONFIRM",
        "desc": "创建/派发/复盘/闭环全站 PDCA 及配置/触发定时巡检",
    },
    {
        "id": "pdca.channel.execute",
        "label": "频道 PDCA 与 1+1 执行签收",
        "group": "PDCA 闭环",
        "defaultAutonomy": "L2_DRAFT",
        "desc": "响应本频道 PDCA/协同步骤、1+1 签收、设置搭档模式与发言",
    },
    {
        "id": "seminar.invite_expert",
        "label": "邀请本领域专家研讨",
        "group": "课题研讨",
        "defaultAutonomy": "L2_DRAFT",
        "desc": "1+1 邀请本领域专家进入跨领域课题研讨",
    },
    {
        "id": "seminar.participate",
        "label": "受邀参与课题研讨",
        "group": "课题研讨",
        "defaultAutonomy": "L1_AUTO",
        "desc": "受邀参与课题研讨并在研讨室中发言响应",
    },
    {
        "id": "personal.assistant",
        "label": "个人智能助手与皮肤",
        "group": "个人分身",
        "defaultAutonomy": "L1_AUTO",
        "desc": "使用个人助手导读、笔记整理、对话与自选基础萌宠",
    },
    {
        "id": "admin.permissions.manage",
        "label": "账号与 Agent 权限管理",
        "group": "系统治理",
        "defaultAutonomy": "L4_FORBIDDEN",
        "desc": "仅限人类社区管理员配置账号与 Agent 权限（永不入 Agent 工具表）",
    },
]
CAPABILITY_IDS: set[str] = {c["id"] for c in CAPABILITY_CATALOG}
DEFAULT_AUTONOMY: dict[str, str] = {c["id"]: c["defaultAutonomy"] for c in CAPABILITY_CATALOG}

ROLE_TEMPLATES: dict[str, list[str]] = {
    "community_admin": [c["id"] for c in CAPABILITY_CATALOG],
    "channel_lead": [
        "analytics.channel.read",
        "sandbox.view",
        "sandbox.demo_seat",
        "pdca.channel.execute",
        "seminar.invite_expert",
        "seminar.participate",
        "personal.assistant",
    ],
    "expert": [
        "sandbox.view",
        "seminar.participate",
        "personal.assistant",
    ],
    "member": [
        "personal.assistant",
    ],
}

# Mac 端专属控制动作，绝不可被 channel_lead 越权触发
MAC_CONTROL_BUTTONS: set[str] = {
    "start",
    "arbitrate",
    "approve",
    "reject",
    "restart",
    "l5_assign",
    "rs_converge",
}
DISPATCH_ACTIONS: set[str] = {
    "switch_scenario",
    "reset",
    "mac_dispatch",
    "mac_arbitrate",
    "mac_decide",
    "assist",
}
PDCA_GLOBAL_ACTIONS: set[str] = {
    "pdca_create",
    "pdca_dispatch",
    "pdca_check",
    "pdca_act",
    "patrol_run",
    "patrol_config",
    "patrol_accept",
    "patrol_dismiss",
}
CHANNEL_EXEC_ACTIONS: set[str] = {
    "set_partner",
    "set_mode",
    "human_speak",
    "device_self_check",
    "iphone_consult",
    "android_reply",
    "device_ack",
}

# ---------------------------------------------------------------------------
# 3. 确定性零重名 417 个默认社区账号生成器
#    1 社区管理员 (L0) + 26 频道负责人 (L1) + 130 认证专家 (L2+) + 260 普通用户 (L2) = 417
# ---------------------------------------------------------------------------
_SURNAMES = [
    "陈", "周", "陆", "叶", "顾", "沈", "苏", "赵", "林", "何",
    "徐", "许", "宋", "韩", "唐", "冯", "曹", "彭", "曾", "肖",
    "田", "董", "袁", "潘", "于", "蒋", "蔡", "余", "杜", "程",
    "魏", "吕", "丁", "任", "姚", "卢", "傅", "钟", "姜", "崔",
    "谭", "廖", "范", "汪", "石", "金", "韦", "贾", "夏", "方",
    "邹", "熊", "孟", "秦", "白", "江", "阎", "薛", "尹", "段",
]
_GIVEN_A = [
    "明", "知", "承", "清", "远", "叙", "嘉", "思", "景", "文",
    "致", "若", "星", "宇", "博", "泽", "彦", "修", "启", "云",
    "子", "安", "浩", "晨", "锦", "逸", "书", "哲", "锐", "朗",
]
_GIVEN_B = [
    "轩", "行", "安", "和", "航", "白", "瑶", "晴", "毅", "远",
    "辰", "然", "霖", "凡", "宁", "川", "洋", "峰", "越", "鸣",
    "帆", "辉", "欣", "妍", "洁", "琪", "悦", "琳", "薇", "语",
    "博", "谦", "衡", "睿", "城", "瑞", "恒", "松", "涛", "骏",
]

# 精选核心具名账号，保持与既有社区/演示人物无缝衔接
_PINNED_NAMES: dict[str, str] = {
    "acc_admin_01": "林致远",
    "acc_lead_semiconductor": "陈明轩",
    "acc_lead_compute": "周毅",
    "acc_lead_ai-rd": "陆知行",
    "acc_lead_terminal": "叶明瑶",
    "acc_lead_automotive": "顾承安",
    "acc_expert_ai-rd_01": "何叙白",
    "acc_expert_semiconductor_01": "沈清和",
    "acc_member_ai-rd_01": "苏晴",
    "acc_member_semiconductor_01": "赵远航",
}

_EXPERT_TITLES = [
    "钻石认证专家",
    "首席技术专家",
    "金牌架构专家",
    "资深领域专家",
    "特邀课题专家",
]
_MEMBER_TITLES = [
    "社区全栈开发者",
    "系统架构工程师",
    "研发工程师",
    "算法工程师",
    "社区贡献者",
    "技术专栏作者",
    "一线交付工程师",
    "平台开发工程师",
    "前沿技术探索者",
    "新入驻工程师",
]

FEATURED_DEMO_ACCOUNT_IDS: list[str] = [
    "acc_admin_01",
    "acc_lead_semiconductor",
    "acc_lead_compute",
    "acc_lead_ai-rd",
    "acc_lead_terminal",
    "acc_expert_ai-rd_01",
    "acc_expert_semiconductor_01",
    "acc_member_ai-rd_01",
]


def _build_name_pool(reserved: set[str]) -> list[str]:
    pool: list[str] = []
    seen = set(reserved)
    # 生成足够多的真实感 3 字中文姓名（确保确定性且零重名）
    for i, a in enumerate(_GIVEN_A):
        for j, b in enumerate(_GIVEN_B):
            if a == b:
                continue
            s = _SURNAMES[(i * 7 + j * 13) % len(_SURNAMES)]
            name = f"{s}{a}{b}"
            if name not in seen:
                seen.add(name)
                pool.append(name)
                if len(pool) >= 600:
                    return pool
    return pool


def build_default_accounts() -> dict[str, dict[str, Any]]:
    """确定性生成 417 个默认社区账号（1 管理员 + 26 频道负责人 + 130 认证专家 + 260 普通用户）。"""
    reserved = set(_PINNED_NAMES.values())
    pool = _build_name_pool(reserved)
    cursor = 0

    def pick_name(acc_id: str) -> str:
        nonlocal cursor
        if acc_id in _PINNED_NAMES:
            return _PINNED_NAMES[acc_id]
        name = pool[cursor]
        cursor += 1
        return name

    now_iso = "2026-12-11T00:00:00Z"
    accounts: dict[str, dict[str, Any]] = {}

    # 1. 社区管理员 (L0) — 1 人
    accounts["acc_admin_01"] = {
        "accountId": "acc_admin_01",
        "displayName": pick_name("acc_admin_01"),
        "title": "社区总负责人 · 社区管理员",
        "primaryChannel": "xiaojia",
        "roles": ["community_admin", "member"],
        "capabilityOverrides": {"grant": [], "revoke": []},
        "autonomyOverrides": {},
        "updatedAt": now_iso,
        "updatedBy": "system",
    }

    # 2. 频道负责人 (L1) — 26 人（每频道 1 人）
    for ch in CHANNELS:
        cid = ch["id"]
        cname = ch["name"]
        acc_id = f"acc_lead_{cid}"
        accounts[acc_id] = {
            "accountId": acc_id,
            "displayName": pick_name(acc_id),
            "title": f"{cname}频道负责人",
            "primaryChannel": cid,
            "roles": [f"channel_lead:{cid}", "member"],
            "capabilityOverrides": {"grant": [], "revoke": []},
            "autonomyOverrides": {},
            "updatedAt": now_iso,
            "updatedBy": "system",
        }

    # 3. 认证专家 (L2+) — 130 人（26 领域 × 5 人）
    for ch in CHANNELS:
        cid = ch["id"]
        cname = ch["name"]
        for idx in range(1, 6):
            acc_id = f"acc_expert_{cid}_{idx:02d}"
            accounts[acc_id] = {
                "accountId": acc_id,
                "displayName": pick_name(acc_id),
                "title": f"{cname}{_EXPERT_TITLES[idx - 1]}",
                "primaryChannel": cid,
                "roles": [f"expert:{cid}", "member"],
                "capabilityOverrides": {"grant": [], "revoke": []},
                "autonomyOverrides": {},
                "updatedAt": now_iso,
                "updatedBy": "system",
            }

    # 4. 普通用户 (L2) — 260 人（26 领域 × 10 人）
    for ch in CHANNELS:
        cid = ch["id"]
        cname = ch["name"]
        for idx in range(1, 11):
            acc_id = f"acc_member_{cid}_{idx:02d}"
            accounts[acc_id] = {
                "accountId": acc_id,
                "displayName": pick_name(acc_id),
                "title": f"{cname}{_MEMBER_TITLES[idx - 1]}",
                "primaryChannel": cid,
                "roles": ["member"],
                "capabilityOverrides": {"grant": [], "revoke": []},
                "autonomyOverrides": {},
                "updatedAt": now_iso,
                "updatedBy": "system",
            }

    return accounts


# ---------------------------------------------------------------------------
# 4. Context & PermissionManifest 计算
# ---------------------------------------------------------------------------
def _parse_roles(roles: list[str]) -> tuple[bool, list[str], list[str]]:
    is_admin = "community_admin" in roles
    lead_channels: list[str] = []
    expert_channels: list[str] = []
    for r in roles:
        if r.startswith("channel_lead:"):
            cid = r.split(":", 1)[1]
            if cid in CHANNEL_BY_ID and cid not in lead_channels:
                lead_channels.append(cid)
        elif r.startswith("expert:"):
            cid = r.split(":", 1)[1]
            if cid in CHANNEL_BY_ID and cid not in expert_channels:
                expert_channels.append(cid)
    return is_admin, lead_channels, expert_channels


def classify_account_role_bucket(account: dict[str, Any]) -> str:
    """返回账号最高角色桶：admin / lead / expert / member。"""
    is_admin, lead_channels, expert_channels = _parse_roles(account.get("roles") or [])
    if is_admin:
        return "admin"
    if lead_channels:
        return "lead"
    if expert_channels:
        return "expert"
    return "member"


def role_tier_label(bucket: str) -> str:
    return {
        "admin": "管理员 (L0)",
        "lead": "频道负责人 (L1)",
        "expert": "认证专家 (L2+)",
        "member": "普通用户 (L2)",
    }.get(bucket, "普通用户 (L2)")


def compute_contexts(account: dict[str, Any]) -> list[dict[str, Any]]:
    acc_id = account["accountId"]
    display_name = account.get("displayName", acc_id)
    is_admin, lead_channels, expert_channels = _parse_roles(account.get("roles") or [])
    contexts: list[dict[str, Any]] = []

    if is_admin:
        contexts.append({
            "contextId": "global:xiaojia",
            "tier": "L0_GLOBAL",
            "label": "小稼 · 全站总控",
            "channelId": None,
            "memoryNamespace": "global",
        })

    for cid in lead_channels:
        ch = CHANNEL_BY_ID[cid]
        contexts.append({
            "contextId": f"channel:{cid}",
            "tier": "L1_CHANNEL",
            "label": f"{ch['name']} Agent · {ch['mascotTitle']}",
            "channelId": cid,
            "memoryNamespace": f"channel:{cid}",
        })

    expert_tag = " · 认证专家" if expert_channels else ""
    contexts.append({
        "contextId": f"personal:{acc_id}",
        "tier": "L2_PERSONAL",
        "label": f"{display_name}的个人分身{expert_tag}",
        "channelId": expert_channels[0] if expert_channels else None,
        "memoryNamespace": f"personal:{acc_id}",
    })
    return contexts


def default_context_id(account: dict[str, Any]) -> str:
    ctxs = compute_contexts(account)
    return ctxs[0]["contextId"]


def is_context_valid_for_account(account: dict[str, Any], context_id: str | None) -> bool:
    if not context_id:
        return False
    valid_ids = {c["contextId"] for c in compute_contexts(account)}
    return context_id in valid_ids


def compute_manifest(
    account: dict[str, Any],
    context_id: str | None = None,
    permissions_version: int = 1,
) -> dict[str, Any]:
    acc_id = account["accountId"]
    display_name = account.get("displayName", acc_id)
    roles = list(account.get("roles") or ["member"])
    is_admin, lead_channels, expert_channels = _parse_roles(roles)

    contexts = compute_contexts(account)
    ctx_map = {c["contextId"]: c for c in contexts}
    active_ctx = ctx_map.get(context_id or "") or contexts[0]
    cid = active_ctx["contextId"]
    tier = active_ctx["tier"]

    caps: set[str] = set()
    if tier == "L0_GLOBAL" and is_admin:
        caps.update(ROLE_TEMPLATES["community_admin"])
        data_scope = {
            "level": "all",
            "channelIds": ["*"],
            "canViewGlobalMetrics": True,
            "canViewAuditLog": True,
        }
        ui_profile = {
            "agentName": "小稼",
            "roleTitle": "稼先社区总控智能体",
            "mascotType": "xiaojia",
            "mascotId": "corgi",
            "allowSkinPicker": True,
            "allowedTabs": ["feed", "chat", "pdca", "skills", "brain"],
            "defaultQuickPrompts": [
                "全站今日运营大盘异动诊断",
                "触发 26 领域频道定时巡检并生成 PDCA 方案",
                "汇总跨领域 AI 战略研讨最新进展",
            ],
        }
    elif tier == "L1_CHANNEL" and active_ctx.get("channelId") in lead_channels:
        ch_id = active_ctx["channelId"]
        ch = CHANNEL_BY_ID[ch_id]
        caps.update(ROLE_TEMPLATES["channel_lead"])
        data_scope = {
            "level": "channel",
            "channelIds": [ch_id],
            "canViewGlobalMetrics": False,
            "canViewAuditLog": False,
        }
        ui_profile = {
            "agentName": f"{ch['name']} Agent",
            "roleTitle": f"{ch['name']}频道负责人 1+1 搭档 · {ch['mascotTitle']}",
            "mascotType": "channel",
            "mascotId": ch_id,
            "allowSkinPicker": False,
            "allowedTabs": ["feed", "chat", "pdca", "skills", "brain"],
            "defaultQuickPrompts": [
                f"播报{ch['name']}频道近 4 天访问趋势与置顶热帖",
                f"邀请{ch['name']}领域专家进入 1+1 课题研讨",
                f"检查{ch['name']}频道待签收的协同与 PDCA 任务",
            ],
        }
    else:
        # L2_PERSONAL (普通用户 / 认证专家，或管理员/频道负责人切到个人分身)
        caps.update(ROLE_TEMPLATES["member"])
        if expert_channels:
            caps.update(ROLE_TEMPLATES["expert"])
        data_scope = {
            "level": "self",
            "channelIds": list(expert_channels),
            "canViewGlobalMetrics": False,
            "canViewAuditLog": False,
        }
        ui_profile = {
            "agentName": f"{display_name}的个人分身",
            "roleTitle": "认证专家个人分身" if expert_channels else "稼先社区个人助手",
            "mascotType": "personal",
            "mascotId": "corgi",
            "allowSkinPicker": True,
            "allowedTabs": ["feed", "chat", "skills", "brain"],
            "defaultQuickPrompts": [
                "生成今日 3 分钟社区精选干货简报",
                "对比我收藏夹里的核心技术帖子并沉淀笔记",
                "帮我把这段技术笔记润色成社区专栏草稿",
            ],
        }

    # 应用管理员单账号精细能力覆写
    overrides = account.get("capabilityOverrides") or {}
    for g in overrides.get("grant") or []:
        if g in CAPABILITY_IDS:
            caps.add(g)
    for r in overrides.get("revoke") or []:
        caps.discard(r)

    # 若通过覆盖授予了 analytics.global.read，同步放开 canViewGlobalMetrics
    if "analytics.global.read" in caps:
        data_scope["canViewGlobalMetrics"] = True
        if data_scope["level"] != "all":
            data_scope["level"] = "all"
            data_scope["channelIds"] = ["*"]
    else:
        data_scope["canViewGlobalMetrics"] = False

    if "admin.permissions.manage" in caps:
        data_scope["canViewAuditLog"] = True
    else:
        data_scope["canViewAuditLog"] = False

    # 动态修订 allowedTabs
    tabs = ["feed", "chat"]
    if "pdca.global.manage" in caps or "pdca.channel.execute" in caps:
        tabs.append("pdca")
    tabs.extend(["skills", "brain"])
    ui_profile["allowedTabs"] = tabs

    # 风险闸门策略（叠加单账号覆盖）
    action_policy: dict[str, str] = {}
    auto_overrides = account.get("autonomyOverrides") or {}
    for cap_id in sorted(caps):
        ov = auto_overrides.get(cap_id)
        if cap_id == "admin.permissions.manage":
            # 铁律：权限管理永为 L4_FORBIDDEN（禁止 Agent 代操）
            action_policy[cap_id] = "L4_FORBIDDEN"
        elif ov in AUTONOMY_LEVELS:
            action_policy[cap_id] = ov
        else:
            action_policy[cap_id] = DEFAULT_AUTONOMY.get(cap_id, "L1_AUTO")

    return {
        "accountId": acc_id,
        "displayName": display_name,
        "title": account.get("title", ""),
        "roleBucket": classify_account_role_bucket(account),
        "roleTierLabel": role_tier_label(classify_account_role_bucket(account)),
        "contextId": cid,
        "tier": tier,
        "manifestVersion": permissions_version,
        "memoryNamespace": active_ctx["memoryNamespace"],
        "dataScope": data_scope,
        "capabilities": sorted(caps),
        "actionPolicy": action_policy,
        "uiProfile": ui_profile,
    }


# ---------------------------------------------------------------------------
# 5. HMAC-SHA256 会话令牌与 23 Action 鉴权函数
# ---------------------------------------------------------------------------
def _b64url_encode(raw: bytes) -> str:
    return base64.urlsafe_b64encode(raw).rstrip(b"=").decode("ascii")


def _b64url_decode(raw: str) -> bytes:
    pad = "=" * ((4 - len(raw) % 4) % 4)
    return base64.urlsafe_b64decode(raw + pad)


def authorize_admin_human(
    claims: dict[str, Any] | None,
    manifest: dict[str, Any] | None,
) -> tuple[bool, int, str]:
    """L4_FORBIDDEN 硬隔离：仅允许有效人类管理员调用权限配置接口。"""
    if not claims or not manifest:
        return False, 401, "missing_or_invalid_token"
    if claims.get("actorType") != "human":
        return False, 403, "agent_forbidden_l4"
    if "admin.permissions.manage" not in (manifest.get("capabilities") or []):
        return False, 403, "missing_capability:admin.permissions.manage"
    return True, 200, "ok"


def resolve_action_capability(payload: dict[str, Any]) -> tuple[str | None, str]:
    """单一事实来源：将 /action 请求解析为 (标准 capability_id, canonical_action_key)。

    同时服务于 authorize_action 23-Action 权限矩阵与 Phase 4 的 L3_CONFIRM / L4_FORBIDDEN 风险闸门，
    确保 step(device=='mac' 或 MAC_CONTROL_BUTTONS) 与 CHANNEL_EXEC_ACTIONS(device=='mac') 无绕过盲区。
    """
    action = str(payload.get("action") or "").strip()
    if not action:
        return None, ""

    if action in DISPATCH_ACTIONS:
        return "sandbox.dispatch", action

    if action in PDCA_GLOBAL_ACTIONS:
        return "pdca.global.manage", action

    if action == "set_agent":
        return "sandbox.demo_seat", "set_agent"

    if action == "step":
        dev = str(payload.get("device") or "").strip()
        btn = str(payload.get("buttonId") or "").strip()
        if dev == "mac" or btn in MAC_CONTROL_BUTTONS:
            return "sandbox.dispatch", f"step:mac:{btn}"
        if dev in ("iphone", "android", "harmony"):
            return "pdca.channel.execute", f"step:{dev}:{btn}"
        return None, f"step:{dev}:{btn}"

    if action in CHANNEL_EXEC_ACTIONS:
        dev = str(payload.get("device") or "").strip()
        if action == "iphone_consult":
            dev = "iphone"
        elif action == "android_reply":
            dev = "android"
        if dev == "mac":
            return "sandbox.dispatch", f"{action}:mac"
        return "pdca.channel.execute", f"{action}:{dev or 'iphone'}"

    return None, action


def authorize_action(
    claims: dict[str, Any] | None,
    manifest: dict[str, Any] | None,
    payload: dict[str, Any],
    room_state: dict[str, Any],
) -> tuple[bool, int, str]:
    """覆盖 multi_device_hub.py 全部 23 个 /action 的前置鉴权矩阵。"""
    if not claims or not manifest:
        return False, 401, "missing_or_invalid_token"

    action = str(payload.get("action") or "").strip()
    caps = set(manifest.get("capabilities") or [])
    tier = manifest.get("tier")
    scope_channels = set((manifest.get("dataScope") or {}).get("channelIds") or [])
    participants = set(room_state.get("participants") or [])
    devices = room_state.get("devices") or {}

    resolved_cap, _ = resolve_action_capability(payload)

    # 1. 场景调度与总控（6 项）及 Mac 控台 step / channel_exec(mac)
    if resolved_cap == "sandbox.dispatch":
        if "sandbox.dispatch" in caps:
            return True, 200, "ok"
        return False, 403, "missing_capability:sandbox.dispatch"

    # 2. PDCA 全站与定时巡检（8 项）
    if resolved_cap == "pdca.global.manage":
        if "pdca.global.manage" in caps:
            return True, 200, "ok"
        return False, 403, "missing_capability:pdca.global.manage"

    # 3. 设备席位与频道绑定（1 项）
    if action == "set_agent":
        target_aid = str(payload.get("agentId") or "")
        if "sandbox.dispatch" in caps:
            return True, 200, "ok"
        if "sandbox.demo_seat" in caps:
            return True, 200, "ok"
        if "pdca.channel.execute" in caps and target_aid in scope_channels:
            return True, 200, "ok"
        return False, 403, "missing_capability:sandbox.demo_seat"

    # 4. 手机端 step 与频道协同 1+1 响应（保留 seminar.participate 兼容性校验）
    if resolved_cap == "pdca.channel.execute":
        dev = str(payload.get("device") or "")
        if action == "iphone_consult":
            dev = "iphone"
        elif action == "android_reply":
            dev = "android"
        return _check_channel_exec_scope(caps, tier, scope_channels, participants, devices, dev or "iphone")

    if action == "step":
        return False, 403, "invalid_step_device"

    return False, 403, f"unknown_or_forbidden_action:{action}"


def _check_channel_exec_scope(
    caps: set[str],
    tier: str | None,
    scope_channels: set[str],
    participants: set[str],
    devices: dict[str, Any],
    dev: str,
) -> tuple[bool, int, str]:
    if not ({"pdca.channel.execute", "seminar.participate"} & caps):
        return False, 403, "missing_capability:pdca.channel.execute"
    if tier == "L0_GLOBAL" or "*" in scope_channels or "sandbox.demo_seat" in caps:
        return True, 200, "ok"
    dev_agent = str((devices.get(dev) or {}).get("agentId") or "")
    if dev_agent and (dev_agent in scope_channels or bool(scope_channels & participants)):
        return True, 200, "ok"
    return False, 403, f"out_of_channel_scope:{dev_agent}"


# ---------------------------------------------------------------------------
# 6. PolicyStore：线程安全 + 原子落盘 + 令牌签发 + 417 账号分页检索 + 文档导出
# ---------------------------------------------------------------------------
def atomic_write_json(path: str, data: Any) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    fd, tmp_path = tempfile.mkstemp(prefix=".tmp_", suffix=".json", dir=os.path.dirname(path))
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False, indent=2)
            f.flush()
            os.fsync(f.fileno())
        os.replace(tmp_path, path)
    finally:
        if os.path.exists(tmp_path):
            try:
                os.unlink(tmp_path)
            except OSError:
                pass


class PolicyStore:
    def __init__(self, data_dir: str | None = None) -> None:
        default_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)), "data")
        self.data_dir = data_dir or default_dir
        self.state_path = os.path.join(self.data_dir, "permissions_state.json")
        self.secret_path = os.path.join(self.data_dir, ".hub_secret")
        self._lock = threading.Lock()
        self._secret = self._load_or_create_secret()
        self.permissions_version: int = 1
        self.accounts: dict[str, dict[str, Any]] = {}
        self._load_or_seed()

    def _load_or_create_secret(self) -> bytes:
        os.makedirs(self.data_dir, exist_ok=True)
        if os.path.exists(self.secret_path):
            try:
                with open(self.secret_path, "r", encoding="utf-8") as f:
                    raw = f.read().strip()
                if len(raw) >= 32:
                    return raw.encode("utf-8")
            except OSError:
                pass
        secret_hex = secrets.token_hex(32)
        fd = os.open(self.secret_path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(secret_hex)
        return secret_hex.encode("utf-8")

    def _load_or_seed(self) -> None:
        if os.path.exists(self.state_path):
            try:
                with open(self.state_path, "r", encoding="utf-8") as f:
                    saved = json.load(f)
                if isinstance(saved, dict) and isinstance(saved.get("accounts"), dict) and len(saved["accounts"]) >= 1:
                    self.permissions_version = int(saved.get("permissionsVersion") or 1)
                    self.accounts = saved["accounts"]
                    return
            except Exception:
                pass
        self.permissions_version = 1
        self.accounts = build_default_accounts()
        self._save_locked()

    def _save_locked(self) -> None:
        atomic_write_json(
            self.state_path,
            {
                "permissionsVersion": self.permissions_version,
                "accounts": self.accounts,
            },
        )

    def issue_token(
        self,
        account_id: str,
        context_id: str | None = None,
        *,
        actor_type: str = "human",
        ttl_seconds: int = 86400,
    ) -> tuple[str, dict[str, Any]]:
        with self._lock:
            acc = self.accounts.get(account_id)
            if not acc:
                raise KeyError(account_id)
            contexts = compute_contexts(acc)
            valid_ids = {c["contextId"] for c in contexts}
            active_ctx = context_id if context_id in valid_ids else contexts[0]["contextId"]
            now = int(time.time())
            claims = {
                "accountId": account_id,
                "activeContextId": active_ctx,
                "actorType": "agent" if actor_type == "agent" else "human",
                "iat": now,
                "exp": now + max(60, int(ttl_seconds)),
                "jti": secrets.token_hex(8),
            }
            payload_b64 = _b64url_encode(json.dumps(claims, separators=(",", ":"), ensure_ascii=False).encode("utf-8"))
            sig = hmac.new(self._secret, payload_b64.encode("ascii"), hashlib.sha256).digest()
            token = f"v1.{payload_b64}.{_b64url_encode(sig)}"
            return token, claims

    def verify_token(self, token: str | None) -> dict[str, Any] | None:
        if not token or not isinstance(token, str):
            return None
        parts = token.strip().split(".")
        if len(parts) != 3 or parts[0] != "v1":
            return None
        payload_b64, sig_b64 = parts[1], parts[2]
        expected_sig = _b64url_encode(
            hmac.new(self._secret, payload_b64.encode("ascii"), hashlib.sha256).digest()
        )
        if not hmac.compare_digest(sig_b64, expected_sig):
            return None
        try:
            claims = json.loads(_b64url_decode(payload_b64).decode("utf-8"))
        except Exception:
            return None
        if not isinstance(claims, dict):
            return None
        if int(claims.get("exp") or 0) < int(time.time()):
            return None
        with self._lock:
            if claims.get("accountId") not in self.accounts:
                return None
        return claims

    def get_session_bundle(self, account_id: str, context_id: str | None = None) -> dict[str, Any] | None:
        with self._lock:
            acc = self.accounts.get(account_id)
            if not acc:
                return None
            acc_copy = copy.deepcopy(acc)
            contexts = compute_contexts(acc_copy)
            valid_ids = {c["contextId"] for c in contexts}
            active_ctx = context_id if context_id in valid_ids else contexts[0]["contextId"]
            manifest = compute_manifest(acc_copy, active_ctx, self.permissions_version)
            return {
                "account": acc_copy,
                "availableContexts": contexts,
                "activeContextId": active_ctx,
                "manifest": manifest,
                "permissionsVersion": self.permissions_version,
            }

    def get_catalog(self) -> dict[str, Any]:
        return {
            "capabilities": CAPABILITY_CATALOG,
            "autonomyLevels": list(AUTONOMY_LEVELS),
            "roleTemplates": ROLE_TEMPLATES,
            "channels": CHANNELS,
        }

    def _filter_accounts_locked(self, role: str, channel: str, q: str) -> tuple[list[dict[str, Any]], dict[str, int]]:
        counts = {"all": 0, "admin": 0, "lead": 0, "expert": 0, "member": 0}
        filtered: list[dict[str, Any]] = []
        q_low = (q or "").strip().lower()
        ch_filter = (channel or "").strip()
        role_filter = (role or "all").strip().lower()

        for acc in self.accounts.values():
            bucket = classify_account_role_bucket(acc)
            counts["all"] += 1
            counts[bucket] += 1

            if role_filter != "all" and bucket != role_filter:
                continue
            if ch_filter and ch_filter != "all":
                is_admin, leads, experts = _parse_roles(acc.get("roles") or [])
                prim = acc.get("primaryChannel") or ""
                if prim != ch_filter and ch_filter not in leads and ch_filter not in experts:
                    continue
            if q_low:
                hay = f"{acc.get('accountId','')} {acc.get('displayName','')} {acc.get('title','')} {acc.get('primaryChannel','')}".lower()
                if q_low not in hay:
                    continue
            filtered.append(acc)

        # 排序：admin -> lead -> expert -> member，同级按 accountId 稳定排序
        rank = {"admin": 0, "lead": 1, "expert": 2, "member": 3}
        filtered.sort(key=lambda a: (rank.get(classify_account_role_bucket(a), 9), a["accountId"]))
        return filtered, counts

    def list_accounts(
        self,
        *,
        role: str = "all",
        channel: str = "",
        q: str = "",
        page: int = 1,
        page_size: int = 25,
    ) -> dict[str, Any]:
        with self._lock:
            filtered, counts = self._filter_accounts_locked(role, channel, q)
            total = len(filtered)
            if page_size <= 0:
                page_items = filtered
                page = 1
                eff_size = total
            else:
                page = max(1, page)
                eff_size = max(1, min(100, page_size))
                start = (page - 1) * eff_size
                page_items = filtered[start : start + eff_size]

            accounts_out = [copy.deepcopy(a) for a in page_items]
            manifests = {
                a["accountId"]: compute_manifest(a, default_context_id(a), self.permissions_version)
                for a in accounts_out
            }
            return {
                "accounts": accounts_out,
                "manifestsByAccount": manifests,
                "total": total,
                "page": page,
                "pageSize": eff_size,
                "counts": counts,
                "permissionsVersion": self.permissions_version,
            }

    def demo_directory(
        self,
        *,
        role: str = "all",
        channel: str = "",
        q: str = "",
        page: int = 1,
        page_size: int = 20,
    ) -> dict[str, Any]:
        """受 HUB_DEMO_MODE 门禁保护的公开切换目录，绝不返回覆写策略或令牌字段。"""
        with self._lock:
            filtered, counts = self._filter_accounts_locked(role, channel, q)
            total = len(filtered)
            page = max(1, page)
            eff_size = max(1, min(50, page_size))
            start = (page - 1) * eff_size
            page_items = filtered[start : start + eff_size]

            def to_summary(acc: dict[str, Any]) -> dict[str, Any]:
                bucket = classify_account_role_bucket(acc)
                prim = acc.get("primaryChannel") or ""
                ch_name = CHANNEL_BY_ID[prim]["name"] if prim in CHANNEL_BY_ID else ("全站" if bucket == "admin" else "")
                return {
                    "accountId": acc["accountId"],
                    "displayName": acc.get("displayName", ""),
                    "title": acc.get("title", ""),
                    "roleBucket": bucket,
                    "tierLabel": role_tier_label(bucket),
                    "primaryChannel": prim,
                    "primaryChannelName": ch_name,
                }

            featured = [
                to_summary(self.accounts[aid])
                for aid in FEATURED_DEMO_ACCOUNT_IDS
                if aid in self.accounts
            ]
            return {
                "featured": featured,
                "items": [to_summary(a) for a in page_items],
                "total": total,
                "page": page,
                "pageSize": eff_size,
                "counts": counts,
            }

    def update_account(
        self,
        account_id: str,
        *,
        roles: list[str] | None = None,
        capability_overrides: dict[str, list[str]] | None = None,
        autonomy_overrides: dict[str, str] | None = None,
        updated_by: str = "acc_admin_01",
    ) -> dict[str, Any] | None:
        with self._lock:
            acc = self.accounts.get(account_id)
            if not acc:
                return None

            if roles is not None:
                cleaned_roles: list[str] = []
                for r in roles:
                    rs = str(r).strip()
                    if rs in ("community_admin", "member"):
                        if rs not in cleaned_roles:
                            cleaned_roles.append(rs)
                    elif rs.startswith("channel_lead:") and rs.split(":", 1)[1] in CHANNEL_BY_ID:
                        if rs not in cleaned_roles:
                            cleaned_roles.append(rs)
                    elif rs.startswith("expert:") and rs.split(":", 1)[1] in CHANNEL_BY_ID:
                        if rs not in cleaned_roles:
                            cleaned_roles.append(rs)
                if "member" not in cleaned_roles:
                    cleaned_roles.append("member")
                acc["roles"] = cleaned_roles

            if capability_overrides is not None:
                grant = [c for c in (capability_overrides.get("grant") or []) if c in CAPABILITY_IDS]
                revoke = [c for c in (capability_overrides.get("revoke") or []) if c in CAPABILITY_IDS]
                acc["capabilityOverrides"] = {
                    "grant": sorted(set(grant) - set(revoke)),
                    "revoke": sorted(set(revoke)),
                }

            if autonomy_overrides is not None:
                cleaned_auto: dict[str, str] = {}
                for k, v in autonomy_overrides.items():
                    if k in CAPABILITY_IDS and v in AUTONOMY_LEVELS:
                        cleaned_auto[k] = "L4_FORBIDDEN" if k == "admin.permissions.manage" else v
                acc["autonomyOverrides"] = cleaned_auto

            acc["updatedAt"] = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
            acc["updatedBy"] = updated_by
            self.permissions_version += 1
            self._save_locked()

            acc_copy = copy.deepcopy(acc)
            manifest = compute_manifest(acc_copy, default_context_id(acc_copy), self.permissions_version)
            return {
                "account": acc_copy,
                "manifest": manifest,
                "permissionsVersion": self.permissions_version,
            }

    def handover_channel_lead(
        self,
        *,
        channel_id: str,
        from_account_id: str,
        to_account_id: str,
        updated_by: str = "acc_admin_01",
    ) -> tuple[int, dict[str, Any]]:
        """
        原子执行频道负责人换岗交接（A → B）：
        - 校验 channel_id 合法 (400)、from != to (400)、双账号存在 (404)、from 当前确为该频道负责人 (409)。
        - 原子摘除 from 的 channel_lead:<id>、授予 to 的 channel_lead:<id>、刷新 primaryChannel 与 title。
        - 递增 permissionsVersion 并原子落盘。
        """
        cid = (channel_id or "").strip()
        if cid not in CHANNEL_BY_ID:
            return 400, {"error": "invalid_channel"}
        if not from_account_id or not to_account_id or from_account_id == to_account_id:
            return 400, {"error": "same_or_missing_account"}

        role_key = f"channel_lead:{cid}"
        cname = CHANNEL_BY_ID[cid]["name"]

        with self._lock:
            from_acc = self.accounts.get(from_account_id)
            to_acc = self.accounts.get(to_account_id)
            if not from_acc or not to_acc:
                return 404, {"error": "account_not_found"}

            from_roles = list(from_acc.get("roles") or ["member"])
            if role_key not in from_roles:
                return 409, {"error": "from_account_not_channel_lead"}

            now_iso = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")

            # 1. 从原负责人摘除 channel_lead:<cid>
            new_from_roles = [r for r in from_roles if r != role_key]
            if "member" not in new_from_roles:
                new_from_roles.append("member")
            from_acc["roles"] = new_from_roles
            _, rem_leads, rem_experts = _parse_roles(new_from_roles)
            if "community_admin" not in new_from_roles:
                if rem_leads:
                    first_lead = rem_leads[0]
                    from_acc["primaryChannel"] = first_lead
                    from_acc["title"] = f"{CHANNEL_BY_ID[first_lead]['name']}频道负责人"
                elif rem_experts:
                    first_exp = rem_experts[0]
                    from_acc["primaryChannel"] = first_exp
                    from_acc["title"] = f"{CHANNEL_BY_ID[first_exp]['name']}认证专家"
                else:
                    from_acc["title"] = f"{cname}原频道负责人（社区成员）"
            from_acc["updatedAt"] = now_iso
            from_acc["updatedBy"] = updated_by

            # 2. 为接任人授予 channel_lead:<cid> 并同步 primaryChannel / title
            to_roles = list(to_acc.get("roles") or ["member"])
            if role_key not in to_roles:
                to_roles.insert(0, role_key)
            if "member" not in to_roles:
                to_roles.append("member")
            to_acc["roles"] = to_roles
            if "community_admin" not in to_roles:
                to_acc["primaryChannel"] = cid
                to_acc["title"] = f"{cname}频道负责人"
            to_acc["updatedAt"] = now_iso
            to_acc["updatedBy"] = updated_by

            self.permissions_version += 1
            self._save_locked()

            return 200, {
                "channelId": cid,
                "channelName": cname,
                "fromAccount": copy.deepcopy(from_acc),
                "toAccount": copy.deepcopy(to_acc),
                "fromManifest": compute_manifest(from_acc, default_context_id(from_acc), self.permissions_version),
                "toManifest": compute_manifest(to_acc, f"channel:{cid}", self.permissions_version),
                "permissionsVersion": self.permissions_version,
            }

    def export_accounts_markdown(self, verification_summary: str = "") -> str:
        """从运行态 PolicyStore 导出《Phase 1 默认账号、人员与 Agent 权限配置结果文档》。"""
        with self._lock:
            all_accs = list(self.accounts.values())
            admins = [a for a in all_accs if classify_account_role_bucket(a) == "admin"]
            leads = sorted(
                [a for a in all_accs if classify_account_role_bucket(a) == "lead"],
                key=lambda x: x["accountId"],
            )
            experts = sorted(
                [a for a in all_accs if classify_account_role_bucket(a) == "expert"],
                key=lambda x: x["accountId"],
            )
            members = sorted(
                [a for a in all_accs if classify_account_role_bucket(a) == "member"],
                key=lambda x: x["accountId"],
            )

            lines: list[str] = [
                "# 稼先社区 Phase 1 默认账号、人员与 Agent 权限配置结果文档",
                "",
                f"> 自动导出自运行态策略引擎 `hub_policy.py`（权限版本 `v{self.permissions_version}`）。所有账号 ID、人员姓名、角色层级、默认能力与终端绑定与当前产品运行态 **100% 一致**。",
                "",
                "## 1. 总体规模与默认终端绑定",
                "",
                "| 角色层级 | 数量 | 命名规范 | 默认绑定 Agent 与形象策略 | 默认生效能力数 | 默认终端绑定 |",
                "| :--- | :---: | :--- | :--- | :---: | :--- |",
                f"| **管理员 (`L0`)** | **{len(admins)}** | `acc_admin_01` | 总控小稼（8 款皮肤自选 + 小稼栖息地） | 11 项（权限管理限人类 `L4`） | Web 运营平台默认登录账号 |",
                f"| **频道负责人 (`L1`)** | **{len(leads)}** | `acc_lead_<channelId>` | 对应频道专属 4 姿势萌宠 + 双专属微缩栖息地 | 7 项（本频道读写 + 沙盘 + 演练席位 + 1+1） | Sky iPhone 默认 `acc_lead_semiconductor`；华为 Mate XT 默认 `acc_lead_compute` |",
                f"| **认证专家 (`L2+`)** | **{len(experts)}** | `acc_expert_<channelId>_01..05` | 个人分身（8 款皮肤自选 + 小稼栖息地） | 3 项（个人助手 + 受邀沙盘与研讨） | 随时可在 Web/App 切换体验 |",
                f"| **普通用户 (`L2`)** | **{len(members)}** | `acc_member_<channelId>_01..10` | 个人分身（8 款皮肤自选 + 小稼栖息地） | 1 项（仅个人助手，零后台运营噪音） | 随时可在 Web/App 切换体验 |",
                f"| **总计** | **{len(all_accs)}** | 417 个唯一账号（零重名） | 一套架构 + 同壳异魂（`PermissionManifest` 驱动） | — | — |",
                "",
                "## 2. 11 项能力矩阵与默认风险闸门（L1–L4）",
                "",
                "| 能力位 ID | 说明 | 默认风险闸门 | 管理员 (`L0`) | 频道负责人 (`L1`) | 认证专家 (`L2+`) | 普通用户 (`L2`) |",
                "| :--- | :--- | :---: | :---: | :---: | :---: | :---: |",
            ]
            for cap in CAPABILITY_CATALOG:
                cid = cap["id"]
                lines.append(
                    f"| `{cid}` | {cap['desc']} | `{cap['defaultAutonomy']}` "
                    f"| {'✅' if cid in ROLE_TEMPLATES['community_admin'] else '❌'} "
                    f"| {'✅' if cid in ROLE_TEMPLATES['channel_lead'] else '❌'} "
                    f"| {'✅' if cid in ROLE_TEMPLATES['expert'] else '❌'} "
                    f"| {'✅' if cid in ROLE_TEMPLATES['member'] else '❌'} |"
                )

            lines.extend([
                "",
                "## 3. 管理员（`L0`，1 人）",
                "",
                "| 账号 ID | 姓名 | 头衔 | 默认上下文 | 绑定 Agent | 默认权限 |",
                "| :--- | :--- | :--- | :--- | :--- | :--- |",
            ])
            for a in admins:
                m = compute_manifest(a, default_context_id(a), self.permissions_version)
                lines.append(
                    f"| `{a['accountId']}` | **{a['displayName']}** | {a['title']} | `{m['contextId']}` | {m['uiProfile']['agentName']} | 全部 11 项（`admin.permissions.manage` 仅限人类操作） |"
                )

            lines.extend([
                "",
                "## 4. 全部 26 个频道负责人（`L1`，26 人）",
                "",
                "| # | 频道 | 账号 ID | 负责人姓名 | 专属 Agent 萌宠 | 默认上下文 | 默认权限 |",
                "| :---: | :--- | :--- | :--- | :--- | :--- | :--- |",
            ])
            for idx, ch in enumerate(CHANNELS, 1):
                aid = f"acc_lead_{ch['id']}"
                a = self.accounts.get(aid)
                if not a:
                    continue
                lines.append(
                    f"| {idx} | {ch['name']} (`{ch['id']}`) | `{aid}` | **{a['displayName']}** | {ch['mascotTitle']} | `channel:{ch['id']}` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |"
                )

            lines.extend([
                "",
                "## 5. 26 个领域认证专家（`L2+`，130 人）与普通用户（`L2`，260 人）完整名录",
                "",
                "> 以下按 26 个领域频道分组列出每领域的 **5 位认证专家**（权限：`sandbox.view`, `seminar.participate`, `personal.assistant`）与 **10 位普通用户**（权限：`personal.assistant`）。",
                "",
            ])
            for idx, ch in enumerate(CHANNELS, 1):
                cid = ch["id"]
                cname = ch["name"]
                ch_experts = [self.accounts[f"acc_expert_{cid}_{i:02d}"] for i in range(1, 6) if f"acc_expert_{cid}_{i:02d}" in self.accounts]
                ch_members = [self.accounts[f"acc_member_{cid}_{i:02d}"] for i in range(1, 11) if f"acc_member_{cid}_{i:02d}" in self.accounts]
                lead = self.accounts.get(f"acc_lead_{cid}")
                lead_str = f"{lead['displayName']} (`{lead['accountId']}`)" if lead else "-"
                exp_str = "、".join(f"{e['displayName']} (`{e['accountId']}`)" for e in ch_experts)
                mem_str = "、".join(f"{m['displayName']} (`{m['accountId']}`)" for m in ch_members)
                lines.extend([
                    f"### 5.{idx} {cname}领域（`{cid}` · 负责人：{lead_str}）",
                    f"- **认证专家（5 人 · `L2+`）**：{exp_str}",
                    f"- **普通用户（10 人 · `L2`）**：{mem_str}",
                    "",
                ])

            if verification_summary:
                lines.extend([
                    "## 6. Phase 1 自测与既有功能零回归验证摘要",
                    "",
                    verification_summary.strip(),
                    "",
                ])

            return "\n".join(lines)
