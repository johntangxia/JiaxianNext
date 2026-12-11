#!/usr/bin/env python3
"""
Phase 4 统一安全审计、跨端 L3_CONFIRM HITL 审批队列与 L4_FORBIDDEN 硬隔离引擎（纯 Python 零外部依赖）。

核心安全不变量：
1. 原子持久化至 data_dir/audit_logs.json，保留上限：auditLogs <= 500、approvals <= 200；
2. 边界 b3（L4 绝密数据隔离）服务端硬锁定 enabled=False, locked=True，任何尝试开启均返 403 l4_boundary_locked；
3. HITL 审批单绑定 requesterAccountId + capability + actionType + payloadHash（排除 approvalId 的确定性 SHA-256），
   consume_approval 在单次 with self._lock 临界区内完成全部校验并原子置为 consumed，彻底防重放与并发 TOCTOU；
4. 只暴露纯整型 self.version 属性供 MultiDeviceHub.snapshot() 读取，严禁跨锁嵌套。
"""
from __future__ import annotations

import hashlib
import json
import os
import threading
import time
import uuid
from datetime import datetime, timezone
from typing import Any

from hub_policy import CAPABILITY_IDS, atomic_write_json

VALID_BOUNDARY_IDS = ("b1", "b2", "b3")
VALID_DECISIONS = ("approved", "rejected")
MAX_ACTION_LEN = 200
MAX_SUMMARY_LEN = 500
MAX_ACTION_TYPE_LEN = 64


def _utc_iso() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _hm_time() -> str:
    return datetime.now().strftime("%H:%M:%S")


def compute_payload_hash(action_type: str, payload: dict[str, Any] | None) -> str:
    """计算规范化请求指纹（排除 approvalId 等一次性字段），防低风险批单篡改参数重放。"""
    clean: dict[str, Any] = {}
    if isinstance(payload, dict):
        for k, v in payload.items():
            if k in ("approvalId", "approval_id"):
                continue
            clean[str(k)] = v
    canonical = json.dumps(
        {"actionType": str(action_type or "").strip(), "payload": clean},
        ensure_ascii=False,
        sort_keys=True,
        separators=(",", ":"),
        default=str,
    )
    digest = hashlib.sha256(canonical.encode("utf-8")).hexdigest()
    return f"sha256:{digest}"


def _default_boundaries() -> list[dict[str, Any]]:
    return [
        {
            "id": "b1",
            "title": "L1-L2 自主区 · 内容检索与私密问答",
            "desc": "允许分身自主检索社区技术公开知识库并草拟脱敏回复建议",
            "riskTier": "L1_L2",
            "enabled": True,
            "locked": False,
        },
        {
            "id": "b2",
            "title": "L3 确认区 · 跨频道 PDCA 派单与高危任务",
            "desc": "Agent 发起跨频道调度、VIP 岛拍板或创建增长任务前必须经 L0 人类管理员二次确认",
            "riskTier": "L3_CONFIRM",
            "enabled": True,
            "locked": False,
        },
        {
            "id": "b3",
            "title": "L4 绝密区 · 权限配置与外发隔离（服务端强制锁定）",
            "desc": "严禁任何 Agent 令牌修改账号权限、执行换岗交接、审批 HITL 或修改安全边界",
            "riskTier": "L4_FORBIDDEN",
            "enabled": False,
            "locked": True,
        },
    ]


def _seed_approvals(now_ts: float, ttl: float) -> list[dict[str, Any]]:
    iso = _utc_iso()
    return [
        {
            "id": "ap1",
            "action": "向计算与半导体频道派发「昇腾超节点」跨频道联合互推 PDCA 任务",
            "scope": "L3_CONFIRM · pdca.global.manage",
            "capability": "pdca.global.manage",
            "actionType": "pdca_create",
            "payloadHash": compute_payload_hash(
                "pdca_create",
                {"action": "pdca_create", "title": "昇腾超节点跨频道联合互推", "seed": "ap1"},
            ),
            "requesterAccountId": "acc_admin_01",
            "requesterName": "林致远",
            "requesterActorType": "agent",
            "payloadSummary": "目标：半导体与计算频道 7 日互推引流转化 +18%",
            "status": "pending",
            "createdAt": iso,
            "expiresAt": now_ts + max(ttl, 3600.0),
            "decidedBy": None,
            "decidedByName": None,
            "decidedAt": None,
            "consumedAt": None,
            "seed": True,
        },
        {
            "id": "ap2",
            "action": "批准「无线频道自主分发率异常」告警确认并生成 72h 整改工单",
            "scope": "L3_CONFIRM · pdca.global.manage",
            "capability": "pdca.global.manage",
            "actionType": "ackAlert",
            "payloadHash": compute_payload_hash(
                "ackAlert",
                {"action": "ackAlert", "channel": "无线", "seed": "ap2"},
            ),
            "requesterAccountId": "acc_admin_01",
            "requesterName": "林致远",
            "requesterActorType": "agent",
            "payloadSummary": "告警来源：管理者看板实时巡检（环比 -14.2%）",
            "status": "pending",
            "createdAt": iso,
            "expiresAt": now_ts + max(ttl, 3600.0),
            "decidedBy": None,
            "decidedByName": None,
            "decidedAt": None,
            "consumedAt": None,
            "seed": True,
        },
    ]


def _seed_audit_logs() -> list[dict[str, Any]]:
    iso = _utc_iso()
    hm = _hm_time()
    return [
        {
            "id": "aud_seed_1",
            "time": hm,
            "createdAt": iso,
            "category": "policy_change",
            "severity": "info",
            "actorAccountId": "acc_admin_01",
            "actorName": "林致远",
            "actorType": "human",
            "action": "安全治理基线初始化",
            "target": "b3:L4_FORBIDDEN",
            "result": "allowed",
            "reason": "l4_hard_isolation_enabled",
            "detail": "系统冷启动完成：417 账号权限清单就绪，L4 绝密隔离边界已服务端硬锁定。",
        },
        {
            "id": "aud_seed_2",
            "time": hm,
            "createdAt": iso,
            "category": "hitl_request",
            "severity": "warning",
            "actorAccountId": "acc_admin_01",
            "actorName": "林致远",
            "actorType": "agent",
            "action": "Agent 提交跨频道 PDCA 派单申请",
            "target": "ap1:pdca.global.manage",
            "result": "pending",
            "reason": "l3_confirm_required",
            "detail": "命中 L3_CONFIRM 风险闸门，已拦截执行并入队等待 L0 人类管理员确认。",
        },
    ]


class SecurityAuditStore:
    """线程安全、原子落盘的安全策略 + HITL 审批队列 + 双层审计日志存储引擎。"""

    def __init__(
        self,
        data_dir: str,
        *,
        approval_ttl_seconds: float = 600.0,
        max_audit_logs: int = 500,
        max_approvals: int = 200,
    ) -> None:
        self.data_dir = data_dir
        os.makedirs(self.data_dir, exist_ok=True)
        self.path = os.path.join(self.data_dir, "audit_logs.json")
        self.approval_ttl_seconds = float(approval_ttl_seconds)
        self.max_audit_logs = max(10, int(max_audit_logs))
        self.max_approvals = max(10, int(max_approvals))
        self._lock = threading.Lock()
        self.version: int = 1
        self._twin_active: bool = True
        self._boundaries: list[dict[str, Any]] = _default_boundaries()
        self._approvals: list[dict[str, Any]] = []
        self._audit_logs: list[dict[str, Any]] = []
        self._load_or_seed()

    def _load_or_seed(self) -> None:
        loaded = False
        if os.path.exists(self.path):
            try:
                with open(self.path, "r", encoding="utf-8") as f:
                    raw = json.load(f)
                if isinstance(raw, dict):
                    self.version = max(1, int(raw.get("version") or 1))
                    self._twin_active = bool(raw.get("twinActive", True))
                    saved_bounds = raw.get("boundaries")
                    if isinstance(saved_bounds, list) and saved_bounds:
                        self._boundaries = self._normalize_boundaries(saved_bounds)
                    saved_approvals = raw.get("approvals")
                    if isinstance(saved_approvals, list):
                        self._approvals = [dict(a) for a in saved_approvals if isinstance(a, dict)]
                    saved_logs = raw.get("auditLogs")
                    if isinstance(saved_logs, list):
                        self._audit_logs = [dict(x) for x in saved_logs if isinstance(x, dict)]
                    loaded = True
            except Exception:
                loaded = False
        if not loaded:
            now_ts = time.time()
            self._boundaries = _default_boundaries()
            self._approvals = _seed_approvals(now_ts, self.approval_ttl_seconds)
            self._audit_logs = _seed_audit_logs()
            self._save_locked()

    def _normalize_boundaries(self, items: list[Any]) -> list[dict[str, Any]]:
        defaults = {b["id"]: dict(b) for b in _default_boundaries()}
        for item in items:
            if not isinstance(item, dict):
                continue
            bid = str(item.get("id") or "")
            if bid in defaults:
                defaults[bid]["enabled"] = bool(item.get("enabled", defaults[bid]["enabled"]))
        # 服务端永远硬锁定 b3 为 False
        defaults["b3"]["enabled"] = False
        defaults["b3"]["locked"] = True
        return [defaults[bid] for bid in VALID_BOUNDARY_IDS]

    def _prune_locked(self) -> None:
        if len(self._audit_logs) > self.max_audit_logs:
            self._audit_logs = self._audit_logs[: self.max_audit_logs]
        if len(self._approvals) > self.max_approvals:
            pending = [a for a in self._approvals if a.get("status") == "pending"]
            others = [a for a in self._approvals if a.get("status") != "pending"]
            keep_others = max(0, self.max_approvals - len(pending))
            merged = pending + others[:keep_others]
            if len(merged) > self.max_approvals:
                merged = merged[: self.max_approvals]
            self._approvals = merged

    def _save_locked(self) -> None:
        self._prune_locked()
        atomic_write_json(
            self.path,
            {
                "version": self.version,
                "twinActive": self._twin_active,
                "boundaries": self._boundaries,
                "approvals": self._approvals,
                "auditLogs": self._audit_logs,
            },
        )

    def _append_audit_locked(
        self,
        *,
        category: str,
        severity: str,
        actor_account_id: str,
        actor_name: str,
        actor_type: str,
        action: str,
        target: str,
        result: str,
        reason: str,
        detail: str,
        bump_version: bool = False,
    ) -> dict[str, Any]:
        entry = {
            "id": f"aud_{int(time.time() * 1000)}_{uuid.uuid4().hex[:6]}",
            "time": _hm_time(),
            "createdAt": _utc_iso(),
            "category": str(category or "system")[:40],
            "severity": str(severity or "info")[:20],
            "actorAccountId": str(actor_account_id or "anonymous")[:64],
            "actorName": str(actor_name or actor_account_id or "匿名")[:64],
            "actorType": "agent" if actor_type == "agent" else "human",
            "action": str(action or "")[:MAX_ACTION_LEN],
            "target": str(target or "")[:120],
            "result": str(result or "")[:32],
            "reason": str(reason or "")[:120],
            "detail": str(detail or "")[:MAX_SUMMARY_LEN],
        }
        self._audit_logs.insert(0, entry)
        if bump_version:
            self.version += 1
        self._save_locked()
        return dict(entry)

    def record_audit(
        self,
        *,
        category: str,
        severity: str,
        actor_account_id: str,
        actor_name: str,
        actor_type: str,
        action: str,
        target: str,
        result: str,
        reason: str,
        detail: str,
        bump_version: bool = False,
    ) -> dict[str, Any]:
        """写入双层审计日志（bump_version 仅在写路径/非只读接口允许设为 True，防止 GET 403 放大死循环）。"""
        with self._lock:
            return self._append_audit_locked(
                category=category,
                severity=severity,
                actor_account_id=actor_account_id,
                actor_name=actor_name,
                actor_type=actor_type,
                action=action,
                target=target,
                result=result,
                reason=reason,
                detail=detail,
                bump_version=bump_version,
            )

    def get_overview(self) -> dict[str, Any]:
        with self._lock:
            approvals = [dict(a) for a in self._approvals]
            logs = [dict(x) for x in self._audit_logs[:120]]
            bounds = [dict(b) for b in self._boundaries]
            pending_count = sum(1 for a in approvals if a.get("status") == "pending")
            consumed_count = sum(1 for a in approvals if a.get("status") == "consumed")
            l4_blocked_count = sum(1 for x in self._audit_logs if x.get("category") == "l4_blocked")
            a2a_blocked_count = sum(1 for x in self._audit_logs if x.get("category") == "a2a_blocked")
            return {
                "securityVersion": self.version,
                "twinActive": self._twin_active,
                "boundaries": bounds,
                "approvals": approvals,
                "auditLogs": logs,
                "summary": {
                    "pendingApprovals": pending_count,
                    "consumedApprovals": consumed_count,
                    "l4BlockedCount": l4_blocked_count,
                    "a2aBlockedCount": a2a_blocked_count,
                    "totalAuditLogs": len(self._audit_logs),
                },
            }

    def list_audit_logs(
        self,
        *,
        category: str = "",
        severity: str = "",
        limit: int = 100,
    ) -> dict[str, Any]:
        cat = str(category or "").strip()
        sev = str(severity or "").strip()
        lim = max(1, min(int(limit or 100), self.max_audit_logs))
        with self._lock:
            items = []
            for entry in self._audit_logs:
                if cat and cat != "all" and entry.get("category") != cat:
                    continue
                if sev and sev != "all" and entry.get("severity") != sev:
                    continue
                items.append(dict(entry))
                if len(items) >= lim:
                    break
            return {
                "securityVersion": self.version,
                "total": len(self._audit_logs),
                "items": items,
            }

    def create_approval(
        self,
        *,
        claims: dict[str, Any],
        manifest: dict[str, Any],
        capability: str,
        action_type: str,
        action_label: str,
        payload_summary: str,
        raw_payload: dict[str, Any] | None = None,
    ) -> tuple[int, dict[str, Any]]:
        cap = str(capability or "").strip()
        atype = str(action_type or "").strip()
        label = str(action_label or "").strip()
        summary = str(payload_summary or "").strip()
        if not cap or cap not in CAPABILITY_IDS:
            return 400, {"error": "invalid_capability", "reason": f"unknown_capability:{cap}"}
        if cap not in set(manifest.get("capabilities") or []):
            return 403, {"error": "forbidden", "reason": f"missing_capability:{cap}"}
        if not atype or len(atype) > MAX_ACTION_TYPE_LEN:
            return 400, {"error": "invalid_action_type", "reason": "action_type_empty_or_too_long"}
        if not label:
            label = f"高危动作确认 · {atype}"
        label = label[:MAX_ACTION_LEN]
        summary = summary[:MAX_SUMMARY_LEN]

        actor_id = str(claims.get("accountId") or "")
        actor_name = str(manifest.get("displayName") or actor_id)
        actor_type = "agent" if claims.get("actorType") == "agent" else "human"
        p_hash = compute_payload_hash(atype, raw_payload if isinstance(raw_payload, dict) else {"actionType": atype})
        now_ts = time.time()
        approval_id = f"hitl_{int(now_ts * 1000)}_{uuid.uuid4().hex[:6]}"

        record = {
            "id": approval_id,
            "action": label,
            "scope": f"L3_CONFIRM · {cap}",
            "capability": cap,
            "actionType": atype,
            "payloadHash": p_hash,
            "requesterAccountId": actor_id,
            "requesterName": actor_name,
            "requesterActorType": actor_type,
            "payloadSummary": summary or f"待确认动作：{atype}",
            "status": "pending",
            "createdAt": _utc_iso(),
            "expiresAt": now_ts + self.approval_ttl_seconds,
            "decidedBy": None,
            "decidedByName": None,
            "decidedAt": None,
            "consumedAt": None,
        }

        with self._lock:
            self._approvals.insert(0, record)
            self.version += 1
            self._append_audit_locked(
                category="hitl_request",
                severity="warning",
                actor_account_id=actor_id,
                actor_name=actor_name,
                actor_type=actor_type,
                action=f"提交 L3_CONFIRM 审批申请：{label}",
                target=f"{approval_id}:{cap}",
                result="pending",
                reason="l3_confirm_required",
                detail=f"{actor_name}({actor_type}) 发起 {atype}，已生成待审单 {approval_id}。",
                bump_version=False,
            )
            return 201, {"approval": dict(record), "securityVersion": self.version}

    def decide_approval(
        self,
        *,
        approval_id: str,
        decision: str,
        decider_account_id: str,
        decider_name: str,
        decider_actor_type: str = "human",
    ) -> tuple[int, dict[str, Any]]:
        aid = str(approval_id or "").strip()
        dec = str(decision or "").strip().lower()
        if dec not in VALID_DECISIONS:
            return 400, {"error": "invalid_decision", "reason": "decision_must_be_approved_or_rejected"}

        with self._lock:
            target = None
            for item in self._approvals:
                if item.get("id") == aid:
                    target = item
                    break
            if not target:
                return 404, {"error": "approval_not_found", "reason": f"unknown_approval:{aid}"}
            if target.get("status") != "pending":
                return 409, {
                    "error": "already_decided",
                    "reason": f"approval_status_is_{target.get('status')}",
                    "approval": dict(target),
                }
            target["status"] = dec
            target["decidedBy"] = decider_account_id
            target["decidedByName"] = decider_name
            target["decidedAt"] = _utc_iso()
            self.version += 1
            self._append_audit_locked(
                category="hitl_decision",
                severity="info" if dec == "approved" else "warning",
                actor_account_id=decider_account_id,
                actor_name=decider_name,
                actor_type=decider_actor_type,
                action=f"{'批准' if dec == 'approved' else '驳回'} L3 审批单：{target.get('action')}",
                target=f"{aid}:{target.get('capability')}",
                result=dec,
                reason="human_admin_decision",
                detail=f"L0 人类管理员 {decider_name} 将审批单 {aid} 决断为 {dec}。",
                bump_version=False,
            )
            return 200, {"approval": dict(target), "securityVersion": self.version}

    def consume_approval(
        self,
        *,
        approval_id: str,
        requester_account_id: str,
        requester_name: str,
        requester_actor_type: str,
        expected_capability: str,
        expected_action_type: str,
        expected_payload_hash: str,
    ) -> tuple[int, dict[str, Any]]:
        """单锁原子校验并核销一次性 approvalId（防跨账号、防参数篡改重放、防并发 TOCTOU）。"""
        aid = str(approval_id or "").strip()
        if not aid:
            return 400, {"error": "missing_approval_id", "reason": "missing_approval_id"}

        now_ts = time.time()
        with self._lock:
            target = None
            for item in self._approvals:
                if item.get("id") == aid:
                    target = item
                    break
            if not target:
                return 404, {"error": "approval_not_found", "reason": f"unknown_approval:{aid}"}

            status = str(target.get("status") or "")
            if status == "consumed":
                self._append_audit_locked(
                    category="l4_blocked",
                    severity="critical",
                    actor_account_id=requester_account_id,
                    actor_name=requester_name,
                    actor_type=requester_actor_type,
                    action=f"拦截审批单二次重放：{expected_action_type}",
                    target=f"{aid}:{expected_capability}",
                    result="blocked",
                    reason="already_consumed",
                    detail=f"审批单 {aid} 已于 {target.get('consumedAt')} 核销，拒绝重复使用。",
                    bump_version=True,
                )
                return 409, {"error": "already_consumed", "reason": "already_consumed"}

            if status != "approved":
                return 403, {
                    "error": "approval_not_approved",
                    "reason": f"approval_status_is_{status}",
                }

            expires_at = float(target.get("expiresAt") or 0)
            if expires_at > 0 and now_ts > expires_at:
                return 410, {"error": "approval_expired", "reason": "approval_expired"}

            if str(target.get("requesterAccountId") or "") != str(requester_account_id or ""):
                self._append_audit_locked(
                    category="l4_blocked",
                    severity="critical",
                    actor_account_id=requester_account_id,
                    actor_name=requester_name,
                    actor_type=requester_actor_type,
                    action=f"拦截跨账号冒用审批单：{expected_action_type}",
                    target=f"{aid}:{expected_capability}",
                    result="blocked",
                    reason="approval_requester_mismatch",
                    detail=f"审批单 {aid} 归属 {target.get('requesterAccountId')}，拒绝由 {requester_account_id} 核销。",
                    bump_version=True,
                )
                return 403, {"error": "forbidden", "reason": "approval_requester_mismatch"}

            if (
                str(target.get("capability") or "") != str(expected_capability or "")
                or str(target.get("actionType") or "") != str(expected_action_type or "")
            ):
                self._append_audit_locked(
                    category="l4_blocked",
                    severity="critical",
                    actor_account_id=requester_account_id,
                    actor_name=requester_name,
                    actor_type=requester_actor_type,
                    action=f"拦截跨动作错绑审批单：{expected_action_type}",
                    target=f"{aid}:{expected_capability}",
                    result="blocked",
                    reason="approval_scope_mismatch",
                    detail=f"审批单 {aid} 绑定 {target.get('capability')}/{target.get('actionType')}，与请求 {expected_capability}/{expected_action_type} 不符。",
                    bump_version=True,
                )
                return 403, {"error": "forbidden", "reason": "approval_scope_mismatch"}

            if str(target.get("payloadHash") or "") != str(expected_payload_hash or ""):
                self._append_audit_locked(
                    category="l4_blocked",
                    severity="critical",
                    actor_account_id=requester_account_id,
                    actor_name=requester_name,
                    actor_type=requester_actor_type,
                    action=f"拦截参数篡改审批单重放：{expected_action_type}",
                    target=f"{aid}:{expected_capability}",
                    result="blocked",
                    reason="approval_payload_mismatch",
                    detail=f"审批单 {aid} 的参数指纹校验失败，疑似替换高危参数重放。",
                    bump_version=True,
                )
                return 403, {"error": "forbidden", "reason": "approval_payload_mismatch"}

            # 原子置为 consumed 并持久化（释放锁后调用方才可执行下游动作）
            target["status"] = "consumed"
            target["consumedAt"] = _utc_iso()
            self.version += 1
            self._append_audit_locked(
                category="gateway_exec",
                severity="info",
                actor_account_id=requester_account_id,
                actor_name=requester_name,
                actor_type=requester_actor_type,
                action=f"核销 L3 审批单并放行执行：{target.get('action')}",
                target=f"{aid}:{expected_capability}",
                result="consumed",
                reason="approval_consumed_once",
                detail=f"审批单 {aid} 已一次性核销（批准人：{target.get('decidedByName') or target.get('decidedBy')}），动作 {expected_action_type} 获准执行。",
                bump_version=False,
            )
            return 200, {"approval": dict(target), "securityVersion": self.version}

    def update_policy(
        self,
        *,
        actor_account_id: str,
        actor_name: str,
        actor_type: str,
        twin_active: Any = None,
        boundary_id: Any = None,
        enabled: Any = None,
    ) -> tuple[int, dict[str, Any]]:
        if twin_active is None and boundary_id is None:
            return 400, {"error": "empty_policy_update", "reason": "nothing_to_update"}

        if twin_active is not None and not isinstance(twin_active, bool):
            return 400, {"error": "invalid_twin_active", "reason": "twinActive_must_be_bool"}

        bid_str: str | None = None
        if boundary_id is not None:
            if not isinstance(boundary_id, str) or boundary_id not in VALID_BOUNDARY_IDS:
                return 400, {"error": "invalid_boundary_id", "reason": f"boundary_must_be_in_{VALID_BOUNDARY_IDS}"}
            if not isinstance(enabled, bool):
                return 400, {"error": "invalid_enabled", "reason": "enabled_must_be_bool"}
            bid_str = boundary_id

        with self._lock:
            if bid_str == "b3" and enabled is True:
                self._append_audit_locked(
                    category="l4_blocked",
                    severity="critical",
                    actor_account_id=actor_account_id,
                    actor_name=actor_name,
                    actor_type=actor_type,
                    action="尝试解除 L4 绝密隔离边界（b3）",
                    target="b3:L4_FORBIDDEN",
                    result="blocked",
                    reason="l4_boundary_locked",
                    detail=f"服务端硬锁定拒绝将 L4 绝密区边界 b3 设为开启（操作人：{actor_name}）。",
                    bump_version=True,
                )
                return 403, {"error": "l4_boundary_locked", "reason": "l4_boundary_locked"}

            changes: list[str] = []
            if twin_active is not None:
                self._twin_active = twin_active
                changes.append(f"twinActive={'ON' if twin_active else 'OFF'}")

            if bid_str is not None:
                for b in self._boundaries:
                    if b["id"] == bid_str:
                        b["enabled"] = False if bid_str == "b3" else bool(enabled)
                        changes.append(f"{bid_str}={'ON' if b['enabled'] else 'OFF'}")
                        break

            self.version += 1
            self._append_audit_locked(
                category="policy_change",
                severity="info",
                actor_account_id=actor_account_id,
                actor_name=actor_name,
                actor_type=actor_type,
                action=f"更新安全边界策略（{', '.join(changes)}）",
                target=bid_str or "twinActive",
                result="allowed",
                reason="policy_updated",
                detail=f"L0 人类管理员 {actor_name} 调整安全策略：{', '.join(changes)}。",
                bump_version=False,
            )
            return 200, {
                "securityVersion": self.version,
                "twinActive": self._twin_active,
                "boundaries": [dict(b) for b in self._boundaries],
            }
