import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/product/domain/models/product_unit_model.dart';

class PurchaseUnitSelectorChips extends StatelessWidget {
  final ProductModel product;
  final ProductUnitModel? selectedUnit;
  final ValueChanged<ProductUnitModel?> onUnitSelected;

  const PurchaseUnitSelectorChips({
    super.key,
    required this.product,
    required this.selectedUnit,
    required this.onUnitSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final units = product.units;

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _buildChip(
          label: 'Dasar (${product.baseUnit})',
          isSelected: selectedUnit == null,
          isDark: isDark,
          onTap: () => onUnitSelected(null),
        ),
        ...units.map((u) => _buildChip(
              label: '${u.unitName} (${u.conversionFactor.toStringAsFixed(0)} ${product.baseUnit})',
              isSelected: selectedUnit?.id == u.id,
              isDark: isDark,
              onTap: () => onUnitSelected(u),
            )),
      ],
    );
  }

  Widget _buildChip({
    required String label,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? Colors.white : (isDark ? const Color(0xFFCBD5E1) : AppColors.textPrimary),
        ),
      ),
      selected: isSelected,
      selectedColor: AppColors.primary,
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      side: BorderSide(
        color: isSelected ? AppColors.primary : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
      ),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      onSelected: (selected) {
        if (selected) onTap();
      },
    );
  }
}
