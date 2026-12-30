import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';

class StockProjectionCard extends StatelessWidget {
  final double currentStock;
  final double inputQty;
  final double calculatedStock;
  final String type;
  final String unit;

  const StockProjectionCard({
    super.key,
    required this.currentStock,
    required this.inputQty,
    required this.calculatedStock,
    required this.type,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final green = isDark ? const Color(0xFF4ADE80) : const Color(0xFF059669);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final deltaColor = type == 'in' ? green : AppColors.error;
    final finalColor = calculatedStock < 0 ? AppColors.error : accent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: 0.9),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildItem(context, 'Stok Awal', '${currentStock.toStringAsFixed(0)} $unit', context.textMain),
          Icon(Icons.arrow_forward_rounded, size: 15, color: context.textSub),
          _buildItem(context, 'Selisih', '${type == "in" ? "+" : "-"}${inputQty.toStringAsFixed(0)} $unit', deltaColor),
          Icon(Icons.arrow_forward_rounded, size: 15, color: context.textSub),
          _buildItem(context, 'Stok Akhir', '${calculatedStock.toStringAsFixed(0)} $unit', finalColor),
        ],
      ),
    );
  }

  Widget _buildItem(BuildContext context, String label, String value, Color valueColor) => Column(
        children: [
          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: context.textSub)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: valueColor)),
        ],
      );
}
