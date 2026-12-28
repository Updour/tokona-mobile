import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/core/widgets/camera_barcode_scanner.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/product/presentation/widgets/product_thumbnail_avatar.dart';

class PurchaseProductPickerSheet extends StatefulWidget {
  final List<ProductModel> products;
  final ValueChanged<ProductModel> onProductSelected;

  const PurchaseProductPickerSheet({super.key, required this.products, required this.onProductSelected});

  static Future<void> show(
    BuildContext context, {
    required List<ProductModel> products,
    required ValueChanged<ProductModel> onProductSelected,
  }) =>
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => PurchaseProductPickerSheet(products: products, onProductSelected: onProductSelected),
      );

  @override
  State<PurchaseProductPickerSheet> createState() => _PurchaseProductPickerSheetState();
}

class _PurchaseProductPickerSheetState extends State<PurchaseProductPickerSheet> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCategory;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> get _categories {
    final set = <String>{};
    for (final p in widget.products) {
      if (p.category != null && p.category!.trim().isNotEmpty) set.add(p.category!.trim());
    }
    return set.toList()..sort();
  }

  List<ProductModel> get _filteredProducts {
    final q = _searchQuery.trim().toLowerCase();
    return widget.products.where((p) {
      if (_selectedCategory != null && p.category != _selectedCategory) return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          (p.sku != null && p.sku!.toLowerCase().contains(q)) ||
          p.units.any((u) => u.barcode != null && u.barcode!.toLowerCase().contains(q));
    }).toList();
  }

  Future<void> _handleScanBarcode() async {
    final code = await CameraBarcodeScanner.scan(context, title: 'Pindai Barcode Produk');
    if (code == null || !mounted) return;
    for (final p in widget.products) {
      if (p.sku == code || p.units.any((u) => u.barcode == code)) {
        Navigator.of(context).pop();
        widget.onProductSelected(p);
        return;
      }
    }
    AppToast.showWarning(context, 'Barcode $code tidak ditemukan');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = _filteredProducts;
    final categories = _categories;
    final mq = MediaQuery.of(context);
    final bottomInset = mq.viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        height: (mq.size.height - bottomInset) * 0.88,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pilih Produk Belanja', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      Text('${filtered.length} produk tersedia', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _searchQuery = val),
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Cari nama, SKU, atau barcode...',
                        hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                        prefixIcon: const Icon(Icons.search_rounded, size: 19, color: AppColors.textMuted),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.textMuted),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: _handleScanBarcode,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                    ),
                    child: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary, size: 20),
                  ),
                ),
              ],
            ),
          ),
          if (categories.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 32,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _buildCategoryChip('Semua', _selectedCategory == null, isDark, () => setState(() => _selectedCategory = null)),
                  ...categories.map((c) => _buildCategoryChip(c, _selectedCategory == c, isDark, () => setState(() => _selectedCategory = _selectedCategory == c ? null : c))),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.inventory_2_outlined, size: 38, color: AppColors.textMuted),
                        const SizedBox(height: 8),
                        Text(_searchQuery.isNotEmpty ? 'Produk Tidak Ditemukan' : 'Belum Ada Master Produk', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 2, 12, 20),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) => _buildProductItemCard(filtered[idx], isDark),
                  ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildCategoryChip(String label, bool isSelected, bool isDark, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onTap(),
        labelStyle: TextStyle(fontSize: 11, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500, color: isSelected ? Colors.white : (isDark ? const Color(0xFFCBD5E1) : AppColors.textSecondary)),
        selectedColor: AppColors.primary,
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: isSelected ? AppColors.primary : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)))),
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 6),
      ),
    );
  }

  Widget _buildProductItemCard(ProductModel p, bool isDark) {
    final isOutOfStock = p.stockBase <= 0;
    final isLow = p.isLowStock && !isOutOfStock;
    final stockColor = isOutOfStock ? AppColors.error : (isLow ? const Color(0xFFD97706) : const Color(0xFF059669));
    final stockBg = isOutOfStock ? const Color(0xFFFEE2E2) : (isLow ? const Color(0xFFFEF3C7) : const Color(0xFFECFDF5));

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
        boxShadow: isDark ? null : [BoxShadow(color: Colors.black.withValues(alpha: 0.025), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.of(context).pop();
            widget.onProductSelected(p);
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: Row(
              children: [
                ProductThumbnailAvatar(imagePath: p.imagePath, productName: p.name, size: 46, borderRadius: 12),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 3,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                            decoration: BoxDecoration(color: stockBg, borderRadius: BorderRadius.circular(6)),
                            child: Text(isOutOfStock ? 'Stok Habis' : 'Stok ${p.stockBase.toStringAsFixed(0)} ${p.baseUnit}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: stockColor)),
                          ),
                          if (p.category != null && p.category!.isNotEmpty) Text(p.category!, style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
                          if (p.units.isNotEmpty) Text('• ${p.units.length + 1} satuan', style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text('Modal: ${CurrencyFormatter.format(p.baseCostPrice)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.add_circle_rounded, color: AppColors.primary, size: 26),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
