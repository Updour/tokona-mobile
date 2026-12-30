import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/utils/product_name_formatter.dart';
import 'package:tokona/core/utils/sku_generator.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/core/widgets/camera_barcode_scanner.dart';
import 'package:tokona/features/product/data/services/product_photo_ai_service.dart';
import 'package:tokona/features/auth/presentation/widgets/auth_text_field.dart';
import 'package:tokona/features/product/presentation/controllers/unit_preset_controller.dart';
import 'package:tokona/features/product/presentation/widgets/product_classification_fields.dart';
import 'package:tokona/features/product/presentation/widgets/product_expiry_date_field.dart';
import 'package:tokona/features/product/presentation/widgets/product_image_picker_widget.dart';
import 'package:tokona/features/product/presentation/widgets/unit_preset_sheet.dart';

class AddProductBaseForm extends StatefulWidget {
  final TextEditingController nameController, skuController, baseUnitController;
  final TextEditingController stockController, costPriceController, sellingPriceController, minStockAlertController;
  final String? selectedCategory, imagePath, selectedDeviceTag;
  final ValueChanged<String?> onCategoryChanged;
  final String selectedProductType;
  final ValueChanged<String> onProductTypeChanged;
  final bool isStockEditable, showAdvancedFields;
  final ValueChanged<String>? onNameChanged;
  final List<String>? availableCategories, availableProductTypes;
  final ValueChanged<String?>? onImageChanged, onDeviceTagChanged;
  final DateTime? expiredAt;
  final ValueChanged<DateTime?>? onExpiredAtChanged;

  const AddProductBaseForm({
    super.key,
    required this.nameController, required this.skuController, required this.baseUnitController,
    required this.stockController, required this.costPriceController, required this.sellingPriceController,
    required this.minStockAlertController, required this.selectedCategory, required this.onCategoryChanged,
    required this.selectedProductType, required this.onProductTypeChanged,
    this.isStockEditable = true, this.onNameChanged, this.availableCategories, this.availableProductTypes,
    this.imagePath, this.onImageChanged, this.expiredAt, this.onExpiredAtChanged,
    this.selectedDeviceTag, this.onDeviceTagChanged, this.showAdvancedFields = true,
  });

  @override
  State<AddProductBaseForm> createState() => _AddProductBaseFormState();
}

class _AddProductBaseFormState extends State<AddProductBaseForm> {
  bool _autoFillAi = true;

  @override
  Widget build(BuildContext context) {
    final nameController = widget.nameController, skuController = widget.skuController, baseUnitController = widget.baseUnitController;
    final stockController = widget.stockController, costPriceController = widget.costPriceController, sellingPriceController = widget.sellingPriceController, minStockAlertController = widget.minStockAlertController;
    final selectedCategory = widget.selectedCategory, onCategoryChanged = widget.onCategoryChanged, selectedProductType = widget.selectedProductType, onProductTypeChanged = widget.onProductTypeChanged;
    final isStockEditable = widget.isStockEditable, onNameChanged = widget.onNameChanged, availableCategories = widget.availableCategories, availableProductTypes = widget.availableProductTypes;
    final imagePath = widget.imagePath, onImageChanged = widget.onImageChanged, expiredAt = widget.expiredAt, onExpiredAtChanged = widget.onExpiredAtChanged;
    final showAdvancedFields = widget.showAdvancedFields;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showAdvancedFields && onImageChanged != null) ...[
          ProductImagePickerWidget(
            imagePath: imagePath,
            productName: nameController.text.isNotEmpty ? nameController.text : 'Foto Produk',
            onImageSelected: (path) async {
              onImageChanged(path);
              if (_autoFillAi && nameController.text.trim().isEmpty) {
                final ai = await ProductPhotoAiService.analyzeProductImage(path, categories: availableCategories);
                if (ai?.name != null && ai!.name!.isNotEmpty && nameController.text.trim().isEmpty) {
                  nameController.text = ai.name!; _autoFillSkuIfNeeded(ai.name!); onNameChanged?.call(ai.name!);
                  if (ai.baseUnit != null && ai.baseUnit!.isNotEmpty) baseUnitController.text = ai.baseUnit!;
                  if (ai.category != null && ai.category!.isNotEmpty) onCategoryChanged(ai.category!);
                  if (context.mounted) AppToast.showSuccess(context, 'Data produk otomatis terisi dari foto');
                }
              }
            },
            onImageRemoved: () => onImageChanged(null),
          ),
          Material(
            color: Colors.transparent,
            child: CheckboxListTile(
              value: _autoFillAi,
              onChanged: (v) => setState(() => _autoFillAi = v ?? true),
              title: const Text('Auto-isi AI dari Foto (Nama, Satuan, Kategori)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
              dense: true, contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              visualDensity: VisualDensity.compact,
            ),
          ),
          const SizedBox(height: 8),
        ],
        AuthTextField(
          controller: nameController,
          label: 'Nama Produk',
          hint: 'Indomie Goreng',
          isRequired: true,
          prefixIcon: Icons.inventory_2_outlined,
          textCapitalization: TextCapitalization.words,
          inputFormatters: [ProductNameInputFormatter()],
          onChanged: (val) {
            _autoFillSkuIfNeeded(val.trim());
            onNameChanged?.call(val);
          },
          validator: (val) {
            final trimmed = val?.trim() ?? '';
            if (trimmed.isEmpty) {
              return 'Isi nama produk dulu';
            }
            if (trimmed.length < 3) {
              return 'Minimal 3 huruf';
            }
            return null;
          },
        ),
        if (showAdvancedFields) ...[
          const SizedBox(height: 12),
          AuthTextField(
            controller: skuController,
            label: 'SKU / Barcode',
            hint: 'Otomatis jika kosong',
            prefixIcon: Icons.qr_code_scanner_outlined,
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.refresh_rounded, color: AppColors.primary, size: 20),
                  tooltip: 'Buat SKU',
                  onPressed: () {
                    skuController.text = SkuGenerator.generate(nameController.text);
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.camera_alt_outlined, color: AppColors.primary, size: 20),
                  tooltip: 'Scan Barcode',
                  onPressed: () async {
                    final code = await CameraBarcodeScanner.scan(
                      context,
                      title: 'Scan Barcode',
                    );
                    if (code != null) {
                      skuController.text = code;
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ProductClassificationFields(
            selectedCategory: selectedCategory,
            onCategoryChanged: onCategoryChanged,
            selectedProductType: selectedProductType,
            onProductTypeChanged: onProductTypeChanged,
            minStockAlertController: minStockAlertController,
            availableCategories: availableCategories,
            availableProductTypes: availableProductTypes,
          ),
          if (onExpiredAtChanged != null) ...[
            const SizedBox(height: 12),
            ProductExpiryDateField(
              expiredAt: expiredAt,
              onChanged: onExpiredAtChanged,
            ),
          ],
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: AuthTextField(
                controller: costPriceController, label: 'Harga Modal', hint: '0', isRequired: true,
                prefixIcon: Icons.account_balance_wallet_outlined, keyboardType: TextInputType.number,
                inputFormatters: [CurrencyTextInputFormatter()],
                validator: (val) => (val == null || val.isEmpty) ? 'Wajib diisi' : (CurrencyFormatter.parse(val) < 0 ? 'Tidak valid' : null),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AuthTextField(
                controller: sellingPriceController, label: 'Harga Jual', hint: '0', isRequired: true,
                prefixIcon: Icons.payments_outlined, keyboardType: TextInputType.number,
                inputFormatters: [CurrencyTextInputFormatter()],
                validator: (val) => (val == null || val.isEmpty) ? 'Wajib diisi' : (CurrencyFormatter.parse(val) <= 0 ? 'Harus > 0' : null),
              ),
            ),
          ],
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: costPriceController,
          builder: (ctx, val, _) {
            final hpp = CurrencyFormatter.parse(val.text);
            if (hpp <= 0) return const SizedBox.shrink();
            return Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _suggestPriceWithAi(hpp),
                icon: const Icon(Icons.auto_awesome_rounded, size: 13),
                label: const Text('Saran Harga Jual AI', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: AuthTextField(
                controller: stockController, label: isStockEditable ? 'Stok Awal' : 'Stok Fisik', hint: '0',
                readOnly: !isStockEditable, prefixIcon: isStockEditable ? Icons.layers_outlined : Icons.lock_outline_rounded,
                keyboardType: TextInputType.number, inputFormatters: [CurrencyTextInputFormatter()],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AuthTextField(
                controller: baseUnitController, label: 'Satuan', hint: 'Pcs / Kg', isRequired: true,
                prefixIcon: Icons.straighten_outlined,
                validator: (val) => (val == null || val.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _buildDynamicUnitQuickPick(),
      ],
    );
  }

  Widget _buildDynamicUnitQuickPick() {
    return Consumer(
      builder: (context, ref, _) {
        final presets = ref.watch(unitPresetProvider);
        return ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.baseUnitController,
          builder: (context, val, _) {
            final current = val.text.trim().toLowerCase();
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  ...presets.map((unit) {
                    final selected = current == unit.toLowerCase();
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InkWell(
                        onTap: () { HapticFeedback.selectionClick(); widget.baseUnitController.text = unit; },
                        borderRadius: BorderRadius.circular(10),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(color: selected ? context.primaryColor : context.subtleBg, borderRadius: BorderRadius.circular(10)),
                          child: Text(unit, style: TextStyle(fontSize: 11, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: selected ? Colors.white : context.textSub)),
                        ),
                      ),
                    );
                  }),
                  InkWell(
                    onTap: () => UnitPresetSheet.show(context),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: context.primaryColor.withValues(alpha: context.isDark ? 0.2 : 0.1), borderRadius: BorderRadius.circular(10)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.tune_rounded, size: 12, color: context.primaryColor), const SizedBox(width: 4), Text('Atur', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.primaryColor))]),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _autoFillSkuIfNeeded(String name) {
    if (name.isEmpty) return;
    final currentSku = widget.skuController.text.trim();
    if (currentSku.isEmpty || SkuGenerator.isGeneratedSku(currentSku)) widget.skuController.text = SkuGenerator.generate(name);
  }

  Future<void> _suggestPriceWithAi(double hpp) async {
    try {
      final price = await ProductPhotoAiService.suggestSellingPrice(name: widget.nameController.text.trim(), category: widget.selectedCategory, baseUnit: widget.baseUnitController.text.trim(), costPrice: hpp);
      if (!mounted || price == null || price <= 0) return;
      widget.sellingPriceController.text = CurrencyFormatter.formatNumber(price);
      AppToast.showSuccess(context, 'Saran harga jual AI: ${CurrencyFormatter.format(price)}');
    } catch (e) {
      if (mounted) AppToast.showWarning(context, e.toString().replaceFirst('Exception: ', ''));
    }
  }
}
