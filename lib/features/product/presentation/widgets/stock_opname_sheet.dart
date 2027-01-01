import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/core/widgets/modern_sheet_widgets.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/report/data/daos/accounting_journal_dao.dart';
import 'package:tokona/features/report/domain/models/accounting_journal_models.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';

class StockOpnameSheet extends ConsumerStatefulWidget {
  const StockOpnameSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const StockOpnameSheet(),
      );

  @override
  ConsumerState<StockOpnameSheet> createState() => _StockOpnameSheetState();
}

class _StockOpnameSheetState extends ConsumerState<StockOpnameSheet> {
  final Map<String, TextEditingController> _ctrls = {};
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _reason = 'Selisih Hitung';
  bool _saving = false;

  static const _reasons = ['Selisih Hitung', 'Barang Rusak / Expired', 'Hilang / Susut', 'Koreksi Opname'];

  @override
  void dispose() {
    _searchCtrl.dispose();
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _ctrlFor(ProductModel p) {
    return _ctrls.putIfAbsent(p.id, () => TextEditingController(text: p.stockBase.toStringAsFixed(0)));
  }

  double _actualOf(ProductModel p) => double.tryParse(_ctrlFor(p).text.trim()) ?? p.stockBase;

  Future<void> _save(List<ProductModel> products) async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null || _saving) return;

    final changed = <({ProductModel p, double actual, double diff})>[];
    for (final p in products) {
      final actual = _actualOf(p).clamp(0.0, double.infinity);
      final diff = actual - p.stockBase;
      if (diff.abs() >= 0.01) changed.add((p: p, actual: actual, diff: diff));
    }
    if (changed.isEmpty) {
      AppToast.showWarning(context, 'Belum ada perubahan stok fisik');
      return;
    }

    setState(() => _saving = true);
    try {
      final db = await AppDatabase.instance.database;
      final now = DateTime.now();
      final nowIso = now.toIso8601String();
      final entries = <JournalEntry>[];

      await db.transaction((txn) async {
        for (final item in changed) {
          await txn.update(
            DatabaseTables.products,
            {DatabaseTables.columnProductStockBase: item.actual, DatabaseTables.columnUpdatedAt: nowIso},
            where: '${DatabaseTables.columnId} = ?',
            whereArgs: [item.p.id],
          );
          final val = (item.diff.abs() * item.p.baseCostPrice);
          if (val >= 1) {
            final isLoss = item.diff < 0;
            entries.add(JournalEntry(
              id: 'opn-${item.p.id}-${now.millisecondsSinceEpoch}',
              date: now,
              refNo: 'OPNAME',
              description: 'Opname ${item.p.name} ($_reason: ${item.diff > 0 ? '+' : ''}${item.diff.toStringAsFixed(0)} ${item.p.baseUnit})',
              source: 'OPNAME',
              lines: isLoss
                  ? [
                      JournalLine(accountCode: '6-100', accountName: 'Beban Operasional', debit: val),
                      JournalLine(accountCode: '1-300', accountName: 'Persediaan Stok', credit: val),
                    ]
                  : [
                      JournalLine(accountCode: '1-300', accountName: 'Persediaan Stok', debit: val),
                      JournalLine(accountCode: '4-350', accountName: 'Retur & Potongan Pembelian', credit: val),
                    ],
            ));
          }
        }
        if (entries.isNotEmpty) {
          await const AccountingJournalDao().saveImportedJournals(txn, storeId: storeId, entries: entries);
        }
      });

      await ref.read(productListProvider.notifier).loadProducts(storeId);
      ref.read(reportControllerProvider.notifier).loadReport(storeId);
      if (!mounted) return;
      AppToast.showSuccess(context, '${changed.length} produk disesuaikan & dicatat ke jurnal');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Gagal simpan opname: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productListProvider).products;
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty ? products : products.where((p) => p.name.toLowerCase().contains(q)).toList();

    int changedCount = 0;
    double netValueDiff = 0;
    for (final p in products) {
      final diff = _actualOf(p).clamp(0.0, double.infinity) - p.stockBase;
      if (diff.abs() >= 0.01) {
        changedCount++;
        netValueDiff += diff * p.baseCostPrice;
      }
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.90),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ModernSheetHeader(
                title: 'Stock Opname',
                subtitle: 'Sesuaikan stok fisik gudang & jurnal otomatis',
                icon: Icons.fact_check_outlined,
                onClose: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                style: TextStyle(fontSize: 13, color: context.textMain),
                decoration: InputDecoration(
                  hintText: 'Cari produk untuk opname...',
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: context.textSub),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _reasons.map((r) {
                    final active = _reason == r;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(r, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: active ? Colors.white : context.textMain)),
                        selected: active,
                        selectedColor: AppColors.primary,
                        backgroundColor: context.subtleBg,
                        side: BorderSide(color: active ? AppColors.primary : border),
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _reason = r),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? Center(child: Text('Tidak ada produk', style: TextStyle(color: context.textSub)))
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        itemCount: filtered.length,
                        itemBuilder: (_, idx) {
                          final p = filtered[idx];
                          final ctrl = _ctrlFor(p);
                          final diff = _actualOf(p).clamp(0.0, double.infinity) - p.stockBase;
                          final diffColor = diff > 0.01 ? AppColors.success : (diff < -0.01 ? AppColors.error : context.textSub);
                          return Container(
                            margin: const EdgeInsets.only(bottom: 7),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.name, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                                      Text('Sistem: ${p.stockBase.toStringAsFixed(0)} ${p.baseUnit} • Selisih: ${diff >= 0.01 ? '+' : ''}${diff.toStringAsFixed(0)}', style: TextStyle(fontSize: 11, color: diffColor, fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                                SizedBox(
                                  width: 72,
                                  child: TextField(
                                    controller: ctrl,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                    textAlign: TextAlign.center,
                                    onChanged: (_) => setState(() {}),
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: accent),
                                    decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 8)),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              if (changedCount > 0) ...[
                const SizedBox(height: 6),
                Text(
                  '$changedCount produk berubah • Dampak nilai stok: ${netValueDiff >= 0 ? '+' : ''}${CurrencyFormatter.format(netValueDiff)}',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: netValueDiff >= 0 ? AppColors.success : AppColors.error),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: _saving ? null : () => _save(products),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: Text(_saving ? 'Menyimpan...' : 'Simpan Penyesuaian Stok', style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
