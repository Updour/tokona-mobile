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
import 'package:tokona/features/report/presentation/widgets/report_export_bottom_sheet.dart';

class ReportTypesBottomSheet extends ConsumerWidget {
  const ReportTypesBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ReportTypesBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : AppColors.border;
    final accEnabled = ref.watch(accountingSettingsProvider).enabled;
    final reports = [
      if (accEnabled)
        (
          'Laporan Keuangan (Akuntansi)',
          'Laba Rugi, Neraca, Buku Kas & salin CSV kode akun',
          Icons.account_balance_wallet_rounded,
          const Color(0xFF0D9488),
          () {
            Navigator.of(context).pop();
            FinancialStatementSheet.show(context);
          },
        ),
      (
        'Ekspor Laporan (Excel & WA)',
        'Download file Excel (.CSV) atau kirim ringkasan ke WA',
        Icons.table_chart_rounded,
        const Color(0xFF10B981),
        () {
          Navigator.of(context).pop();
          ReportExportBottomSheet.show(context);
        },
      ),
      (
        'Laporan Penjualan',
        'Omset kasir, riwayat struk, laba kotor & void',
        Icons.receipt_long_rounded,
        const Color(0xFF3B82F6),
        () {
          Navigator.of(context).pop();
          SalesHistorySheet.show(context);
        },
      ),
      (
        'Laporan Pembelian',
        'Biaya kulakan, faktur & pesanan supplier',
        Icons.shopping_bag_outlined,
        const Color(0xFF14B8A6),
        () {
          Navigator.of(context).pop();
          PurchaseHistorySheet.show(context);
        },
      ),
      (
        'Laporan Modal & Prive',
        'Modal awal, suntikan modal & penarikan dana usaha',
        Icons.account_balance_wallet_outlined,
        const Color(0xFF8B5CF6),
        () {
          Navigator.of(context).pop();
          StoreCapitalManagementSheet.show(context);
        },
      ),
      (
        'Laporan Piutang Kasbon',
        'Daftar hutang belanja pelanggan toko belum lunas',
        Icons.handshake_outlined,
        const Color(0xFFF97316),
        () {
          Navigator.of(context).pop();
          CustomerListBottomSheet.show(context);
        },
      ),
      (
        'Laporan Saldo & Arus Kas',
        'Monitoring saldo kasir, laci kas & mutasi bank',
        Icons.account_balance_rounded,
        const Color(0xFF0EA5E9),
        () {
          Navigator.of(context).pop();
          PaymentAccountManagementSheet.show(context);
        },
      ),
    ];

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Semua Jenis Laporan Toko', style: AppTypography.headingSmall.copyWith(fontSize: 16, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(
                        'Pilih jenis laporan untuk melihat data terperinci',
                        style: AppTypography.bodySmall.copyWith(fontSize: 11, color: context.textSub),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: context.textSub),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: reports.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = reports[index];
                  return Material(
                    color: context.subtleBg,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: item.$5,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: item.$4.withValues(alpha: isDark ? 0.22 : 0.12),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(item.$3, color: item.$4, size: 21),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.$1, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: context.textMain)),
                                  const SizedBox(height: 2),
                                  Text(item.$2, style: TextStyle(fontSize: 11, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded, size: 20, color: context.textSub),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
