import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';

class PosDiscountRow extends StatefulWidget {
  final double subtotal;
  final double discount;
  final TextEditingController discountController;

  const PosDiscountRow({
    super.key,
    required this.subtotal,
    required this.discount,
    required this.discountController,
  });

  @override
  State<PosDiscountRow> createState() => _PosDiscountRowState();
}

class _PosDiscountRowState extends State<PosDiscountRow> {
  bool _isPercent = false;
  double _percentValue = 0;
  final _percentController = TextEditingController();
  final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

  @override
  void dispose() {
    _percentController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant PosDiscountRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isPercent && oldWidget.subtotal != widget.subtotal && _percentValue > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyPercent(_percentValue, updateField: false);
      });
    }
  }

  void _applyPercent(double pct, {bool updateField = true}) {
    final clamped = pct.clamp(0.0, 100.0);
    setState(() => _percentValue = clamped);
    if (updateField) {
      final text = clamped == 0
          ? ''
          : (clamped == clamped.roundToDouble() ? clamped.toInt().toString() : clamped.toStringAsFixed(1));
      _percentController.text = text;
      _percentController.selection = TextSelection.collapsed(offset: text.length);
    }
    final amount = (widget.subtotal * clamped / 100).roundToDouble();
    final formatted = amount > 0 ? CurrencyFormatter.formatNumber(amount) : '';
    if (widget.discountController.text != formatted) {
      widget.discountController.text = formatted;
    }
  }

  void _switchMode(bool toPercent) {
    if (_isPercent == toPercent) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isPercent = toPercent;
      if (toPercent) {
        if (widget.subtotal > 0 && widget.discount > 0) {
          final pct = ((widget.discount / widget.subtotal) * 100).clamp(0.0, 100.0);
          _percentValue = pct;
          _percentController.text = pct == pct.roundToDouble() ? pct.toInt().toString() : pct.toStringAsFixed(1);
        } else {
          _percentValue = 0;
          _percentController.clear();
        }
      } else {
        _percentValue = 0;
        _percentController.clear();
      }
    });
  }

  void _clear() {
    HapticFeedback.selectionClick();
    setState(() => _percentValue = 0);
    _percentController.clear();
    widget.discountController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final borderColor = isDark ? Colors.white12 : AppColors.border;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final red = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('Potongan', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: context.textSub)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: context.subtleBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _modeChip('Rp', !_isPercent, accent, isDark, () => _switchMode(false)),
                  _modeChip('%', _isPercent, accent, isDark, () => _switchMode(true)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 36,
                child: _isPercent ? _buildPercentInput(borderColor, red) : _buildNominalInput(borderColor, red),
              ),
            ),
          ],
        ),
        if (_isPercent) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              ...[5.0, 10.0, 15.0, 20.0].map((pct) {
                final active = (_percentValue - pct).abs() < 0.01;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _applyPercent(active ? 0 : pct);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: active ? accent.withValues(alpha: isDark ? 0.22 : 0.12) : context.subtleBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: active ? accent : borderColor),
                      ),
                      child: Text(
                        '${pct.toInt()}%',
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: active ? accent : context.textSub),
                      ),
                    ),
                  ),
                );
              }),
              const Spacer(),
              if (widget.discount > 0)
                Text(
                  '-${_currency.format(widget.discount)}',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: red),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildNominalInput(Color borderColor, Color red) {
    return TextField(
      controller: widget.discountController,
      keyboardType: TextInputType.number,
      inputFormatters: [CurrencyTextInputFormatter()],
      textAlign: TextAlign.end,
      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: red),
      decoration: InputDecoration(
        prefixText: 'Rp ',
        prefixStyle: TextStyle(fontSize: 11.5, color: context.textSub),
        hintText: '0',
        hintStyle: TextStyle(color: context.textSub.withValues(alpha: 0.6)),
        filled: true,
        fillColor: context.subtleBg,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: borderColor)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: borderColor)),
        suffixIcon: widget.discount > 0
            ? GestureDetector(
                onTap: _clear,
                child: Icon(Icons.close_rounded, size: 15, color: context.textSub),
              )
            : null,
      ),
    );
  }

  Widget _buildPercentInput(Color borderColor, Color red) {
    return TextField(
      controller: _percentController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.end,
      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: red),
      onChanged: (raw) {
        final parsed = double.tryParse(raw.replaceAll(',', '.')) ?? 0;
        _applyPercent(parsed, updateField: false);
      },
      decoration: InputDecoration(
        hintText: '0',
        hintStyle: TextStyle(color: context.textSub.withValues(alpha: 0.6)),
        suffixText: _percentValue > 0 ? null : '%',
        suffixStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textSub),
        filled: true,
        fillColor: context.subtleBg,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: borderColor)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: borderColor)),
        suffixIcon: _percentValue > 0
            ? GestureDetector(
                onTap: _clear,
                child: Icon(Icons.close_rounded, size: 15, color: context.textSub),
              )
            : null,
      ),
    );
  }

  Widget _modeChip(String label, bool active, Color accent, bool isDark, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: active ? (isDark ? accent.withValues(alpha: 0.22) : AppColors.primary) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: active ? (isDark ? accent : Colors.white) : context.textSub,
          ),
        ),
      ),
    );
  }
}
