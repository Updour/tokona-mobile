import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/settings/presentation/controllers/app_preferences_controller.dart';

class StaleStockSettingsSheet extends ConsumerStatefulWidget {
  const StaleStockSettingsSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const StaleStockSettingsSheet(),
      );

  @override
  ConsumerState<StaleStockSettingsSheet> createState() => _StaleStockSettingsSheetState();
}

class _StaleStockSettingsSheetState extends ConsumerState<StaleStockSettingsSheet> {
  static const _dayPresets = [(7, '1 Minggu'), (14, '2 Minggu'), (30, '1 Bulan'), (60, '2 Bulan')];
  late bool _enabled;
  late int _days;
  late int _hour;

  @override
  void initState() {
    super.initState();
    final p = ref.read(appPreferencesProvider);
    _enabled = p.staleStockAlertEnabled;
    _days = p.staleStockDays;
    _hour = p.staleStockRemindHour;
  }

  Future<void> _save() async {
    await ref.read(appPreferencesProvider.notifier).update(
          (c) => c.copyWith(staleStockAlertEnabled: _enabled, staleStockDays: _days, staleStockRemindHour: _hour),
        );
    if (!mounted) return;
    AppToast.showSuccess(context, _enabled ? 'Pengingat stok lama: $_days hari, jam ${_hour.toString().padLeft(2, '0')}:00' : 'Notifikasi stok lama dimatikan');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 14),
            Text('Notifikasi Stok Lama', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
            const SizedBox(height: 2),
            Text('Peringatan otomatis jika barang belum terjual', style: TextStyle(fontSize: 11.5, color: context.textSub)),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Aktifkan Notifikasi', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: context.textMain)),
              value: _enabled,
              onChanged: (v) => setState(() => _enabled = v),
            ),
            const SizedBox(height: 6),
            Text('Batas Belum Terjual', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textSub)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _dayPresets.map((d) {
                final selected = _days == d.$1;
                return ChoiceChip(
                  label: Text('${d.$2} (${d.$1}h)'),
                  selected: selected,
                  onSelected: _enabled ? (_) => setState(() => _days = d.$1) : null,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: selected ? Colors.white : context.textMain),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Jam Muncul Notifikasi', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain)),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: _enabled
                      ? () async {
                          final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: _hour, minute: 0));
                          if (picked != null && mounted) setState(() => _hour = picked.hour);
                        }
                      : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.10), borderRadius: BorderRadius.circular(10), border: Border.all(color: accent.withValues(alpha: 0.4))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.schedule_rounded, size: 15, color: accent),
                      const SizedBox(width: 5),
                      Text('${_hour.toString().padLeft(2, '0')}:00', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: accent)),
                    ]),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text('Simpan Pengaturan', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}
