import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/pos/domain/models/cart_item_model.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_manual_qty_dialog.dart';
import 'package:tokona/features/product/domain/models/product_unit_model.dart';

class PosCartItemTile extends StatelessWidget {
  final int index;
  final CartItemModel item;
  final ValueChanged<double> onUpdateQty;
  final ValueChanged<ProductUnitModel?> onChangeUnit;
  final ValueChanged<double?>? onUpdatePrice;
  final VoidCallback onRemove;

  const PosCartItemTile({
    super.key,
    required this.index,
    required this.item,
    required this.onUpdateQty,
    required this.onChangeUnit,
    this.onUpdatePrice,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
    final p = item.product;
    final hasEnoughStock = item.hasEnoughStock;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasEnoughStock ? AppColors.border : AppColors.error,
          width: hasEnoughStock ? 1.0 : 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: AppTypography.labelMedium.copyWith(fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    InkWell(
                      onTap: onUpdatePrice != null ? () => _showEditPriceDialog(context) : null,
                      borderRadius: BorderRadius.circular(6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${currency.format(item.unitPrice)} / ${item.unitName}',
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: 11.5,
                              fontWeight: item.isCustomPrice ? FontWeight.w700 : FontWeight.w500,
                              color: item.isCustomPrice ? AppColors.primary : null,
                            ),
                          ),
                          if (onUpdatePrice != null) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.edit_outlined, size: 12, color: AppColors.primary),
                          ],
                          if (item.isCustomPrice) ...[
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(color: AppColors.primaryContainer, borderRadius: BorderRadius.circular(4)),
                              child: const Text('Harga Khusus', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
                            ),
                          ] else if (item.hasTierDiscount) ...[
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(color: const Color(0xFFD1FAE5), borderRadius: BorderRadius.circular(4)),
                              child: const Text('Grosir', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFF047857))),
                            ),
                          ],
                          if (item.baseCostPrice > 0 && item.unitPrice < (item.baseCostPrice * item.conversionFactor)) ...[
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(4)),
                              child: const Text('Di bawah HPP', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFFDC2626))),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textMuted),
                onPressed: onRemove,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          if (item.nextPriceTier != null) ...[
            const SizedBox(height: 6),
            InkWell(
              onTap: () => onUpdateQty(item.nextPriceTier!.minQuantity),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFECFDF5), borderRadius: BorderRadius.circular(6)),
                child: Text(
                  'Beli ${item.nextPriceTier!.minQuantity % 1 == 0 ? item.nextPriceTier!.minQuantity.toInt() : item.nextPriceTier!.minQuantity} ${item.unitName} -> ${currency.format(item.nextPriceTier!.price)}/${item.unitName}',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF047857)),
                ),
              ),
            ),
          ],
          if (p.units.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildUnitSwitcher(p),
          ],
          if (!hasEnoughStock) ...[
            const SizedBox(height: 6),
            Text(
              'Stok kurang (sisa ${p.stockBase.toStringAsFixed(0)} ${p.baseUnit})',
              style: const TextStyle(color: AppColors.error, fontSize: 10, fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildQtyStepper(context),
              Text(
                currency.format(item.subtotal),
                style: AppTypography.headingSmall.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQtyStepper(BuildContext context) {
    final maxInUnit = item.conversionFactor > 0 ? (item.product.stockBase / item.conversionFactor) : item.product.stockBase;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _stepperButton(
            icon: Icons.remove,
            onTap: () => onUpdateQty(item.quantity - 1),
          ),
          InkWell(
            onTap: () async {
              final newQty = await PosManualQtyDialog.show(
                context,
                productName: item.product.name,
                unitName: item.unitName,
                initialQty: item.quantity,
                maxStock: maxInUnit,
              );
              if (newQty != null) onUpdateQty(newQty);
            },
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                item.quantity == item.quantity.roundToDouble()
                    ? item.quantity.toInt().toString()
                    : item.quantity.toString(),
                style: AppTypography.labelMedium.copyWith(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
            ),
          ),
          _stepperButton(
            icon: Icons.add,
            onTap: () => onUpdateQty(item.quantity + 1),
          ),
        ],
      ),
    );
  }

  Widget _stepperButton({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 16, color: AppColors.textPrimary),
      ),
    );
  }

  Widget _buildUnitSwitcher(dynamic p) {
    return Wrap(
      spacing: 6,
      children: [
        _unitChip(
          label: p.baseUnit,
          isSelected: item.selectedUnit == null,
          onTap: () => onChangeUnit(null),
        ),
        ...item.product.units.map(
          (u) => _unitChip(
            label: u.unitName,
            isSelected: item.selectedUnit?.id == u.id,
            onTap: () => onChangeUnit(u),
          ),
        ),
      ],
    );
  }

  Widget _unitChip({required String label, required bool isSelected, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 10, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500, color: isSelected ? AppColors.primaryDark : AppColors.textSecondary),
        ),
      ),
    );
  }

  void _showEditPriceDialog(BuildContext context) {
    final ctrl = TextEditingController(text: CurrencyFormatter.formatNumber(item.unitPrice));
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Ubah Harga (${item.unitName})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [CurrencyTextInputFormatter()],
          decoration: InputDecoration(labelText: 'Harga Jual / ${item.unitName}', prefixText: 'Rp ', isDense: true),
        ),
        actions: [
          if (item.isCustomPrice)
            TextButton(
              onPressed: () { Navigator.pop(ctx); onUpdatePrice?.call(null); },
              child: const Text('Reset', style: TextStyle(color: AppColors.error)),
            ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              final val = CurrencyFormatter.parse(ctrl.text);
              Navigator.pop(ctx);
              if (val > 0) onUpdatePrice?.call(val);
            },
            child: const Text('Terapkan'),
          ),
        ],
      ),
    );
  }
}
