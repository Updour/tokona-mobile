import 'package:flutter/material.dart';
import 'package:tokona/core/providers/alert_notification_provider.dart';
import 'package:tokona/features/backup/presentation/widgets/backup_restore_bottom_sheet.dart';
import 'package:tokona/features/customer/presentation/widgets/customer_list_bottom_sheet.dart';
import 'package:tokona/features/customer/presentation/widgets/kasbon_due_monitor_sheet.dart';
import 'package:tokona/features/dashboard/presentation/widgets/about_app_dialog.dart';
import 'package:tokona/features/dashboard/presentation/widgets/profile_menu_data.dart';
import 'package:tokona/features/payment/presentation/widgets/payment_account_management_sheet.dart';
import 'package:tokona/features/payment/presentation/widgets/store_capital_management_sheet.dart';
import 'package:tokona/features/pos/presentation/widgets/sales_history_sheet.dart';
import 'package:tokona/features/pos/presentation/widgets/shift_recap_sheet.dart';
import 'package:tokona/features/product/presentation/widgets/category_type_sheet.dart';
import 'package:tokona/features/product/presentation/widgets/packaging_info_dialog.dart';
import 'package:tokona/features/product/presentation/widgets/stock_opname_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/add_purchase_bottom_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/ai_restock_draft_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/batch_receipt_scan_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/courier_management_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/device_management_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/incoming_orders_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_history_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/refund_monitor_sheet.dart';
import 'package:tokona/features/report/presentation/widgets/financial_statement_sheet.dart';
import 'package:tokona/features/report/presentation/widgets/report_metric_guide_sheet.dart';
import 'package:tokona/features/report/presentation/widgets/store_expenses_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/ai_api_key_settings_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/pos_rounding_settings_sheet.dart';
import 'package:tokona/features/supplier/presentation/widgets/supplier_debt_sheet.dart';
import 'package:tokona/features/supplier/presentation/widgets/supplier_list_bottom_sheet.dart';

List<ProfileMenuGroup> buildProfileMenuGroups(
  BuildContext context,
  AlertNotificationState alerts, {
  bool batchScanEnabled = true,
  bool accountingEnabled = true,
  bool aiRestockEnabled = true,
}) {
  return [
    ProfileMenuGroup(
      title: 'Penjualan',
      icon: Icons.point_of_sale_rounded,
      iconColor: const Color(0xFF0D9488),
      iconBg: const Color(0xFFCCFBF1),
      initiallyExpanded: true,
      items: [
        ProfileMenuItem(
          icon: Icons.receipt_long_rounded,
          color: const Color(0xFF0D9488),
          bg: const Color(0xFFCCFBF1),
          title: 'Riwayat Penjualan',
          subtitle: 'Nota kasir, struk & retur',
          onTap: () => SalesHistorySheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.summarize_outlined,
          color: const Color(0xFF0284C7),
          bg: const Color(0xFFE0F2FE),
          title: 'Rekap Tutup Kasir',
          subtitle: 'Ringkasan shift, cetak & WA',
          onTap: () => ShiftRecapSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.people_outline_rounded,
          color: const Color(0xFF6366F1),
          bg: const Color(0xFFEEF2FF),
          title: 'Pelanggan',
          subtitle: 'Daftar member & piutang',
          onTap: () => CustomerListBottomSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.event_busy_rounded,
          color: alerts.hasOverdueKasbon ? const Color(0xFFDC2626) : const Color(0xFFD97706),
          bg: alerts.hasOverdueKasbon ? const Color(0xFFFEE2E2) : const Color(0xFFFEF3C7),
          title: 'Tagihan Kasbon',
          subtitle: 'Pantau jatuh tempo & bayar',
          badgeText: alerts.hasUrgentKasbon ? '${alerts.totalUrgentKasbon}' : null,
          badgeColor: alerts.hasOverdueKasbon ? const Color(0xFFDC2626) : const Color(0xFFD97706),
          onTap: () => KasbonDueMonitorSheet.show(context),
        ),
      ],
    ),
    ProfileMenuGroup(
      title: 'Stok & Belanja',
      icon: Icons.inventory_2_outlined,
      iconColor: const Color(0xFF4F46E5),
      iconBg: const Color(0xFFEEF2FF),
      items: [
        if (aiRestockEnabled)
          ProfileMenuItem(
            icon: Icons.auto_awesome_rounded,
            color: const Color(0xFF8B5CF6),
            bg: const Color(0xFFEDE9FE),
            title: 'Draft Belanja Cerdas',
            subtitle: 'Prediksi stok habis & estimasi modal',
            onTap: () => AiRestockDraftSheet.show(context),
          ),
        ProfileMenuItem(
          icon: Icons.add_shopping_cart_rounded,
          color: const Color(0xFF0284C7),
          bg: const Color(0xFFE0F2FE),
          title: 'Restok Barang',
          subtitle: 'Catat kulakan & modal HPP',
          badgeText: alerts.hasUrgentStock ? '${alerts.totalUrgentStock}' : null,
          badgeColor: alerts.outOfStockCount > 0 ? const Color(0xFFDC2626) : const Color(0xFFD97706),
          onTap: () => AddPurchaseBottomSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.receipt_long_rounded,
          color: const Color(0xFF4F46E5),
          bg: const Color(0xFFEEF2FF),
          title: 'Riwayat Pembelian',
          subtitle: 'Daftar faktur & belanja masuk',
          onTap: () => PurchaseHistorySheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.local_shipping_outlined,
          color: const Color(0xFFD97706),
          bg: const Color(0xFFFEF3C7),
          title: 'Pesanan Masuk',
          subtitle: 'Paket PO & pengiriman aktif',
          onTap: () => IncomingOrdersSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.business_outlined,
          color: const Color(0xFFF59E0B),
          bg: const Color(0xFFFEF3C7),
          title: 'Supplier',
          subtitle: 'Distributor & sales langganan',
          onTap: () => SupplierListBottomSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.event_note_outlined,
          color: const Color(0xFFDC2626),
          bg: const Color(0xFFFEE2E2),
          title: 'Hutang Supplier',
          subtitle: 'Kulakan tempo & jatuh tempo (AP)',
          onTap: () => SupplierDebtSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.category_outlined,
          color: const Color(0xFF7C3AED),
          bg: const Color(0xFFEDE9FE),
          title: 'Kategori Produk',
          subtitle: 'Kelompok barang di kasir',
          onTap: () => CategoryTypeSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.layers_outlined,
          color: const Color(0xFF0D9488),
          bg: const Color(0xFFCCFBF1),
          title: 'Panduan Kemasan',
          subtitle: 'Konversi Pcs, Pack & Dus',
          onTap: () => PackagingInfoDialog.show(context),
        ),
      ],
    ),
    ProfileMenuGroup(
      title: 'Belanja Online',
      icon: Icons.shopping_bag_outlined,
      iconColor: const Color(0xFFEA580C),
      iconBg: const Color(0xFFFFEDD5),
      items: [
        if (batchScanEnabled)
          ProfileMenuItem(
            icon: Icons.collections_outlined,
            color: const Color(0xFFEA580C),
            bg: const Color(0xFFFFEDD5),
            title: 'Scan Banyak Struk',
            subtitle: 'Upload beberapa foto sekaligus',
            onTap: () => BatchReceiptScanSheet.show(context),
          ),
        ProfileMenuItem(
          icon: Icons.local_shipping_rounded,
          color: const Color(0xFF0284C7),
          bg: const Color(0xFFE0F2FE),
          title: 'Ekspedisi',
          subtitle: 'Kurir & cek resi otomatis',
          onTap: () => CourierManagementSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.devices_other_rounded,
          color: const Color(0xFF6366F1),
          bg: const Color(0xFFEEF2FF),
          title: 'Tag Device',
          subtitle: 'Label perangkat akun belanja',
          onTap: () => DeviceManagementSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.assignment_return_outlined,
          color: const Color(0xFFEF4444),
          bg: const Color(0xFFFEE2E2),
          title: 'Refund & Batal',
          subtitle: 'Pantau pengembalian dana',
          onTap: () => RefundMonitorSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.fact_check_outlined,
          color: const Color(0xFF0D9488),
          bg: const Color(0xFFCCFBF1),
          title: 'Stock Opname',
          subtitle: 'Cocokkan stok fisik & jurnal',
          onTap: () => StockOpnameSheet.show(context),
        ),
      ],
    ),
    ProfileMenuGroup(
      title: 'Keuangan & Kas',
      icon: Icons.account_balance_wallet_outlined,
      iconColor: const Color(0xFF059669),
      iconBg: const Color(0xFFDCFCE7),
      items: [
        if (accountingEnabled)
          ProfileMenuItem(
            icon: Icons.account_balance_wallet_rounded,
            color: const Color(0xFF0D9488),
            bg: const Color(0xFFCCFBF1),
            title: 'Laporan Keuangan',
            subtitle: 'Laba Rugi, Neraca, Jurnal & AI',
            onTap: () => FinancialStatementSheet.show(context),
          ),
        ProfileMenuItem(
          icon: Icons.receipt_long_outlined,
          color: const Color(0xFFD97706),
          bg: const Color(0xFFFEF3C7),
          title: 'Biaya & Pengeluaran',
          subtitle: 'Plastik, bensin, gaji, listrik, dll',
          onTap: () => StoreExpensesSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.account_balance_outlined,
          color: const Color(0xFF059669),
          bg: const Color(0xFFDCFCE7),
          title: 'Rekening & Kas',
          subtitle: 'Tunai, bank & QRIS toko',
          onTap: () => PaymentAccountManagementSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.account_balance_wallet_rounded,
          color: const Color(0xFF4338CA),
          bg: const Color(0xFFEEF2FF),
          title: 'Modal & Prive',
          subtitle: 'Catat tambah modal & tarik kas',
          onTap: () => StoreCapitalManagementSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.exposure_rounded,
          color: const Color(0xFF0D9488),
          bg: const Color(0xFFCCFBF1),
          title: 'Pembulatan Harga',
          subtitle: 'Atur kelipatan harga kasir',
          onTap: () => PosRoundingSettingsSheet.show(context),
        ),
      ],
    ),
    ProfileMenuGroup(
      title: 'Sistem & Bantuan',
      icon: Icons.tune_rounded,
      iconColor: const Color(0xFF64748B),
      iconBg: const Color(0xFFF1F5F9),
      items: [
        ProfileMenuItem(
          icon: Icons.key_rounded,
          color: const Color(0xFF0D9488),
          bg: const Color(0xFFCCFBF1),
          title: 'Kunci AI (OCR)',
          subtitle: 'Atur API Key pembaca struk',
          onTap: () => AiApiKeySettingsSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.cloud_sync_outlined,
          color: const Color(0xFF2563EB),
          bg: const Color(0xFFDBEAFE),
          title: 'Backup & Restore',
          subtitle: 'Cadangkan & pulihkan database',
          onTap: () => BackupRestoreBottomSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.help_outline_rounded,
          color: const Color(0xFF0284C7),
          bg: const Color(0xFFE0F2FE),
          title: 'Panduan & FAQ',
          subtitle: 'Stok, HPP, omzet & laba',
          onTap: () => ReportMetricGuideSheet.show(context),
        ),
        ProfileMenuItem(
          icon: Icons.info_outline_rounded,
          color: const Color(0xFF64748B),
          bg: const Color(0xFFF1F5F9),
          title: 'Tentang Tokona',
          subtitle: 'Versi aplikasi & lisensi',
          onTap: () => AboutAppDialog.show(context),
        ),
      ],
    ),
  ];
}
