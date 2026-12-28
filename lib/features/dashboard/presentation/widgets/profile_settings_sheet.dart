import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/domain/models/store_model.dart';
import 'package:tokona/features/auth/domain/models/user_model.dart';
import 'package:tokona/features/auth/presentation/widgets/staff_management_sheet.dart';
import 'package:tokona/features/dashboard/presentation/widgets/about_app_dialog.dart';
import 'package:tokona/features/dashboard/presentation/widgets/store_edit_bottom_sheet.dart';
import 'package:tokona/features/product/presentation/widgets/category_type_sheet.dart';
import 'package:tokona/features/product/presentation/widgets/packaging_info_dialog.dart';
import 'package:tokona/features/product/presentation/widgets/unit_preset_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/app_lock_settings_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/appearance_settings_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/audit_log_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/rbac_management_sheet.dart';
import 'package:tokona/features/pos/presentation/widgets/auto_lunas_qc_sheet.dart';
import 'package:tokona/features/settings/presentation/controllers/app_preferences_controller.dart';
import 'package:tokona/features/settings/presentation/widgets/stale_stock_settings_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/thermal_printer_settings_sheet.dart';
import 'package:tokona/features/sync/presentation/widgets/sync_detail_bottom_sheet.dart';

class ProfileSettingsSheet extends ConsumerWidget {
  final StoreModel? store;
  final UserModel? user;

  const ProfileSettingsSheet({
    super.key,
    required this.store,
    required this.user,
  });

  static Future<void> show(BuildContext context, {StoreModel? store, UserModel? user}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ProfileSettingsSheet(store: store, user: user),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 16, 10, 30),
      child: Column(
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.settings_suggest_rounded, color: AppColors.primaryDark, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pengaturan & Preferensi', style: AppTypography.headingSmall.copyWith(fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text('Kelola konfigurasi sistem Tokona POS', style: AppTypography.bodySmall.copyWith(fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, size: 20),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
          const Divider(height: 24),
          Expanded(
            child: ListView(
              children: [
                _buildSettingTile(
                  icon: Icons.storefront_rounded,
                  color: AppColors.primary,
                  title: 'Info Toko',
                  subtitle: '${store?.name ?? "Toko"} • Edit nama & alamat',
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: AppColors.primaryContainer, borderRadius: BorderRadius.circular(8)),
                    child: const Text('Ubah', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.primaryDark)),
                  ),
                  onTap: () { Navigator.of(context).pop(); StoreEditBottomSheet.show(context, store: store); },
                ),
                _buildSettingTile(
                  icon: Icons.palette_rounded,
                  color: const Color(0xFF8B5CF6),
                  title: 'Tema & Tampilan',
                  subtitle: 'Mode siang/malam, gradien & font',
                  onTap: () { Navigator.of(context).pop(); AppearanceSettingsSheet.show(context); },
                ),
                if (user?.isOwner ?? false) ...[
                  _buildSettingTile(
                    icon: Icons.admin_panel_settings_rounded,
                    color: const Color(0xFF0F766E),
                    title: 'Hak Akses & Izin Menu',
                    subtitle: 'Atur akses Kasir & Admin',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: const Color(0xFFCCFBF1), borderRadius: BorderRadius.circular(8)),
                      child: const Text('Kelola', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF0F766E))),
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      RbacManagementSheet.show(context);
                    },
                  ),
                  _buildSettingTile(
                    icon: Icons.group_rounded,
                    color: const Color(0xFF4F46E5),
                    title: 'Manajemen Pengguna',
                    subtitle: 'Daftar staf, akun kasir & pairing offline QR',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: const Color(0xFFE0E7FF), borderRadius: BorderRadius.circular(8)),
                      child: const Text('Buka', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF4F46E5))),
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      StaffManagementSheet.show(context);
                    },
                  ),
                  _buildSettingTile(
                    icon: Icons.history_toggle_off_rounded,
                    color: const Color(0xFFD97706),
                    title: 'Log Aktivitas',
                    subtitle: 'Pantau aktivitas & login staf',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(8)),
                      child: const Text('Lihat', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFFD97706))),
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      AuditLogSheet.show(context);
                    },
                  ),
                ],
                _buildSettingTile(
                  icon: Icons.lock_outline_rounded,
                  color: const Color(0xFF0F766E),
                  title: 'Kunci Aplikasi (PIN 6 Digit)',
                  subtitle: 'Amankan akses kasir dengan 6 digit nomor PIN',
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: const Color(0xFFCCFBF1), borderRadius: BorderRadius.circular(8)),
                    child: const Text('Atur', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF0F766E))),
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    AppLockSettingsSheet.show(context);
                  },
                ),
                _buildSettingTile(
                  icon: Icons.cloud_sync_rounded,
                  color: AppColors.primary,
                  title: 'Sinkronisasi Data',
                  subtitle: 'Atur jeda sinkronisasi otomatis',
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: AppColors.primaryContainer, borderRadius: BorderRadius.circular(8)),
                    child: const Text('Atur', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.primaryDark)),
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    SyncDetailBottomSheet.show(context);
                  },
                ),
                _buildSettingTile(
                  icon: Icons.view_carousel_outlined,
                  color: const Color(0xFF0284C7),
                  title: 'Tampilan Checkout Kasir',
                  subtitle: ref.watch(appPreferencesProvider).posCheckoutLayout == 'tabs' ? 'Mode Pisah Tab (Keranjang & Bayar)' : 'Mode 1 Layar (Scroll semua)',
                  trailing: Switch(
                    value: ref.watch(appPreferencesProvider).posCheckoutLayout == 'tabs',
                    onChanged: (useTabs) async {
                      await ref.read(appPreferencesProvider.notifier).update((c) => c.copyWith(posCheckoutLayout: useTabs ? 'tabs' : 'single'));
                      if (context.mounted) AppToast.showSuccess(context, useTabs ? 'Checkout: Mode Pisah Tab' : 'Checkout: Mode 1 Layar');
                    },
                  ),
                ),
                _buildSettingTile(
                  icon: Icons.collections_outlined,
                  color: const Color(0xFF059669),
                  title: 'Scan Banyak Struk (Restok)',
                  subtitle: 'Tampilkan tombol pilih banyak foto struk di menu Restok',
                  trailing: Switch(
                    value: ref.watch(appPreferencesProvider).enableBatchReceiptScan,
                    onChanged: (enabled) async {
                      await ref.read(appPreferencesProvider.notifier).update((c) => c.copyWith(enableBatchReceiptScan: enabled));
                      if (context.mounted) AppToast.showSuccess(context, enabled ? 'Scan Banyak Struk aktif di Restok' : 'Scan Banyak Struk disembunyikan');
                    },
                  ),
                ),
                _buildSettingTile(
                  icon: Icons.hourglass_bottom_rounded,
                  color: const Color(0xFFD97706),
                  title: 'Notifikasi Stok Lama',
                  subtitle: ref.watch(appPreferencesProvider).staleStockAlertEnabled
                      ? 'Aktif • > ${ref.watch(appPreferencesProvider).staleStockDays} hari, jam ${ref.watch(appPreferencesProvider).staleStockRemindHour.toString().padLeft(2, '0')}:00'
                      : 'Nonaktif',
                  onTap: () => StaleStockSettingsSheet.show(context),
                ),
                _buildSettingTile(
                  icon: Icons.verified_user_outlined,
                  color: const Color(0xFF0284C7),
                  title: 'QC Auto-Lunas Bank',
                  subtitle: 'Cek izin, tes teks notif bank, & log asli HP',
                  onTap: () => AutoLunasQcSheet.show(context),
                ),
                _buildSettingTile(
                  icon: Icons.print_outlined,
                  color: const Color(0xFF4F46E5),
                  title: 'Printer Struk & Layout',
                  subtitle: 'Kertas 58mm / 80mm & struk nota',
                  onTap: () {
                    Navigator.of(context).pop();
                    ThermalPrinterSettingsSheet.show(context);
                  },
                ),
                _buildSettingTile(
                  icon: Icons.volume_up_outlined,
                  color: const Color(0xFF0D9488),
                  title: 'Suara & Sentuhan',
                  subtitle: 'Haptic feedback dan respon audio kasir',
                  trailing: Switch(
                    value: true,
                    onChanged: (val) {
                      AppToast.showSuccess(context, 'Efek haptic kasir aktif');
                    },
                  ),
                ),
                _buildSettingTile(
                  icon: Icons.category_outlined,
                  color: const Color(0xFFF59E0B),
                  title: 'Master Kategori & Tipe',
                  subtitle: 'Kelola kategori barang untuk filter kasir',
                  onTap: () { Navigator.of(context).pop(); CategoryTypeSheet.show(context); },
                ),
                _buildSettingTile(
                  icon: Icons.straighten_rounded,
                  color: const Color(0xFF0D9488),
                  title: 'Master Satuan Quick Pick',
                  subtitle: 'Kelola daftar satuan (Pcs, Gelas, Pack, Dus)',
                  onTap: () { Navigator.of(context).pop(); UnitPresetSheet.show(context); },
                ),
                _buildSettingTile(
                  icon: Icons.layers_outlined,
                  color: const Color(0xFF0284C7),
                  title: 'Satuan Kemasan Bertingkat',
                  subtitle: 'Konversi multi-satuan Dus, Lusin, dan Pcs',
                  onTap: () {
                    Navigator.of(context).pop();
                    PackagingInfoDialog.show(context);
                  },
                ),
                _buildSettingTile(
                  icon: Icons.storage_rounded,
                  color: const Color(0xFF10B981),
                  title: 'Status Database',
                  subtitle: 'Penyimpanan lokal offline-first aman & cepat',
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: AppColors.successContainer, borderRadius: BorderRadius.circular(8)),
                    child: const Text('Tersinkron', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.success)),
                  ),
                ),
                _buildSettingTile(
                  icon: Icons.info_outline_rounded,
                  color: const Color(0xFF6366F1),
                  title: 'Tentang Aplikasi',
                  subtitle: 'Tokona POS v1.0.0 • Retail & Grosir',
                  onTap: () => AboutAppDialog.show(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return Builder(
      builder: (context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: context.subtleBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: (context.isDark ? const Color(0xFF334155) : AppColors.border).withValues(alpha: 0.6)),
        ),
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20),
          ),
          title: Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: context.textMain)),
          subtitle: Text(subtitle, style: TextStyle(fontSize: 11, color: context.textSub)),
          trailing: trailing ?? Icon(Icons.chevron_right_rounded, color: context.textSub, size: 20),
          onTap: onTap,
        ),
      ),
    );
  }
}

