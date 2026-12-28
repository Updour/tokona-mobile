import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/product/data/schemas/stock_batch_schema.dart';

class StockBatchLogSheet extends StatefulWidget {
  final String? productId;
  final String? productName;

  const StockBatchLogSheet({super.key, this.productId, this.productName});

  static Future<void> show(BuildContext context, {String? productId, String? productName}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StockBatchLogSheet(productId: productId, productName: productName),
    );
  }

  @override
  State<StockBatchLogSheet> createState() => _StockBatchLogSheetState();
}

class _StockBatchLogSheetState extends State<StockBatchLogSheet> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final db = await AppDatabase.instance.database;
      await db.execute(StockBatchSchema.createTable);
      final where = widget.productId != null ? 'WHERE b.product_id = ?' : '';
      final args = widget.productId != null ? [widget.productId] : [];
      final res = await db.rawQuery('''
        SELECT b.*, p.name AS product_name, p.base_unit AS base_unit
        FROM ${StockBatchSchema.tableName} b
        LEFT JOIN products p ON p.id = b.product_id
        $where
        ORDER BY b.created_at DESC
        LIMIT 100
      ''', args);
      if (mounted) {
        setState(() {
          _rows = res;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd MMM yyyy, HH:mm');
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Log Batch & HPP', style: AppTypography.headingMedium),
                    if (widget.productName != null)
                      Text(widget.productName!, style: TextStyle(fontSize: 12, color: context.textSub)),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.close_rounded, color: context.textSub),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2.5))
                : _rows.isEmpty
                    ? Center(child: Text('Belum ada catatan batch HPP', style: TextStyle(color: context.textSub, fontSize: 12.5)))
                    : ListView.builder(
                        itemCount: _rows.length,
                        itemBuilder: (_, i) {
                          final r = _rows[i];
                          final qty = (r['qty_remaining'] as num).toDouble();
                          final cost = (r['unit_cost'] as num).toDouble();
                          final dt = DateTime.tryParse(r['created_at']?.toString() ?? '') ?? DateTime.now();
                          final unit = r['base_unit']?.toString() ?? 'Pcs';
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: context.subtleBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(r['product_name']?.toString() ?? 'Produk', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.textMain)),
                                      const SizedBox(height: 2),
                                      Text('${r['invoice_number'] ?? '-'} • ${df.format(dt)}', style: TextStyle(fontSize: 10.5, color: context.textSub)),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('${qty.toStringAsFixed(0)} $unit', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: qty > 0 ? const Color(0xFF059669) : AppColors.textMuted)),
                                    Text(CurrencyFormatter.format(cost), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: context.textSub)),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
