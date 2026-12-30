import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/domain/models/store_model.dart';
import 'package:tokona/features/auth/domain/models/user_model.dart';
import 'package:tokona/features/auth/presentation/widgets/staff_management_sheet.dart';
import 'package:tokona/features/dashboard/presentation/widgets/about_app_dialog.dart';
import 'package:tokona/features/dashboard/presentation/widgets/profile_settings_tile.dart';
import 'package:tokona/features/dashboard/presentation/widgets/store_edit_bottom_sheet.dart';
import 'package:tokona/features/pos/presentation/widgets/auto_lunas_qc_sheet.dart';
import 'package:tokona/features/product/presentation/widgets/category_type_sheet.dart';
import 'package:tokona/features/product/presentation/widgets/packaging_info_dialog.dart';
import 'package:tokona/features/product/presentation/widgets/unit_preset_sheet.dart';
import 'package:tokona/features/report/presentation/controllers/accounting_settings_controller.dart';
import 'package:tokona/features/report/presentation/widgets/accounting_settings_sheet.dart';
import 'package:tokona/features/report/presentation/widgets/report_metric_guide_sheet.dart';
import 'package:tokona/features/settings/presentation/controllers/app_preferences_controller.dart';
import 'package:tokona/features/settings/presentation/controllers/ai_assistant_settings_controller.dart';
import 'package:tokona/features/settings/presentation/widgets/ai_assistant_settings_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/app_lock_settings_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/appearance_settings_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/audit_log_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/rbac_management_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/stale_stock_settings_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/thermal_printer_settings_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/unique_code_settings_sheet.dart';
import 'package:tokona/features/sync/presentation/widgets/sync_detail_bottom_sheet.dart';

class ProfileSettingsSheet extends ConsumerWidget {
  final StoreModel? store;
  final UserModel? user;

  const ProfileSettingsSheet({super.key, required this.store, required this.user});

  static Future<void> show(BuildContext context, {StoreModel? store, UserModel? user}) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useRootNavigator: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ProfileSettingsSheet(store: store, user: user),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = context.isDark;
    final prefs = ref.watch(appPreferencesProvider);
    final accCfg = ref.watch(accountingSettingsProvider);
    final aiCfg = ref.watch(aiAssistantSettingsProvider);
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final isOwner = user?.isOwner ?? false;

    void popAndShow(VoidCallback open) {
      Navigator.of(context).pop();
      open();
    }

    return SafeArea(
      top: false,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.86,
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(11)),
                child: Icon(Icons.tune_rounded, color: accent, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Pengaturan', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: context.textMain)),
                Text('Atur toko, kasir & otomasi', style: TextStyle(fontSize: 11, color: context.textSub)),
              ])),
              IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close_rounded, color: context.textSub, size: 20)),
            ]),
            const SizedBox(height: 6),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  ProfileSettingsGroup(title: 'TOKO & TIM', children: [
                    ProfileSettingsTile(icon: Icons.storefront_rounded, color: AppColors.primary, title: 'Info Toko', subtitle: store?.name ?? 'Ubah nama & alamat', onTap: () => popAndShow(() => StoreEditBottomSheet.show(context, store: store))),
                    if (isOwner) ...[
                      ProfileSettingsTile(icon: Icons.admin_panel_settings_rounded, color: const Color(0xFF0F766E), title: 'Izin Menu Staf', subtitle: 'Batasi akses kasir & admin', onTap: () => popAndShow(() => RbacManagementSheet.show(context))),
                      ProfileSettingsTile(icon: Icons.group_rounded, color: const Color(0xFF4F46E5), title: 'Tim & Kasir', subtitle: 'Daftar staf & pairing QR', onTap: () => popAndShow(() => StaffManagementSheet.show(context))),
                      ProfileSettingsTile(icon: Icons.history_toggle_off_rounded, color: const Color(0xFFD97706), title: 'Log Aktivitas', subtitle: 'Riwayat login & transaksi staf', onTap: () => popAndShow(() => AuditLogSheet.show(context))),
                    ],
                  ]),
                  ProfileSettingsGroup(title: 'KASIR & TAMPILAN', children: [
                    ProfileSettingsTile(icon: Icons.palette_rounded, color: const Color(0xFF8B5CF6), title: 'Tema & Warna', subtitle: 'Mode gelap/terang & font', onTap: () => popAndShow(() => AppearanceSettingsSheet.show(context))),
                    ProfileSettingsTile(
                      icon: Icons.view_carousel_outlined,
                      color: const Color(0xFF0284C7),
                      title: 'Layout Checkout',
                      subtitle: prefs.posCheckoutLayout == 'tabs' ? 'Pisah Tab' : '1 Layar',
                      trailing: Transform.scale(scale: 0.85, child: Switch(value: prefs.posCheckoutLayout == 'tabs', onChanged: (v) async {
                        await ref.read(appPreferencesProvider.notifier).update((c) => c.copyWith(posCheckoutLayout: v ? 'tabs' : 'single'));
                        if (context.mounted) AppToast.showSuccess(context, v ? 'Checkout: Pisah Tab' : 'Checkout: 1 Layar');
                      })),
                    ),
                    ProfileSettingsTile(icon: Icons.print_outlined, color: const Color(0xFF4F46E5), title: 'Printer Struk', subtitle: 'Kertas 58mm / 80mm', onTap: () => popAndShow(() => ThermalPrinterSettingsSheet.show(context))),
                    ProfileSettingsTile(
                      icon: Icons.vibration_rounded,
                      color: const Color(0xFF0D9488),
                      title: 'Suara & Getar',
                      subtitle: 'Efek sentuhan tombol kasir',
                      trailing: Transform.scale(scale: 0.85, child: Switch(value: true, onChanged: (_) => AppToast.showSuccess(context, 'Efek sentuhan kasir aktif'))),
                    ),
                  ]),
                  ProfileSettingsGroup(title: 'STOK & OTOMASI', children: [
                    ProfileSettingsTile(
                      icon: Icons.collections_outlined,
                      color: const Color(0xFF059669),
                      title: 'Scan Banyak Struk',
                      subtitle: 'Pilih banyak foto di Restok',
                      trailing: Transform.scale(scale: 0.85, child: Switch(value: prefs.enableBatchReceiptScan, onChanged: (v) async {
                        await ref.read(appPreferencesProvider.notifier).update((c) => c.copyWith(enableBatchReceiptScan: v));
                        if (context.mounted) AppToast.showSuccess(context, v ? 'Scan Banyak aktif di Restok' : 'Scan Banyak disembunyikan');
                      })),
                    ),
                    ProfileSettingsTile(icon: Icons.hourglass_bottom_rounded, color: const Color(0xFFD97706), title: 'Pengingat Stok Lama', subtitle: prefs.staleStockAlertEnabled ? '> ${prefs.staleStockDays} hari • jam ${prefs.staleStockRemindHour.toString().padLeft(2, '0')}:00' : 'Nonaktif', onTap: () => StaleStockSettingsSheet.show(context)),
                    ProfileSettingsTile(icon: Icons.verified_user_outlined, color: const Color(0xFF0284C7), title: 'Cek Auto-Lunas Bank', subtitle: 'Izin notif, tes & log HP', onTap: () => AutoLunasQcSheet.show(context)),
                    ProfileSettingsTile(
                      icon: Icons.pin_outlined,
                      color: const Color(0xFF0D9488),
                      title: 'Kode Unik Transfer',
                      subtitle: prefs.uniqueCodeMode == 'subtract'
                          ? 'Potongan 1–${prefs.uniqueCodeMax}'
                          : (prefs.uniqueCodeMode == 'add' ? 'Tambahan 1–${prefs.uniqueCodeMax}' : 'Nonaktif (Nominal pas)'),
                      onTap: () => UniqueCodeSettingsSheet.show(context),
                    ),
                    ProfileSettingsTile(icon: Icons.category_outlined, color: const Color(0xFFF59E0B), title: 'Kategori Barang', subtitle: 'Kelompok filter kasir', onTap: () => popAndShow(() => CategoryTypeSheet.show(context))),
                    ProfileSettingsTile(icon: Icons.straighten_rounded, color: const Color(0xFF0D9488), title: 'Daftar Satuan', subtitle: 'Pcs, Pack, Lusin, Dus', onTap: () => popAndShow(() => UnitPresetSheet.show(context))),
                    ProfileSettingsTile(icon: Icons.layers_outlined, color: const Color(0xFF0284C7), title: 'Panduan Kemasan', subtitle: 'Konversi bertingkat', onTap: () => popAndShow(() => PackagingInfoDialog.show(context))),
                  ]),
                  ProfileSettingsGroup(title: 'DATA & BANTUAN', children: [
                    ProfileSettingsTile(icon: Icons.lock_outline_rounded, color: const Color(0xFF0F766E), title: 'Kunci PIN', subtitle: 'Keamanan 6 digit', onTap: () => popAndShow(() => AppLockSettingsSheet.show(context))),
                    ProfileSettingsTile(icon: Icons.cloud_sync_rounded, color: AppColors.primary, title: 'Sinkronisasi', subtitle: 'Jeda sync otomatis', onTap: () => popAndShow(() => SyncDetailBottomSheet.show(context))),
                    ProfileSettingsTile(
                      icon: Icons.storage_rounded,
                      color: const Color(0xFF10B981),
                      title: 'Database Lokal',
                      subtitle: 'Offline-first aktif',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(color: AppColors.success.withValues(alpha: isDark ? 0.20 : 0.11), borderRadius: BorderRadius.circular(8)),
                        child: Text('Aman', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: isDark ? const Color(0xFF4ADE80) : AppColors.success)),
                      ),
                    ),
                    ProfileSettingsTile(icon: Icons.help_outline_rounded, color: const Color(0xFF0284C7), title: 'Panduan & FAQ', subtitle: 'Stok, HPP, omzet & laba', onTap: () => ReportMetricGuideSheet.show(context)),
                    ProfileSettingsTile(
                      icon: Icons.auto_awesome_rounded,
                      color: const Color(0xFF8B5CF6),
                      title: 'Asisten AI Tokona',
                      subtitle: aiCfg.masterEnabled ? 'Briefing, Restok, Upsell & Kasbon' : 'Nonaktif',
                      onTap: () => AiAssistantSettingsSheet.show(context),
                    ),
                    ProfileSettingsTile(
                      icon: Icons.account_balance_wallet_rounded,
                      color: const Color(0xFF0D9488),
                      title: 'Akuntansi & Pajak',
                      subtitle: accCfg.enabled
                          ? (accCfg.showTax ? 'Aktif • PPh ${accCfg.taxRatePct}%' : 'Aktif • Tanpa pajak')
                          : 'Nonaktif',
                      onTap: () => AccountingSettingsSheet.show(context),
                    ),
                    ProfileSettingsTile(icon: Icons.info_outline_rounded, color: const Color(0xFF6366F1), title: 'Tentang Tokona', subtitle: 'Versi 1.0.0', onTap: () => AboutAppDialog.show(context)),
                  ]),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
