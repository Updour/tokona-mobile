import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/ai_copilot/data/services/ai_multi_provider_client.dart';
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
  String? _testingId;
  String _selectedProvider = 'auto';
  bool _isLoading = true;
  bool _obscureKey = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() { _labelCtrl.dispose(); _keyCtrl.dispose(); super.dispose(); }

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
      AppToast.showWarning(context, 'Masukkan API Key terlebih dahulu');
      return;
    }
    final prov = AiApiKeyStorage.detectProvider(key, explicit: _selectedProvider, labelHint: _labelCtrl.text);
    final label = _labelCtrl.text.trim().isEmpty ? '${prov.toUpperCase()} #${_entries.length + 1}' : _labelCtrl.text.trim();
    final entry = AiApiKeyEntry(id: DateTime.now().millisecondsSinceEpoch.toString(), label: label, apiKey: key, provider: _selectedProvider, createdAt: DateTime.now());
    final updated = [entry, ..._entries];
    await AiApiKeyStorage.saveHistory(updated, activeId: entry.id);
    _labelCtrl.clear();
    _keyCtrl.clear();
    if (!mounted) return;
    setState(() { _entries = updated; _activeId = entry.id; });
    AppToast.showSuccess(context, 'API Key "$label" diaktifkan');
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
    setState(() { _entries = updated; _activeId = nextActive; });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final mq = MediaQuery.of(context);
    final bottomInset = mq.viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(maxHeight: (mq.size.height - bottomInset) * 0.86),
          decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 12),
              Row(children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(11)),
                  child: Icon(Icons.key_rounded, size: 19, color: accent),
                ),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Kunci AI (OCR Struk)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
                  Text('Simpan & ganti Gemini API Key kapan saja', style: TextStyle(fontSize: 11, color: context.textSub)),
                ])),
                IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close_rounded, color: context.textSub, size: 20)),
              ]),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: border, width: 0.9)),
                child: Column(
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ['auto', 'gemini', 'groq', 'deepseek', 'claude', 'openrouter', 'openai'].map((p) {
                          final active = _selectedProvider == p;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(p == 'auto' ? 'Auto' : p.toUpperCase(), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: active ? Colors.white : context.textMain)),
                              selected: active,
                              selectedColor: accent,
                              backgroundColor: context.surfaceColor,
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) => setState(() => _selectedProvider = p),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _labelCtrl,
                      style: TextStyle(fontSize: 12.5, color: context.textMain),
                      decoration: InputDecoration(labelText: 'Nama / Label (Opsional)', hintText: 'Contoh: Groq / DeepSeek / Gemini', isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _keyCtrl,
                            obscureText: _obscureKey,
                            style: TextStyle(fontSize: 12.5, color: context.textMain),
                            decoration: InputDecoration(
                              labelText: 'API Key AI',
                              hintText: 'AIza... / gsk_... / sk-...',
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                              suffixIcon: IconButton(
                                icon: Icon(_obscureKey ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 17, color: context.textSub),
                                onPressed: () => setState(() => _obscureKey = !_obscureKey),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 42,
                          child: ElevatedButton(
                            onPressed: _addKey,
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                            child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text('RIWAYAT KEY (${_entries.length})', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.6, color: context.textSub)),
              const SizedBox(height: 8),
              Flexible(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                    : _entries.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.vpn_key_off_outlined, size: 34, color: context.textSub.withValues(alpha: 0.7)),
                              const SizedBox(height: 6),
                              Text('Belum ada API Key tersimpan', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: context.textSub)),
                            ]),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            physics: const BouncingScrollPhysics(),
                            itemCount: _entries.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, i) => _buildEntryTile(_entries[i], border, accent),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEntryTile(AiApiKeyEntry e, Color border, Color accent) {
    final isDark = context.isDark;
    final isActive = e.id == _activeId && !e.isExpired;
    return InkWell(
      onTap: () => _setActive(e),
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary.withValues(alpha: isDark ? 0.18 : 0.08) : context.subtleBg,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: isActive ? accent.withValues(alpha: 0.65) : border),
        ),
        child: Row(
          children: [
            Icon(isActive ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 19, color: isActive ? accent : context.textSub),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(child: Text(e.label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain), overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(color: accent.withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(5)),
                      child: Text(e.providerDisplayName, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: accent)),
                    ),
                    if (e.isExpired) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(color: AppColors.error.withValues(alpha: isDark ? 0.22 : 0.10), borderRadius: BorderRadius.circular(5)),
                        child: const Text('Expired', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppColors.error)),
                      ),
                    ],
                  ]),
                  Text('${e.maskedKey} • ${DateFormat('dd MMM yyyy').format(e.createdAt)}', style: TextStyle(fontSize: 10.5, color: context.textSub)),
                ],
              ),
            ),
            IconButton(
              icon: _testingId == e.id
                  ? SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: accent))
                  : Icon(Icons.bolt_rounded, size: 18, color: accent),
              tooltip: 'Tes Koneksi',
              onPressed: _testingId != null ? null : () => _testKey(e),
            ),
            IconButton(
              icon: Icon(e.isExpired ? Icons.refresh_rounded : Icons.block_rounded, size: 17, color: context.textSub),
              tooltip: e.isExpired ? 'Aktifkan kembali' : 'Tandai Expired',
              onPressed: () => _toggleExpired(e),
            ),
            IconButton(icon: const Icon(Icons.delete_outline_rounded, size: 17, color: AppColors.error), onPressed: () => _deleteEntry(e)),
          ],
        ),
      ),
    );
  }

  Future<void> _testKey(AiApiKeyEntry e) async {
    setState(() => _testingId = e.id);
    final res = await AiMultiProviderClient.testEntry(e);
    if (!mounted) return;
    setState(() => _testingId = null);
    if (res.text != null && res.text!.isNotEmpty) {
      AppToast.showSuccess(context, '${e.providerDisplayName} terhubung & aktif');
    } else {
      AppToast.showError(context, res.error ?? 'Gagal terhubung ke ${e.providerDisplayName}');
    }
  }
}
