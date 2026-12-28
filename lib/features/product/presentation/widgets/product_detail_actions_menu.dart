import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';

class ProductDetailActionsMenu extends StatelessWidget {
  final VoidCallback? onEdit;
  final VoidCallback? onAdjustStock;
  final VoidCallback? onStockCard;
  final VoidCallback? onRestock;
  final VoidCallback? onDelete;

  const ProductDetailActionsMenu({
    super.key,
    this.onEdit,
    this.onAdjustStock,
    this.onStockCard,
    this.onRestock,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Opsi Produk',
      position: PopupMenuPosition.under,
      icon: Icon(Icons.more_vert_rounded, color: context.textMain),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: context.surfaceColor,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.2),
      onSelected: (value) {
        switch (value) {
          case 'edit':
            onEdit?.call();
            break;
          case 'adjust_stock':
            onAdjustStock?.call();
            break;
          case 'stock_card':
            onStockCard?.call();
            break;
          case 'restock':
            onRestock?.call();
            break;
          case 'delete':
            onDelete?.call();
            break;
        }
      },
      itemBuilder: (context) => [
        if (onEdit != null)
          PopupMenuItem(value: 'edit', height: 28, padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('Edit', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: context.textMain))),
        if (onAdjustStock != null)
          PopupMenuItem(value: 'adjust_stock', height: 28, padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('Stok', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: context.textMain))),
        if (onStockCard != null)
          PopupMenuItem(value: 'stock_card', height: 28, padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('Riwayat', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: context.textMain))),
        if (onRestock != null)
          PopupMenuItem(value: 'restock', height: 28, padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('Restok', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: context.textMain))),
        if (onDelete != null) ...[
          const PopupMenuDivider(height: 1),
          const PopupMenuItem(value: 'delete', height: 28, padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('Hapus', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.error))),
        ],
      ],
    );
  }
}

