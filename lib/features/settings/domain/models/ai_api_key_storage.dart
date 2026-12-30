import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AiApiKeyEntry {
  final String id;
  final String label;
  final String apiKey;
  final String provider;
  final DateTime createdAt;
  final bool isExpired;

  const AiApiKeyEntry({
    required this.id,
    required this.label,
    required this.apiKey,
    this.provider = 'auto',
    required this.createdAt,
    this.isExpired = false,
  });

  String get resolvedProvider => AiApiKeyStorage.detectProvider(apiKey, explicit: provider, labelHint: label);

  String get providerDisplayName => switch (resolvedProvider) {
        'groq' => 'Groq',
        'openrouter' => 'OpenRouter',
        'deepseek' => 'DeepSeek',
        'claude' => 'Claude',
        'openai' => 'OpenAI',
        _ => 'Gemini',
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'apiKey': apiKey,
        'provider': provider,
        'createdAt': createdAt.toIso8601String(),
        'isExpired': isExpired,
      };

  factory AiApiKeyEntry.fromJson(Map<String, dynamic> json) => AiApiKeyEntry(
        id: json['id'] as String,
        label: (json['label'] as String?) ?? 'AI Key',
        apiKey: json['apiKey'] as String,
        provider: (json['provider'] as String?) ?? 'auto',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        isExpired: json['isExpired'] as bool? ?? false,
      );

  AiApiKeyEntry copyWith({bool? isExpired, String? provider}) => AiApiKeyEntry(
        id: id,
        label: label,
        apiKey: apiKey,
        provider: provider ?? this.provider,
        createdAt: createdAt,
        isExpired: isExpired ?? this.isExpired,
      );

  String get maskedKey {
    if (apiKey.length <= 10) return '••••••';
    return '${apiKey.substring(0, 6)}••••••${apiKey.substring(apiKey.length - 4)}';
  }
}

class AiApiKeyStorage {
  static const _historyKey = 'gemini_api_keys_history';
  static const _activeIdKey = 'gemini_active_api_key_id';
  static const _legacyKey = 'gemini_api_key';

  static String detectProvider(String apiKey, {String? explicit, String? labelHint}) {
    if (explicit != null && explicit.isNotEmpty && explicit != 'auto') return explicit;
    final k = apiKey.trim();
    if (k.startsWith('gsk_')) return 'groq';
    if (k.startsWith('sk-or-')) return 'openrouter';
    if (k.startsWith('sk-ant-')) return 'claude';
    if (k.startsWith('AIza') || k.startsWith('AQ.')) return 'gemini';
    final hint = (labelHint ?? '').toLowerCase();
    if (hint.contains('deepseek')) return 'deepseek';
    if (hint.contains('groq')) return 'groq';
    if (hint.contains('openrouter')) return 'openrouter';
    if (hint.contains('claude')) return 'claude';
    if (hint.contains('openai')) return 'openai';
    if (k.startsWith('sk-')) return 'openai';
    return 'gemini';
  }

  static Future<List<AiApiKeyEntry>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw != null && raw.isNotEmpty) {
      return (jsonDecode(raw) as List).map((e) => AiApiKeyEntry.fromJson(e as Map<String, dynamic>)).toList();
    }
    final legacy = prefs.getString(_legacyKey)?.trim();
    if (legacy != null && legacy.isNotEmpty) {
      final entry = AiApiKeyEntry(id: 'legacy_1', label: 'API Key Tersimpan', apiKey: legacy, createdAt: DateTime.now());
      await saveHistory([entry], activeId: entry.id);
      return [entry];
    }
    return [];
  }

  static Future<void> saveHistory(List<AiApiKeyEntry> entries, {String? activeId}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyKey, jsonEncode(entries.map((e) => e.toJson()).toList()));
    if (activeId != null) {
      await prefs.setString(_activeIdKey, activeId);
      final active = entries.where((e) => e.id == activeId && !e.isExpired).firstOrNull;
      if (active != null) await prefs.setString(_legacyKey, active.apiKey);
    }
  }

  static Future<String?> getActiveId() async => (await SharedPreferences.getInstance()).getString(_activeIdKey);

  static Future<String?> getActiveKey() async {
    final ordered = await loadOrderedActiveKeys();
    return ordered.isNotEmpty ? ordered.first.apiKey : null;
  }

  static Future<String?> getActiveApiKey() => getActiveKey();

  static Future<List<AiApiKeyEntry>> loadOrderedActiveKeys() async {
    final entries = await loadHistory();
    final activeId = await getActiveId();
    final valid = entries.where((e) => !e.isExpired && e.apiKey.trim().isNotEmpty).toList();
    if (valid.isEmpty) {
      final legacy = (await SharedPreferences.getInstance()).getString(_legacyKey)?.trim();
      if (legacy != null && legacy.isNotEmpty) {
        return [AiApiKeyEntry(id: 'legacy', label: 'Key', apiKey: legacy, createdAt: DateTime.now())];
      }
      return const [];
    }
    valid.sort((a, b) => a.id == activeId ? -1 : (b.id == activeId ? 1 : 0));
    return valid;
  }
}
