import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/report/presentation/controllers/accounting_settings_controller.dart';

class AccountingSettingsSheet extends ConsumerStatefulWidget {
  const AccountingSettingsSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useRootNavigator: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const AccountingSettingsSheet(),
      );

  @override
  ConsumerState<AccountingSettingsSheet> createState() => _AccountingSettingsSheetState();
}

class _AccountingSettingsSheetState extends ConsumerState<AccountingSettingsSheet> {
  final _rateCtrl = TextEditingController();
  bool _rateSeeded = false;

  @override
  void dispose() {
    _rateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(accountingSettingsProvider);
    final notifier = ref.read(accountingSettingsProvider.notifier);
    if (!_rateSeeded) {
      _rateCtrl.text = s.taxRatePct == s.taxRatePct.roundToDouble()
          ? s.taxRatePct.toInt().toString()
          : s.taxRatePct.toString();
      _rateSeeded = true;
    }

    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(maxHeight: (MediaQuery.of(context).size.height - bottomInset) * 0.88),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Akuntansi & Pajak', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: context.textMain)),
                        Text('Aktifkan modul laporan yang Anda butuhkan', style: TextStyle(fontSize: 11, color: context.textSub)),
                      ],
                    ),
                  ),
                  IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close_rounded, color: context.textSub)),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _switchTile(
                      context,
                      border,
                      title: 'Aktifkan Mode Akuntansi',
                      subtitle: 'Tampilkan menu Laporan Keuangan di tab Laporan',
                      value: s.enabled,
                      onChanged: (v) => notifier.update((c) => c.copyWith(enabled: v)),
                      highlight: true,
                    ),
                    if (s.enabled) ...[
                      const SizedBox(height: 10),
                      _sectionLabel(context, 'FITUR LAPORAN KEUANGAN'),
                      _switchTile(
                        context,
                        border,
                        title: 'Skor Kesehatan & Alert Prive',
                        subtitle: 'Peringatan jika tarik modal melebihi laba bersih',
                        value: s.showHealthAlert,
                        onChanged: (v) => notifier.update((c) => c.copyWith(showHealthAlert: v)),
                      ),
                      _switchTile(
                        context,
                        border,
                        title: 'Jurnal Umum & Neraca Saldo',
                        subtitle: 'Pembukuan double-entry (Debit = Kredit)',
                        value: s.showJournalTabs,
                        onChanged: (v) => notifier.update((c) => c.copyWith(showJournalTabs: v)),
                      ),
                      if (s.showJournalTabs)
                        _switchTile(
                          context,
                          border,
                          title: 'Input Jurnal Manual',
                          subtitle: 'Tombol + Jurnal langsung dari HP',
                          value: s.showManualJournal,
                          onChanged: (v) => notifier.update((c) => c.copyWith(showManualJournal: v)),
                        ),
                      _switchTile(
                        context,
                        border,
                        title: 'Rekonsiliasi Bank',
                        subtitle: 'Cocokkan transfer masuk vs notif bank',
                        value: s.showBankReconcile,
                        onChanged: (v) => notifier.update((c) => c.copyWith(showBankReconcile: v)),
                      ),
                      _switchTile(context, border, title: 'Tutup Buku Bulanan', subtitle: 'Kunci snapshot laba & aset akhir bulan', value: s.showPeriodLock, onChanged: (v) => notifier.update((c) => c.copyWith(showPeriodLock: v))),
                      _switchTile(context, border, title: 'Deteksi & Chat AI Analisa', subtitle: 'Deteksi anomali offline & tanya jawab AI online', value: s.showAiAnalyst, onChanged: (v) => notifier.update((c) => c.copyWith(showAiAnalyst: v))),
                      if (s.showAiAnalyst) ...[
                        _switchTile(context, border, title: 'Notif Otomatis Anomali', subtitle: 'Cek otomatis tiap selesai transaksi', value: s.aiAutoNotif, onChanged: (v) => notifier.update((c) => c.copyWith(aiAutoNotif: v))),
                        if (s.aiAutoNotif)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Text('Jeda notif:', style: TextStyle(fontSize: 11, color: context.textSub, fontWeight: FontWeight.w600)),
                                const SizedBox(width: 8),
                                ...[1, 6, 12, 24].map((hrs) {
                                  final active = s.aiNotifCooldownHours == hrs;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: GestureDetector(
                                      onTap: () => notifier.update((c) => c.copyWith(aiNotifCooldownHours: hrs)),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: active ? accent.withValues(alpha: isDark ? 0.22 : 0.12) : context.subtleBg,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: active ? accent : border),
                                        ),
                                        child: Text('${hrs}j', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: active ? accent : context.textSub)),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                      ],
                      const SizedBox(height: 10),
                      _sectionLabel(context, 'PAJAK UMKM (PPh FINAL)'),
                      _switchTile(
                        context,
                        border,
                        title: 'Hitung Estimasi Pajak di Laba Rugi',
                        subtitle: 'Otomatis dihitung dari omset bersih periode ini',
                        value: s.showTax,
                        onChanged: (v) => notifier.update((c) => c.copyWith(showTax: v)),
                      ),
                      if (s.showTax)
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: border)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Tarif Pajak (%)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: context.textMain)),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  ...[0.5, 1.0, 2.0, 11.0].map((pct) {
                                    final active = (s.taxRatePct - pct).abs() < 0.01;
                                    final label = pct == pct.roundToDouble() ? '${pct.toInt()}%' : '$pct%';
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: GestureDetector(
                                        onTap: () {
                                          _rateCtrl.text = pct == pct.roundToDouble() ? pct.toInt().toString() : pct.toString();
                                          notifier.update((c) => c.copyWith(taxRatePct: pct));
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: active ? accent.withValues(alpha: isDark ? 0.22 : 0.12) : context.surfaceColor,
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: active ? accent : border),
                                          ),
                                          child: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: active ? accent : context.textSub)),
                                        ),
                                      ),
                                    );
                                  }),
                                  const Spacer(),
                                  SizedBox(
                                    width: 68,
                                    height: 36,
                                    child: TextField(
                                      controller: _rateCtrl,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      textAlign: TextAlign.end,
                                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textMain),
                                      onChanged: (raw) {
                                        final v = double.tryParse(raw.replaceAll(',', '.'));
                                        if (v != null && v >= 0 && v <= 100) {
                                          notifier.update((c) => c.copyWith(taxRatePct: v));
                                        }
                                      },
                                      decoration: InputDecoration(
                                        suffixText: '%',
                                        filled: true,
                                        fillColor: context.surfaceColor,
                                        isDense: true,
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: border)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 6, left: 2),
        child: Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6)),
      );

  Widget _switchTile(
    BuildContext context,
    Color border, {
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool highlight = false,
  }) =>
      Container(
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: highlight ? AppColors.primary.withValues(alpha: context.isDark ? 0.16 : 0.08) : context.subtleBg,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: highlight ? AppColors.primary.withValues(alpha: 0.35) : border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain)),
                  Text(subtitle, style: TextStyle(fontSize: 10.5, color: context.textSub)),
                ],
              ),
            ),
            Transform.scale(scale: 0.86, child: Switch(value: value, onChanged: onChanged)),
          ],
        ),
      );
}
