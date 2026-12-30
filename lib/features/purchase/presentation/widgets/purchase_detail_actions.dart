import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';

class PurchaseDetailReceivedActions extends StatelessWidget {
  final VoidCallback onRevertToShipping;
  final VoidCallback onOpenReturn;

  const PurchaseDetailReceivedActions({
    super.key,
    required this.onRevertToShipping,
    required this.onOpenReturn,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: onRevertToShipping,
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: isDark ? const Color(0xFF78350F) : const Color(0xFFFDE68A)),
              backgroundColor: isDark ? const Color(0xFF2B1F09) : const Color(0xFFFFFBEB),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              'Kembali ke OTW',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309)),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ElevatedButton(
            onPressed: onOpenReturn,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Ajukan Retur', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}
