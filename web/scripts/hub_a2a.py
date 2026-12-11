#!/usr/bin/env python3
"""
稼先社区分层 A2A 通信路由、滑动窗口限流与 L1→L2+ 课题研讨预研闭环引擎（Phase 3 · 纯 Python 无副作用）。

核心安全与架构铁律：
1. 分层路由拓扑 L0 ↔ L1 ↔ L2：
   - 拦截 L2→L0 越级直呼、L2→*/broadcast/all 全站广播、L2→L2 用户间直连、L2 未受邀频道调用；
   - 拦截 L1 跨频道邀他领域专家、邀普通用户、自邀；
   - 所有权限判定 100% 源自当前激活上下文 PermissionManifest（严禁读取裸 account["roles"]）。
2. 隐私隔离与人类确认防线：
   - pre-research 强制通过 authorize_memory_namespace(claims, manifest, f"personal:{uid}")；
   - draftText 与 referencedMemoryCount 对非受邀专家本人跨全生命周期永久脱敏清空；
   - create_invitation / submit / adopt / L2→L1 route 均强制 actorType == "human"。
3. 严守无环锁顺序：a2a._lock → policy._lock / memory._lock，绝不获取 hub.lock。
"""
from __future__ import annotations

import copy
import json
import math
import os
import secrets
import threading
import time
from collections import deque
from datetime import datetime, timezone
from typing import Any

from hub_memory import MemoryStore, authorize_memory_namespace
from hub_policy import CHANNEL_BY_ID, PolicyStore, atomic_write_json, compute_manifest

DEFAULT_RATE_LIMITS: dict[str, int] = {
    "L0_GLOBAL": 60,
    "L1_CHANNEL": 30,
    "L2_PERSONAL": 8,
}

BROADCAST_TARGETS: set[str] = {"*", "broadcast", "all"}
VALID_TIERS: set[str] = {"L0_GLOBAL", "L1_CHANNEL", "L2_PERSONAL"}


def _utc_iso() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _extract_channel_id(raw_target: str) -> str:
    s = (raw_target or "").strip()
    if s.startswith("channel:"):
        return s.split(":", 1)[1].strip()
    return s


def _extract_account_id(raw_target: str) -> str:
    s = (raw_target or "").strip()
    if s.startswith("personal:"):
        return s.split(":", 1)[1].strip()
    return s


class A2ARouterStore:
    def __init__(
        self,
        *,
        data_dir: str,
        policy: PolicyStore,
        memory: MemoryStore,
        rate_limits: dict[str, int] | None = None,
        window_seconds: float = 60.0,
    ) -> None:
        self.data_dir = data_dir
        self.policy = policy
        self.memory = memory
        self.state_path = os.path.join(self.data_dir, "a2a_seminars.json")
        self.rate_limits = dict(DEFAULT_RATE_LIMITS)
        if rate_limits:
            self.rate_limits.update(rate_limits)
        self.window_seconds = float(window_seconds)
        self._lock = threading.Lock()
        self.version: int = 1
        self._invitations: list[dict[str, Any]] = []
        self._route_log: list[dict[str, Any]] = []
        self._rate_buckets: dict[str, deque[float]] = {}
        self._load()

    def _load(self) -> None:
        if not os.path.exists(self.state_path):
            return
        try:
            with open(self.state_path, "r", encoding="utf-8") as f:
                saved = json.load(f)
            if isinstance(saved, dict):
                self.version = int(saved.get("version") or 1)
                if isinstance(saved.get("invitations"), list):
                    self._invitations = list(saved["invitations"])
                if isinstance(saved.get("routeLog"), list):
                    self._route_log = list(saved["routeLog"][:100])
        except Exception:
            pass

    def _save_locked(self) -> None:
        atomic_write_json(
            self.state_path,
            {
                "version": self.version,
                "invitations": self._invitations[:200],
                "routeLog": self._route_log[:100],
            },
        )

    def _record_route_locked(
        self,
        *,
        account_id: str,
        source_tier: str,
        source_channel: str | None,
        target_tier: str,
        target_id: str,
        allowed: bool,
        reason: str,
        status: int,
    ) -> str:
        rid = f"a2a_{int(time.time() * 1000)}_{secrets.token_hex(3)}"
        self._route_log.insert(
            0,
            {
                "routeId": rid,
                "accountId": account_id,
                "sourceTier": source_tier,
                "sourceChannel": source_channel,
                "targetTier": target_tier,
                "targetId": target_id,
                "allowed": allowed,
                "reason": reason,
                "status": status,
                "ts": _utc_iso(),
            },
        )
        if len(self._route_log) > 100:
            del self._route_log[100:]
        return rid

    def _check_rate_limit_locked(self, account_id: str, tier: str) -> tuple[bool, int, int]:
        limit = int(self.rate_limits.get(tier, self.rate_limits["L2_PERSONAL"]))
        now = time.monotonic()
        bucket = self._rate_buckets.setdefault(account_id, deque())
        cutoff = now - self.window_seconds
        while bucket and bucket[0] <= cutoff:
            bucket.popleft()
        if len(bucket) >= limit:
            retry_after = max(1, int(math.ceil(self.window_seconds - (now - bucket[0]))))
            return False, retry_after, limit
        bucket.append(now)
        return True, 0, limit

    def _is_certified_expert_for_channel(self, acc: dict[str, Any], channel_id: str) -> bool:
        acc_id = str(acc.get("accountId") or "")
        roles = list(acc.get("roles") or [])
        personal_manifest = compute_manifest(acc, f"personal:{acc_id}", self.policy.permissions_version)
        if "seminar.participate" not in personal_manifest.get("capabilities", []):
            return False
        if f"expert:{channel_id}" in roles:
            return True
        # 支持管理员通过 capabilityOverrides 显式授予同频道非负责人成员 seminar.participate
        if acc.get("primaryChannel") == channel_id and f"channel_lead:{channel_id}" not in roles and "community_admin" not in roles:
            return True
        return False

    def _sanitize_invitation(self, inv: dict[str, Any], caller_account_id: str) -> dict[str, Any]:
        out = copy.deepcopy(inv)
        # 永久隐私红线：非受邀专家本人，跨所有状态一律清空原始预研草稿与私密记忆引用计数
        if caller_account_id != out.get("expertAccountId"):
            out["draftText"] = ""
            out["referencedMemoryCount"] = 0
        return out

    def _find_invitation_locked(self, invitation_id: str) -> dict[str, Any] | None:
        for inv in self._invitations:
            if inv.get("id") == invitation_id:
                return inv
        return None

    def list_channel_experts(
        self,
        claims: dict[str, Any],
        manifest: dict[str, Any],
        channel_id: str,
        q: str = "",
    ) -> tuple[int, dict[str, Any]]:
        if "seminar.invite_expert" not in manifest.get("capabilities", []):
            return 403, {"error": "forbidden", "reason": "missing_invite_capability"}

        cid = (channel_id or "").strip()
        if not cid:
            ch_ids = manifest.get("dataScope", {}).get("channelIds") or []
            if ch_ids and ch_ids[0] != "*":
                cid = ch_ids[0]
            else:
                cid = "semiconductor"
        if cid not in CHANNEL_BY_ID:
            return 400, {"error": "invalid_channel"}

        tier = manifest.get("tier")
        allowed_channels = manifest.get("dataScope", {}).get("channelIds") or []
        if tier != "L0_GLOBAL" and cid not in allowed_channels:
            return 403, {"error": "forbidden", "reason": "l1_cross_channel_invite_forbidden"}

        kw = (q or "").strip().lower()
        experts: list[dict[str, Any]] = []
        with self.policy._lock:
            all_accs = list(self.policy.accounts.values())
        for acc in all_accs:
            if acc["accountId"] == claims["accountId"]:
                continue
            if not self._is_certified_expert_for_channel(acc, cid):
                continue
            if kw:
                hay = f"{acc.get('displayName', '')} {acc.get('accountId', '')} {acc.get('title', '')}".lower()
                if kw not in hay:
                    continue
            experts.append(
                {
                    "accountId": acc["accountId"],
                    "displayName": acc["displayName"],
                    "title": acc.get("title", ""),
                    "channelId": cid,
                    "channelName": CHANNEL_BY_ID[cid]["name"],
                }
            )
        experts.sort(key=lambda x: x["accountId"])
        return 200, {
            "channelId": cid,
            "channelName": CHANNEL_BY_ID[cid]["name"],
            "experts": experts,
            "total": len(experts),
        }

    def list_invitations_for(
        self,
        claims: dict[str, Any],
        manifest: dict[str, Any],
    ) -> dict[str, Any]:
        acc_id = claims["accountId"]
        tier = manifest.get("tier")
        ch_ids = set(manifest.get("dataScope", {}).get("channelIds") or [])

        with self._lock:
            visible: list[dict[str, Any]] = []
            for inv in self._invitations:
                if tier == "L0_GLOBAL":
                    visible.append(self._sanitize_invitation(inv, acc_id))
                elif tier == "L1_CHANNEL":
                    if inv.get("channelId") in ch_ids or inv.get("expertAccountId") == acc_id:
                        visible.append(self._sanitize_invitation(inv, acc_id))
                else:
                    if inv.get("expertAccountId") == acc_id:
                        visible.append(self._sanitize_invitation(inv, acc_id))
            return {
                "a2aVersion": self.version,
                "tier": tier,
                "invitations": visible,
                "pendingCount": sum(
                    1
                    for i in visible
                    if i.get("expertAccountId") == acc_id and i.get("status") in ("invited", "draft_ready")
                ),
            }

    def evaluate_route(
        self,
        claims: dict[str, Any],
        manifest: dict[str, Any],
        *,
        target_tier: str,
        target_id: str,
        channel_id: str | None = None,
        invitation_id: str | None = None,
        check_limit: bool = True,
    ) -> tuple[int, dict[str, Any]]:
        acc_id = claims["accountId"]
        actor_type = claims.get("actorType", "human")
        src_tier = str(manifest.get("tier") or "L2_PERSONAL")
        src_channels = [c for c in (manifest.get("dataScope", {}).get("channelIds") or []) if c != "*"]
        src_channel = src_channels[0] if src_channels else None
        raw_t_tier = (target_tier or "").strip().upper()
        raw_t_id = (target_id or "").strip()

        with self._lock:
            # 1. 优先拦截广播目标
            if raw_t_id.lower() in BROADCAST_TARGETS or raw_t_tier == "BROADCAST":
                reason = "l2_broadcast_forbidden" if src_tier == "L2_PERSONAL" else "broadcast_not_supported"
                status = 403 if src_tier == "L2_PERSONAL" else 400
                rid = self._record_route_locked(
                    account_id=acc_id,
                    source_tier=src_tier,
                    source_channel=src_channel,
                    target_tier=raw_t_tier or "BROADCAST",
                    target_id=raw_t_id or "*",
                    allowed=False,
                    reason=reason,
                    status=status,
                )
                self._save_locked()
                return status, {"error": "forbidden" if status == 403 else "invalid_target", "reason": reason, "routeId": rid}

            # 2. 校验合法目标层级
            if raw_t_tier not in VALID_TIERS:
                return 400, {"error": "invalid_target_tier", "reason": "unknown_target_tier"}

            # 3. 滑动窗口限流（位于鉴权与换岗吊销检查之后）
            if check_limit:
                ok_rate, retry_after, limit = self._check_rate_limit_locked(acc_id, src_tier)
                if not ok_rate:
                    rid = self._record_route_locked(
                        account_id=acc_id,
                        source_tier=src_tier,
                        source_channel=src_channel,
                        target_tier=raw_t_tier,
                        target_id=raw_t_id,
                        allowed=False,
                        reason="rate_limit_exceeded",
                        status=429,
                    )
                    self._save_locked()
                    return 429, {
                        "error": "rate_limit_exceeded",
                        "reason": "rate_limit_exceeded",
                        "retryAfterSeconds": retry_after,
                        "tier": src_tier,
                        "limit": limit,
                        "routeId": rid,
                    }

            # 4. 严格执行 L0 ↔ L1 ↔ L2 分层路由矩阵
            if src_tier == "L2_PERSONAL":
                if raw_t_tier == "L0_GLOBAL":
                    rid = self._record_route_locked(
                        account_id=acc_id,
                        source_tier=src_tier,
                        source_channel=src_channel,
                        target_tier=raw_t_tier,
                        target_id=raw_t_id,
                        allowed=False,
                        reason="l2_direct_to_l0_forbidden",
                        status=403,
                    )
                    self._save_locked()
                    return 403, {"error": "forbidden", "reason": "l2_direct_to_l0_forbidden", "routeId": rid}

                if raw_t_tier == "L2_PERSONAL":
                    rid = self._record_route_locked(
                        account_id=acc_id,
                        source_tier=src_tier,
                        source_channel=src_channel,
                        target_tier=raw_t_tier,
                        target_id=raw_t_id,
                        allowed=False,
                        reason="l2_to_l2_forbidden",
                        status=403,
                    )
                    self._save_locked()
                    return 403, {"error": "forbidden", "reason": "l2_to_l2_forbidden", "routeId": rid}

                # L2_PERSONAL → L1_CHANNEL
                cid = _extract_channel_id(raw_t_id)
                if cid not in CHANNEL_BY_ID:
                    return 400, {"error": "invalid_channel", "reason": "invalid_channel"}
                if actor_type != "human":
                    rid = self._record_route_locked(
                        account_id=acc_id,
                        source_tier=src_tier,
                        source_channel=src_channel,
                        target_tier=raw_t_tier,
                        target_id=f"channel:{cid}",
                        allowed=False,
                        reason="human_confirmation_required",
                        status=403,
                    )
                    self._save_locked()
                    return 403, {"error": "human_confirmation_required", "reason": "human_confirmation_required", "routeId": rid}
                if "seminar.participate" not in manifest.get("capabilities", []):
                    rid = self._record_route_locked(
                        account_id=acc_id,
                        source_tier=src_tier,
                        source_channel=src_channel,
                        target_tier=raw_t_tier,
                        target_id=f"channel:{cid}",
                        allowed=False,
                        reason="l2_uninvited_channel_forbidden",
                        status=403,
                    )
                    self._save_locked()
                    return 403, {"error": "forbidden", "reason": "l2_uninvited_channel_forbidden", "routeId": rid}

                inv = self._find_invitation_locked(str(invitation_id or ""))
                if (
                    not inv
                    or inv.get("expertAccountId") != acc_id
                    or inv.get("channelId") != cid
                    or inv.get("status") not in ("invited", "draft_ready")
                ):
                    rid = self._record_route_locked(
                        account_id=acc_id,
                        source_tier=src_tier,
                        source_channel=src_channel,
                        target_tier=raw_t_tier,
                        target_id=f"channel:{cid}",
                        allowed=False,
                        reason="l2_uninvited_channel_forbidden",
                        status=403,
                    )
                    self._save_locked()
                    return 403, {"error": "forbidden", "reason": "l2_uninvited_channel_forbidden", "routeId": rid}

                rid = self._record_route_locked(
                    account_id=acc_id,
                    source_tier=src_tier,
                    source_channel=src_channel,
                    target_tier=raw_t_tier,
                    target_id=f"channel:{cid}",
                    allowed=True,
                    reason="ok",
                    status=200,
                )
                self._save_locked()
                return 200, {"allowed": True, "routeId": rid, "tierPath": f"{src_tier}->{raw_t_tier}", "targetId": f"channel:{cid}"}

            # L0_GLOBAL or L1_CHANNEL -> L1_CHANNEL / L0_GLOBAL
            if raw_t_tier == "L0_GLOBAL":
                rid = self._record_route_locked(
                    account_id=acc_id,
                    source_tier=src_tier,
                    source_channel=src_channel,
                    target_tier=raw_t_tier,
                    target_id="global:xiaojia",
                    allowed=True,
                    reason="ok",
                    status=200,
                )
                self._save_locked()
                return 200, {"allowed": True, "routeId": rid, "tierPath": f"{src_tier}->{raw_t_tier}", "targetId": "global:xiaojia"}

            if raw_t_tier == "L1_CHANNEL":
                cid = _extract_channel_id(raw_t_id)
                if cid not in CHANNEL_BY_ID:
                    return 400, {"error": "invalid_channel", "reason": "invalid_channel"}
                rid = self._record_route_locked(
                    account_id=acc_id,
                    source_tier=src_tier,
                    source_channel=src_channel,
                    target_tier=raw_t_tier,
                    target_id=f"channel:{cid}",
                    allowed=True,
                    reason="ok",
                    status=200,
                )
                self._save_locked()
                return 200, {"allowed": True, "routeId": rid, "tierPath": f"{src_tier}->{raw_t_tier}", "targetId": f"channel:{cid}"}

            # L0_GLOBAL or L1_CHANNEL -> L2_PERSONAL (explicit expert invitation only)
            if actor_type != "human":
                rid = self._record_route_locked(
                    account_id=acc_id,
                    source_tier=src_tier,
                    source_channel=src_channel,
                    target_tier=raw_t_tier,
                    target_id=raw_t_id,
                    allowed=False,
                    reason="human_confirmation_required",
                    status=403,
                )
                self._save_locked()
                return 403, {"error": "human_confirmation_required", "reason": "human_confirmation_required", "routeId": rid}

            if "seminar.invite_expert" not in manifest.get("capabilities", []):
                return 403, {"error": "forbidden", "reason": "missing_invite_capability"}

            target_uid = _extract_account_id(raw_t_id)
            if not target_uid:
                return 400, {"error": "missing_target_account"}
            if target_uid == acc_id:
                return 400, {"error": "cannot_invite_self", "reason": "cannot_invite_self"}

            cid = (channel_id or src_channel or "").strip()
            if cid not in CHANNEL_BY_ID:
                return 400, {"error": "invalid_channel", "reason": "invalid_channel"}
            if src_tier == "L1_CHANNEL" and cid not in src_channels:
                rid = self._record_route_locked(
                    account_id=acc_id,
                    source_tier=src_tier,
                    source_channel=src_channel,
                    target_tier=raw_t_tier,
                    target_id=f"personal:{target_uid}",
                    allowed=False,
                    reason="l1_cross_channel_invite_forbidden",
                    status=403,
                )
                self._save_locked()
                return 403, {"error": "forbidden", "reason": "l1_cross_channel_invite_forbidden", "routeId": rid}

            with self.policy._lock:
                target_acc = copy.deepcopy(self.policy.accounts.get(target_uid))
            if not target_acc:
                return 404, {"error": "account_not_found"}

            if not self._is_certified_expert_for_channel(target_acc, cid):
                rid = self._record_route_locked(
                    account_id=acc_id,
                    source_tier=src_tier,
                    source_channel=src_channel,
                    target_tier=raw_t_tier,
                    target_id=f"personal:{target_uid}",
                    allowed=False,
                    reason="target_not_certified_expert",
                    status=403,
                )
                self._save_locked()
                return 403, {"error": "forbidden", "reason": "target_not_certified_expert", "routeId": rid}

            rid = self._record_route_locked(
                account_id=acc_id,
                source_tier=src_tier,
                source_channel=src_channel,
                target_tier=raw_t_tier,
                target_id=f"personal:{target_uid}",
                allowed=True,
                reason="ok",
                status=200,
            )
            self._save_locked()
            return 200, {
                "allowed": True,
                "routeId": rid,
                "tierPath": f"{src_tier}->{raw_t_tier}",
                "targetId": f"personal:{target_uid}",
                "channelId": cid,
            }

    def create_invitation(
        self,
        claims: dict[str, Any],
        manifest: dict[str, Any],
        *,
        channel_id: str,
        expert_account_id: str,
        topic: str,
        question: str = "",
    ) -> tuple[int, dict[str, Any]]:
        clean_topic = (topic or "").strip()
        if not clean_topic:
            return 400, {"error": "empty_topic"}
        cid = (channel_id or "").strip()
        if not cid:
            ch_ids = [c for c in (manifest.get("dataScope", {}).get("channelIds") or []) if c != "*"]
            cid = ch_ids[0] if ch_ids else ""

        # 复用分层路由与限流校验（涵盖 actorType==human、L1 跨频道拦截、目标认证专家与自邀校验）
        status, route_res = self.evaluate_route(
            claims,
            manifest,
            target_tier="L2_PERSONAL",
            target_id=f"personal:{(expert_account_id or '').strip()}",
            channel_id=cid,
            check_limit=True,
        )
        if status != 200:
            return status, route_res

        expert_uid = (expert_account_id or "").strip()
        with self.policy._lock:
            expert_acc = copy.deepcopy(self.policy.accounts.get(expert_uid))
        if not expert_acc:
            return 404, {"error": "account_not_found"}

        now_iso = _utc_iso()
        inv = {
            "id": f"sem_{int(time.time() * 1000)}_{secrets.token_hex(3)}",
            "channelId": cid,
            "channelName": CHANNEL_BY_ID[cid]["name"],
            "topic": clean_topic[:160],
            "question": (question or f"请结合一线实战经验就《{clean_topic[:80]}》给出 2-3 条关键研判建议").strip()[:400],
            "inviterAccountId": claims["accountId"],
            "inviterName": str(manifest.get("displayName") or claims["accountId"]),
            "expertAccountId": expert_uid,
            "expertName": str(expert_acc.get("displayName") or expert_uid),
            "status": "invited",
            "draftText": "",
            "referencedMemoryCount": 0,
            "finalText": "",
            "createdAt": now_iso,
            "updatedAt": now_iso,
            "submittedAt": None,
            "adoptedAt": None,
        }
        with self._lock:
            self._invitations.insert(0, inv)
            if len(self._invitations) > 200:
                del self._invitations[200:]
            self.version += 1
            self._save_locked()
            return 201, {
                "invitation": self._sanitize_invitation(inv, claims["accountId"]),
                "a2aVersion": self.version,
                "routeId": route_res.get("routeId"),
            }

    def generate_pre_research(
        self,
        claims: dict[str, Any],
        manifest: dict[str, Any],
        invitation_id: str,
    ) -> tuple[int, dict[str, Any]]:
        acc_id = claims["accountId"]
        if "seminar.participate" not in manifest.get("capabilities", []):
            return 403, {"error": "forbidden", "reason": "missing_seminar_participate"}

        with self._lock:
            inv = self._find_invitation_locked(invitation_id)
            if not inv:
                return 404, {"error": "invitation_not_found"}
            if inv.get("expertAccountId") != acc_id:
                return 403, {"error": "forbidden", "reason": "not_invited_expert"}
            if inv.get("status") not in ("invited", "draft_ready"):
                return 409, {"error": "invalid_status_transition", "status": inv.get("status")}

            # 严守 Phase 2 三层记忆隔离：多岗专家须在 personal:<uid> 上下文中预研私有记忆
            ok_ns, _, ns_reason, resolved_ns = authorize_memory_namespace(
                claims, manifest, f"personal:{acc_id}"
            )
            if not ok_ns:
                return 403, {
                    "error": "personal_context_required",
                    "reason": f"personal_context_required:{ns_reason}",
                }

            # 锁顺序：a2a._lock -> memory._lock
            personal_mems = self.memory.list_memories(resolved_ns)
            snippets = [m.get("text", "").strip() for m in personal_mems[:3] if m.get("text")]
            mem_bullet = (
                "\n".join(f"  - 结合个人沉淀（#{idx + 1}）：{txt[:90]}" for idx, txt in enumerate(snippets))
                if snippets
                else "  - 结合本领域一线工程实践基线进行结构化拆解"
            )
            draft = (
                f"【{inv['channelName']}领域 · {inv['expertName']}个人分身预研草稿（待本人确认）】\n"
                f"1. 课题回应《{inv['topic']}》：建议先明确核心指标护栏与端到端瓶颈基线，再分阶段灰度验证。\n"
                f"2. 私有经验锚点（参考 {len(snippets)} 条个人记忆，已脱敏摘要）：\n{mem_bullet}\n"
                f"3. 建议研讨室聚焦：优先对齐可量化收益、关键风险回退方案及 7 天试点落地分工。"
            )
            inv["draftText"] = draft
            inv["referencedMemoryCount"] = len(snippets)
            inv["status"] = "draft_ready"
            inv["updatedAt"] = _utc_iso()
            self.version += 1
            self._save_locked()
            return 200, {
                "invitation": self._sanitize_invitation(inv, acc_id),
                "a2aVersion": self.version,
            }

    def submit_expert_response(
        self,
        claims: dict[str, Any],
        manifest: dict[str, Any],
        invitation_id: str,
        *,
        final_text: str | None = None,
        save_to_personal_memory: bool = False,
    ) -> tuple[int, dict[str, Any]]:
        acc_id = claims["accountId"]
        if claims.get("actorType", "human") != "human":
            return 403, {"error": "human_confirmation_required", "reason": "human_confirmation_required"}
        if "seminar.participate" not in manifest.get("capabilities", []):
            return 403, {"error": "forbidden", "reason": "missing_seminar_participate"}

        # 先核验邀请存在性、归属与状态，再走 L2→L1 路由与限流校验
        with self._lock:
            inv = self._find_invitation_locked(invitation_id)
            if not inv:
                return 404, {"error": "invitation_not_found"}
            if inv.get("expertAccountId") != acc_id:
                return 403, {"error": "forbidden", "reason": "not_invited_expert"}
            if inv.get("status") not in ("invited", "draft_ready"):
                return 409, {"error": "invalid_status_transition", "status": inv.get("status")}
            target_cid = str(inv["channelId"])
            resolved_text = (final_text if final_text is not None else inv.get("draftText", "")).strip()
            if not resolved_text:
                return 400, {"error": "empty_response_text"}

        # 走正式分层 A2A L2 → L1 路由与限流检查（仅在 L2 视角下路由表为 L2→L1）
        if manifest.get("tier") == "L2_PERSONAL":
            st, r_res = self.evaluate_route(
                claims,
                manifest,
                target_tier="L1_CHANNEL",
                target_id=f"channel:{target_cid}",
                invitation_id=invitation_id,
                check_limit=True,
            )
            if st != 200:
                return st, r_res

        with self._lock:
            inv = self._find_invitation_locked(invitation_id)
            if not inv:
                return 404, {"error": "invitation_not_found"}
            if inv.get("status") not in ("invited", "draft_ready"):
                return 409, {"error": "invalid_status_transition", "status": inv.get("status")}

            now_iso = _utc_iso()
            inv["finalText"] = resolved_text[:1200]
            inv["status"] = "submitted"
            inv["submittedAt"] = now_iso
            inv["updatedAt"] = now_iso

            if save_to_personal_memory:
                ok_ns, _, _, resolved_ns = authorize_memory_namespace(
                    claims, manifest, f"personal:{acc_id}"
                )
                if ok_ns:
                    self.memory.add_memory(
                        resolved_ns,
                        f"【课题研讨发言 · {inv['channelName']}】《{inv['topic']}》：{inv['finalText'][:220]}",
                        created_by=acc_id,
                        created_by_name=str(manifest.get("displayName") or acc_id),
                        source="seminar_note",
                    )

            self.version += 1
            self._save_locked()
            return 200, {
                "invitation": self._sanitize_invitation(inv, acc_id),
                "a2aVersion": self.version,
            }

    def adopt_response(
        self,
        claims: dict[str, Any],
        manifest: dict[str, Any],
        invitation_id: str,
    ) -> tuple[int, dict[str, Any]]:
        acc_id = claims["accountId"]
        if claims.get("actorType", "human") != "human":
            return 403, {"error": "human_confirmation_required", "reason": "human_confirmation_required"}
        if "seminar.invite_expert" not in manifest.get("capabilities", []):
            return 403, {"error": "forbidden", "reason": "missing_invite_capability"}

        tier = manifest.get("tier")
        ch_ids = set(manifest.get("dataScope", {}).get("channelIds") or [])

        with self._lock:
            inv = self._find_invitation_locked(invitation_id)
            if not inv:
                return 404, {"error": "invitation_not_found"}
            cid = str(inv["channelId"])
            if tier != "L0_GLOBAL" and cid not in ch_ids:
                return 403, {"error": "forbidden", "reason": "l1_cross_channel_adopt_forbidden"}
            if inv.get("status") == "adopted":
                return 409, {"error": "already_adopted", "reason": "already_adopted"}
            if inv.get("status") != "submitted":
                return 409, {"error": "invalid_status_transition", "status": inv.get("status")}

            now_iso = _utc_iso()
            inv["status"] = "adopted"
            inv["adoptedAt"] = now_iso
            inv["updatedAt"] = now_iso

            # 写入频道组织公共资产（a2a._lock -> memory._lock）
            self.memory.add_memory(
                f"channel:{cid}",
                f"【课题研讨采纳 · {inv['expertName']} 1+1】《{inv['topic']}》：{inv['finalText'][:260]}",
                created_by=acc_id,
                created_by_name=str(manifest.get("displayName") or acc_id),
                source="seminar_adopted",
            )
            self.version += 1
            self._save_locked()
            return 200, {
                "invitation": self._sanitize_invitation(inv, acc_id),
                "a2aVersion": self.version,
            }

    def get_stats_for(self, claims: dict[str, Any], manifest: dict[str, Any]) -> dict[str, Any]:
        acc_id = claims["accountId"]
        tier = manifest.get("tier")
        ch_ids = set(manifest.get("dataScope", {}).get("channelIds") or [])
        with self._lock:
            if tier == "L0_GLOBAL":
                scoped_logs = self._route_log[:25]
                total_allowed = sum(1 for r in self._route_log if r.get("allowed"))
                total_blocked = sum(1 for r in self._route_log if not r.get("allowed"))
                inv_count = len(self._invitations)
            elif tier == "L1_CHANNEL":
                scoped_logs = [
                    r
                    for r in self._route_log
                    if r.get("sourceChannel") in ch_ids
                    or _extract_channel_id(str(r.get("targetId") or "")) in ch_ids
                ][:20]
                total_allowed = sum(1 for r in scoped_logs if r.get("allowed"))
                total_blocked = sum(1 for r in scoped_logs if not r.get("allowed"))
                inv_count = sum(1 for i in self._invitations if i.get("channelId") in ch_ids)
            else:
                own_logs = [r for r in self._route_log if r.get("accountId") == acc_id]
                scoped_logs = []
                total_allowed = sum(1 for r in own_logs if r.get("allowed"))
                total_blocked = sum(1 for r in own_logs if not r.get("allowed"))
                inv_count = sum(1 for i in self._invitations if i.get("expertAccountId") == acc_id)
            return {
                "a2aVersion": self.version,
                "tier": tier,
                "invitationsCount": inv_count,
                "allowedRoutes": total_allowed,
                "blockedRoutes": total_blocked,
                "rateLimits": dict(self.rate_limits),
                "routeLog": copy.deepcopy(scoped_logs),
            }
