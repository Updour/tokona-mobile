import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/purchase/domain/dtos/create_purchase_item_dto.dart';

class PurchaseExcelRow {
  final int rowNumber;
  final String invoiceNumber;
  final String supplierName;
  final String productName;
  final String unitName;
  final double quantity;
  final double unitCost;
  final String notes;

  const PurchaseExcelRow({
    required this.rowNumber,
    required this.invoiceNumber,
    required this.supplierName,
    required this.productName,
    required this.unitName,
    required this.quantity,
    required this.unitCost,
    required this.notes,
  });
}

class PurchaseExcelImportResult {
  final List<CreatePurchaseItemDto> matchedItems;
  final List<PurchaseExcelRow> unmatchedRows;
  final List<String> errors;
  final String? invoiceNumber;
  final String? supplierName;

  const PurchaseExcelImportResult({
    required this.matchedItems,
    required this.unmatchedRows,
    required this.errors,
    this.invoiceNumber,
    this.supplierName,
  });
}

class PurchaseExcelImportService {
  static PurchaseExcelImportResult parseBytes(
    Uint8List bytes,
    List<ProductModel> products,
  ) {
    final excel = Excel.decodeBytes(bytes);
    if (excel.tables.isEmpty) {
      return const PurchaseExcelImportResult(
        matchedItems: [],
        unmatchedRows: [],
        errors: ['File Excel kosong atau tidak memiliki sheet.'],
      );
    }

    final sheet = excel.tables.values.first;
    final matchedItems = <CreatePurchaseItemDto>[];
    final unmatchedRows = <PurchaseExcelRow>[];
    final errors = <String>[];
    String? firstInvoice;
    String? firstSupplier;

    for (var i = 1; i < sheet.rows.length; i++) {
      final row = sheet.rows[i];
      if (row.isEmpty || row.every((c) => c?.value == null)) continue;

      final isRekapV2 = row.length >= 13 && _cellDouble(row, 12) > 0;
      final invoice = _cellStr(row, 0);
      final supplier = isRekapV2 ? _cellStr(row, 2) : _cellStr(row, 1);
      final productName = isRekapV2 ? _cellStr(row, 3) : _cellStr(row, 2);
      final unitName = isRekapV2 ? 'Karton' : (_cellStr(row, 3).isEmpty ? 'Pcs' : _cellStr(row, 3));
      final qty = isRekapV2 ? _cellDouble(row, 6) : _cellDouble(row, 4);
      final totalOrUnitCost = isRekapV2 ? _cellDouble(row, 12) : _cellDouble(row, 5);
      final unitCost = isRekapV2 && qty > 0 ? (totalOrUnitCost / qty) : totalOrUnitCost;
      final notes = isRekapV2 ? _cellStr(row, 13) : _cellStr(row, 6);

      if (productName.isEmpty || qty <= 0) {
        errors.add('Baris ${i + 1}: Nama produk kosong atau qty <= 0.');
        continue;
      }

      firstInvoice ??= invoice.isNotEmpty ? invoice : null;
      firstSupplier ??= supplier.isNotEmpty ? supplier : null;

      final matched = _findProduct(products, productName);
      if (matched == null) {
        unmatchedRows.add(PurchaseExcelRow(
          rowNumber: i + 1,
          invoiceNumber: invoice,
          supplierName: supplier,
          productName: productName,
          unitName: unitName,
          quantity: qty,
          unitCost: unitCost,
          notes: notes,
        ));
        continue;
      }

      matchedItems.add(CreatePurchaseItemDto(
        productId: matched.id,
        productName: matched.name,
        unitName: unitName,
        conversionFactor: 1,
        quantity: qty,
        unitCost: unitCost > 0 ? unitCost : matched.baseCostPrice,
      ));
    }

    return PurchaseExcelImportResult(
      matchedItems: matchedItems,
      unmatchedRows: unmatchedRows,
      errors: errors,
      invoiceNumber: firstInvoice,
      supplierName: firstSupplier,
    );
  }

  static Uint8List? generateTemplateBytes() {
    final excel = Excel.createExcel();
    final sheet = excel['Import_Pembelian'];
    excel.delete('Sheet1');

    sheet.appendRow([
      TextCellValue('No_Invoice'),
      TextCellValue('Supplier'),
      TextCellValue('Nama_Produk'),
      TextCellValue('Satuan'),
      TextCellValue('Qty'),
      TextCellValue('Harga_Beli_Satuan'),
      TextCellValue('Catatan'),
    ]);
    sheet.appendRow([
      TextCellValue('INV-2026-001'),
      TextCellValue('PERMATA JAYA BERSAMA'),
      TextCellValue('Mie Sedaap Goreng'),
      TextCellValue('KARTON'),
      const DoubleCellValue(6),
      const DoubleCellValue(103433),
      TextCellValue('Restok TikTok Shop'),
    ]);
    sheet.appendRow([
      TextCellValue('INV-2026-001'),
      TextCellValue('supsup'),
      TextCellValue('Sabun Giv Bengkoang 72gr'),
      TextCellValue('KARTON'),
      const DoubleCellValue(3),
      const DoubleCellValue(162449),
      TextCellValue('Restok SPX'),
    ]);

    final encoded = excel.encode();
    return encoded == null ? null : Uint8List.fromList(encoded);
  }

  static ProductModel? _findProduct(List<ProductModel> products, String query) {
    final q = query.trim().toLowerCase();
    for (final p in products) {
      if (p.name.toLowerCase() == q || p.name.toLowerCase().contains(q)) {
        return p;
      }
    }
    return null;
  }

  static String _cellStr(List<Data?> row, int idx) {
    if (idx >= row.length) return '';
    return row[idx]?.value?.toString().trim() ?? '';
  }

  static double _cellDouble(List<Data?> row, int idx) {
    if (idx >= row.length) return 0;
    final raw = row[idx]?.value?.toString().replaceAll(RegExp(r'[^0-9.]'), '') ?? '';
    return double.tryParse(raw) ?? 0;
  }
}
