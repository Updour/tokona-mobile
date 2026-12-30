import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokona/features/ai_copilot/presentation/widgets/ai_copilot_bubble_card.dart';

class AiCopilotHistoryStore {
  AiCopilotHistoryStore._();

  static const _key = 'ai_copilot_history_v1';
  static const _maxItems = 40;

  static Future<List<CopilotMsg>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => CopilotMsg(
                isUser: (e as Map<String, dynamic>)['u'] == true,
                text: (e['t'] ?? '').toString(),
              ))
          .where((m) => m.text.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(List<CopilotMsg> messages) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final slice = messages.length > _maxItems ? messages.sublist(messages.length - _maxItems) : messages;
      final data = slice.map((m) => {'u': m.isUser, 't': m.text}).toList();
      await prefs.setString(_key, jsonEncode(data));
    } catch (_) {}
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
