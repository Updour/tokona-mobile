import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/settings/presentation/controllers/app_preferences_controller.dart';

class UniqueCodeSettingsSheet extends ConsumerStatefulWidget {
  const UniqueCodeSettingsSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useRootNavigator: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const UniqueCodeSettingsSheet(),
      );

  @override
  ConsumerState<UniqueCodeSettingsSheet> createState() => _UniqueCodeSettingsSheetState();
}

class _UniqueCodeSettingsSheetState extends ConsumerState<UniqueCodeSettingsSheet> {
  late String _mode;
  late int _maxCode;

  static const _ranges = [50, 99, 199, 499, 999];

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(appPreferencesProvider);
    _mode = prefs.uniqueCodeMode;
    _maxCode = prefs.uniqueCodeMax;
  }

  Future<void> _save() async {
    await ref.read(appPreferencesProvider.notifier).update((c) => c.copyWith(uniqueCodeMode: _mode, uniqueCodeMax: _maxCode));
    if (!mounted) return;
    AppToast.showSuccess(context, 'Pengaturan kode unik disimpan');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    const sampleBill = 100000.0;
    final sampleDelta = (_maxCode < 47 ? _maxCode : 47);
    final previewAmount = _mode == 'subtract'
        ? sampleBill - sampleDelta
        : (_mode == 'add' ? sampleBill + sampleDelta : sampleBill);

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(11)),
                  child: Icon(Icons.pin_outlined, color: accent, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Kode Unik Transfer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
                    Text('Bantu auto-lunas membedakan transfer sama', style: TextStyle(fontSize: 11, color: context.textSub)),
                  ]),
                ),
                IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close_rounded, color: context.textSub, size: 20)),
              ],
            ),
            const SizedBox(height: 14),
            _modeTile(context, 'off', 'Nonaktif (Nominal Pas)', 'Pelanggan bayar sesuai total nota', Icons.check_circle_outline_rounded, border, accent),
            const SizedBox(height: 8),
            _modeTile(context, 'subtract', 'Potongan (-Rp)', 'Lebih murah sedikit, pelanggan nyaman', Icons.remove_circle_outline_rounded, border, accent),
            const SizedBox(height: 8),
            _modeTile(context, 'add', 'Tambahan (+Rp)', 'Tambah angka unik di akhir nominal', Icons.add_circle_outline_rounded, border, accent),
            if (_mode != 'off') ...[
              const SizedBox(height: 14),
              Text('BATAS KODE UNIK', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6)),
              const SizedBox(height: 7),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: _ranges.map((r) {
                  final active = _maxCode == r;
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _maxCode = r),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: active ? AppColors.primary : context.subtleBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: active ? AppColors.primary : border),
                      ),
                      child: Text('1–$r', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? Colors.white : context.textMain)),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Contoh tagihan Rp100.000', style: TextStyle(fontSize: 11.5, color: context.textSub)),
                  Text(CurrencyFormatter.format(previewAmount), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: accent)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
              child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeTile(BuildContext context, String value, String title, String subtitle, IconData icon, Color border, Color accent) {
    final active = _mode == value;
    final isDark = context.isDark;
    return InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: () => setState(() => _mode = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.primary.withValues(alpha: isDark ? 0.18 : 0.08) : context.subtleBg,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: active ? accent.withValues(alpha: 0.7) : border, width: active ? 1.3 : 0.9),
        ),
        child: Row(
          children: [
            Icon(icon, size: 19, color: active ? accent : context.textSub),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain)),
                Text(subtitle, style: TextStyle(fontSize: 10.5, color: context.textSub)),
              ]),
            ),
            Icon(active ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded, size: 19, color: active ? accent : context.textSub),
          ],
        ),
      ),
    );
  }
}
