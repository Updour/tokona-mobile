import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tokona/core/theme/app_colors.dart';

class ProductCardOptionsMenu extends StatelessWidget {
  final VoidCallback? onAdjustStock;
  final VoidCallback? onStockCard;
  final VoidCallback? onRestock;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const ProductCardOptionsMenu({
    super.key,
    this.onAdjustStock,
    this.onStockCard,
    this.onRestock,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Menu Produk',
      position: PopupMenuPosition.under,
      popUpAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
      ),
      onOpened: () => HapticFeedback.selectionClick(),
      constraints: const BoxConstraints(minWidth: 112),
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: context.surfaceColor,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.25),
      onSelected: (value) {
        switch (value) {
          case 'adjust_stock':
            onAdjustStock?.call();
            break;
          case 'stock_card':
            onStockCard?.call();
            break;
          case 'restock':
            onRestock?.call();
            break;
          case 'edit':
            onEdit?.call();
            break;
          case 'delete':
            onDelete?.call();
            break;
        }
      },
      itemBuilder: (context) => [
        if (onAdjustStock != null)
          PopupMenuItem(value: 'adjust_stock', height: 28, padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('Stok', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: context.textMain))),
        if (onStockCard != null)
          PopupMenuItem(value: 'stock_card', height: 28, padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('Riwayat', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: context.textMain))),
        if (onRestock != null)
          PopupMenuItem(value: 'restock', height: 28, padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('Restok', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: context.textMain))),
        if (onEdit != null)
          PopupMenuItem(value: 'edit', height: 28, padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('Edit', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: context.textMain))),
        if (onDelete != null) ...[
          const PopupMenuDivider(height: 1),
          const PopupMenuItem(value: 'delete', height: 28, padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('Hapus', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.error))),
        ],
      ],
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
        ),
        child: const Icon(Icons.more_vert_rounded, size: 18, color: AppColors.textSecondary),
      ),
    );
  }
}
