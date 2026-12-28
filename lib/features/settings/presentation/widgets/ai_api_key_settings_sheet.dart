import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/settings/domain/models/ai_api_key_storage.dart';

class AiApiKeySettingsSheet extends StatefulWidget {
  const AiApiKeySettingsSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const AiApiKeySettingsSheet(),
      );

  @override
  State<AiApiKeySettingsSheet> createState() => _AiApiKeySettingsSheetState();
}

class _AiApiKeySettingsSheetState extends State<AiApiKeySettingsSheet> {
  final _labelCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();
  List<AiApiKeyEntry> _entries = [];
  String? _activeId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final list = await AiApiKeyStorage.loadHistory();
    final active = await AiApiKeyStorage.getActiveId();
    if (!mounted) return;
    setState(() {
      _entries = list;
      _activeId = active ?? (list.isNotEmpty ? list.first.id : null);
      _isLoading = false;
    });
  }

  Future<void> _addKey() async {
    final key = _keyCtrl.text.trim();
    if (key.isEmpty) {
      AppToast.showWarning(context, 'Masukkan Gemini API Key terlebih dahulu');
      return;
    }
    final label = _labelCtrl.text.trim().isEmpty ? 'Gemini Key #${_entries.length + 1}' : _labelCtrl.text.trim();
    final entry = AiApiKeyEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      label: label,
      apiKey: key,
      createdAt: DateTime.now(),
    );
    final updated = [entry, ..._entries];
    await AiApiKeyStorage.saveHistory(updated, activeId: entry.id);
    _labelCtrl.clear();
    _keyCtrl.clear();
    if (!mounted) return;
    setState(() {
      _entries = updated;
      _activeId = entry.id;
    });
    AppToast.showSuccess(context, 'API Key "$label" disimpan & diaktifkan');
  }

  Future<void> _setActive(AiApiKeyEntry entry) async {
    if (entry.isExpired) return;
    await AiApiKeyStorage.saveHistory(_entries, activeId: entry.id);
    if (!mounted) return;
    setState(() => _activeId = entry.id);
    AppToast.showSuccess(context, '"${entry.label}" diaktifkan');
  }

  Future<void> _toggleExpired(AiApiKeyEntry entry) async {
    final updated = _entries.map((e) => e.id == entry.id ? e.copyWith(isExpired: !e.isExpired) : e).toList();
    await AiApiKeyStorage.saveHistory(updated, activeId: _activeId);
    if (!mounted) return;
    setState(() => _entries = updated);
  }

  Future<void> _deleteEntry(AiApiKeyEntry entry) async {
    final updated = _entries.where((e) => e.id != entry.id).toList();
    final nextActive = (_activeId == entry.id) ? (updated.where((e) => !e.isExpired).firstOrNull?.id) : _activeId;
    await AiApiKeyStorage.saveHistory(updated, activeId: nextActive);
    if (!mounted) return;
    setState(() {
      _entries = updated;
      _activeId = nextActive;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            const Row(
              children: [
                Icon(Icons.key_rounded, size: 20, color: AppColors.primary),
                SizedBox(width: 8),
                Text('API Key AI (OCR Struk)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 4),
            const Text('Simpan Gemini API Key sekali pakai, atau ganti kapan saja jika limit/expired.', style: TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
            const SizedBox(height: 12),
            TextField(
              controller: _labelCtrl,
              style: const TextStyle(fontSize: 12.5),
              decoration: const InputDecoration(labelText: 'Nama / Label (Opsional)', hintText: 'Misal: Gemini Utama', isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _keyCtrl,
                    style: const TextStyle(fontSize: 12.5),
                    decoration: const InputDecoration(labelText: 'Gemini API Key *', hintText: 'AIzaSy...', isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 40,
                  child: ElevatedButton(
                    onPressed: _addKey,
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text('RIWAYAT API KEY', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.7, color: AppColors.textMuted)),
            const SizedBox(height: 6),
            Flexible(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _entries.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Text('Belum ada API Key tersimpan.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: _entries.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 6),
                          itemBuilder: (_, i) => _buildEntryTile(_entries[i]),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEntryTile(AiApiKeyEntry e) {
    final isActive = e.id == _activeId && !e.isExpired;
    return InkWell(
      onTap: () => _setActive(e),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary.withValues(alpha: 0.08) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isActive ? AppColors.primary : const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Icon(isActive ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 18, color: isActive ? AppColors.primary : AppColors.textMuted),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(e.label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
                      if (e.isExpired) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(4)),
                          child: const Text('Expired', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Color(0xFFDC2626))),
                        ),
                      ],
                    ],
                  ),
                  Text('${e.maskedKey} • ${DateFormat('dd MMM yyyy').format(e.createdAt)}', style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
                ],
              ),
            ),
            IconButton(
              icon: Icon(e.isExpired ? Icons.refresh_rounded : Icons.block_rounded, size: 17, color: AppColors.textSecondary),
              tooltip: e.isExpired ? 'Aktifkan kembali' : 'Tandai Expired',
              onPressed: () => _toggleExpired(e),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, size: 17, color: AppColors.error),
              onPressed: () => _deleteEntry(e),
            ),
          ],
        ),
      ),
    );
  }
}
