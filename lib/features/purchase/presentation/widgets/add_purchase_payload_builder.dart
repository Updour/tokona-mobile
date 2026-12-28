import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/features/product/domain/dtos/create_product_dto.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/purchase/data/services/marketplace_receipt_ocr_service.dart';
import 'package:tokona/features/purchase/domain/dtos/create_purchase_item_dto.dart';
import 'package:tokona/features/purchase/presentation/controllers/payment_account_controller.dart';
import 'package:tokona/features/supplier/domain/dtos/create_supplier_dto.dart';
import 'package:tokona/features/supplier/presentation/controllers/supplier_controller.dart';

class AddPurchasePayloadBuilder {
  static Future<String?> resolveScannedPaymentAccount(WidgetRef ref, String storeId, String? rawMethod) async {
    if (rawMethod == null || rawMethod.trim().isEmpty) return null;
    final pm = rawMethod.toLowerCase().replaceAll(' ', '').replaceFirst('bank', '');
    final list = ref.read(paymentAccountListProvider);
    final match = list.where((a) {
      final an = a.toLowerCase().replaceAll(' ', '').replaceFirst('bank', '');
      if (an.isEmpty || pm.isEmpty) return false;
      return pm == an || pm.contains(an) || an.contains(pm) || (pm.contains('paylater') && an.contains('paylater'));
    }).firstOrNull;
    if (match != null) return match;
    return await ref.read(paymentAccountListProvider.notifier).addAccount(storeId, rawMethod.trim()) ?? rawMethod.trim();
  }

  static CreatePurchaseItemDto? tryMatchScannedItem(
    List<ProductModel> products,
    MarketplaceReceiptOcrResult r, {
    double? overrideSubtotal,
  }) {
    final effectiveTotal = (overrideSubtotal != null && overrideSubtotal > 0)
        ? overrideSubtotal
        : ((r.productSubtotal ?? 0) > 0 ? r.productSubtotal! : (r.totalOrder ?? 0));
    if (r.itemName == null || effectiveTotal <= 0) return null;
    final haystack = r.itemName!.toLowerCase();
    ProductModel? best;
    int bestScore = 0;
    for (final p in products) {
      final words = p.name.toLowerCase().split(RegExp(r'\s+')).where((w) => w.length >= 3).toList();
      final score = words.where((w) => haystack.contains(w)).length;
      if (score > bestScore && score >= 1) {
        bestScore = score;
        best = p;
      }
    }
    if (best == null) return null;
    final uLower = r.itemUnit?.toLowerCase().trim() ?? '';
    final unit = uLower.isEmpty ? null : best.units.where((u) => u.unitName.toLowerCase() == uLower).firstOrNull;
    final qty = (r.itemQty ?? 1.0) > 0 ? (r.itemQty ?? 1.0) : 1.0;
    final scannedUnitCost = (effectiveTotal / qty).roundToDouble();
    return CreatePurchaseItemDto(
      productId: best.id,
      productName: best.name,
      unitId: unit?.id,
      unitName: unit?.unitName ?? best.baseUnit,
      quantity: qty,
      conversionFactor: unit?.conversionFactor ?? 1.0,
      unitCost: scannedUnitCost,
    );
  }

  static Future<String?> resolveSupplierId({
    required WidgetRef ref,
    required String storeId,
    required String rawSupplierName,
    required String purchaseType,
    required String platform,
    required String? existingSupplierId,
  }) async {
    if (rawSupplierName.isEmpty) return existingSupplierId;
    final suppliers = ref.read(supplierListProvider).suppliers;
    final match = suppliers.where((s) => s.name.trim().toLowerCase() == rawSupplierName.trim().toLowerCase()).firstOrNull;
    if (match != null) return match.id;
    try {
      final created = await ref.read(supplierRepositoryProvider).createSupplier(
        storeId,
        CreateSupplierDto(
          name: rawSupplierName.trim(),
          type: purchaseType,
          platform: purchaseType == 'online' ? platform : null,
        ),
      );
      ref.read(supplierListProvider.notifier).loadSuppliers(storeId);
      return created.id;
    } catch (_) {
      return existingSupplierId;
    }
  }

  static Future<List<CreatePurchaseItemDto>> resolveCoOrderItems({
    required WidgetRef ref,
    required String storeId,
    required ProductModel? selectedProduct,
    required String rawProductName,
    required double qty,
    required double totalCost,
    required double pricePerUnit,
  }) async {
    String prodId;
    String prodName;
    String unitName = 'pcs';

    if (selectedProduct != null) {
      prodId = selectedProduct.id;
      prodName = selectedProduct.name;
      unitName = selectedProduct.baseUnit;
    } else {
      final all = ref.read(productListProvider).products;
      final match = all.where((p) => p.name.trim().toLowerCase() == rawProductName.trim().toLowerCase()).firstOrNull;
      if (match != null) {
        prodId = match.id;
        prodName = match.name;
        unitName = match.baseUnit;
      } else {
        final unitCost = qty > 0 ? (totalCost / qty) : totalCost;
        final sellPrice = pricePerUnit > 0 ? pricePerUnit : unitCost;
        final created = await ref.read(productRepositoryProvider).createProduct(
          storeId,
          CreateProductDto(
            name: rawProductName.trim(),
            baseUnit: 'pcs',
            baseCostPrice: unitCost,
            baseSellingPrice: sellPrice,
            initialStock: 0,
          ),
        );
        prodId = created.id;
        prodName = created.name;
        ref.read(productListProvider.notifier).loadProducts(storeId);
      }
    }

    final unitCost = qty > 0 ? (totalCost / qty) : totalCost;
    return [
      CreatePurchaseItemDto(
        productId: prodId,
        productName: prodName,
        unitName: unitName,
        quantity: qty,
        conversionFactor: 1.0,
        unitCost: unitCost,
      ),
    ];
  }
}
