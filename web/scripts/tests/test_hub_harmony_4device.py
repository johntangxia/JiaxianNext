#!/usr/bin/env python3
"""
HarmonyOS 鸿蒙适配 + 四端真机实时协同中枢单元测试（零副作用）。
覆盖：
1) 三端零回归（harmony 离线时 L1、A1、PDCA 双端签收 100% 闭环）
2) 四端完整联机（harmony 上线、417 真实姓名、l1_check/rs_join 不越界覆盖 Android、
   approved 与 PDCA 三机联合签收、summaryCard.partners 无重复 agentId）
3) 鸿蒙中途断线防死锁（approved / PDCA do 等待中 unregister 自动推进且仅广播 1 帧 SSE）
4) 负向安全校验（非归属账号伪造 device="harmony" 调 step / set_agent 返 403）
"""
from __future__ import annotations

import os
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPTS_DIR = str(Path(__file__).resolve().parent.parent)
if SCRIPTS_DIR not in sys.path:
    sys.path.insert(0, SCRIPTS_DIR)

from hub_policy import authorize_action, compute_manifest, resolve_action_capability  # noqa: E402
from multi_device_hub import MultiDeviceHub  # noqa: E402


class TestHubHarmony4Device(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.hub = MultiDeviceHub(data_dir=self._tmp.name, start_patrol=False)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def test_01_three_device_zero_regression_when_harmony_offline(self) -> None:
        snap = self.hub.snapshot()
        self.assertIn("harmony", snap["devices"])
        self.assertFalse(snap["devices"]["harmony"]["online"])
        self.assertEqual(snap["devices"]["harmony"]["agentId"], "terminal")
        self.assertEqual(snap["devices"]["harmony"]["partnerName"], "叶明瑶")
        self.assertIn("harmony", snap["prompts"])

        # L1 完整双端闭环
        self.hub.handle_action({"action": "step", "device": "mac", "buttonId": "start"})
        self.hub.handle_action({"action": "step", "device": "iphone", "buttonId": "l1_check"})
        self.hub.handle_action({"action": "step", "device": "android", "buttonId": "l1_check"})
        self.assertEqual(self.hub.phase, "self-checked")
        self.hub.handle_action({"action": "step", "device": "iphone", "buttonId": "l1_consult"})
        self.hub.handle_action({"action": "step", "device": "android", "buttonId": "l1_mutual"})
        self.hub.handle_action({"action": "step", "device": "mac", "buttonId": "arbitrate"})
        self.hub.handle_action({"action": "step", "device": "mac", "buttonId": "approve"})
        self.assertEqual(self.hub.phase, "approved")
        self.hub.handle_action({"action": "step", "device": "iphone", "buttonId": "ack"})
        self.assertEqual(self.hub.phase, "approved")
        snap_done = self.hub.handle_action({"action": "step", "device": "android", "buttonId": "ack"})
        self.assertEqual(snap_done["phase"], "done")
        # 仅两席（不含未上线的 harmony）
        self.assertEqual(len(snap_done["summaryCard"]["partners"]), 2)

        # PDCA 双端签收自动进入 check
        pdca_snap = self.hub.handle_action({
            "action": "pdca_create",
            "primaryAgent": "semiconductor",
            "peerAgent": "compute",
            "autoDispatch": True,
        })
        loop_id = pdca_snap["activePdcaId"]
        self.assertIsNotNone(loop_id)
        self.hub.handle_action({"action": "step", "device": "iphone", "buttonId": "ack"})
        after_an = self.hub.handle_action({"action": "step", "device": "android", "buttonId": "ack"})
        loop = next(x for x in after_an["pdcaLoops"] if x["id"] == loop_id)
        self.assertEqual(loop["stage"], "check")

    def test_02_four_device_full_flow_and_no_android_corruption(self) -> None:
        q_hm = self.hub.register("harmony", "terminal")
        self.assertTrue(self.hub.devices["harmony"]["online"])
        self.assertEqual(self.hub.devices["harmony"]["partnerName"], "叶明瑶")

        # L1：harmony 上报 l1_check 不得污染 androidChecked
        self.hub.handle_action({"action": "step", "device": "mac", "buttonId": "start"})
        snap_hm = self.hub.handle_action({"action": "step", "device": "harmony", "buttonId": "l1_check"})
        self.assertTrue(snap_hm["harmonyChecked"])
        self.assertFalse(snap_hm["androidChecked"])
        self.assertEqual(snap_hm["phase"], "dispatched")

        # 完成 L1 到 approved，校验必须三机全部签收才进入 done
        self.hub.handle_action({"action": "step", "device": "iphone", "buttonId": "l1_check"})
        self.hub.handle_action({"action": "step", "device": "android", "buttonId": "l1_check"})
        self.hub.handle_action({"action": "step", "device": "iphone", "buttonId": "l1_consult"})
        self.hub.handle_action({"action": "step", "device": "android", "buttonId": "l1_mutual"})
        self.hub.handle_action({"action": "step", "device": "mac", "buttonId": "arbitrate"})
        self.hub.handle_action({"action": "step", "device": "mac", "buttonId": "approve"})
        self.hub.handle_action({"action": "step", "device": "iphone", "buttonId": "ack"})
        self.hub.handle_action({"action": "step", "device": "android", "buttonId": "ack"})
        self.assertEqual(self.hub.phase, "approved", "harmony 在线时双端签收不得提前闭环")
        done_snap = self.hub.handle_action({"action": "step", "device": "harmony", "buttonId": "ack"})
        self.assertEqual(done_snap["phase"], "done")
        self.assertTrue(done_snap["harmonyAcked"])
        partner_ids = [p["agentId"] for p in done_snap["summaryCard"]["partners"]]
        self.assertEqual(len(partner_ids), len(set(partner_ids)), "summaryCard.partners 不得存在重复 agentId")
        self.assertIn("terminal", partner_ids)

        # A1 战略场景：验证 harmonyAgent=compute，rs_join_human(harmony) 不污染 an_joined，且 summaryCard 无重复 agentId
        a1_snap = self.hub.handle_action({"action": "switch_scenario", "scenarioId": "a1"})
        self.assertEqual(a1_snap["devices"]["harmony"]["agentId"], "compute")
        self.hub.handle_action({"action": "step", "device": "mac", "buttonId": "start"})
        join_hm = self.hub.handle_action({"action": "step", "device": "harmony", "buttonId": "rs_join_human"})
        self.assertTrue(join_hm["harmonyJoined"])
        self.assertFalse(bool(self.hub.flags.get("an_joined")))
        self.assertEqual(join_hm["phase"], "invited")
        self.hub.handle_action({"action": "step", "device": "iphone", "buttonId": "rs_join_human"})
        self.hub.handle_action({"action": "step", "device": "android", "buttonId": "rs_join_human"})
        self.assertEqual(self.hub.phase, "round1")
        self.hub.handle_action({"action": "step", "device": "iphone", "buttonId": "rs_opt_a"})
        self.hub.handle_action({"action": "step", "device": "android", "buttonId": "rs_resp_a"})
        self.hub.handle_action({"action": "step", "device": "mac", "buttonId": "rs_converge"})
        self.hub.handle_action({"action": "step", "device": "mac", "buttonId": "approve"})
        self.hub.handle_action({"action": "step", "device": "iphone", "buttonId": "ack"})
        self.hub.handle_action({"action": "step", "device": "android", "buttonId": "ack"})
        a1_done = self.hub.handle_action({"action": "step", "device": "harmony", "buttonId": "ack"})
        a1_partner_ids = [p["agentId"] for p in a1_done["summaryCard"]["partners"]]
        self.assertEqual(len(a1_partner_ids), len(set(a1_partner_ids)), "A1 7域 summaryCard 不得重复 compute")

        self.hub.unregister("harmony", q_hm)

    def test_03_harmony_disconnect_prevents_deadlock_with_single_broadcast(self) -> None:
        q_mac = self.hub.register("mac", "xiaojia")
        q_hm = self.hub.register("harmony", "terminal")

        # 场景 1：approved 阶段等待 harmony 签收时，harmony 突然断线 → 自动推进 done 且仅广播 1 帧 SSE
        self.hub.handle_action({"action": "step", "device": "mac", "buttonId": "start"})
        self.hub.handle_action({"action": "step", "device": "iphone", "buttonId": "l1_check"})
        self.hub.handle_action({"action": "step", "device": "android", "buttonId": "l1_check"})
        self.hub.handle_action({"action": "step", "device": "iphone", "buttonId": "l1_consult"})
        self.hub.handle_action({"action": "step", "device": "android", "buttonId": "l1_mutual"})
        self.hub.handle_action({"action": "step", "device": "mac", "buttonId": "arbitrate"})
        self.hub.handle_action({"action": "step", "device": "mac", "buttonId": "approve"})
        self.hub.handle_action({"action": "step", "device": "iphone", "buttonId": "ack"})
        self.hub.handle_action({"action": "step", "device": "android", "buttonId": "ack"})
        self.assertEqual(self.hub.phase, "approved")

        # 清空 mac 队列，验证 unregister 仅发送 1 帧
        while not q_mac.empty():
            q_mac.get_nowait()
        self.hub.unregister("harmony", q_hm)
        self.assertEqual(self.hub.phase, "done")
        self.assertEqual(q_mac.qsize(), 1, "unregister 应仅触发单次 SSE 广播")

        # 场景 2：PDCA do 阶段等待 harmony 签收时，harmony 突然断线 → 自动流转 check
        q_hm2 = self.hub.register("harmony", "terminal")
        pdca_snap = self.hub.handle_action({
            "action": "pdca_create",
            "primaryAgent": "semiconductor",
            "peerAgent": "compute",
            "autoDispatch": True,
        })
        loop_id = pdca_snap["activePdcaId"]
        self.hub.handle_action({"action": "step", "device": "iphone", "buttonId": "ack"})
        self.hub.handle_action({"action": "step", "device": "android", "buttonId": "ack"})
        loop_mid = next(x for x in self.hub.pdca_loops if x["id"] == loop_id)
        self.assertEqual(loop_mid["stage"], "do")

        while not q_mac.empty():
            q_mac.get_nowait()
        self.hub.unregister("harmony", q_hm2)
        loop_after = next(x for x in self.hub.pdca_loops if x["id"] == loop_id)
        self.assertEqual(loop_after["stage"], "check")
        self.assertEqual(q_mac.qsize(), 1)
        self.hub.unregister("mac", q_mac)

    def test_04_harmony_security_authorization_and_403_denial(self) -> None:
        cap, key = resolve_action_capability({"action": "step", "device": "harmony", "buttonId": "ack"})
        self.assertEqual(cap, "pdca.channel.execute")
        self.assertEqual(key, "step:harmony:ack")

        room_snap = self.hub.snapshot()
        # 普通用户（L2 member）无 pdca.channel.execute / sandbox.demo_seat → 伪造 harmony step 与 set_agent 均 403
        member_acc = self.hub.policy.accounts["acc_member_ai-rd_01"]
        member_manifest = compute_manifest(member_acc, "personal:acc_member_ai-rd_01", 1)
        member_claims = {"accountId": "acc_member_ai-rd_01", "actorType": "human"}

        ok_step, status_step, _ = authorize_action(
            member_claims,
            member_manifest,
            {"action": "step", "device": "harmony", "buttonId": "ack"},
            room_snap,
        )
        self.assertFalse(ok_step)
        self.assertEqual(status_step, 403)

        ok_set, status_set, _ = authorize_action(
            member_claims,
            member_manifest,
            {"action": "set_agent", "device": "harmony", "agentId": "terminal"},
            room_snap,
        )
        self.assertFalse(ok_set)
        self.assertEqual(status_set, 403)

        # 频道负责人（acc_lead_terminal）拥有 pdca.channel.execute → 允许 harmony ack
        lead_acc = self.hub.policy.accounts["acc_lead_terminal"]
        lead_manifest = compute_manifest(lead_acc, "channel:terminal", 1)
        lead_claims = {"accountId": "acc_lead_terminal", "actorType": "human"}
        ok_lead, status_lead, _ = authorize_action(
            lead_claims,
            lead_manifest,
            {"action": "step", "device": "harmony", "buttonId": "ack"},
            room_snap,
        )
        self.assertTrue(ok_lead)
        self.assertEqual(status_lead, 200)


if __name__ == "__main__":
    unittest.main()
