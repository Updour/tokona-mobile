import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/pos/presentation/controllers/sale_history_controller.dart';
import 'package:tokona/features/pos/presentation/widgets/sale_detail_sheet.dart';
import 'package:tokona/features/pos/presentation/widgets/sale_history_card.dart';

class ReportSalesListSection extends ConsumerWidget {
  final DateTime startDate;
  final DateTime endDate;
  final String searchQuery;

  const ReportSalesListSection({
    super.key,
    required this.startDate,
    required this.endDate,
    this.searchQuery = '',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saleState = ref.watch(saleHistoryControllerProvider);
    final allSales = saleState.sales;

    final filtered = allSales.where((s) {
      final isAfterOrEqual = s.createdAt.isAfter(startDate) || s.createdAt.isAtSameMomentAs(startDate);
      final isBeforeOrEqual = s.createdAt.isBefore(endDate) || s.createdAt.isAtSameMomentAs(endDate);
      if (!isAfterOrEqual || !isBeforeOrEqual) return false;

      if (searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        final matchInv = s.invoiceNumber.toLowerCase().contains(q);
        final matchCust = s.customerName?.toLowerCase().contains(q) ?? false;
        final matchPhone = s.customerPhone?.toLowerCase().contains(q) ?? false;
        final matchItem = s.items.any((i) => i.productName?.toLowerCase().contains(q) ?? false);
        if (!matchInv && !matchCust && !matchPhone && !matchItem) return false;
      }
      return true;
    }).toList();

    final validSales = filtered.where((s) => !s.isVoided && s.status.toUpperCase() != 'PENDING_TRANSFER');
    final totalOmzet = validSales.fold<double>(0.0, (acc, s) => acc + s.finalAmount);
    final totalNota = validSales.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSeamlessHeader(context, totalNota, totalOmzet),
        const SizedBox(height: 10),
        if (filtered.isEmpty)
          _buildEmptyState(context)
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            itemBuilder: (ctx, i) => SaleHistoryCard(
              sale: filtered[i],
              onTap: () => SaleDetailSheet.show(context, filtered[i]),
            ),
          ),
      ],
    );
  }

  Widget _buildSeamlessHeader(BuildContext context, int totalNota, double totalOmzet) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.22 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0xFF4F46E5).withValues(alpha: context.isDark ? 0.2 : 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.receipt_long_rounded, size: 15, color: Color(0xFF4F46E5)),
              ),
              const SizedBox(width: 10),
              Text(
                '$totalNota Transaksi Selesai',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: context.textMain,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: context.subtleBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              CurrencyFormatter.format(totalOmzet),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: context.textMain,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.22 : 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(Icons.receipt_outlined, size: 36, color: context.textSub),
          const SizedBox(height: 8),
          Text('Tidak Ada Transaksi Penjualan', style: AppTypography.labelMedium.copyWith(color: context.textMain)),
          const SizedBox(height: 4),
          Text(
            'Belum ada transaksi kasir pada periode laporan yang dipilih.',
            style: AppTypography.bodySmall.copyWith(color: context.textSub),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
