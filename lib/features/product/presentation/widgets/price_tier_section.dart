import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/features/product/domain/dtos/create_product_price_tier_dto.dart';
import 'package:tokona/features/product/presentation/widgets/price_tier_field_tile.dart';
import 'package:tokona/features/product/presentation/widgets/price_tier_form_card.dart';
import 'package:tokona/features/product/presentation/widgets/price_tier_info_dialog.dart';

class PriceTierSection extends StatefulWidget {
  final List<CreateProductPriceTierDto> priceTiers;
  final String baseUnit;
  final double baseCostPrice;
  final double baseSellingPrice;
  final ValueChanged<CreateProductPriceTierDto> onAddTier;
  final ValueChanged<int> onRemoveTier;

  const PriceTierSection({
    super.key,
    required this.priceTiers,
    required this.baseUnit,
    required this.baseCostPrice,
    required this.baseSellingPrice,
    required this.onAddTier,
    required this.onRemoveTier,
  });

  @override
  State<PriceTierSection> createState() => _PriceTierSectionState();
}

class _PriceTierSectionState extends State<PriceTierSection> {
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.priceTiers.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.priceTiers.length;
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : AppColors.border;
    final accent = isDark ? const Color(0xFF94A3B8) : AppColors.secondary;

    return Container(
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.price_change_outlined, color: accent, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Text(
                              'Harga Grosir / Kuantitas',
                              style: AppTypography.labelMedium.copyWith(fontSize: 13.5, color: context.textMain),
                            ),
                            if (count > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 1.5),
                                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                                child: Text('$count Tingkat', style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w700)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          count > 0 ? '$count level diskon grosir' : 'Diskon otomatis saat beli banyak',
                          style: AppTypography.bodySmall.copyWith(fontSize: 11, color: context.textSub),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.help_outline_rounded, color: accent, size: 19),
                    tooltip: 'Panduan Harga Grosir',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => PriceTierInfoDialog.show(context),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: context.textSub,
                  ),
                ],
              ),
            ),
          ),
          if (_isExpanded) ...[
            Divider(height: 1, color: border),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.priceTiers.isNotEmpty) ...[
                    ...widget.priceTiers.asMap().entries.map(
                          (entry) => PriceTierFieldTile(
                            index: entry.key,
                            tier: entry.value,
                            baseUnit: widget.baseUnit,
                            baseSellingPrice: widget.baseSellingPrice,
                            onRemove: () => widget.onRemoveTier(entry.key),
                          ),
                        ),
                    const SizedBox(height: 12),
                  ],
                  PriceTierFormCard(
                    baseUnit: widget.baseUnit,
                    baseCostPrice: widget.baseCostPrice,
                    baseSellingPrice: widget.baseSellingPrice,
                    onAddTier: widget.onAddTier,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
