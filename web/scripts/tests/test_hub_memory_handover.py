import json
import sys
import tempfile
import threading
import unittest
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

SCRIPTS_DIR = str(Path(__file__).resolve().parent.parent)
if SCRIPTS_DIR not in sys.path:
    sys.path.insert(0, SCRIPTS_DIR)

import hub_memory  # noqa: E402
import multi_device_hub  # noqa: E402


class TestHubMemoryAndHandover(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.hub = multi_device_hub.MultiDeviceHub(data_dir=self.tmp.name, start_patrol=False)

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
        status, data = self._req("POST", "/auth/switch-demo", body=payload)
        self.assertEqual(status, 200, f"switch-demo failed: {data}")
        return data

    def test_1_three_tier_memory_crud_and_restart_persistence(self) -> None:
        admin = self._switch_demo("acc_admin_01")
        lead = self._switch_demo("acc_lead_semiconductor")
        member = self._switch_demo("acc_member_semiconductor_01")

        # 1. Global memory CRUD
        st, g_list = self._req("GET", "/api/memories", token=admin["token"])
        self.assertEqual(st, 200)
        self.assertEqual(g_list["namespace"], "global")
        self.assertGreaterEqual(len(g_list["items"]), 3)

        st, g_add = self._req("POST", "/api/memories", token=admin["token"], body={"text": "全站 Phase 2 里程碑测试记忆"})
        self.assertEqual(st, 201)
        new_id = g_add["entry"]["id"]
        self.assertTrue(any(e["id"] == new_id for e in g_add["items"]))

        # 2. Channel memory CRUD
        st, c_add = self._req("POST", "/api/memories", token=lead["token"], body={"text": "半导体频道专属实测记忆"})
        self.assertEqual(st, 201)
        self.assertEqual(c_add["namespace"], "channel:semiconductor")
        c_mem_id = c_add["entry"]["id"]

        # 3. Personal memory lazy seed + CRUD
        st, p_list = self._req("GET", "/api/memories", token=member["token"])
        self.assertEqual(st, 200)
        self.assertEqual(p_list["namespace"], "personal:acc_member_semiconductor_01")
        self.assertGreaterEqual(len(p_list["items"]), 2)

        st, p_add = self._req("POST", "/api/memories", token=member["token"], body={"text": "普通用户的绝对私有笔记"})
        self.assertEqual(st, 201)
        p_mem_id = p_add["entry"]["id"]

        # 4. Restart persistence verification (new MemoryStore on same data_dir)
        reloaded = hub_memory.MemoryStore(data_dir=self.tmp.name)
        self.assertTrue(any(e["id"] == new_id for e in reloaded.list_memories("global")))
        self.assertTrue(any(e["id"] == c_mem_id for e in reloaded.list_memories("channel:semiconductor")))
        self.assertTrue(any(e["id"] == p_mem_id for e in reloaded.list_memories("personal:acc_member_semiconductor_01")))

        # 5. Delete own memory succeeds
        st, g_del = self._req("DELETE", f"/api/memories/{urllib.parse.quote(new_id)}", token=admin["token"])
        self.assertEqual(st, 200)
        self.assertFalse(any(e["id"] == new_id for e in g_del["items"]))

    def test_2_cross_namespace_isolation_and_delete_error_codes(self) -> None:
        admin = self._switch_demo("acc_admin_01")
        lead_semi = self._switch_demo("acc_lead_semiconductor")
        lead_comp = self._switch_demo("acc_lead_compute")
        member = self._switch_demo("acc_member_semiconductor_01")

        # Seed a personal memory for member and a channel memory for semiconductor
        _, p_add = self._req("POST", "/api/memories", token=member["token"], body={"text": "个人机密草稿"})
        p_id = p_add["entry"]["id"]
        _, c_add = self._req("POST", "/api/memories", token=lead_semi["token"], body={"text": "半导体内部SOP"})
        c_id = c_add["entry"]["id"]

        # Admin MUST NOT read or write someone else's personal:* namespace
        st, err = self._req("GET", "/api/memories?namespace=personal:acc_member_semiconductor_01", token=admin["token"])
        self.assertEqual(st, 403)
        self.assertEqual(err.get("reason"), "personal_memory_forbidden_cross_account")

        st, _ = self._req(
            "POST",
            "/api/memories",
            token=admin["token"],
            body={"namespace": "personal:acc_member_semiconductor_01", "text": "试图偷写"},
        )
        self.assertEqual(st, 403)

        # Admin in global context MUST NOT query channel:semiconductor directly without matching activeContext
        st, _ = self._req("GET", "/api/memories?namespace=channel:semiconductor", token=admin["token"])
        self.assertEqual(st, 403)

        # Compute lead MUST NOT read/write/delete semiconductor channel memories
        st, _ = self._req("GET", "/api/memories?namespace=channel:semiconductor", token=lead_comp["token"])
        self.assertEqual(st, 403)
        st, _ = self._req("DELETE", f"/api/memories/{urllib.parse.quote(c_id)}", token=lead_comp["token"])
        self.assertEqual(st, 403)
        self.assertEqual(self._req("DELETE", f"/api/memories/{urllib.parse.quote(p_id)}", token=admin["token"])[0], 403)

        # Non-existent ID returns 404; empty ID returns 400
        st, _ = self._req("DELETE", "/api/memories/mem_does_not_exist_999", token=admin["token"])
        self.assertEqual(st, 404)
        st, _ = self._req("DELETE", "/api/memories/", token=admin["token"])
        self.assertEqual(st, 400)

    def test_3_public_private_context_switch_via_auth_session(self) -> None:
        admin = self._switch_demo("acc_admin_01")
        self.assertEqual(admin["activeContextId"], "global:xiaojia")
        self.assertEqual(len(admin["availableContexts"]), 2)

        # Write to global first
        self._req("POST", "/api/memories", token=admin["token"], body={"text": "仅全站可见记忆"})

        # Switch to personal context
        st, p_session = self._req(
            "POST",
            "/auth/session",
            token=admin["token"],
            body={"contextId": "personal:acc_admin_01"},
        )
        self.assertEqual(st, 200)
        self.assertEqual(p_session["activeContextId"], "personal:acc_admin_01")
        self.assertEqual(p_session["manifest"]["memoryNamespace"], "personal:acc_admin_01")
        self.assertNotIn("pdca.global.manage", p_session["manifest"]["capabilities"])

        # Personal memories do NOT contain the global memory
        st, p_mems = self._req("GET", "/api/memories", token=p_session["token"])
        self.assertEqual(st, 200)
        self.assertFalse(any("仅全站可见记忆" in item["text"] for item in p_mems["items"]))

        # Switching to a disallowed context returns 403
        st, _ = self._req(
            "POST",
            "/auth/session",
            token=p_session["token"],
            body={"contextId": "channel:semiconductor"},
        )
        self.assertEqual(st, 403)

    def test_4_handover_validation_and_l4_agent_rejection(self) -> None:
        admin = self._switch_demo("acc_admin_01")
        lead = self._switch_demo("acc_lead_semiconductor")

        # Downgrade admin token to agent token -> L4 handover MUST be 403
        st, ag = self._req("POST", "/auth/agent-token", token=admin["token"], body={})
        self.assertEqual(st, 200)
        st, _ = self._req(
            "POST",
            "/api/permissions/handover",
            token=ag["token"],
            body={
                "channelId": "semiconductor",
                "fromAccountId": "acc_lead_semiconductor",
                "toAccountId": "acc_expert_semiconductor_01",
            },
        )
        self.assertEqual(st, 403)

        # Non-admin lead cannot call handover -> 403
        st, _ = self._req(
            "POST",
            "/api/permissions/handover",
            token=lead["token"],
            body={
                "channelId": "semiconductor",
                "fromAccountId": "acc_lead_semiconductor",
                "toAccountId": "acc_expert_semiconductor_01",
            },
        )
        self.assertEqual(st, 403)

        # Invalid channel -> 400
        st, err = self._req(
            "POST",
            "/api/permissions/handover",
            token=admin["token"],
            body={
                "channelId": "nonexistent_channel",
                "fromAccountId": "acc_lead_semiconductor",
                "toAccountId": "acc_expert_semiconductor_01",
            },
        )
        self.assertEqual(st, 400)
        self.assertEqual(err["error"], "invalid_channel")

        # Same account -> 400
        st, _ = self._req(
            "POST",
            "/api/permissions/handover",
            token=admin["token"],
            body={
                "channelId": "semiconductor",
                "fromAccountId": "acc_lead_semiconductor",
                "toAccountId": "acc_lead_semiconductor",
            },
        )
        self.assertEqual(st, 400)

        # Missing account -> 404
        st, _ = self._req(
            "POST",
            "/api/permissions/handover",
            token=admin["token"],
            body={
                "channelId": "semiconductor",
                "fromAccountId": "acc_lead_semiconductor",
                "toAccountId": "acc_does_not_exist",
            },
        )
        self.assertEqual(st, 404)

        # From account is NOT current channel lead -> 409
        st, err = self._req(
            "POST",
            "/api/permissions/handover",
            token=admin["token"],
            body={
                "channelId": "semiconductor",
                "fromAccountId": "acc_lead_compute",
                "toAccountId": "acc_expert_semiconductor_01",
            },
        )
        self.assertEqual(st, 409)
        self.assertEqual(err["error"], "from_account_not_channel_lead")

    def test_5_handover_e2e_instant_revocation_and_graceful_fallback(self) -> None:
        admin = self._switch_demo("acc_admin_01")
        lead_a = self._switch_demo("acc_lead_semiconductor")

        # A adds one channel memory (org asset) and one personal memory (private)
        self._req("POST", "/api/memories", token=lead_a["token"], body={"text": "半导体频道交接前组织经验"})
        st, lead_a_personal = self._req(
            "POST",
            "/auth/session",
            token=lead_a["token"],
            body={"contextId": "personal:acc_lead_semiconductor"},
        )
        self.assertEqual(st, 200)
        self._req("POST", "/api/memories", token=lead_a_personal["token"], body={"text": "原负责人的私密日记"})

        # Admin hands over semiconductor from acc_lead_semiconductor (A) -> acc_expert_semiconductor_01 (B)
        st, ho = self._req(
            "POST",
            "/api/permissions/handover",
            token=admin["token"],
            body={
                "channelId": "semiconductor",
                "fromAccountId": "acc_lead_semiconductor",
                "toAccountId": "acc_expert_semiconductor_01",
                "note": "年度轮岗交接",
            },
        )
        self.assertEqual(st, 200)
        self.assertEqual(ho["toAccount"]["primaryChannel"], "semiconductor")
        self.assertIn("半导体频道负责人", ho["toAccount"]["title"])
        self.assertIn("原频道负责人", ho["fromAccount"]["title"])

        # B logs in and inherits semiconductor channel memory + handover note
        lead_b = self._switch_demo("acc_expert_semiconductor_01")
        self.assertEqual(lead_b["activeContextId"], "channel:semiconductor")
        st, b_mems = self._req("GET", "/api/memories", token=lead_b["token"])
        self.assertEqual(st, 200)
        self.assertTrue(any("半导体频道交接前组织经验" in m["text"] for m in b_mems["items"]))
        self.assertTrue(any("年度轮岗交接" in m["text"] for m in b_mems["items"]))
        self.assertFalse(any("原负责人的私密日记" in m["text"] for m in b_mems["items"]))

        # A's OLD channel:semiconductor token is INSTANTLY REVOKED for /api/memories, /action, /auth/agent-token
        st, err = self._req("GET", "/api/memories", token=lead_a["token"])
        self.assertEqual(st, 403)
        self.assertEqual(err["error"], "context_revoked")
        self.assertEqual(err["fallbackContextId"], "personal:acc_lead_semiconductor")

        st, err = self._req(
            "POST",
            "/action",
            token=lead_a["token"],
            body={"action": "pdca_check", "loopId": "pdca-x"},
        )
        self.assertEqual(st, 403)
        self.assertEqual(err["error"], "context_revoked")

        st, err = self._req("POST", "/auth/agent-token", token=lead_a["token"], body={})
        self.assertEqual(st, 403)
        self.assertEqual(err["error"], "context_revoked")

        # Yet A's old token CAN call GET /api/permissions/me (returns 200 + contextRevoked: true)
        st, me = self._req("GET", "/api/permissions/me", token=lead_a["token"])
        self.assertEqual(st, 200)
        self.assertTrue(me["contextRevoked"])
        self.assertEqual(me["activeContextId"], "personal:acc_lead_semiconductor")

        # And A's old token CAN call POST /auth/session to gracefully exchange for personal:acc_lead_semiconductor
        st, refreshed = self._req(
            "POST",
            "/auth/session",
            token=lead_a["token"],
            body={"contextId": "personal:acc_lead_semiconductor"},
        )
        self.assertEqual(st, 200)
        self.assertFalse(refreshed["contextRevoked"])
        self.assertEqual(refreshed["activeContextId"], "personal:acc_lead_semiconductor")

        # Trying to re-request the revoked channel via /auth/session MUST still be 403
        st, _ = self._req(
            "POST",
            "/auth/session",
            token=lead_a["token"],
            body={"contextId": "channel:semiconductor"},
        )
        self.assertEqual(st, 403)

        # With refreshed personal token, A's private memories remain intact!
        st, a_priv = self._req("GET", "/api/memories", token=refreshed["token"])
        self.assertEqual(st, 200)
        self.assertTrue(any("原负责人的私密日记" in m["text"] for m in a_priv["items"]))

    def test_6_pdca_act_playbook_records_to_global_and_valid_channel_only(self) -> None:
        admin = self._switch_demo("acc_admin_01")
        lead_semi = self._switch_demo("acc_lead_semiconductor")

        # Case A: primaryAgent == "semiconductor" (valid channel) -> writes global + channel:semiconductor
        st, s1 = self._req(
            "POST",
            "/action",
            token=admin["token"],
            body={
                "action": "pdca_create",
                "title": "半导体流量突围",
                "primaryAgent": "semiconductor",
                "peerAgent": "compute",
                "planSummary": "首页置顶加互推双联动",
                "baselineValue": 1000,
                "targetValue": 1200,
            },
        )
        self.assertEqual(st, 200)
        loop_id = s1["pdcaLoops"][0]["id"]
        self._req("POST", "/action", token=admin["token"], body={"action": "pdca_check", "loopId": loop_id, "mode": "simulated", "pass": True})
        st, _ = self._req("POST", "/action", token=admin["token"], body={"action": "pdca_act", "loopId": loop_id, "decision": "playbook"})
        self.assertEqual(st, 200)

        _, g_mems = self._req("GET", "/api/memories", token=admin["token"])
        _, c_mems = self._req("GET", "/api/memories", token=lead_semi["token"])
        self.assertTrue(any("半导体流量突围" in m["text"] and "首页置顶加互推双联动" in m["text"] for m in g_mems["items"]))
        self.assertTrue(any("半导体流量突围" in m["text"] and "首页置顶加互推双联动" in m["text"] for m in c_mems["items"]))

        # Case B: primaryAgent == "xiaojia" (orchestrator, NOT a channel) -> writes ONLY global, NO bogus channel:xiaojia
        st, s2 = self._req(
            "POST",
            "/action",
            token=admin["token"],
            body={
                "action": "pdca_create",
                "title": "全站治理总控巡检",
                "primaryAgent": "xiaojia",
                "peerAgent": "compute",
                "planSummary": "全站基线统一校准",
                "baselineValue": 5000,
                "targetValue": 6000,
            },
        )
        self.assertEqual(st, 200)
        loop_id_2 = s2["pdcaLoops"][0]["id"]
        self._req("POST", "/action", token=admin["token"], body={"action": "pdca_check", "loopId": loop_id_2, "mode": "simulated", "pass": True})
        self._req("POST", "/action", token=admin["token"], body={"action": "pdca_act", "loopId": loop_id_2, "decision": "playbook"})

        _, g_mems_2 = self._req("GET", "/api/memories", token=admin["token"])
        self.assertTrue(any("全站治理总控巡检" in m["text"] for m in g_mems_2["items"]))
        self.assertNotIn("channel:xiaojia", self.hub.memory._namespaces)


if __name__ == "__main__":
    unittest.main()
