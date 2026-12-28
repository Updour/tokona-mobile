import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/modern_animations.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/customer/presentation/controllers/customer_controller.dart';
import 'package:tokona/features/customer/presentation/widgets/kasbon_due_monitor_sheet.dart';
import 'package:tokona/features/dashboard/presentation/widgets/beranda_stock_summary_banner.dart';
import 'package:tokona/features/dashboard/presentation/widgets/card_background_sparkline_painter.dart';
import 'package:tokona/features/payment/presentation/controllers/payment_account_controller.dart';
import 'package:tokona/features/payment/presentation/widgets/payment_account_management_sheet.dart';
import 'package:tokona/features/purchase/presentation/controllers/active_orders_controller.dart';
import 'package:tokona/features/purchase/presentation/controllers/purchase_controller.dart';
import 'package:tokona/features/purchase/presentation/widgets/incoming_orders_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_history_sheet.dart';
import 'package:tokona/features/report/domain/models/report_filter_type.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';

class BerandaBusinessMetricsSection extends ConsumerWidget {
  final ValueChanged<int>? onNavigateTab;

  const BerandaBusinessMetricsSection({super.key, this.onNavigateTab});

  static const _quickFilters = [
    ReportFilterType.today,
    ReportFilterType.yesterday,
    ReportFilterType.last7Days,
    ReportFilterType.thisMonth,
    ReportFilterType.thisYear,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportState = ref.watch(reportControllerProvider);
    final purchaseState = ref.watch(purchaseControllerProvider);
    final activeOrders = ref.watch(activeOrdersProvider);
    final customers = ref.watch(customerListProvider).customers;
    final accounts = ref.watch(paymentAccountListProvider);

    final totalCash = accounts.fold<double>(0.0, (acc, a) => acc + a.currentBalance);
    final totalOmzet = reportState.summary.totalRevenue;
    final totalSalesCount = reportState.summary.transactionCount;
    final totalProfit = reportState.summary.grossProfit;
    final marginPct = totalOmzet > 0 ? ((totalProfit / totalOmzet) * 100) : 0.0;

    final totalPurchaseSpend = reportState.summary.totalPurchaseSpend > 0
        ? reportState.summary.totalPurchaseSpend
        : purchaseState.purchases.where((p) => p.isReceived).fold<double>(0.0, (acc, p) => acc + p.grandTotal);
    final totalPurchaseCount = purchaseState.purchases.where((p) => p.isReceived).length;

    final poOrders = activeOrders.where((p) => p.isPreOrder).toList();
    final totalPoAmount = poOrders.fold<double>(0.0, (acc, p) => acc + p.grandTotal);

    final otwOrders = activeOrders.where((p) => p.isShipping).toList();
    final totalOtwAmount = otwOrders.fold<double>(0.0, (acc, p) => acc + p.grandTotal);

    final kasbonCustomers = customers.where((c) => c.receivableBalance > 0).toList();
    final totalKasbon = kasbonCustomers.fold<double>(0.0, (acc, c) => acc + c.receivableBalance);

    final periodLabel = reportState.selectedFilter.label;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(children: [
              Container(width: 4, height: 16, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4))),
              const SizedBox(width: 8),
              Text('Ringkasan Toko', style: AppTypography.headingSmall.copyWith(fontSize: 15, fontWeight: FontWeight.w800, color: context.textMain)),
            ]),
            InkWell(
              onTap: () => onNavigateTab?.call(3),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: context.isDark ? 0.18 : 0.08), borderRadius: BorderRadius.circular(14)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('Laporan', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.isDark ? const Color(0xFF2DD4BF) : AppColors.primary)),
                  Icon(Icons.chevron_right_rounded, size: 14, color: context.isDark ? const Color(0xFF2DD4BF) : AppColors.primary),
                ]),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 30,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _quickFilters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final f = _quickFilters[idx];
              final selected = reportState.selectedFilter == f;
              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  final storeId = ref.read(authProvider).currentStore?.id;
                  if (storeId != null) ref.read(reportControllerProvider.notifier).changeFilter(storeId, f);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : context.subtleBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: selected ? AppColors.primary : (context.isDark ? const Color(0xFF334155) : AppColors.border)),
                  ),
                  child: Text(
                    f.label,
                    style: TextStyle(fontSize: 11, fontWeight: selected ? FontWeight.w700 : FontWeight.w600, color: selected ? Colors.white : context.textSub),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        _buildCashBanner(context, totalCash, accounts.length),
        const SizedBox(height: 8),
        BerandaStockSummaryBanner(onNavigateTab: onNavigateTab),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: _GradientMetricCard(
              title: 'Penjualan',
              value: CurrencyFormatter.format(totalOmzet),
              subtitle: '$totalSalesCount Transaksi ($periodLabel)',
              icon: Icons.receipt_long_rounded,
              gradient: const [Color(0xFF2563EB), Color(0xFF1D4ED8)],
              sparklineData: reportState.dailyTrends.length >= 2 ? reportState.dailyTrends.map((d) => d.revenue).toList() : [12, 24, 18, 36, 48, 40, 60],
              badge: periodLabel.toUpperCase(),
              onTap: () => onNavigateTab?.call(3),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _GradientMetricCard(
              title: 'Pembelian',
              value: CurrencyFormatter.format(totalPurchaseSpend),
              subtitle: '$totalPurchaseCount Faktur Selesai',
              icon: Icons.shopping_bag_outlined,
              gradient: const [Color(0xFF0F766E), Color(0xFF115E59)],
              sparklineData: purchaseState.purchases.length >= 2 ? purchaseState.purchases.take(7).map((p) => p.grandTotal).toList().reversed.toList() : [20, 15, 30, 25, 42, 50, 45],
              badge: periodLabel.toUpperCase(),
              onTap: () => PurchaseHistorySheet.show(context),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: _GradientMetricCard(
              title: 'Pre-Order (PO)',
              value: CurrencyFormatter.format(totalPoAmount),
              subtitle: '${poOrders.length} Pesanan Indent',
              icon: Icons.hourglass_top_rounded,
              gradient: const [Color(0xFF7C3AED), Color(0xFF6D28D9)],
              sparklineData: const [10, 30, 22, 45, 38, 55, 65],
              badge: poOrders.isNotEmpty ? '${poOrders.length} PO' : null,
              onTap: () => IncomingOrdersSheet.show(context),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _GradientMetricCard(
              title: 'Pengiriman',
              value: CurrencyFormatter.format(totalOtwAmount),
              subtitle: '${otwOrders.length} Paket di Jalan',
              icon: Icons.local_shipping_outlined,
              gradient: const [Color(0xFFEA580C), Color(0xFFC2410C)],
              sparklineData: const [35, 28, 42, 38, 50, 46, 62],
              badge: otwOrders.isNotEmpty ? '${otwOrders.length} OTW' : null,
              onTap: () => IncomingOrdersSheet.show(context),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: _GradientMetricCard(
              title: 'Laba Kotor',
              value: CurrencyFormatter.format(totalProfit),
              subtitle: totalOmzet > 0 ? 'Margin ${marginPct.toStringAsFixed(1)}%' : 'Belum ada transaksi',
              icon: Icons.trending_up_rounded,
              gradient: const [Color(0xFF059669), Color(0xFF047857)],
              sparklineData: reportState.dailyTrends.length >= 2 ? reportState.dailyTrends.map((d) => d.profit).toList() : [14, 22, 19, 28, 32, 30, 44],
              badge: periodLabel.toUpperCase(),
              onTap: () => onNavigateTab?.call(3),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _GradientMetricCard(
              title: 'Kasbon',
              value: CurrencyFormatter.format(totalKasbon),
              subtitle: '${kasbonCustomers.length} Pelanggan Belum Lunas',
              icon: Icons.handshake_outlined,
              gradient: const [Color(0xFFD97706), Color(0xFFB45309)],
              sparklineData: const [24, 20, 28, 18, 22, 15, 12],
              badge: kasbonCustomers.isNotEmpty ? '${kasbonCustomers.length} PIUTANG' : 'AMAN',
              onTap: () => KasbonDueMonitorSheet.show(context),
            ),
          ),
        ]),
      ],
    );
  }

  Widget _buildCashBanner(BuildContext context, double totalCash, int accountCount) {
    final isNeg = totalCash < 0;
    final gradient = isNeg ? const [Color(0xFF334155), Color(0xFF1E293B)] : const [Color(0xFF0F172A), Color(0xFF0F766E)];
    return BouncyTap(
      onTap: () => PaymentAccountManagementSheet.show(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(11)),
            child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Saldo Kas & Bank Toko', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.8))),
              Text(CurrencyFormatter.format(totalCash), style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.3)),
              if (isNeg)
                Text('Saldo awal belum diatur • tap untuk sesuaikan', style: TextStyle(fontSize: 9.5, color: Colors.amber.shade200, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(8)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('$accountCount Akun', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white)),
              const Icon(Icons.chevron_right_rounded, size: 14, color: Colors.white),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _GradientMetricCard extends StatelessWidget {
  final String title, value, subtitle;
  final IconData icon;
  final List<Color> gradient;
  final List<double> sparklineData;
  final String? badge;
  final VoidCallback onTap;

  const _GradientMetricCard({required this.title, required this.value, required this.subtitle, required this.icon, required this.gradient, required this.sparklineData, this.badge, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return BouncyTap(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 1),
          boxShadow: [BoxShadow(color: gradient.first.withValues(alpha: 0.24), blurRadius: 12, offset: const Offset(0, 5))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: CardBackgroundSparklinePainter(data: sparklineData, color: Colors.white))),
          Padding(
            padding: const EdgeInsets.all(13),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Container(padding: const EdgeInsets.all(6.5), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.20), borderRadius: BorderRadius.circular(10)), child: Icon(icon, size: 16, color: Colors.white)),
                if (badge != null)
                  Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(8)), child: Text(badge!, style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.2))),
              ]),
              const SizedBox(height: 10),
              Text(title, style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.88), fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.2))),
              const SizedBox(height: 3),
              Text(subtitle, style: TextStyle(fontSize: 10, color: Colors.white.withValues(alpha: 0.78), fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
      ),
    );
  }
}
