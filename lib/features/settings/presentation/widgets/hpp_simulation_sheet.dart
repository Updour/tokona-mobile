import 'dart:math';
import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';

class HppSimulationSheet extends StatefulWidget {
  const HppSimulationSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HppSimulationSheet(),
    );
  }

  @override
  State<HppSimulationSheet> createState() => _HppSimulationSheetState();
}

class _HppSimulationSheetState extends State<HppSimulationSheet> {
  final _b1Qty = TextEditingController(text: '10');
  final _b1Cost = TextEditingController(text: '2000');
  final _b2Qty = TextEditingController(text: '10');
  final _b2Cost = TextEditingController(text: '2500');
  final _sellQty = TextEditingController(text: '12');
  final _sellPrice = TextEditingController(text: '3000');

  @override
  void dispose() {
    _b1Qty.dispose();
    _b1Cost.dispose();
    _b2Qty.dispose();
    _b2Cost.dispose();
    _sellQty.dispose();
    _sellPrice.dispose();
    super.dispose();
  }

  double _num(TextEditingController c) => double.tryParse(c.text.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;

  @override
  Widget build(BuildContext context) {
    final q1 = _num(_b1Qty);
    final c1 = _num(_b1Cost);
    final q2 = _num(_b2Qty);
    final c2 = _num(_b2Cost);
    final totalQty = q1 + q2;
    final sold = min(_num(_sellQty), totalQty);
    final price = _num(_sellPrice);
    final revenue = sold * price;

    final totalStockCost = (q1 * c1) + (q2 * c2);
    final avgUnitCost = totalQty > 0 ? (totalStockCost / totalQty) : 0.0;
    final avgCogs = sold * avgUnitCost;
    final avgProfit = revenue - avgCogs;
    final avgRemainVal = (totalQty - sold) * avgUnitCost;

    final takeB1 = min(sold, q1);
    final takeB2 = max(0.0, sold - takeB1);
    final fifoCogs = (takeB1 * c1) + (takeB2 * c2);
    final fifoProfit = revenue - fifoCogs;
    final fifoRemainVal = ((q1 - takeB1) * c1) + ((q2 - takeB2) * c2);
    final fifoBreakdown = [
      if (takeB1 > 0) '${takeB1.toStringAsFixed(0)}x @ ${CurrencyFormatter.format(c1)}',
      if (takeB2 > 0) '${takeB2.toStringAsFixed(0)}x @ ${CurrencyFormatter.format(c2)}',
    ].join(' + ');

    final diffProfit = fifoProfit - avgProfit;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + MediaQuery.of(context).viewInsets.bottom),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Text('Simulasi HPP Rata-Rata vs FIFO', style: AppTypography.headingMedium)),
                IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.of(context).pop()),
              ],
            ),
            Text('Ubah angka di bawah untuk melihat perbandingan modal & laba secara langsung.', style: TextStyle(fontSize: 11.5, color: context.textSub)),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                children: [
                  _inputPair('Batch 1 (Beli Awal)', _b1Qty, 'Qty', _b1Cost, 'Harga Beli / Unit'),
                  _inputPair('Batch 2 (Beli Berikutnya)', _b2Qty, 'Qty', _b2Cost, 'Harga Beli / Unit'),
                  _inputPair('Simulasi Penjualan', _sellQty, 'Qty Terjual', _sellPrice, 'Harga Jual / Unit'),
                  const SizedBox(height: 10),
                  _resultCard(
                    title: 'Metode Rata-Rata (Average)',
                    color: const Color(0xFF0284C7),
                    rows: [
                      MapEntry('HPP per Unit', CurrencyFormatter.format(avgUnitCost.roundToDouble())),
                      MapEntry('Total Modal Terjual (${sold.toStringAsFixed(0)} pcs)', CurrencyFormatter.format(avgCogs.roundToDouble())),
                      MapEntry('Laba Kotor', CurrencyFormatter.format(avgProfit.roundToDouble())),
                      MapEntry('Nilai Sisa Stok (${(totalQty - sold).toStringAsFixed(0)} pcs)', CurrencyFormatter.format(avgRemainVal.roundToDouble())),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _resultCard(
                    title: 'Metode FIFO (Masuk Dulu, Keluar Dulu)',
                    color: const Color(0xFF059669),
                    subtitle: fifoBreakdown.isEmpty ? 'Belum ada barang terjual' : 'Terpakai: $fifoBreakdown',
                    rows: [
                      MapEntry('Total Modal Terjual (${sold.toStringAsFixed(0)} pcs)', CurrencyFormatter.format(fifoCogs.roundToDouble())),
                      MapEntry('Laba Kotor', CurrencyFormatter.format(fifoProfit.roundToDouble())),
                      MapEntry('Nilai Sisa Stok (${(totalQty - sold).toStringAsFixed(0)} pcs)', CurrencyFormatter.format(fifoRemainVal.roundToDouble())),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFCD34D)),
                    ),
                    child: Text(
                      diffProfit.abs() < 1
                          ? 'Hasil laba Rata-Rata dan FIFO sama karena harga beli kedua batch sama.'
                          : diffProfit > 0
                              ? 'Selisih Laba: FIFO lebih tinggi ${CurrencyFormatter.format(diffProfit.roundToDouble())} karena stok lama yang lebih murah keluar lebih dulu.'
                              : 'Selisih Laba: Rata-Rata lebih tinggi ${CurrencyFormatter.format(diffProfit.abs().roundToDouble())} karena stok lama lebih mahal.',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF92400E)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _inputPair(String label, TextEditingController c1, String h1, TextEditingController c2, String h2) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: context.textMain)),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: c1,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: h1, isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: TextField(
                  controller: c2,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: h2, isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _resultCard({required String title, required Color color, String? subtitle, required List<MapEntry<String, String>> rows}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle, style: TextStyle(fontSize: 11, color: context.textSub)),
          ],
          const SizedBox(height: 8),
          ...rows.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: Text(e.key, style: TextStyle(fontSize: 11.5, color: context.textSub))),
                    Text(e.value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain)),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
