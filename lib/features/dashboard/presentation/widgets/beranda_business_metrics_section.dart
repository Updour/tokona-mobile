import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/modern_animations.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/customer/presentation/controllers/customer_controller.dart';
import 'package:tokona/features/customer/presentation/widgets/kasbon_due_monitor_sheet.dart';
import 'package:tokona/features/dashboard/presentation/widgets/beranda_ai_briefing_card.dart';
import 'package:tokona/features/dashboard/presentation/widgets/beranda_stock_summary_banner.dart';
import 'package:tokona/features/dashboard/presentation/widgets/card_background_sparkline_painter.dart';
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

    final totalOmzet = reportState.summary.totalRevenue;
    final totalSalesCount = reportState.summary.transactionCount;
    final totalProfit = reportState.summary.grossProfit;
    final marginPct = totalOmzet > 0 ? ((totalProfit / totalOmzet) * 100) : 0.0;

    final receivedPurchases = purchaseState.purchases.where((p) {
      if (!p.isReceived || p.isCoOrder) return false;
      return !p.createdAt.isBefore(reportState.startDate) && !p.createdAt.isAfter(reportState.endDate);
    }).toList();
    final totalPurchaseSpend = reportState.summary.totalPurchaseSpend;
    final totalPurchaseCount = receivedPurchases.length;

    final poOrders = activeOrders.where((p) => p.isPreOrder).toList();
    final totalPoAmount = poOrders.fold<double>(0.0, (acc, p) => acc + p.grandTotal);

    final otwOrders = activeOrders.where((p) => p.isShipping).toList();
    final totalOtwAmount = otwOrders.fold<double>(0.0, (acc, p) => acc + p.grandTotal);

    final kasbonCustomers = customers.where((c) => c.receivableBalance > 0).toList();
    final totalKasbon = kasbonCustomers.fold<double>(0.0, (acc, c) => acc + c.receivableBalance);

    final periodLabel = reportState.selectedFilter.label;
    final accent = context.isDark ? const Color(0xFF2DD4BF) : AppColors.primary;

    final primaryCards = [
      _GradientMetricCard(
        title: 'Penjualan',
        value: CurrencyFormatter.format(totalOmzet),
        subtitle: '$totalSalesCount transaksi',
        icon: Icons.receipt_long_rounded,
        gradient: const [Color(0xFF2563EB), Color(0xFF1D4ED8)],
        sparklineData: reportState.dailyTrends.map((d) => d.revenue).toList(),
        badge: periodLabel.toUpperCase(),
        onTap: () => onNavigateTab?.call(3),
      ),
      _GradientMetricCard(
        title: 'Laba Kotor',
        value: CurrencyFormatter.format(totalProfit),
        subtitle: totalOmzet > 0 ? 'Margin ${marginPct.toStringAsFixed(1)}%' : 'Belum ada nota',
        icon: Icons.trending_up_rounded,
        gradient: const [Color(0xFF059669), Color(0xFF047857)],
        sparklineData: reportState.dailyTrends.map((d) => d.profit).toList(),
        badge: periodLabel.toUpperCase(),
        onTap: () => onNavigateTab?.call(3),
      ),
      _GradientMetricCard(
        title: 'Pembelian',
        value: CurrencyFormatter.format(totalPurchaseSpend),
        subtitle: '$totalPurchaseCount faktur selesai',
        icon: Icons.shopping_bag_outlined,
        gradient: const [Color(0xFF0F766E), Color(0xFF115E59)],
        sparklineData: receivedPurchases.take(7).map((p) => p.grandTotal).toList().reversed.toList(),
        badge: periodLabel.toUpperCase(),
        onTap: () => PurchaseHistorySheet.show(context),
      ),
    ];

    final secondaryCards = [
      _GradientMetricCard(
        title: 'Pre-Order',
        value: CurrencyFormatter.format(totalPoAmount),
        subtitle: '${poOrders.length} indent aktif',
        icon: Icons.hourglass_top_rounded,
        gradient: const [Color(0xFF7C3AED), Color(0xFF6D28D9)],
        sparklineData: poOrders.take(7).map((p) => p.grandTotal).toList().reversed.toList(),
        badge: poOrders.isNotEmpty ? '${poOrders.length} PO' : null,
        onTap: () => IncomingOrdersSheet.show(context),
      ),
      _GradientMetricCard(
        title: 'Pengiriman',
        value: CurrencyFormatter.format(totalOtwAmount),
        subtitle: '${otwOrders.length} paket OTW',
        icon: Icons.local_shipping_outlined,
        gradient: const [Color(0xFFEA580C), Color(0xFFC2410C)],
        sparklineData: otwOrders.take(7).map((p) => p.grandTotal).toList().reversed.toList(),
        badge: otwOrders.isNotEmpty ? '${otwOrders.length} OTW' : null,
        onTap: () => IncomingOrdersSheet.show(context),
      ),
      _GradientMetricCard(
        title: 'Kasbon',
        value: CurrencyFormatter.format(totalKasbon),
        subtitle: '${kasbonCustomers.length} belum lunas',
        icon: Icons.handshake_outlined,
        gradient: const [Color(0xFFD97706), Color(0xFFB45309)],
        sparklineData: kasbonCustomers.take(7).map((c) => c.receivableBalance).toList(),
        badge: kasbonCustomers.isNotEmpty ? '${kasbonCustomers.length} PIUTANG' : 'AMAN',
        onTap: () => KasbonDueMonitorSheet.show(context),
      ),
    ];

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
                  Text('Laporan', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent)),
                  Icon(Icons.chevron_right_rounded, size: 14, color: accent),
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
                    border: Border.all(color: selected ? AppColors.primary : (context.isDark ? Colors.white12 : AppColors.border)),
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
        const BerandaAiBriefingCard(),
        BerandaStockSummaryBanner(onNavigateTab: onNavigateTab),
        const SizedBox(height: 10),
        _cardRow(primaryCards),
        const SizedBox(height: 10),
        _cardRow(secondaryCards),
      ],
    );
  }

  Widget _cardRow(List<_GradientMetricCard> items) => SizedBox(
        height: 120,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = ((constraints.maxWidth - 20) * 0.44).clamp(140.0, 190.0);
            return ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, idx) => SizedBox(width: cardWidth, child: items[idx]),
            );
          },
        ),
      );
}

class _GradientMetricCard extends StatelessWidget {
  final String title, value, subtitle;
  final IconData icon;
  final List<Color> gradient;
  final List<double> sparklineData;
  final String? badge;
  final VoidCallback onTap;

  const _GradientMetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.sparklineData,
    this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BouncyTap(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 1),
          boxShadow: [BoxShadow(color: gradient.first.withValues(alpha: 0.22), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: CardBackgroundSparklinePainter(data: sparklineData, color: Colors.white))),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.20), borderRadius: BorderRadius.circular(9)),
                        child: Icon(icon, size: 15, color: Colors.white),
                      ),
                      if (badge != null)
                        Flexible(
                          child: Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(7)),
                            child: Text(badge!, style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontSize: 10.5, color: Colors.white.withValues(alpha: 0.88), fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 1),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(value, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.2)),
                      ),
                      const SizedBox(height: 1),
                      Text(subtitle, style: TextStyle(fontSize: 9.5, color: Colors.white.withValues(alpha: 0.78), fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
