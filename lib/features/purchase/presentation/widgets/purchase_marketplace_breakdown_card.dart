import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';

class PurchaseMarketplaceBreakdownCard extends StatefulWidget {
  final TextEditingController serviceFeeController;
  final TextEditingController shippingFeeController;
  final TextEditingController shippingDiscountController;
  final TextEditingController voucherDiscountController;
  final VoidCallback onChanged;

  const PurchaseMarketplaceBreakdownCard({
    super.key, required this.serviceFeeController, required this.shippingFeeController,
    required this.shippingDiscountController, required this.voucherDiscountController,
    required this.onChanged,
  });

  @override
  State<PurchaseMarketplaceBreakdownCard> createState() => _PurchaseMarketplaceBreakdownCardState();
}

class _PurchaseMarketplaceBreakdownCardState extends State<PurchaseMarketplaceBreakdownCard> {
  bool _isDetailMode = false;

  @override
  void initState() {
    super.initState();
    final hasVoucher = CurrencyFormatter.parse(widget.voucherDiscountController.text) > 0;
    final hasShipDisc = CurrencyFormatter.parse(widget.shippingDiscountController.text) > 0;
    if (hasVoucher || hasShipDisc) {
      _isDetailMode = true;
    }
  }

  double get _shippingFee => CurrencyFormatter.parse(widget.shippingFeeController.text);
  double get _shippingDiscount => CurrencyFormatter.parse(widget.shippingDiscountController.text);
  double get _voucherDiscount => CurrencyFormatter.parse(widget.voucherDiscountController.text);

  double get _netShipping => (_shippingFee - _shippingDiscount).clamp(0.0, double.infinity);
  double get _totalDiscount => _shippingDiscount + _voucherDiscount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB).withValues(alpha: context.isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.local_shipping_outlined, size: 16, color: Color(0xFF2563EB)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Detail Marketplace',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain),
                    ),
                    Text(
                      'Ongkir & Layanan',
                      style: TextStyle(fontSize: 10.5, color: context.textSub),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () {
                  setState(() => _isDetailMode = !_isDetailMode);
                  if (!_isDetailMode) {
                    widget.shippingDiscountController.clear();
                    widget.voucherDiscountController.clear();
                    widget.onChanged();
                  }
                },
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    _isDetailMode ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                    size: 20,
                    color: _isDetailMode ? const Color(0xFF15803D) : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _buildInputField(
                  controller: widget.shippingFeeController,
                  label: _isDetailMode ? 'Subtotal Ongkir' : 'Ongkos Kirim',
                  prefix: 'Rp',
                  color: context.textMain,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildInputField(
                  controller: widget.serviceFeeController,
                  label: 'Biaya Layanan',
                  prefix: 'Rp',
                  color: context.textMain,
                ),
              ),
            ],
          ),

          if (_isDetailMode || _shippingDiscount > 0 || _voucherDiscount > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF16A34A).withValues(alpha: context.isDark ? 0.16 : 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF16A34A).withValues(alpha: context.isDark ? 0.32 : 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.discount_outlined, size: 13, color: Color(0xFF16A34A)),
                      const SizedBox(width: 5),
                      Text(
                        'Diskon & Voucher',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.isDark ? const Color(0xFF86EFAC) : const Color(0xFF15803D)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildInputField(
                          controller: widget.shippingDiscountController,
                          label: 'Diskon Ongkir',
                          prefix: '-Rp',
                          color: const Color(0xFFDC2626),
                          fillColor: context.surfaceColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildInputField(
                          controller: widget.voucherDiscountController,
                          label: 'Voucher',
                          prefix: '-Rp',
                          color: const Color(0xFFDC2626),
                          fillColor: context.surfaceColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          if (_shippingFee > 0 || _totalDiscount > 0) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: context.isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      'Ongkir Bersih: ${CurrencyFormatter.format(_netShipping)}',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.primaryColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_totalDiscount > 0) ...[
                    const SizedBox(width: 8),
                    Text(
                      'Hemat ${CurrencyFormatter.format(_totalDiscount)}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF16A34A)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInputField({required TextEditingController controller, required String label, required String prefix, required Color color, Color? fillColor}) {
    return TextField(
      controller: controller, keyboardType: TextInputType.number, inputFormatters: [CurrencyTextInputFormatter()],
      onChanged: (_) { setState(() {}); widget.onChanged(); },
      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: color),
      decoration: InputDecoration(
        labelText: label, labelStyle: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        prefixText: prefix, prefixStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
        hintText: '0', hintStyle: const TextStyle(fontSize: 12, color: Color(0xFFCBD5E1)),
        isDense: true, filled: true, fillColor: fillColor ?? context.surfaceColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
      ),
    );
  }
}
