import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/auth/presentation/widgets/auth_text_field.dart';
import 'package:tokona/features/product/data/repositories/stock_repository.dart';
import 'package:tokona/features/product/domain/dtos/create_stock_adjustment_dto.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/product/presentation/widgets/stock_projection_card.dart';
import 'package:tokona/features/product/presentation/widgets/stock_reason_selector.dart';

class StockAdjustmentSheet extends ConsumerStatefulWidget {
  final ProductModel product;

  const StockAdjustmentSheet({super.key, required this.product});

  static Future<bool?> show(BuildContext context, {required ProductModel product}) => showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => StockAdjustmentSheet(product: product),
      );

  @override
  ConsumerState<StockAdjustmentSheet> createState() => _StockAdjustmentSheetState();
}

class _StockAdjustmentSheetState extends ConsumerState<StockAdjustmentSheet> {
  final _qtyController = TextEditingController(text: '1');
  final _notesController = TextEditingController();
  String _type = 'out';
  String _reason = 'damaged';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _qtyController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  double get _currentStock => widget.product.stockBase;
  double get _inputQty => CurrencyFormatter.parse(_qtyController.text);
  double get _calculatedStock => _type == 'in' ? _currentStock + _inputQty : _currentStock - _inputQty;

  Future<void> _submit() async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return AppToast.showError(context, 'Toko aktif tidak ditemukan');
    if (_inputQty <= 0) return AppToast.showError(context, 'Jumlah harus lebih dari 0');
    if (_type == 'out' && _calculatedStock < 0) return AppToast.showError(context, 'Stok akhir tidak boleh minus');

    setState(() => _isSubmitting = true);
    try {
      final dto = CreateStockAdjustmentDto(
        storeId: storeId,
        productId: widget.product.id,
        adjustmentQty: _inputQty,
        type: _type,
        reason: _reason,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );
      await ref.read(stockRepositoryProvider).adjustStock(dto);
      await ref.read(productListProvider.notifier).loadProducts(storeId);
      if (!mounted) return;
      AppToast.showSuccess(context, 'Penyesuaian stok disimpan');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Gagal menyesuaikan stok: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(color: (_type == 'out' ? AppColors.error : AppColors.primary).withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(11)),
                      child: Icon(Icons.tune_rounded, size: 19, color: _type == 'out' ? AppColors.error : (isDark ? const Color(0xFF2DD4BF) : AppColors.primary)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Opname & Koreksi Stok', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text(widget.product.name, style: TextStyle(fontSize: 11, color: context.textSub, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ]),
                    ),
                    IconButton(icon: Icon(Icons.close_rounded, color: context.textSub, size: 20), onPressed: () => Navigator.of(context).pop()),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _typeBtn('Kurangi (-)', Icons.remove_circle_outline_rounded, 'out', AppColors.error, border)),
                    const SizedBox(width: 10),
                    Expanded(child: _typeBtn('Tambah (+)', Icons.add_circle_outline_rounded, 'in', const Color(0xFF059669), border)),
                  ],
                ),
                const SizedBox(height: 14),
                StockReasonSelector(selectedReason: _reason, type: _type, onReasonChanged: (val) => setState(() => _reason = val)),
                const SizedBox(height: 14),
                AuthTextField(
                  controller: _qtyController,
                  label: 'Jumlah (${widget.product.baseUnit})',
                  hint: '1',
                  keyboardType: TextInputType.number,
                  prefixIcon: _type == 'out' ? Icons.remove_circle_outline_rounded : Icons.add_circle_outline_rounded,
                  inputFormatters: [CurrencyTextInputFormatter()],
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                StockProjectionCard(currentStock: _currentStock, inputQty: _inputQty, calculatedStock: _calculatedStock, type: _type, unit: widget.product.baseUnit),
                const SizedBox(height: 12),
                AuthTextField(controller: _notesController, label: 'Catatan (Opsional)', hint: 'Misal: kemasan rusak', prefixIcon: Icons.notes_rounded),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _type == 'out' ? AppColors.error : AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(width: 19, height: 19, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(_type == 'out' ? 'Kurangi Stok' : 'Tambah Stok', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _typeBtn(String label, IconData icon, String val, Color color, Color border) {
    final isDark = context.isDark;
    final active = _type == val;
    final fg = isDark ? Color.lerp(color, Colors.white, 0.24)! : color;
    return InkWell(
      onTap: () => setState(() {
        _type = val;
        _reason = val == 'out' ? 'damaged' : 'opname_in';
      }),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: isDark ? 0.22 : 0.11) : context.subtleBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? fg : border, width: active ? 1.4 : 0.9),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: active ? fg : context.textSub),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 12.5, fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: active ? fg : context.textMain)),
          ],
        ),
      ),
    );
  }
}
