#!/usr/bin/env python3
"""
Phase 4 统一安全审计、跨端 L3_CONFIRM HITL 审批队列与 L4 硬隔离端到端单元测试（零副作用临时目录）。
"""
import json
import os
import sys
import tempfile
import threading
import time
import unittest
import urllib.error
import urllib.request
from pathlib import Path

SCRIPTS_DIR = str(Path(__file__).resolve().parent.parent)
if SCRIPTS_DIR not in sys.path:
    sys.path.insert(0, SCRIPTS_DIR)

import multi_device_hub as hub_mod  # noqa: E402
from multi_device_hub import HubHandler, MultiDeviceHub, ThreadingHTTPServer  # noqa: E402


class TestHubSecurityHitl(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self._orig_demo = os.environ.get("HUB_DEMO_MODE")
        os.environ["HUB_DEMO_MODE"] = "1"
        self.hub = MultiDeviceHub(
            data_dir=self.tmp.name,
            start_patrol=False,
            security_approval_ttl=600.0,
        )
        self._orig_hub = hub_mod._HUB
        hub_mod._HUB = self.hub
        self.server = ThreadingHTTPServer(("127.0.0.1", 0), HubHandler)
        self.port = self.server.server_address[1]
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()

    def tearDown(self) -> None:
        self.server.shutdown()
        self.server.server_close()
        hub_mod._HUB = self._orig_hub
        if self._orig_demo is None:
            os.environ.pop("HUB_DEMO_MODE", None)
        else:
            os.environ["HUB_DEMO_MODE"] = self._orig_demo
        self.tmp.cleanup()

    def _req(
        self,
        method: str,
        path: str,
        body: dict | None = None,
        token: str | None = None,
    ) -> tuple[int, dict]:
        url = f"http://127.0.0.1:{self.port}{path}"
        headers = {"Content-Type": "application/json"}
        if token:
            headers["Authorization"] = f"Bearer {token}"
        data = json.dumps(body, ensure_ascii=False).encode("utf-8") if body is not None else None
        req = urllib.request.Request(url, data=data, headers=headers, method=method)
        try:
            with urllib.request.urlopen(req, timeout=5) as resp:
                raw = resp.read().decode("utf-8")
                return resp.status, json.loads(raw) if raw else {}
        except urllib.error.HTTPError as e:
            raw = e.read().decode("utf-8")
            code = e.code
            e.close()
            return code, json.loads(raw) if raw else {}

    def _switch(self, account_id: str, context_id: str | None = None) -> tuple[str, dict]:
        payload = {"accountId": account_id}
        if context_id:
            payload["contextId"] = context_id
        code, res = self._req("POST", "/auth/switch-demo", payload)
        self.assertEqual(code, 200, f"switch failed for {account_id}: {res}")
        return res["token"], res

    def _agent_token(self, human_token: str) -> str:
        code, res = self._req("POST", "/auth/agent-token", {}, token=human_token)
        self.assertEqual(code, 200, f"issue agent token failed: {res}")
        self.assertEqual(res["actorType"], "agent")
        return res["token"]

    def test_01_l4_hard_isolation_b3_lock_and_dynamic_autonomy_override(self) -> None:
        admin_tok, _ = self._switch("acc_admin_01")
        admin_agent_tok = self._agent_token(admin_tok)

        # Agent 令牌调用全部 L4 接口均返 403 且记录 l4_blocked 审计
        c1, r1 = self._req(
            "PUT",
            "/api/permissions/accounts/acc_member_compute_01",
            {"capabilityOverrides": {"grant": ["pdca.global.manage"]}},
            token=admin_agent_tok,
        )
        self.assertEqual(c1, 403)
        self.assertEqual(r1.get("reason"), "agent_forbidden_l4")

        c2, _ = self._req(
            "POST",
            "/api/permissions/handover",
            {"channelId": "compute", "fromAccountId": "acc_lead_compute", "toAccountId": "acc_member_compute_01"},
            token=admin_agent_tok,
        )
        self.assertEqual(c2, 403)

        c3, r3 = self._req(
            "POST",
            "/api/security/approvals/ap1/decide",
            {"decision": "approved"},
            token=admin_agent_tok,
        )
        self.assertEqual(c3, 403)
        self.assertEqual(r3.get("reason"), "agent_forbidden_l4")

        c4, _ = self._req(
            "PUT",
            "/api/security/policy",
            {"twinActive": False},
            token=admin_agent_tok,
        )
        self.assertEqual(c4, 403)

        # 人类管理员试图解除 b3（L4 绝密隔离）必返 403 l4_boundary_locked
        c5, r5 = self._req(
            "PUT",
            "/api/security/policy",
            {"boundaryId": "b3", "enabled": True},
            token=admin_tok,
        )
        self.assertEqual(c5, 403)
        self.assertEqual(r5.get("reason"), "l4_boundary_locked")

        # 非法 PUT /api/security/policy 参数返 400
        c6, _ = self._req(
            "PUT",
            "/api/security/policy",
            {"boundaryId": "b99", "enabled": True},
            token=admin_tok,
        )
        self.assertEqual(c6, 400)

        c7, _ = self._req(
            "PUT",
            "/api/security/policy",
            {"twinActive": "yes"},
            token=admin_tok,
        )
        self.assertEqual(c7, 400)

        # 管理员通过 autonomyOverrides 动态将 sandbox.dispatch 设为 L4_FORBIDDEN -> Agent 调 POST /action 直接 403
        u_code, _ = self._req(
            "PUT",
            "/api/permissions/accounts/acc_admin_01",
            {"autonomyOverrides": {"sandbox.dispatch": "L4_FORBIDDEN"}},
            token=admin_tok,
        )
        self.assertEqual(u_code, 200)
        act_code, act_res = self._req(
            "POST",
            "/action",
            {"action": "step", "device": "mac", "buttonId": "start"},
            token=admin_agent_tok,
        )
        self.assertEqual(act_code, 403)
        self.assertEqual(act_res.get("reason"), "agent_forbidden_l4")

        # 验证安全中心审计日志中真实落盘了多条 l4_blocked 高危记录
        ov_code, ov = self._req("GET", "/api/security/overview", token=admin_tok)
        self.assertEqual(ov_code, 200)
        self.assertGreaterEqual(ov["summary"]["l4BlockedCount"], 5)
        b3 = next(b for b in ov["boundaries"] if b["id"] == "b3")
        self.assertFalse(b3["enabled"])
        self.assertTrue(b3["locked"])

    def test_02_l3_confirm_interception_mac_step_and_pdca_anti_tamper_toctou(self) -> None:
        admin_tok, _ = self._switch("acc_admin_01")
        admin_agent_tok = self._agent_token(admin_tok)

        # 1) Agent 调 step(device="mac", buttonId="start") 同样命中 L3_CONFIRM 返 202 且 phase 未变
        s_code, s_res = self._req(
            "POST",
            "/action",
            {"action": "step", "device": "mac", "buttonId": "start"},
            token=admin_agent_tok,
        )
        self.assertEqual(s_code, 202)
        self.assertEqual(s_res.get("status"), "pending_approval")
        self.assertEqual(self.hub.phase, "idle")
        step_ap_id = s_res["approval"]["id"]
        self.assertEqual(s_res["approval"]["actionType"], "step:mac:start")

        # 2) Agent 调 pdca_create 命中 L3_CONFIRM 返 202 且 pdca_loops 未增加
        pdca_payload = {
            "action": "pdca_create",
            "title": "无线频道互推整改",
            "primaryAgent": "wireless",
            "peerAgent": "compute",
            "autoDispatch": False,
        }
        before_loops = len(self.hub.pdca_loops)
        p_code, p_res = self._req("POST", "/action", pdca_payload, token=admin_agent_tok)
        self.assertEqual(p_code, 202)
        self.assertEqual(len(self.hub.pdca_loops), before_loops)
        ap_id = p_res["approval"]["id"]

        # 3) 未审批时携带 approvalId 重试 -> 403
        u_code, _ = self._req("POST", "/action", {**pdca_payload, "approvalId": ap_id}, token=admin_agent_tok)
        self.assertEqual(u_code, 403)
        self.assertEqual(len(self.hub.pdca_loops), before_loops)

        # 4) Agent 试图自批 -> 403
        self_dec, _ = self._req(
            "POST",
            f"/api/security/approvals/{ap_id}/decide",
            {"decision": "approved"},
            token=admin_agent_tok,
        )
        self.assertEqual(self_dec, 403)

        # 5) L0 人类管理员批准 ap_id 与 step_ap_id -> 200
        d_code, _ = self._req(
            "POST",
            f"/api/security/approvals/{ap_id}/decide",
            {"decision": "approved"},
            token=admin_tok,
        )
        self.assertEqual(d_code, 200)
        d2_code, _ = self._req(
            "POST",
            f"/api/security/approvals/{step_ap_id}/decide",
            {"decision": "approved"},
            token=admin_tok,
        )
        self.assertEqual(d2_code, 200)

        # 6) 篡改参数重放（把 autoDispatch 改为 True）-> 403 approval_payload_mismatch
        tampered = {**pdca_payload, "autoDispatch": True, "approvalId": ap_id}
        t_code, t_res = self._req("POST", "/action", tampered, token=admin_agent_tok)
        self.assertEqual(t_code, 403)
        self.assertEqual(t_res.get("reason"), "approval_payload_mismatch")

        # 7) 错绑动作（拿 step:mac:start 的批单去发 step:mac:approve）-> 403 approval_scope_mismatch
        wrong_act, wrong_res = self._req(
            "POST",
            "/action",
            {"action": "step", "device": "mac", "buttonId": "approve", "approvalId": step_ap_id},
            token=admin_agent_tok,
        )
        self.assertEqual(wrong_act, 403)
        self.assertEqual(wrong_res.get("reason"), "approval_scope_mismatch")

        # 8) 跨账号冒用已批单（给另一账号临时赋予 pdca.global.manage，用其 Agent 令牌核销 admin 的 ap_id）-> 403 approval_requester_mismatch
        self._req(
            "PUT",
            "/api/permissions/accounts/acc_lead_compute",
            {"capabilityOverrides": {"grant": ["pdca.global.manage"]}},
            token=admin_tok,
        )
        lead_tok, _ = self._switch("acc_lead_compute")
        lead_agent_tok = self._agent_token(lead_tok)
        cross_code, cross_res = self._req(
            "POST",
            "/action",
            {**pdca_payload, "approvalId": ap_id},
            token=lead_agent_tok,
        )
        self.assertEqual(cross_code, 403)
        self.assertEqual(cross_res.get("reason"), "approval_requester_mismatch")

        # 9) 双线程并发消费同一 approvalId：严格一成 (200) 一败 (409 already_consumed)，无 TOCTOU 双执行
        barrier = threading.Barrier(2)
        results: list[tuple[int, dict]] = []
        res_lock = threading.Lock()

        def worker() -> None:
            barrier.wait()
            c, r = self._req("POST", "/action", {**pdca_payload, "approvalId": ap_id}, token=admin_agent_tok)
            with res_lock:
                results.append((c, r))

        t1 = threading.Thread(target=worker)
        t2 = threading.Thread(target=worker)
        t1.start()
        t2.start()
        t1.join()
        t2.join()

        codes = sorted(c for c, _ in results)
        self.assertEqual(codes, [200, 409], f"expected [200, 409], got {results}")
        self.assertEqual(len(self.hub.pdca_loops), before_loops + 1)

        # 10) 二次复用已核销 approvalId -> 409 already_consumed
        again_code, again_res = self._req(
            "POST",
            "/action",
            {**pdca_payload, "approvalId": ap_id},
            token=admin_agent_tok,
        )
        self.assertEqual(again_code, 409)
        self.assertEqual(again_res.get("reason"), "already_consumed")

    def test_03_anti_forgery_ttl_no_get403_broadcast_and_persistence(self) -> None:
        admin_tok, _ = self._switch("acc_admin_01")
        lead_tok, _ = self._switch("acc_lead_compute")
        member_tok, _ = self._switch("acc_member_compute_01")
        admin_agent_tok = self._agent_token(admin_tok)

        # 1) 非管理员 / Agent 调 GET /api/security/overview 返 403 且 securityVersion 严禁递增（C3 防死循环）
        before_ver = self.hub.security.version
        c_m, _ = self._req("GET", "/api/security/overview", token=member_tok)
        c_l, _ = self._req("GET", "/api/security/audit-logs", token=lead_tok)
        c_a, _ = self._req("GET", "/api/security/overview", token=admin_agent_tok)
        self.assertEqual((c_m, c_l, c_a), (403, 403, 403))
        self.assertEqual(self.hub.security.version, before_ver)

        # 2) POST /api/security/approvals 伪造 status / requesterAccountId / 越权 capability 均被安全拦截或覆盖
        forged_cap_code, _ = self._req(
            "POST",
            "/api/security/approvals",
            {"capability": "pdca.global.manage", "actionType": "createGrowthTask", "action": "伪造高危任务"},
            token=member_tok,
        )
        self.assertEqual(forged_cap_code, 403)

        create_code, create_res = self._req(
            "POST",
            "/api/security/approvals",
            {
                "capability": "pdca.global.manage",
                "actionType": "createGrowthTask",
                "action": "创建增长任务",
                "status": "approved",
                "requesterAccountId": "acc_lead_compute",
                "requesterActorType": "human",
            },
            token=admin_agent_tok,
        )
        self.assertEqual(create_code, 201)
        ap = create_res["approval"]
        self.assertEqual(ap["status"], "pending")
        self.assertEqual(ap["requesterAccountId"], "acc_admin_01")
        self.assertEqual(ap["requesterActorType"], "agent")

        # 3) 短 TTL 过期校验 (410 approval_expired)
        self.hub.security.approval_ttl_seconds = 0.05
        exp_code, exp_res = self._req(
            "POST",
            "/api/security/approvals",
            {"capability": "pdca.global.manage", "actionType": "ackAlert", "action": "短 TTL 测试"},
            token=admin_tok,
        )
        self.assertEqual(exp_code, 201)
        exp_id = exp_res["approval"]["id"]
        self._req("POST", f"/api/security/approvals/{exp_id}/decide", {"decision": "approved"}, token=admin_tok)
        time.sleep(0.08)
        c_exp, r_exp = self._req(
            "POST",
            f"/api/security/approvals/{exp_id}/consume",
            {
                "capability": "pdca.global.manage",
                "actionType": "ackAlert",
                "action": "短 TTL 测试",
                "payloadSummary": "",
            },
            token=admin_tok,
        )
        self.assertEqual(c_exp, 410)
        self.assertEqual(r_exp.get("reason"), "approval_expired")

        # 4) 换岗后旧令牌访问 /api/security/* 返 403 context_revoked
        old_lead_tok, _ = self._switch("acc_lead_compute")
        ho_code, _ = self._req(
            "POST",
            "/api/permissions/handover",
            {"channelId": "compute", "fromAccountId": "acc_lead_compute", "toAccountId": "acc_member_compute_01"},
            token=admin_tok,
        )
        self.assertEqual(ho_code, 200)
        rev_code, rev_res = self._req("GET", "/api/security/overview", token=old_lead_tok)
        self.assertEqual(rev_code, 403)
        self.assertEqual(rev_res.get("error"), "context_revoked")

        # 5) 重启后持久化验证（audit_logs.json 完整恢复）
        restarted = MultiDeviceHub(data_dir=self.tmp.name, start_patrol=False)
        ov = restarted.security.get_overview()
        self.assertTrue(any(a["id"] == ap["id"] for a in ov["approvals"]))
        self.assertTrue(any(x["reason"] == "handover_completed" for x in ov["auditLogs"]))


if __name__ == "__main__":
    unittest.main()
