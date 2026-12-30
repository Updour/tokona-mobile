import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/supplier/data/daos/supplier_debt_dao.dart';

class SupplierDebtSheet extends ConsumerStatefulWidget {
  const SupplierDebtSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const SupplierDebtSheet(),
      );

  @override
  ConsumerState<SupplierDebtSheet> createState() => _SupplierDebtSheetState();
}

class _SupplierDebtSheetState extends ConsumerState<SupplierDebtSheet> {
  bool _loading = true;
  List<SupplierDebtItem> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    final db = await AppDatabase.instance.database;
    final list = await const SupplierDebtDao().getAll(db, storeId: storeId);
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  Future<void> _openAddDialog() async {
    final nameCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime due = DateTime.now().add(const Duration(days: 14));

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final isDark = ctx.isDark;
          final border = isDark ? Colors.white12 : AppColors.border;
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                decoration: BoxDecoration(color: ctx.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Catat Hutang Supplier', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ctx.textMain)),
                    const SizedBox(height: 12),
                    TextField(controller: nameCtrl, style: TextStyle(color: ctx.textMain), decoration: InputDecoration(labelText: 'Nama Supplier / Distributor', isDense: true, filled: true, fillColor: ctx.subtleBg, border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: BorderSide(color: border)))),
                    const SizedBox(height: 10),
                    TextField(controller: amtCtrl, keyboardType: TextInputType.number, inputFormatters: [CurrencyTextInputFormatter()], style: TextStyle(color: ctx.textMain, fontWeight: FontWeight.w700), decoration: InputDecoration(labelText: 'Nominal Hutang (Rp)', prefixText: 'Rp ', isDense: true, filled: true, fillColor: ctx.subtleBg, border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: BorderSide(color: border)))),
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(context: ctx, initialDate: due, firstDate: DateTime.now().subtract(const Duration(days: 30)), lastDate: DateTime.now().add(const Duration(days: 365)));
                        if (picked != null) setS(() => due = picked);
                      },
                      borderRadius: BorderRadius.circular(11),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                        decoration: BoxDecoration(color: ctx.subtleBg, borderRadius: BorderRadius.circular(11), border: Border.all(color: border)),
                        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Text('Jatuh Tempo', style: TextStyle(fontSize: 12, color: ctx.textSub)),
                          Text(DateFormat('dd MMM yyyy').format(due), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: ctx.textMain)),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(controller: noteCtrl, style: TextStyle(color: ctx.textMain), decoration: InputDecoration(labelText: 'Catatan (opsional)', isDense: true, filled: true, fillColor: ctx.subtleBg, border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: BorderSide(color: border)))),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal'))),
                      const SizedBox(width: 10),
                      Expanded(child: ElevatedButton(onPressed: () => Navigator.pop(ctx, true), style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white), child: const Text('Simpan'))),
                    ]),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (saved == true && mounted) {
      final name = nameCtrl.text.trim();
      final amt = CurrencyFormatter.parse(amtCtrl.text);
      final storeId = ref.read(authProvider).currentStore?.id;
      if (name.isNotEmpty && amt > 0 && storeId != null) {
        final db = await AppDatabase.instance.database;
        await const SupplierDebtDao().insert(db, storeId: storeId, supplierName: name, amount: amt, dueDate: due, notes: noteCtrl.text);
        await _load();
        if (mounted) AppToast.showSuccess(context, 'Hutang supplier dicatat');
      }
    }
    nameCtrl.dispose();
    amtCtrl.dispose();
    noteCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final amber = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    final red = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    final totalUnpaid = _items.where((e) => !e.isPaid).fold<double>(0, (s, e) => s + e.amount);
    final df = DateFormat('dd MMM yyyy');

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Hutang Supplier (AP)', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: context.textMain)),
                Text('Total belum lunas: ${CurrencyFormatter.format(totalUnpaid)}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: totalUnpaid > 0 ? red : context.textSub)),
              ])),
              TextButton(
                onPressed: _openAddDialog,
                style: TextButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)), minimumSize: Size.zero),
                child: const Text('Catat', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
              IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close_rounded, color: context.textSub)),
            ]),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
            else if (_items.isEmpty)
              Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14)), child: Text('Belum ada catatan hutang supplier.', style: TextStyle(fontSize: 12, color: context.textSub), textAlign: TextAlign.center))
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final d = _items[i];
                    final statusColor = d.isPaid ? green : (d.isOverdue ? red : amber);
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: border)),
                      child: Row(
                        children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(d.supplierName, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: context.textMain)),
                            Text('Jatuh tempo ${df.format(d.dueDate)} • ${d.isPaid ? 'Lunas' : (d.isOverdue ? 'Telat' : 'Aktif')}', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: statusColor)),
                            if (d.notes != null) Text(d.notes!, style: TextStyle(fontSize: 10.5, color: context.textSub)),
                          ])),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text(CurrencyFormatter.format(d.amount), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: d.isPaid ? context.textSub : context.textMain)),
                            if (!d.isPaid)
                              TextButton(
                                onPressed: () async {
                                  final db = await AppDatabase.instance.database;
                                  await const SupplierDebtDao().markPaid(db, id: d.id);
                                  await _load();
                                  if (context.mounted) AppToast.showSuccess(context, 'Hutang ditandai lunas');
                                },
                                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                child: Text('Tandai Lunas', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: green)),
                              ),
                          ]),
                        ],
                      ),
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
