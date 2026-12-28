import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/report/data/daos/store_expense_dao.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';

class StoreExpensesSheet extends ConsumerStatefulWidget {
  const StoreExpensesSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const StoreExpensesSheet(),
    );
  }

  @override
  ConsumerState<StoreExpensesSheet> createState() => _StoreExpensesSheetState();
}

class _StoreExpensesSheetState extends ConsumerState<StoreExpensesSheet> {
  static const _categories = ['Plastik/Kemasan', 'Listrik/Air', 'Bensin/Antar', 'Gaji', 'Lainnya'];
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  String _category = _categories.first;
  List<StoreExpenseModel> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    final rs = ref.read(reportControllerProvider);
    final db = await AppDatabase.instance.database;
    final list = await const StoreExpenseDao().getByPeriod(db, storeId: storeId, startDate: rs.startDate, endDate: rs.endDate);
    if (!mounted) return;
    setState(() { _items = list; _loading = false; });
  }

  Future<void> _addExpense() async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    final title = _titleCtrl.text.trim();
    final amount = CurrencyFormatter.parse(_amountCtrl.text);
    if (title.isEmpty || amount <= 0) {
      AppToast.showWarning(context, 'Isi keterangan dan nominal pengeluaran');
      return;
    }
    final db = await AppDatabase.instance.database;
    await const StoreExpenseDao().insert(db, storeId: storeId, title: title, category: _category, amount: amount);
    _titleCtrl.clear();
    _amountCtrl.clear();
    if (mounted) AppToast.showSuccess(context, 'Pengeluaran dicatat');
    await _load();
  }

  Future<void> _deleteExpense(String id) async {
    final db = await AppDatabase.instance.database;
    await const StoreExpenseDao().delete(db, id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = context.isDark ? const Color(0xFF334155) : AppColors.border;
    final total = _items.fold<double>(0.0, (acc, e) => acc + e.amount);
    final df = DateFormat('dd MMM, HH:mm');
    final periodLabel = ref.watch(reportControllerProvider).selectedFilter.label;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: borderColor, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Pengeluaran Toko', style: AppTypography.headingSmall.copyWith(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
                Text('$periodLabel • Total ${CurrencyFormatter.format(total)}', style: TextStyle(fontSize: 11.5, color: context.textSub)),
              ])),
              IconButton(icon: Icon(Icons.close_rounded, color: context.textSub), onPressed: () => Navigator.of(context).pop()),
            ]),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: borderColor)),
              child: Column(children: [
                TextField(
                  controller: _titleCtrl,
                  style: TextStyle(fontSize: 12.5, color: context.textMain),
                  decoration: InputDecoration(labelText: 'Keterangan', hintText: 'Contoh: Beli plastik kresek', isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _amountCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [CurrencyTextInputFormatter()],
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain),
                      decoration: InputDecoration(labelText: 'Nominal', prefixText: 'Rp ', isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _category,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: 'Kategori', isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                      items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (v) => setState(() => _category = v ?? _categories.first),
                    ),
                  ),
                ]),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _addExpense,
                    icon: const Icon(Icons.add_rounded, size: 17, color: Colors.white),
                    label: const Text('Catat Pengeluaran', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _items.isEmpty
                      ? Center(child: Text('Belum ada pengeluaran di periode ini', style: TextStyle(fontSize: 12, color: context.textSub)))
                      : ListView.builder(
                          itemCount: _items.length,
                          itemBuilder: (_, i) {
                            final e = _items[i];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: borderColor)),
                              child: Row(children: [
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(e.title, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  Text('${e.category} • ${df.format(e.createdAt)}', style: TextStyle(fontSize: 10.5, color: context.textSub)),
                                ])),
                                Text(CurrencyFormatter.format(e.amount), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFFDC2626))),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
                                  onPressed: () => _deleteExpense(e.id),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                                ),
                              ]),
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
