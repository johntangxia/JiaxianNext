import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class ScannedMacConfig {
  const ScannedMacConfig({required this.host, this.role, this.agentId});
  final String host;
  final String? role;
  final String? agentId;
}

class AgentQrScannerScreen extends StatefulWidget {
  const AgentQrScannerScreen({super.key});

  @override
  State<AgentQrScannerScreen> createState() => _AgentQrScannerScreenState();
}

class _AgentQrScannerScreenState extends State<AgentQrScannerScreen> {
  static const _channel = MethodChannel('jiaxian/qr_scanner');
  final TextEditingController _ipCtrl = TextEditingController(text: '192.168.100.104');
  bool _scanningLan = false;
  String _status = '点击「扫描二维码」或「一键自动发现局域网 Mac」即可 1 秒配对';

  @override
  void dispose() {
    _ipCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanNativeQr() async {
    if (kIsWeb || !Platform.isIOS) {
      await _discoverLanMac();
      return;
    }
    try {
      final raw = await _channel.invokeMethod<String>('scan');
      if (raw == null || raw.isEmpty || !mounted) return;
      final uri = Uri.tryParse(raw);
      if (uri != null && uri.host.isNotEmpty) {
        Navigator.of(context).pop(
          ScannedMacConfig(
            host: uri.host,
            role: uri.queryParameters['role'],
            agentId: uri.queryParameters['agent'],
          ),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _status = '相机未授权，可使用下方一键自动发现局域网 Mac');
    }
  }

  Future<void> _discoverLanMac() async {
    setState(() {
      _scanningLan = true;
      _status = '正在局域网搜索 Mac 协同中枢（端口 5192）…';
    });

    final candidates = <String>{_ipCtrl.text.trim(), '192.168.100.104'};
    try {
      final ifaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
      for (final iface in ifaces) {
        for (final addr in iface.addresses) {
          final parts = addr.address.split('.');
          if (parts.length == 4 && !addr.address.startsWith('127.')) {
            final prefix = '${parts[0]}.${parts[1]}.${parts[2]}';
            for (var i = 1; i <= 254; i++) {
              candidates.add('$prefix.$i');
            }
          }
        }
      }
    } catch (_) {}

    String? foundHost;
    final list = candidates.where((ip) => ip.isNotEmpty).toList();
    // 分批并发探测（每批 32 个 IP，300ms 超时，1~2 秒扫完整个网段）
    for (var i = 0; i < list.length && foundHost == null; i += 32) {
      final batch = list.sublist(i, (i + 32).clamp(0, list.length));
      await Future.wait(batch.map((ip) async {
        if (foundHost != null) return;
        try {
          final res = await http
              .get(Uri.parse('http://$ip:5192/health'))
              .timeout(const Duration(milliseconds: 360));
          if (res.statusCode == 200) {
            final data = jsonDecode(res.body) as Map<String, dynamic>;
            if (data['ok'] == true || data['engine'] == 'multi-device-hub') {
              foundHost = (data['lanIp'] as String?) ?? ip;
            }
          }
        } catch (_) {}
      }));
    }

    if (!mounted) return;
    setState(() => _scanningLan = false);
    if (foundHost != null) {
      Navigator.of(context).pop(ScannedMacConfig(host: foundHost!));
    } else {
      setState(() => _status = '未自动发现 Mac，请确认与 Mac 在同一 Wi-Fi 并手动输入 Mac IP。');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isIos = !kIsWeb && Platform.isIOS;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('配对 Mac 总控小稼'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_status, style: const TextStyle(fontSize: 13, height: 1.5, color: Color(0xFF475569))),
                  const SizedBox(height: 14),
                  if (isIos) ...[
                    FilledButton.icon(
                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 13)),
                      onPressed: _scanNativeQr,
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('📷 扫描 Mac 二维码（原生相机）', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(height: 10),
                  ],
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 13)),
                    onPressed: _scanningLan ? null : _discoverLanMac,
                    icon: _scanningLan
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.wifi_find),
                    label: Text(_scanningLan ? '正在自动搜索局域网 Mac…' : '🔍 一键自动发现局域网 Mac'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('手动输入 Mac 局域网 IP', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _ipCtrl,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: '192.168.100.104',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () {
                      final ip = _ipCtrl.text.trim();
                      if (ip.isNotEmpty) Navigator.of(context).pop(ScannedMacConfig(host: ip));
                    },
                    child: const Text('直接连接该 IP'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
