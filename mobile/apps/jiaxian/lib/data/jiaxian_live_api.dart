import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'jiaxian_models.dart';

/// Lightweight `dart:io` HTTP client connecting to JiaxianOp's local dual Spring Boot
/// backends (`8081` operations backend + `8082` community backend) with zero extra
/// third-party dependencies.
class JiaxianLiveApi {
  JiaxianLiveApi({
    required this.host,
    this.opsPort = 8081,
    this.communityPort = 8082,
  });

  final String host;
  final int opsPort;
  final int communityPort;

  static String defaultHostForPlatform() {
    if (kIsWeb) return '127.0.0.1';
    if (Platform.isAndroid) return '10.0.2.2';
    return '127.0.0.1';
  }

  Uri _communityUri(String path, [Map<String, String>? query]) => Uri(
    scheme: 'http',
    host: host,
    port: communityPort,
    path: '/api/community$path',
    queryParameters: query,
  );

  Uri _opsUri(String path, [Map<String, String>? query]) => Uri(
    scheme: 'http',
    host: host,
    port: opsPort,
    path: '/api$path',
    queryParameters: query,
  );

  Future<dynamic> _getJson(Uri uri) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(
        const Duration(seconds: 5),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('HTTP ${response.statusCode}', uri: uri);
      }
      final body = await response.transform(utf8.decoder).join();
      return jsonDecode(body);
    } finally {
      client.close(force: true);
    }
  }

  /// Checks both backends and returns a concise health summary.
  Future<({bool communityOk, bool opsOk, String summary})> probeHealth() async {
    bool communityOk = false;
    bool opsOk = false;
    try {
      final data = await _getJson(_communityUri('/channels'));
      communityOk = data is List && data.isNotEmpty;
    } catch (_) {
      communityOk = false;
    }
    try {
      final data = await _getJson(
        _opsUri('/management/report', {'period': 'MONTH'}),
      );
      opsOk = data is Map;
    } catch (_) {
      opsOk = false;
    }
    final summary = switch ((communityOk, opsOk)) {
      (true, true) => '双后端在线（$host:$communityPort + $opsPort）',
      (true, false) => '仅社区后端在线（$host:$communityPort），运营数据自动回退本地演示集',
      (false, true) => '仅运营后端在线（$host:$opsPort），社区流自动回退本地演示集',
      (false, false) => '无法连接 $host（$communityPort/$opsPort），已自动回退离线全模拟模式',
    };
    return (communityOk: communityOk, opsOk: opsOk, summary: summary);
  }

  Future<List<CommunityPost>> fetchFeed({
    String channelKey = 'recommended',
  }) async {
    final raw = await _getJson(
      _communityUri('/feed', {'channel': channelKey, 'limit': '24'}),
    );
    if (raw is! Map<String, dynamic>) return const [];
    final items = raw['items'];
    if (items is! List) return const [];
    return items.whereType<Map<String, dynamic>>().map(_parsePost).toList();
  }

  CommunityPost _parsePost(Map<String, dynamic> j) {
    final typeStr = (j['type'] as String? ?? 'ARTICLE').toUpperCase();
    final type = typeStr == 'VIDEO' ? PostType.video : PostType.article;
    final id = (j['id'] as num?)?.toInt() ?? 0;
    final imgs = j['imageUrls'] as List<dynamic>?;
    final layout = type == PostType.video
        ? PostCardLayout.videoLarge
        : (imgs != null && imgs.length >= 3)
        ? PostCardLayout.threeImages
        : ((j['coverUrl'] as String?)?.isNotEmpty ?? false)
        ? PostCardLayout.sideThumb
        : PostCardLayout.textOnly;
    final body = (j['body'] as String? ?? '').trim();
    final summary = body.length > 96 ? '${body.substring(0, 96)}…' : body;
    return CommunityPost(
      id: id,
      accountId: (j['accountId'] as num?)?.toInt() ?? 1,
      author: (j['author'] as String?)?.trim().isNotEmpty == true
          ? j['author'] as String
          : '稼先专栏作者',
      authorRole: '${j['channelLabel'] ?? '社区'} · 专栏作者',
      channelKey: (j['channelKey'] as String?) ?? 'recommended',
      channelLabel: (j['channelLabel'] as String?) ?? '推荐',
      type: type,
      layout: layout,
      title: (j['title'] as String?) ?? '未命名内容',
      summary: summary.isEmpty ? '点击查看全文详情与一线技术讨论。' : summary,
      body: body.isEmpty ? '（实时后端正文）' : body,
      publishedAt: _formatIsoDate(j['publishedAt'] as String?),
      likes: 80 + (id * 17) % 340,
      replies: (j['replies'] as num?)?.toInt() ?? 12,
      views: 1800 + (id * 193) % 9800,
      durationSeconds: (j['durationSeconds'] as num?)?.toInt(),
      tags: [(j['channelLabel'] as String?) ?? '精选', '实时后端'],
      accentIndex: id.abs() % 6,
      featuredOrder: (j['featuredOrder'] as num?)?.toInt() ?? 0,
    );
  }

  String _formatIsoDate(String? raw) {
    if (raw == null || raw.isEmpty) return '近期';
    return raw.length >= 10 ? raw.substring(0, 10) : raw;
  }
}
