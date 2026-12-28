import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/features/purchase/presentation/widgets/batch_receipt_scan_sheet.dart';
import 'package:tokona/features/settings/presentation/controllers/app_preferences_controller.dart';

class AddPurchaseHeader extends ConsumerWidget {
  const AddPurchaseHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final batchEnabled = ref.watch(appPreferencesProvider.select((p) => p.enableBatchReceiptScan));
    final accent = context.isDark ? const Color(0xFF2DD4BF) : AppColors.primary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: context.isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: context.primaryColor.withValues(alpha: context.isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.add_shopping_cart_rounded, color: accent, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Catat Pembelian', style: AppTypography.headingSmall.copyWith(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 1),
                    Text('Kulakan offline & online', style: AppTypography.bodySmall.copyWith(fontSize: 11, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              if (batchEnabled) ...[
                InkWell(
                  onTap: () => BatchReceiptScanSheet.show(context),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: context.isDark ? 0.22 : 0.10),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: accent.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.collections_outlined, size: 14, color: accent),
                        const SizedBox(width: 4),
                        Text('Scan Banyak', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: accent)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, size: 20, color: context.textSub),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: context.isDark ? Colors.white12 : AppColors.border),
        ],
      ),
    );
  }
}
