import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/purchase/presentation/controllers/purchase_return_settings_controller.dart';

class PurchaseReturnSettingsDialog extends ConsumerWidget {
  const PurchaseReturnSettingsDialog({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const PurchaseReturnSettingsDialog(),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(purchaseReturnSettingsProvider);
    final notifier = ref.read(purchaseReturnSettingsProvider.notifier);
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;

    return Container(
      decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Text('Pengaturan Retur & Refund', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: context.textMain)),
            const SizedBox(height: 12),
            Text('Batas Pengajuan Setelah Diterima', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [2, 3, 7, 15].map((d) {
                final active = s.returnWindowDays == d;
                return ChoiceChip(
                  label: Text('$d Hari', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: active ? Colors.white : context.textMain)),
                  selected: active,
                  selectedColor: accent,
                  backgroundColor: context.subtleBg,
                  onSelected: (_) => notifier.updateSettings(returnWindowDays: d),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Text('Batas Kirim Balik Barang', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [3, 5, 7, 8].map((d) {
                final active = s.returnShipDays == d;
                return ChoiceChip(
                  label: Text('$d Hari', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: active ? Colors.white : context.textMain)),
                  selected: active,
                  selectedColor: accent,
                  backgroundColor: context.subtleBg,
                  onSelected: (_) => notifier.updateSettings(returnShipDays: d),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Auto-Cair dari Notifikasi HP', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain)),
                  Text('Deteksi otomatis notif Shopee, TikTok & Bank masuk', style: TextStyle(fontSize: 10.5, color: context.textSub)),
                ])),
                Switch.adaptive(
                  value: s.autoRefundFromNotification,
                  activeTrackColor: accent,
                  onChanged: (v) => notifier.updateSettings(autoRefundFromNotification: v),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text('Selesai', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}
