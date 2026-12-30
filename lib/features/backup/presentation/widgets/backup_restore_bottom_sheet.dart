import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/widgets/app_dialog.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/backup/data/services/backup_service.dart';
import 'package:tokona/features/backup/data/services/supabase_backup_service.dart';
import 'package:tokona/features/backup/domain/models/backup_file_model.dart';
import 'package:tokona/features/backup/domain/models/cloud_backup_model.dart';
import 'package:tokona/features/backup/presentation/widgets/cloud_backup_tab_view.dart';
import 'package:tokona/features/backup/presentation/widgets/local_backup_tab_view.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';

class BackupRestoreBottomSheet extends ConsumerStatefulWidget {
  const BackupRestoreBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const BackupRestoreBottomSheet(),
    );
  }

  @override
  ConsumerState<BackupRestoreBottomSheet> createState() => _BackupRestoreBottomSheetState();
}

class _BackupRestoreBottomSheetState extends ConsumerState<BackupRestoreBottomSheet> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _isLoading = true;
  bool _isProcessing = false;
  List<BackupFileModel> _localBackups = [];
  List<CloudBackupModel> _cloudBackups = [];
  Map<String, dynamic> _summary = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final locals = await BackupService.getBackupList();
      final summary = await BackupService.getStorageSummary();
      List<CloudBackupModel> clouds = [];
      final storeId = ref.read(authProvider).currentStore?.id;
      if (storeId != null) {
        try {
          clouds = await SupabaseBackupService.getCloudBackups(storeId);
        } catch (_) {}
      }
      if (mounted) {
        setState(() {
          _localBackups = locals;
          _cloudBackups = clouds;
          _summary = summary;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleCreateLocal() async {
    setState(() => _isProcessing = true);
    try {
      final b = await BackupService.createBackup();
      if (mounted) {
        AppToast.showSuccess(context, 'Cadangan lokal dibuat (${b.formattedSize})');
        await _loadData();
      }
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Gagal membuat cadangan lokal: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleCreateCloud() async {
    final store = ref.read(authProvider).currentStore;
    if (store == null) return;
    setState(() => _isProcessing = true);
    try {
      final b = await SupabaseBackupService.createCloudBackup(storeId: store.id, storeName: store.name);
      if (mounted) {
        AppToast.showSuccess(context, 'Cadangan berhasil disimpan ke Cloud (${b.formattedSize})');
        await _loadData();
      }
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Koneksi Cloud gagal: Periksa koneksi internet ($e)');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleRestoreLocal(BackupFileModel b) async {
    final df = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');
    final confirm = await AppDialog.showConfirmation(
      context,
      title: 'Pulihkan Data Toko',
      message: 'Perhatian: Seluruh data saat ini akan digantikan oleh salinan lokal tanggal ${df.format(b.createdAt)}. Lanjutkan?',
      confirmText: 'Ya, Pulihkan Data',
      isDestructive: true,
      icon: Icons.restore_rounded,
    );
    if (confirm != true || !mounted) return;

    final todayFile = 'tokona_backup_${DateFormat('yyyyMMdd').format(DateTime.now())}.db';
    if (b.fileName != todayFile) {
      try {
        await BackupService.createBackup();
      } catch (_) {}
    }

    try {
      await BackupService.restoreBackup(b.path);
      final store = ref.read(authProvider).currentStore;
      if (store != null) await ref.read(productListProvider.notifier).loadProducts(store.id);
      if (mounted) {
        AppToast.showSuccess(context, 'Data toko berhasil dipulihkan dari lokal!');
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Gagal memulihkan database: $e');
    }
  }

  Future<void> _handleRestoreCloud(CloudBackupModel b) async {
    final df = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');
    final confirm = await AppDialog.showConfirmation(
      context,
      title: 'Pulihkan Data Cloud',
      message: 'Pulihkan ${b.totalRecords} data toko dari Cloud tanggal ${df.format(b.createdAt)}? Data lokal saat ini akan diselaraskan.',
      confirmText: 'Ya, Pulihkan dari Cloud',
      isDestructive: true,
      icon: Icons.cloud_download_rounded,
    );
    if (confirm != true || !mounted) return;

    setState(() => _isProcessing = true);
    try {
      await BackupService.createBackup();
    } catch (_) {}
    try {
      await SupabaseBackupService.restoreCloudBackup(b.id);
      final store = ref.read(authProvider).currentStore;
      if (store != null) await ref.read(productListProvider.notifier).loadProducts(store.id);
      if (mounted) {
        AppToast.showSuccess(context, 'Data toko berhasil dipulihkan dari Cloud!');
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Gagal memulihkan dari cloud: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final borderColor = isDark ? const Color(0xFF334155) : AppColors.border;

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.90),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: borderColor, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 14),
            Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.cloud_sync_rounded, color: isDark ? const Color(0xFF2DD4BF) : AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Backup & Restore', style: AppTypography.headingSmall.copyWith(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('Backup harian otomatis tanpa menumpuk', style: TextStyle(fontSize: 11, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
              IconButton(
                icon: Icon(Icons.close_rounded, color: context.textSub, size: 20),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ]),
            const SizedBox(height: 14),
            Container(
              height: 42,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: borderColor)),
              child: TabBar(
                controller: _tabController,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
                labelColor: Colors.white,
                unselectedLabelColor: context.textSub,
                labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                tabs: [
                  Tab(text: 'Lokal (${_localBackups.length})'),
                  Tab(text: 'Cloud (${_cloudBackups.length})'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  LocalBackupTabView(
                    backups: _localBackups,
                    summary: _summary,
                    isLoading: _isLoading,
                    isProcessing: _isProcessing,
                    onCreate: _handleCreateLocal,
                    onRestore: _handleRestoreLocal,
                    onDelete: (b) async {
                      await BackupService.deleteBackup(b.path);
                      _loadData();
                    },
                  ),
                  CloudBackupTabView(
                    backups: _cloudBackups,
                    isLoading: _isLoading,
                    isProcessing: _isProcessing,
                    onCreate: _handleCreateCloud,
                    onRestore: _handleRestoreCloud,
                    onDelete: (b) async {
                      await SupabaseBackupService.deleteCloudBackup(b.id);
                      _loadData();
                    },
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
