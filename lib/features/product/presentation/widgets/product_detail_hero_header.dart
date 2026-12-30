import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/product/presentation/widgets/product_thumbnail_avatar.dart';

class ProductDetailHeroHeader extends StatelessWidget {
  final ProductModel product;

  const ProductDetailHeroHeader({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final isLow = product.isLowStock;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final statusColor = isLow
        ? (isDark ? const Color(0xFFF87171) : AppColors.error)
        : (isDark ? const Color(0xFF34D399) : const Color(0xFF059669));
    final sku = (product.sku != null && product.sku!.isNotEmpty) ? product.sku! : 'Tanpa SKU';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProductThumbnailAvatar(
          imagePath: product.imagePath,
          productName: product.name,
          size: 58,
          borderRadius: 16,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: AppTypography.headingSmall.copyWith(fontSize: 16.5, fontWeight: FontWeight.w800, color: context.textMain),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 5),
              InkWell(
                onTap: product.sku != null && product.sku!.isNotEmpty
                    ? () {
                        Clipboard.setData(ClipboardData(text: sku));
                        AppToast.showSuccess(context, 'SKU $sku disalin');
                      }
                    : null,
                borderRadius: BorderRadius.circular(6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.qr_code_2_rounded, size: 13.5, color: context.textSub),
                    const SizedBox(width: 4),
                    Text(sku, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: context.textSub)),
                    if (product.sku != null && product.sku!.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.copy_rounded, size: 11, color: context.textSub.withValues(alpha: 0.7)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 7),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (product.category != null && product.category!.isNotEmpty)
                    _pill(product.category!, accent, isDark),
                  _pill(product.productType, context.textSub, isDark, neutral: true),
                  if (product.expiredAt != null)
                    _pill(
                      product.isExpired
                          ? 'Exp: ${_formatDate(product.expiredAt!)}'
                          : 'Exp ${_formatDate(product.expiredAt!)}',
                      product.isExpired
                          ? const Color(0xFFEF4444)
                          : (product.isExpiringSoon ? const Color(0xFFF59E0B) : context.textSub),
                      isDark,
                      neutral: !product.isExpired && !product.isExpiringSoon,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: isDark ? 0.16 : 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: statusColor.withValues(alpha: 0.28)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${product.stockBase.toStringAsFixed(0)} ${product.baseUnit}',
                style: TextStyle(color: statusColor, fontWeight: FontWeight.w800, fontSize: 13),
              ),
              Text(
                isLow ? 'Menipis' : 'Aman',
                style: TextStyle(color: statusColor, fontWeight: FontWeight.w600, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pill(String text, Color color, bool isDark, {bool neutral = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
        decoration: BoxDecoration(
          color: neutral ? (isDark ? Colors.white10 : const Color(0xFFF1F5F9)) : color.withValues(alpha: isDark ? 0.18 : 0.11),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(text, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color)),
      );

  String _formatDate(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}
