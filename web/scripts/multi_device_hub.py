#!/usr/bin/env python3
"""
稼先多智能体沙盘 · 三端真机实时协同中枢（Mac 总控 + iPhone 子 Agent + Android 子 Agent）。
纯 Python 标准库实现（零依赖），通过 HTTP POST + SSE (Server-Sent Events) 毫秒级同步三端状态：
  GET  /health
  GET  /state
  GET  /events?device=mac|iphone|android&agent=semiconductor
  POST /action
"""
import http.server
import json
import os
import queue
import socket
import socketserver
import threading
import time
import urllib.parse

HOST = os.environ.get("HUB_HOST", "127.0.0.1")
PORT = int(os.environ.get("HUB_PORT", "5192"))


import subprocess


def detect_lan_ip() -> str:
    # macOS 优先读取物理 Wi-Fi / 有线网卡（避开 198.18.x.x 等虚拟代理网卡）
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


class MultiDeviceRoom:
    def __init__(self) -> None:
        self.lock = threading.Lock()
        self.subscribers: list[tuple[str, queue.Queue[str]]] = []
        self.seq = 0
        self.devices = {
            "mac": {"online": False, "agentId": "xiaojia", "autoPilot": False, "connections": 0},
            "iphone": {"online": False, "agentId": "semiconductor", "autoPilot": False, "connections": 0},
            "android": {"online": False, "agentId": "compute", "autoPilot": False, "connections": 0},
        }
        self._reset_session_locked()

    def _reset_session_locked(self) -> None:
        self.phase = "idle"
        self.iphone_checked = False
        self.android_checked = False
        self.android_choice = None  # "mutual" | "move"
        self.decision = None  # "approved" | "rejected"
        self.iphone_acked = False
        self.android_acked = False
        self.messages: list[dict] = []

    def _snapshot_locked(self) -> dict:
        return {
            "seq": self.seq,
            "lanIp": detect_lan_ip(),
            "phase": self.phase,
            "iphoneChecked": self.iphone_checked,
            "androidChecked": self.android_checked,
            "androidChoice": self.android_choice,
            "decision": self.decision,
            "iphoneAcked": self.iphone_acked,
            "androidAcked": self.android_acked,
            "devices": {
                k: {
                    "online": v["online"],
                    "agentId": v["agentId"],
                    "autoPilot": v["autoPilot"],
                }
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
                if agent_id and device != "mac":
                    self.devices[device]["agentId"] = agent_id
            self._broadcast_locked()
        return q

    def unsubscribe(self, device: str, q: queue.Queue[str]) -> None:
        with self.lock:
            self.subscribers = [(d, sub_q) for (d, sub_q) in self.subscribers if sub_q is not q]
            if device in self.devices:
                self.devices[device]["connections"] = max(0, self.devices[device]["connections"] - 1)
                self.devices[device]["online"] = self.devices[device]["connections"] > 0
            self._broadcast_locked()

    def _append_msg_locked(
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

    def handle_action(self, body: dict) -> dict:
        action = str(body.get("action") or "")
        with self.lock:
            ip_agent = self.devices["iphone"]["agentId"]
            an_agent = self.devices["android"]["agentId"]

            if action == "set_agent":
                device = str(body.get("device") or "")
                agent_id = str(body.get("agentId") or "")
                if device in ("iphone", "android") and agent_id:
                    self.devices[device]["agentId"] = agent_id
                    self._broadcast_locked()
                return self._snapshot_locked()

            if action == "toggle_autopilot":
                device = str(body.get("device") or "")
                if device in ("iphone", "android"):
                    self.devices[device]["autoPilot"] = bool(body.get("enabled"))
                    self._broadcast_locked()
                return self._snapshot_locked()

            if action == "reset":
                self._reset_session_locked()
                self._broadcast_locked()
                return self._snapshot_locked()

            if action == "mac_dispatch":
                self._reset_session_locked()
                self.phase = "dispatched"
                text = str(body.get("text") or "收到跨频道波动告警，请 iPhone 与 Android 两个频道子 Agent 立即开展本频道自查并汇报。")
                self._append_msg_locked(
                    from_device="mac",
                    from_agent="xiaojia",
                    to_devices=["iphone", "android"],
                    to_agents=[ip_agent, an_agent],
                    kind="dispatch",
                    topic="三端联合派单",
                    text=text,
                )
                self._broadcast_locked()
                return self._snapshot_locked()

            if action == "device_self_check":
                device = str(body.get("device") or "")
                text = str(body.get("text") or "已完成本频道真实快照自查。")
                if device == "iphone":
                    self.iphone_checked = True
                    self._append_msg_locked(
                        from_device="iphone",
                        from_agent=ip_agent,
                        to_devices=["mac"],
                        to_agents=["xiaojia"],
                        kind="self-check",
                        topic="iPhone 自查汇报",
                        text=text,
                    )
                elif device == "android":
                    self.android_checked = True
                    self._append_msg_locked(
                        from_device="android",
                        from_agent=an_agent,
                        to_devices=["mac"],
                        to_agents=["xiaojia"],
                        kind="self-check",
                        topic="Android 自查汇报",
                        text=text,
                    )
                if self.iphone_checked and self.android_checked and self.phase == "dispatched":
                    self.phase = "self-checked"
                self._broadcast_locked()
                return self._snapshot_locked()

            if action == "iphone_consult":
                text = str(body.get("text") or "请帮忙核对读者是否重叠，并支持在你的热帖详情页互推引流。")
                self.phase = "consulted"
                self._append_msg_locked(
                    from_device="iphone",
                    from_agent=ip_agent,
                    to_devices=["android"],
                    to_agents=[an_agent],
                    cc=["xiaojia"],
                    kind="consult",
                    topic="手机跨端咨询（抄送小稼）",
                    text=text,
                )
                self._broadcast_locked()
                return self._snapshot_locked()

            if action == "android_reply":
                choice = "move" if body.get("choice") == "move" else "mutual"
                self.android_choice = choice
                self.phase = "replied"
                default_text = (
                    "同意互推，但建议把你的技术文章直接搬运发到我这边频道，曝光更大。"
                    if choice == "move"
                    else "完全同意！我今天就在头号热帖详情页挂上你的推荐入口，帮你的读者回流。"
                )
                text = str(body.get("text") or default_text)
                self._append_msg_locked(
                    from_device="android",
                    from_agent=an_agent,
                    to_devices=["iphone"],
                    to_agents=[ip_agent],
                    cc=["xiaojia"],
                    kind="reply",
                    topic="Android 协商回复（抄送小稼）",
                    text=text,
                )
                self._broadcast_locked()
                return self._snapshot_locked()

            if action == "mac_arbitrate":
                self.phase = "pending-approval"
                default_text = (
                    "小稼仲裁：文章必须保留在原频道发布（不搬运），由 Android 频道在热帖详情页挂互推链接；双方本周协同补更。现提交 VIP 岛人工审批。"
                    if self.android_choice == "move"
                    else "小稼确认：两台手机子 Agent 已达成一致，采取“原频道补更 + 详情页互推”联合方案，现提交 VIP 岛人工审批。"
                )
                text = str(body.get("text") or default_text)
                self._append_msg_locked(
                    from_device="mac",
                    from_agent="xiaojia",
                    to_devices=["iphone", "android"],
                    to_agents=[ip_agent, an_agent],
                    kind="arbitrate",
                    topic="总控小稼仲裁",
                    text=text,
                )
                self._broadcast_locked()
                return self._snapshot_locked()

            if action == "mac_decide":
                decision = "rejected" if body.get("decision") == "rejected" else "approved"
                self.decision = decision
                self.phase = "approved" if decision == "approved" else "rejected"
                default_text = (
                    "VIP 岛运营负责人已批准！请 iPhone 与 Android 立即按联合方案执行并发送回执。"
                    if decision == "approved"
                    else "VIP 岛运营负责人暂缓本次方案，请两台手机回岗继续观察。"
                )
                text = str(body.get("text") or default_text)
                self._append_msg_locked(
                    from_device="mac",
                    from_agent="xiaojia",
                    to_devices=["iphone", "android"],
                    to_agents=[ip_agent, an_agent],
                    kind="execute" if decision == "approved" else "rejected",
                    topic="VIP 岛审批下发" if decision == "approved" else "方案暂缓通知",
                    text=text,
                )
                if decision == "rejected":
                    self.phase = "done"
                self._broadcast_locked()
                return self._snapshot_locked()

            if action == "device_ack":
                device = str(body.get("device") or "")
                text = str(body.get("text") or "收到指令，已按审批方案立即执行！")
                if device == "iphone":
                    self.iphone_acked = True
                    self._append_msg_locked(
                        from_device="iphone",
                        from_agent=ip_agent,
                        to_devices=["mac"],
                        to_agents=["xiaojia"],
                        kind="ack",
                        topic="iPhone 执行回执",
                        text=text,
                    )
                elif device == "android":
                    self.android_acked = True
                    self._append_msg_locked(
                        from_device="android",
                        from_agent=an_agent,
                        to_devices=["mac"],
                        to_agents=["xiaojia"],
                        kind="ack",
                        topic="Android 执行回执",
                        text=text,
                    )
                if self.iphone_acked and self.android_acked:
                    self.phase = "done"
                self._broadcast_locked()
                return self._snapshot_locked()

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
            self.send_header("Connection", "keep-alive")
            self.end_headers()
            try:
                # 立即推送初始状态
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
    print(f"Jiaxian Multi-Device Hub listening on http://{HOST}:{PORT} (LAN IP: {detect_lan_ip()})", flush=True)
    server.serve_forever()
