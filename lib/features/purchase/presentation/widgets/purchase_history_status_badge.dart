import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/purchase/domain/models/purchase_model.dart';

class PurchaseHistoryStatusBadge extends StatelessWidget {
  final PurchaseModel purchase;

  const PurchaseHistoryStatusBadge({super.key, required this.purchase});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    Color bg;
    Color fg;
    String label;

    switch (purchase.status) {
      case 'received':
        bg = isDark ? const Color(0xFF064E3B).withValues(alpha: 0.6) : const Color(0xFFDCFCE7);
        fg = isDark ? const Color(0xFF6EE7B7) : const Color(0xFF15803D);
        label = purchase.isAutoReceived ? 'Diterima Sistem' : 'Diterima';
        break;
      case 'pre_order':
        bg = isDark ? const Color(0xFF78350F).withValues(alpha: 0.55) : const Color(0xFFFEF3C7);
        fg = isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309);
        label = 'PO Berjalan';
        break;
      case 'shipping':
        bg = isDark ? const Color(0xFF0C4A6E).withValues(alpha: 0.6) : const Color(0xFFE0F2FE);
        fg = isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0369A1);
        label = 'Pengiriman';
        break;
      case 'cancelled':
        bg = isDark ? const Color(0xFF7F1D1D).withValues(alpha: 0.55) : const Color(0xFFFEE2E2);
        fg = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
        label = 'Dibatalkan';
        break;
      default:
        bg = context.subtleBg;
        fg = context.textSub;
        label = purchase.status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

class PurchaseHistoryChannelBadge extends StatelessWidget {
  final PurchaseModel purchase;

  const PurchaseHistoryChannelBadge({super.key, required this.purchase});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final isCo = purchase.isCoOrder;
    final isOnline = purchase.isOnline;

    if (isCo) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF78350F).withValues(alpha: 0.45) : const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: isDark ? const Color(0xFFF59E0B).withValues(alpha: 0.35) : const Color(0xFFFDE68A)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.handshake_outlined, size: 11.5, color: isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706)),
            const SizedBox(width: 4),
            Text(
              'Co-Order: ${purchase.coPartner ?? "Mitra"}',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E)),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: isDark
            ? (isOnline ? const Color(0xFF4C1D95).withValues(alpha: 0.45) : context.subtleBg)
            : (isOnline ? const Color(0xFFEDE9FE) : const Color(0xFFF1F5F9)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOnline ? Icons.shopping_bag_outlined : Icons.store_outlined,
            size: 11.5,
            color: isDark ? (isOnline ? const Color(0xFFC4B5FD) : context.textSub) : (isOnline ? const Color(0xFF7C3AED) : AppColors.textMuted),
          ),
          const SizedBox(width: 4),
          Text(
            isOnline ? (purchase.platform ?? 'Online') : 'Toko Fisik',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: isDark ? (isOnline ? const Color(0xFFDDD6FE) : context.textSub) : (isOnline ? const Color(0xFF6D28D9) : AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
