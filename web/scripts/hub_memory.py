#!/usr/bin/env python3
"""
稼先社区三层强隔离记忆与组织资产引擎（Phase 2 · 纯 Python 无副作用模块）。

三层命名空间铁律：
  1) global               — 全站组织公有资产（仅 L0_GLOBAL 管理员激活 global:xiaojia 时读写）
  2) channel:<channelId>  — 频道组织公有资产（仅 L1_CHANNEL 当前负责人激活 channel:<id> 时读写；换岗完整移交）
  3) personal:<accountId> — 个人绝对私有资产（仅账号本人激活 personal:<uid> 时读写；管理员亦禁止跨账号读取）

所有校验均强制双重验证：
  claims["activeContextId"] == manifest["contextId"] 且 requested_ns == manifest["memoryNamespace"]。
"""
from __future__ import annotations

import copy
import json
import os
import secrets
import threading
import time
from datetime import datetime, timezone
from typing import Any

from hub_policy import CHANNEL_BY_ID, CHANNELS, atomic_write_json


def _utc_iso() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def scope_label_for_namespace(namespace: str) -> str:
    if namespace == "global":
        return "🌐 全站组织记忆 (global)"
    if namespace.startswith("channel:"):
        cid = namespace.split(":", 1)[1]
        cname = CHANNEL_BY_ID.get(cid, {}).get("name", cid)
        return f"🏢 {cname}频道组织资产 ({namespace})"
    if namespace.startswith("personal:"):
        return f"🔒 个人私有记忆 ({namespace})"
    return namespace


def authorize_memory_namespace(
    claims: dict[str, Any] | None,
    manifest: dict[str, Any] | None,
    requested_ns: str | None = None,
) -> tuple[bool, int, str, str]:
    """
    严格校验当前令牌是否允许访问目标记忆命名空间。
    返回: (ok, status_code, reason, resolved_namespace)
    """
    if not claims or not manifest:
        return False, 401, "missing_or_invalid_token", ""

    # 纵深防御：即使 get_session_bundle 做过回落，也绝不允许旧岗位令牌静默访问其他上下文
    if claims.get("activeContextId") != manifest.get("contextId"):
        return False, 403, "context_revoked", ""

    active_ns = str(manifest.get("memoryNamespace") or "")
    if not active_ns:
        return False, 403, "missing_memory_namespace", ""

    # 个人私有命名空间铁律：只能由本人访问
    target_ns = requested_ns.strip() if isinstance(requested_ns, str) and requested_ns.strip() else active_ns
    if target_ns.startswith("personal:"):
        owner_id = target_ns.split(":", 1)[1]
        if owner_id != claims.get("accountId"):
            return False, 403, "personal_memory_forbidden_cross_account", ""

    if target_ns != active_ns:
        return False, 403, f"namespace_mismatch:expected_{active_ns}", ""

    return True, 200, "ok", active_ns


def _make_entry(
    namespace: str,
    text: str,
    *,
    source: str = "manual",
    created_by: str = "system",
    created_by_name: str = "系统",
) -> dict[str, Any]:
    return {
        "id": f"mem_{int(time.time() * 1000)}_{secrets.token_hex(3)}",
        "namespace": namespace,
        "text": text.strip(),
        "source": source,
        "createdBy": created_by,
        "createdByName": created_by_name,
        "createdAt": _utc_iso(),
    }


def _build_seed_namespaces() -> dict[str, list[dict[str, Any]]]:
    data: dict[str, list[dict[str, Any]]] = {
        "global": [
            _make_entry(
                "global",
                "全站治理基线：所有跨频道 PDCA 方案须经 T+3 复盘沉淀 Playbook 后方可归档为全站标准打法",
                source="seed",
                created_by="acc_admin_01",
                created_by_name="林致远",
            ),
            _make_entry(
                "global",
                "全站运营节奏：每天 08:30 巡检 26 领域频道健康度，无线/服务软件自主分发率低于 58% 时优先预警",
                source="seed",
                created_by="acc_admin_01",
                created_by_name="林致远",
            ),
            _make_entry(
                "global",
                "权限合规红线：账号与 Agent 权限变更（L4）仅限人类管理员操作，严禁任何 Agent 自动提权",
                source="seed",
                created_by="acc_admin_01",
                created_by_name="林致远",
            ),
        ]
    }
    for ch in CHANNELS:
        cid = ch["id"]
        cname = ch["name"]
        mascot = ch["mascotTitle"]
        ns = f"channel:{cid}"
        data[ns] = [
            _make_entry(
                ns,
                f"【{cname}频道 SOP】{mascot} 每日 09:00 巡检本频道近 4 天浏览与头部实战帖，优先联动相邻领域做详情页互推",
                source="seed",
                created_by=f"acc_lead_{cid}",
                created_by_name=f"{cname}频道组织资产",
            ),
            _make_entry(
                ns,
                f"【{cname} 1+1 研讨规范】跨领域课题研讨时优先邀请本领域认证专家入席，由 {mascot} 先行整理数据简报",
                source="seed",
                created_by=f"acc_lead_{cid}",
                created_by_name=f"{cname}频道组织资产",
            ),
        ]
    return data


def _default_personal_seeds(namespace: str, account_id: str) -> list[dict[str, Any]]:
    return [
        _make_entry(
            namespace,
            "个人阅读偏好：偏好结构化对比表格与一线架构实测数据，少说冗长客套话",
            source="seed",
            created_by=account_id,
            created_by_name="个人私有记忆",
        ),
        _make_entry(
            namespace,
            "个人创作习惯：零散技术笔记优先整理为「背景问题 → 落地架构 → 实测收益」三段式专栏草稿",
            source="seed",
            created_by=account_id,
            created_by_name="个人私有记忆",
        ),
    ]


class MemoryStore:
    def __init__(self, data_dir: str | None = None) -> None:
        default_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)), "data")
        self.data_dir = data_dir or default_dir
        self.state_path = os.path.join(self.data_dir, "scoped_memories.json")
        self._lock = threading.Lock()
        self._namespaces: dict[str, list[dict[str, Any]]] = {}
        self._load_or_seed()

    def _load_or_seed(self) -> None:
        if os.path.exists(self.state_path):
            try:
                with open(self.state_path, "r", encoding="utf-8") as f:
                    saved = json.load(f)
                if isinstance(saved, dict) and isinstance(saved.get("namespaces"), dict):
                    self._namespaces = saved["namespaces"]
                    return
            except Exception:
                pass
        self._namespaces = _build_seed_namespaces()
        self._save_locked()

    def _save_locked(self) -> None:
        atomic_write_json(self.state_path, {"namespaces": self._namespaces})

    def _ensure_namespace_locked(self, namespace: str) -> list[dict[str, Any]]:
        if namespace not in self._namespaces:
            if namespace.startswith("personal:"):
                acc_id = namespace.split(":", 1)[1]
                self._namespaces[namespace] = _default_personal_seeds(namespace, acc_id)
                self._save_locked()
            else:
                self._namespaces[namespace] = []
        return self._namespaces[namespace]

    def list_memories(self, namespace: str) -> list[dict[str, Any]]:
        with self._lock:
            items = self._ensure_namespace_locked(namespace)
            return copy.deepcopy(items)

    def count_memories(self, namespace: str) -> int:
        with self._lock:
            items = self._ensure_namespace_locked(namespace)
            return len(items)

    def add_memory(
        self,
        namespace: str,
        text: str,
        *,
        created_by: str,
        created_by_name: str,
        source: str = "manual",
    ) -> tuple[dict[str, Any], list[dict[str, Any]]]:
        clean = (text or "").strip()
        if not clean:
            raise ValueError("empty_memory_text")
        with self._lock:
            items = self._ensure_namespace_locked(namespace)
            entry = _make_entry(
                namespace,
                clean[:400],
                source=source,
                created_by=created_by,
                created_by_name=created_by_name,
            )
            items.insert(0, entry)
            if len(items) > 120:
                del items[120:]
            self._save_locked()
            return copy.deepcopy(entry), copy.deepcopy(items)

    def delete_memory(self, namespace: str, memory_id: str) -> tuple[str, list[dict[str, Any]]]:
        """
        删除指定命名空间下的记忆。
        返回: (status, items) 其中 status 为 "deleted" | "cross_namespace" | "not_found"。
        """
        mid = (memory_id or "").strip()
        with self._lock:
            items = self._ensure_namespace_locked(namespace)
            for idx, entry in enumerate(items):
                if entry.get("id") == mid:
                    items.pop(idx)
                    self._save_locked()
                    return "deleted", copy.deepcopy(items)
            # 区分跨空间删除 (403) 与完全不存在 (404)
            for other_ns, other_items in self._namespaces.items():
                if other_ns == namespace:
                    continue
                if any(e.get("id") == mid for e in other_items):
                    return "cross_namespace", copy.deepcopy(items)
            return "not_found", copy.deepcopy(items)

    def record_pdca_playbook(
        self,
        *,
        primary_agent: str,
        title: str,
        gain: str,
        plan_summary: str,
    ) -> None:
        """PDCA 闭环沉淀组织战果至 global 及对应频道组织命名空间（绝不写入个人私有空间）。"""
        text = f"【PDCA 战果】{title}（收益 {gain}）：{plan_summary}"
        with self._lock:
            g_items = self._ensure_namespace_locked("global")
            g_items.insert(
                0,
                _make_entry(
                    "global",
                    text[:400],
                    source="pdca_playbook",
                    created_by="acc_admin_01",
                    created_by_name="PDCA 自动闭环",
                ),
            )
            if primary_agent in CHANNEL_BY_ID:
                ch_ns = f"channel:{primary_agent}"
                c_items = self._ensure_namespace_locked(ch_ns)
                c_items.insert(
                    0,
                    _make_entry(
                        ch_ns,
                        text[:400],
                        source="pdca_playbook",
                        created_by=f"acc_lead_{primary_agent}",
                        created_by_name="PDCA 自动闭环",
                    ),
                )
            self._save_locked()

    def record_handover(
        self,
        *,
        channel_id: str,
        from_name: str,
        to_name: str,
        operator_name: str,
        note: str = "",
    ) -> int:
        """在频道组织记忆中记录换岗交接轨迹，返回当前该频道记忆总数。"""
        cname = CHANNEL_BY_ID.get(channel_id, {}).get("name", channel_id)
        ns = f"channel:{channel_id}"
        extra = f"（备注：{note.strip()}）" if note and note.strip() else ""
        text = f"【组织岗位交接】{cname}频道负责人由「{from_name}」正式移交至「{to_name}」，原频道记忆与 PDCA 资产完整继承{extra}"
        with self._lock:
            c_items = self._ensure_namespace_locked(ns)
            c_items.insert(
                0,
                _make_entry(
                    ns,
                    text[:400],
                    source="handover",
                    created_by="acc_admin_01",
                    created_by_name=operator_name,
                ),
            )
            self._save_locked()
            return len(c_items)
