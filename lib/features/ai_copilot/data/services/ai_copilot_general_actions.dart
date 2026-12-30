import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/features/settings/domain/models/ai_api_key_storage.dart';

class CopilotGeneralAction {
  final String kind; // 'set_api_key' | 'rename_store' | 'set_margin' | 'set_tax'
  final String title;
  final String preview;
  final String stringValue;
  final double numberValue;

  const CopilotGeneralAction({
    required this.kind,
    required this.title,
    required this.preview,
    this.stringValue = '',
    this.numberValue = 0,
  });
}

class AiCopilotGeneralActions {
  AiCopilotGeneralActions._();

  static CopilotGeneralAction? parse(String input) {
    final text = input.trim();
    final lower = text.toLowerCase();

    if ((lower.contains('api key') || lower.contains('api ') || lower.contains('kunci ai')) &&
        (lower.contains('hapus') && lower.contains('lama'))) {
      return const CopilotGeneralAction(
        kind: 'clean_old_keys',
        title: 'Hapus API Key Lama',
        preview: 'Hanya menyisakan 1 kunci yang sedang aktif saat ini.',
      );
    }

    if ((lower.contains('api key') || lower.contains('api ') || lower.contains('kunci ai')) &&
        (lower.contains('tambah') || lower.contains('simpan') || lower.contains('ganti') || lower.contains('replace') || lower.contains('set') || lower.contains('pakai'))) {
      final keyMatch = RegExp(r'(AIza[0-9A-Za-z\-_]{12,}|[A-Za-z0-9\-_\.]{24,})').firstMatch(text);
      if (keyMatch != null) {
        final key = keyMatch.group(1)!;
        final isReplace = lower.contains('ganti') || lower.contains('replace');
        final masked = key.length > 8 ? '${key.substring(0, 4)}••••${key.substring(key.length - 4)}' : '••••';
        return CopilotGeneralAction(
          kind: isReplace ? 'replace_api_key' : 'set_api_key',
          title: isReplace ? 'Ganti API Key Aktif' : 'Tambah API Key Baru',
          preview: 'Kunci: $masked (${isReplace ? 'ganti yang lama' : 'ditambah & diaktifkan'})',
          stringValue: key,
        );
      }
    }

    final renameMatch = RegExp(r'(?:ganti|ubah|set)\s+nama\s+(?:toko|profil|profile|tokoku|profilku)\s+(?:jadi|ke|menjadi)\s+(.+)', caseSensitive: false).firstMatch(text);
    if (renameMatch != null) {
      final newName = renameMatch.group(1)!.trim();
      if (newName.isNotEmpty) {
        return CopilotGeneralAction(
          kind: 'rename_store',
          title: 'Ubah Nama Toko',
          preview: 'Nama baru: "$newName"',
          stringValue: newName,
        );
      }
    }

    final marginMatch = RegExp(r'(?:set|ubah|ganti|target)\s+margin\s+(\d+(?:[.,]\d+)?)\s*%?', caseSensitive: false).firstMatch(text);
    if (marginMatch != null) {
      final val = double.tryParse((marginMatch.group(1) ?? '').replaceAll(',', '.'));
      if (val != null && val >= 0 && val <= 90) {
        return CopilotGeneralAction(
          kind: 'set_margin',
          title: 'Set Target Margin',
          preview: 'Target margin produk diubah menjadi ${val.toStringAsFixed(val == val.roundToDouble() ? 0 : 1)}%',
          numberValue: val,
        );
      }
    }

    final taxMatch = RegExp(r'(?:set|ubah|ganti)\s+(?:pajak|pph)\s+(\d+(?:[.,]\d+)?)\s*%?', caseSensitive: false).firstMatch(text);
    if (taxMatch != null) {
      final val = double.tryParse((taxMatch.group(1) ?? '').replaceAll(',', '.'));
      if (val != null && val >= 0 && val <= 50) {
        return CopilotGeneralAction(
          kind: 'set_tax',
          title: 'Set Tarif Pajak UMKM',
          preview: 'Tarif pajak diubah menjadi ${val.toStringAsFixed(val == val.roundToDouble() ? 0 : 1)}%',
          numberValue: val,
        );
      }
    }

    return null;
  }

  static Future<String> executeApiKey(String apiKey, {bool replace = false}) async {
    final entries = await AiApiKeyStorage.loadHistory();
    final existingIdx = entries.indexWhere((e) => e.apiKey == apiKey);
    if (existingIdx >= 0 && !replace) {
      await AiApiKeyStorage.saveHistory(entries, activeId: entries[existingIdx].id);
      return 'Kunci sudah ada di daftar dan langsung diaktifkan kembali.';
    }
    final id = 'key-${DateTime.now().millisecondsSinceEpoch}';
    if (replace) {
      final activeId = await AiApiKeyStorage.getActiveId();
      entries.removeWhere((e) => e.id == activeId);
    }
    entries.insert(0, AiApiKeyEntry(id: id, label: 'Kunci Asisten #${entries.length + 1}', apiKey: apiKey, createdAt: DateTime.now()));
    await AiApiKeyStorage.saveHistory(entries, activeId: id);
    return replace ? 'API Key lama diganti & kunci baru diaktifkan.' : 'API Key ditambahkan & langsung diaktifkan.';
  }

  static Future<String> executeCleanOldKeys() async {
    final entries = await AiApiKeyStorage.loadHistory();
    final activeId = await AiApiKeyStorage.getActiveId();
    if (entries.length <= 1) return 'Tidak ada kunci lama yang perlu dihapus.';
    final kept = entries.where((e) => e.id == activeId).toList();
    if (kept.isEmpty) kept.add(entries.first);
    await AiApiKeyStorage.saveHistory(kept, activeId: kept.first.id);
    return 'API Key lama berhasil dihapus. Tersisa 1 kunci aktif.';
  }

  static Future<String> executeRenameStore({required String storeId, required String newName}) async {
    final db = await AppDatabase.instance.database;
    await db.update(DatabaseTables.stores, {'name': newName}, where: 'id = ?', whereArgs: [storeId]);
    return 'Nama toko berhasil diubah menjadi "$newName". Muat ulang halaman untuk melihat perubahan di header.';
  }
}
