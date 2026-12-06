import 'dart:convert';
import 'dart:io';

import 'xiaojia_models.dart';

/// OpenAI-compatible LLM client supporting DeepSeek, MiniMax, Qwen, and Kimi.
/// Uses `dart:io` [HttpClient] with zero external package dependencies.
class XiaoJiaLlmClient {
  const XiaoJiaLlmClient();

  Future<({bool ok, String content, String error})> chatCompletion({
    required LlmProviderSpec provider,
    required String model,
    required String apiKey,
    required String systemPrompt,
    required String userPrompt,
    required String contextDigest,
  }) async {
    final trimmedKey = apiKey.trim();
    if (provider.id == LlmProviderId.offline || trimmedKey.isEmpty) {
      return (ok: false, content: '', error: '未配置 API Key');
    }
    final endpoint = provider.baseUrl.endsWith('/')
        ? '${provider.baseUrl}chat/completions'
        : '${provider.baseUrl}/chat/completions';
    final uri = Uri.parse(endpoint);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.postUrl(uri);
      request.headers
        ..set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8')
        ..set(HttpHeaders.authorizationHeader, 'Bearer $trimmedKey');

      final body = jsonEncode({
        'model': model,
        'temperature': 0.4,
        'max_tokens': 900,
        'messages': [
          {
            'role': 'system',
            'content': '$systemPrompt\n\n【当前稼先实时上下文】\n$contextDigest',
          },
          {'role': 'user', 'content': userPrompt},
        ],
      });
      request.add(utf8.encode(body));

      final response = await request.close().timeout(
        const Duration(seconds: 25),
      );
      final raw = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return (
          ok: false,
          content: '',
          error: '${provider.displayName} HTTP ${response.statusCode}',
        );
      }
      final parsed = jsonDecode(raw) as Map<String, dynamic>;
      final choices = parsed['choices'] as List<dynamic>?;
      final first = choices != null && choices.isNotEmpty
          ? choices.first as Map<String, dynamic>
          : null;
      final message = first?['message'] as Map<String, dynamic>?;
      final text = (message?['content'] as String? ?? '').trim();
      if (text.isEmpty) {
        return (ok: false, content: '', error: '模型返回为空');
      }
      return (ok: true, content: text, error: '');
    } catch (e) {
      return (ok: false, content: '', error: '${provider.displayName} 连接失败：$e');
    } finally {
      client.close(force: true);
    }
  }
}
