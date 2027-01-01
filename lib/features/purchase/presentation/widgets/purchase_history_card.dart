import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/purchase/domain/models/purchase_model.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_history_status_badge.dart';

class PurchaseHistoryCard extends StatelessWidget {
  final PurchaseModel purchase;
  final VoidCallback onTap;

  const PurchaseHistoryCard({super.key, required this.purchase, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final formattedDate = DateFormat('dd MMM, HH:mm').format(purchase.createdAt);
    final hasTracking = purchase.trackingNumber != null && purchase.trackingNumber!.trim().isNotEmpty;
    final deviceTag = purchase.deviceTag?.trim() ?? '';
    final hasDevice = deviceTag.isNotEmpty;

    Color accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    if (purchase.status == 'shipping') {
      accent = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    } else if (purchase.status == 'pre_order') {
      accent = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    } else if (purchase.status == 'cancelled') {
      accent = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    } else if (purchase.status == 'received') {
      accent = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    }

    final cardBg = isDark ? const Color(0xFF131C2E) : context.surfaceColor;
    final borderColor = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 0.9),
        boxShadow: isDark
            ? null
            : [BoxShadow(color: const Color(0xFF0F172A).withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 3))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        purchase.invoiceNumber,
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: context.textMain, letterSpacing: -0.2),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    PurchaseHistoryStatusBadge(purchase: purchase),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.storefront_rounded, size: 13.5, color: context.textSub),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        purchase.supplierName ?? 'Tanpa Nama Toko',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.textMain),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 7),
                    PurchaseHistoryChannelBadge(purchase: purchase),
                    const Spacer(),
                    const SizedBox(width: 6),
                    Text(formattedDate, style: TextStyle(fontSize: 10.5, color: context.textSub)),
                  ],
                ),
                if (hasTracking || hasDevice) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    children: [
                      if (hasTracking) _miniPill(Icons.local_shipping_outlined, purchase.trackingNumber!.trim(), accent, isDark),
                      if (hasDevice) _miniPill(Icons.smartphone_rounded, deviceTag, isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4F46E5), isDark),
                    ],
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Divider(height: 1, thickness: 0.6, color: borderColor),
                ),
                Row(
                  children: [
                    Icon(Icons.inventory_2_outlined, size: 13.5, color: context.textSub),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _buildItemsSummary(),
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: context.textSub),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      CurrencyFormatter.format(purchase.grandTotal),
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: context.textMain, letterSpacing: -0.2),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, size: 17, color: context.textSub),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniPill(IconData icon, String text, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withValues(alpha: isDark ? 0.25 : 0.18), width: 0.7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.5, color: color),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }

  String _buildItemsSummary() {
    if (purchase.items.isEmpty) return 'Tidak ada detail barang';
    final first = purchase.items.first;
    final qty = first.quantity % 1 == 0 ? first.quantity.toInt() : first.quantity;
    final base = '${first.productName ?? 'Produk'} ($qty ${first.unitName})';
    if (purchase.items.length == 1) return base;
    return '$base +${purchase.items.length - 1} lainnya';
  }
}
