import json
import os
import sys
import tempfile
import threading
import unittest
import urllib.error
import urllib.request
from pathlib import Path

SCRIPTS_DIR = str(Path(__file__).resolve().parent.parent)
if SCRIPTS_DIR not in sys.path:
    sys.path.insert(0, SCRIPTS_DIR)

import hub_policy  # noqa: E402
import multi_device_hub  # noqa: E402


class TestHubPolicyAndAuth(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.store = hub_policy.PolicyStore(data_dir=self.tmp.name)

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def test_417_default_accounts_counts_and_unique_names(self) -> None:
        res = self.store.list_accounts(page=1, page_size=0)
        self.assertEqual(res["total"], 417)
        self.assertEqual(
            res["counts"],
            {"all": 417, "admin": 1, "lead": 26, "expert": 130, "member": 260},
        )
        names = [a["displayName"] for a in res["accounts"]]
        self.assertEqual(len(names), 417)
        self.assertEqual(len(set(names)), 417, "All 417 default accounts must have unique Chinese names")

        # Verify pagination only computes manifests for returned page items
        paged = self.store.list_accounts(role="expert", page=2, page_size=25)
        self.assertEqual(paged["total"], 130)
        self.assertEqual(len(paged["accounts"]), 25)
        self.assertEqual(len(paged["manifestsByAccount"]), 25)

    def test_role_manifests_and_data_scope(self) -> None:
        admin_b = self.store.get_session_bundle("acc_admin_01")
        lead_b = self.store.get_session_bundle("acc_lead_ai-rd")
        exp_b = self.store.get_session_bundle("acc_expert_ai-rd_01")
        mem_b = self.store.get_session_bundle("acc_member_ai-rd_01")

        self.assertEqual(admin_b["manifest"]["tier"], "L0_GLOBAL")
        self.assertTrue(admin_b["manifest"]["dataScope"]["canViewGlobalMetrics"])
        self.assertEqual(admin_b["manifest"]["actionPolicy"]["admin.permissions.manage"], "L4_FORBIDDEN")

        self.assertEqual(lead_b["manifest"]["tier"], "L1_CHANNEL")
        self.assertFalse(lead_b["manifest"]["dataScope"]["canViewGlobalMetrics"])
        self.assertEqual(lead_b["manifest"]["dataScope"]["channelIds"], ["ai-rd"])
        self.assertFalse(lead_b["manifest"]["uiProfile"]["allowSkinPicker"])

        self.assertEqual(exp_b["manifest"]["tier"], "L2_PERSONAL")
        self.assertIn("seminar.participate", exp_b["manifest"]["capabilities"])
        self.assertNotIn("pdca.global.manage", exp_b["manifest"]["capabilities"])
        self.assertTrue(exp_b["manifest"]["uiProfile"]["allowSkinPicker"])

        self.assertEqual(mem_b["manifest"]["tier"], "L2_PERSONAL")
        self.assertEqual(mem_b["manifest"]["capabilities"], ["personal.assistant"])
        self.assertEqual(mem_b["manifest"]["dataScope"]["channelIds"], [])
        self.assertNotIn("pdca", mem_b["manifest"]["uiProfile"]["allowedTabs"])

    def test_all_23_actions_and_step_mac_privilege_escalation_blocked(self) -> None:
        room = {
            "participants": ["semiconductor", "compute"],
            "devices": {
                "mac": {"agentId": "xiaojia"},
                "iphone": {"agentId": "semiconductor"},
                "android": {"agentId": "compute"},
            },
        }
        admin_tok, admin_claims = self.store.issue_token("acc_admin_01")
        admin_m = self.store.get_session_bundle("acc_admin_01")["manifest"]
        lead_tok, lead_claims = self.store.issue_token("acc_lead_semiconductor")
        lead_m = self.store.get_session_bundle("acc_lead_semiconductor")["manifest"]
        mem_tok, mem_claims = self.store.issue_token("acc_member_ai-rd_01")
        mem_m = self.store.get_session_bundle("acc_member_ai-rd_01")["manifest"]
        self.assertTrue(admin_tok and lead_tok and mem_tok)

        # Admin passes all 23 actions
        all_23 = [
            {"action": "switch_scenario", "scenarioId": "l1"},
            {"action": "reset"},
            {"action": "mac_dispatch"},
            {"action": "mac_arbitrate"},
            {"action": "mac_decide"},
            {"action": "assist"},
            {"action": "pdca_create"},
            {"action": "pdca_dispatch"},
            {"action": "pdca_check"},
            {"action": "pdca_act"},
            {"action": "patrol_run"},
            {"action": "patrol_config"},
            {"action": "patrol_accept"},
            {"action": "patrol_dismiss"},
            {"action": "set_agent", "device": "iphone", "agentId": "semiconductor"},
            {"action": "step", "device": "mac", "buttonId": "approve"},
            {"action": "set_partner", "device": "iphone", "name": "陈明轩"},
            {"action": "set_mode", "device": "iphone", "mode": "human"},
            {"action": "human_speak", "device": "iphone", "text": "收到"},
            {"action": "device_self_check", "device": "iphone"},
            {"action": "iphone_consult"},
            {"action": "android_reply"},
            {"action": "device_ack", "device": "iphone"},
        ]
        for p in all_23:
            ok, status, _ = hub_policy.authorize_action(admin_claims, admin_m, p, room)
            self.assertTrue(ok and status == 200, f"Admin should pass {p}")

        # Channel lead CANNOT execute Mac VIP-island step or dispatch or PDCA global
        for forbidden in [
            {"action": "step", "device": "mac", "buttonId": "approve"},
            {"action": "step", "device": "iphone", "buttonId": "approve"},
            {"action": "step", "device": "iphone", "buttonId": "start"},
            {"action": "switch_scenario", "scenarioId": "l2"},
            {"action": "pdca_create"},
            {"action": "patrol_run"},
        ]:
            ok, status, _ = hub_policy.authorize_action(lead_claims, lead_m, forbidden, room)
            self.assertFalse(ok, f"Lead must NOT pass {forbidden}")
            self.assertEqual(status, 403)

        # Channel lead CAN execute phone step & channel ack
        ok, status, _ = hub_policy.authorize_action(
            lead_claims, lead_m, {"action": "step", "device": "iphone", "buttonId": "l1_check"}, room
        )
        self.assertTrue(ok and status == 200)

        # Regular member CANNOT execute any hub action
        for p in all_23:
            ok, status, _ = hub_policy.authorize_action(mem_claims, mem_m, p, room)
            self.assertFalse(ok)
            self.assertEqual(status, 403)

    def test_atomic_persistence_across_restart(self) -> None:
        updated = self.store.update_account(
            "acc_lead_ai-rd",
            capability_overrides={"grant": ["analytics.global.read"], "revoke": []},
            autonomy_overrides={"pdca.channel.execute": "L3_CONFIRM"},
            updated_by="acc_admin_01",
        )
        self.assertIsNotNone(updated)
        self.assertEqual(updated["permissionsVersion"], 2)

        reloaded = hub_policy.PolicyStore(data_dir=self.tmp.name)
        self.assertEqual(reloaded.permissions_version, 2)
        b = reloaded.get_session_bundle("acc_lead_ai-rd")
        self.assertIn("analytics.global.read", b["manifest"]["capabilities"])
        self.assertEqual(b["manifest"]["actionPolicy"]["pdca.channel.execute"], "L3_CONFIRM")


class TestHubHttpSecurityIntegration(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.hub = multi_device_hub.MultiDeviceHub(data_dir=self.tmp.name, start_patrol=False)

        class BoundHandler(multi_device_hub.HubHandler):
            hub_instance = self.hub

        self.srv = multi_device_hub.ThreadingHTTPServer(("127.0.0.1", 0), BoundHandler)
        self.port = self.srv.server_address[1]
        self.thread = threading.Thread(target=self.srv.serve_forever, daemon=True)
        self.thread.start()
        self.base = f"http://127.0.0.1:{self.port}"

    def tearDown(self) -> None:
        self.srv.shutdown()
        self.srv.server_close()
        self.tmp.cleanup()

    def _req(self, method: str, path: str, body: dict | None = None, headers: dict | None = None) -> tuple[int, dict]:
        data = json.dumps(body).encode("utf-8") if body is not None else None
        hdrs = {"Content-Type": "application/json"}
        if headers:
            hdrs.update(headers)
        req = urllib.request.Request(f"{self.base}{path}", data=data, headers=hdrs, method=method)
        try:
            with urllib.request.urlopen(req, timeout=4) as resp:
                return resp.status, json.loads(resp.read().decode("utf-8"))
        except urllib.error.HTTPError as e:
            raw = e.read().decode("utf-8")
            return e.code, json.loads(raw) if raw else {}

    def test_negative_security_suite(self) -> None:
        # 1) Missing/forged token or naked X-Account-Id -> 401
        code, _ = self._req("POST", "/action", {"action": "pdca_create"}, headers={"X-Account-Id": "acc_admin_01"})
        self.assertEqual(code, 401)
        code, _ = self._req("POST", "/action", {"action": "patrol_run"}, headers={"Authorization": "Bearer v1.fake.sig"})
        self.assertEqual(code, 401)

        # 2) switch-demo rejects client-supplied actorType
        code, _ = self._req("POST", "/auth/switch-demo", {"accountId": "acc_admin_01", "actorType": "human"})
        self.assertEqual(code, 403)

        # 3) Login admin + downgrade to agent token -> agent token FORBIDDEN on L4 permissions API & cannot re-upgrade
        code, admin_sess = self._req("POST", "/auth/switch-demo", {"accountId": "acc_admin_01"})
        self.assertEqual(code, 200)
        admin_hdr = {"Authorization": f"Bearer {admin_sess['token']}"}

        code, agent_sess = self._req("POST", "/auth/agent-token", {}, headers=admin_hdr)
        self.assertEqual(code, 200)
        self.assertEqual(agent_sess["actorType"], "agent")
        agent_hdr = {"Authorization": f"Bearer {agent_sess['token']}"}

        code, _ = self._req("PUT", "/api/permissions/accounts/acc_lead_ai-rd", {"roles": ["community_admin"]}, headers=agent_hdr)
        self.assertEqual(code, 403)
        code, _ = self._req("GET", "/api/permissions/accounts", headers=agent_hdr)
        self.assertEqual(code, 403)
        code, _ = self._req("POST", "/auth/agent-token", {}, headers=agent_hdr)
        self.assertEqual(code, 403)

        # 4) Human admin CAN update hyphenated account ID & bumps permissionsVersion
        code, upd = self._req(
            "PUT",
            "/api/permissions/accounts/acc_lead_ai-rd",
            {"capabilityOverrides": {"grant": ["analytics.global.read"], "revoke": []}},
            headers=admin_hdr,
        )
        self.assertEqual(code, 200)
        self.assertEqual(upd["permissionsVersion"], 2)

        # 5) Snapshot contains permissionsVersion but NEVER leaks private per-account manifest
        code, snap = self._req("GET", "/state")
        self.assertEqual(code, 200)
        self.assertEqual(snap["permissionsVersion"], 2)
        self.assertNotIn("manifest", snap)
        self.assertNotIn("accounts", snap)

        # 6) Regular member forbidden on PDCA & admin endpoints
        code, mem_sess = self._req("POST", "/auth/switch-demo", {"accountId": "acc_member_semiconductor_01"})
        self.assertEqual(code, 200)
        mem_hdr = {"Authorization": f"Bearer {mem_sess['token']}"}
        code, _ = self._req("POST", "/action", {"action": "pdca_create"}, headers=mem_hdr)
        self.assertEqual(code, 403)
        code, _ = self._req("PUT", "/api/permissions/accounts/acc_member_semiconductor_01", {"roles": ["community_admin"]}, headers=mem_hdr)
        self.assertEqual(code, 403)

        # 7) Demo directory returns 417 counts without leaking overrides, and respects HUB_DEMO_MODE=0
        code, directory = self._req("GET", "/auth/demo-directory?role=lead&pageSize=10")
        self.assertEqual(code, 200)
        self.assertEqual(directory["counts"]["all"], 417)
        self.assertEqual(len(directory["items"]), 10)
        self.assertNotIn("capabilityOverrides", directory["items"][0])

        os.environ["HUB_DEMO_MODE"] = "0"
        try:
            code, _ = self._req("POST", "/auth/switch-demo", {"accountId": "acc_admin_01"})
            self.assertEqual(code, 403)
            code, _ = self._req("GET", "/auth/demo-directory")
            self.assertEqual(code, 403)
        finally:
            os.environ["HUB_DEMO_MODE"] = "1"


if __name__ == "__main__":
    unittest.main()
