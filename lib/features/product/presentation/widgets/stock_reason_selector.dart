import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';

class StockReasonSelector extends StatelessWidget {
  final String selectedReason;
  final String type;
  final ValueChanged<String> onReasonChanged;

  const StockReasonSelector({
    super.key,
    required this.selectedReason,
    required this.type,
    required this.onReasonChanged,
  });

  static const List<Map<String, String>> outReasons = [
    {'key': 'damaged', 'label': 'Rusak / Pecah'},
    {'key': 'expired', 'label': 'Kadaluarsa'},
    {'key': 'lost', 'label': 'Hilang / Selisih'},
    {'key': 'internal_use', 'label': 'Pakai Toko'},
    {'key': 'opname_out', 'label': 'Koreksi (-)'},
  ];

  static const List<Map<String, String>> inReasons = [
    {'key': 'opname_in', 'label': 'Temuan Fisik (+)'},
    {'key': 'manual', 'label': 'Koreksi Masuk'},
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final activeBase = type == 'out' ? AppColors.error : AppColors.primary;
    final reasons = type == 'out' ? outReasons : inReasons;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ALASAN PENYESUAIAN',
          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: reasons.map((r) {
            final isSelected = selectedReason == r['key'];
            return InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: () => onReasonChanged(r['key']!),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7.5),
                decoration: BoxDecoration(
                  color: isSelected ? activeBase : context.subtleBg,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: isSelected ? activeBase : border, width: 0.9),
                ),
                child: Text(
                  r['label']!,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? Colors.white : context.textMain,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
