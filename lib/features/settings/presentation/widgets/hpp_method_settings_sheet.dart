import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/settings/presentation/controllers/app_preferences_controller.dart';

class HppMethodSettingsSheet extends ConsumerStatefulWidget {
  const HppMethodSettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HppMethodSettingsSheet(),
    );
  }

  @override
  ConsumerState<HppMethodSettingsSheet> createState() => _HppMethodSettingsSheetState();
}

class _HppMethodSettingsSheetState extends ConsumerState<HppMethodSettingsSheet> {
  late String _selectedMethod;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedMethod = ref.read(appPreferencesProvider).hppMethod;
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    await ref.read(appPreferencesProvider.notifier).update(
          (c) => c.copyWith(hppMethod: _selectedMethod),
        );
    if (!mounted) return;
    setState(() => _isSaving = false);
    AppToast.showSuccess(context, 'Metode perhitungan HPP disimpan');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),
          Text('Metode Hitung Modal (HPP)', style: AppTypography.headingMedium),
          const SizedBox(height: 4),
          Text(
            'Pilih cara kasir menghitung modal barang saat terjadi penjualan.',
            style: TextStyle(fontSize: 12, color: context.textSub),
          ),
          const SizedBox(height: 16),
          _buildOption(
            value: 'average',
            title: 'Rata-Rata (Disarankan)',
            subtitle:
                'Harga modal digabung dan dirata-rata otomatis setiap kali kulakan baru. Paling simpel dan cocok untuk toko kelontong atau ritel harian.',
          ),
          const SizedBox(height: 10),
          _buildOption(
            value: 'fifo',
            title: 'FIFO (Barang Lama Keluar Duluan)',
            subtitle:
                'Modal dihitung sesuai harga kulakan saat barang tersebut masuk. Cocok jika harga kulakan sering naik-turun jauh dan ingin melihat untung pasti per batch pembelian.',
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _isSaving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: _isSaving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Simpan Pengaturan', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildOption({required String value, required String title, required String subtitle}) {
    final selected = _selectedMethod == value;
    return InkWell(
      onTap: () => setState(() => _selectedMethod = value),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.08) : context.subtleBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: selected ? 1.5 : 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: selected ? AppColors.primary : AppColors.textMuted,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: context.textMain)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(fontSize: 11.5, color: context.textSub, height: 1.35)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
