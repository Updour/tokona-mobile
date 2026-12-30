import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/features/customer/presentation/widgets/customer_list_bottom_sheet.dart';
import 'package:tokona/features/payment/presentation/widgets/payment_account_management_sheet.dart';
import 'package:tokona/features/payment/presentation/widgets/store_capital_management_sheet.dart';
import 'package:tokona/features/pos/presentation/widgets/sales_history_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_history_sheet.dart';
import 'package:tokona/features/report/presentation/controllers/accounting_settings_controller.dart';
import 'package:tokona/features/report/presentation/widgets/financial_statement_sheet.dart';
import 'package:tokona/features/report/presentation/widgets/report_pro_analytics_sheet.dart';
import 'package:tokona/features/report/presentation/widgets/store_expenses_sheet.dart';

class ReportHubSection extends ConsumerWidget {
  const ReportHubSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accEnabled = ref.watch(accountingSettingsProvider).enabled;
    final reports = [
      if (accEnabled)
        (
          'Laporan Keuangan (Akuntansi)',
          'Laba Rugi, Neraca, Buku Kas & CSV kode akun (CoA)',
          Icons.account_balance_wallet_rounded,
          const Color(0xFF0D9488),
          const Color(0xFFCCFBF1),
          () => FinancialStatementSheet.show(context),
        ),
      (
        'Analisa Pro & Arus Kas',
        'Cash flow riil, metode bayar, margin tipis & dead stock',
        Icons.insights_rounded,
        const Color(0xFF059669),
        const Color(0xFFECFDF5),
        () => ReportProAnalyticsSheet.show(context),
      ),
      (
        'Pengeluaran Toko',
        'Biaya operasional harian untuk hitung laba bersih',
        Icons.money_off_csred_rounded,
        const Color(0xFFDC2626),
        const Color(0xFFFEF2F2),
        () => StoreExpensesSheet.show(context),
      ),
      (
        'Laporan Penjualan',
        'Omset kasir, struk & laba kotor',
        Icons.receipt_long_rounded,
        const Color(0xFF2563EB),
        const Color(0xFFEFF6FF),
        () => SalesHistorySheet.show(context),
      ),
      (
        'Laporan Pembelian',
        'Biaya kulakan & nota supplier',
        Icons.shopping_bag_outlined,
        const Color(0xFF0D9488),
        const Color(0xFFF0FDFA),
        () => PurchaseHistorySheet.show(context),
      ),
      (
        'Laporan Modal & Prive',
        'Modal awal, suntikan & tarik modal',
        Icons.account_balance_wallet_outlined,
        const Color(0xFF7C3AED),
        const Color(0xFFF5F3FF),
        () => StoreCapitalManagementSheet.show(context),
      ),
      (
        'Laporan Piutang Kasbon',
        'Hutang belanja pelanggan toko',
        Icons.handshake_outlined,
        const Color(0xFFEA580C),
        const Color(0xFFFFF7ED),
        () => CustomerListBottomSheet.show(context),
      ),
      (
        'Laporan Saldo & Arus Kas',
        'Saldo rekening & kas laci kasir',
        Icons.account_balance_rounded,
        const Color(0xFF0284C7),
        const Color(0xFFF0F9FF),
        () => PaymentAccountManagementSheet.show(context),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Detail Jenis Laporan Toko', style: AppTypography.labelMedium.copyWith(fontSize: 13.5, fontWeight: FontWeight.w800, color: context.textMain)),
            Text('Akses Cepat', style: TextStyle(fontSize: 11, color: context.textSub, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: context.isDark ? 0.25 : 0.05),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: reports.length,
            separatorBuilder: (_, _) => Divider(height: 1, indent: 64, color: context.subtleBg),
            itemBuilder: (context, index) {
              final item = reports[index];
              return InkWell(
                onTap: item.$6,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: item.$4.withValues(alpha: context.isDark ? 0.18 : 0.10),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(item.$3, color: item.$4, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.$1,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: context.textMain,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.$2,
                              style: TextStyle(
                                fontSize: 11,
                                color: context.textSub,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, size: 20, color: context.textSub),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
