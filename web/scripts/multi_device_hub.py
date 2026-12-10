#!/usr/bin/env python3
"""
稼先多智能体沙盘 · 三端真机实时协同中枢（数据驱动 5 剧本引擎：L1 / L2 / L3 / L4 / L5）。
纯 Python 标准库实现（零依赖），通过 HTTP POST + SSE 毫秒级同步 Mac / iPhone / Android：
  - L1 跨频道流量异常联合诊断（iPhone 半导体 × Android 计算）
  - L2 全媒爆款接力赛（Android 热点先手触发 × iPhone 计算）
  - L3 知识产权合规熔断（iPhone 半导体 × Android 知识产权）
  - L4 跨界前沿双端辩论（iPhone 智能汽车 × Android 能源）
  - L5 潜力专家伯乐护航（iPhone 交付服务先手举荐 × Android 质量）
所有按钮文案与通知类别均由中枢动态下发，未来新增剧本无需重装手机 App。
"""
import http.server
import json
import os
import queue
import socket
import socketserver
import subprocess
import threading
import time
import urllib.parse

HOST = os.environ.get("HUB_HOST", "0.0.0.0")
PORT = int(os.environ.get("HUB_PORT", "5192"))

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

SCENARIO_META = [
    {
        "id": "l1",
        "label": "L1 · 异常诊断",
        "title": "跨频道流量异常联合诊断",
        "desc": "Mac 派单双机自查 → iPhone 咨询 Android → Android 二选一触发小稼仲裁 → VIP 岛审批",
        "iphoneAgent": "semiconductor",
        "androidAgent": "compute",
    },
    {
        "id": "l2",
        "label": "L2 · 全媒接力",
        "title": "全媒爆款接力赛",
        "desc": "Android（热点）率先反向触发 → Mac 派单 iPhone（计算）二选一供稿 → 接力回热点打包上线",
        "iphoneAgent": "compute",
        "androidAgent": "trending",
    },
    {
        "id": "l3",
        "label": "L3 · 合规熔断",
        "title": "知识产权与合规红蓝熔断",
        "desc": "Mac 拉响安全熔断 → Android（知识产权）二选一脱敏改写或拦截 → iPhone（半导体）修订放行",
        "iphoneAgent": "semiconductor",
        "androidAgent": "ip",
    },
    {
        "id": "l4",
        "label": "L4 · 双端辩论",
        "title": "跨界前沿双端圆桌辩论",
        "desc": "Mac 抛出车端大模型议题 → iPhone（智驾）与 Android（能源）隔空辩论 → 小稼收敛共识",
        "iphoneAgent": "automotive",
        "androidAgent": "energy",
    },
    {
        "id": "l5",
        "label": "L5 · 伯乐护航",
        "title": "潜力专家伯乐发掘与授勋",
        "desc": "iPhone（交付服务）先手举荐一线好文 → Mac 派单 Android（质量）核验 → VIP 岛授勋加权",
        "iphoneAgent": "delivery",
        "androidAgent": "quality",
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


class MultiDeviceRoom:
    def __init__(self) -> None:
        self.lock = threading.Lock()
        self.subscribers: list[tuple[str, queue.Queue[str]]] = []
        self.seq = 0
        self.scenario_id = "l1"
        self.devices = {
            "mac": {"online": False, "agentId": "xiaojia", "autoPilot": False, "connections": 0},
            "iphone": {"online": False, "agentId": "semiconductor", "autoPilot": False, "connections": 0},
            "android": {"online": False, "agentId": "compute", "autoPilot": False, "connections": 0},
        }
        self._reset_session_locked()

    def _reset_session_locked(self) -> None:
        self.phase = "idle"
        self.flags: dict[str, object] = {}
        self.decision: str | None = None
        self.messages: list[dict] = []

    def _btn(self, bid: str, label: str, tone: str = "primary") -> dict:
        return {"id": bid, "label": label, "tone": tone}

    def _build_prompts_locked(self) -> dict:
        sc = self.scenario_id
        ph = self.phase
        ip_n = aname(self.devices["iphone"]["agentId"])
        an_n = aname(self.devices["android"]["agentId"])
        f = self.flags

        mac = {"title": "待命", "body": "点击下方按钮发起三端真机协同。", "buttons": []}
        ip = {"title": "在岗值守中", "body": f"只读「{ip_n}」本频道真实数据，等待协同信号。", "notify": False, "categoryId": "", "buttons": []}
        an = {"title": "在岗值守中", "body": f"只读「{an_n}」本频道真实数据，等待协同信号。", "notify": False, "categoryId": "", "buttons": []}

        # -------- 通用结束态 --------
        if ph == "done":
            done_msg = "方案已暂缓，三端安全回岗值守。" if self.decision == "rejected" else "本次三端协同已全部闭环执行！"
            mac = {"title": "✅ 本轮协同已闭环", "body": done_msg, "buttons": [self._btn("start", "🔄 再来一轮")]}
            ip = {"title": "✅ 本轮协同已闭环", "body": done_msg, "notify": False, "categoryId": "", "buttons": []}
            an = {"title": "✅ 本轮协同已闭环", "body": done_msg, "notify": False, "categoryId": "", "buttons": []}
            return {"mac": mac, "iphone": ip, "android": an}

        # -------- 通用 VIP 岛审批与执行回执 --------
        if ph == "pending_approval":
            mac = {
                "title": "🏛️ 等待 VIP 岛人工审批",
                "body": "小稼已形成最终联合方案，请运营负责人拍板并下发双手机。",
                "buttons": [
                    self._btn("approve", "✅ VIP 岛批准执行（推送双手机）", "primary"),
                    self._btn("reject", "✕ 暂缓驳回", "ghost"),
                ],
            }
            ip = {"title": "🏛️ 等待 Mac VIP 岛审批", "body": "小稼已提交联合方案，等待运营负责人在 Mac 上拍板。", "notify": False, "categoryId": "", "buttons": []}
            an = {"title": "🏛️ 等待 Mac VIP 岛审批", "body": "小稼已提交联合方案，等待运营负责人在 Mac 上拍板。", "notify": False, "categoryId": "", "buttons": []}
            return {"mac": mac, "iphone": ip, "android": an}

        if ph == "approved":
            ip_ack = bool(f.get("iphone_acked"))
            an_ack = bool(f.get("android_acked"))
            mac = {
                "title": "🚀 方案已下发，等待双机回执",
                "body": f"iPhone（{ip_n}）：{'✅ 已回执' if ip_ack else '⏳ 待确认'} · Android（{an_n}）：{'✅ 已回执' if an_ack else '⏳ 待确认'}",
                "buttons": [],
            }
            ip = (
                {"title": "✅ 你已发送执行回执", "body": f"等待 Android（{an_n}）确认回执…", "notify": False, "categoryId": "", "buttons": []}
                if ip_ack
                else {
                    "title": f"🚀 VIP 岛已批准 · 下发执行（{ip_n}）",
                    "body": "联合方案已生效，请确认接收并发送执行回执给 Mac 小稼。",
                    "notify": True,
                    "categoryId": "jiaxian_ack",
                    "buttons": [self._btn("ack", "🫡 发送执行回执", "primary")],
                }
            )
            an = (
                {"title": "✅ 你已发送执行回执", "body": f"等待 iPhone（{ip_n}）确认回执…", "notify": False, "categoryId": "", "buttons": []}
                if an_ack
                else {
                    "title": f"🚀 VIP 岛已批准 · 下发执行（{an_n}）",
                    "body": "联合方案已生效，请确认接收并发送执行回执给 Mac 小稼。",
                    "notify": True,
                    "categoryId": "jiaxian_ack",
                    "buttons": [self._btn("ack", "🫡 发送执行回执", "primary")],
                }
            )
            return {"mac": mac, "iphone": ip, "android": an}

        # ======== L1 · 跨频道流量异常联合诊断 ========
        if sc == "l1":
            if ph == "idle":
                mac = {
                    "title": "📡 准备发起 L1 跨频道联合诊断",
                    "body": f"Mac 小稼将向 iPhone（{ip_n}）与 Android（{an_n}）同时派发自查指令。",
                    "buttons": [self._btn("start", "📡 一键派单给 iPhone & Android", "primary")],
                }
            elif ph == "step1":
                ip_ok = bool(f.get("iphone_ok"))
                an_ok = bool(f.get("android_ok"))
                mac = {"title": "⏳ 等待双机完成本频道自查", "body": f"iPhone：{'✅' if ip_ok else '⏳'} · Android：{'✅' if an_ok else '⏳'}", "buttons": []}
                ip = (
                    {"title": "✅ 已上报自查结果", "body": f"等待 Android（{an_n}）自查完成…", "notify": False, "categoryId": "", "buttons": []}
                    if ip_ok
                    else {
                        "title": f"📡 小稼派单 · 请自查「{ip_n}」",
                        "body": "请立即基于 OpenGauss 真实快照完成自查并上报 Mac 总控。",
                        "notify": True,
                        "categoryId": "jiaxian_l1_check",
                        "buttons": [self._btn("l1_check", "📊 上报真实自查", "primary")],
                    }
                )
                an = (
                    {"title": "✅ 已上报自查结果", "body": f"等待 iPhone（{ip_n}）自查完成…", "notify": False, "categoryId": "", "buttons": []}
                    if an_ok
                    else {
                        "title": f"📡 小稼派单 · 请自查「{an_n}」",
                        "body": "请立即基于 OpenGauss 真实快照完成自查并上报 Mac 总控。",
                        "notify": True,
                        "categoryId": "jiaxian_l1_check",
                        "buttons": [self._btn("l1_check", "📊 上报真实自查", "primary")],
                    }
                )
            elif ph == "step2":
                mac = {"title": "💬 双机自查完毕，等待 iPhone 发起跨端咨询", "body": f"iPhone（{ip_n}）将直接向 Android（{an_n}）发起互推咨询并抄送小稼。", "buttons": []}
                ip = {
                    "title": f"💬 向 Android（{an_n}）发起互推咨询",
                    "body": "双机自查完毕！向对方发起跨频道互推咨询（自动抄送 Mac 小稼）。",
                    "notify": True,
                    "categoryId": "jiaxian_l1_consult",
                    "buttons": [self._btn("l1_consult", "💬 发起互推咨询", "primary")],
                }
                an = {"title": f"⏳ 等待 iPhone（{ip_n}）发起咨询", "body": "双机自查已完成，等待对方发来跨频道协商…", "notify": False, "categoryId": "", "buttons": []}
            elif ph == "step3":
                mac = {"title": "🤝 监听抄送：等待 Android 现场二选一回复", "body": "Android 可选「同意互推」或「提议搬运（触发仲裁）」。", "buttons": []}
                ip = {"title": f"⏳ 等待 Android（{an_n}）回复", "body": "咨询已发出并抄送 Mac 小稼，等待对方回应…", "notify": False, "categoryId": "", "buttons": []}
                an = {
                    "title": f"🤝 收到 iPhone（{ip_n}）跨端咨询",
                    "body": "请现场二选一回复——选「提议搬运」将触发 Mac 小稼介入仲裁！",
                    "notify": True,
                    "categoryId": "jiaxian_l1_reply",
                    "buttons": [
                        self._btn("l1_mutual", "🤝 同意互推", "primary"),
                        self._btn("l1_move", "📦 提议搬运", "warn"),
                    ],
                }
            elif ph == "step4":
                mac = {
                    "title": "⚖️ 小稼仲裁并提交 VIP 岛",
                    "body": "两台手机协商完毕，点击下发小稼仲裁结论并送 VIP 岛审批。",
                    "buttons": [self._btn("arbitrate", "⚖️ 小稼仲裁并提交审批", "primary")],
                }
                ip = {"title": "⚖️ 等待 Mac 小稼仲裁", "body": "Mac 总控正在汇总双方意见并仲裁…", "notify": False, "categoryId": "", "buttons": []}
                an = {"title": "⚖️ 等待 Mac 小稼仲裁", "body": "Mac 总控正在汇总双方意见并仲裁…", "notify": False, "categoryId": "", "buttons": []}

        # ======== L2 · 全媒爆款接力赛（Android 热点先手触发！） ========
        elif sc == "l2":
            if ph == "idle":
                mac = {
                    "title": "🔥 等待 Android（热点）率先上报爆款信号",
                    "body": "本场景由子 Agent 反向触发！你也可以在 Android 上点「上报爆款」，或点下方由 Mac 启动。",
                    "buttons": [self._btn("start", "📡 开启全媒热榜监测", "primary")],
                }
                an = {
                    "title": f"🔥 「{an_n}」发现全站爆款苗头！",
                    "body": "检测到硬核技术热帖互动飙升，立即反向呼叫 Mac 小稼发动全媒接力！",
                    "notify": True,
                    "categoryId": "jiaxian_l2_spot",
                    "buttons": [self._btn("l2_spot", "🔥 上报爆款苗头", "warn")],
                }
            elif ph == "step1":
                mac = {
                    "title": f"📡 收到 Android（{an_n}）爆款上报！",
                    "body": f"请 Mac 小稼立刻派单给 iPhone（{ip_n}）约深度图文与短视频卖点。",
                    "buttons": [self._btn("l2_dispatch", f"📡 派单给 iPhone（{ip_n}）约稿", "primary")],
                }
                an = {"title": "⏳ 爆款信号已上报 Mac 小稼", "body": f"等待小稼调度 iPhone（{ip_n}）供稿…", "notify": False, "categoryId": "", "buttons": []}
            elif ph == "step2":
                mac = {"title": f"⏳ 等待 iPhone（{ip_n}）二选一供稿", "body": "iPhone 可选「授权实测短视频素材」或「同步预约周五专家直播」。", "buttons": []}
                ip = {
                    "title": f"🎬 小稼约稿：全媒爆款接力（{ip_n}）",
                    "body": f"Android（{an_n}）请求硬核素材，请在通知栏或本页二选一交棒！",
                    "notify": True,
                    "categoryId": "jiaxian_l2_supply",
                    "buttons": [
                        self._btn("l2_video", "🎬 授权实测视频", "primary"),
                        self._btn("l2_live", "🎙️ 预约专家直播", "warn"),
                    ],
                }
                an = {"title": f"⏳ 等待 iPhone（{ip_n}）交出硬核素材", "body": "小稼已派单，等待接力棒传回…", "notify": False, "categoryId": "", "buttons": []}
            elif ph == "step3":
                mac = {"title": f"⏳ 等待 Android（{an_n}）打包全媒专题", "body": "iPhone 素材已送达，等待 Android 汇总排期提交审批。", "buttons": []}
                ip = {"title": "✅ 硬核素材已交棒给 Android", "body": f"等待 Android（{an_n}）打包全媒专题…", "notify": False, "categoryId": "", "buttons": []}
                an = {
                    "title": f"📦 收到 iPhone（{ip_n}）全媒素材接力棒！",
                    "body": "图文、短视频与直播亮点已齐备，一键打包全媒专题提交 VIP 岛审批！",
                    "notify": True,
                    "categoryId": "jiaxian_l2_pack",
                    "buttons": [self._btn("l2_pack", "🚀 打包专题提交审批", "primary")],
                }

        # ======== L3 · 知识产权与合规红蓝熔断 ========
        elif sc == "l3":
            if ph == "idle":
                mac = {
                    "title": "🚨 准备启动 L3 合规安全熔断演练",
                    "body": f"模拟高热技术草稿触发敏感参数告警，联动 iPhone（{ip_n}）与 Android（{an_n}）红蓝处置。",
                    "buttons": [self._btn("start", "🚨 触发安全熔断告警", "warn")],
                }
            elif ph == "step1":
                mac = {"title": f"🛡️ 熔断已生效，等待 Android（{an_n}）合规核查", "body": "Android 将二选一给出「精准脱敏改写包」或「整篇拦截下架」。", "buttons": []}
                ip = {"title": "⏸️ 已保护性暂停分发", "body": f"Mac 已触发熔断保护，等待 Android（{an_n}）核查专利与合规条款…", "notify": True, "categoryId": "", "buttons": []}
                an = {
                    "title": f"🚨 合规熔断核查（{an_n}）",
                    "body": f"iPhone（{ip_n}）高热草稿含疑似未公开良率参数，请选择处置策略！",
                    "notify": True,
                    "categoryId": "jiaxian_l3_guard",
                    "buttons": [
                        self._btn("l3_rewrite", "🛡️ 精准脱敏改写", "primary"),
                        self._btn("l3_block", "⛔ 建议拦截下架", "warn"),
                    ],
                }
            elif ph == "step2":
                mac = {"title": f"⏳ 等待 iPhone（{ip_n}）确认合规修订", "body": "Android 处置建议已送达 iPhone，等待原频道确认。", "buttons": []}
                ip = {
                    "title": f"✍️ 收到 Android（{an_n}）合规处置包",
                    "body": "仅需局部脱敏 2 处敏感参数，保留 95% 技术价值！请确认应用修订并报 VIP 岛。",
                    "notify": True,
                    "categoryId": "jiaxian_l3_apply",
                    "buttons": [self._btn("l3_apply", "✍️ 确认脱敏并报审", "primary")],
                }
                an = {"title": "✅ 合规建议已下发给 iPhone", "body": f"等待 iPhone（{ip_n}）确认应用修订…", "notify": False, "categoryId": "", "buttons": []}

        # ======== L4 · 跨界前沿双端圆桌辩论 ========
        elif sc == "l4":
            if ph == "idle":
                mac = {
                    "title": "🏛️ 准备开启 L4 湖心跨界双端辩论",
                    "body": f"Mac 抛出《车端大模型上车路线》议题，由 iPhone（{ip_n}）与 Android（{an_n}）隔空交锋！",
                    "buttons": [self._btn("start", "🎙️ 抛出跨界辩论议题", "primary")],
                }
            elif ph == "step1":
                mac = {"title": f"⏳ 等待 iPhone（{ip_n}）率先立论", "body": "等待智驾侧亮出车端低时延算力诉求…", "buttons": []}
                ip = {
                    "title": f"🎙️ 湖心圆桌开辩：请「{ip_n}」立论",
                    "body": "Mac 抛出《车端大模型上车路线》议题，立即亮出毫秒级推理诉求向能源侧发问！",
                    "notify": True,
                    "categoryId": "jiaxian_l4_pitch",
                    "buttons": [self._btn("l4_pitch", "⚡ 亮出车端算力诉求", "primary")],
                }
                an = {"title": f"⏳ 等待 iPhone（{ip_n}）先手立论", "body": "准备从功耗与散热边界接招辩论…", "notify": False, "categoryId": "", "buttons": []}
            elif ph == "step2":
                mac = {"title": f"🔥 辩论交锋中：等待 Android（{an_n}）反驳或妥协", "body": "Android 可选「坚持液冷云端蒸馏」或「支持轻量化端侧」。", "buttons": []}
                ip = {"title": f"⏳ 观点已抛出，等待 Android（{an_n}）接招", "body": "看能源侧如何回应算力与功耗矛盾…", "notify": False, "categoryId": "", "buttons": []}
                an = {
                    "title": f"🔥 收到 iPhone（{ip_n}）圆桌发问！",
                    "body": "对方要求大模型直接上车以保低时延，请选择你的工程立场隔空回应！",
                    "notify": True,
                    "categoryId": "jiaxian_l4_debate",
                    "buttons": [
                        self._btn("l4_cloud", "❄️ 液冷云端蒸馏", "primary"),
                        self._btn("l4_edge", "⚡ 轻量化端侧", "warn"),
                    ],
                }
            elif ph == "step3":
                mac = {
                    "title": "⚖️ 辩论精彩收官：小稼收敛跨界共识",
                    "body": "两台手机已亮明立场，点击由小稼提炼融合路线并提交 VIP 岛立项。",
                    "buttons": [self._btn("arbitrate", "⚖️ 收敛共识并提交立项", "primary")],
                }
                ip = {"title": "⚖️ 等待 Mac 小稼收敛共识", "body": "小稼正在综合双方立场生成联名大纲…", "notify": False, "categoryId": "", "buttons": []}
                an = {"title": "⚖️ 等待 Mac 小稼收敛共识", "body": "小稼正在综合双方立场生成联名大纲…", "notify": False, "categoryId": "", "buttons": []}

        # ======== L5 · 潜力专家伯乐发掘与授勋（iPhone 交付服务先手举荐！） ========
        elif sc == "l5":
            if ph == "idle":
                mac = {
                    "title": f"🌟 等待 iPhone（{ip_n}）举荐一线潜力作者",
                    "body": "本场景由 iPhone 先手举荐！你也可以在 Mac 点下方直接开启伯乐雷达。",
                    "buttons": [self._btn("start", "📡 开启伯乐人才雷达", "primary")],
                }
                ip = {
                    "title": f"🌟 「{ip_n}」发掘一线潜力好文！",
                    "body": "发现一篇高口碑但低曝光的排障实战长文，立即举荐给 Mac 小稼启动伯乐护航！",
                    "notify": True,
                    "categoryId": "jiaxian_l5_nom",
                    "buttons": [self._btn("l5_nominate", "🌟 举荐一线潜力作者", "primary")],
                }
            elif ph == "step1":
                mac = {
                    "title": f"📨 收到 iPhone（{ip_n}）伯乐举荐！",
                    "body": f"请 Mac 小稼派单给 Android（{an_n}）做内容权威性与客户信息脱敏核验。",
                    "buttons": [self._btn("l5_dispatch", f"📡 派单 Android（{an_n}）核验", "primary")],
                }
                ip = {"title": "✅ 已举荐至 Mac 小稼", "body": f"等待小稼派单给 Android（{an_n}）核验…", "notify": False, "categoryId": "", "buttons": []}
            elif ph == "step2":
                mac = {"title": f"⏳ 等待 Android（{an_n}）质量核验结论", "body": "Android 可选「核验通过并推荐授勋」或「退回补充脱敏细节」。", "buttons": []}
                ip = {"title": f"⏳ 等待 Android（{an_n}）质量把关", "body": "正在核验实战逻辑与客户信息脱敏…", "notify": False, "categoryId": "", "buttons": []}
                an = {
                    "title": f"🔍 小稼派单：核验一线潜力作者（{an_n}）",
                    "body": f"iPhone（{ip_n}）举荐了一篇排障实战长文，请给出核验结论！",
                    "notify": True,
                    "categoryId": "jiaxian_l5_audit",
                    "buttons": [
                        self._btn("l5_pass", "✅ 核验通过授勋", "primary"),
                        self._btn("l5_revise", "📝 退回补充脱敏", "warn"),
                    ],
                }

        return {"mac": mac, "iphone": ip, "android": an}

    def _snapshot_locked(self) -> dict:
        prompts = self._build_prompts_locked()
        return {
            "seq": self.seq,
            "lanIp": detect_lan_ip(),
            "scenarioId": self.scenario_id,
            "scenarios": SCENARIO_META,
            "phase": self.phase,
            "prompts": prompts,
            "iphoneChecked": bool(self.flags.get("iphone_ok")),
            "androidChecked": bool(self.flags.get("android_ok")),
            "androidChoice": self.flags.get("choice"),
            "decision": self.decision,
            "iphoneAcked": bool(self.flags.get("iphone_acked")),
            "androidAcked": bool(self.flags.get("android_acked")),
            "devices": {
                k: {"online": v["online"], "agentId": v["agentId"], "autoPilot": v["autoPilot"]}
                for k, v in self.devices.items()
            },
            "messages": self.messages[-30:],
        }

    def snapshot(self) -> dict:
        with self.lock:
            return self._snapshot_locked()

    def _broadcast_locked(self) -> None:
        self.seq += 1
        payload = json.dumps(self._snapshot_locked(), ensure_ascii=False)
        dead = []
        for idx, (_, q) in enumerate(self.subscribers):
            try:
                q.put_nowait(payload)
            except queue.Full:
                dead.append(idx)
        for idx in reversed(dead):
            self.subscribers.pop(idx)

    def subscribe(self, device: str, agent_id: str | None = None) -> queue.Queue[str]:
        q: queue.Queue[str] = queue.Queue(maxsize=32)
        with self.lock:
            self.subscribers.append((device, q))
            if device in self.devices:
                self.devices[device]["connections"] += 1
                self.devices[device]["online"] = True
                if agent_id and device != "mac" and self.phase == "idle":
                    pass  # 保持当前剧本已分配的角色，避免覆盖场景切换后的默认主角
            self._broadcast_locked()
        return q

    def unsubscribe(self, device: str, q: queue.Queue[str]) -> None:
        with self.lock:
            self.subscribers = [(d, sub_q) for (d, sub_q) in self.subscribers if sub_q is not q]
            if device in self.devices:
                self.devices[device]["connections"] = max(0, self.devices[device]["connections"] - 1)
                self.devices[device]["online"] = self.devices[device]["connections"] > 0
            self._broadcast_locked()

    def _msg(
        self,
        *,
        from_device: str,
        from_agent: str,
        to_devices: list[str],
        to_agents: list[str],
        kind: str,
        topic: str,
        text: str,
        cc: list[str] | None = None,
    ) -> None:
        self.messages.append(
            {
                "id": f"md-{int(time.time() * 1000)}-{len(self.messages) + 1}",
                "ts": int(time.time() * 1000),
                "fromDevice": from_device,
                "fromAgent": from_agent,
                "toDevices": to_devices,
                "toAgents": to_agents,
                "cc": cc or [],
                "kind": kind,
                "topic": topic,
                "text": text,
            }
        )

    def _apply_step_locked(self, device: str, button_id: str, custom_text: str | None = None) -> None:
        sc = self.scenario_id
        ip_a = self.devices["iphone"]["agentId"]
        an_a = self.devices["android"]["agentId"]
        ip_n = aname(ip_a)
        an_n = aname(an_a)

        # ---- 通用动作：重新开始 / 审批 / 回执 ----
        if button_id == "start" and self.phase == "done":
            self._reset_session_locked()

        if button_id == "approve":
            self.decision = "approved"
            self.phase = "approved"
            self._msg(
                from_device="mac", from_agent="xiaojia",
                to_devices=["iphone", "android"], to_agents=[ip_a, an_a],
                kind="execute", topic="VIP 岛批准下发",
                text=custom_text or "VIP 岛运营负责人已批准！请 iPhone 与 Android 立即按联合方案执行并发送回执。",
            )
            return

        if button_id == "reject":
            self.decision = "rejected"
            self.phase = "done"
            self._msg(
                from_device="mac", from_agent="xiaojia",
                to_devices=["iphone", "android"], to_agents=[ip_a, an_a],
                kind="rejected", topic="VIP 岛暂缓通知",
                text=custom_text or "VIP 岛运营负责人暂缓本次方案，请两台手机回岗继续值守。",
            )
            return

        if button_id == "ack":
            if device == "iphone":
                self.flags["iphone_acked"] = True
                self._msg(
                    from_device="iphone", from_agent=ip_a,
                    to_devices=["mac"], to_agents=["xiaojia"],
                    kind="ack", topic="iPhone 执行回执",
                    text=custom_text or f"「{ip_n}」（iPhone）已收到审批指令，联合行动立即启动！",
                )
            elif device == "android":
                self.flags["android_acked"] = True
                self._msg(
                    from_device="android", from_agent=an_a,
                    to_devices=["mac"], to_agents=["xiaojia"],
                    kind="ack", topic="Android 执行回执",
                    text=custom_text or f"「{an_n}」（Android）已收到审批指令，协同任务已生效！",
                )
            if self.flags.get("iphone_acked") and self.flags.get("android_acked"):
                self.phase = "done"
            return

        # ---- L1 状态机 ----
        if sc == "l1":
            if button_id == "start":
                self._reset_session_locked()
                self.phase = "step1"
                self._msg(
                    from_device="mac", from_agent="xiaojia",
                    to_devices=["iphone", "android"], to_agents=[ip_a, an_a],
                    kind="dispatch", topic="L1 三端联合派单",
                    text=custom_text or f"Mac 总控小稼派单：请 iPhone（{ip_n}）与 Android（{an_n}）立即各自开展本频道真实数据自查并汇报！",
                )
            elif button_id == "l1_check":
                if device == "iphone":
                    self.flags["iphone_ok"] = True
                    self._msg(from_device="iphone", from_agent=ip_a, to_devices=["mac"], to_agents=["xiaojia"], kind="self-check", topic="iPhone 自查汇报", text=custom_text or f"「{ip_n}」真机自查完成，已上报最新窗口浏览与热帖。")
                elif device == "android":
                    self.flags["android_ok"] = True
                    self._msg(from_device="android", from_agent=an_a, to_devices=["mac"], to_agents=["xiaojia"], kind="self-check", topic="Android 自查汇报", text=custom_text or f"「{an_n}」真机自查完成，流量表现强劲，随时可支援。")
                if self.flags.get("iphone_ok") and self.flags.get("android_ok"):
                    self.phase = "step2"
            elif button_id == "l1_consult":
                self.phase = "step3"
                self._msg(from_device="iphone", from_agent=ip_a, to_devices=["android"], to_agents=[an_a], cc=["xiaojia"], kind="consult", topic="手机跨端咨询（抄送小稼）", text=custom_text or f"呼叫 {an_n}：我这边热帖读者与你高度重合，能否在你的热帖详情页挂互推入口帮我引流？")
            elif button_id in ("l1_mutual", "l1_move"):
                self.flags["choice"] = "move" if button_id == "l1_move" else "mutual"
                self.phase = "step4"
                reply = (
                    f"「{an_n}」回复 {ip_n}：我可以导流，但建议把你的文章直接搬运发到「{an_n}」频道，曝光更大！"
                    if button_id == "l1_move"
                    else f"「{an_n}」回复 {ip_n}：完全支持！今天就在我头号热帖详情页挂上「{ip_n}」推荐入口！"
                )
                self._msg(from_device="android", from_agent=an_a, to_devices=["iphone"], to_agents=[ip_a], cc=["xiaojia"], kind="reply", topic="Android 协商回复（抄送小稼）", text=custom_text or reply)
            elif button_id == "arbitrate":
                self.phase = "pending_approval"
                verdict = (
                    f"小稼仲裁：文章保留在「{ip_n}」原频道发布（不搬运），由「{an_n}」在热帖详情页挂互推链接，双方协同补更。现提交 VIP 岛审批！"
                    if self.flags.get("choice") == "move"
                    else f"小稼确认：「{ip_n}」与「{an_n}」已达成详情页互推共识，现提交 VIP 岛人工审批！"
                )
                self._msg(from_device="mac", from_agent="xiaojia", to_devices=["iphone", "android"], to_agents=[ip_a, an_a], kind="arbitrate", topic="小稼仲裁结论", text=custom_text or verdict)

        # ---- L2 全媒爆款接力赛 ----
        elif sc == "l2":
            if button_id in ("start", "l2_spot"):
                self._reset_session_locked()
                self.phase = "step1"
                self._msg(from_device="android", from_agent=an_a, to_devices=["mac"], to_agents=["xiaojia"], kind="report", topic="热点爆款信号上报", text=custom_text or f"「{an_n}」（Android）监测到「{ip_n}」硬核热帖互动飙升，建议立即发动跨端全媒爆款接力！")
            elif button_id == "l2_dispatch":
                self.phase = "step2"
                self._msg(from_device="mac", from_agent="xiaojia", to_devices=["iphone"], to_agents=[ip_a], kind="dispatch", topic="全媒接力约稿", text=custom_text or f"小稼派单：请 iPhone（{ip_n}）立即确认全媒素材方案，授权实测短视频或同步预约专家直播！")
            elif button_id in ("l2_video", "l2_live"):
                self.flags["choice"] = button_id
                self.phase = "step3"
                text = (
                    f"「{ip_n}」（iPhone）交棒：已授权 3 组实测曲线与架构图，请「{an_n}」剪辑 60 秒爆款短视频！"
                    if button_id == "l2_video"
                    else f"「{ip_n}」（iPhone）交棒：除实测图文外，已敲定周五晚专家连麦直播，请「{an_n}」同步上线预约入口！"
                )
                self._msg(from_device="iphone", from_agent=ip_a, to_devices=["android"], to_agents=[an_a], cc=["xiaojia"], kind="handoff", topic="硬核素材跨端交棒", text=custom_text or text)
            elif button_id == "l2_pack":
                self.phase = "pending_approval"
                self._msg(from_device="android", from_agent=an_a, to_devices=["mac"], to_agents=["xiaojia"], kind="report", topic="全媒专题打包报审", text=custom_text or f"「{an_n}」（Android）已打包「深度图文 + 短视频 + 直播预约」全媒专题，呈报 VIP 岛审批上线！")

        # ---- L3 知识产权合规熔断 ----
        elif sc == "l3":
            if button_id == "start":
                self._reset_session_locked()
                self.phase = "step1"
                self._msg(from_device="mac", from_agent="xiaojia", to_devices=["iphone", "android"], to_agents=[ip_a, an_a], kind="alert", topic="安全熔断预警", text=custom_text or f"风控熔断：iPhone（{ip_n}）高热技术修订稿含疑似未公开工艺参数，已保护性暂停分发，请 Android（{an_n}）立即核查！")
            elif button_id in ("l3_rewrite", "l3_block"):
                self.flags["choice"] = button_id
                if button_id == "l3_block":
                    self.phase = "pending_approval"
                    self._msg(from_device="android", from_agent=an_a, to_devices=["mac", "iphone"], to_agents=["xiaojia", ip_a], kind="report", topic="高风险拦截建议", text=custom_text or f"「{an_n}」（Android）核查结论：涉密参数过密，建议整篇暂缓拦截，提交 VIP 岛最终拍板！")
                else:
                    self.phase = "step2"
                    self._msg(from_device="android", from_agent=an_a, to_devices=["iphone"], to_agents=[ip_a], cc=["xiaojia"], kind="handoff", topic="精准脱敏改写包", text=custom_text or f"「{an_n}」（Android）已生成最小化脱敏包：仅替换 2 处未公开良率参数，完整保留 95% 硬核干货，请「{ip_n}」确认！")
            elif button_id == "l3_apply":
                self.phase = "pending_approval"
                self._msg(from_device="iphone", from_agent=ip_a, to_devices=["mac"], to_agents=["xiaojia"], kind="report", topic="脱敏修订已应用", text=custom_text or f"「{ip_n}」（iPhone）已按脱敏包完成修订，风险项清零，申请 VIP 岛批准安全放行！")

        # ---- L4 跨界前沿双端辩论 ----
        elif sc == "l4":
            if button_id == "start":
                self._reset_session_locked()
                self.phase = "step1"
                self._msg(from_device="mac", from_agent="xiaojia", to_devices=["iphone", "android"], to_agents=[ip_a, an_a], kind="dispatch", topic="湖心圆桌议题", text=custom_text or f"圆桌开辩！议题《车端大模型上车路线》：请 iPhone（{ip_n}）与 Android（{an_n}）各自亮明工程立场！")
            elif button_id == "l4_pitch":
                self.phase = "step2"
                self._msg(from_device="iphone", from_agent=ip_a, to_devices=["android"], to_agents=[an_a], cc=["xiaojia"], kind="consult", topic="智驾端侧算力立论", text=custom_text or f"「{ip_n}」（iPhone）立论：智驾场景要求毫秒级端侧推理，必须把大模型直接部署上车，能源侧热管理扛得住吗？")
            elif button_id in ("l4_cloud", "l4_edge"):
                self.flags["choice"] = button_id
                self.phase = "step3"
                reply = (
                    f"「{an_n}」（Android）反驳：单车热功耗有硬红线！坚持「液冷超算云端蒸馏 + 车端轻量化」路线才能兼顾续航与安全！"
                    if button_id == "l4_cloud"
                    else f"「{an_n}」（Android）回应：在芯片 INT4 量化配合下，可以支持轻量化端侧推理，但峰值散热预算必须封顶！"
                )
                self._msg(from_device="android", from_agent=an_a, to_devices=["iphone"], to_agents=[ip_a], cc=["xiaojia"], kind="reply", topic="能源侧圆桌回应", text=custom_text or reply)
            elif button_id == "arbitrate":
                self.phase = "pending_approval"
                verdict = f"小稼收敛跨界共识：定调「车端轻量化低时延推理 + 液冷云端蒸馏协同」联名专题大纲，现提交 VIP 岛立项审批！"
                self._msg(from_device="mac", from_agent="xiaojia", to_devices=["iphone", "android"], to_agents=[ip_a, an_a], kind="arbitrate", topic="跨界圆桌共识大纲", text=custom_text or verdict)

        # ---- L5 潜力专家伯乐护航 ----
        elif sc == "l5":
            if button_id in ("start", "l5_nominate"):
                self._reset_session_locked()
                self.phase = "step1"
                self._msg(from_device="iphone", from_agent=ip_a, to_devices=["mac"], to_agents=["xiaojia"], kind="report", topic="一线潜力作者举荐", text=custom_text or f"「{ip_n}」（iPhone）举荐一线实战排障好文：评论口碑极佳但曝光偏低，申请启动「伯乐护航」！")
            elif button_id == "l5_dispatch":
                self.phase = "step2"
                self._msg(from_device="mac", from_agent="xiaojia", to_devices=["android"], to_agents=[an_a], kind="dispatch", topic="伯乐护航质量核验", text=custom_text or f"小稼派单：请 Android（{an_n}）对该一线好文做技术严谨性与客户局点脱敏核验！")
            elif button_id in ("l5_pass", "l5_revise"):
                self.flags["choice"] = button_id
                self.phase = "pending_approval"
                text = (
                    f"「{an_n}」（Android）核验通过：案例扎实、无敏感信息泄露，强烈建议 VIP 岛授予「新锐专家勋章 + 48 小时首页加权」！"
                    if button_id == "l5_pass"
                    else f"「{an_n}」（Android）核验建议：主体价值极高，但需补充 1 处局点脱敏后再行授勋，已提交 VIP 岛定夺！"
                )
                self._msg(from_device="android", from_agent=an_a, to_devices=["mac", "iphone"], to_agents=["xiaojia", ip_a], kind="report", topic="质量核验结论", text=custom_text or text)

    def handle_action(self, body: dict) -> dict:
        action = str(body.get("action") or "")
        with self.lock:
            if action == "switch_scenario":
                sid = str(body.get("scenarioId") or "l1")
                if sid in SCENARIO_BY_ID:
                    self.scenario_id = sid
                    meta = SCENARIO_BY_ID[sid]
                    self.devices["iphone"]["agentId"] = meta["iphoneAgent"]
                    self.devices["android"]["agentId"] = meta["androidAgent"]
                    self._reset_session_locked()
                    self._broadcast_locked()
                return self._snapshot_locked()

            if action == "set_agent":
                device = str(body.get("device") or "")
                agent_id = str(body.get("agentId") or "")
                if device in ("iphone", "android") and agent_id:
                    self.devices[device]["agentId"] = agent_id
                    self._broadcast_locked()
                return self._snapshot_locked()

            if action == "reset":
                self._reset_session_locked()
                self._broadcast_locked()
                return self._snapshot_locked()

            if action == "step":
                device = str(body.get("device") or "mac")
                button_id = str(body.get("buttonId") or "")
                custom_text = body.get("text")
                self._apply_step_locked(device, button_id, str(custom_text) if custom_text else None)
                self._broadcast_locked()
                return self._snapshot_locked()

            if action == "assist":
                prompts = self._build_prompts_locked()
                for dev in ("iphone", "android"):
                    btns = prompts[dev]["buttons"]
                    if btns:
                        # 优先演示有戏剧张力的第二个分支按钮（如提议搬运/液冷辩论），无分支则点第一个
                        chosen = btns[-1]["id"] if len(btns) > 1 else btns[0]["id"]
                        self._apply_step_locked(dev, chosen, None)
                        self._broadcast_locked()
                        break
                return self._snapshot_locked()

            # 兼容旧版 L1 动作名
            compat_map = {
                "mac_dispatch": ("mac", "start"),
                "device_self_check": (str(body.get("device") or "iphone"), "l1_check"),
                "iphone_consult": ("iphone", "l1_consult"),
                "android_reply": ("android", "l1_move" if body.get("choice") == "move" else "l1_mutual"),
                "mac_arbitrate": ("mac", "arbitrate"),
                "mac_decide": ("mac", "reject" if body.get("decision") == "rejected" else "approve"),
                "device_ack": (str(body.get("device") or "iphone"), "ack"),
            }
            if action in compat_map:
                dev, bid = compat_map[action]
                custom_text = body.get("text")
                self._apply_step_locked(dev, bid, str(custom_text) if custom_text else None)
                self._broadcast_locked()
            return self._snapshot_locked()


ROOM = MultiDeviceRoom()


class ThreadingHTTPServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True
    allow_reuse_address = True


class HubHandler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def _cors(self) -> None:
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")

    def _send_json(self, code: int, payload: dict) -> None:
        raw = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self._cors()
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def do_OPTIONS(self) -> None:
        self.send_response(204)
        self._cors()
        self.send_header("Content-Length", "0")
        self.end_headers()

    def do_GET(self) -> None:
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path == "/health":
            self._send_json(200, {"status": "ok", "engine": "multi-device-hub", "lanIp": detect_lan_ip()})
            return
        if parsed.path == "/state":
            self._send_json(200, ROOM.snapshot())
            return
        if parsed.path == "/events":
            qs = urllib.parse.parse_qs(parsed.query)
            device = (qs.get("device", ["mac"])[0] or "mac").strip()
            agent = (qs.get("agent", [""])[0] or "").strip() or None
            q = ROOM.subscribe(device, agent)
            self.send_response(200)
            self._cors()
            self.send_header("Content-Type", "text/event-stream; charset=utf-8")
            self.send_header("Cache-Control", "no-cache")
            self.send_header("Connection", "close")
            self.end_headers()
            try:
                init_payload = json.dumps(ROOM.snapshot(), ensure_ascii=False)
                self.wfile.write(f"data: {init_payload}\n\n".encode("utf-8"))
                self.wfile.flush()
                while True:
                    try:
                        msg = q.get(timeout=18)
                        self.wfile.write(f"data: {msg}\n\n".encode("utf-8"))
                        self.wfile.flush()
                    except queue.Empty:
                        self.wfile.write(b": heartbeat\n\n")
                        self.wfile.flush()
            except (BrokenPipeError, ConnectionResetError, OSError):
                pass
            finally:
                ROOM.unsubscribe(device, q)
            return
        self._send_json(404, {"error": "not found"})

    def do_POST(self) -> None:
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path != "/action":
            self._send_json(404, {"error": "not found"})
            return
        length = int(self.headers.get("Content-Length", "0") or "0")
        raw = self.rfile.read(length) if length > 0 else b"{}"
        try:
            body = json.loads(raw.decode("utf-8"))
        except Exception:
            self._send_json(400, {"error": "invalid json"})
            return
        snap = ROOM.handle_action(body if isinstance(body, dict) else {})
        self._send_json(200, snap)

    def log_message(self, format: str, *args) -> None:  # noqa: A002
        return


if __name__ == "__main__":
    server = ThreadingHTTPServer((HOST, PORT), HubHandler)
    print(f"Jiaxian Multi-Device Hub (L1-L5) listening on http://{HOST}:{PORT} (LAN IP: {detect_lan_ip()})", flush=True)
    server.serve_forever()
