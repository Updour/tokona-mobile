import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/features/purchase/domain/models/purchase_item_model.dart';

class PurchaseModel {
  final String id;
  final String storeId;
  final String userId;
  final String invoiceNumber;
  final String? supplierId;
  final String? supplierName;
  final String purchaseType;
  final String? platform;
  final String? deviceTag;
  final String? paymentAccount;
  final double serviceFee;
  final double shippingFee;
  final String status;
  final int? poDays;
  final DateTime? estimatedArrival;
  final DateTime? estimatedArrivalEnd;
  final bool isAutoReceived;
  final String refundStatus;
  final double totalAmount;
  final String? notes;
  final String? imagePath;
  final String? trackingNumber;
  final int installmentMonths;
  final double monthlyInstallment;
  final int paidInstallments;
  final String? coPartner;
  final double coProfit;
  final bool addToStock;
  final double shippingDiscount;
  final double voucherDiscount;
  final List<PurchaseItemModel> items;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? syncedAt;

  const PurchaseModel({
    required this.id,
    required this.storeId,
    required this.userId,
    required this.invoiceNumber,
    this.supplierId,
    this.supplierName,
    this.purchaseType = 'offline',
    this.platform,
    this.deviceTag,
    this.paymentAccount,
    this.serviceFee = 0.0,
    this.shippingFee = 0.0,
    this.status = 'received',
    this.poDays,
    this.estimatedArrival,
    this.estimatedArrivalEnd,
    this.isAutoReceived = false,
    this.refundStatus = 'none',
    required this.totalAmount,
    this.notes,
    this.imagePath,
    this.trackingNumber,
    this.installmentMonths = 1,
    this.monthlyInstallment = 0.0,
    this.paidInstallments = 0,
    this.coPartner,
    this.coProfit = 0.0,
    this.addToStock = true,
    this.shippingDiscount = 0.0,
    this.voucherDiscount = 0.0,
    this.items = const [],
    required this.createdAt,
    required this.updatedAt,
    this.syncedAt,
  });

  bool get isOnline => purchaseType.toLowerCase() == 'online';
  bool get isCoOrder => purchaseType.toLowerCase() == 'co_order';
  bool get isPreOrder => status == 'pre_order';
  double get totalDiscount => shippingDiscount + voucherDiscount;
  double get itemsSubtotal => items.fold<double>(0.0, (acc, item) => acc + item.subtotal);
  bool get isShipping => status == 'shipping';
  bool get isReceived => status == 'received';
  bool get isCancelled => status == 'cancelled';
  bool get hasPendingRefund => refundStatus == 'pending_refund';
  bool get isPaylater => (paymentAccount != null && paymentAccount!.toLowerCase().contains('paylater'));
  bool get isInstallment => isPaylater && installmentMonths > 1;
  double get grandTotal => (totalAmount + serviceFee + shippingFee - shippingDiscount - voucherDiscount).clamp(0.0, double.infinity);
  double get currentMonthlyBill => isInstallment ? (monthlyInstallment > 0 ? monthlyInstallment : (grandTotal / installmentMonths)) : grandTotal;
  int get remainingInstallments => (installmentMonths - paidInstallments).clamp(0, installmentMonths);
  bool get isInstallmentCompleted => isInstallment && paidInstallments >= installmentMonths;

  factory PurchaseModel.fromMap(Map<String, dynamic> map, {List<PurchaseItemModel> items = const []}) {
    return PurchaseModel(
      id: map[DatabaseTables.columnId] as String,
      storeId: map[DatabaseTables.columnPurchaseStoreId] as String,
      userId: map[DatabaseTables.columnPurchaseUserId] as String,
      invoiceNumber: map[DatabaseTables.columnPurchaseInvoiceNumber] as String,
      supplierId: map[DatabaseTables.columnPurchaseSupplierId] as String?,
      supplierName: map[DatabaseTables.columnPurchaseSupplierName] as String?,
      purchaseType: map[DatabaseTables.columnPurchaseType] as String? ?? 'offline',
      platform: map[DatabaseTables.columnPurchasePlatform] as String?,
      deviceTag: map[DatabaseTables.columnPurchaseDeviceTag] as String?,
      paymentAccount: map[DatabaseTables.columnPurchasePaymentAccount] as String?,
      serviceFee: (map[DatabaseTables.columnPurchaseServiceFee] as num? ?? 0.0).toDouble(),
      shippingFee: (map[DatabaseTables.columnPurchaseShippingFee] as num? ?? 0.0).toDouble(),
      status: map[DatabaseTables.columnPurchaseStatus] as String? ?? 'received',
      poDays: map[DatabaseTables.columnPurchasePoDays] as int?,
      estimatedArrival: map[DatabaseTables.columnPurchaseEstimatedArrival] != null
          ? DateTime.tryParse(map[DatabaseTables.columnPurchaseEstimatedArrival].toString())
          : null,
      estimatedArrivalEnd: map[DatabaseTables.columnPurchaseEstimatedArrivalEnd] != null
          ? DateTime.tryParse(map[DatabaseTables.columnPurchaseEstimatedArrivalEnd].toString())
          : null,
      isAutoReceived: (map[DatabaseTables.columnPurchaseIsAutoReceived] as int? ?? 0) == 1,
      refundStatus: map[DatabaseTables.columnPurchaseRefundStatus] as String? ?? 'none',
      totalAmount: (map[DatabaseTables.columnPurchaseTotalAmount] as num).toDouble(),
      notes: map[DatabaseTables.columnPurchaseNotes] as String?,
      imagePath: map[DatabaseTables.columnPurchaseImagePath] as String?,
      trackingNumber: map[DatabaseTables.columnPurchaseTrackingNumber] as String?,
      installmentMonths: (map[DatabaseTables.columnPurchaseInstallmentMonths] as num? ?? 1).toInt(),
      monthlyInstallment: (map[DatabaseTables.columnPurchaseMonthlyInstallment] as num? ?? 0.0).toDouble(),
      paidInstallments: (map[DatabaseTables.columnPurchasePaidInstallments] as num? ?? 0).toInt(),
      coPartner: map[DatabaseTables.columnPurchaseCoPartner] as String?,
      coProfit: (map[DatabaseTables.columnPurchaseCoProfit] as num? ?? 0.0).toDouble(),
      addToStock: (map[DatabaseTables.columnPurchaseAddToStock] as int? ?? 1) == 1,
      shippingDiscount: (map[DatabaseTables.columnPurchaseShippingDiscount] as num? ?? 0.0).toDouble(),
      voucherDiscount: (map[DatabaseTables.columnPurchaseVoucherDiscount] as num? ?? 0.0).toDouble(),
      items: items,
      createdAt: DateTime.parse(map[DatabaseTables.columnCreatedAt] as String),
      updatedAt: DateTime.parse(map[DatabaseTables.columnUpdatedAt] as String),
      syncedAt: map[DatabaseTables.columnSyncedAt] != null
          ? DateTime.parse(map[DatabaseTables.columnSyncedAt] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      DatabaseTables.columnId: id,
      DatabaseTables.columnPurchaseStoreId: storeId,
      DatabaseTables.columnPurchaseUserId: userId,
      DatabaseTables.columnPurchaseInvoiceNumber: invoiceNumber,
      DatabaseTables.columnPurchaseSupplierId: supplierId,
      DatabaseTables.columnPurchaseSupplierName: supplierName,
      DatabaseTables.columnPurchaseType: purchaseType,
      DatabaseTables.columnPurchasePlatform: platform,
      DatabaseTables.columnPurchaseDeviceTag: deviceTag,
      DatabaseTables.columnPurchasePaymentAccount: paymentAccount,
      DatabaseTables.columnPurchaseServiceFee: serviceFee,
      DatabaseTables.columnPurchaseShippingFee: shippingFee,
      DatabaseTables.columnPurchaseStatus: status,
      DatabaseTables.columnPurchasePoDays: poDays,
      DatabaseTables.columnPurchaseEstimatedArrival: estimatedArrival?.toIso8601String(),
      DatabaseTables.columnPurchaseEstimatedArrivalEnd: estimatedArrivalEnd?.toIso8601String(),
      DatabaseTables.columnPurchaseIsAutoReceived: isAutoReceived ? 1 : 0,
      DatabaseTables.columnPurchaseRefundStatus: refundStatus,
      DatabaseTables.columnPurchaseTotalAmount: totalAmount,
      DatabaseTables.columnPurchaseNotes: notes,
      DatabaseTables.columnPurchaseImagePath: imagePath,
      DatabaseTables.columnPurchaseTrackingNumber: trackingNumber,
      DatabaseTables.columnPurchaseInstallmentMonths: installmentMonths,
      DatabaseTables.columnPurchaseMonthlyInstallment: monthlyInstallment,
      DatabaseTables.columnPurchasePaidInstallments: paidInstallments,
      DatabaseTables.columnPurchaseCoPartner: coPartner,
      DatabaseTables.columnPurchaseCoProfit: coProfit,
      DatabaseTables.columnPurchaseAddToStock: addToStock ? 1 : 0,
      DatabaseTables.columnPurchaseShippingDiscount: shippingDiscount,
      DatabaseTables.columnPurchaseVoucherDiscount: voucherDiscount,
      DatabaseTables.columnCreatedAt: createdAt.toIso8601String(),
      DatabaseTables.columnUpdatedAt: updatedAt.toIso8601String(),
      DatabaseTables.columnSyncedAt: syncedAt?.toIso8601String(),
    };
  }

  PurchaseModel copyWith({
    String? id,
    String? storeId,
    String? userId,
    String? invoiceNumber,
    String? supplierId,
    String? supplierName,
    String? purchaseType,
    String? platform,
    String? deviceTag,
    String? paymentAccount,
    double? serviceFee,
    double? shippingFee,
    String? status,
    int? poDays,
    DateTime? estimatedArrival,
    DateTime? estimatedArrivalEnd,
    bool? isAutoReceived,
    String? refundStatus,
    double? totalAmount,
    String? notes,
    String? imagePath,
    String? trackingNumber,
    int? installmentMonths,
    double? monthlyInstallment,
    int? paidInstallments,
    String? coPartner,
    double? coProfit,
    bool? addToStock,
    double? shippingDiscount,
    double? voucherDiscount,
    List<PurchaseItemModel>? items,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? syncedAt,
  }) {
    return PurchaseModel(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      userId: userId ?? this.userId,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      purchaseType: purchaseType ?? this.purchaseType,
      platform: platform ?? this.platform,
      deviceTag: deviceTag ?? this.deviceTag,
      paymentAccount: paymentAccount ?? this.paymentAccount,
      serviceFee: serviceFee ?? this.serviceFee,
      shippingFee: shippingFee ?? this.shippingFee,
      status: status ?? this.status,
      poDays: poDays ?? this.poDays,
      estimatedArrival: estimatedArrival ?? this.estimatedArrival,
      estimatedArrivalEnd: estimatedArrivalEnd ?? this.estimatedArrivalEnd,
      isAutoReceived: isAutoReceived ?? this.isAutoReceived,
      refundStatus: refundStatus ?? this.refundStatus,
      totalAmount: totalAmount ?? this.totalAmount,
      notes: notes ?? this.notes,
      imagePath: imagePath ?? this.imagePath,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      installmentMonths: installmentMonths ?? this.installmentMonths,
      monthlyInstallment: monthlyInstallment ?? this.monthlyInstallment,
      paidInstallments: paidInstallments ?? this.paidInstallments,
      coPartner: coPartner ?? this.coPartner,
      coProfit: coProfit ?? this.coProfit,
      addToStock: addToStock ?? this.addToStock,
      shippingDiscount: shippingDiscount ?? this.shippingDiscount,
      voucherDiscount: voucherDiscount ?? this.voucherDiscount,
      items: items ?? this.items,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }
}
