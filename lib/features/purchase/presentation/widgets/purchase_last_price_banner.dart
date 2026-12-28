import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';

class PurchaseLastPriceBanner extends StatelessWidget {
  final Map<String, dynamic>? info;
  final ValueChanged<double> onApply;

  const PurchaseLastPriceBanner({super.key, required this.info, required this.onApply});

  @override
  Widget build(BuildContext context) {
    if (info == null) return const SizedBox.shrink();
    final cost = (info!['unit_cost'] as num?)?.toDouble() ?? 0;
    if (cost <= 0) return const SizedBox.shrink();
    final unitName = (info!['unit_name'] as String?) ?? '';
    final supplier = (info!['supplier_name'] as String?)?.trim();
    final rawDate = info!['purchased_at'] as String?;
    final parsedDate = rawDate != null ? DateTime.tryParse(rawDate) : null;
    final dateText = parsedDate != null ? ' • ${DateFormat('d MMM', 'id_ID').format(parsedDate)}' : '';
    final supplierText = (supplier != null && supplier.isNotEmpty) ? ' • $supplier' : '';
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF34D399) : const Color(0xFF047857);

    return InkWell(
      onTap: () => onApply(cost),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFF10B981).withValues(alpha: isDark ? 0.16 : 0.10),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF10B981).withValues(alpha: isDark ? 0.35 : 0.30)),
        ),
        child: Row(
          children: [
            Icon(Icons.history_rounded, size: 14, color: accent),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Beli Terakhir: ${CurrencyFormatter.format(cost)}${unitName.isNotEmpty ? ' / $unitName' : ''}$supplierText$dateText',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: isDark ? const Color(0xFFA7F3D0) : const Color(0xFF065F46)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            Text('Pakai', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: accent)),
          ],
        ),
      ),
    );
  }
}
