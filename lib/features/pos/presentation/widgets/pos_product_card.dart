import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_manual_qty_dialog.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_product_image_header.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/product/domain/models/product_unit_model.dart';

class PosProductCard extends StatefulWidget {
  final ProductModel product;
  final double inCartQty;
  final void Function(ProductModel product, ProductUnitModel? unit) onAddToCart;
  final void Function(ProductModel product, ProductUnitModel? unit) onDecrement;
  final void Function(ProductModel product, ProductUnitModel? unit, double qty)? onSetQty;

  const PosProductCard({
    super.key,
    required this.product,
    required this.inCartQty,
    required this.onAddToCart,
    required this.onDecrement,
    this.onSetQty,
  });

  @override
  State<PosProductCard> createState() => _PosProductCardState();
}

class _PosProductCardState extends State<PosProductCard> {
  ProductUnitModel? _selectedUnit;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
    final p = widget.product;
    final isBase = _selectedUnit == null;
    final activePrice = isBase ? p.baseSellingPrice : _selectedUnit!.sellingPrice;
    final activeUnitName = isBase ? p.baseUnit : _selectedUnit!.unitName;
    final isOutOfStock = p.stockBase <= 0;
    final isInCart = widget.inCartQty > 0;

    return AnimatedScale(
      scale: _isPressed && !isOutOfStock ? 0.95 : 1.0,
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeInOut,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTapDown: isOutOfStock ? null : (_) => setState(() => _isPressed = true),
          onTap: isOutOfStock
              ? null
              : () {
                  setState(() => _isPressed = false);
                  HapticFeedback.lightImpact();
                  widget.onAddToCart(p, _selectedUnit);
                },
          onTapCancel: isOutOfStock ? null : () => setState(() => _isPressed = false),
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(20),
              border: isInCart ? Border.all(color: context.primaryColor, width: 1.6) : null,
              boxShadow: [
                BoxShadow(
                  color: isInCart
                      ? context.primaryColor.withValues(alpha: 0.18)
                      : Colors.black.withValues(alpha: context.isDark ? 0.28 : 0.055),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Opacity(
              opacity: isOutOfStock ? 0.58 : 1.0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: PosProductImageHeader(
                      product: p,
                      inCartQty: widget.inCartQty,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 7),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (p.units.isNotEmpty) ...[
                          _buildUnitSelectorRow(p),
                          const SizedBox(height: 4),
                        ],
                        Text(
                          p.name,
                          style: AppTypography.labelMedium.copyWith(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain, height: 1.15),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    currency.format(activePrice),
                                    style: AppTypography.headingSmall.copyWith(color: context.primaryColor, fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: -0.3),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    'per $activeUnitName',
                                    style: AppTypography.bodySmall.copyWith(fontSize: 9, color: context.textSub, height: 1.1),
                                    maxLines: 1,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                              child: isInCart
                                  ? KeyedSubtree(key: const ValueKey('stepper'), child: _buildStepper(p, isOutOfStock))
                                  : KeyedSubtree(key: const ValueKey('add'), child: _buildAddIndicator(isOutOfStock)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnitSelectorRow(ProductModel p) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildUnitPill(label: p.baseUnit, isSelected: _selectedUnit == null, onTap: () => setState(() => _selectedUnit = null)),
          ...p.units.map((u) => _buildUnitPill(label: u.unitName, isSelected: _selectedUnit?.id == u.id, onTap: () => setState(() => _selectedUnit = u))),
        ],
      ),
    );
  }

  Widget _buildUnitPill({required String label, required bool isSelected, required VoidCallback onTap}) {
    final isDark = context.isDark;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 5),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(
          color: isSelected ? context.primaryColor.withValues(alpha: isDark ? 0.28 : 0.14) : context.subtleBg,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: isSelected ? context.primaryColor : (isDark ? const Color(0xFF334155) : AppColors.border), width: isSelected ? 1.2 : 0.8),
        ),
        child: Text(label, style: TextStyle(color: isSelected ? context.primaryColor : context.textSub, fontSize: 9.5, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500)),
      ),
    );
  }

  Widget _buildStepper(ProductModel p, bool isOutOfStock) {
    final factor = _selectedUnit?.conversionFactor ?? 1.0;
    final maxInUnit = factor > 0 ? (p.stockBase / factor) : p.stockBase;
    final unitLabel = _selectedUnit?.unitName ?? p.baseUnit;

    final isDark = context.isDark;
    return Container(
      height: 26,
      decoration: BoxDecoration(
        color: context.primaryColor.withValues(alpha: isDark ? 0.25 : 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.primaryColor.withValues(alpha: 0.45), width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              widget.onDecrement(p, _selectedUnit);
            },
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(7)),
            child: SizedBox(
              width: 24,
              height: 26,
              child: Icon(Icons.remove_rounded, size: 13, color: isDark ? Colors.white : AppColors.primaryDark),
            ),
          ),
          InkWell(
            onTap: () async {
              HapticFeedback.selectionClick();
              final newQty = await PosManualQtyDialog.show(
                context,
                productName: p.name,
                unitName: unitLabel,
                initialQty: widget.inCartQty,
                maxStock: maxInUnit,
              );
              if (newQty != null) {
                widget.onSetQty?.call(p, _selectedUnit, newQty);
              }
            },
            borderRadius: BorderRadius.circular(4),
            child: Container(
              constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                widget.inCartQty == widget.inCartQty.roundToDouble()
                    ? widget.inCartQty.toInt().toString()
                    : widget.inCartQty.toString(),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: context.textMain,
                ),
              ),
            ),
          ),
          InkWell(
            onTap: isOutOfStock
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    widget.onAddToCart(p, _selectedUnit);
                  },
            borderRadius: const BorderRadius.horizontal(right: Radius.circular(7)),
            child: SizedBox(
              width: 24,
              height: 26,
              child: Icon(
                Icons.add_rounded,
                size: 13,
                color: widget.inCartQty >= maxInUnit ? context.textSub : (isDark ? Colors.white : AppColors.primaryDark),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddIndicator(bool isOutOfStock) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: isOutOfStock ? AppColors.border : AppColors.primary,
        borderRadius: BorderRadius.circular(8),
        boxShadow: isOutOfStock
            ? null
            : [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.35),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Icon(
        Icons.add_rounded,
        size: 18,
        color: isOutOfStock ? AppColors.textMuted : Colors.white,
      ),
    );
  }
}
