import 'dart:convert';

enum PurchaseReturnType {
  returnGoodsRefund('return_goods_refund', 'Pengembalian Barang & Dana'),
  refundOnly('refund_only', 'Pengembalian Dana Saja');

  final String code;
  final String label;
  const PurchaseReturnType(this.code, this.label);

  static PurchaseReturnType fromCode(String? code) =>
      PurchaseReturnType.values.firstWhere((e) => e.code == code, orElse: () => PurchaseReturnType.returnGoodsRefund);
}

enum PurchaseReturnStatus {
  requested('requested', 'Diajukan'),
  approved('approved', 'Disetujui'),
  shippedBack('shipped_back', 'Dikirim Balik'),
  refunded('refunded', 'Dana Masuk'),
  rejected('rejected', 'Ditolak');

  final String code;
  final String label;
  const PurchaseReturnStatus(this.code, this.label);

  static PurchaseReturnStatus fromCode(String? code) =>
      PurchaseReturnStatus.values.firstWhere((e) => e.code == code, orElse: () => PurchaseReturnStatus.requested);
}

class PurchaseReturnItem {
  final String purchaseItemId;
  final String productId;
  final String productName;
  final String unitName;
  final double qtyBase;
  final double refundAmount;

  const PurchaseReturnItem({
    required this.purchaseItemId,
    required this.productId,
    required this.productName,
    required this.unitName,
    required this.qtyBase,
    required this.refundAmount,
  });

  Map<String, dynamic> toJson() => {
        'purchaseItemId': purchaseItemId,
        'productId': productId,
        'productName': productName,
        'unitName': unitName,
        'qtyBase': qtyBase,
        'refundAmount': refundAmount,
      };

  factory PurchaseReturnItem.fromJson(Map<String, dynamic> json) => PurchaseReturnItem(
        purchaseItemId: json['purchaseItemId'] as String? ?? '',
        productId: json['productId'] as String? ?? '',
        productName: json['productName'] as String? ?? 'Produk',
        unitName: json['unitName'] as String? ?? 'Pcs',
        qtyBase: (json['qtyBase'] as num?)?.toDouble() ?? 0.0,
        refundAmount: (json['refundAmount'] as num?)?.toDouble() ?? 0.0,
      );
}

class PurchaseReturnModel {
  final String id;
  final String storeId;
  final String purchaseId;
  final String invoiceNumber;
  final String? supplierName;
  final String? platform;
  final String? deviceTag;
  final String? paymentAccount;
  final PurchaseReturnType returnType;
  final PurchaseReturnStatus status;
  final String reason;
  final String? notes;
  final String? proofImagePath;
  final String? returnTrackingNumber;
  final double refundAmount;
  final bool deductStock;
  final List<PurchaseReturnItem> items;
  final DateTime? returnDeadline;
  final bool autoRefunded;
  final DateTime? receivedAt;
  final DateTime? refundedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PurchaseReturnModel({
    required this.id,
    required this.storeId,
    required this.purchaseId,
    required this.invoiceNumber,
    this.supplierName,
    this.platform,
    this.deviceTag,
    this.paymentAccount,
    required this.returnType,
    required this.status,
    required this.reason,
    this.notes,
    this.proofImagePath,
    this.returnTrackingNumber,
    required this.refundAmount,
    this.deductStock = true,
    this.items = const [],
    this.returnDeadline,
    this.autoRefunded = false,
    this.receivedAt,
    this.refundedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPending =>
      status == PurchaseReturnStatus.requested ||
      status == PurchaseReturnStatus.approved ||
      status == PurchaseReturnStatus.shippedBack;
  bool get isCompleted => status == PurchaseReturnStatus.refunded;
  bool get isRejected => status == PurchaseReturnStatus.rejected;
  bool get isGoodsReturn => returnType == PurchaseReturnType.returnGoodsRefund;

  int? get shipDaysRemaining {
    if (returnDeadline == null || !isPending) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dl = DateTime(returnDeadline!.year, returnDeadline!.month, returnDeadline!.day);
    return dl.difference(today).inDays;
  }

  factory PurchaseReturnModel.fromMap(Map<String, dynamic> map) {
    List<PurchaseReturnItem> parsedItems = const [];
    try {
      final raw = map['items_json'] as String?;
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        parsedItems = decoded.map((e) => PurchaseReturnItem.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (_) {}

    return PurchaseReturnModel(
      id: map['id'] as String,
      storeId: map['store_id'] as String,
      purchaseId: map['purchase_id'] as String,
      invoiceNumber: map['invoice_number'] as String? ?? '-',
      supplierName: map['supplier_name'] as String?,
      platform: map['platform'] as String?,
      deviceTag: map['device_tag'] as String?,
      paymentAccount: map['payment_account'] as String?,
      returnType: PurchaseReturnType.fromCode(map['return_type'] as String?),
      status: PurchaseReturnStatus.fromCode(map['status'] as String?),
      reason: map['reason'] as String? ?? 'Barang bermasalah',
      notes: map['notes'] as String?,
      proofImagePath: map['proof_image_path'] as String?,
      returnTrackingNumber: map['return_tracking_number'] as String?,
      refundAmount: (map['refund_amount'] as num?)?.toDouble() ?? 0.0,
      deductStock: (map['deduct_stock'] as int? ?? 1) == 1,
      items: parsedItems,
      returnDeadline: map['return_deadline'] != null ? DateTime.tryParse(map['return_deadline'] as String) : null,
      autoRefunded: (map['auto_refunded'] as int? ?? 0) == 1,
      receivedAt: map['received_at'] != null ? DateTime.tryParse(map['received_at'] as String) : null,
      refundedAt: map['refunded_at'] != null ? DateTime.tryParse(map['refunded_at'] as String) : null,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
