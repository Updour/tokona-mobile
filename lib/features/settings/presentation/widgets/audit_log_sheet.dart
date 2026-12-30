import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/pos/presentation/controllers/sale_history_controller.dart';
import 'package:tokona/features/settings/data/services/audit_log_service.dart';
import 'package:tokona/features/settings/domain/models/audit_log_model.dart';

class AuditLogSheet extends ConsumerStatefulWidget {
  const AuditLogSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AuditLogSheet(),
    );
  }

  @override
  ConsumerState<AuditLogSheet> createState() => _AuditLogSheetState();
}

class _AuditLogSheetState extends ConsumerState<AuditLogSheet> {
  AuditActionType? _selectedFilter;
  List<AuditLogModel> _allLogs = const [];
  bool _isLoading = true;
  bool _isSyncingCloud = false;

  @override
  void initState() {
    super.initState();
    _loadLogs();
    _autoSyncCloud();
  }

  Future<void> _loadLogs({bool force = false}) async {
    final logs = await AuditLogService.getLogs(forceReload: force);
    if (!mounted) return;
    setState(() {
      _allLogs = logs;
      _isLoading = false;
    });
  }

  Future<void> _autoSyncCloud() async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    setState(() => _isSyncingCloud = true);
    final count = await AuditLogService.syncCloudLogs(storeId);
    if (!mounted) return;
    setState(() => _isSyncingCloud = false);
    if (count > 0) {
      await _loadLogs();
      if (mounted) AppToast.showSuccess(context, '$count log baru dari Cloud');
    }
  }

  List<AuditLogModel> get _filteredLogs => _selectedFilter == null
      ? _allLogs
      : _allLogs.where((l) => l.actionType == _selectedFilter).toList();

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final logs = _filteredLogs;
    final salesState = ref.watch(saleHistoryControllerProvider);
    final now = DateTime.now();
    final todaySales = salesState.sales
        .where((s) => !s.isVoided && s.createdAt.year == now.year && s.createdAt.month == now.month && s.createdAt.day == now.day)
        .toList();
    final todayOmset = todaySales.fold<double>(0, (sum, s) => sum + s.finalAmount);

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: const Color(0xFFD97706).withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(11)),
                  child: Icon(Icons.history_toggle_off_rounded, color: isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706), size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Log Aktivitas', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
                      Text('${logs.length} aktivitas tercatat', style: TextStyle(fontSize: 11, color: context.textSub)),
                    ],
                  ),
                ),
                if (_isSyncingCloud)
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: accent)))
                else
                  IconButton(icon: Icon(Icons.cloud_sync_rounded, color: accent, size: 21), tooltip: 'Sync Cloud', onPressed: _autoSyncCloud),
                IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close_rounded, size: 20, color: context.textSub)),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: border)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Hari Ini', style: TextStyle(fontSize: 10, color: context.textSub, fontWeight: FontWeight.w600)),
                      Text('${todaySales.length} nota • ${CurrencyFormatter.format(todayOmset)}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: accent), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                  Container(width: 1, height: 26, color: border),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Terakhir', style: TextStyle(fontSize: 10, color: context.textSub, fontWeight: FontWeight.w600)),
                      Text(
                        _allLogs.isNotEmpty ? '${DateFormat('HH:mm').format(_allLogs.first.timestamp)} • ${_allLogs.first.userName}' : 'Belum ada',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: context.textMain),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ]),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 32,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  _chip('Semua', null, border),
                  _chip('Transaksi', AuditActionType.transaction, border),
                  _chip('Restok', AuditActionType.purchase, border),
                  _chip('Stok', AuditActionType.inventory, border),
                  _chip('Produk', AuditActionType.product, border),
                  _chip('Kas', AuditActionType.finance, border),
                  _chip('Login', AuditActionType.auth, border),
                  _chip('Pairing', AuditActionType.pairing, border),
                  _chip('Shift', AuditActionType.shift, border),
                  _chip('Izin', AuditActionType.rbac, border),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : logs.isEmpty
                      ? _buildEmptyState()
                      : ListView.separated(
                          physics: const BouncingScrollPhysics(),
                          itemCount: logs.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, idx) => _buildLogItem(logs[idx], border),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, AuditActionType? type, Color border) {
    final active = _selectedFilter == type;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => _selectedFilter = type),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.primary : context.subtleBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: active ? AppColors.primary : border),
          ),
          child: Text(label, style: TextStyle(fontSize: 11, fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: active ? Colors.white : context.textSub)),
        ),
      ),
    );
  }

  Widget _buildEmptyState() => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.history_rounded, size: 42, color: context.textSub.withValues(alpha: 0.7)),
              const SizedBox(height: 8),
              Text('Belum ada aktivitas', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: context.textMain)),
              const SizedBox(height: 3),
              Text('Log muncul otomatis saat kasir login, transaksi, atau restok.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: context.textSub)),
            ],
          ),
        ),
      );

  Widget _buildLogItem(AuditLogModel log, Color border) {
    final isDark = context.isDark;
    final (icon, color) = _resolveStyle(log.actionType);
    final fg = isDark ? Color.lerp(color, Colors.white, 0.24)! : color;
    final timeStr = DateFormat('HH:mm • dd MMM', 'id_ID').format(log.timestamp);

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(13), border: Border.all(color: border, width: 0.9)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: color.withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: fg, size: 17),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(log.title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 6),
                    Text(timeStr, style: TextStyle(fontSize: 10, color: context.textSub)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(log.description, style: TextStyle(fontSize: 11, color: context.textSub, height: 1.3), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: context.surfaceColor, borderRadius: BorderRadius.circular(6), border: Border.all(color: border, width: 0.7)),
                      child: Text(log.userName, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: context.textSub)),
                    ),
                    if (log.deviceTag?.isNotEmpty == true) ...[
                      const SizedBox(width: 6),
                      Flexible(child: Text(log.deviceTag!, style: TextStyle(fontSize: 9.5, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  (IconData, Color) _resolveStyle(AuditActionType type) {
    switch (type) {
      case AuditActionType.pairing: return (Icons.qr_code_scanner_rounded, const Color(0xFF0F766E));
      case AuditActionType.auth: return (Icons.lock_outline_rounded, const Color(0xFF2563EB));
      case AuditActionType.transaction: return (Icons.receipt_long_rounded, const Color(0xFF16A34A));
      case AuditActionType.shift: return (Icons.storefront_rounded, const Color(0xFFD97706));
      case AuditActionType.rbac: return (Icons.shield_outlined, const Color(0xFF7C3AED));
      case AuditActionType.inventory: return (Icons.inventory_2_outlined, const Color(0xFF0284C7));
      case AuditActionType.product: return (Icons.shopping_bag_outlined, const Color(0xFF0F766E));
      case AuditActionType.purchase: return (Icons.local_shipping_outlined, const Color(0xFF7C3AED));
      case AuditActionType.finance: return (Icons.account_balance_wallet_outlined, const Color(0xFF059669));
      case AuditActionType.security: return (Icons.fingerprint_rounded, const Color(0xFFDC2626));
    }
  }
}
