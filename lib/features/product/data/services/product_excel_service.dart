import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';

class ProductExcelService {
  static Uint8List? exportProductsToExcel(List<ProductModel> products) {
    final excel = Excel.createExcel();
    final sheet = excel['Daftar_Produk'];
    excel.delete('Sheet1');

    sheet.appendRow([
      TextCellValue('SKU'),
      TextCellValue('Nama_Produk'),
      TextCellValue('Kategori'),
      TextCellValue('Satuan_Dasar'),
      TextCellValue('Stok'),
      TextCellValue('Harga_Modal'),
      TextCellValue('Harga_Jual'),
      TextCellValue('Min_Stok'),
      TextCellValue('Path_Foto'),
    ]);

    for (final p in products) {
      sheet.appendRow([
        TextCellValue(p.sku ?? ''),
        TextCellValue(p.name),
        TextCellValue(p.category ?? ''),
        TextCellValue(p.baseUnit),
        DoubleCellValue(p.stockBase),
        DoubleCellValue(p.baseCostPrice),
        DoubleCellValue(p.baseSellingPrice),
        DoubleCellValue(p.minStockAlert),
        TextCellValue(p.imagePath ?? ''),
      ]);
    }

    final encoded = excel.encode();
    return encoded == null ? null : Uint8List.fromList(encoded);
  }

  static List<Map<String, dynamic>> parseProductsFromExcel(Uint8List bytes) {
    final excel = Excel.decodeBytes(bytes);
    if (excel.tables.isEmpty) return const [];

    final sheet = excel.tables.values.first;
    final rows = <Map<String, dynamic>>[];

    for (var i = 1; i < sheet.rows.length; i++) {
      final row = sheet.rows[i];
      if (row.isEmpty || row.every((c) => c?.value == null)) continue;

      final name = _cellStr(row, 1);
      if (name.isEmpty) continue;

      rows.add({
        'sku': _cellStr(row, 0),
        'name': name,
        'category': _cellStr(row, 2),
        'baseUnit': _cellStr(row, 3).isEmpty ? 'Pcs' : _cellStr(row, 3),
        'stockBase': _cellDouble(row, 4),
        'baseCostPrice': _cellDouble(row, 5),
        'baseSellingPrice': _cellDouble(row, 6),
        'minStockAlert': _cellDouble(row, 7),
        'imagePath': _cellStr(row, 8),
      });
    }

    return rows;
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
