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
    final formattedDate = DateFormat('dd MMM yyyy, HH:mm').format(purchase.createdAt);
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
      accent = isDark ? const Color(0xFF4ADE80) : const Color(0xFF059669);
    }

    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final itemBg = isDark ? context.surfaceColor : const Color(0xFFF8FAFC);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? context.subtleBg : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
            boxShadow: isDark
                ? null
                : [BoxShadow(color: Colors.black.withValues(alpha: 0.035), blurRadius: 10, offset: const Offset(0, 3))],
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Icon(Icons.receipt_outlined, size: 14, color: accent),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      purchase.invoiceNumber,
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: context.textMain, letterSpacing: -0.2),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            PurchaseHistoryStatusBadge(purchase: purchase),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.storefront_outlined, size: 13.5, color: context.textSub),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                purchase.supplierName ?? 'Tanpa Nama Toko',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.textMain),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(formattedDate, style: TextStyle(fontSize: 10.5, color: context.textSub)),
                          ],
                        ),
                        if (hasTracking || hasDevice) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 5,
                            children: [
                              if (hasTracking)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.local_shipping_outlined, size: 12, color: accent),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          purchase.trackingNumber!.trim(),
                                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: accent),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (hasDevice)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: (isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5)).withValues(alpha: isDark ? 0.18 : 0.09),
                                    borderRadius: BorderRadius.circular(7),
                                    border: Border.all(
                                      color: (isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5)).withValues(alpha: 0.25),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.smartphone_rounded, size: 12, color: isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4338CA)),
                                      const SizedBox(width: 4),
                                      Text(
                                        deviceTag,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4338CA),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                        if (purchase.items.isNotEmpty) ...[
                          const SizedBox(height: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                            decoration: BoxDecoration(
                              color: itemBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: borderColor.withValues(alpha: 0.7)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.inventory_2_outlined, size: 13, color: context.textSub),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(_buildItemsSummary(), style: TextStyle(fontSize: 11.5, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
                                ),
                                const SizedBox(width: 6),
                                Text('${purchase.items.length} item', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: isDark ? const Color(0xFF2DD4BF) : AppColors.primary)),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 9),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            PurchaseHistoryChannelBadge(purchase: purchase),
                            Row(
                              children: [
                                if (purchase.isCoOrder && purchase.coProfit > 0) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(color: const Color(0xFF16A34A).withValues(alpha: 0.16), borderRadius: BorderRadius.circular(6)),
                                    child: Text('Laba +${CurrencyFormatter.format(purchase.coProfit)}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D))),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Text(CurrencyFormatter.format(purchase.grandTotal), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: context.textMain)),
                                const SizedBox(width: 2),
                                Icon(Icons.chevron_right_rounded, size: 18, color: context.textSub),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _buildItemsSummary() {
    final first = purchase.items.first;
    final name = first.productName ?? 'Produk';
    final qty = first.quantity % 1 == 0 ? first.quantity.toInt() : first.quantity;
    if (purchase.items.length == 1) return '$name ($qty ${first.unitName})';
    return '$name ($qty ${first.unitName}) + ${purchase.items.length - 1} lainnya';
  }
}
