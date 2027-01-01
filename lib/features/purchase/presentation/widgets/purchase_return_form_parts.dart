import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/purchase/domain/models/purchase_item_model.dart';
import 'package:tokona/features/purchase/domain/models/purchase_return_model.dart';

Widget buildReturnWindowBanner(BuildContext context, int daysLeft, int limit) {
  final inWindow = daysLeft >= 0;
  final color = inWindow ? AppColors.success : AppColors.error;
  final msg = inWindow
      ? 'Masa garansi retur: Sisa $daysLeft hari (batas $limit hari)'
      : 'Batas retur $limit hari telah berakhir (lewat ${-daysLeft} hari). Retur tidak dapat diajukan.';
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withValues(alpha: 0.35)),
    ),
    child: Text(msg, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: color)),
  );
}

Widget buildReturnSoldBanner(BuildContext context) {
  return Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.error.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
    ),
    child: const Text(
      'Semua barang pada faktur ini sudah terjual di kasir sehingga tidak dapat diretur.',
      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.error),
    ),
  );
}

Widget buildReturnTypeCard(
  BuildContext context, {
  required PurchaseReturnType type,
  required PurchaseReturnType selected,
  required String subtitle,
  required Color accent,
  required Color border,
  required VoidCallback onTap,
}) {
  final active = selected == type;
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: active ? accent.withValues(alpha: 0.12) : context.subtleBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: active ? accent : border, width: active ? 1.4 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(type.label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: active ? accent : context.textMain)),
          const SizedBox(height: 2),
          Text(subtitle, style: TextStyle(fontSize: 10.5, color: context.textSub)),
        ],
      ),
    ),
  );
}

Widget buildReturnItemTile(
  BuildContext context, {
  required PurchaseItemModel item,
  required double maxQty,
  required double currentQty,
  required double netUnitCost,
  required Color border,
  required Color accent,
  required VoidCallback onDecrement,
  required VoidCallback onIncrement,
}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: context.subtleBg,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: border),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.productName ?? 'Produk', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text('Belum terjual: ${maxQty.toStringAsFixed(0)} Pcs • ${CurrencyFormatter.format(netUnitCost)}/pcs', style: TextStyle(fontSize: 10.5, color: context.textSub)),
            ],
          ),
        ),
        IconButton(
          onPressed: currentQty > 0 ? onDecrement : null,
          icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
        Text(currentQty.toStringAsFixed(0), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: accent)),
        IconButton(
          onPressed: currentQty < maxQty ? onIncrement : null,
          icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
      ],
    ),
  );
}

Widget buildRefundOnlyStockToggle(
  BuildContext context, {
  required bool value,
  required Color accent,
  required Color border,
  required ValueChanged<bool> onChanged,
}) =>
    Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Kurangi Stok Barang', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain)),
            Text(value ? 'Barang rusak/kurang (stok berkurang)' : 'Potongan harga (barang tetap dijual)', style: TextStyle(fontSize: 10.5, color: context.textSub)),
          ]),
        ),
        Switch.adaptive(value: value, activeTrackColor: accent, onChanged: onChanged),
      ]),
    );
