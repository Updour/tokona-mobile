import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/product/data/daos/stock_batch_dao.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/settings/data/services/audit_log_service.dart';
import 'package:tokona/features/settings/domain/models/audit_log_model.dart';
import 'package:tokona/features/settings/presentation/widgets/hpp_simulation_sheet.dart';

class SyncHppSheet extends ConsumerStatefulWidget {
  const SyncHppSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SyncHppSheet(),
    );
  }

  @override
  ConsumerState<SyncHppSheet> createState() => _SyncHppSheetState();
}

class _SyncHppSheetState extends ConsumerState<SyncHppSheet> {
  static const _backupKey = 'last_hpp_backup';
  bool _hasBackup = false;
  bool _busy = false;
  String? _reportMessage;

  @override
  void initState() {
    super.initState();
    _checkBackup();
  }

  Future<void> _checkBackup() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _hasBackup = prefs.containsKey(_backupKey));
  }

  Future<void> _runSync() async {
    setState(() {
      _busy = true;
      _reportMessage = null;
    });
    final db = await AppDatabase.instance.database;
    final rows = await db.rawQuery('''
      SELECT pi.product_id,
             SUM(pi.subtotal * CASE WHEN p.total_amount > 0 THEN MAX(0.0, p.total_amount + p.service_fee + p.shipping_fee - p.shipping_discount - p.voucher_discount) / p.total_amount ELSE 1.0 END) as total_cost,
             SUM(pi.quantity * COALESCE(pi.conversion_factor, 1.0)) as total_qty
      FROM purchase_items pi
      INNER JOIN purchases p ON p.id = pi.purchase_id
      WHERE p.status = 'received' AND p.purchase_type != 'co_order'
      GROUP BY pi.product_id HAVING total_qty > 0
    ''');

    final backup = <String, double>{};
    final skippedNames = <String>[];
    int updated = 0;
    final now = DateTime.now().toIso8601String();
    for (final r in rows) {
      final pid = r['product_id'] as String;
      final avg = ((r['total_cost'] as num).toDouble() / (r['total_qty'] as num).toDouble()).roundToDouble();
      final prodRows = await db.query('products', columns: ['store_id', 'name', 'stock_base', 'base_cost_price', 'base_selling_price'], where: 'id = ?', whereArgs: [pid], limit: 1);
      if (prodRows.isEmpty) continue;
      final name = prodRows.first['name']?.toString() ?? 'Produk';
      final oldHpp = (prodRows.first['base_cost_price'] as num?)?.toDouble() ?? 0.0;
      final sellPrice = (prodRows.first['base_selling_price'] as num?)?.toDouble() ?? 0.0;
      if ((oldHpp - avg).abs() < 1.0) continue;
      if (sellPrice > 0 && avg >= sellPrice) {
        skippedNames.add('$name (HPP ${avg.toInt()} >= Jual ${sellPrice.toInt()})');
        continue;
      }

      backup[pid] = oldHpp;
      await db.update('products', {'base_cost_price': avg, 'updated_at': now}, where: 'id = ?', whereArgs: [pid]);
      await db.rawUpdate('UPDATE product_units SET cost_price = ROUND(? * conversion_factor), updated_at = ? WHERE product_id = ?', [avg, now, pid]);
      try {
        await db.insert('stock_mutations', {
          'id': 'MUT-${DateTime.now().microsecondsSinceEpoch}-$updated',
          'store_id': prodRows.first['store_id'],
          'product_id': pid,
          'type': 'adjustment',
          'quantity': 0.0,
          'previous_stock': prodRows.first['stock_base'] ?? 0.0,
          'current_stock': prodRows.first['stock_base'] ?? 0.0,
          'reason': 'hpp_recalc',
          'notes': 'Sync HPP Rata-Rata (HPP: ${oldHpp.toInt()} -> ${avg.toInt()})',
          'created_at': now,
        });
      } catch (_) {}
      updated++;
    }

    if (backup.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_backupKey, jsonEncode(backup));
      final auth = ref.read(authProvider);
      if (auth.currentStore != null) {
        await AuditLogService.log(
          storeId: auth.currentStore!.id,
          userId: auth.currentUser?.id ?? '',
          userName: auth.currentUser?.fullName ?? 'Admin/Owner',
          userRole: auth.currentUser?.role.label ?? 'Admin',
          actionType: AuditActionType.inventory,
          title: 'Sync HPP Rata-Rata ($updated produk)',
          description: 'Menghitung ulang HPP rata-rata dari riwayat pembelian aktif',
        );
      }
    }

    if (!mounted) return;
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId != null && updated > 0) await ref.read(productListProvider.notifier).loadProducts(storeId);
    if (!mounted) return;
    final summary = skippedNames.isEmpty
        ? '$updated produk diperbarui HPP-nya.'
        : '$updated diperbarui, ${skippedNames.length} dilewati (HPP >= harga jual):\n${skippedNames.take(5).join('\n')}';
    setState(() {
      _busy = false;
      _hasBackup = backup.isNotEmpty || _hasBackup;
      _reportMessage = summary;
    });
    AppToast.showSuccess(context, updated > 0 ? '$updated produk diperbarui' : 'Tidak ada HPP yang berubah');
  }

  Future<void> _runBackfillFifo() async {
    setState(() {
      _busy = true;
      _reportMessage = null;
    });
    final db = await AppDatabase.instance.database;
    final storeId = ref.read(authProvider).currentStore?.id;
    final count = await const StockBatchDao().backfillFromPurchases(db, storeId: storeId);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _reportMessage = 'Berhasil membangun ulang $count batch FIFO dari riwayat pembelian aktif.';
    });
    AppToast.showSuccess(context, '$count batch FIFO siap digunakan');
  }

  Future<void> _runRevert() async {
    setState(() => _busy = true);
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_backupKey);
    if (raw == null) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    final map = (jsonDecode(raw) as Map<String, dynamic>).map((k, v) => MapEntry(k, (v as num).toDouble()));
    final db = await AppDatabase.instance.database;
    final now = DateTime.now().toIso8601String();
    for (final e in map.entries) {
      await db.update('products', {'base_cost_price': e.value, 'updated_at': now}, where: 'id = ?', whereArgs: [e.key]);
      await db.rawUpdate('UPDATE product_units SET cost_price = ROUND(? * conversion_factor), updated_at = ? WHERE product_id = ?', [e.value, now, e.key]);
    }
    await prefs.remove(_backupKey);

    final auth = ref.read(authProvider);
    if (auth.currentStore != null) {
      await AuditLogService.log(
        storeId: auth.currentStore!.id,
        userId: auth.currentUser?.id ?? '',
        userName: auth.currentUser?.fullName ?? 'Admin/Owner',
        userRole: auth.currentUser?.role.label ?? 'Admin',
        actionType: AuditActionType.inventory,
        title: 'Revert HPP (${map.length} produk)',
        description: 'Mengembalikan HPP produk ke nilai sebelum Sync HPP terakhir',
      );
    }

    if (!mounted) return;
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId != null) await ref.read(productListProvider.notifier).loadProducts(storeId);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _hasBackup = false;
      _reportMessage = '${map.length} produk dikembalikan ke HPP sebelumnya.';
    });
    AppToast.showSuccess(context, '${map.length} produk dikembalikan ke HPP sebelumnya');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(28))),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 16),
            Text('Sync, FIFO & Simulasi HPP', style: AppTypography.headingMedium),
            const SizedBox(height: 4),
            Text('Hitung ulang HPP rata-rata, bangun batch FIFO, atau simulasi perbandingan.', style: TextStyle(fontSize: 12, color: context.textSub)),
            if (_busy) ...[const SizedBox(height: 12), const LinearProgressIndicator()],
            if (_reportMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                child: Text(_reportMessage!, style: TextStyle(fontSize: 11.5, color: context.textMain)),
              ),
            ],
            const SizedBox(height: 14),
            _actionTile(icon: Icons.sync_rounded, color: const Color(0xFFEA580C), title: 'Sync HPP Rata-Rata', subtitle: 'Hitung ulang HPP bersih dari pembelian aktif & tampilkan yang dilewati.', onTap: _busy ? null : _runSync),
            const SizedBox(height: 10),
            _actionTile(icon: Icons.layers_rounded, color: const Color(0xFF059669), title: 'Bangun Ulang Batch FIFO', subtitle: 'Isi ulang tabel batch HPP dari riwayat pembelian aktif.', onTap: _busy ? null : _runBackfillFifo),
            const SizedBox(height: 10),
            _actionTile(icon: Icons.calculate_outlined, color: const Color(0xFF6366F1), title: 'Simulasi Average vs FIFO', subtitle: 'Bandingkan modal terjual, laba, dan nilai sisa stok.', onTap: () => HppSimulationSheet.show(context)),
            const SizedBox(height: 10),
            _actionTile(icon: Icons.restore_rounded, color: _hasBackup ? const Color(0xFF0284C7) : AppColors.textMuted, title: 'Revert HPP Sebelumnya', subtitle: _hasBackup ? 'Kembalikan HPP produk ke nilai sebelum Sync.' : 'Belum ada cadangan Sync HPP.', onTap: (_busy || !_hasBackup) ? null : _runRevert),
          ],
        ),
      ),
    );
  }

  Widget _actionTile({required IconData icon, required Color color, required String title, required String subtitle, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withValues(alpha: 0.25))),
        child: Row(
          children: [
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 20)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: onTap == null ? AppColors.textMuted : context.textMain)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 11, color: context.textSub)),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
