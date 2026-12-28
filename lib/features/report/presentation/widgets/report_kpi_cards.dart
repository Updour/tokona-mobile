import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/purchase/presentation/widgets/refund_monitor_sheet.dart';
import 'package:tokona/features/report/domain/models/report_summary_model.dart';
import 'package:tokona/features/report/presentation/widgets/report_metric_guide_sheet.dart';
import 'package:tokona/features/report/presentation/widgets/report_pro_analytics_sheet.dart';

class ReportKpiCards extends StatelessWidget {
  final ReportSummaryModel summary;

  const ReportKpiCards({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      _buildHeroProfitCard(context),
      const SizedBox(height: 10),
      _buildSeamlessMetricsGrid(context),
      if (summary.totalPendingRefund > 0) ...[const SizedBox(height: 10), _buildPendingRefundNotice(context)],
      const SizedBox(height: 10),
      _buildProAnalyticsBanner(context),
    ]);
  }

  Widget _buildHeroProfitCard(BuildContext context) {
    final isProfitable = summary.grossProfit >= 0;
    final growth = summary.revenueGrowthPct;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF0F766E), Color(0xFF0D9488)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withValues(alpha: 0.24), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => ReportMetricGuideSheet.show(context, highlightKey: 'omset'),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('Omset Bersih', style: TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w500)),
                    SizedBox(width: 4),
                    Icon(Icons.info_outline_rounded, size: 13.5, color: Colors.white60),
                  ]),
                ),
              ),
              if (growth != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: (growth >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444)).withValues(alpha: 0.24),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${growth >= 0 ? '▲ +' : '▼ '}${growth.toStringAsFixed(1)}%',
                    style: TextStyle(
                      color: growth >= 0 ? const Color(0xFF6EE7B7) : const Color(0xFFFCA5A5),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                decoration: BoxDecoration(
                  color: (isProfitable ? const Color(0xFF10B981) : const Color(0xFFEF4444)).withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Margin ${summary.profitMargin.toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: isProfitable ? const Color(0xFF34D399) : const Color(0xFFFCA5A5),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              CurrencyFormatter.format(summary.totalRevenue),
              style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(14)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Laba Kotor', style: TextStyle(color: Colors.white60, fontSize: 10.5)),
                  const SizedBox(height: 2),
                  Text(
                    CurrencyFormatter.format(summary.grossProfit),
                    style: TextStyle(color: isProfitable ? const Color(0xFF4ADE80) : const Color(0xFFF87171), fontSize: 15.5, fontWeight: FontWeight.w800),
                  ),
                ]),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const Text('Total HPP', style: TextStyle(color: Colors.white60, fontSize: 10.5)),
                  const SizedBox(height: 2),
                  Text(
                    CurrencyFormatter.format(summary.totalCogs),
                    style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeamlessMetricsGrid(BuildContext context) {
    final isDark = context.isDark;
    final divider = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.045), blurRadius: 18, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          Row(children: [
            Expanded(
              child: _buildMetricCell(
                context,
                title: 'Aset Stok',
                guideKey: 'aset_stok',
                value: CurrencyFormatter.format(summary.totalStockValuation),
                subtitle: 'Nilai modal stok tersisa',
                icon: Icons.warehouse_outlined,
                accentColor: isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E),
              ),
            ),
            Container(width: 1, height: 74, color: divider),
            Expanded(
              child: _buildMetricCell(
                context,
                title: 'Belanja Masuk',
                guideKey: 'belanja',
                value: CurrencyFormatter.format(summary.totalPurchaseSpend),
                subtitle: 'Kulakan periode ini',
                icon: Icons.shopping_bag_outlined,
                accentColor: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
              ),
            ),
          ]),
          Divider(height: 1, thickness: 1, color: divider),
          Row(children: [
            Expanded(
              child: _buildMetricCell(
                context,
                title: 'Total Transaksi',
                guideKey: 'transaksi',
                value: '${summary.transactionCount} Nota',
                subtitle: 'Struk kasir dilayani',
                icon: Icons.receipt_long_outlined,
                accentColor: isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
              ),
            ),
            Container(width: 1, height: 74, color: divider),
            Expanded(
              child: _buildMetricCell(
                context,
                title: 'Rata-rata Nota',
                guideKey: 'transaksi',
                value: CurrencyFormatter.format(summary.averageBasket),
                subtitle: 'Nilai per belanjaan',
                icon: Icons.analytics_outlined,
                accentColor: isDark ? const Color(0xFF4ADE80) : const Color(0xFF059669),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildMetricCell(
    BuildContext context, {
    required String title,
    required String guideKey,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
  }) {
    final isDark = context.isDark;
    return InkWell(
      onTap: () => ReportMetricGuideSheet.show(context, highlightKey: guideKey),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: accentColor.withValues(alpha: isDark ? 0.20 : 0.12), borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, size: 14, color: accentColor),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: context.textSub), overflow: TextOverflow.ellipsis),
            ),
            Icon(Icons.info_outline_rounded, size: 13, color: context.textSub.withValues(alpha: 0.7)),
          ]),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: context.textMain, letterSpacing: -0.2)),
          ),
          const SizedBox(height: 1.5),
          Text(subtitle, style: TextStyle(fontSize: 10, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }

  Widget _buildPendingRefundNotice(BuildContext context) {
    final isDark = context.isDark;
    final red = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    return Material(
      color: red.withValues(alpha: isDark ? 0.14 : 0.08),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => RefundMonitorSheet.show(context),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: red.withValues(alpha: 0.35))),
          child: Row(children: [
            Icon(Icons.warning_amber_rounded, color: red, size: 19),
            const SizedBox(width: 9),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Dana Tertahan di Rekening', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B))),
                Text('${CurrencyFormatter.format(summary.totalPendingRefund)} menunggu penarikan', style: TextStyle(fontSize: 10.5, color: isDark ? const Color(0xFFFECACA) : const Color(0xFFB91C1C))),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: red, size: 18),
          ]),
        ),
      ),
    );
  }

  Widget _buildProAnalyticsBanner(BuildContext context) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    return Material(
      color: AppColors.primary.withValues(alpha: isDark ? 0.16 : 0.07),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => ReportProAnalyticsSheet.show(context),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: accent.withValues(alpha: 0.28))),
          child: Row(children: [
            Icon(Icons.insights_rounded, color: accent, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Buka Analisa Pro • Arus Kas, Umur Stok FIFO & Margin Tipis', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            Icon(Icons.chevron_right_rounded, color: accent, size: 18),
          ]),
        ),
      ),
    );
  }
}
