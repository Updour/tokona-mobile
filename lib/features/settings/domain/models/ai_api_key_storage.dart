import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AiApiKeyEntry {
  final String id;
  final String label;
  final String apiKey;
  final DateTime createdAt;
  final bool isExpired;

  const AiApiKeyEntry({
    required this.id,
    required this.label,
    required this.apiKey,
    required this.createdAt,
    this.isExpired = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'apiKey': apiKey,
        'createdAt': createdAt.toIso8601String(),
        'isExpired': isExpired,
      };

  factory AiApiKeyEntry.fromJson(Map<String, dynamic> json) => AiApiKeyEntry(
        id: json['id'] as String,
        label: (json['label'] as String?) ?? 'Gemini Key',
        apiKey: json['apiKey'] as String,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        isExpired: json['isExpired'] as bool? ?? false,
      );

  AiApiKeyEntry copyWith({bool? isExpired}) => AiApiKeyEntry(
        id: id,
        label: label,
        apiKey: apiKey,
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

  static Future<String?> getActiveApiKey() async {
    final entries = await loadHistory();
    final activeId = await getActiveId();
    final active = entries.where((e) => e.id == activeId && !e.isExpired).firstOrNull ??
        entries.where((e) => !e.isExpired).firstOrNull;
    if (active != null) return active.apiKey;
    return (await SharedPreferences.getInstance()).getString(_legacyKey)?.trim();
  }
}
