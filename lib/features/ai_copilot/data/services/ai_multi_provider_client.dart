import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:tokona/features/settings/domain/models/ai_api_key_storage.dart';

class AiMultiProviderResult {
  final String? text;
  final String? error;
  final String? providerUsed;
  final bool hasKeys;

  const AiMultiProviderResult({this.text, this.error, this.providerUsed, this.hasKeys = true});
}

class AiMultiProviderClient {
  AiMultiProviderClient._();

  static const _geminiModels = ['gemini-3.5-flash-lite', 'gemini-3.6-flash', 'gemini-3.7-flash', 'gemini-3.8-flash'];

  static Future<AiMultiProviderResult> generateText({
    required String prompt,
    int maxTokens = 1024,
    double temperature = 0.3,
    Duration timeout = const Duration(seconds: 12),
  }) async {
    final keys = await AiApiKeyStorage.loadOrderedActiveKeys();
    if (keys.isEmpty) return const AiMultiProviderResult(hasKeys: false, error: 'API Key AI belum diatur.');

    String? lastError;
    for (final entry in keys) {
      final res = await _callEntry(entry, prompt, maxTokens, temperature, timeout);
      if (res.text != null && res.text!.isNotEmpty) return res;
      lastError = res.error ?? lastError;
    }
    return AiMultiProviderResult(error: lastError ?? 'Semua layanan AI sedang sibuk.');
  }

  static Future<AiMultiProviderResult> testEntry(AiApiKeyEntry entry) =>
      _callEntry(entry, 'Jawab singkat: OK', 16, 0.0, const Duration(seconds: 10));

  static Future<AiMultiProviderResult> _callEntry(
    AiApiKeyEntry entry,
    String prompt,
    int maxTokens,
    double temperature,
    Duration timeout,
  ) {
    final provider = entry.resolvedProvider;
    final key = entry.apiKey.trim();
    return switch (provider) {
      'groq' => _callOpenAiCompat('https://api.groq.com/openai/v1/chat/completions', 'llama-3.3-70b-versatile', key, prompt, maxTokens, temperature, timeout, 'Groq'),
      'openrouter' => _callOpenAiCompat('https://openrouter.ai/api/v1/chat/completions', 'deepseek/deepseek-chat-v3-0324:free', key, prompt, maxTokens, temperature, timeout, 'OpenRouter'),
      'deepseek' => _callOpenAiCompat('https://api.deepseek.com/chat/completions', 'deepseek-chat', key, prompt, maxTokens, temperature, timeout, 'DeepSeek'),
      'openai' => _callOpenAiCompat('https://api.openai.com/v1/chat/completions', 'gpt-4o-mini', key, prompt, maxTokens, temperature, timeout, 'OpenAI'),
      'claude' => _callClaude(key, prompt, maxTokens, temperature, timeout),
      _ => _callGemini(key, prompt, maxTokens, temperature, timeout),
    };
  }

  static Future<AiMultiProviderResult> _callGemini(String apiKey, String prompt, int maxTokens, double temp, Duration timeout) async {
    final payload = {
      'contents': [
        {'parts': [{'text': prompt}]}
      ],
      'generationConfig': {'temperature': temp, 'maxOutputTokens': maxTokens},
    };
    String? lastErr;
    for (final m in _geminiModels) {
      try {
        final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent');
        debugPrint('[AsistenAI] POST Gemini model=$m');
        final res = await http.post(uri, headers: {'Content-Type': 'application/json', 'X-goog-api-key': apiKey}, body: jsonEncode(payload)).timeout(timeout);
        if (res.statusCode == 200) {
          final body = jsonDecode(res.body) as Map<String, dynamic>;
          final txt = body['candidates']?[0]?['content']?['parts']?[0]?['text']?.toString().trim();
          if (txt != null && txt.isNotEmpty) return AiMultiProviderResult(text: txt, providerUsed: 'Gemini');
        }
        final err = _extractErr(res.body);
        lastErr = 'Gemini (HTTP ${res.statusCode}): $err';
        if (res.statusCode == 400 || res.statusCode == 401 || res.statusCode == 403) break;
      } catch (e) {
        lastErr = _friendlyError('Gemini', e);
        if (_isOfflineErr(e)) break;
      }
    }
    return AiMultiProviderResult(error: lastErr);
  }

  static Future<AiMultiProviderResult> _callOpenAiCompat(
    String url,
    String model,
    String apiKey,
    String prompt,
    int maxTokens,
    double temp,
    Duration timeout,
    String label,
  ) async {
    try {
      debugPrint('[AsistenAI] POST $label model=$model');
      final res = await http
          .post(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $apiKey'},
            body: jsonEncode({
              'model': model,
              'messages': [{'role': 'user', 'content': prompt}],
              'temperature': temp,
              'max_tokens': maxTokens,
            }),
          )
          .timeout(timeout);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final txt = body['choices']?[0]?['message']?['content']?.toString().trim();
        if (txt != null && txt.isNotEmpty) return AiMultiProviderResult(text: txt, providerUsed: label);
      }
      return AiMultiProviderResult(error: '$label (HTTP ${res.statusCode}): ${_extractErr(res.body)}');
    } catch (e) {
      return AiMultiProviderResult(error: _friendlyError(label, e));
    }
  }

  static Future<AiMultiProviderResult> _callClaude(String apiKey, String prompt, int maxTokens, double temp, Duration timeout) async {
    try {
      debugPrint('[AsistenAI] POST Claude');
      final res = await http
          .post(
            Uri.parse('https://api.anthropic.com/v1/messages'),
            headers: {
              'Content-Type': 'application/json',
              'x-api-key': apiKey,
              'anthropic-version': '2023-06-01',
            },
            body: jsonEncode({
              'model': 'claude-3-5-haiku-latest',
              'max_tokens': maxTokens,
              'temperature': temp,
              'messages': [{'role': 'user', 'content': prompt}],
            }),
          )
          .timeout(timeout);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final txt = body['content']?[0]?['text']?.toString().trim();
        if (txt != null && txt.isNotEmpty) return AiMultiProviderResult(text: txt, providerUsed: 'Claude');
      }
      return AiMultiProviderResult(error: 'Claude (HTTP ${res.statusCode}): ${_extractErr(res.body)}');
    } catch (e) {
      return AiMultiProviderResult(error: _friendlyError('Claude', e));
    }
  }

  static bool _isOfflineErr(Object e) {
    final s = e.toString().toLowerCase();
    return s.contains('socketexception') || s.contains('failed host lookup') || s.contains('network is unreachable');
  }

  static String _friendlyError(String label, Object e) {
    debugPrint('[AsistenAI] $label error: $e');
    if (_isOfflineErr(e)) {
      return 'Koneksi internet tidak tersedia. Periksa Wi-Fi atau data seluler Anda, lalu coba lagi.';
    }
    if (e.toString().contains('TimeoutException')) {
      return '$label sedang lambat atau sibuk. Silakan coba beberapa saat lagi.';
    }
    return '$label sedang bermasalah. Silakan coba lagi.';
  }

  static String _extractErr(String body) {
    try {
      final decoded = jsonDecode(body);
      return (decoded['error']?['message'] ?? decoded['message'] ?? body).toString();
    } catch (_) {
      return body;
    }
  }
}
