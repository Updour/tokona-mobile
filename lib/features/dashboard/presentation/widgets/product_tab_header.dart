import 'dart:io';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/product/data/services/product_excel_service.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/product/presentation/widgets/category_type_sheet.dart';

class ProductTabHeader extends ConsumerWidget {
  final int productCount;
  final VoidCallback? onAddProduct;

  const ProductTabHeader({
    super.key,
    required this.productCount,
    this.onAddProduct,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Master Produk', style: AppTypography.headingMedium),
              const SizedBox(height: 2),
              Text(
                '$productCount barang terdaftar',
                style: AppTypography.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.table_chart_outlined, color: AppColors.textSecondary),
              tooltip: 'Export / Import Excel',
              onSelected: (val) async {
                if (val == 'export') {
                  final products = ref.read(productListProvider).products;
                  final bytes = ProductExcelService.exportProductsToExcel(products);
                  if (bytes == null) return;
                  final dir = await getApplicationDocumentsDirectory();
                  final file = File('${dir.path}/tokona_produk_${DateTime.now().millisecondsSinceEpoch}.xlsx');
                  await file.writeAsBytes(bytes);
                  if (context.mounted) AppToast.showSuccess(context, 'Export berhasil: ${file.path.split('/').last}');
                } else if (val == 'import') {
                  final xfile = await openFile(acceptedTypeGroups: [const XTypeGroup(label: 'Excel', extensions: ['xlsx'])]);
                  if (xfile == null) return;
                  final bytes = await xfile.readAsBytes();
                  final rows = ProductExcelService.parseProductsFromExcel(bytes);
                  if (context.mounted) AppToast.showSuccess(context, '${rows.length} baris produk terbaca dari Excel');
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'export', child: Text('Export Excel (.xlsx)')),
                PopupMenuItem(value: 'import', child: Text('Import Excel (.xlsx)')),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.tune_rounded, color: AppColors.textSecondary),
              tooltip: 'Kelola Kategori & Tipe',
              onPressed: () => CategoryTypeSheet.show(context),
            ),
            const SizedBox(width: 4),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onAddProduct,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded, size: 18, color: Colors.white),
                      SizedBox(width: 4),
                      Text(
                        'Tambah',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
