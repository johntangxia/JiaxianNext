import json
import sys
import tempfile
import threading
import time
import unittest
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

SCRIPTS_DIR = str(Path(__file__).resolve().parent.parent)
if SCRIPTS_DIR not in sys.path:
    sys.path.insert(0, SCRIPTS_DIR)

import hub_a2a  # noqa: E402
import multi_device_hub  # noqa: E402


class TestHubA2ARouterAndSeminar(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        # 使用可控限流配额便于单测毫秒级验证 429 与窗口恢复
        self.hub = multi_device_hub.MultiDeviceHub(
            data_dir=self.tmp.name,
            start_patrol=False,
            a2a_rate_limits={"L0_GLOBAL": 30, "L1_CHANNEL": 15, "L2_PERSONAL": 3},
            a2a_window_seconds=0.35,
        )

        class BoundHandler(multi_device_hub.HubHandler):
            hub_instance = self.hub

        self.server = multi_device_hub.ThreadingHTTPServer(("127.0.0.1", 0), BoundHandler)
        self.port = self.server.server_address[1]
        self.base_url = f"http://127.0.0.1:{self.port}"
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()

    def tearDown(self) -> None:
        self.server.shutdown()
        self.server.server_close()
        self.tmp.cleanup()

    def _req(
        self,
        method: str,
        path: str,
        *,
        token: str | None = None,
        body: dict | None = None,
    ) -> tuple[int, dict]:
        headers = {}
        if token:
            headers["Authorization"] = f"Bearer {token}"
        data = None
        if body is not None:
            data = json.dumps(body, ensure_ascii=False).encode("utf-8")
            headers["Content-Type"] = "application/json"
        req = urllib.request.Request(f"{self.base_url}{path}", data=data, headers=headers, method=method)
        try:
            with urllib.request.urlopen(req, timeout=5) as resp:
                return resp.status, json.loads(resp.read().decode("utf-8"))
        except urllib.error.HTTPError as exc:
            try:
                raw = exc.read().decode("utf-8")
                return exc.code, json.loads(raw) if raw else {}
            finally:
                exc.close()

    def _switch_demo(self, account_id: str, context_id: str | None = None) -> dict:
        payload = {"accountId": account_id}
        if context_id:
            payload["contextId"] = context_id
        st, data = self._req("POST", "/auth/switch-demo", body=payload)
        self.assertEqual(st, 200, f"switch-demo failed: {data}")
        return data

    def test_1_hierarchical_a2a_negative_security_matrix(self) -> None:
        lead_semi = self._switch_demo("acc_lead_semiconductor")
        expert_semi = self._switch_demo("acc_expert_semiconductor_01")
        member_ai = self._switch_demo("acc_member_ai-rd_01")

        # 1. L2 -> L0 direct escalation MUST be 403
        st, err = self._req(
            "POST",
            "/api/a2a/route",
            token=member_ai["token"],
            body={"targetTier": "L0_GLOBAL", "targetId": "global:xiaojia"},
        )
        self.assertEqual(st, 403)
        self.assertEqual(err["reason"], "l2_direct_to_l0_forbidden")

        # 2. L2 -> * / broadcast / all MUST be 403
        for btarget in ("*", "broadcast", "all"):
            st, err = self._req(
                "POST",
                "/api/a2a/route",
                token=member_ai["token"],
                body={"targetTier": "L1_CHANNEL", "targetId": btarget},
            )
            self.assertEqual(st, 403)
            self.assertEqual(err["reason"], "l2_broadcast_forbidden")

        # 3. L2 -> L2 peer storm MUST be 403
        st, err = self._req(
            "POST",
            "/api/a2a/route",
            token=expert_semi["token"],
            body={"targetTier": "L2_PERSONAL", "targetId": "personal:acc_member_ai-rd_01"},
        )
        self.assertEqual(st, 403)
        self.assertEqual(err["reason"], "l2_to_l2_forbidden")

        # 4. L2 calling uninvited channel MUST be 403
        st, err = self._req(
            "POST",
            "/api/a2a/route",
            token=expert_semi["token"],
            body={"targetTier": "L1_CHANNEL", "targetId": "channel:compute"},
        )
        self.assertEqual(st, 403)
        self.assertEqual(err["reason"], "l2_uninvited_channel_forbidden")

        # 5. Unknown targetTier MUST be 400
        st, _ = self._req(
            "POST",
            "/api/a2a/route",
            token=lead_semi["token"],
            body={"targetTier": "SUPER_GOD", "targetId": "global:xiaojia"},
        )
        self.assertEqual(st, 400)

        # 6. L1 cross-channel invite to another channel's expert MUST be 403
        st, err = self._req(
            "POST",
            "/api/a2a/invitations",
            token=lead_semi["token"],
            body={
                "channelId": "ai-rd",
                "expertAccountId": "acc_expert_ai-rd_01",
                "topic": "越权跨频道邀请",
            },
        )
        self.assertEqual(st, 403)
        self.assertEqual(err["reason"], "l1_cross_channel_invite_forbidden")

        # 7. L1 inviting regular member without seminar.participate MUST be 403
        st, err = self._req(
            "POST",
            "/api/a2a/invitations",
            token=lead_semi["token"],
            body={
                "channelId": "semiconductor",
                "expertAccountId": "acc_member_semiconductor_01",
                "topic": "邀请普通用户应拒绝",
            },
        )
        self.assertEqual(st, 403)
        self.assertEqual(err["reason"], "target_not_certified_expert")

        # 8. L1 self-invite MUST be 400
        st, err = self._req(
            "POST",
            "/api/a2a/invitations",
            token=lead_semi["token"],
            body={
                "channelId": "semiconductor",
                "expertAccountId": "acc_lead_semiconductor",
                "topic": "自邀应拒绝",
            },
        )
        self.assertEqual(st, 400)
        self.assertEqual(err["error"], "cannot_invite_self")

    def test_2_sliding_window_rate_limit_429_and_window_recovery(self) -> None:
        # L2 limit is 3 per 0.35s
        expert = self._switch_demo("acc_expert_compute_01")
        for _ in range(3):
            st, _ = self._req(
                "POST",
                "/api/a2a/route",
                token=expert["token"],
                body={"targetTier": "L0_GLOBAL", "targetId": "global:xiaojia"},
            )
            self.assertEqual(st, 403)

        # 4th call within window MUST return 429 rate_limit_exceeded
        st, err = self._req(
            "POST",
            "/api/a2a/route",
            token=expert["token"],
            body={"targetTier": "L0_GLOBAL", "targetId": "global:xiaojia"},
        )
        self.assertEqual(st, 429)
        self.assertEqual(err["error"], "rate_limit_exceeded")
        self.assertGreaterEqual(err["retryAfterSeconds"], 1)

        # After sliding window expires, caller is no longer 429-limited
        time.sleep(0.4)
        st, err2 = self._req(
            "POST",
            "/api/a2a/route",
            token=expert["token"],
            body={"targetTier": "L0_GLOBAL", "targetId": "global:xiaojia"},
        )
        self.assertEqual(st, 403)
        self.assertEqual(err2["reason"], "l2_direct_to_l0_forbidden")

        # Verify L2 stats do NOT expose cross-account routeLog
        st, stats = self._req("GET", "/api/a2a/stats", token=expert["token"])
        self.assertEqual(st, 200)
        self.assertEqual(stats["routeLog"], [])

    def test_3_l1_to_l2_seminar_e2e_privacy_human_gate_and_idempotency(self) -> None:
        admin = self._switch_demo("acc_admin_01")
        lead_semi = self._switch_demo("acc_lead_semiconductor")
        expert_semi = self._switch_demo("acc_expert_semiconductor_01")

        # Seed a private memory for the expert
        self._req(
            "POST",
            "/api/memories",
            token=expert_semi["token"],
            body={"text": "沈清和私密实测笔记：2.5D硅中介层热阻压降22%"},
        )

        # A. L1 switched to personal:<uid> MUST NOT be allowed to list experts or create invitations
        st, lead_personal = self._req(
            "POST",
            "/auth/session",
            token=lead_semi["token"],
            body={"contextId": "personal:acc_lead_semiconductor"},
        )
        self.assertEqual(st, 200)
        self.assertEqual(
            self._req("GET", "/api/a2a/experts?channel=semiconductor", token=lead_personal["token"])[0],
            403,
        )
        self.assertEqual(
            self._req(
                "POST",
                "/api/a2a/invitations",
                token=lead_personal["token"],
                body={
                    "channelId": "semiconductor",
                    "expertAccountId": "acc_expert_semiconductor_01",
                    "topic": "个人视角不可代发频道邀请",
                },
            )[0],
            403,
        )

        # B. Agent token of L1 lead MUST NOT create invitation (human_confirmation_required)
        st, lead_agent_tok = self._req("POST", "/auth/agent-token", token=lead_semi["token"], body={})
        self.assertEqual(st, 200)
        st, err = self._req(
            "POST",
            "/api/a2a/invitations",
            token=lead_agent_tok["token"],
            body={
                "channelId": "semiconductor",
                "expertAccountId": "acc_expert_semiconductor_01",
                "topic": "Agent令牌不可自动发邀请",
            },
        )
        self.assertEqual(st, 403)
        self.assertEqual(err["error"], "human_confirmation_required")

        # C. L1 human lists semiconductor experts and creates invitation
        st, exps = self._req("GET", "/api/a2a/experts?channel=semiconductor", token=lead_semi["token"])
        self.assertEqual(st, 200)
        self.assertTrue(any(e["accountId"] == "acc_expert_semiconductor_01" for e in exps["experts"]))

        st, created = self._req(
            "POST",
            "/api/a2a/invitations",
            token=lead_semi["token"],
            body={
                "channelId": "semiconductor",
                "expertAccountId": "acc_expert_semiconductor_01",
                "topic": "AI DC 先进封装热阻边界研讨",
                "question": "请结合实测数据给出封装演进建议",
            },
        )
        self.assertEqual(st, 201)
        inv_id = created["invitation"]["id"]

        # D. Premature adopt before submitted MUST be 409
        st, err = self._req("POST", f"/api/a2a/invitations/{inv_id}/adopt", token=lead_semi["token"], body={})
        self.assertEqual(st, 409)
        self.assertEqual(err["error"], "invalid_status_transition")

        # E. Expert runs pre-research -> generates draft_ready citing private memory
        st, pre = self._req("POST", f"/api/a2a/invitations/{inv_id}/pre-research", token=expert_semi["token"], body={})
        self.assertEqual(st, 200)
        self.assertEqual(pre["invitation"]["status"], "draft_ready")
        self.assertIn("2.5D硅中介层热阻压降22%", pre["invitation"]["draftText"])
        self.assertGreaterEqual(pre["invitation"]["referencedMemoryCount"], 1)

        # F. PRIVACY CHECK: L1 & L0 listing invitations during draft_ready MUST see empty draftText!
        for tok in (lead_semi["token"], admin["token"]):
            st, lst = self._req("GET", "/api/a2a/invitations", token=tok)
            self.assertEqual(st, 200)
            hit = next(i for i in lst["invitations"] if i["id"] == inv_id)
            self.assertEqual(hit["draftText"], "")
            self.assertEqual(hit["referencedMemoryCount"], 0)

        # G. Expert's Agent token MUST NOT submit or route L2->L1 without human confirmation!
        st, exp_agent = self._req("POST", "/auth/agent-token", token=expert_semi["token"], body={})
        self.assertEqual(st, 200)
        st, err = self._req(
            "POST",
            f"/api/a2a/invitations/{inv_id}/submit",
            token=exp_agent["token"],
            body={"finalText": "Agent试图擅自回传"},
        )
        self.assertEqual(st, 403)
        self.assertEqual(err["error"], "human_confirmation_required")

        st, err = self._req(
            "POST",
            "/api/a2a/route",
            token=exp_agent["token"],
            body={"targetTier": "L1_CHANNEL", "targetId": "channel:semiconductor", "invitationId": inv_id},
        )
        self.assertEqual(st, 403)
        self.assertEqual(err["error"], "human_confirmation_required")

        # H. Expert HUMAN edits out private raw note and confirms submit!
        st, sub = self._req(
            "POST",
            f"/api/a2a/invitations/{inv_id}/submit",
            token=expert_semi["token"],
            body={"finalText": "经本人核定建议：优先落地 CoWoS-S 双源封装并建立液冷热阻红线。", "saveToPersonalMemory": True},
        )
        self.assertEqual(st, 200)
        self.assertEqual(sub["invitation"]["status"], "submitted")

        # Verify seminar-expert message entered hub.messages WITHOUT interrupting demo phones
        with self.hub.lock:
            snap = self.hub.snapshot()
        self.assertTrue(
            any(
                m.get("kind") == "seminar-expert"
                and m.get("toDevices") == ["mac"]
                and "CoWoS-S 双源封装" in m.get("text", "")
                for m in snap["messages"]
            )
        )

        # I. PRIVACY CHECK AFTER SUBMISSION: L1/L0 STILL MUST NOT see unedited draftText!
        st, lst_after = self._req("GET", "/api/a2a/invitations", token=lead_semi["token"])
        hit_after = next(i for i in lst_after["invitations"] if i["id"] == inv_id)
        self.assertEqual(hit_after["draftText"], "")
        self.assertIn("CoWoS-S 双源封装", hit_after["finalText"])

        # J. L1 Agent token MUST NOT adopt
        st, err = self._req("POST", f"/api/a2a/invitations/{inv_id}/adopt", token=lead_agent_tok["token"], body={})
        self.assertEqual(st, 403)
        self.assertEqual(err["error"], "human_confirmation_required")

        # K. L1 Human adopts -> writes channel:semiconductor org memory once
        st, adopted = self._req("POST", f"/api/a2a/invitations/{inv_id}/adopt", token=lead_semi["token"], body={})
        self.assertEqual(st, 200)
        self.assertEqual(adopted["invitation"]["status"], "adopted")

        # Duplicate adopt MUST return 409 already_adopted and NOT pollute channel memory
        st, dup = self._req("POST", f"/api/a2a/invitations/{inv_id}/adopt", token=lead_semi["token"], body={})
        self.assertEqual(st, 409)
        self.assertEqual(dup["error"], "already_adopted")

        _, ch_mems = self._req("GET", "/api/memories", token=lead_semi["token"])
        adopted_mems = [m for m in ch_mems["items"] if m.get("source") == "seminar_adopted"]
        self.assertEqual(len(adopted_mems), 1)
        self.assertIn("CoWoS-S 双源封装", adopted_mems[0]["text"])

    def test_4_multi_role_context_guard_persistence_and_handover_revocation(self) -> None:
        admin = self._switch_demo("acc_admin_01")
        lead_semi = self._switch_demo("acc_lead_semiconductor")

        # Create invitation to acc_expert_semiconductor_01
        st, created = self._req(
            "POST",
            "/api/a2a/invitations",
            token=lead_semi["token"],
            body={
                "channelId": "semiconductor",
                "expertAccountId": "acc_expert_semiconductor_01",
                "topic": "多岗上下文隔离验证",
            },
        )
        self.assertEqual(st, 201)
        inv_id = created["invitation"]["id"]

        # Hand over semiconductor lead from acc_lead_semiconductor -> acc_expert_semiconductor_01
        # Now acc_expert_semiconductor_01 is multi-role (channel:semiconductor + personal:acc_expert_semiconductor_01)
        st, _ = self._req(
            "POST",
            "/api/permissions/handover",
            token=admin["token"],
            body={
                "channelId": "semiconductor",
                "fromAccountId": "acc_lead_semiconductor",
                "toAccountId": "acc_expert_semiconductor_01",
            },
        )
        self.assertEqual(st, 200)

        # Revoked old lead token calling /api/a2a/invitations MUST immediately get 403 context_revoked
        st, err = self._req("GET", "/api/a2a/invitations", token=lead_semi["token"])
        self.assertEqual(st, 403)
        self.assertEqual(err["error"], "context_revoked")

        # Multi-role expert logged in default channel:semiconductor context calling pre-research MUST get 403 personal_context_required
        multi_role_in_channel = self._switch_demo("acc_expert_semiconductor_01", "channel:semiconductor")
        st, err = self._req(
            "POST",
            f"/api/a2a/invitations/{inv_id}/pre-research",
            token=multi_role_in_channel["token"],
            body={},
        )
        self.assertEqual(st, 403)
        self.assertEqual(err["error"], "personal_context_required")

        # After switching to personal context, pre-research succeeds cleanly
        st, multi_personal = self._req(
            "POST",
            "/auth/session",
            token=multi_role_in_channel["token"],
            body={"contextId": "personal:acc_expert_semiconductor_01"},
        )
        self.assertEqual(st, 200)
        st, pre = self._req(
            "POST",
            f"/api/a2a/invitations/{inv_id}/pre-research",
            token=multi_personal["token"],
            body={},
        )
        self.assertEqual(st, 200)
        self.assertEqual(pre["invitation"]["status"], "draft_ready")

        # Restart persistence verification
        reloaded = hub_a2a.A2ARouterStore(
            data_dir=self.tmp.name,
            policy=self.hub.policy,
            memory=self.hub.memory,
        )
        self.assertTrue(any(i["id"] == inv_id and i["status"] == "draft_ready" for i in reloaded._invitations))


if __name__ == "__main__":
    unittest.main()
