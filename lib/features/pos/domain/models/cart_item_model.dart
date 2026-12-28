import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/product/domain/models/product_price_tier_model.dart';
import 'package:tokona/features/product/domain/models/product_unit_model.dart';

class CartItemModel {
  final ProductModel product;
  final ProductUnitModel? selectedUnit;
  final double quantity;
  final double? customUnitPrice;

  const CartItemModel({
    required this.product,
    this.selectedUnit,
    required this.quantity,
    this.customUnitPrice,
  });

  String get productName => product.name;
  String get unitName => selectedUnit?.unitName ?? product.baseUnit;
  double get conversionFactor => selectedUnit?.conversionFactor ?? 1.0;
  double get standardUnitPrice => selectedUnit?.sellingPrice ?? product.baseSellingPrice;
  double get unitPrice => customUnitPrice ?? product.getEffectivePrice(quantity, unitName: unitName);
  bool get isCustomPrice => customUnitPrice != null;
  bool get hasTierDiscount => unitPrice < standardUnitPrice;

  ProductPriceTierModel? get nextPriceTier {
    if (isCustomPrice || product.priceTiers.isEmpty) return null;
    final candidates = product.priceTiers.where((t) {
      final match = (t.unitName == null || t.unitName!.isEmpty) ? unitName == product.baseUnit : t.unitName == unitName;
      return match && t.minQuantity > quantity;
    }).toList()..sort((a, b) => a.minQuantity.compareTo(b.minQuantity));
    return candidates.isEmpty ? null : candidates.first;
  }
  double get subtotal => quantity * unitPrice;
  double get totalBaseQuantity => quantity * conversionFactor;
  double get baseCostPrice => product.baseCostPrice;
  bool get hasEnoughStock => product.stockBase >= totalBaseQuantity;

  CartItemModel copyWith({
    ProductModel? product,
    ProductUnitModel? selectedUnit,
    bool clearUnit = false,
    double? quantity,
    double? customUnitPrice,
    bool clearCustomPrice = false,
  }) {
    return CartItemModel(
      product: product ?? this.product,
      selectedUnit: clearUnit ? null : (selectedUnit ?? this.selectedUnit),
      quantity: quantity ?? this.quantity,
      customUnitPrice: clearCustomPrice ? null : (customUnitPrice ?? this.customUnitPrice),
    );
  }
}
