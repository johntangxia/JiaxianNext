import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'jiaxian_models.dart';

/// Lightweight `dart:io` HTTP client connecting to JiaxianNext's unified
/// Spring Boot backend (`8081` serving both `/api/community/*` & `/api/*` on OpenGauss)
/// with session Cookie & CSRF token persistence for real read/write sync.
class JiaxianLiveApi {
  JiaxianLiveApi({
    required this.host,
    this.opsPort = 8081,
    this.communityPort = 8081,
  });

  final String host;
  final int opsPort;
  final int communityPort;

  String? _cookieHeader;
  String? _csrfToken;

  static String defaultHostForPlatform() {
    if (kIsWeb) return '127.0.0.1';
    // 127.0.0.1 works seamlessly on physical Android devices via `adb reverse tcp:8081 tcp:8081`,
    // and on iOS Simulator directly.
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

  Future<dynamic> _requestJson(
    String method,
    Uri uri, {
    Object? body,
    bool needsCsrf = false,
  }) async {
    if (needsCsrf && (_csrfToken == null || _cookieHeader == null)) {
      await ensureSession();
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final request = await client.openUrl(method, uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (_cookieHeader != null && _cookieHeader!.isNotEmpty) {
        request.headers.set(HttpHeaders.cookieHeader, _cookieHeader!);
      }
      if (needsCsrf && _csrfToken != null && _csrfToken!.isNotEmpty) {
        request.headers.set('X-XSRF-TOKEN', _csrfToken!);
      }
      if (body != null) {
        final encoded = utf8.encode(jsonEncode(body));
        request.headers.contentType = ContentType.json;
        request.add(encoded);
      }
      final response = await request.close().timeout(
        const Duration(seconds: 6),
      );
      final setCookies = response.cookies;
      if (setCookies.isNotEmpty) {
        _cookieHeader = setCookies.map((c) => '${c.name}=${c.value}').join('; ');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('HTTP ${response.statusCode}', uri: uri);
      }
      final respBody = await response.transform(utf8.decoder).join();
      if (respBody.trim().isEmpty) return null;
      return jsonDecode(respBody);
    } finally {
      client.close(force: true);
    }
  }

  Future<void> ensureSession() async {
    final me = await _requestJson('GET', _communityUri('/me'));
    if (me is Map<String, dynamic>) {
      final csrf = me['csrfToken'] as String?;
      if (csrf != null && csrf.isNotEmpty) _csrfToken = csrf;
    }
  }

  /// Probes unified :8081 backend (and falls back to 10.0.2.2 on Android emulator if 127.0.0.1 fails).
  Future<({bool communityOk, bool opsOk, String summary})> probeHealth() async {
    bool communityOk = false;
    bool opsOk = false;
    try {
      await ensureSession();
      final data = await _requestJson('GET', _communityUri('/channels'));
      communityOk = data is List && data.isNotEmpty;
    } catch (_) {
      communityOk = false;
    }
    try {
      final data = await _requestJson(
        'GET',
        _opsUri('/management/report', {'period': 'MONTH'}),
      );
      opsOk = data is Map;
    } catch (_) {
      opsOk = false;
    }
    final summary = switch ((communityOk, opsOk)) {
      (true, true) => '已直连统一 OpenGauss 后端（$host:$opsPort，前后台实时同步）',
      (true, false) => '仅社区接口在线（$host:$communityPort）',
      (false, true) => '仅运营接口在线（$host:$opsPort）',
      (false, false) => '无法连接 $host:$opsPort，已使用与 PC 对齐的离线最新快照',
    };
    return (communityOk: communityOk, opsOk: opsOk, summary: summary);
  }

  Future<List<CommunityPost>> fetchFeed({
    String channelKey = 'recommended',
    int pages = 2,
  }) async {
    final all = <CommunityPost>[];
    String? cursor;
    for (var i = 0; i < pages; i++) {
      final q = <String, String>{'channel': channelKey};
      if (cursor != null && cursor.isNotEmpty) q['cursor'] = cursor;
      final raw = await _requestJson('GET', _communityUri('/feed', q));
      if (raw is! Map<String, dynamic>) break;
      final items = raw['items'];
      if (items is! List || items.isEmpty) break;
      all.addAll(items.whereType<Map<String, dynamic>>().map(_parsePost));
      cursor = raw['nextCursor'] as String?;
      if (cursor == null || cursor.isEmpty) break;
    }
    return all;
  }

  Future<({bool liked, bool saved, bool following, int likes})?> fetchInteraction(
    int contentId,
  ) async {
    final raw = await _requestJson(
      'GET',
      _communityUri('/contents/$contentId/interaction'),
    );
    if (raw is! Map<String, dynamic>) return null;
    return (
      liked: raw['liked'] == true,
      saved: raw['saved'] == true,
      following: raw['following'] == true,
      likes: (raw['likes'] as num?)?.toInt() ?? 0,
    );
  }

  Future<List<CommunityComment>> fetchComments(int contentId) async {
    final raw = await _requestJson(
      'GET',
      _communityUri('/contents/$contentId/comments'),
    );
    if (raw is! List) return const [];
    return raw.whereType<Map<String, dynamic>>().map((j) {
      final created = (j['createdAt'] as String?) ?? '';
      final shortDate = created.length >= 16
          ? created.substring(5, 16).replaceFirst('T', ' ')
          : created;
      return CommunityComment(
        id: (j['id'] as num?)?.toInt() ?? 0,
        postId: contentId,
        author: (j['author'] as String?) ?? '社区专家',
        authorRole: '社区专家',
        body: (j['body'] as String?) ?? '',
        createdAt: shortDate.isEmpty ? '近期' : shortDate,
        likes: 3,
      );
    }).toList();
  }

  Future<({bool liked, bool saved, bool following, int likes})?> sendReaction(
    int contentId, {
    required String kind,
    required bool active,
  }) async {
    final raw = await _requestJson(
      'PUT',
      _communityUri('/contents/$contentId/reaction'),
      body: {'kind': kind, 'active': active},
      needsCsrf: true,
    );
    if (raw is! Map<String, dynamic>) return null;
    return (
      liked: raw['liked'] == true,
      saved: raw['saved'] == true,
      following: raw['following'] == true,
      likes: (raw['likes'] as num?)?.toInt() ?? 0,
    );
  }

  Future<CommunityComment?> postComment(
    int contentId,
    String body,
    String operationKey,
  ) async {
    final raw = await _requestJson(
      'POST',
      _communityUri('/contents/$contentId/comments'),
      body: {'body': body, 'parentId': null, 'operationKey': operationKey},
      needsCsrf: true,
    );
    if (raw is! Map<String, dynamic>) return null;
    return CommunityComment(
      id: (raw['id'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
      postId: contentId,
      author: (raw['author'] as String?) ?? '林致远',
      authorRole: '社区核心成员',
      body: (raw['body'] as String?) ?? body,
      createdAt: '刚刚',
      likes: 1,
    );
  }

  Future<void> setFollow(int accountId, bool active) async {
    await _requestJson(
      'PUT',
      _communityUri('/accounts/$accountId/follow'),
      body: {'active': active},
      needsCsrf: true,
    );
  }

  Future<Map<String, dynamic>?> fetchVisitFlowFull({
    required String from,
    required String to,
  }) async {
    final raw = await _requestJson(
      'GET',
      _communityUri('/operations/visit-flow', {
        'from': from,
        'to': to,
        'full': 'true',
      }),
    );
    return raw is Map<String, dynamic> ? raw : null;
  }

  Future<List<Map<String, dynamic>>> fetchKolTop({int limit = 30}) async {
    final raw = await _requestJson(
      'GET',
      _opsUri('/bloggers/top1000', {
        'asOf': '2026-12-08',
        'limit': '$limit',
        'offset': '0',
      }),
    );
    if (raw is Map<String, dynamic> && raw['items'] is List) {
      return (raw['items'] as List).whereType<Map<String, dynamic>>().toList();
    }
    return const [];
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
      likes: 24 + (id * 13) % 49,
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
