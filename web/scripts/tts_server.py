#!/usr/bin/env python3
"""
稼先多智能体沙盘 · 本地轻量化神经网络语音合成服务（edge-tts）。
提供：
  GET /health
  GET /tts?text=...&voice=zh-CN-XiaoxiaoNeural&rate=+4%&pitch=+2Hz
内置磁盘缓存（.tts-cache/），相同话术毫秒级秒播，永不卡断。
"""
import asyncio
import hashlib
import http.server
import json
import os
import socketserver
import urllib.parse
from pathlib import Path

import edge_tts

HOST = os.environ.get("TTS_HOST", "127.0.0.1")
PORT = int(os.environ.get("TTS_PORT", "5191"))
CACHE_DIR = Path(__file__).resolve().parent / ".tts-cache"
CACHE_DIR.mkdir(parents=True, exist_ok=True)

ALLOWED_VOICES = {
    "zh-CN-XiaoxiaoNeural",
    "zh-CN-XiaoyiNeural",
    "zh-CN-YunxiNeural",
    "zh-CN-YunyangNeural",
    "zh-CN-YunjianNeural",
}


async def synthesize_mp3(text: str, voice: str, rate: str, pitch: str, out_path: Path) -> None:
    tmp_path = out_path.with_suffix(".tmp")
    comm = edge_tts.Communicate(text=text, voice=voice, rate=rate, pitch=pitch)
    await comm.save(str(tmp_path))
    tmp_path.replace(out_path)


class ThreadingHTTPServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True
    allow_reuse_address = True


class TtsHandler(http.server.BaseHTTPRequestHandler):
    def _cors(self) -> None:
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")

    def do_OPTIONS(self) -> None:
        self.send_response(204)
        self._cors()
        self.end_headers()

    def do_GET(self) -> None:
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path == "/health":
            body = json.dumps({"status": "ok", "engine": "edge-tts"}).encode("utf-8")
            self.send_response(200)
            self._cors()
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return

        if parsed.path != "/tts":
            self.send_response(404)
            self._cors()
            self.end_headers()
            return

        qs = urllib.parse.parse_qs(parsed.query)
        text = (qs.get("text", [""])[0] or "").strip()
        voice = (qs.get("voice", ["zh-CN-XiaoxiaoNeural"])[0] or "zh-CN-XiaoxiaoNeural").strip()
        rate = (qs.get("rate", ["+4%"])[0] or "+4%").strip()
        pitch = (qs.get("pitch", ["+2Hz"])[0] or "+2Hz").strip()

        if not text:
            self.send_response(400)
            self._cors()
            self.end_headers()
            return
        if len(text) > 360:
            text = text[:360]
        if voice not in ALLOWED_VOICES:
            voice = "zh-CN-XiaoxiaoNeural"

        key = hashlib.sha256(f"{voice}|{rate}|{pitch}|{text}".encode("utf-8")).hexdigest()[:24]
        mp3_path = CACHE_DIR / f"{key}.mp3"

        try:
            if not mp3_path.exists() or mp3_path.stat().st_size == 0:
                asyncio.run(synthesize_mp3(text, voice, rate, pitch, mp3_path))
            data = mp3_path.read_bytes()
            self.send_response(200)
            self._cors()
            self.send_header("Content-Type", "audio/mpeg")
            self.send_header("Content-Length", str(len(data)))
            self.send_header("Cache-Control", "public, max-age=86400")
            self.end_headers()
            self.wfile.write(data)
        except Exception as exc:
            msg = json.dumps({"error": str(exc)}).encode("utf-8")
            self.send_response(502)
            self._cors()
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(msg)))
            self.end_headers()
            self.wfile.write(msg)

    def log_message(self, format: str, *args) -> None:  # noqa: A002
        return


if __name__ == "__main__":
    server = ThreadingHTTPServer((HOST, PORT), TtsHandler)
    print(f"Jiaxian Neural TTS server listening on http://{HOST}:{PORT}", flush=True)
    server.serve_forever()
