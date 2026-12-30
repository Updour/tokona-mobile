import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';

class ProductDetailQuickActions extends StatelessWidget {
  final VoidCallback? onQuickAdjust;
  final VoidCallback? onEdit;

  const ProductDetailQuickActions({
    super.key,
    this.onQuickAdjust,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final amber = isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;

    return Row(
      children: [
        if (onQuickAdjust != null)
          Expanded(
            child: ElevatedButton(
              onPressed: onQuickAdjust,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.20 : 0.14),
                foregroundColor: amber,
                elevation: 0,
                side: BorderSide(color: const Color(0xFFF59E0B).withValues(alpha: 0.35)),
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Kelola Stok & Harga', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ),
        if (onQuickAdjust != null && onEdit != null) const SizedBox(width: 8),
        if (onEdit != null)
          OutlinedButton(
            onPressed: onEdit,
            style: OutlinedButton.styleFrom(
              foregroundColor: accent,
              side: BorderSide(color: accent),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Edit Lengkap', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ),
      ],
    );
  }
}
