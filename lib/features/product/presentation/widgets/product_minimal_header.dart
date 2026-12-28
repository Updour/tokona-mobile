import 'dart:io';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/sku_generator.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/product/data/services/product_excel_service.dart';
import 'package:tokona/features/product/domain/dtos/create_product_dto.dart';
import 'package:tokona/features/product/domain/dtos/update_product_dto.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';

class ProductMinimalHeader extends ConsumerWidget {
  final int productCount;
  final bool isSearching;
  final TextEditingController searchController;
  final ValueChanged<bool> onSearchToggled;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onBarcodeScan;
  final VoidCallback onOpenFilter;
  final int activeFilterCount;
  final VoidCallback? onOpenMonitor;
  final VoidCallback? onAddProduct;

  const ProductMinimalHeader({
    super.key,
    required this.productCount,
    required this.isSearching,
    required this.searchController,
    required this.onSearchToggled,
    required this.onSearchChanged,
    required this.onBarcodeScan,
    required this.onOpenFilter,
    required this.activeFilterCount,
    this.onOpenMonitor,
    this.onAddProduct,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (isSearching) {
      return Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.primary, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, color: AppColors.primary, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: searchController,
                autofocus: true,
                style: TextStyle(fontSize: 13.5, color: context.textMain, fontWeight: FontWeight.w600),
                onChanged: onSearchChanged,
                decoration: const InputDecoration(
                  hintText: 'Cari produk...',
                  hintStyle: TextStyle(fontSize: 13, color: AppColors.textMuted, fontWeight: FontWeight.normal),
                  filled: false,
                  fillColor: Colors.transparent,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
            if (searchController.text.isNotEmpty)
              GestureDetector(
                onTap: () {
                  searchController.clear();
                  onSearchChanged('');
                },
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(color: Color(0xFFE2E8F0), shape: BoxShape.circle),
                  child: const Icon(Icons.close_rounded, size: 13, color: AppColors.textSecondary),
                ),
              ),
            const SizedBox(width: 6),
            InkWell(
              onTap: () {
                searchController.clear();
                onSearchToggled(false);
                onSearchChanged('');
              },
              borderRadius: BorderRadius.circular(16),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  'Batal',
                  style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Produk', style: AppTypography.headingSmall.copyWith(fontSize: 18, fontWeight: FontWeight.w800, color: context.textMain)),
              Text('$productCount barang', style: AppTypography.bodySmall.copyWith(fontSize: 11.5)),
            ],
          ),
        ),
        _buildActionPill(
          context,
          icon: Icons.search_rounded,
          color: context.textMain,
          tooltip: 'Cari Produk',
          onTap: () => onSearchToggled(true),
        ),
        const SizedBox(width: 6),
        PopupMenuButton<String>(
          tooltip: 'Export / Import Excel',
          onSelected: (val) async {
            if (val == 'export') {
              final products = ref.read(productListProvider).products;
              final bytes = ProductExcelService.exportProductsToExcel(products);
              if (bytes == null) return;
              final name = 'tokona_produk_${DateTime.now().millisecondsSinceEpoch}.xlsx';
              final dlDir = Directory('/storage/emulated/0/Download');
              final dir = await dlDir.exists() ? dlDir : await getApplicationDocumentsDirectory();
              final file = File('${dir.path}/$name');
              await file.writeAsBytes(bytes);
              final savedPath = file.path;
              if (context.mounted) {
                AppToast.showSuccess(context, 'Export berhasil: $savedPath');
              }
            } else if (val == 'import') {
              final store = ref.read(authProvider).currentStore;
              if (store == null) return;
              final xfile = await openFile(acceptedTypeGroups: [const XTypeGroup(label: 'Excel', extensions: ['xlsx'])]);
              if (xfile == null) return;
              final bytes = await xfile.readAsBytes();
              final rows = ProductExcelService.parseProductsFromExcel(bytes);
              final existingProducts = ref.read(productListProvider).products;
              int added = 0;
              int updated = 0;
              for (final r in rows) {
                final rawName = (r['name'] as String).trim();
                final rawSku = (r['sku'] as String).trim();
                final rawImg = (r['imagePath'] as String?)?.trim() ?? '';
                final match = existingProducts.where((p) {
                  final sameSku = rawSku.isNotEmpty && (p.sku ?? '').trim().toLowerCase() == rawSku.toLowerCase();
                  final sameName = p.name.trim().toLowerCase() == rawName.toLowerCase();
                  return sameSku || sameName;
                }).firstOrNull;

                if (match != null) {
                  final ok = await ref.read(productListProvider.notifier).updateProduct(
                    match.id,
                    store.id,
                    UpdateProductDto(
                      name: rawName,
                      sku: rawSku.isNotEmpty ? rawSku : match.sku,
                      category: (r['category'] as String).isEmpty ? match.category : r['category'] as String,
                      baseUnit: r['baseUnit'] as String,
                      stockBase: (r['stockBase'] as num).toDouble(),
                      baseCostPrice: (r['baseCostPrice'] as num).toDouble(),
                      baseSellingPrice: (r['baseSellingPrice'] as num).toDouble(),
                      minStockAlert: (r['minStockAlert'] as num).toDouble(),
                      imagePath: rawImg.isNotEmpty ? rawImg : match.imagePath,
                    ),
                  );
                  if (ok) updated++;
                } else {
                  final ok = await ref.read(productListProvider.notifier).addProduct(
                    store.id,
                    CreateProductDto(
                      name: rawName,
                      sku: rawSku.isEmpty ? SkuGenerator.generate(rawName) : rawSku,
                      category: (r['category'] as String).isEmpty ? null : r['category'] as String,
                      baseUnit: r['baseUnit'] as String,
                      initialStock: (r['stockBase'] as num).toDouble(),
                      baseCostPrice: (r['baseCostPrice'] as num).toDouble(),
                      baseSellingPrice: (r['baseSellingPrice'] as num).toDouble(),
                      minStockAlert: (r['minStockAlert'] as num).toDouble(),
                      imagePath: rawImg.isEmpty ? null : rawImg,
                    ),
                  );
                  if (ok) added++;
                }
              }
              if (context.mounted) AppToast.showSuccess(context, '$added baru, $updated diperbarui (dari ${rows.length} baris)');
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'export', child: Text('Export Excel (.xlsx)')),
            PopupMenuItem(value: 'import', child: Text('Import Excel (.xlsx)')),
          ],
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: context.subtleBg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(Icons.table_chart_outlined, size: 18, color: Color(0xFF16A34A)),
          ),
        ),
        const SizedBox(width: 6),
        _buildActionPill(
          context,
          icon: Icons.qr_code_scanner_rounded,
          color: context.isDark ? const Color(0xFF2DD4BF) : AppColors.primary,
          tooltip: 'Pindai Barcode',
          onTap: onBarcodeScan,
        ),
        const SizedBox(width: 6),
        Stack(
          alignment: Alignment.center,
          children: [
            _buildActionPill(
              context,
              icon: Icons.tune_rounded,
              color: activeFilterCount > 0 ? const Color(0xFFD97706) : context.textSub,
              tooltip: 'Filter & Urutkan',
              onTap: onOpenFilter,
            ),
            if (activeFilterCount > 0)
              Positioned(
                top: 2,
                right: 2,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Color(0xFFD97706),
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
                  child: Text(
                    '$activeFilterCount',
                    style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
        if (onOpenMonitor != null) ...[
          const SizedBox(width: 6),
          _buildActionPill(
            context,
            icon: Icons.bar_chart_rounded,
            color: const Color(0xFF6366F1),
            tooltip: 'Monitor Stok Device',
            onTap: onOpenMonitor!,
          ),
        ],
        if (onAddProduct != null) ...[
          const SizedBox(width: 6),
          _buildActionPill(
            context,
            icon: Icons.add_rounded,
            color: const Color(0xFF4F46E5),
            tooltip: 'Tambah Produk',
            onTap: onAddProduct!,
          ),
        ],
      ],
    );
  }

  Widget _buildActionPill(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: context.isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.25 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(icon, color: color, size: 19),
        tooltip: tooltip,
        onPressed: onTap,
      ),
    );
  }
}
