import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';

class ShiftDrawerCard extends StatelessWidget {
  final double openingCash;
  final double cashSales;
  final double? countedCash;
  final ValueChanged<double> onOpeningChanged;
  final ValueChanged<double?> onCountedChanged;

  const ShiftDrawerCard({
    super.key,
    required this.openingCash,
    required this.cashSales,
    required this.countedCash,
    required this.onOpeningChanged,
    required this.onCountedChanged,
  });

  Future<void> _promptAmount(
    BuildContext context, {
    required String title,
    required double initialValue,
    required ValueChanged<double> onSave,
  }) async {
    final ctrl = TextEditingController(
      text: initialValue > 0 ? CurrencyFormatter.formatNumber(initialValue) : '',
    );
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: context.textMain)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          inputFormatters: [CurrencyTextInputFormatter()],
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: context.textMain),
          decoration: InputDecoration(
            prefixText: 'Rp ',
            hintText: '0',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(11)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, CurrencyFormatter.parse(ctrl.text)),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (result != null) onSave(result);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final expectedCash = openingCash + cashSales;
    final diff = countedCash != null ? countedCash! - expectedCash : null;

    final (diffLabel, diffColor) = switch (diff) {
      null => ('Belum dihitung', context.textSub),
      final d when d.abs() < 1 => ('Pas (Rp0)', isDark ? const Color(0xFF4ADE80) : AppColors.success),
      final d when d > 0 => ('Lebih +${CurrencyFormatter.format(d)}', isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7)),
      final d => ('Kurang ${CurrencyFormatter.format(d)}', AppColors.error),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.point_of_sale_rounded, size: 15, color: accent),
              const SizedBox(width: 6),
              Text('Laci Kasir & Selisih', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: context.textMain)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(color: diffColor.withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(7)),
                child: Text(diffLabel, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: diffColor)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _editableRow(
            context,
            label: 'Modal Awal Laci',
            value: CurrencyFormatter.format(openingCash),
            actionLabel: openingCash > 0 ? 'Ubah' : 'Atur',
            accent: accent,
            onTap: () => _promptAmount(context, title: 'Modal Awal Laci', initialValue: openingCash, onSave: onOpeningChanged),
          ),
          Divider(height: 14, color: border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Seharusnya di Laci', style: TextStyle(fontSize: 12, color: context.textSub)),
              Text(CurrencyFormatter.format(expectedCash), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textMain)),
            ],
          ),
          Divider(height: 14, color: border),
          _editableRow(
            context,
            label: 'Uang Fisik Dihitung',
            value: countedCash != null ? CurrencyFormatter.format(countedCash!) : '-',
            actionLabel: countedCash != null ? 'Ubah' : 'Input',
            accent: accent,
            onTap: () => _promptAmount(context, title: 'Uang Fisik di Laci', initialValue: countedCash ?? expectedCash, onSave: onCountedChanged),
          ),
        ],
      ),
    );
  }

  Widget _editableRow(
    BuildContext context, {
    required String label,
    required String value,
    required String actionLabel,
    required Color accent,
    required VoidCallback onTap,
  }) =>
      Row(
        children: [
          Expanded(child: Text(label, style: TextStyle(fontSize: 12, color: context.textSub))),
          Text(value, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textMain)),
          const SizedBox(width: 8),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(7),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: context.isDark ? 0.22 : 0.10), borderRadius: BorderRadius.circular(7)),
              child: Text(actionLabel, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: accent)),
            ),
          ),
        ],
      );
}
