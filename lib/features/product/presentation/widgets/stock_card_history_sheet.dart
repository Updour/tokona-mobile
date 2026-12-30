import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/product/data/repositories/stock_repository.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/product/domain/models/stock_mutation_model.dart';
import 'package:tokona/features/product/presentation/widgets/product_procurement_history_tab.dart';
import 'package:tokona/features/product/presentation/widgets/stock_adjustment_sheet.dart';
import 'package:tokona/features/product/presentation/widgets/stock_mutation_tile.dart';

class StockCardHistorySheet extends ConsumerStatefulWidget {
  final ProductModel product;

  const StockCardHistorySheet({super.key, required this.product});

  static Future<void> show(BuildContext context, {required ProductModel product}) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => StockCardHistorySheet(product: product),
      );

  @override
  ConsumerState<StockCardHistorySheet> createState() => _StockCardHistorySheetState();
}

class _StockCardHistorySheetState extends ConsumerState<StockCardHistorySheet> {
  int _tab = 0;
  List<StockMutationModel> _mutations = const [];
  bool _isLoading = true;
  String _filter = 'Semua';

  @override
  void initState() {
    super.initState();
    _loadMutations();
  }

  Future<void> _loadMutations() async {
    setState(() => _isLoading = true);
    final list = await ref.read(stockRepositoryProvider).getMutationsByProduct(widget.product.id);
    if (!mounted) return;
    setState(() {
      _mutations = list;
      _isLoading = false;
    });
  }

  List<StockMutationModel> get _filteredList {
    if (_filter == 'Masuk') return _mutations.where((m) => m.isIn).toList();
    if (_filter == 'Keluar') return _mutations.where((m) => m.isOut).toList();
    return _mutations;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final stockStr = widget.product.stockBase % 1 == 0
        ? widget.product.stockBase.toInt().toString()
        : widget.product.stockBase.toStringAsFixed(1);

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: Column(
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(11)),
                  child: Icon(Icons.timeline_rounded, color: accent, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Siklus & Riwayat Stok', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(widget.product.name, style: TextStyle(fontSize: 11, color: context.textSub, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]),
                ),
                IconButton(icon: Icon(Icons.close_rounded, color: context.textSub, size: 20), onPressed: () => Navigator.of(context).pop()),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(3.5),
              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border, width: 0.8)),
              child: Row(
                children: [
                  Expanded(child: _tabBtn(0, 'Mutasi Stok')),
                  const SizedBox(width: 4),
                  Expanded(child: _tabBtn(1, 'Riwayat Belanja')),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (_tab == 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border, width: 0.9)),
                child: Row(
                  children: [
                    Icon(Icons.inventory_2_outlined, size: 17, color: accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Stok: $stockStr ${widget.product.baseUnit}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: context.textMain), overflow: TextOverflow.ellipsis),
                    ),
                    InkWell(
                      onTap: () async {
                        final res = await StockAdjustmentSheet.show(context, product: widget.product);
                        if (res == true) _loadMutations();
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(8)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.tune_rounded, size: 13, color: accent),
                          const SizedBox(width: 4),
                          Text('Opname', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent)),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 9),
              Row(
                children: ['Semua', 'Masuk', 'Keluar'].map((f) {
                  final active = _filter == f;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: InkWell(
                      onTap: () => setState(() => _filter = f),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5.5),
                        decoration: BoxDecoration(color: active ? AppColors.primary : context.subtleBg, borderRadius: BorderRadius.circular(18), border: Border.all(color: active ? AppColors.primary : border)),
                        child: Text(f, style: TextStyle(fontSize: 11, fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: active ? Colors.white : context.textSub)),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _loadMutations,
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                      : _filteredList.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.history_toggle_off_rounded, size: 40, color: context.textSub.withValues(alpha: 0.7)),
                                  const SizedBox(height: 8),
                                  Text('Belum ada mutasi stok', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: context.textMain)),
                                  const SizedBox(height: 2),
                                  Text('Penjualan, restok & opname tercatat otomatis di sini', style: TextStyle(fontSize: 11, color: context.textSub), textAlign: TextAlign.center),
                                ],
                              ),
                            )
                          : ListView.builder(
                              physics: const BouncingScrollPhysics(),
                              itemCount: _filteredList.length,
                              itemBuilder: (_, idx) => StockMutationTile(mutation: _filteredList[idx], baseUnit: widget.product.baseUnit),
                            ),
                ),
              ),
            ] else
              Expanded(child: ProductProcurementHistoryTab(productId: widget.product.id, productName: widget.product.name, baseUnit: widget.product.baseUnit)),
          ],
        ),
      ),
    );
  }

  Widget _tabBtn(int idx, String label) {
    final active = _tab == idx;
    return InkWell(
      onTap: () => setState(() => _tab = idx),
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: active ? context.surfaceColor : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: active ? [BoxShadow(color: Colors.black.withValues(alpha: context.isDark ? 0.24 : 0.05), blurRadius: 4)] : null,
        ),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(fontSize: 12, fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: active ? context.textMain : context.textSub)),
      ),
    );
  }
}
